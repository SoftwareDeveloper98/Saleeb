#!/usr/bin/env python3
"""Fail-closed preflight for production mobile/web builds and domain links."""

from __future__ import annotations

import argparse
import ipaddress
import json
import os
import re
import sys
from pathlib import Path
from urllib.error import URLError
from urllib.request import urlopen

APP_ROOT = Path(__file__).resolve().parents[1]
BUNDLE_ID = "com.saleeb.app"


def fail(message: str) -> None:
    print(f"release preflight: {message}", file=sys.stderr)
    raise SystemExit(1)


def public_https_url(name: str) -> tuple[str, str]:
    from urllib.parse import urlsplit

    raw = os.environ.get(name, "").strip()
    parsed = urlsplit(raw)
    host = (parsed.hostname or "").lower()
    try:
        port = parsed.port
    except ValueError:
        fail(f"{name} contains an invalid port")
    if parsed.scheme != "https" or not host or parsed.username or parsed.password or parsed.query or parsed.fragment:
        fail(f"{name} must be an absolute HTTPS URL without user-info")
    if port not in (None, 443):
        fail(f"{name} must use the standard HTTPS port")
    if any(marker in host for marker in ("yourdomain", "replace-with", "example.com")):
        fail(f"{name} still contains a placeholder host ({host})")
    if host in {"localhost", "example.com", "test", "invalid", "example"} or host.endswith((".localhost", ".local", ".test", ".invalid", ".example")):
        fail(f"{name} must use a real public host")
    try:
        address = ipaddress.ip_address(host)
    except ValueError:
        address = None
    if address is not None:
        fail(f"{name} must use a stable public DNS name, not an IP literal")
    return raw, host


def fetch_json(url: str) -> object:
    try:
        with urlopen(url, timeout=15) as response:
            if response.status != 200:
                fail(f"{url} returned HTTP {response.status}")
            return json.load(response)
    except (URLError, TimeoutError, ValueError) as exc:
        fail(f"cannot verify {url}: {exc}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Fail-closed checks before producing a public release build.")
    parser.add_argument("--config-file", type=Path, help="JSON file passed to Flutter with --dart-define-from-file")
    parser.add_argument("--verify-published-links", action="store_true")
    parser.add_argument("--android-signing", action="store_true")
    args = parser.parse_args()

    if args.config_file:
        try:
            config = json.loads(args.config_file.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as exc:
            fail(f"cannot read JSON config {args.config_file}: {exc}")
        if not isinstance(config, dict) or any(not isinstance(k, str) or not isinstance(v, str) for k, v in config.items()):
            fail("config file must be a JSON object containing only string keys and values")
        # The checked file is the build input: never let an unrelated exported
        # URL silently make preflight validate different settings than Flutter.
        for key, value in config.items():
            os.environ[key] = value

    if os.environ.get("APP_FLAVOR", "").strip() != "production":
        fail("APP_FLAVOR must be production")
    api_url, _ = public_https_url("API_BASE_URL")
    if not api_url.endswith("/api/v1/"):
        fail("API_BASE_URL must end in /api/v1/")
    web_url, web_host = public_https_url("WEB_BASE_URL")
    from urllib.parse import urlsplit
    if urlsplit(web_url).path not in ("", "/"):
        fail("WEB_BASE_URL must be the website origin without a path")
    configured_host = os.environ.get("WEB_HOST", "").strip().lower()
    if not configured_host or configured_host != web_host:
        fail("WEB_HOST must equal WEB_BASE_URL's hostname")

    entitlements = (APP_ROOT / "ios/Runner/Runner.entitlements").read_text(encoding="utf-8")
    if f"applinks:{configured_host}" not in entitlements:
        fail("iOS Associated Domains does not match WEB_HOST")

    android_links = json.loads((APP_ROOT / "web/.well-known/assetlinks.json").read_text(encoding="utf-8"))
    if not isinstance(android_links, list) or not android_links or not all(isinstance(entry, dict) for entry in android_links):
        fail("assetlinks.json must be a non-empty JSON array of association objects")
    if any(not isinstance(entry.get("target"), dict) or not isinstance(entry.get("relation"), list) for entry in android_links):
        fail("each assetlinks.json association needs an object target and a relation array")
    if any(
        not isinstance(entry["target"].get("sha256_cert_fingerprints"), list)
        or any(not isinstance(relation, str) for relation in entry["relation"])
        for entry in android_links
    ):
        fail("Android association fingerprints and relations must be arrays of strings")
    fingerprints = [
        fp
        for entry in android_links
        for fp in entry["target"].get("sha256_cert_fingerprints", [])
    ]
    if not fingerprints or any(
        not isinstance(fp, str)
        or not re.fullmatch(r"(?:[0-9A-F]{2}:){31}[0-9A-F]{2}", fp.upper())
        for fp in fingerprints
    ):
        fail("assetlinks.json must contain a valid 32-byte Play App Signing SHA-256 fingerprint")
    if any(
        entry["target"].get("package_name") != BUNDLE_ID
        or "delegate_permission/common.handle_all_urls" not in entry["relation"]
        for entry in android_links
    ):
        fail(f"assetlinks.json must grant URL handling to {BUNDLE_ID}")

    apple_links = json.loads((APP_ROOT / "web/.well-known/apple-app-site-association").read_text(encoding="utf-8"))
    applinks = apple_links.get("applinks") if isinstance(apple_links, dict) else None
    details = applinks.get("details") if isinstance(applinks, dict) else None
    if not isinstance(details, list) or not details or not all(isinstance(detail, dict) for detail in details):
        fail("apple-app-site-association must contain a non-empty applinks.details array")
    app_ids = [detail.get("appID", "") for detail in details]
    if any(not isinstance(app_id, str) for app_id in app_ids):
        fail("apple-app-site-association appID values must be strings")
    team = os.environ.get("APPLE_TEAM_ID", "").strip().upper()
    if not team or len(team) != 10 or not re.fullmatch(r"[A-Z0-9]{10}", team):
        fail("APPLE_TEAM_ID must be the 10-character App Store Connect team identifier")
    if f"{team}.{BUNDLE_ID}" not in app_ids or any("REPLACE" in value.upper() for value in app_ids):
        fail("apple-app-site-association must include APPLE_TEAM_ID.com.saleeb.app")

    if args.android_signing:
        required = (
            "ANDROID_UPLOAD_KEYSTORE",
            "ANDROID_UPLOAD_STORE_PASSWORD",
            "ANDROID_UPLOAD_KEY_ALIAS",
            "ANDROID_UPLOAD_KEY_PASSWORD",
        )
        missing = [key for key in required if not os.environ.get(key)]
        if missing:
            fail("missing protected Android signing inputs: " + ", ".join(missing))
        if not Path(os.environ["ANDROID_UPLOAD_KEYSTORE"]).is_file():
            fail("ANDROID_UPLOAD_KEYSTORE does not point to a readable keystore file")

    if args.verify_published_links:
        published_android = fetch_json(f"{web_url.rstrip('/')}/.well-known/assetlinks.json")
        published_apple = fetch_json(f"{web_url.rstrip('/')}/.well-known/apple-app-site-association")
        if published_android != android_links or published_apple != apple_links:
            fail("published app-link association files do not match the checked-in release metadata")

    print("Release configuration and app-link metadata passed preflight.")


if __name__ == "__main__":
    main()

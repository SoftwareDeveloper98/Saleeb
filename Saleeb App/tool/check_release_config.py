#!/usr/bin/env python3
"""Fail-closed preflight for production builds and app-link metadata.

This validates repository configuration only. It does not provision domains,
certify a deployment, or replace store/provider/legal review.
"""

from __future__ import annotations

import argparse
import ipaddress
import json
import os
import re
import sys
from pathlib import Path
from urllib.error import URLError
from urllib.parse import urlsplit
from urllib.request import urlopen

APP_ROOT = Path(__file__).resolve().parents[1]
BUNDLE_ID = "com.saleeb.app"
ANDROID_SIGNING_ENV = (
    "ANDROID_UPLOAD_KEYSTORE",
    "ANDROID_UPLOAD_STORE_PASSWORD",
    "ANDROID_UPLOAD_KEY_ALIAS",
    "ANDROID_UPLOAD_KEY_PASSWORD",
)
DNS_LABEL = re.compile(r"^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$", re.IGNORECASE)
SHA256_FINGERPRINT = re.compile(r"^(?:[0-9A-F]{2}:){31}[0-9A-F]{2}$", re.IGNORECASE)
MAX_ASSOCIATION_BYTES = 1024 * 1024


def fail(message: str) -> None:
    print(f"release preflight: {message}", file=sys.stderr)
    raise SystemExit(1)


def read_json(path: Path, description: str) -> object:
    try:
        raw = path.read_bytes()
    except OSError as exc:
        fail(f"cannot read {description} at {path}: {exc}")
    try:
        return json.loads(raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as exc:
        fail(f"{description} at {path} is not valid UTF-8 JSON: {exc}")


def public_https_url(name: str) -> tuple[str, str]:
    raw = os.environ.get(name, "").strip()
    try:
        parsed = urlsplit(raw)
        host = (parsed.hostname or "").lower()
        port = parsed.port
    except ValueError as exc:
        fail(f"{name} is malformed: {exc}")

    if parsed.scheme.lower() != "https" or not host or parsed.username or parsed.password or parsed.query or parsed.fragment:
        fail(f"{name} must be an absolute HTTPS URL without user-info, query, or fragment")
    if port not in (None, 443):
        fail(f"{name} must use the standard HTTPS port")

    if any(marker in host for marker in ("yourdomain", "replace-with", "placeholder", "example")):
        fail(f"{name} still contains a placeholder host ({host})")
    if host in {"localhost", "local", "test", "invalid", "example"} or host.endswith(
        (".localhost", ".local", ".test", ".invalid", ".example")
    ):
        fail(f"{name} must use a real public host")

    try:
        ipaddress.ip_address(host)
    except ValueError:
        pass
    else:
        fail(f"{name} must use a stable public DNS name, not an IP literal")

    labels = host.rstrip(".").split(".")
    if host.endswith(".") or len(host) > 253 or len(labels) < 2 or any(
        len(label) > 63 or not DNS_LABEL.fullmatch(label) for label in labels
    ):
        fail(f"{name} must contain a valid public DNS hostname")
    if len(labels[-1]) < 2 or not any(character.isalpha() for character in labels[-1]):
        fail(f"{name} must use a public DNS suffix")
    return raw, host


def validate_project_identity() -> None:
    android_gradle = APP_ROOT / "android/app/build.gradle.kts"
    ios_project = APP_ROOT / "ios/Runner.xcodeproj/project.pbxproj"
    try:
        android_text = android_gradle.read_text(encoding="utf-8")
        ios_text = ios_project.read_text(encoding="utf-8")
    except OSError as exc:
        fail(f"cannot read platform app identity configuration: {exc}")

    namespace = re.search(r"^\s*namespace\s*=\s*\"([^\"]+)\"", android_text, re.MULTILINE)
    application_id = re.search(r"^\s*applicationId\s*=\s*\"([^\"]+)\"", android_text, re.MULTILINE)
    if namespace is None or namespace.group(1) != BUNDLE_ID:
        fail(f"Android namespace must match the release app identifier {BUNDLE_ID}")
    if application_id is None or application_id.group(1) != BUNDLE_ID:
        fail(f"Android applicationId must match the release app identifier {BUNDLE_ID}")

    ios_bundle_ids = set(re.findall(r"PRODUCT_BUNDLE_IDENTIFIER\s*=\s*([^;\s]+)\s*;", ios_text))
    if BUNDLE_ID not in ios_bundle_ids:
        fail(f"iOS Runner bundle identifier must match the release app identifier {BUNDLE_ID}")


def validate_association_files(web_host: str) -> tuple[list[dict], dict]:
    assetlinks = read_json(APP_ROOT / "web/.well-known/assetlinks.json", "Android asset links")
    if not isinstance(assetlinks, list) or not assetlinks or not all(isinstance(entry, dict) for entry in assetlinks):
        fail("assetlinks.json must be a non-empty JSON array of association objects")

    fingerprints: list[str] = []
    for entry in assetlinks:
        target = entry.get("target")
        relation = entry.get("relation")
        if not isinstance(target, dict) or not isinstance(relation, list) or not all(isinstance(item, str) for item in relation):
            fail("each assetlinks.json association needs an object target and a string relation array")
        if target.get("namespace") != "android_app" or target.get("package_name") != BUNDLE_ID:
            fail(f"assetlinks.json target must identify the Android app {BUNDLE_ID}")
        if "delegate_permission/common.handle_all_urls" not in relation:
            fail("assetlinks.json must grant delegate_permission/common.handle_all_urls")
        entry_fingerprints = target.get("sha256_cert_fingerprints")
        if not isinstance(entry_fingerprints, list) or not entry_fingerprints or not all(
            isinstance(fp, str) and SHA256_FINGERPRINT.fullmatch(fp) for fp in entry_fingerprints
        ):
            fail("each assetlinks.json Android target needs at least one valid SHA-256 certificate fingerprint")
        fingerprints.extend(entry_fingerprints)
    if any("REPLACE" in fp.upper() for fp in fingerprints):
        fail("assetlinks.json still contains a placeholder release certificate fingerprint")

    apple_links = read_json(APP_ROOT / "web/.well-known/apple-app-site-association", "Apple app-site association")
    applinks = apple_links.get("applinks") if isinstance(apple_links, dict) else None
    details = applinks.get("details") if isinstance(applinks, dict) else None
    if not isinstance(details, list) or not details or not all(isinstance(detail, dict) for detail in details):
        fail("apple-app-site-association must contain a non-empty applinks.details array")
    app_ids = [detail.get("appID") for detail in details]
    if any(not isinstance(app_id, str) for app_id in app_ids):
        fail("apple-app-site-association appID values must be strings")

    team = os.environ.get("APPLE_TEAM_ID", "").strip().upper()
    if not re.fullmatch(r"[A-Z0-9]{10}", team):
        fail("APPLE_TEAM_ID must be the 10-character App Store Connect team identifier")
    if f"{team}.{BUNDLE_ID}" not in app_ids or any("REPLACE" in app_id.upper() for app_id in app_ids):
        fail("apple-app-site-association must include APPLE_TEAM_ID.com.saleeb.app and no placeholders")

    entitlements = APP_ROOT / "ios/Runner/Runner.entitlements"
    try:
        entitlement_text = entitlements.read_text(encoding="utf-8")
    except OSError as exc:
        fail(f"cannot read iOS Associated Domains entitlement: {exc}")
    if f"applinks:{web_host}" not in entitlement_text:
        fail("iOS Associated Domains does not match WEB_HOST")

    return assetlinks, apple_links


def fetch_json(url: str) -> object:
    try:
        with urlopen(url, timeout=15) as response:
            if response.status != 200:
                fail(f"{url} returned HTTP {response.status}")
            final_url = urlsplit(response.geturl())
            requested_url = urlsplit(url)
            if (
                final_url.scheme.lower() != "https"
                or (final_url.hostname or "").lower() != (requested_url.hostname or "").lower()
                or final_url.port not in (None, 443)
            ):
                fail(f"{url} redirected away from the same HTTPS host")
            raw = response.read(MAX_ASSOCIATION_BYTES + 1)
            if len(raw) > MAX_ASSOCIATION_BYTES:
                fail(f"{url} exceeded the {MAX_ASSOCIATION_BYTES}-byte response limit")
        try:
            return json.loads(raw)
        except (UnicodeDecodeError, json.JSONDecodeError) as exc:
            fail(f"{url} did not return valid UTF-8 JSON: {exc}")
    except (URLError, TimeoutError, OSError) as exc:
        fail(f"cannot verify {url}: {exc}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Fail-closed checks before producing a public release build.")
    parser.add_argument("--config-file", type=Path, help="JSON file passed to Flutter with --dart-define-from-file")
    parser.add_argument("--verify-published-links", action="store_true")
    parser.add_argument("--android-signing", action="store_true")
    args = parser.parse_args()

    if args.config_file:
        config = read_json(args.config_file, "release configuration")
        if not isinstance(config, dict) or any(not isinstance(key, str) or not isinstance(value, str) for key, value in config.items()):
            fail("config file must be a JSON object containing only string keys and values")
        leaked_keys = sorted(set(config).intersection(ANDROID_SIGNING_ENV))
        if leaked_keys:
            fail("release config must not contain protected signing inputs; supply them through the protected environment")
        # Validate the same values that Flutter will consume, not stray exported
        # URL variables. Signing material is intentionally environment-only.
        os.environ.update(config)

    if os.environ.get("APP_FLAVOR", "").strip() != "production":
        fail("APP_FLAVOR must be production")
    api_url, _ = public_https_url("API_BASE_URL")
    if not api_url.endswith("/api/v1/"):
        fail("API_BASE_URL must end in /api/v1/")
    web_url, web_host = public_https_url("WEB_BASE_URL")
    if urlsplit(web_url).path not in ("", "/"):
        fail("WEB_BASE_URL must be the website origin without a path")
    configured_host = os.environ.get("WEB_HOST", "").strip().lower()
    if not configured_host or configured_host != web_host:
        fail("WEB_HOST must equal WEB_BASE_URL's hostname")

    validate_project_identity()
    android_links, apple_links = validate_association_files(configured_host)

    if args.android_signing:
        missing = [key for key in ANDROID_SIGNING_ENV if not os.environ.get(key, "").strip()]
        if missing:
            fail("missing protected Android signing inputs: " + ", ".join(missing))
        keystore = Path(os.environ["ANDROID_UPLOAD_KEYSTORE"]).expanduser()
        if not keystore.is_file() or not os.access(keystore, os.R_OK):
            fail("ANDROID_UPLOAD_KEYSTORE must point to a readable keystore file")

    if args.verify_published_links:
        published_android = fetch_json(f"{web_url.rstrip('/')}/.well-known/assetlinks.json")
        published_apple = fetch_json(f"{web_url.rstrip('/')}/.well-known/apple-app-site-association")
        if published_android != android_links or published_apple != apple_links:
            fail("published app-link association files do not match the checked-in release metadata")

    print("Release configuration and app-link metadata passed preflight.")


if __name__ == "__main__":
    main()

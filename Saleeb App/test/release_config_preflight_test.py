import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


APP_ROOT = Path(__file__).resolve().parents[1]
SCRIPT = APP_ROOT / "tool" / "check_release_config.py"
TEST_FINGERPRINT = ":".join(["AA"] * 32)


class ReleaseConfigPreflightTests(unittest.TestCase):
    def setUp(self):
        self.temp_dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp_dir.cleanup)
        self.fixture_root = Path(self.temp_dir.name)
        self.fixture_script = self.fixture_root / "tool" / "check_release_config.py"
        self.fixture_script.parent.mkdir(parents=True)
        shutil.copyfile(SCRIPT, self.fixture_script)
        self.config_path = self.fixture_root / "production.release.json"
        self.valid_config = {
            "APP_FLAVOR": "production",
            "API_BASE_URL": "https://api.saleeb.app/api/v1/",
            "WEB_BASE_URL": "https://saleeb.app",
            "WEB_HOST": "saleeb.app",
        }
        self.environment = os.environ.copy()
        for key in (
            "APP_FLAVOR",
            "API_BASE_URL",
            "WEB_BASE_URL",
            "WEB_HOST",
            "APPLE_TEAM_ID",
            "ANDROID_UPLOAD_KEYSTORE",
            "ANDROID_UPLOAD_STORE_PASSWORD",
            "ANDROID_UPLOAD_KEY_ALIAS",
            "ANDROID_UPLOAD_KEY_PASSWORD",
        ):
            self.environment.pop(key, None)
        self.environment["APPLE_TEAM_ID"] = "A1B2C3D4E5"
        self.create_valid_app_metadata()

    def create_valid_app_metadata(self):
        android = self.fixture_root / "android/app"
        ios = self.fixture_root / "ios/Runner.xcodeproj"
        web = self.fixture_root / "web/.well-known"
        ios_runner = self.fixture_root / "ios/Runner"
        for directory in (android, ios, web, ios_runner):
            directory.mkdir(parents=True, exist_ok=True)
        (android / "build.gradle.kts").write_text(
            'android {\n    namespace = "com.saleeb.app"\n'
            '    defaultConfig {\n        applicationId = "com.saleeb.app"\n    }\n}\n',
            encoding="utf-8",
        )
        (ios / "project.pbxproj").write_text(
            "PRODUCT_BUNDLE_IDENTIFIER = com.saleeb.app;\n", encoding="utf-8"
        )
        (ios_runner / "Runner.entitlements").write_text(
            "applinks:saleeb.app\n", encoding="utf-8"
        )
        (web / "assetlinks.json").write_text(
            json.dumps([{
                "relation": ["delegate_permission/common.handle_all_urls"],
                "target": {
                    "namespace": "android_app",
                    "package_name": "com.saleeb.app",
                    "sha256_cert_fingerprints": [TEST_FINGERPRINT],
                },
            }]),
            encoding="utf-8",
        )
        (web / "apple-app-site-association").write_text(
            json.dumps({"applinks": {"apps": [], "details": [{
                "appID": "A1B2C3D4E5.com.saleeb.app",
                "paths": ["/shared/*"],
            }]}}),
            encoding="utf-8",
        )

    def run_preflight(self, config=None, *arguments, original_script=False):
        if config is not None:
            self.config_path.write_text(json.dumps(config), encoding="utf-8")
        return subprocess.run(
            [
                sys.executable,
                str(SCRIPT if original_script else self.fixture_script),
                *arguments,
            ],
            cwd=APP_ROOT if original_script else self.fixture_root,
            env=self.environment,
            text=True,
            capture_output=True,
            check=False,
        )

    def test_valid_config_is_loaded_from_config_file(self):
        result = self.run_preflight(self.valid_config, "--config-file", str(self.config_path))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("passed preflight", result.stdout)

    def test_missing_configured_base_url_fails(self):
        config = dict(self.valid_config)
        del config["API_BASE_URL"]
        result = self.run_preflight(config, "--config-file", str(self.config_path))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("API_BASE_URL", result.stderr)

    def test_placeholders_and_local_hosts_fail(self):
        for host in ("api.yourdomain.com", "api.example.com", "api.service.local", "127.0.0.1"):
            with self.subTest(host=host):
                config = dict(self.valid_config, API_BASE_URL=f"https://{host}/api/v1/")
                result = self.run_preflight(config, "--config-file", str(self.config_path))
                self.assertNotEqual(result.returncode, 0)

    def test_malformed_or_unsupported_urls_fail(self):
        for url in (
            "http://api.saleeb.app/api/v1/",
            "https://user:password@api.saleeb.app/api/v1/",
            "https://api.saleeb.app:8443/api/v1/",
            "https://api.saleeb.app:invalid/api/v1/",
            "https://api.saleeb.app./api/v1/",
            "https://saleeb/api/v1/",
        ):
            with self.subTest(url=url):
                config = dict(self.valid_config, API_BASE_URL=url)
                result = self.run_preflight(config, "--config-file", str(self.config_path))
                self.assertNotEqual(result.returncode, 0)

    def test_protected_signing_values_in_config_are_rejected(self):
        config = dict(self.valid_config, ANDROID_UPLOAD_STORE_PASSWORD="do-not-store-here")
        result = self.run_preflight(config, "--config-file", str(self.config_path))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("protected signing", result.stderr)

    def test_android_signing_requires_all_protected_values(self):
        result = self.run_preflight(self.valid_config, "--config-file", str(self.config_path), "--android-signing")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("ANDROID_UPLOAD_KEYSTORE", result.stderr)

    def test_checked_in_production_config_fails_closed_on_placeholder_api(self):
        result = self.run_preflight(
            None,
            "--config-file",
            str(APP_ROOT / "env" / "production.release.json"),
            original_script=True,
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("placeholder host", result.stderr)


if __name__ == "__main__":
    unittest.main()

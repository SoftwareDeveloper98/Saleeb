import importlib.util
import io
import json
import os
import sys
import tempfile
import unittest
from contextlib import redirect_stderr
from pathlib import Path
from unittest.mock import patch


SCRIPT = Path(__file__).parents[1] / "tool" / "check_release_config.py"
SPEC = importlib.util.spec_from_file_location("release_config", SCRIPT)
assert SPEC and SPEC.loader
release_config = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(release_config)


class ConfigFileTests(unittest.TestCase):
    def test_config_file_is_the_source_of_preflight_urls(self):
        config = {
            "APP_FLAVOR": "production",
            "API_BASE_URL": "https://api.yourdomain.com/api/v1/",
            "WEB_BASE_URL": "https://saleeb.app",
            "WEB_HOST": "saleeb.app",
        }
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "release.json"
            path.write_text(json.dumps(config), encoding="utf-8")
            stderr = io.StringIO()
            with patch.dict(os.environ, {"API_BASE_URL": "https://api.real.example/api/v1/"}, clear=True), \
                    patch.object(sys, "argv", ["check_release_config.py", "--config-file", str(path)]), \
                    redirect_stderr(stderr), self.assertRaises(SystemExit):
                release_config.main()
            self.assertIn("placeholder host (api.yourdomain.com)", stderr.getvalue())


class PublicHttpsUrlTests(unittest.TestCase):
    def test_flutter_define_files_are_valid_json_objects(self):
        for path in (SCRIPT.parents[1] / "env").glob("production.*.json"):
            with self.subTest(path=path.name):
                import json
                config = json.loads(path.read_text(encoding="utf-8"))
                self.assertIsInstance(config, dict)
                self.assertTrue(all(isinstance(k, str) and isinstance(v, str) for k, v in config.items()))
                self.assertEqual(config.get("APP_FLAVOR"), "production")
                self.assertTrue(config.get("API_BASE_URL"))

    def test_rejects_missing_and_non_https_url(self):
        for value in (
            "", "http://api.saleeb.example/api/v1", "https://user:pass@api.saleeb.example",
            "https://api.saleeb.org:8443/api/v1/", "https://api.saleeb.org:notaport/api/v1/",
        ):
            with self.subTest(value=value), patch.dict(os.environ, {"API_BASE_URL": value}):
                with self.assertRaises(SystemExit):
                    release_config.public_https_url("API_BASE_URL")

    def test_rejects_placeholder_and_local_hosts(self):
        for host in ("api.example.com", "api.example", "localhost", "api.local", "192.168.1.10", "8.8.8.8"):
            value = f"https://{host}/api/v1"
            with self.subTest(host=host), patch.dict(os.environ, {"API_BASE_URL": value}):
                with self.assertRaises(SystemExit):
                    release_config.public_https_url("API_BASE_URL")

    def test_accepts_public_https_dns_name(self):
        value = "https://api.saleeb.org/api/v1/"
        with patch.dict(os.environ, {"API_BASE_URL": value}):
            self.assertEqual((value, "api.saleeb.org"), release_config.public_https_url("API_BASE_URL"))


if __name__ == "__main__":
    unittest.main()

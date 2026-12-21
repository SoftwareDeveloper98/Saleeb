import importlib.util
import io
import os
import unittest
from contextlib import redirect_stderr
from pathlib import Path
from unittest.mock import patch


SCRIPT = Path(__file__).parents[1] / "tool" / "check_release_config.py"
SPEC = importlib.util.spec_from_file_location("release_config", SCRIPT)
assert SPEC and SPEC.loader
release_config = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(release_config)


class PublicHttpsUrlTests(unittest.TestCase):
    def test_rejects_missing_and_non_https_url(self):
        for value in ("", "http://api.saleeb.example/api/v1", "https://user:pass@api.saleeb.example"):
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

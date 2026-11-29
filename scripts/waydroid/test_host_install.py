#!/usr/bin/env python3
"""Host installer unit tests (no Waydroid root required)."""

from __future__ import annotations

import os
import tempfile
import unittest
import unittest.mock
from pathlib import Path

from paths import MARKER_VERSION_LINE, _xdg_data_home, marker_contents


class MarkerTest(unittest.TestCase):
    def test_marker_contract(self) -> None:
        text = marker_contents("x86_64")
        self.assertIn(MARKER_VERSION_LINE, text.splitlines())
        self.assertIn("abi=x86_64", text)


class PathsTest(unittest.TestCase):
    def test_xdg_data_home_uses_sudo_user_not_root(self) -> None:
        lib = Path("/var/lib/waydroid")
        with (
            unittest.mock.patch.dict(
                os.environ,
                {"SUDO_USER": "thinkpad", "USER": "root", "HOME": "/root"},
                clear=False,
            ),
            unittest.mock.patch("paths._invoking_user_home", return_value=Path("/home/thinkpad")),
        ):
            self.assertEqual(_xdg_data_home(lib), Path("/home/thinkpad/.local/share"))


class PayloadTest(unittest.TestCase):
    def test_default_apk_missing_is_clear(self) -> None:
        from payload import default_apk

        empty_root = Path("/nonexistent-magisk-out-dir-for-test")
        with (
            unittest.mock.patch("payload.REPO_ROOT", empty_root),
            self.assertRaises(FileNotFoundError),
        ):
            default_apk()


class InstallStagingTest(unittest.TestCase):
    def test_build_install_payload_includes_host_shell_assets(self) -> None:
        from install import HOST_SHELL_PAYLOAD, build_install_payload

        with tempfile.TemporaryDirectory() as tmp:
            staging = Path(tmp)
            apk = staging / "fake.apk"
            apk.write_bytes(b"")
            with unittest.mock.patch("install.extract_apk_payload", return_value={}):
                payload = build_install_payload(apk, staging)
            for name in HOST_SHELL_PAYLOAD:
                with self.subTest(name=name):
                    self.assertIn(name, payload)
                    self.assertTrue(payload[name].is_file(), name)


if __name__ == "__main__":
    unittest.main()
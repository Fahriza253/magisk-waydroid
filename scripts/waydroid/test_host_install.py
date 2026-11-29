#!/usr/bin/env python3
"""Host installer unit tests (no Waydroid root required)."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

import os
import unittest.mock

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

        with self.assertRaises(FileNotFoundError):
            default_apk()


class InstallStagingTest(unittest.TestCase):
    def test_hook_scripts_must_be_in_install_payload(self) -> None:
        """Regression: init hooks were staged but never deployed (see waydroid-post-fs-data.sh)."""
        hooks = ("waydroid-post-fs-data.sh", "waydroid-boot-complete.sh")
        install_py = Path(__file__).resolve().parent / "install.py"
        text = install_py.read_text(encoding="utf-8")
        self.assertIn("for hook in HOOK_SCRIPTS", text)
        self.assertIn("payload[hook] = dest", text)


if __name__ == "__main__":
    unittest.main()
#!/usr/bin/env python3
"""Host installer unit tests (no Waydroid root required)."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from paths import MARKER_VERSION_LINE, marker_contents


class MarkerTest(unittest.TestCase):
    def test_marker_contract(self) -> None:
        text = marker_contents("x86_64")
        self.assertIn(MARKER_VERSION_LINE, text.splitlines())
        self.assertIn("abi=x86_64", text)


class PayloadTest(unittest.TestCase):
    def test_default_apk_missing_is_clear(self) -> None:
        from payload import default_apk

        with self.assertRaises(FileNotFoundError):
            default_apk()


if __name__ == "__main__":
    unittest.main()
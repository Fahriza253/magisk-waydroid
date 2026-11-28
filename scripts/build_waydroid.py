"""Waydroid build hooks for build.py (Bundled Zygisk + waydroid-live CLI)."""

from __future__ import annotations

import argparse
import sys
from collections.abc import Callable
from pathlib import Path
from typing import Any


def build_bundled_zygisk(
    *,
    args: argparse.Namespace,
    build_abis: dict[str, str],
    execv: Callable[..., Any],
    header: Callable[[str], None],
    error: Callable[[str], None],
    ensure_toolchain: Callable[[], None],
) -> None:
    if not build_abis.keys() & {"x86", "x86_64"}:
        return
    if not Path("native/src/external/rezygisk").is_dir():
        return
    header("* Building Bundled Zygisk (ReZygisk) for Waydroid")
    ensure_toolchain()
    cmd = [sys.executable, "scripts/stage_rezygisk.py"]
    if args.release:
        cmd.append("--release")
    proc = execv(cmd)
    if proc.returncode != 0:
        error("Bundled Zygisk (ReZygisk) build failed!")


def setup_waydroid_live(
    args: argparse.Namespace,
    *,
    header: Callable[[str], None],
    error: Callable[[str], None],
    execv: Callable[..., Any],
    adb_path: Callable[[], Path],
    build_all: Callable[[], None],
    push_files: Callable[..., None],
) -> None:
    header("* Waydroid / container live setup")

    files = [
        Path("scripts", "live_setup_core.sh"),
        Path("scripts", "waydroid", "live_setup.sh"),
    ]
    push_apk = args.from_cwd or bool(args.apk)
    if args.build:
        build_all()
    push_files(files, push_apk=push_apk)

    shell_cmd = ["sh", "/data/local/tmp/live_setup.sh"]
    if args.from_cwd:
        shell_cmd.append("--from-cwd")
    if args.write_marker:
        shell_cmd.append("--write-marker")

    proc = execv([adb_path(), "shell", *shell_cmd])
    if proc.returncode != 0:
        error("waydroid live_setup.sh failed!")


def register_waydroid_live_subparser(
    subparsers: argparse._SubParsersAction,
) -> argparse.ArgumentParser:
    wd_parser = subparsers.add_parser(
        "waydroid-live",
        help="run Live setup inside a container (adb / AVD surrogate)",
    )
    wd_parser.add_argument("apk", help="a Magisk APK to use", nargs="?")
    wd_parser.add_argument(
        "-b", "--build", action="store_true", help="build before pushing files"
    )
    wd_parser.add_argument(
        "--from-cwd",
        action="store_true",
        help="deploy binaries from pushed APK bundle (dev / AVD)",
    )
    wd_parser.add_argument(
        "--write-marker",
        action=argparse.BooleanOptionalAction,
        default=True,
        help="write Waydroid target marker after live setup",
    )
    return wd_parser
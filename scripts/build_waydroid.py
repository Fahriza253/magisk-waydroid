"""Waydroid build hooks for build.py (Bundled Zygisk + waydroid-live CLI)."""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
from collections.abc import Callable
from pathlib import Path
from typing import Any

ADB_TIMEOUT_SEC = 120

WAYDROID_LXC = Path("/var/lib/waydroid/lxc")
WAYDROID_CONTAINER = "waydroid"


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


def _adb_io(*, verbose: bool) -> int | None:
    return None if verbose else subprocess.DEVNULL


def _run_adb(
    cmd: list[str | Path],
    *,
    verbose: bool,
    error: Callable[[str], None],
    timeout_msg: str,
) -> subprocess.CompletedProcess[str] | None:
    try:
        return subprocess.run(
            [str(c) for c in cmd],
            stdout=_adb_io(verbose=verbose),
            stderr=_adb_io(verbose=verbose),
            timeout=ADB_TIMEOUT_SEC,
        )
    except subprocess.TimeoutExpired:
        error(timeout_msg)
        return None


def _ensure_adb_shell(
    *,
    adb_path: Callable[[], Path],
    error: Callable[[str], None],
    verbose: bool,
) -> None:
    proc = _run_adb(
        [adb_path(), "shell", "echo", "ok"],
        verbose=verbose,
        error=error,
        timeout_msg=(
            f"adb shell timed out after {ADB_TIMEOUT_SEC}s. "
            "Run `waydroid session start`, confirm `adb devices` shows `device`, "
            "then retry `sudo ./scripts/waydroid/setup.sh`."
        ),
    )
    if proc is None:
        return
    if proc.returncode == 0:
        return
    error(
        "adb cannot reach the Waydroid container. Run `waydroid session start`, "
        "confirm `adb devices` lists the container, then retry `./scripts/waydroid/setup.sh`."
    )


def _push_live_setup_scripts(
    files: list[Path],
    *,
    header: Callable[[str], None],
    adb_path: Callable[[], Path],
    error: Callable[[str], None],
    verbose: bool,
) -> None:
    header("* Checking adb connection to container")
    _ensure_adb_shell(adb_path=adb_path, error=error, verbose=verbose)
    header("* Pushing live setup scripts to /data/local/tmp")
    proc = _run_adb(
        [adb_path(), "push", *[str(f) for f in files], "/data/local/tmp"],
        verbose=verbose,
        error=error,
        timeout_msg=(
            f"adb push timed out after {ADB_TIMEOUT_SEC}s. "
            "Check that the Waydroid session is running, then retry."
        ),
    )
    if proc is None:
        return
    if proc.returncode != 0:
        error("adb push failed!")


def _waydroid_lxc_attach_cmd(inner: list[str]) -> list[str] | None:
    """Run a command as root inside the Waydroid LXC (adb shell is unprivileged)."""
    if not shutil.which("lxc-attach"):
        return None
    if not (WAYDROID_LXC / WAYDROID_CONTAINER).is_dir():
        return None
    attach = [
        "lxc-attach",
        "-P",
        str(WAYDROID_LXC),
        "-n",
        WAYDROID_CONTAINER,
        "--",
        *inner,
    ]
    if os.geteuid() == 0:
        return attach
    sudo = shutil.which("sudo")
    if sudo:
        return [sudo, *attach]
    return None


def _run_live_setup_in_container(
    shell_cmd: list[str],
    *,
    header: Callable[[str], None],
    execv: Callable[..., Any],
    adb_path: Callable[[], Path],
    error: Callable[[str], None],
    verbose: bool,
) -> None:
    lxc_cmd = _waydroid_lxc_attach_cmd(shell_cmd)
    if lxc_cmd:
        header("* Live setup in container (root via lxc-attach)")
        header(
            f"* Stages log: /data/adb/magisk/waydroid-live-setup.log "
            f"(timeout {ADB_TIMEOUT_SEC}s per adb step on the host)"
        )
        try:
            proc = subprocess.run(
                [str(c) for c in lxc_cmd],
                stdout=_adb_io(verbose=verbose),
                stderr=_adb_io(verbose=verbose),
                timeout=None,
            )
        except subprocess.TimeoutExpired:
            error("lxc-attach timed out unexpectedly")
            return
        if proc.returncode == 0:
            header("* Live setup finished")
            return
        if os.geteuid() != 0 and lxc_cmd[0] == "sudo":
            error(
                "lxc-attach failed (sudo required on the host). "
                "Re-run: sudo ./scripts/waydroid/setup.sh"
            )
        error("waydroid live_setup.sh failed!")

    header("* Live setup in container (adb shell)")
    proc = _run_adb(
        [adb_path(), "shell", *shell_cmd],
        verbose=verbose,
        error=error,
        timeout_msg=(
            f"adb shell live setup timed out after {ADB_TIMEOUT_SEC}s. "
            "Use sudo so lxc-attach can run as root: sudo ./scripts/waydroid/setup.sh"
        ),
    )
    if proc is None:
        return
    if proc.returncode != 0:
        error(
            "waydroid live_setup.sh failed! On Waydroid, live setup needs root "
            "(install lxc-utils and use sudo ./scripts/waydroid/setup.sh)."
        )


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
    verbose = bool(getattr(args, "verbose", 0) > 0)
    header("* Waydroid / container live setup")

    files = [
        Path("scripts", "live_setup_core.sh"),
        Path("scripts", "waydroid", "live_setup.sh"),
    ]
    push_apk = args.from_cwd or bool(args.apk)
    if args.build:
        build_all()
    if push_apk:
        push_files(files, push_apk=push_apk)
    else:
        _push_live_setup_scripts(
            files,
            header=header,
            adb_path=adb_path,
            error=error,
            verbose=verbose,
        )

    shell_cmd = ["sh", "/data/local/tmp/live_setup.sh"]
    if args.from_cwd:
        shell_cmd.append("--from-cwd")
    if args.write_marker:
        shell_cmd.append("--write-marker")

    _run_live_setup_in_container(
        shell_cmd,
        header=header,
        execv=execv,
        adb_path=adb_path,
        error=error,
        verbose=verbose,
    )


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
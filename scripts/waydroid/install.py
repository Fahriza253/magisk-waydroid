#!/usr/bin/env python3
"""Host installer — Waydroid Container install phase."""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from paths import WaydroidPaths, marker_contents
from payload import default_apk, extract_apk_payload

ASSETS = Path(__file__).resolve().parent / "assets"
REPO_ROOT = Path(__file__).resolve().parents[2]
LIVE_SETUP_CORE = REPO_ROOT / "scripts" / "live_setup_core.sh"
WAYDROID_RUNTIME = REPO_ROOT / "scripts" / "waydroid" / "waydroid_runtime.sh"
HOOK_SCRIPTS = (
    "waydroid-post-fs-data.sh",
    "waydroid-boot-complete.sh",
)
HOST_SHELL_PAYLOAD = (
    *HOOK_SCRIPTS,
    "live_setup_core.sh",
    "waydroid_runtime.sh",
)


def _header(msg: str) -> None:
    print(f"\n* {msg}\n")


def _error(msg: str) -> None:
    print(f"\n! {msg}\n", file=sys.stderr)
    sys.exit(1)


def _path_label(path: Path) -> str:
    try:
        return "ok" if path.is_dir() else "missing"
    except PermissionError:
        return "permission denied (re-run status with sudo)"


def _file_label(path: Path) -> str | None:
    try:
        if not path.is_file():
            return None
        return path.read_text(encoding="utf-8").strip().splitlines()[0]
    except PermissionError:
        return "permission denied (re-run status with sudo)"


def stop_waydroid() -> None:
    for cmd in (
        ["waydroid", "session", "stop"],
        ["waydroid", "container", "stop"],
    ):
        try:
            subprocess.run(cmd, check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except FileNotFoundError:
            pass


def build_install_payload(apk: Path, staging: Path) -> dict[str, Path]:
    """APK natives plus host shell assets required for Waydroid init hooks and live setup."""
    payload = extract_apk_payload(apk, staging)
    for hook in HOOK_SCRIPTS:
        dest = staging / hook
        shutil.copy2(ASSETS / hook, dest)
        dest.chmod(0o755)
        payload[hook] = dest
    static_sources = {
        "live_setup_core.sh": LIVE_SETUP_CORE,
        "waydroid_runtime.sh": WAYDROID_RUNTIME,
    }
    for name, src in static_sources.items():
        if not src.is_file():
            continue
        dest = staging / name
        shutil.copy2(src, dest)
        dest.chmod(0o755)
        payload[name] = dest
    return payload


def deploy_payload(paths: WaydroidPaths, files: dict[str, Path], dry_run: bool) -> None:
    # Waydroid reads hooks from overlay at boot and from data after bind-mount; mirror both trees.
    for name, src in sorted(files.items()):
        overlay_dst = paths.magisk_overlay / name
        data_dst = paths.magisk_data / name
        if not src.is_file():
            continue
        _header(f"Deploy {name}")
        if dry_run:
            print(f"  overlay: {overlay_dst}")
            print(f"  data:    {data_dst}")
            continue
        overlay_dst.parent.mkdir(parents=True, exist_ok=True)
        data_dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, overlay_dst)
        shutil.copy2(src, data_dst)
        if overlay_dst.suffix == ".sh" or not overlay_dst.suffix:
            overlay_dst.chmod(0o755)
            data_dst.chmod(0o755)

    rc_src = ASSETS / "magisk-waydroid.rc"
    if dry_run:
        print(f"  init rc: {paths.init_rc_overlay}")
        print(f"  marker:  {paths.marker}")
        return

    paths.init_rc_overlay.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(rc_src, paths.init_rc_overlay)

    sbin_overlay = paths.overlay_root / "sbin"
    sbin_overlay.mkdir(parents=True, exist_ok=True)

    paths.marker.parent.mkdir(parents=True, exist_ok=True)
    paths.marker.write_text(marker_contents(), encoding="utf-8")
    paths.marker.chmod(0o600)


def cmd_install(args: argparse.Namespace) -> None:
    if os.geteuid() != 0 and not args.dry_run:
        _error("Container install must run as root on the Android host.")

    try:
        wp = WaydroidPaths.discover()
    except FileNotFoundError as exc:
        if args.dry_run:
            print(f"(dry-run) {exc}")
            wp = WaydroidPaths.dry_run_placeholder()
        else:
            _error(str(exc))

    if not wp.mount_overlays:
        msg = (
            "mount_overlays is disabled in waydroid.cfg. Overlay install is unsafe "
            "and may write directly to the system image. Enable overlays, or pass "
            "--accept-no-overlay after reading docs/waydroid/container-install.md."
        )
        if not args.accept_no_overlay and not args.dry_run:
            _error(msg)
        print(f"! WARNING: {msg}")

    apk = Path(args.apk) if args.apk else default_apk()
    if args.build and not args.dry_run:
        repo = Path(__file__).resolve().parents[2]
        env_py = repo / "scripts" / "env.py"
        subprocess.run(
            [str(env_py), sys.executable, str(repo / "build.py"), "-v", "native", "app"],
            check=True,
        )

    if not apk.is_file():
        _error(f"APK not found: {apk}")

    stop_waydroid()

    with tempfile.TemporaryDirectory(prefix="magisk-waydroid-") as tmp:
        staging = Path(tmp)
        payload = build_install_payload(apk, staging)

        _header("Container install (idempotent: re-run overwrites the same paths)")
        deploy_payload(wp, payload, args.dry_run)

    if args.dry_run:
        return

    _header("Next step")
    print("  1. Start Waydroid: waydroid session start")
    print("  2. Run Live setup: ./scripts/waydroid/setup.sh")
    print("  3. Open the Magisk app (stub/full) inside the container.")


def cmd_status(_: argparse.Namespace) -> None:
    try:
        wp = WaydroidPaths.discover()
    except FileNotFoundError as exc:
        _error(str(exc))

    print(f"lib root:        {wp.lib_root}")
    print(f"mount_overlays:  {wp.mount_overlays}")
    print(f"magisk overlay:  {wp.magisk_overlay} ({_path_label(wp.magisk_overlay)})")
    print(f"magisk data:     {wp.magisk_data} ({_path_label(wp.magisk_data)})")
    marker_line = _file_label(wp.marker)
    if marker_line is None:
        print("marker:          missing")
    elif marker_line.startswith("permission denied"):
        print(f"marker:          {marker_line}")
    else:
        print(f"marker:          present ({marker_line})")


def main() -> None:
    parser = argparse.ArgumentParser(description="Magisk Waydroid host installer")
    sub = parser.add_subparsers(dest="command", required=True)

    install = sub.add_parser("install", help="Container install phase")
    install.add_argument("-a", "--apk", help="Magisk APK (default: out/app-*.apk)")
    install.add_argument("-b", "--build", action="store_true", help="run ./build.py native app first")
    install.add_argument(
        "--accept-no-overlay",
        action="store_true",
        help="allow install when mount_overlays=false (see docs)",
    )
    install.add_argument(
        "--dry-run",
        action="store_true",
        help="print paths only; do not write the host filesystem",
    )
    install.set_defaults(func=cmd_install)

    status = sub.add_parser("status", help="show install paths and marker state")
    status.set_defaults(func=cmd_status)

    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
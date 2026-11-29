"""Host environment helpers (sudo caller HOME, adb/SDK, Waydroid session)."""

from __future__ import annotations

import argparse
import os
import pwd
import re
import shutil
import subprocess
import sys
from pathlib import Path

_ANDROID_SDK_DIRS = ("Android/Sdk", "Android/sdk")


def invoking_user_home() -> Path:
    sudo_user = os.environ.get("SUDO_USER")
    if sudo_user:
        try:
            return Path(pwd.getpwnam(sudo_user).pw_dir)
        except KeyError:
            pass
    return Path.home()


def _sdk_adb(sdk_root: Path) -> Path | None:
    adb = sdk_root / "platform-tools" / "adb"
    return adb if adb.is_file() else None


def discover_android_sdk_home() -> Path | None:
    for key in ("ANDROID_HOME", "ANDROID_SDK_ROOT"):
        if raw := os.environ.get(key):
            root = Path(raw)
            if root.is_dir():
                return root
    if os.geteuid() == 0 and os.environ.get("SUDO_USER"):
        home = invoking_user_home()
        for sub in _ANDROID_SDK_DIRS:
            root = home / sub
            if root.is_dir() and _sdk_adb(root):
                return root
    return None


def resolve_adb() -> Path | None:
    if adb_env := os.environ.get("ADB"):
        adb_bin = Path(adb_env)
        if adb_bin.is_file():
            return adb_bin
    sdk = discover_android_sdk_home()
    if sdk and (adb := _sdk_adb(sdk)):
        return adb
    if adb := shutil.which("adb"):
        return Path(adb)
    return None


def apply_sudo_caller_env() -> None:
    """Restore invoking user's adb/SDK env when running under sudo."""
    if os.geteuid() != 0 or not os.environ.get("SUDO_USER"):
        return
    home = invoking_user_home()
    os.environ["HOME"] = str(home)
    os.environ["USER"] = os.environ["SUDO_USER"]
    os.environ["LOGNAME"] = os.environ["SUDO_USER"]
    adbkey = home / ".android" / "adbkey"
    if adbkey.is_file() and "ADB_VENDOR_KEYS" not in os.environ:
        os.environ["ADB_VENDOR_KEYS"] = str(adbkey)
    sdk = discover_android_sdk_home()
    if sdk:
        for key in ("ANDROID_HOME", "ANDROID_SDK_ROOT"):
            os.environ.setdefault(key, str(sdk))
        platform_tools = str(sdk / "platform-tools")
        path = os.environ.get("PATH", "")
        if platform_tools not in path.split(os.pathsep):
            os.environ["PATH"] = f"{platform_tools}{os.pathsep}{path}"


def print_shell_exports() -> None:
    if os.geteuid() != 0 or not os.environ.get("SUDO_USER"):
        return
    apply_sudo_caller_env()
    for key in ("HOME", "USER", "LOGNAME", "ANDROID_HOME", "ANDROID_SDK_ROOT", "ADB_VENDOR_KEYS", "PATH"):
        if val := os.environ.get(key):
            escaped = val.replace("'", "'\\''")
            print(f"export {key}='{escaped}'")


def _waydroid_status() -> str:
    try:
        proc = subprocess.run(
            ["waydroid", "status"],
            capture_output=True,
            text=True,
            check=False,
        )
    except FileNotFoundError:
        return ""
    return proc.stdout if proc.returncode == 0 else proc.stdout + proc.stderr


def _status_running(section: str, text: str) -> bool:
    return bool(re.search(rf"{section}:[ \t]*RUNNING", text))


def ensure_waydroid_ready(*, strict_session: bool) -> int:
    if not shutil.which("waydroid"):
        return 0
    text = _waydroid_status()
    if not _status_running("Container", text):
        print("! Waydroid container is not running.", file=sys.stderr)
        return 1
    if not _status_running("Session", text):
        print("* Session stopped — starting session (needed for adb)", file=sys.stderr)
        proc = subprocess.run(["waydroid", "session", "start"], check=False)
        if proc.returncode != 0:
            if strict_session:
                print(
                    "! waydroid session start failed; check waydroid status and retry.",
                    file=sys.stderr,
                )
                return 1
            return 0
    subprocess.run(
        ["waydroid", "adb", "connect"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    return 0


def main() -> None:
    parser = argparse.ArgumentParser(description="Waydroid host environment helpers")
    parser.add_argument(
        "--print-shell-exports",
        action="store_true",
        help="print bash exports for sudo caller env (for setup.sh)",
    )
    parser.add_argument(
        "--ensure-waydroid",
        action="store_true",
        help="check container/session before live setup",
    )
    parser.add_argument(
        "--lenient-session",
        action="store_true",
        help="do not fail if session start fails (bootstrap recovery)",
    )
    args = parser.parse_args()
    if args.print_shell_exports:
        print_shell_exports()
        return
    if args.ensure_waydroid:
        raise SystemExit(ensure_waydroid_ready(strict_session=not args.lenient_session))
    parser.print_help()
    raise SystemExit(2)


if __name__ == "__main__":
    main()
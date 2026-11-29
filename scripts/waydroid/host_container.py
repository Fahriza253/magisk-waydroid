"""Run commands inside the Waydroid LXC from the Linux host."""

from __future__ import annotations

import os
import shutil
import subprocess
from pathlib import Path

WAYDROID_LXC = Path("/var/lib/waydroid/lxc")
WAYDROID_CONTAINER = "waydroid"
ADB_TIMEOUT_SEC = 120


def container_ready() -> bool:
    return (WAYDROID_LXC / WAYDROID_CONTAINER).is_dir()


def lxc_attach_cmd(inner: list[str]) -> list[str] | None:
    if not shutil.which("lxc-attach") or not container_ready():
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


def run_in_container(
    inner: list[str],
    *,
    verbose: bool = True,
    timeout: float | None = None,
) -> subprocess.CompletedProcess[str]:
    cmd = lxc_attach_cmd(inner)
    if cmd is None:
        raise RuntimeError("lxc-attach is unavailable or Waydroid container path is missing")
    return subprocess.run(
        [str(c) for c in cmd],
        stdout=None if verbose else subprocess.DEVNULL,
        stderr=None if verbose else subprocess.DEVNULL,
        timeout=timeout,
        check=False,
        text=True,
    )


def main(argv: list[str] | None = None) -> int:
    import sys

    argv = list(sys.argv[1:] if argv is None else argv)
    if not argv:
        print("usage: host_container.py <command> [args...]", file=sys.stderr)
        return 2
    try:
        proc = run_in_container(argv)
    except RuntimeError as exc:
        print(f"! {exc}", file=sys.stderr)
        return 1
    return proc.returncode


if __name__ == "__main__":
    raise SystemExit(main())
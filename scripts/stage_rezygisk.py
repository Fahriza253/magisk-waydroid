#!/usr/bin/env python3
"""Stage ReZygisk binaries for Waydroid Bundled Zygisk (x86 / x86_64)."""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
REZYGISK_ROOT = REPO_ROOT / "native" / "src" / "external" / "rezygisk"
OUT_ROOT = REPO_ROOT / "native" / "out" / "rezygisk"

ARCH_MAKE = {"x86_64": "x86_64", "x86": "x86"}


def ndk_path() -> Path:
    sdk = Path(os.environ.get("ANDROID_HOME", Path.home() / "Android" / "Sdk"))
    ndk = sdk / "ndk" / "magisk"
    if not (ndk / "ONDK_VERSION").is_file():
        raise SystemExit(
            'Magisk NDK missing; run "./build.py ndk" before staging ReZygisk.'
        )
    return ndk


def ndk_toolchain(ndk: Path) -> Path:
    """ReZygisk common.mk hard-codes linux-x86_64; ONDK matches the host instead."""
    prebuilt = ndk / "toolchains" / "llvm" / "prebuilt"
    if not prebuilt.is_dir():
        raise SystemExit(f"NDK llvm prebuilt directory missing: {prebuilt}")
    hosts = sorted(p for p in prebuilt.iterdir() if p.is_dir())
    for host in hosts:
        if (host / "bin" / "clang").is_file():
            return host
    raise SystemExit(
        f"No host clang found under {prebuilt} (found: {', '.join(p.name for p in hosts) or 'none'})"
    )


def build_arch(build_type: str, arch: str, ndk: Path, toolchain: Path) -> None:
    build_dir = REZYGISK_ROOT / "build"
    env = {
        **os.environ,
        "NDK_PATH": str(ndk),
        "TOOLCHAIN": str(toolchain),
    }
    for component in ("loader", "zygiskd"):
        subprocess.run(
            [
                "make",
                "-C",
                str(REZYGISK_ROOT / component),
                f"BUILD_TYPE={build_type}",
                f"ARCH={arch}",
                f"BUILD_DIR={build_dir}",
                f"NDK_PATH={ndk}",
                f"TOOLCHAIN={toolchain}",
                "arch",
            ],
            check=True,
            env=env,
        )


def stage_arch(build_type: str, abi: str) -> None:
    arch = ARCH_MAKE[abi]
    obj = REZYGISK_ROOT / "build" / "obj" / build_type
    loader = obj / "loader" / arch / "stripped"
    zygiskd = obj / "zygiskd" / arch / "zygiskd"
    dest = OUT_ROOT / abi
    if dest.exists():
        shutil.rmtree(dest)

    bin_dir = dest / "bin"
    bin_dir.mkdir(parents=True)

    if abi == "x86_64":
        shutil.copy2(zygiskd, bin_dir / "zygiskd64")
        shutil.copy2(loader / "libzygisk_ptrace.so", bin_dir / "zygisk-ptrace64")
        lib_dir = dest / "lib64"
        lib_dir.mkdir(parents=True)
        shutil.copy2(loader / "libzygisk.so", lib_dir / "libzygisk.so")
        (lib_dir / "libzygisk.so").chmod(0o644)
    else:
        shutil.copy2(zygiskd, bin_dir / "zygiskd32")
        shutil.copy2(loader / "libzygisk_ptrace.so", bin_dir / "zygisk-ptrace32")
        lib_dir = dest / "lib"
        lib_dir.mkdir(parents=True)
        shutil.copy2(loader / "libzygisk.so", lib_dir / "libzygisk.so")
        (lib_dir / "libzygisk.so").chmod(0o644)

    for f in bin_dir.iterdir():
        f.chmod(0o755)

    print(f"Staged Bundled Zygisk payload: {dest}")


def main() -> None:
    build_type = "release" if "--release" in sys.argv else "debug"
    ndk = ndk_path()
    toolchain = ndk_toolchain(ndk)
    print(f"ReZygisk NDK toolchain: {toolchain}")
    for abi in ARCH_MAKE:
        build_arch(build_type, ARCH_MAKE[abi], ndk, toolchain)
        stage_arch(build_type, abi)


if __name__ == "__main__":
    main()
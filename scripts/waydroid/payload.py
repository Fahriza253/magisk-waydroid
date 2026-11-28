"""Extract Magisk payload for Waydroid container install."""

from __future__ import annotations

import shutil
import zipfile
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]

# Primary target; include x86 companion when present in the APK.
APK_LIBS = {
    "magisk": "lib/x86_64/libmagisk.so",
    "magisk32": "lib/x86/libmagisk.so",
    "magiskpolicy": "lib/x86_64/libmagiskpolicy.so",
    "magiskboot": "lib/x86_64/libmagiskboot.so",
    "magiskinit": "lib/x86_64/libmagiskinit.so",
    "busybox": "lib/x86_64/libbusybox.so",
}

ASSET_SCRIPTS = (
    "util_functions.sh",
    "boot_patch.sh",
    "app_functions.sh",
    "module_installer.sh",
)

NATIVE_BINARIES = ("magiskboot", "magiskinit")


def default_apk() -> Path:
    for name in ("app-release.apk", "app-debug.apk"):
        path = REPO_ROOT / "out" / name
        if path.is_file():
            return path
    raise FileNotFoundError("No Magisk APK in out/; pass --apk or run ./build.py app")


def extract_apk_payload(apk: Path, dest: Path) -> dict[str, Path]:
    dest.mkdir(parents=True, exist_ok=True)
    outputs: dict[str, Path] = {}

    with zipfile.ZipFile(apk) as zf:
        names = set(zf.namelist())
        for out_name, entry in APK_LIBS.items():
            if entry not in names:
                continue
            target = dest / out_name
            target.write_bytes(zf.read(entry))
            target.chmod(0o755)
            outputs[out_name] = target

        for script in ASSET_SCRIPTS:
            entry = f"assets/{script}"
            if entry not in names:
                continue
            target = dest / script
            target.write_bytes(zf.read(entry))
            target.chmod(0o755)
            outputs[script] = target

        _extract_rezygisk_assets(zf, dest, outputs)

    _copy_native_fallback(dest, outputs)
    if "magisk" not in outputs:
        raise RuntimeError(f"APK {apk} has no x86_64 libmagisk.so")
    return outputs


def _extract_rezygisk_assets(
    zf: zipfile.ZipFile, dest: Path, outputs: dict[str, Path]
) -> None:
    prefix = "assets/rezygisk/"
    for name in zf.namelist():
        if not name.startswith(prefix) or name.endswith("/"):
            continue
        rel = name[len(prefix) :]
        target = dest / "rezygisk" / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(zf.read(name))
        if "/bin/" in rel:
            target.chmod(0o755)
        outputs[f"rezygisk/{rel}"] = target


def _copy_native_fallback(dest: Path, outputs: dict[str, Path]) -> None:
    arch_out = REPO_ROOT / "native" / "out" / "x86_64"
    for name in NATIVE_BINARIES:
        if name in outputs:
            continue
        src = arch_out / name
        if src.is_file():
            target = dest / name
            shutil.copy2(src, target)
            target.chmod(0o755)
            outputs[name] = target
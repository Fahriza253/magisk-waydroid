"""Waydroid host paths for Container install."""

from __future__ import annotations

import configparser
import os
from dataclasses import dataclass
from pathlib import Path


MARKER_VERSION_LINE = "version=1"
MARKER_REL = Path("adb/magisk/waydroid_target")


@dataclass(frozen=True)
class WaydroidPaths:
    lib_root: Path
    overlay_root: Path
    magisk_overlay: Path
    init_rc_overlay: Path
    data_root: Path
    magisk_data: Path
    marker: Path
    mount_overlays: bool

    @property
    def config_file(self) -> Path:
        return self.lib_root / "waydroid.cfg"

    @classmethod
    def discover(cls, lib_root: Path | None = None) -> WaydroidPaths:
        root = lib_root or Path("/var/lib/waydroid")
        cfg_path = root / "waydroid.cfg"
        if not cfg_path.is_file():
            raise FileNotFoundError(
                f"Waydroid not initialized (missing {cfg_path}). Install Waydroid first."
            )

        cfg = configparser.ConfigParser()
        cfg.read(cfg_path)
        mount_overlays = False
        if cfg.has_section("waydroid") and cfg.has_option("waydroid", "mount_overlays"):
            mount_overlays = cfg.get("waydroid", "mount_overlays").strip().lower() == "true"

        data_home = _xdg_data_home(root)
        return cls._from_layout(root, data_home, mount_overlays)

    @classmethod
    def dry_run_placeholder(
        cls,
        *,
        lib_root: Path | None = None,
        data_home: Path | None = None,
    ) -> WaydroidPaths:
        """Paths for --dry-run when waydroid.cfg is missing (no writes)."""
        root = lib_root or Path("/var/lib/waydroid")
        home = data_home or Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
        return cls._from_layout(root, home, mount_overlays=False)

    @classmethod
    def _from_layout(
        cls,
        lib_root: Path,
        data_home: Path,
        mount_overlays: bool,
    ) -> WaydroidPaths:
        data_root = data_home / "waydroid" / "data"
        overlay_root = lib_root / "overlay"
        magisk_overlay = overlay_root / "system" / "etc" / "init" / "magisk"
        init_rc_overlay = overlay_root / "system" / "etc" / "init" / "magisk-waydroid.rc"
        magisk_data = data_root / "adb" / "magisk"
        marker = magisk_data / "waydroid_target"
        return cls(
            lib_root=lib_root,
            overlay_root=overlay_root,
            magisk_overlay=magisk_overlay,
            init_rc_overlay=init_rc_overlay,
            data_root=data_root,
            magisk_data=magisk_data,
            marker=marker,
            mount_overlays=mount_overlays,
        )


def _invoking_user_home() -> Path:
    sudo_user = os.environ.get("SUDO_USER")
    if sudo_user:
        try:
            import pwd

            return Path(pwd.getpwnam(sudo_user).pw_dir)
        except KeyError:
            pass
    return Path.home()


def _xdg_data_home(lib_root: Path) -> Path:
    session_cfg = lib_root / "session.cfg"
    if session_cfg.is_file():
        cfg = configparser.ConfigParser()
        cfg.read(session_cfg)
        if cfg.has_section("session") and cfg.has_option("session", "xdg_data_home"):
            return Path(cfg.get("session", "xdg_data_home"))
    if data_home := os.environ.get("XDG_DATA_HOME"):
        return Path(data_home)
    return _invoking_user_home() / ".local/share"


def marker_contents(abi: str = "x86_64") -> str:
    return f"{MARKER_VERSION_LINE}\nabi={abi}\n"
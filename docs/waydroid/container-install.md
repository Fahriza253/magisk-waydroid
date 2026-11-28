# Host installer — Container install

**Container install** deploys Magisk on the **Android host** into Waydroid’s overlay
and the container’s `/data/adb/magisk` mirror. It is separate from **Live setup**
(`scripts/waydroid/setup.sh`).

## Prerequisites

- Vanilla **x86_64** Waydroid on Linux with `mount_overlays=true` in
  `/var/lib/waydroid/waydroid.cfg` (recommended).
- Magisk APK in `out/` or passed with `-a`.
- Run as **root** on the host.

## Install (idempotent)

Re-running `install` overwrites the same overlay and data paths safely.

```bash
sudo ./scripts/waydroid/install install
# optional: sudo ./scripts/waydroid/install install -b -a out/app-release.apk
```

What it does:

1. Stops the Waydroid session if running.
2. Copies **x86_64** natives (and **x86** `magisk32` when bundled), **Bundled Zygisk**
   (ReZygisk) payloads when present in the APK, and shell assets into
   `overlay/system/etc/init/magisk/`.
3. Mirrors the same tree into `~/.local/share/waydroid/data/adb/magisk/` (or session
   `xdg_data_home`).
4. Writes **`/data/adb/magisk/waydroid_target`** on the host data mirror (`version=1`).
5. Installs `magisk-waydroid.rc` init hooks (`post-fs-data`, `boot-complete`) with
   `magiskpolicy --live` in the post-fs-data script.

## `mount_overlays` disabled

If `mount_overlays=false`, the installer **refuses** unless you pass
`--accept-no-overlay`. That path can mutate the system image directly and may not
survive OTA image upgrades. Prefer enabling overlays.

## After install

```bash
waydroid session start
sudo ./scripts/waydroid/setup.sh    # Live setup (root via lxc-attach; requires lxc-utils)
```

Open the Magisk app; it should report **Waydroid container** mode (marker present)
and hide boot-image install options.

## Status

```bash
sudo ./scripts/waydroid/install status
```

## Operator playbook

For v1 validation (install checklist, uninstall, image upgrade, WaydroidSU
migration), see [release-playbook.md](release-playbook.md).
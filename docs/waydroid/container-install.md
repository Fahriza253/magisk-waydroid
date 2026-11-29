# Container install (host)

**In short:** run the installer on Linux as root. It copies Magisk into Waydroid’s overlay and writes a small marker file so the Magisk app knows it is on Waydroid.

This step is separate from **live setup** (`setup.sh`), which starts the Magisk daemon after Android is already running.

**Overview:** [README.md](README.md)

## Before you start

- Vanilla **x86_64** Waydroid on Linux.
- `mount_overlays=true` in `/var/lib/waydroid/waydroid.cfg` (strongly recommended).
- A Magisk APK in `out/` or pass `-a /path/to.apk`.
- Run as **root on the host** (`sudo`).

## Install (safe to run again)

```bash
sudo ./scripts/waydroid/install install
# optional: sudo ./scripts/waydroid/install install -b -a out/app-release.apk
```

What happens:

1. Stops Waydroid if it is running.
2. Copies **x86_64** binaries (and **x86** `magisk32` when the APK includes them), ReZygisk files when present, and shell assets into the overlay.
3. Mirrors the same tree under the host Waydroid data directory (e.g. `~/.local/share/waydroid/data/adb/magisk/`).
4. Writes the **Waydroid target marker** (`waydroid_target` with `version=1`).
5. Adds init scripts so Magisk starts on later Android boots (`post-fs-data` and boot complete).

## If overlays are turned off

With `mount_overlays=false`, the installer **stops** unless you pass `--accept-no-overlay`. That mode can edit the system image directly and may break on image upgrades. Prefer keeping overlays enabled.

## Next step

```bash
waydroid session start
sudo ./scripts/waydroid/setup.sh    # live setup; needs lxc-utils for root inside the container
```

Open the Magisk app. It should say **Waydroid container** and hide phone-style boot flashing.

## Check install

```bash
sudo ./scripts/waydroid/install status
```

## Full validation checklist

See [release-playbook.md](release-playbook.md).
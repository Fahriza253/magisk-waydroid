# Waydroid Live setup

**Live setup** starts Magisk without **magiskinit**: Magisk tmpfs, boot triggers,
and the daemon run after Android init is already up (see **GLOSSARY**).

## Flow

1. **Container install** (see [container-install.md](container-install.md)) deploys binaries under
   `/data/adb/magisk` and writes the **Waydroid target marker**.
2. **Live setup** (this document) runs once after install or container restart:

   ```bash
   # On the Linux host (Waydroid session running; adb connected)
   waydroid adb connect
   # Live setup needs root inside the container (lxc-attach). Use sudo on the host:
   sudo ./scripts/waydroid/setup.sh

   # AVD surrogate with APK bundle (development / CI)
   ./build.py waydroid-live --from-cwd --write-marker path/to/magisk.apk
   ```

3. Open the Magisk app in the container for modules and superuser settings.

## Troubleshooting

### `adb: device unauthorized` during `sudo ./scripts/waydroid/setup.sh`

`sudo` runs adb as **root** with a different key than your normal user. The host
installer script restores your `HOME`, SDK `PATH`, and `ADB_VENDOR_KEYS` when
invoked via sudo. Before retrying:

```bash
waydroid session start
waydroid adb connect
adb devices          # must show the container as `device`, not `unauthorized`
sudo ./scripts/waydroid/setup.sh
```

If you previously ran `sudo adb`, reset the server: `adb kill-server`, then
`waydroid adb connect` as your user and run setup again.

### `su` / `magisk` not found after setup

Live setup did not finish (often the unauthorized adb case above). Until setup
succeeds, `adb shell` is unprivileged and `/data/adb/magisk` is not usable.
Re-run container install if binaries are missing, then live setup:

```bash
sudo ./scripts/waydroid/install install
sudo ./scripts/waydroid/setup.sh
```

## Stop and reinstall

Live setup is reversible without flashing boot images:

```bash
./scripts/waydroid/stop.sh          # magisk --stop in container
./scripts/waydroid/setup.sh         # Live setup again
```

To replace binaries, re-run **Container install** on the host, then `setup.sh`
again. Do not use **Boot-image install** inside the container.

## Preinit on containers

After a Waydroid session or container reboot, `waydroid-post-fs-data.sh` recreates
**MAGISKTMP** (`/sbin` or `/debug_ramdisk`) from `/data/adb/magisk` so `magiskd` and
Bundled Zygisk survive without re-running **Live setup**. Re-run container install once
if your overlay predates `live_setup_core.sh` on `/system/etc/init/magisk/`.

Waydroid targets often have no block **preinit** device. `env_check` skips the
preinit block requirement when the **Waydroid target marker** is present. The
app treats env fix code `2` as a normal additional setup on Waydroid, not a full
reflash.
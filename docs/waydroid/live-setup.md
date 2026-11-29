# Live setup

**In short:** after **container install**, run `setup.sh` once (or again when binaries change) to start Magisk while Android is already running. Waydroid has no bootloader step like a phone.

**Overview:** [README.md](README.md) · **Install files first:** [container-install.md](container-install.md)

## Steps

1. **Container install** on the host (see [container-install.md](container-install.md)).
2. **Live setup** with the session running:

   ```bash
   waydroid adb connect
   sudo ./scripts/waydroid/setup.sh
   ```

   For developers testing on an AVD instead of Waydroid:

   ```bash
   ./build.py waydroid-live --from-cwd --write-marker path/to/magisk.apk
   ```

3. Open the Magisk app for modules and superuser settings.

## Logs and timeouts

- By default you see verbose output from the host (`adb`, container stderr). Use `--quiet` to reduce noise.
- Inside the container: `/data/adb/magisk/waydroid-live-setup.log`
- Host `adb` steps time out after **120 seconds** if the device is offline or unauthorized.

On a **running** container (`sys.boot_completed=1`), live setup sets `WAYDROID_LIVE_SETUP` so
`magisk --post-fs-data` skips full module remount (often 30–40 seconds) and finishes in a few
seconds. Modules are fully reconciled on the next **container reboot** (`adb reboot` or init
hooks). Rebuild natives after pulling this change: `./build.py native app`.

If setup is slow after a good container install, check that the **Waydroid target marker** exists (fast path).

After `waydroid session stop`, try `sudo ./scripts/waydroid/bootstrap.sh` instead of a full live setup, unless you changed binaries.

## Troubleshooting

### `adb: device unauthorized` when using `sudo`

`sudo` uses a different adb identity than your user. The installer tries to preserve your `HOME` and `ADB_VENDOR_KEYS`. Before retrying:

```bash
waydroid session start
waydroid adb connect
adb devices          # must show `device`, not `unauthorized`
sudo ./scripts/waydroid/setup.sh
```

If you ran `sudo adb` earlier: `adb kill-server`, then connect again as your user.

### `su` or `magisk` missing after setup

Setup probably did not finish (often the unauthorized adb case). Until it succeeds, shell is unprivileged.

```bash
sudo ./scripts/waydroid/install install
sudo ./scripts/waydroid/setup.sh
```

## Stop and redo

```bash
./scripts/waydroid/stop.sh          # magisk --stop in the container
sudo ./scripts/waydroid/setup.sh    # live setup again
```

To replace binaries: run **container install** again, then `setup.sh`. Do not use **boot-image install** in the container.

## Everyday use

On each Android boot, init runs hooks that recreate Magisk tmpfs and start `magiskd` (including ReZygisk when enabled).

You should **not** need `setup.sh` on every `waydroid session start` after the first successful install + setup.

**Important:** `waydroid session stop` / `start` does **not** re-run `post-fs-data`. If root disappears after starting a session:

```bash
waydroid session start
sudo ./scripts/waydroid/bootstrap.sh
```

Or `adb reboot` inside the container.

After pulling code changes: `./build.py native app`, then container install + live setup again.

Waydroid often has no block **preinit** device; `env_check` may skip preinit steps that phones use. That is expected on container targets.

The Magisk app may offer extra “environment” setup on Waydroid. That is normal here—not a prompt to patch a boot image.

Magisk runtime files under `/data/adb/magisk/ontmp` persist on disk across reboots.
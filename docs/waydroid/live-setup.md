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

## Stop and reinstall

Live setup is reversible without flashing boot images:

```bash
./scripts/waydroid/stop.sh          # magisk --stop in container
./scripts/waydroid/setup.sh         # Live setup again
```

To replace binaries, re-run **Container install** on the host, then `setup.sh`
again. Do not use **Boot-image install** inside the container.

## Preinit on containers

Waydroid targets often have no block **preinit** device. `env_check` skips the
preinit block requirement when the **Waydroid target marker** is present. The
app treats env fix code `2` as a normal additional setup on Waydroid, not a full
reflash.
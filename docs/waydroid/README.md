# Magisk on Waydroid — start here

This fork runs Magisk inside [Waydroid](https://waydro.id/) on Linux. It does **not** patch a phone boot image. You install files from the Linux host, then start Magisk inside the container.

**Primary target:** vanilla **x86_64** Waydroid on Linux.

## What you need

- Linux with Waydroid already working (Android starts, `waydroid shell` works).
- `mount_overlays=true` in `/var/lib/waydroid/waydroid.cfg` (recommended).
- A Magisk APK from this repo (`out/app-release.apk` or `app-debug.apk`).
- Root on the **Linux host** (`sudo`) for install scripts — not the same as root inside Android until setup finishes.

## Install in three steps

```bash
# 1. Put Magisk files into the container (host, from repo root)
sudo ./scripts/waydroid/install install

# 2. Start Waydroid
waydroid session start

# 3. Start the Magisk daemon inside the container
sudo ./scripts/waydroid/setup.sh
```

Then open the Magisk app in Waydroid. It should show **Waydroid container** mode (not “patch boot image”).

Turn on **Zygisk** in Magisk settings if you need Zygisk modules. On Waydroid this fork uses **ReZygisk** (bundled), not stock Magisk Zygisk alone.

## After a session stop

Stopping Waydroid (`waydroid session stop`) does not always re-run Magisk boot hooks. If `su` or `magisk` disappears after `session start`, run:

```bash
waydroid session start
sudo ./scripts/waydroid/bootstrap.sh
```

Or reboot inside the container (`adb reboot`).

## More detail

| Topic | Doc |
|-------|-----|
| Full install options and `status` | [container-install.md](container-install.md) |
| Live setup, adb, troubleshooting | [live-setup.md](live-setup.md) |
| Checklist before you call a build “ready” | [release-playbook.md](release-playbook.md) |
| ReZygisk / Zygisk layout | [bundled-zygisk.md](bundled-zygisk.md) |
| Shared vocabulary | [GLOSSARY.md](../../GLOSSARY.md) |

## Build the APK yourself

See [build.md](../build.md). One-time setup: `./build.py ndk`, then `./build.py all`.
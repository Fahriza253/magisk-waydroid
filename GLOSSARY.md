# Magisk on Waydroid

Magisk adapted to run inside **Waydroid** Android containers on Linux hosts, with **x86_64** as the primary target architecture.

## Installation model

**Boot-image install**:
The stock Magisk path that patches a device **Boot image** and flashes it via the bootloader.
_Avoid_: Direct install (on Waydroid), ramdisk flash

**Container install**:
Installing Magisk in a **Waydroid container** by injecting binaries and init hooks without patching a **Boot image**.
_Avoid_: Live patching, overlay hack

**Host installer**:
A tool on the Linux host under `scripts/waydroid/`: `install` performs **Container install** (overlay, init hooks, **Waydroid target marker**); `setup.sh` runs **Live setup** inside the container.
_Avoid_: wsu-only workflow, manual script (as a product name)

**Live setup**:
Starting the Magisk daemon and triggers after Android **init** is already running, mimicking early-boot stages without **magiskinit**. On **Waydroid container** targets, the host runs `scripts/waydroid/setup.sh` (or `build.py waydroid-live` on an AVD surrogate) after **Container install**.
_Avoid_: fix_env (in user-facing docs)

## Runtime environment

**Waydroid container**:
The LXC-backed Android userland that shares the host kernel and has no separate bootloader or boot partition.
_Avoid_: Emulator, VM, chroot (as synonyms for this product)

**Android host**:
The Linux system that runs **Waydroid** (binder, loop devices, overlay paths).
_Avoid_: Host OS, bare metal (when meaning only Waydroid)

**Magisk tmpfs**:
The temporary mount where Magisk exposes its applets during early service stages (historically `/sbin`, on newer Android `${MAGISKTMP}`).
_Avoid_: sbin folder, magisk folder

## Zygisk

**Built-in Zygisk**:
Zygisk implemented inside upstream Magisk’s native **zygisk** hooks.
_Avoid_: Official Zygisk, stock Zygisk

**Bundled Zygisk**:
A standalone Zygisk implementation (ReZygisk) shipped with this fork and used instead of **Built-in Zygisk** on **Waydroid container** targets.
_Avoid_: Zygisk Next, Kitsune Zygisk

## Fork workflow

**Upstream sync branch**:
A long-lived git branch used to merge releases from upstream Magisk before selective integration into Waydroid development work.
_Avoid_: sync branch, master mirror

**Waydroid target marker**:
A marker file at **`/data/adb/magisk/waydroid_target`** written by the **Host installer**. The file uses line-oriented `key=value` text; a line **`version=1`** must be present for the marker to be valid. When valid, the Magisk app, shell (`app_init`), and native (`magisk --waydroid-mode`) all report **Waydroid container** mode and block **Boot-image install** paths. Secondary heuristics may inform UI messaging only and must not enable container install mode without this marker.
_Avoid_: waydroid flag, container marker
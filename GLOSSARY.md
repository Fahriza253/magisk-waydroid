# Magisk on Waydroid — glossary

Plain names for concepts used in docs and issues. When a term appears in bold below, use that wording in new docs.

This fork targets **Waydroid** on Linux (**x86_64** first). It is not the same as installing Magisk on a phone.

## Installation model

**Boot-image install**  
The normal Magisk path: patch the device **boot** partition and flash it from the bootloader.  
_Avoid:_ direct install (on Waydroid), ramdisk flash

**Container install**  
Install Magisk in a **Waydroid container** by copying binaries and init hooks on the host. No boot partition is patched.  
_Avoid:_ live patching, overlay hack

**Host installer**  
Scripts on the Linux host under `scripts/waydroid/`. `install` does **container install**; `setup.sh` runs **live setup** inside the container.  
_Avoid:_ wsu-only workflow, manual script (as a product name)

**Live setup**  
Start Magisk **after** Android is already running (no **magiskinit** on the boot path). On Waydroid, the host runs `scripts/waydroid/setup.sh` after **container install**.  
_Avoid:_ fix_env (in user-facing docs)

## Runtime environment

**Waydroid container**  
The LXC Android environment Waydroid runs. It shares the host kernel and has no separate bootloader or boot partition.  
_Avoid:_ emulator, VM, chroot (as synonyms for this product)

**Android host**  
The Linux machine that runs Waydroid (binder, loop devices, overlay paths).  
_Avoid:_ host OS, bare metal (when you only mean Waydroid)

**Magisk tmpfs**  
A temporary mount where Magisk exposes its tools during early boot stages (often `/sbin` on older Android, or `${MAGISKTMP}` on newer).  
_Avoid:_ sbin folder, magisk folder

## Zygisk

**Built-in Zygisk**  
Zygisk implemented inside upstream Magisk’s own native hooks.  
_Avoid:_ official Zygisk, stock Zygisk

**Bundled Zygisk**  
ReZygisk shipped with this fork and used **instead of** built-in Zygisk on **Waydroid container** targets.  
_Avoid:_ Zygisk Next, Kitsune Zygisk

## Fork workflow

**Upstream sync branch**  
Git branch `upstream-sync`: merge new upstream Magisk releases here, then merge selectively into `dev`.  
_Avoid:_ sync branch, master mirror

**Waydroid target marker**  
File `/data/adb/magisk/waydroid_target` with a line `version=1`. The **host installer** creates it. When valid, the app and `magisk` know they are on a **Waydroid container** and block **boot-image install**. Heuristics alone must not turn on container mode without this file.  
_Avoid:_ waydroid flag, container marker
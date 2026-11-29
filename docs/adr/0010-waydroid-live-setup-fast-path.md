# Waydroid host live setup fast `post-fs-data`

Status: accepted

During **live setup** on an already-booted Waydroid container, the host pushes scripts and runs `live_setup.sh` as root (`lxc-attach` or adb). The container shell exports **`WAYDROID_LIVE_SETUP=1`** when the Waydroid target marker is valid and `sys.boot_completed=1`.

Magisk’s native daemon (`magisk --post-fs-data`) observes that environment variable together with Waydroid target mode to take a **fast path**: reset the bootloop counter, skip module remount and `post-fs-data.d` common scripts, still initialize the denylist, and start bundled Zygisk. Full module reconciliation happens on a **container reboot**, not on every host re-run of live setup.

**Related shell assets:** `scripts/waydroid/waydroid_runtime.sh` (container) sets the variable; `native/src/core/bootstages.rs` implements the fast path.

**Bootloop safe mode:** Counter-based safe mode is suppressed only for this live-quick path, and when Waydroid replays `post-fs-data` while `sys.boot_completed=1` (session restart). Cold-boot bootloops on Waydroid still increment the counter normally.
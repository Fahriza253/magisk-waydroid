#!/usr/bin/env bash
#####################################################################
# Re-run Magisk boot hooks in the running container (recovery only).
# Normal use: fix install once, then rely on init hooks after reboot.
#####################################################################
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  exec sudo -E "$(readlink -f "$0")" "$@"
fi

HOOK=/data/adb/magisk/waydroid-post-fs-data.sh
BOOT=/data/adb/magisk/waydroid-boot-complete.sh

if ! command -v lxc-attach >/dev/null 2>&1 || [ ! -d /var/lib/waydroid/lxc/waydroid ]; then
  echo "! Need lxc-attach and a running Waydroid container." >&2
  exit 1
fi

if ! waydroid status 2>/dev/null | grep -q "Container:[[:space:]]*RUNNING"; then
  echo "! Waydroid container is not running." >&2
  exit 1
fi

if ! waydroid status 2>/dev/null | grep -q "Session:[[:space:]]*RUNNING"; then
  echo "* Session stopped — starting session (needed for adb / UI)"
  waydroid session start || true
fi

if command -v waydroid >/dev/null 2>&1; then
  waydroid adb connect >/dev/null 2>&1 || true
fi

run_in_container() {
  lxc-attach -P /var/lib/waydroid/lxc -n waydroid -- "$@"
}

for f in "$HOOK" "$BOOT"; do
  if ! run_in_container test -x "$f"; then
    echo "! Missing $f — run: sudo ./scripts/waydroid/install install" >&2
    exit 1
  fi
done

echo "* Running Magisk post-fs-data hook"
run_in_container "$HOOK"
echo "* Running Magisk boot-complete hook"
run_in_container "$BOOT"
echo "* Bootstrap done (see /data/adb/magisk/waydroid-boot.log in the container)"
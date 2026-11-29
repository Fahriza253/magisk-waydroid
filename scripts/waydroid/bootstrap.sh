#!/usr/bin/env bash
#####################################################################
# Re-run Magisk boot hooks in the running container (recovery only).
# Normal use: fix install once, then rely on init hooks after reboot.
#####################################################################
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
HOST_PY="$ROOT/scripts/waydroid/host_env.py"
CONTAINER_PY="$ROOT/scripts/waydroid/host_container.py"

if [ "$(id -u)" -ne 0 ]; then
  exec sudo -E "$(readlink -f "$0")" "$@"
fi

eval "$(python3 "$HOST_PY" --print-shell-exports 2>/dev/null || true)"
python3 "$HOST_PY" --ensure-waydroid --lenient-session

if ! python3 -c "import sys; sys.path.insert(0, '${ROOT}/scripts/waydroid'); import host_container; sys.exit(0 if host_container.container_ready() else 1)"; then
  echo "! Need lxc-attach and a running Waydroid container." >&2
  exit 1
fi

HOOK=/data/adb/magisk/waydroid-post-fs-data.sh
BOOT=/data/adb/magisk/waydroid-boot-complete.sh

for f in "$HOOK" "$BOOT"; do
  if ! python3 "$CONTAINER_PY" test -x "$f"; then
    echo "! Missing $f — run: sudo ./scripts/waydroid/install install" >&2
    exit 1
  fi
done

echo "* Running Magisk post-fs-data hook"
python3 "$CONTAINER_PY" "$HOOK"
echo "* Running Magisk boot-complete hook"
python3 "$CONTAINER_PY" "$BOOT"
echo "* Bootstrap done (see /data/adb/magisk/waydroid-boot.log in the container)"
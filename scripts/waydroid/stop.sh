#!/usr/bin/env bash
# Stop Magisk in the container (reversible). Pair with setup.sh for reinstall.
set -euo pipefail
ADB_BIN="${ADB:-adb}"
"$ADB_BIN" shell magisk --stop
echo "- Magisk stopped in container. Re-run scripts/waydroid/setup.sh for Live setup."
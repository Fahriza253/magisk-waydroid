#!/usr/bin/env bash
#####################################################################
# Host installer: Live setup phase (Waydroid container)
#####################################################################
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
HOST_PY="$ROOT/scripts/waydroid/host_env.py"

eval "$(python3 "$HOST_PY" --print-shell-exports 2>/dev/null || true)"
python3 "$HOST_PY" --ensure-waydroid

_QUIET=0
BUILD_ARGS=()
for _arg in "$@"; do
  case "$_arg" in
    -q|--quiet) _QUIET=1 ;;
    *) BUILD_ARGS+=("$_arg") ;;
  esac
done

if [ "$_QUIET" -eq 1 ]; then
  exec "$ROOT/build.py" waydroid-live "${BUILD_ARGS[@]}"
fi
# Show adb push / lxc-attach output; use --quiet to restore the old silent host phase.
exec "$ROOT/build.py" -v waydroid-live "${BUILD_ARGS[@]}"
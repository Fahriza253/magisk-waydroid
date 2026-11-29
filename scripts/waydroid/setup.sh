#!/usr/bin/env bash
#####################################################################
# Host installer: Live setup phase (Waydroid container)
#####################################################################
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

# `sudo ./scripts/waydroid/setup.sh` is required for lxc-attach. Sudo resets HOME/PATH, so adb
# would use root's keyring and show "device unauthorized" unless we restore the caller's env.
if [ "$(id -u)" -eq 0 ] && [ -n "${SUDO_USER:-}" ]; then
  _home="$(getent passwd "$SUDO_USER" | cut -d: -f6 || true)"
  if [ -n "$_home" ]; then
    export HOME="$_home"
    export USER="$SUDO_USER"
    export LOGNAME="$SUDO_USER"
    if [ -f "$_home/.android/adbkey" ]; then
      export ADB_VENDOR_KEYS="${ADB_VENDOR_KEYS:-$_home/.android/adbkey}"
    fi
    if [ -z "${ANDROID_HOME:-}" ] && [ -z "${ANDROID_SDK_ROOT:-}" ]; then
      for _sdk in "$_home/Android/Sdk" "$_home/Android/sdk"; do
        if [ -x "$_sdk/platform-tools/adb" ]; then
          export ANDROID_HOME="$_sdk"
          export ANDROID_SDK_ROOT="$_sdk"
          break
        fi
      done
    fi
    _sdk_root="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
    if [ -n "$_sdk_root" ] && [ -x "$_sdk_root/platform-tools/adb" ]; then
      case ":$PATH:" in
        *":$_sdk_root/platform-tools:"*) ;;
        *) export PATH="$_sdk_root/platform-tools:$PATH" ;;
      esac
    fi
  fi
fi

if command -v waydroid >/dev/null 2>&1; then
  if ! waydroid status 2>/dev/null | grep -q "Container:[[:space:]]*RUNNING"; then
    echo "! Waydroid container is not running." >&2
    exit 1
  fi
  if ! waydroid status 2>/dev/null | grep -q "Session:[[:space:]]*RUNNING"; then
    echo "* Session stopped — starting session (needed for adb)"
    waydroid session start || {
      echo "! waydroid session start failed; check waydroid status and retry." >&2
      exit 1
    }
  fi
  waydroid adb connect >/dev/null 2>&1 || true
fi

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
#!/usr/bin/env bash
#####################################################################
# Host installer: Live setup phase (Waydroid container)
#####################################################################
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

# `sudo install` is required; Live setup only needs adb. Sudo drops the caller's PATH/SDK.
if [ "$(id -u)" -eq 0 ] && [ -n "${SUDO_USER:-}" ]; then
  _home="$(getent passwd "$SUDO_USER" | cut -d: -f6 || true)"
  if [ -n "$_home" ] && [ -z "${ANDROID_HOME:-}" ] && [ -z "${ANDROID_SDK_ROOT:-}" ]; then
    for _sdk in "$_home/Android/Sdk" "$_home/Android/sdk"; do
      if [ -x "$_sdk/platform-tools/adb" ]; then
        export ANDROID_HOME="$_sdk"
        export PATH="$_sdk/platform-tools:$PATH"
        break
      fi
    done
  fi
fi

if command -v waydroid >/dev/null 2>&1; then
  waydroid adb connect >/dev/null 2>&1 || true
fi

exec "$ROOT/build.py" waydroid-live "$@"
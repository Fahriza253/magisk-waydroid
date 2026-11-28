#!/system/bin/sh
# Container early boot: sync staging binaries, live policy, post-fs-data trigger.
MAGISK_STAGING=/system/etc/init/magisk
MAGISKBIN=/data/adb/magisk

mkdir -p "$MAGISKBIN" /data/adb/modules /data/adb/post-fs-data.d /data/adb/service.d
if [ -d "$MAGISK_STAGING" ]; then
  cp -af "$MAGISK_STAGING/." "$MAGISKBIN/"
  chmod 755 "$MAGISKBIN"/* 2>/dev/null
fi

if [ -x "$MAGISKBIN/magiskpolicy" ]; then
  if [ -f /vendor/etc/selinux/precompiled_sepolicy ]; then
    "$MAGISKBIN/magiskpolicy" --load /vendor/etc/selinux/precompiled_sepolicy --live --magisk
  elif [ -f /sepolicy ]; then
    "$MAGISKBIN/magiskpolicy" --load /sepolicy --live --magisk
  else
    "$MAGISKBIN/magiskpolicy" --live --magisk
  fi
fi

CORE="$MAGISK_STAGING/live_setup_core.sh"
if [ -f "$CORE" ]; then
  # shellcheck disable=SC1090
  . "$CORE"
  waydroid_persistent_bootstrap || true
fi

if [ -x "$MAGISKBIN/magisk" ]; then
  "$MAGISKBIN/magisk" --post-fs-data
fi
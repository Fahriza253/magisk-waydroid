#!/system/bin/sh
# Container early boot: sync staging, bootstrap runtime, post-fs-data trigger.
MAGISK_STAGING=/system/etc/init/magisk
MAGISKBIN=/data/adb/magisk
BOOT_LOG=/data/adb/magisk/waydroid-boot.log

log_boot() {
  mkdir -p "$MAGISKBIN" 2>/dev/null
  echo "$(date -u '+%Y-%m-%dT%H:%M:%SZ') $*" >>"$BOOT_LOG"
}

log_boot "post-fs-data start"
mkdir -p "$MAGISKBIN" /data/adb/modules /data/adb/post-fs-data.d /data/adb/service.d
if [ -d "$MAGISK_STAGING" ]; then
  cp -af "$MAGISK_STAGING/." "$MAGISKBIN/"
  chmod 755 "$MAGISKBIN"/* 2>/dev/null
fi

CORE="$MAGISKBIN/live_setup_core.sh"
[ -f "$CORE" ] || CORE="$MAGISK_STAGING/live_setup_core.sh"
if [ ! -f "$CORE" ]; then
  log_boot "missing live_setup_core.sh"
  exit 0
fi

# shellcheck disable=SC1090
. "$CORE"

if waydroid_persistent_bootstrap; then
  log_boot "MAGISKTMP=$MAGISKTMP bootstrap ok"
else
  log_boot "MAGISKTMP bootstrap failed"
  setprop persist.sys.magisk_waydroid_boot_failed 1 2>/dev/null || true
  exit 1
fi

waydroid_apply_live_policy >>"$BOOT_LOG" 2>&1 \
  && log_boot "live policy ok" \
  || log_boot "live policy skipped or failed (non-fatal)"

if [ ! -x "$MAGISKTMP/magisk" ]; then
  log_boot "missing $MAGISKTMP/magisk"
  setprop persist.sys.magisk_waydroid_boot_failed 1 2>/dev/null || true
  exit 1
fi

if "$MAGISKTMP/magisk" --post-fs-data >>"$BOOT_LOG" 2>&1; then
  log_boot "magisk --post-fs-data ok"
  setprop persist.sys.magisk_waydroid_boot_failed 0 2>/dev/null || true
else
  log_boot "magisk --post-fs-data failed"
  setprop persist.sys.magisk_waydroid_boot_failed 1 2>/dev/null || true
  exit 1
fi
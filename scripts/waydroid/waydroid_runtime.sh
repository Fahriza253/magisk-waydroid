############################################
# Waydroid container runtime (MAGISKTMP, live setup, init hooks)
############################################
# Deployed beside live_setup_core.sh under /data/adb/magisk.

WAYDROID_ONTMP=/data/adb/magisk/ontmp
WAYDROID_LIVE_LOG=/data/adb/magisk/waydroid-live-setup.log
WAYDROID_LIVE_QUICK=0

waydroid_marker_present() {
  [ -f /data/adb/magisk/waydroid_target ] \
    && grep -xqF 'version=1' /data/adb/magisk/waydroid_target
}

waydroid_selinux_live_ok() {
  [ -d /sys/fs/selinux ] && [ -f /sys/fs/selinux/load ]
}

waydroid_magisktmp_ready() {
  if [ -d "$WAYDROID_ONTMP/.magisk" ] && [ -x "$WAYDROID_ONTMP/magisk" ]; then
    MAGISKTMP=$WAYDROID_ONTMP
    export MAGISKTMP
    return 0
  fi
  if [ -d /debug_ramdisk/.magisk ] && [ -x /debug_ramdisk/magisk ]; then
    MAGISKTMP=/debug_ramdisk
    export MAGISKTMP
    return 0
  fi
  if [ -d /sbin/.magisk ] && [ -x /sbin/magisk ]; then
    MAGISKTMP=/sbin
    export MAGISKTMP
    return 0
  fi
  return 1
}

waydroid_setup_ontmp() {
  MAGISKTMP=$WAYDROID_ONTMP
  export MAGISKTMP
  mkdir -p "$MAGISKTMP/.magisk/device" "$MAGISKTMP/.magisk/worker"
  if ! mount | grep -q " $MAGISKTMP/.magisk/worker "; then
    mount_tmpfs "$MAGISKTMP/.magisk/worker"
    mount --make-private "$MAGISKTMP/.magisk/worker" 2>/dev/null || true
  fi
  [ -f "$MAGISKTMP/.magisk/config" ] || touch "$MAGISKTMP/.magisk/config"
  install_bins_from_magiskbin
}

waydroid_persistent_bootstrap() {
  MAGISKBIN=/data/adb/magisk
  [ -x "$MAGISKBIN/magisk" ] || return 1

  if waydroid_magisktmp_ready; then
    return 0
  fi

  if waydroid_marker_present; then
    waydroid_setup_ontmp
    return 0
  fi

  resolve_magisktmp

  mkdir -p "$MAGISKTMP/.magisk/device"
  mkdir -p "$MAGISKTMP/.magisk/worker"
  mount_tmpfs "$MAGISKTMP/.magisk/worker"
  mount --make-private "$MAGISKTMP/.magisk/worker" 2>/dev/null || true
  [ -f "$MAGISKTMP/.magisk/config" ] || touch "$MAGISKTMP/.magisk/config"
  install_bins_from_magiskbin
  return 0
}

waydroid_apply_live_policy() {
  waydroid_magisktmp_ready || waydroid_persistent_bootstrap || return 0
  if ! waydroid_selinux_live_ok; then
    return 0
  fi
  [ -x "$MAGISKTMP/magiskpolicy" ] || return 0
  if [ -f /vendor/etc/selinux/precompiled_sepolicy ]; then
    "$MAGISKTMP/magiskpolicy" --load /vendor/etc/selinux/precompiled_sepolicy --live --magisk
  elif [ -f /sepolicy ]; then
    "$MAGISKTMP/magiskpolicy" --load /sepolicy --live --magisk
  else
    "$MAGISKTMP/magiskpolicy" --live --magisk
  fi
  return 0
}

write_waydroid_target_marker() {
  local marker="/data/adb/magisk/waydroid_target"
  mkdir -p /data/adb/magisk 2>/dev/null
  printf 'version=1\n' > "$marker"
  chmod 600 "$marker" 2>/dev/null || true
}

waydroid_live_progress() {
  echo "- $*" >&2
  echo "- $*" >>"$WAYDROID_LIVE_LOG"
}

run_magisk_stage() {
  waydroid_live_progress "run: $*"
  "$@" >>"$WAYDROID_LIVE_LOG" 2>&1 || return 1
}

waydroid_android_booted() {
  [ "$(getprop sys.boot_completed 2>/dev/null)" = "1" ]
}

waydroid_live_prepare() {
  WAYDROID_LIVE_QUICK=0
  : >"$WAYDROID_LIVE_LOG"
  unset WAYDROID_LIVE_SETUP
  if waydroid_marker_present && waydroid_android_booted; then
    export WAYDROID_LIVE_SETUP=1
    waydroid_live_progress "fast post-fs-data enabled (modules reconcile on container reboot)"
  fi
  if waydroid_marker_present && waydroid_magisktmp_ready; then
    WAYDROID_LIVE_QUICK=1
    waydroid_live_progress "fast path: Waydroid marker and MAGISKTMP already ready"
  fi
}

waydroid_live_bootstrap_quick() {
  local write_marker="${1:-0}"
  [ "$write_marker" = "1" ] && write_waydroid_target_marker
  run_magisk_stage "$MAGISKTMP/magisk" --stop || true
}

waydroid_live_bootstrap_container() {
  local write_marker="${1:-0}"
  [ "$write_marker" = "1" ] && write_waydroid_target_marker
  waydroid_live_progress "container install marker present — bootstrapping MAGISKTMP"
  waydroid_persistent_bootstrap || return 1
  touch "$MAGISKTMP/.magisk/live"
  return 0
}
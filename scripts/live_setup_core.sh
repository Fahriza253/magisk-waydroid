############################################
# Shared Magisk live setup (no magiskinit)
############################################
# Used by scripts/avd_setup.sh and scripts/waydroid/live_setup.sh

_load_waydroid_runtime() {
  for d in /data/adb/magisk /data/local/tmp /system/etc/init/magisk; do
    if [ -f "$d/waydroid_runtime.sh" ]; then
      # shellcheck disable=SC1090
      . "$d/waydroid_runtime.sh"
      return 0
    fi
  done
  return 1
}
_load_waydroid_runtime || true

if ! type run_magisk_stage >/dev/null 2>&1; then
  run_magisk_stage() {
    "$@" || return 1
  }
fi
if ! type waydroid_live_progress >/dev/null 2>&1; then
  waydroid_live_progress() {
    :
  }
fi

mount_tmpfs() {
  mv magisk magisk.tmp 2>/dev/null || true
  mount -t tmpfs -o 'mode=0755' magisk $1
  mv magisk.tmp magisk 2>/dev/null || true
}

mount_sbin() {
  mount_tmpfs /sbin
  chcon u:object_r:rootfs:s0 /sbin
}

resolve_magisktmp() {
  MAGISKTMP=/sbin
  if mount | grep -q rootfs; then
    mount -o rw,remount /
    rm -rf /root
    mkdir /root /sbin 2>/dev/null
    chmod 750 /root /sbin
    ln /sbin/* /root 2>/dev/null || true
    mount -o ro,remount /
    mount_sbin
    ln -s /root/* /sbin 2>/dev/null || true
  elif [ -e /sbin ]; then
    mount_sbin
    mkdir -p /dev/sysroot
    block=$(mount | grep ' / ' | awk '{ print $1 }')
    [ "$block" = "/dev/root" ] && block=/dev/block/vda1
    mount -o ro $block /dev/sysroot
    for file in /dev/sysroot/sbin/*; do
      [ ! -e $file ] && break
      if [ -L $file ]; then
        cp -af $file /sbin
      else
        sfile=/sbin/$(basename $file)
        touch $sfile
        mount -o bind $file $sfile
      fi
    done
    umount -l /dev/sysroot
    rm -rf /dev/sysroot
  else
    MAGISKTMP=/debug_ramdisk
    mount_tmpfs /debug_ramdisk
  fi
  export MAGISKTMP
}

install_bins_from_cwd() {
  MAGISKBIN=/data/adb/magisk
  mkdir -p $MAGISKBIN 2>/dev/null
  if [ -f magisk.apk ]; then
    unzip -oj magisk.apk 'assets/*.sh' -d $MAGISKBIN
  fi
  mkdir /data/adb/modules 2>/dev/null
  mkdir /data/adb/post-fs-data.d 2>/dev/null
  mkdir /data/adb/service.d 2>/dev/null

  MAGISK_FILES="magisk magiskpolicy"
  if [ -e /system/bin/linker ] && [ -e /system/bin/linker64 ]; then
    MAGISK_FILES="$MAGISK_FILES magisk32"
  fi

  for file in $MAGISK_FILES; do
    [ -f "./$file" ] || continue
    chmod 755 ./$file
    cp -af ./$file $MAGISKTMP/$file
    cp -af ./$file $MAGISKBIN/$file
  done
  for file in magiskboot magiskinit busybox; do
    [ -f "./$file" ] || continue
    cp -af ./$file $MAGISKBIN/$file
  done
}

install_bins_from_magiskbin() {
  MAGISKBIN=/data/adb/magisk
  MAGISK_FILES="magisk magiskpolicy magisk32"
  for file in $MAGISK_FILES; do
    [ -f "$MAGISKBIN/$file" ] || continue
    chmod 755 "$MAGISKBIN/$file"
    cp -af "$MAGISKBIN/$file" $MAGISKTMP/$file
  done
  ln -sf $MAGISKTMP/magisk $MAGISKTMP/su
  ln -sf $MAGISKTMP/magisk $MAGISKTMP/resetprop
  ln -sf $MAGISKTMP/magiskpolicy $MAGISKTMP/supolicy
}

magisk_live_bootstrap_avd() {
  local mode="${1:-cwd}"
  resolve_magisktmp

  mkdir -p $MAGISKTMP/.magisk/device
  mkdir -p $MAGISKTMP/.magisk/worker
  mount_tmpfs $MAGISKTMP/.magisk/worker
  mount --make-private $MAGISKTMP/.magisk/worker
  touch $MAGISKTMP/.magisk/config
  touch $MAGISKTMP/.magisk/live

  if [ "$mode" = "magiskbin" ]; then
    install_bins_from_magiskbin
  else
    install_bins_from_cwd
    ln -s ./magisk $MAGISKTMP/su
    ln -s ./magisk $MAGISKTMP/resetprop
    ln -s ./magiskpolicy $MAGISKTMP/supolicy
  fi
}

magisk_live_bootstrap_full() {
  local mode="${1:-cwd}"
  local write_marker="${2:-0}"

  if type waydroid_live_progress >/dev/null 2>&1; then
    waydroid_live_progress "full bootstrap: stopping services and preparing MAGISKTMP"
  fi
  magisk --stop 2>/dev/null
  stop
  if [ -d /debug_ramdisk ]; then
    umount -l /debug_ramdisk 2>/dev/null
  fi

  if ! type waydroid_marker_present >/dev/null 2>&1 || ! waydroid_marker_present; then
    setprop sys.boot_completed 0
  fi

  if ! grep -q ' /cache ' /proc/mounts; then
    mount -t tmpfs -o 'mode=0755' tmpfs /cache
  fi

  if type waydroid_marker_present >/dev/null 2>&1 && waydroid_marker_present; then
    waydroid_live_bootstrap_container "$write_marker" || return 1
    return 0
  fi

  magisk_live_bootstrap_avd "$mode"
}

magisk_live_apply_selinux() {
  local quick="${1:-0}"

  if [ "$quick" = 1 ] || (type waydroid_marker_present >/dev/null 2>&1 && waydroid_marker_present); then
    if type waydroid_live_progress >/dev/null 2>&1; then
      waydroid_live_progress "applying live SELinux policy (Waydroid)"
      waydroid_apply_live_policy >>"$WAYDROID_LIVE_LOG" 2>&1 || true
    fi
    return 0
  fi

  RULESCMD=""
  rule="$MAGISKTMP/.magisk/preinit/sepolicy.rule"
  [ -f "$rule" ] && RULESCMD="--apply $rule"

  if [ -d /sys/fs/selinux ]; then
    if [ -f /vendor/etc/selinux/precompiled_sepolicy ]; then
      run_magisk_stage $MAGISKTMP/magiskpolicy --load /vendor/etc/selinux/precompiled_sepolicy --live --magisk $RULESCMD || return 1
    elif [ -f /sepolicy ]; then
      run_magisk_stage $MAGISKTMP/magiskpolicy --load /sepolicy --live --magisk $RULESCMD || return 1
    else
      run_magisk_stage $MAGISKTMP/magiskpolicy --live --magisk $RULESCMD || return 1
    fi
  fi
}

magisk_live_run_daemon_stages() {
  local quick="${1:-0}"

  if type waydroid_live_progress >/dev/null 2>&1; then
    waydroid_live_progress "magisk --post-fs-data"
  fi
  if ! run_magisk_stage $MAGISKTMP/magisk --post-fs-data; then
    return 1
  fi
  if [ "$quick" = 0 ]; then
    if type waydroid_marker_present >/dev/null 2>&1 && waydroid_marker_present; then
      :
    else
      if type waydroid_live_progress >/dev/null 2>&1; then
        waydroid_live_progress "android start"
      fi
      start
    fi
  fi
  run_magisk_stage $MAGISKTMP/magisk --service || return 1
  [ "$quick" = 1 ] || sleep 1
  run_magisk_stage $MAGISKTMP/magisk --boot-complete || return 1
  unset WAYDROID_LIVE_SETUP
  if type waydroid_live_progress >/dev/null 2>&1; then
    waydroid_live_progress "live setup stages complete"
  fi
}

run_magisk_live_setup() {
  local mode="${1:-cwd}"
  local write_marker="${2:-0}"
  local quick=0

  if type waydroid_live_prepare >/dev/null 2>&1; then
    waydroid_live_prepare
    quick=$WAYDROID_LIVE_QUICK
  fi

  if [ "$quick" = 1 ]; then
    waydroid_live_bootstrap_quick "$write_marker"
  else
    magisk_live_bootstrap_full "$mode" "$write_marker" || return 1
  fi

  if [ "$quick" = 0 ]; then
    if type waydroid_live_progress >/dev/null 2>&1; then
      waydroid_live_progress "preinit device probe (optional on Waydroid)"
    fi
    MAKEDEV=0 $MAGISKTMP/magisk --preinit-device 2>&1 || true
  fi

  magisk_live_apply_selinux "$quick" || return 1
  magisk_live_run_daemon_stages "$quick" || return 1
}
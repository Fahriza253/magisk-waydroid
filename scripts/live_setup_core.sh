############################################
# Shared Magisk live setup (no magiskinit)
############################################
# Used by scripts/avd_setup.sh and scripts/waydroid/live_setup.sh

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

# Idempotent MAGISKTMP bootstrap for Waydroid cold boot (init hooks).
# Live setup uses run_magisk_live_setup; container reboot must recreate /sbin tmpfs
# so magiskd can bind its socket (see get_magisk_tmp() in native).
waydroid_magisktmp_ready() {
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

waydroid_persistent_bootstrap() {
  MAGISKBIN=/data/adb/magisk
  [ -x "$MAGISKBIN/magisk" ] || return 1

  if waydroid_magisktmp_ready; then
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

write_waydroid_target_marker() {
  local marker="/data/adb/magisk/waydroid_target"
  mkdir -p /data/adb/magisk 2>/dev/null
  printf 'version=1\n' > "$marker"
  chmod 600 "$marker" 2>/dev/null || true
}

WAYDROID_LIVE_LOG=/data/adb/magisk/waydroid-live-setup.log

run_magisk_stage() {
  "$@" >>"$WAYDROID_LIVE_LOG" 2>&1 || return 1
}

run_magisk_live_setup() {
  local mode="${1:-cwd}"
  local write_marker="${2:-0}"

  : >"$WAYDROID_LIVE_LOG"

  magisk --stop 2>/dev/null
  stop
  if [ -d /debug_ramdisk ]; then
    umount -l /debug_ramdisk 2>/dev/null
  fi

  setprop sys.boot_completed 0

  if ! grep -q ' /cache ' /proc/mounts; then
    mount -t tmpfs -o 'mode=0755' tmpfs /cache
  fi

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

  [ "$write_marker" = "1" ] && write_waydroid_target_marker

  MAKEDEV=0 $MAGISKTMP/magisk --preinit-device 2>&1 || true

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

  run_magisk_stage $MAGISKTMP/magisk --post-fs-data || return 1
  start
  run_magisk_stage $MAGISKTMP/magisk --service || return 1
  sleep 2
  run_magisk_stage $MAGISKTMP/magisk --boot-complete || return 1
}
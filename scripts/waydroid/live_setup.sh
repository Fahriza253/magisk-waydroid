#####################################################################
#   Waydroid / container Magisk live setup
#####################################################################

WAYDROID_TARGET_MARKER="/data/adb/magisk/waydroid_target"
WRITE_MARKER=0
BIN_MODE="magiskbin"

while [ $# -gt 0 ]; do
  case $1 in
    --write-marker) WRITE_MARKER=1 ;;
    --from-cwd) BIN_MODE="cwd" ;;
    *) echo "! Unknown option: $1"; exit 1 ;;
  esac
  shift
done

if [ ! -f /system/build.prop ]; then
  echo 'Run this script inside the Android container (adb / waydroid shell).'
  exit 1
fi

CORE="$(dirname "$0")/live_setup_core.sh"
[ ! -f "$CORE" ] && CORE="/data/local/tmp/live_setup_core.sh"
[ ! -f "$CORE" ] && { echo "! Missing live_setup_core.sh"; exit 1; }
. "$CORE"

WORKDIR=/data/local/tmp
[ -d "$WORKDIR" ] || WORKDIR=/data/adb/magisk
cd "$WORKDIR"
chmod 755 busybox magisk* 2>/dev/null || true

if [ -z "$FIRST_STAGE" ]; then
  export FIRST_STAGE=1
  export ASH_STANDALONE=1
  if [ "$(id -u)" -ne 0 ]; then
    _bb=""
    for _c in /data/adb/magisk/busybox "$WORKDIR/busybox" ./busybox; do
      [ -x "$_c" ] && _bb="$_c" && break
    done
    for _su in /system/xbin/su /system/bin/su; do
      if [ -x "$_su" ]; then
        if [ -n "$_bb" ]; then
          exec "$_su" 0 "$_bb" sh "$0" "$@"
        fi
        exec "$_su" 0 sh "$0" "$@"
      fi
    done
    echo "! Root required (use sudo ./scripts/waydroid/setup.sh on the host for lxc-attach)"
    exit 1
  fi
  _bb=""
  for _c in /data/adb/magisk/busybox "$WORKDIR/busybox" ./busybox; do
    [ -x "$_c" ] && _bb="$_c" && break
  done
  if [ -n "$_bb" ]; then
    exec "$_bb" sh "$0" "$@"
  fi
fi

sync_magiskbin_from_staging() {
  local staging=/system/etc/init/magisk
  local bin=/data/adb/magisk
  mkdir -p "$bin" /data/adb/modules /data/adb/post-fs-data.d /data/adb/service.d
  if [ -d "$staging" ]; then
    cp -af "$staging/." "$bin/"
    chmod 755 "$bin"/* 2>/dev/null || true
  fi
}

if [ "$BIN_MODE" = "magiskbin" ]; then
  sync_magiskbin_from_staging
  for f in magisk magiskpolicy busybox; do
    [ -f "/data/adb/magisk/$f" ] || {
      echo "! Missing /data/adb/magisk/$f (run: sudo ./scripts/waydroid/install install)"
      exit 1
    }
  done
fi

if ! run_magisk_live_setup "$BIN_MODE" "$WRITE_MARKER"; then
  echo "! Live setup failed; log: ${WAYDROID_LIVE_LOG:-/data/adb/magisk/waydroid-live-setup.log}"
  tail -n 30 "${WAYDROID_LIVE_LOG:-/data/adb/magisk/waydroid-live-setup.log}" 2>/dev/null || true
  exit 1
fi

_ver=$($MAGISKTMP/magisk -v 2>/dev/null || /data/adb/magisk/magisk -v 2>/dev/null || true)
if [ -z "$_ver" ]; then
  echo "! Magisk did not respond after live setup"
  exit 1
fi
echo "- Live setup complete (Magisk $_ver)"
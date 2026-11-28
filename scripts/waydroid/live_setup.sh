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
    if [ -f ./busybox ]; then
      [ -f /system/xbin/su ] && exec /system/xbin/su 0 "$WORKDIR/busybox" sh "$0" "$@" || true
    fi
    echo "! Root required"
    exit 1
  fi
  if [ -f ./busybox ]; then
    exec ./busybox sh "$0" "$@"
  fi
fi

if [ "$BIN_MODE" = "magiskbin" ]; then
  for f in magisk magiskpolicy busybox; do
    [ -f "/data/adb/magisk/$f" ] || { echo "! Missing /data/adb/magisk/$f (run container install first)"; exit 1; }
  done
fi

run_magisk_live_setup "$BIN_MODE" "$WRITE_MARKER"
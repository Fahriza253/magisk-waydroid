#####################################################################
#   AVD Magisk Setup
#####################################################################
#
# Support API level: 24 - 36
#
# For developing Magisk, just use:
# ./build.py emulator
#
# See scripts/live_setup_core.sh for shared Live setup logic.
#
#####################################################################

if [ ! -f /system/build.prop ]; then
  echo 'Please run `./build.py emulator` instead of directly executing the script!'
  exit 1
fi

CORE="$(dirname "$0")/live_setup_core.sh"
. "$CORE"

cd /data/local/tmp
chmod 755 busybox magisk*

if [ -z "$FIRST_STAGE" ]; then
  export FIRST_STAGE=1
  export ASH_STANDALONE=1
  if [ $(./busybox id -u) -ne 0 ]; then
    exec /system/xbin/su 0 /data/local/tmp/busybox sh $0
  else
    exec ./busybox sh $0
  fi
fi

pm install --user current -r -g $(pwd)/magisk.apk

run_magisk_live_setup cwd 0
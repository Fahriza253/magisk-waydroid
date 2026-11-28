#!/system/bin/sh
MAGISKBIN=/data/adb/magisk
[ -x "$MAGISKBIN/magisk" ] || exit 0
"$MAGISKBIN/magisk" --service
"$MAGISKBIN/magisk" --boot-complete
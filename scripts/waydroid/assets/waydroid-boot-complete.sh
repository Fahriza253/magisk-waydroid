#!/system/bin/sh
MAGISKBIN=/data/adb/magisk
CORE="$MAGISKBIN/live_setup_core.sh"
[ -f "$CORE" ] || exit 0

# shellcheck disable=SC1090
. "$CORE"
waydroid_persistent_bootstrap || exit 0
[ -x "$MAGISKTMP/magisk" ] || exit 0
"$MAGISKTMP/magisk" --service
"$MAGISKTMP/magisk" --boot-complete
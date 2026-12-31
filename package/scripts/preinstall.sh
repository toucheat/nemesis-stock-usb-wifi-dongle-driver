#!/system/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# Modified by toucheat on 2026-12-31 from neev-c5g BlackR 0.1.14 for stock hotspot support.
read -r kernel 2>/dev/null < /proc/sys/kernel/osrelease || kernel=$(uname -r)
[ "$kernel" = 3.18.24-tcc ] || { echo "Unsupported kernel $kernel. Requires 3.18.24-tcc."; exit 1; }
[ "$(getprop ro.board.platform)" = tcc803x ] || { echo "Requires a tcc803x head unit."; exit 1; }
# The installer starts services immediately. Avoid starting insmod during
# installation while the user is swapping USB devices and about to restart.
umask 077
mark=/dev/.toucheat.wifi.dongle.driver.1010-install
if [ ! -e /sys/module/8851bu/initstate ] && [ ! -e /sys/module/8812au/initstate ] && [ ! -e /sys/module/88x2bu/initstate ]; then
  read -r boot < /proc/sys/kernel/random/boot_id && [ -n "$boot" ] && echo "$boot" > "$mark"
fi
echo "Connect the adapter and restart the head unit after installation."
exit 0

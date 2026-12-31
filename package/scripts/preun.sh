#!/system/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# Modified by toucheat on 2026-12-31 from neev-c5g BlackR 0.1.14 for stock hotspot support.
export PATH=/sbin:/vendor/bin:/system/sbin:/system/bin:/system/xbin
ID=toucheat.wifi.dongle.driver
G=/dev/.$ID.aoa
if [ -f "$G" ]; then
  while IFS= read -r d; do
    case "$d" in /dev/bus/usb/[0-9][0-9][0-9]/[0-9][0-9][0-9]) rmdir "$d" 2>/dev/null ;; esac
  done < "$G"
  rm -f "$G"
fi
rm -rf "/data/local/tmp/$ID"
echo "Restart the head unit to unload the USB Wi-Fi driver."
exit 0

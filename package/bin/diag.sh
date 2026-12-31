#!/system/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# Modified by toucheat on 2026-12-31 from neev-c5g BlackR 0.1.14 for stock hotspot support.
export PATH=/sbin:/vendor/bin:/system/sbin:/system/bin:/system/xbin
ID=toucheat.wifi.dongle.driver
ST=/data/local/tmp/$ID
umask 077
status() {
  echo "NEMESIS Stock USB Wi-Fi Dongle Driver 1.0.10"
  echo "Created by toucheat"
  echo "$(date)"
  read -r kernel 2>/dev/null < /proc/sys/kernel/osrelease || kernel=unknown
  echo "Kernel $kernel | Platform $(getprop ro.board.platform)"
  [ ! -s "$ST/notice" ] || cat "$ST/notice"
  [ ! -s "$ST/rc" ] || echo "Last insmod rc=$(cat "$ST/rc")"
  [ ! -s "$ST/try" ] || echo "Module load pending"
  echo "Wi-Fi driver status $(getprop wlan.driver.status)"
  echo "Hotspot setting $(settings get global wifi_ap_on)"
  for mod in 8851bu 8812au 88x2bu; do
    [ ! -e /sys/module/$mod/initstate ] || echo "Module loaded: $mod"
  done
  if [ -r "$ST/startup.txt" ]; then echo "Projection status"; cat "$ST/startup.txt"; fi
  for slot in now active last; do
    file=$ST/wifi-$slot.txt
    [ -r "$file" ] || continue
    case $slot in
      now) echo "Current status" ;;
      active) echo "Last sample with wlan0 present" ;;
      last) echo "Last sample with a network route" ;;
    esac
    cat "$file"
  done
  if [ ! -e "$ST/wifi-now.txt" ]; then echo "Waiting for the first sample. Restart the head unit after installation."; fi
}
status
save_report() {
  status > "$dir/wifi-now.txt" || return 1
  {
    for f in /data/nemesis/logs/$ID/*.log; do
      [ -f "$f" ] || continue
      grep -e 'startup:' -e 'wifi:' -e 'driver:' -e 'hostapd=' -e 'toucheat 1.0.' "$f"
      [ $? -le 1 ] || return 1
    done
    echo "End of driver report"
  } > "$dir/dongle.log" || return 1
  [ -s "$dir/wifi-now.txt" ] && [ -s "$dir/dongle.log" ]
}
# Only Launch exports logs. A new directory protects existing reports.
for u in /storage/usb0 /storage/usb1 /storage/usb2; do
  [ -d "$u" ] || continue
  root=$u/$ID-logs
  [ ! -L "$root" ] || continue
  [ -d "$root" ] || mkdir "$root" 2>/dev/null || continue
  stamp=$(date +%Y%m%d-%H%M%S 2>/dev/null)
  case "$stamp" in ''|*[!0-9-]*) stamp=report ;; esac
  i=0
  while [ "$i" -lt 100 ]; do
    dir=$root/$stamp-$i
    if mkdir "$dir" 2>/dev/null; then
      if save_report; then
        sync
        echo "Saved diagnostics to $dir"
        exit 0
      fi
      break
    fi
    [ -e "$dir" ] || [ -L "$dir" ] || break
    i=$((i+1))
  done
done
echo "Logs were not saved. Check the USB drive and available space."
exit 1

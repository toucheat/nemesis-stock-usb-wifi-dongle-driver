#!/system/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# Updated by toucheat on 2027-01-01 for 1.1.4 with on-demand diagnostics.
# Modified by toucheat on 2026-12-31 from neev-c5g BlackR 0.1.14 for stock hotspot support.
export PATH=/sbin:/vendor/bin:/system/sbin:/system/bin:/system/xbin
ID=toucheat.wifi.dongle.driver
ST=/data/local/tmp/$ID
umask 077
IFN=wlan0; NET=/sys/class/net; PROC=/proc
xstatus() {
  _peer=0; _tcp=none; _route=0
  if [ -d "$NET/$IFN" ]; then
    while read -r _a _b _c _d _e _f; do
      [ "$_f" = "$IFN" ] && [ "$_c" = 0x2 ] && _peer=1
    done < "$PROC/net/arp"
    while read -r _a _b _c; do
      [ "$_a" = "$IFN" ] && [ "$_b" != 00000000 ] && _route=1
    done < "$PROC/net/route"
    for _tab in "$PROC/net/tcp" "$PROC/net/tcp6"; do
      [ -r "$_tab" ] || continue
      while read -r _a _b _c _d _e; do
        case "$_d" in
          01) case "$_b $_c" in *:9E43" "*|*" "*:9E43) _tcp=connected ;; esac ;;
          0A) case "$_b" in *:9E43) [ "$_tcp" != none ] || _tcp=listen ;; esac ;;
        esac
      done < "$_tab"
    done
  fi
  if [ -d "$NET/$IFN" ]; then
    FWSTATE=unchecked
    if rules=$(iptables -S NEM_WPP 2>/dev/null); then
      FWSTATE=missing
      case "$(echo "$rules" | grep 40515)" in *"-i $IFN "*) FWSTATE=present ;; esac
    fi
  else
    FWSTATE=unchecked
  fi
  _ha=0; _dh=0; _channel=na
  processes=$(ps 2>/dev/null)
  case "$processes" in *hostapd*) _ha=1 ;; esac
  case "$processes" in *dnsmasq*) _dh=1 ;; esac
  RFI=$PROC/net/rtl$mod/$IFN/rf_info
  if [ -r "$RFI" ]; then
    read -r _r < "$RFI"; _rf=${_r#cur_ch=}; _rf=${_rf%%,*}
    case "$_rf" in ''|*[!0-9]*) ;; *) _channel=$_rf ;; esac
  fi
  _line="mode=$IFN route=$_route peer=$_peer tcp40515=$_tcp ch=$_channel fw40515=$FWSTATE hostapd=$_ha dnsmasq=$_dh"
  echo "$_line"
}
status() {
  echo "USB Wi-Fi Dongle Driver 1.1.4"
  echo "Created by toucheat"
  echo "$(date)"
  read -r kernel 2>/dev/null < /proc/sys/kernel/osrelease || kernel=unknown
  echo "Kernel $kernel | Arch $(uname -m 2>/dev/null || echo unknown) | Platform $(getprop ro.board.platform)"
  [ ! -s "$ST/notice" ] || cat "$ST/notice"
  [ ! -s "$ST/rc" ] || echo "Last insmod rc=$(cat "$ST/rc")"
  [ ! -s "$ST/try" ] || echo "Module load pending"
  echo "Wi-Fi driver status $(getprop wlan.driver.status)"
  echo "Hotspot setting $(settings get global wifi_ap_on)"
  for mod in 8851bu 8812au 88x2bu; do
    [ -e /sys/module/$mod/initstate ] || continue
    echo "Module loaded: $mod"
    break
  done
  if [ -d "$NET/$IFN" ]; then
    addr=$(/data/nemesis/apps/$ID/bin/usb-events ipv4 2>/dev/null)
    if [ -z "$addr" ]; then
      addr=$(ip -4 addr show dev wlan0 2>/dev/null | while read -r k v rest; do
        [ "$k" = inet ] && { echo "${v%/*}"; break; }
      done)
    fi
    echo "wlan0 IPv4: ${addr:-none or unavailable}"
    xstatus
  else
    echo "wlan0 absent. Live network details unavailable. See dongle.log for earlier events."
  fi
}
report=$(status)
echo "$report"
save_report() {
  echo "$report" > "$dir/wifi-now.txt" || return 1
  {
    for f in /data/nemesis/logs/$ID/*.log; do
      [ -f "$f" ] || continue
      grep -e 'wlan.driver.status:' -e 'wifi:' -e 'driver:' -e 'hostapd=' -e 'toucheat 1.' "$f"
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

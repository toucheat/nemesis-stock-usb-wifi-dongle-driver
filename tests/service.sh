#!/bin/bash
set -o pipefail
T=$(mktemp -d)
export NET=$T/net SYSMOD=$T/module PROC=$T/proc USB_SYS=$T/usb ST=$T/state DRVD=$T/drv TOUCHEAT_TEST_LIB=1 USBFS=$T/usbfs GUARDF=$T/guard
mkdir -p "$T/dev" "$ST" "$PROC"/{sys/kernel/random,net} "$USB_SYS"/{4-1,usb4} "$T/helpers"
mkdir -p "$DRVD"; echo dummy > "$DRVD/8851bu.ko"
echo 22 > "$PROC/uptime";echo first > "$PROC/sys/kernel/random/boot_id"
echo 0bda > "$USB_SYS/4-1/idVendor";echo b831 > "$USB_SYS/4-1/idProduct";echo 4 > "$USB_SYS/4-1/busnum";echo 3 > "$USB_SYS/4-1/devnum"
touch "$T/helpers/nemap.jar" "$PROC/net/arp" "$PROC/net/route"
sed -e "s@/data/nemesis/apps/wireless.projection/bin/nemap.jar@$T/helpers/nemap.jar@g;s@/dev/\.\$ID.1010-install@$T/dev/.\$ID.1010-install@g" package/svc/dongle.sh > "$T/mock"
orig=$PATH; . "$T/mock";export PATH=$orig
fail(){ echo FAIL "$1";exit 1; }
sync(){ :; }
insmod(){
 echo "$*" > "$T/args"
 mkdir -p "$SYSMOD/8851bu" "$NET/wlan0/device/driver"
 touch "$SYSMOD/8851bu/initstate"
 ln -s "$SYSMOD/8851bu" "$NET/wlan0/device/driver/module"
 echo 23 > "$NET/wlan0/ifindex"
}
ps(){ echo no_service; }
getprop(){ case "$1" in ro.build.product) echo "$TEST_PRODUCT"; return "${TEST_RC:-0}";;ro.board.platform) echo tcc803x;;sys.boot_completed) echo 1;;esac; }
setprop(){ :; }
say(){ :; }
iptables(){ :; }
app_process(){ echo "$*" >> "$T/calls";echo 'projection AP started'; }
nap(){ i=$((i+1)); [ "$i" -lt 7 ] || exit 0; }
echo first > "$T/dev/.$ID.1010-install"
( main )
[ -e "$ST/notice" ] && [ ! -f "$T/args" ] || fail deferred
echo second > "$PROC/sys/kernel/random/boot_id"
check_country() {
  TEST_PRODUCT=$1; TEST_RC=${3:-0}
  rm -rf "$NET/wlan0" "$SYSMOD/8851bu"
  rm -f "$T/args" "$T/calls"
  ( main )
  [ "$(cat "$T/args")" = "$DRVD/8851bu.ko ifname=wlan0 if2name=wlx%d$2" ] || fail "country $1"
  grep -q 'NemAp up' "$T/calls" || fail boot
}
check_country 'NEEV.KOR.S5W_M.V039.001.260902' ' rtw_country_code=KR'
check_country 'AX1.EUR.S5W_L.001' ''
check_country 'AX1.USA.KOR.001' ''
check_country 'AX1.KOR2.S5W_M' ''
check_country 'AX1.KOR.' ''
check_country '' ''
check_country 'AX1.KOR.S5W_M' '' 1
grep -q '^os=any$' package/NEMESIS.data && grep -q '^models=any$' package/NEMESIS.data || fail region
BID=third;echo second > "$ST/try";boot_policy;[ "$SKIP" = 0 ] || fail rc
rm -f "$ST/rc";echo second > "$ST/try";boot_policy;[ "$SKIP" = 1 ] || fail guard
BID=fourth;boot_policy;[ "$SKIP" = 0 ] || fail retry
mkdir -p "$T/usb0/$ID-logs" "$T/logs/$ID"
echo keep > "$T/usb0/NEMESIS.data";echo mine > "$T/usb0/$ID-logs/wifi-now.txt"
echo "driver: test" > "$T/logs/$ID/a.log"
sed "s@/storage/usb@$T/usb@g;s@/data/nemesis/logs@$T/logs@g;s@ST=/data/local/tmp/\$ID@ST=$ST@g;s@^export PATH=.*@:@g" package/bin/diag.sh > "$T/export"
settings(){ :; }
date(){ echo 20261231-160000; }
for run in 1 2; do ( . "$T/export" ) |tail -1 || fail export;done
[ "$(cat "$T/usb0/NEMESIS.data")" = keep ] && [ "$(cat "$T/usb0/$ID-logs/wifi-now.txt")" = mine ] && [ "$(find "$T/usb0" -name dongle.log|wc -l)" = 2 ] || fail files
rm -rf "$T"; echo PASS

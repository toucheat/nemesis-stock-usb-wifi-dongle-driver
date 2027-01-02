#!/bin/bash
set -o pipefail
T=$(mktemp -d)
export NET=$T/net SYSMOD=$T/module PROC=$T/proc USB_SYS=$T/usb ST=$T/state DRVD=$T/drv TOUCHEAT_TEST_LIB=1 USBFS=$T/usbfs GUARDF=$T/guard
mkdir -p "$T/dev" "$ST" "$PROC"/{sys/kernel/random,net} "$USB_SYS"/{4-1,usb4} "$T/helpers"
mkdir -p "$DRVD"; echo dummy > "$DRVD/8851bu.ko"
echo 3.18.24-tcc > "$PROC/sys/kernel/osrelease"
uname(){ echo armv7l; }
echo 22 > "$PROC/uptime";echo first > "$PROC/sys/kernel/random/boot_id"
echo 0bda > "$USB_SYS/4-1/idVendor";echo b831 > "$USB_SYS/4-1/idProduct";echo 4 > "$USB_SYS/4-1/busnum";echo 3 > "$USB_SYS/4-1/devnum"
touch "$T/helpers/nemap.jar" "$PROC/net/arp" "$PROC/net/route"
sed -e "s@/data/nemesis/apps/wireless.projection/bin/nemap.jar@$T/helpers/nemap.jar@g;s@/dev/\.\$ID.1104-install@$T/dev/.\$ID.1104-install@g" package/svc/dongle.sh > "$T/mock"
orig=$PATH; . "$T/mock";export PATH=$orig
fail(){ echo FAIL "$1";exit 1; }
sync(){ :; }
insmod(){
 echo "$*" > "$T/args"
 mkdir -p "$SYSMOD/${MOCKMOD:-8851bu}" "$NET/wlan0/device/driver"
 touch "$SYSMOD/${MOCKMOD:-8851bu}/initstate"
 ln -s "$SYSMOD/${MOCKMOD:-8851bu}" "$NET/wlan0/device/driver/module"
 echo 23 > "$NET/wlan0/ifindex"
}
ip(){ :; }
ps(){ echo no_service; }
getprop(){ case "$1" in wlan.driver.status) echo ok;;ro.build.product) echo "$TEST_PRODUCT"; return "${TEST_RC:-0}";;ro.board.platform) echo "$TEST_BOARD";;sys.boot_completed) echo 1;;esac; }
setprop(){ :; }
say(){ :; }
iptables(){ :; }
app_process(){ echo "$*" >> "$T/calls";echo 'projection AP started'; }
nap(){ i=$((i+1)); read -r oldtick < "$PROC/uptime"; echo "$((oldtick+1))" > "$PROC/uptime"; [ "$i" -lt 7 ] || exit 0; }
echo placeholder > "$ST/aa-phone"
sed -n '/^ST=/,/^fi$/p' package/scripts/preinstall.sh | sed "s@^ST=.*@ST=$ST@" > "$T/cleanup"
echo old > "$ST/aa-boot"
. "$T/cleanup"
# Even stale files from a previous version must never be selected.
for TEST_BOARD in '' alternate tcc803x-extra; do
  ( sleep(){ exit 0; }; guard(){ touch "$T/unwanted"; }; main ) > "$T/skipped"
  [ ! -e "$T/unwanted" ] && [ ! -e "$T/args" ] && [ ! -e "$T/calls" ] || fail platform
  grep -Fq 'driver: Driver load skipped:' "$T/skipped" || fail log
  grep -Fq "ro.board.platform${TEST_BOARD:+=$TEST_BOARD}" "$ST/notice" || fail notice
  ( board=$TEST_BOARD; DNEED=8851bu; load ) && fail stale
done
echo 'PASS missing and unsupported platforms'
TEST_BOARD=tcc803x
echo first > "$T/dev/.$ID.1104-install"
( main )
[ -e "$ST/notice" ] && [ ! -f "$T/args" ] || fail deferred
echo second > "$PROC/sys/kernel/random/boot_id"
check_country() {
  TEST_PRODUCT=$1; TEST_RC=${3:-0}
  rm -rf "$NET/wlan0" "$SYSMOD/${MOCKMOD:-8851bu}"
  rm -f "$T/args" "$T/calls"
  ( main )
  [ "$(cat "$T/args")" = "$DRVD/${EXPECTED:-8851bu}.ko ifname=wlan0 if2name=wlx%d$2" ] || fail "country $1"
  [ ! -e "$ST/aa-phone" ] && [ ! -e "$ST/aa-boot" ] || fail cache
  if grep -v 'NemAp up' "$T/calls"; then fail unexpected_helper; fi
  grep -q 'NemAp up'  "$T/calls" || fail boot
}
TEST_BOARD=tcc897x
for mod in 8851bu 88x2bu; do
  EXPECTED=${mod}_tcc897x; MOCKMOD=$mod
  echo dummy > "$DRVD/$EXPECTED.ko"
  if [ "$mod" = 8851bu ]; then
    check_country 'NEEV.KOR.S5W_M.001' ' rtw_country_code=KR'
  else
    echo b812 > "$USB_SYS/4-1/idProduct"
    check_country 'NEEV.KOR.S5W_M.001' ''
  fi
  rm -rf "$NET/wlan0" "$SYSMOD/$mod"
done
echo 8812 > "$USB_SYS/4-1/idProduct"
echo dummy > "$DRVD/8812au.ko"
rm -f "$T/args"
( main )
[ ! -f "$T/args" ] || fail fallback
echo b831 > "$USB_SYS/4-1/idProduct"
unset MOCKMOD EXPECTED
TEST_BOARD=tcc803x
for mod in 88x2bu 8812au; do
  MOCKMOD=$mod
  if [ "$mod" = 88x2bu ]; then
    EXPECTED=88x2bu_tcc803x; echo b812 > "$USB_SYS/4-1/idProduct"
  else
    EXPECTED=8812au; echo 8812 > "$USB_SYS/4-1/idProduct"
  fi
  echo dummy > "$DRVD/$EXPECTED.ko"
  check_country 'TEST.KOR.S5W_M.001' ''
  rm -rf "$NET/wlan0" "$SYSMOD/$mod"
done
unset MOCKMOD
EXPECTED=8851bu_tcc803x
echo dummy > "$DRVD/$EXPECTED.ko"
echo b831 > "$USB_SYS/4-1/idProduct"
check_country 'NEEV.KOR.S5W_M.V039.001.260902' ' rtw_country_code=KR'
check_country 'AX1.EUR.S5W_L.001' ''
check_country 'AX1.USA.KOR.001' ''
check_country 'AX1.KOR2.S5W_M' ''
check_country 'AX1.KOR.' ''
check_country '' ''
check_country 'AX1.KOR.S5W_M' '' 1
(
LOADED=1; pick 8851bu; bid; LAST_IF=; PSAT=0; APAT=0; APN=0
ps(){ echo ps >> "$T/counters"; echo "$services"; }
getprop(){ echo "$1" >> "$T/counters"; echo "$prop"; }
setprop(){ echo set >> "$T/counters"; prop=ok; }
iptables(){ echo fw >> "$T/counters"; }
app_process(){ echo start >> "$T/counters"; }
count(){ [ "$(grep -cx "$1" "$T/counters")" = "$2" ] || fail "$1 expected $2"; }
prop=bad; services=hostapd
eval "$(declare -f nlive | sed '1s/nlive/old_nlive/')"
nlive(){ echo "scan-$1" >> "$T/counters"; old_nlive "$1"; }

ip(){ echo ip >> "$T/counters"; [ -n "$ipaddr" ] && echo "inet $ipaddr/24 brd local"; }
am(){ echo "$*" >> "$T/am"; }
ipaddr=192.168.43.1
for t in 0 1 2 3 15 30 60 300; do echo "$t" > "$PROC/uptime"; round; done
count ps 1; count scan-hostapd 1; count wlan.driver.status 2; count set 1; count start 0; count fw 0
deadline; [ "$NAP" = 0 ] && [ ! -e "$T/am" ] && [ "$READY_IF" = 23 ] || fail idle
guard_arm(){ fail periodicGuard; }
echo 400 > "$PROC/uptime"; round
unset -f guard_arm
guard_arm(){ :; }
ipaddr=; round; ipaddr=192.168.43.1; round; [ ! -e "$T/am" ] || fail ipflap
echo 24 > "$NET/wlan0/ifindex"; round; [ ! -e "$T/am" ] || fail virtual
count ip 0
mv "$NET/wlan0" "$T/off"; mv "$USB_SYS/4-1" "$T/out"; round
mv "$T/off" "$NET/wlan0"; mv "$T/out" "$USB_SYS/4-1"; echo 25 > "$NET/wlan0/ifindex";echo 5 > "$USB_SYS/4-1/devnum"
ipaddr=;round;[ ! -e "$T/am" ] || fail early
[ "$WAIT_IP" = 1 ] || fail pending
for t in {401..405}; do echo "$t" > "$PROC/uptime"; round; done
count ip 6; deadline; [ "$NAP" = 0 ] || fail replug_timeout
ipaddr=192.168.49.1;round;round;round;round;deadline
grep -qx 'broadcast -a android.tcc.iap2.debug.trigger --ei comp 5' "$T/am" && [ "$(wc -l < "$T/am")" = 1 ] && [ "$NAP" = 0 ] || fail replug
count ip 7; [ "$WAIT_IP" = 0 ] || fail completed
echo 'PASS first connection, link reset, IPv4 renewal, removal, CarPlay replug once'
(
app_process(){
  echo start >> "$T/counters"
  if [ "$APN" = 1 ]; then echo 902 > "$PROC/uptime"; fi
  echo "$response"; return "$status"
}
tick(){ echo "$1" > "$PROC/uptime"; round; }
for kind in repaired normal late noservice exception noconfig nonzero; do
 LAST_IF=; services=absent; prop=ok; : > "$T/counters"; response='projection AP started'; status=0; expected=912
 case "$kind" in
 noservice) response='no wifi service'; expected=904;;
 noconfig) response='no AP configuration'; expected=904;;
 exception) response='java.lang.Exception'; expected=904;;
 nonzero) status=1; expected=904;;
 esac
 tick 900; deadline
 [ "$NAP/$AP_START/$DRV_AT/$APAT" = "1/902/903/$expected" ] || fail deadlines
 if [ "$kind" = repaired ];then prop=unloaded;fi
 tick 903;tick 903;count start 1;count ps 2
 if [ "$kind" = late ];then prop=unloading;fi
 tick 904
 if [ "$expected" = 904 ];then count start 2; [ "$APAT" = 912 ] || fail early
 else
   count start 1;count ps 2
   case "$kind" in
   repaired) count wlan.driver.status 3; count set 1;;
   normal) count wlan.driver.status 3; count set 0;;
   late) count wlan.driver.status 4; count set 1;;
   esac
 fi
 deadline; [ "$NAP" = 8 ] || fail deadline8
 tick 911; services=hostapd; tick 912; tick 950;deadline
 [ "$NAP" = 0 ] || fail aftersuccess
 if [ "$expected" = 904 ];then count start 2;else count start 1;fi
 count ip 0
 echo "PASS startup $kind"
done
LAST_IF=; services=absent; prop=ok; : > "$T/counters"
tick 900; mv "$NET/wlan0" "$T/gone"; tick 903;tick 904;tick 912
count wlan.driver.status 1;count start 1
[ "$DRV_AT/$APAT" = 0/0 ] || fail removed
mv "$T/gone" "$NET/wlan0"
) || exit 1
services=absent; ipaddr=; echo 26 > "$NET/wlan0/ifindex"; : > "$T/counters"
for t in {0..190} 300; do
 echo "$((t+1000))" > "$PROC/uptime"; round
 if ((t<10)); then want=1;elif ((t<60)); then want=$((2+(t-10)/5));elif ((t<180));then want=$((12+(t-60)/10));else want=23; fi
 count start "$want"
done
count start 23; count wlan.driver.status 25; count fw 0; count ip 0; deadline; [ "$NAP" = 0 ] || fail APtimer
echo 'PASS retry intervals and cutoff, no startup IP queries'
echo 27 > "$NET/wlan0/ifindex"; : > "$T/counters"
for t in {0..65}; do echo "$((t+1400))" > "$PROC/uptime"; if ((t==11));then services=hostapd;fi; round; done
count start 2; count ip 0; deadline; [ "$NAP" = 0 ] || fail stop
services=absent
mv "$NET/wlan0" "$T/disconnected"; mv "$USB_SYS/4-1" "$T/removed"
: > "$T/counters"
for ((t=240;t<480;t+=3)); do
  [ "$t" -lt 360 ] || LOADED=0
  echo "$t" > "$PROC/uptime"; round
done
count ps 0; count scan-hostapd 0; count wlan.driver.status 0; count start 0
mv "$T/disconnected" "$NET/wlan0"; mv "$T/removed" "$USB_SYS/4-1"
LOADED=1
sleep(){ [ "$1" = 1 ] || fail interval; waits=$((waits+1)); }
setprop(){ tries=$((tries+1)); [ "$tries" -ge "$when" ] || return 1; prop=ok; }
for when in 1 2 3 4; do
  LAST_IF=; prop=bad; tries=0; waits=0; : > "$T/counters"; round
  want=$when; [ "$want" -le 3 ] || want=3
  [ "$tries" = "$want" ] && [ "$waits" = $((want-1)) ] || fail retries
  count start 1
done
LAST_IF=; tries=0; prop=bad; : > "$T/counters"
sleep(){ mv "$NET/wlan0" "$T/disconnected"; }
round; count start 0; count ps 0; [ "$tries" = 1 ] || fail unplug
mv "$T/disconnected" "$NET/wlan0"
echo 'PASS idle, retry success, failure and unplug'
echo 'PASS events, steady state and retry limit'
) || exit 1
grep -q '^os=any$' package/NEMESIS.data && grep -q '^models=any$' package/NEMESIS.data || fail region
BID=third;echo second > "$ST/try";boot_policy;[ "$SKIP" = 0 ] || fail rc
rm -f "$ST/rc";echo second > "$ST/try";boot_policy;[ "$SKIP" = 1 ] || fail guard
BID=fourth;boot_policy;[ "$SKIP" = 0 ] || fail retry
mkdir -p "$T/usb0/$ID-logs" "$T/logs/$ID"
echo keep > "$T/usb0/NEMESIS.data";echo mine > "$T/usb0/$ID-logs/wifi-now.txt"
echo "driver: test" > "$T/logs/$ID/a.log"
cat "$T/skipped" >> "$T/logs/$ID/a.log"
sed "s@/storage/usb@$T/usb@g;s@/data/nemesis/logs@$T/logs@g;s@ST=/data/local/tmp/\$ID@ST=$ST@g;s@^export PATH=.*@:@g;s@NET=/sys/class/net; PROC=/proc@NET=$NET; PROC=$PROC@g;s@/sys/module/@$SYSMOD/@g" package/bin/diag.sh > "$T/export"
ip(){ echo "inet 192.168.43.1/24 brd local"; }
settings(){ :; }
date(){ echo 20261231-160000; }
mkdir -p "$PROC/net/rtl8851bu/wlan0"
echo cur_ch=36, > "$PROC/net/rtl8851bu/wlan0/rf_info"
echo 'wlan0 00000001 0' > "$PROC/net/route"
echo 'a b 0x2 d e wlan0' > "$PROC/net/arp"
echo '0: addr:9E43 addr:1234 01 rest' > "$PROC/net/tcp"
iptables(){ echo '-A NEM_WPP -i wlan0 --dport 40515'; }
ps(){ echo hostapd; echo dnsmasq; }
( . "$T/export" ) || fail report
grep -q 'route=1 peer=1 tcp40515=connected ch=36 fw40515=present hostapd=1 dnsmasq=1' "$T/usb0/$ID-logs/"*-0/wifi-now.txt || fail live
grep -q 'wlan0 IPv4: 192.168.43.1' "$T/usb0/$ID-logs/"*-0/wifi-now.txt || fail IPv4
mv "$NET/wlan0" "$T/off"
( . "$T/export" ) || fail export
grep -q 'wlan0 absent' "$T/usb0/$ID-logs/"*-1/wifi-now.txt || fail offline
grep -q 'unsupported ro.board.platform=tcc803x-extra' "$T/usb0/$ID-logs/"*-1/dongle.log || fail reason
grep -q 'driver: test' "$T/usb0/$ID-logs/"*-1/dongle.log || fail history
[ "$(cat "$T/usb0/NEMESIS.data")" = keep ] && [ "$(cat "$T/usb0/$ID-logs/wifi-now.txt")" = mine ] && [ "$(find "$T/usb0" -name dongle.log|wc -l)" = 2 ] || fail files
rm -rf "$T"; echo PASS

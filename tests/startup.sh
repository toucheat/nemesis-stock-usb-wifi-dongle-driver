T=$(mktemp -d)
export ST=$T PROC=$T/proc SYSMOD=$T/mod NET=$T/net TOUCHEAT_TEST_LIB=1
orig=$PATH; . package/svc/dongle.sh; export PATH=$orig
mkdir -p "$PROC" "$SYSMOD/8851bu" "$NET/wlan0/device/driver"
ln -s "$SYSMOD/8851bu" "$NET/wlan0/device/driver/module"
pick 8851bu
aa=01:23:45:67:89:AB; cpaddr=null; target=$aa
app_process(){
 case "$2" in
   ProjectionState) printf 'PPSTATE\n%s\n%s\nPPSTATE\n' "$aa" "$cpaddr";;
   BtCheck) [ "$3" = "$target" ] || return 1; printf 'BTSTATE\n12\n%s\n' "$count"; [ -z "$connected" ] || echo "$connected";;
 esac
}
am(){ echo "$*" >> "$ST/calls"; }
fail(){ echo "FAIL $*";exit 1; }
tick(){ echo "$1" > "$PROC/uptime"; echo "$2" > "$NET/wlan0/ifindex"; startup_tick; }
_route=1; _ha=1; _dh=1; _peer=1; _tcp=connected; connected=true; count=2
BID=first; tick 10 13; [ "$(cat "$ST/aa-phone")" = "$target" ] && [ "$(stat -c %a "$ST/aa-phone")" = 600 ] || fail remember
aa=''; cpaddr=''; _tcp=none; _peer=0
tick 94 '';tick 107 14;tick 120 14;tick 150 14;tick 182 14
[ ! -e "$ST/calls" ] || fail reinsert
restart(){ . package/svc/dongle.sh; export PATH=$orig;pick 8851bu;BID=$1; }
restart first;tick 190 14;tick 207 14; [ ! -e "$ST/calls" ] || fail restart
restart second;tick 21 15;tick 29 15; [ ! -e "$ST/calls" ] || fail early
tick 30 15;grep -q "deviceAddress $target" "$ST/calls" || fail startup
aa=$target;_tcp=connected;_peer=1;tick 32 15;tick 65 15
aa=null;_tcp=none;_peer=0;_route=0;_ha=0;tick 80 15;_route=1;_ha=1;tick 105 15;tick 117 15
tick 119 16;tick 130 16
[ "$(wc -l < "$ST/calls")" = 1 ] || fail duplicate
restart third;tick 20 12;tick 30 12;tick 59 12;tick 88 12;tick 120 12
[ "$(wc -l < "$ST/calls")" = 4 ] || fail limit
restart fourth;tick 21 17;tick 23 '';tick 25 18;tick 40 18;tick 90 18
[ "$(wc -l < "$ST/calls")" = 4 ] || fail cancel
rm -rf "$T"; echo PASS

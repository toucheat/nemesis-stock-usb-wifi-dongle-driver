#!/system/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# Modified by toucheat on 2026-12-31 from neev-c5g BlackR 0.1.14 for stock hotspot support.
# NEMESIS Stock USB Wi-Fi Dongle Driver 1.0.10
# Package integration by toucheat. Android owns the hotspot and DHCP.
# The USB guard keeps Android accessory requests away from supported adapters.
export PATH=/sbin:/vendor/bin:/system/sbin:/system/bin:/system/xbin
ID=toucheat.wifi.dongle.driver
APP=${APP:-/data/nemesis/apps/$ID}
ST=${ST:-/data/local/tmp/$ID}
DRVD=${DRVD:-$APP/drv}
MODS="88x2bu 8812au 8851bu"
MOD=88x2bu   # the one for the dongle that is in, or the one that is loaded (pick)
IFN=wlan0
USB_SYS=${USB_SYS:-/sys/bus/usb/devices}
USBFS=${USBFS:-/dev/bus/usb}
NET=${NET:-/sys/class/net}
PROC=${PROC:-/proc}
GUARDF=${GUARDF:-/dev/.$ID.aoa}
IDS_88x2bu=" 0846:9055 0b05:1841 0b05:184c 0bda:b812 0bda:b82c 13b1:0043 13b1:0045 2001:331c 2001:331e 2001:331f 20f4:808a 2357:0115 2357:012d 2357:012e 2357:0138 7392:b822 7392:c822 "
IDS_8812au=" 0409:0408 0411:025d 04bb:0952 050d:1106 050d:1109 0586:3426 0789:016e 07b8:8812 0846:9051 0b05:17d2 0bda:8812 0bda:881a 0bda:881b 0bda:881c 0df6:0074 0e66:0022 1058:0632 13b1:003f 148f:9097 1740:0100 2001:330e 2001:3313 2001:3315 2001:3316 2019:ab30 20f4:805b 2357:0101 2357:0103 2357:010d 2357:010e 2357:010f 2357:0122 2604:0012 7392:a822 "
IDS_8851bu=" 0bda:b831 0bda:b851 3625:010b 7392:e611 "
CDID=0bda:1a2b   # a Realtek dongle that shows its driver disc first (cd_out)
umask 077

up() { _up=; { read _up _upx < $PROC/uptime; } 2>/dev/null; _up=${_up%%.*}; case "$_up" in ''|*[!0-9]*) _up=0 ;; esac; }
log() { up; echo "[${_up}s] $*"; }
rd() { _r=; { read -r _r < "$1"; } 2>/dev/null; }
bid() { rd $PROC/sys/kernel/random/boot_id; BID=${_r:-none}; }
n3() { case ${#1} in 1) echo 00$1 ;; 2) echo 0$1 ;; *) echo $1 ;; esac; }
N3=; v3() { case ${#1} in 1) N3=00$1 ;; 2) N3=0$1 ;; *) N3=$1 ;; esac; }
SYSMOD=${SYSMOD:-/sys/module}
has_mod() { [ -e $SYSMOD/$1/initstate ]; }   # only loadable modules have this file, so a built-in one does not count
mod_of() {
  DMODN=
  case "$IDS_88x2bu" in *" $1 "*) DMODN=88x2bu; return 0 ;; esac
  case "$IDS_8812au" in *" $1 "*) DMODN=8812au; return 0 ;; esac
  case "$IDS_8851bu" in *" $1 "*) DMODN=8851bu; return 0 ;; esac
  return 1
}
is_id() { [ "$1" = $CDID ] || mod_of "$1"; }   # for the AOA guard: ours, as a disc too
pick() { MOD=$1; DRV=$DRVD/$1.ko; RFI=$PROC/net/rtl$1/$IFN/rf_info; }
loaded_mod() { for _m in $MODS; do has_mod $_m && { pick $_m; return 0; }; done; return 1; }

find_dongle() {
  DEV=; DID=; DBUS=; DNUM=; DNEED=
  for _d in $USB_SYS/*; do
    case "${_d##*/}" in usb*|*:*) continue ;; esac
    rd $_d/idVendor; _v=$_r; rd $_d/idProduct; _p=$_r
    mod_of "$_v:$_p" || continue
    rd $_d/busnum; _b=$_r; rd $_d/devnum; _n=$_r
    case "$_b$_n" in ''|*[!0-9]*) continue ;; esac
    DEV=$_d; DID=$_v:$_p; DBUS=$_b; DNUM=$_n; DNEED=$DMODN
    return 0
  done
  return 1
}

SG=${SG:-/sys/class/scsi_generic}; CDOUT=${CDOUT:-$APP/bin/cdout}; CDN=0; CDLAST=
cd_out() {
  [ $CDN -lt 5 ] && [ -x $CDOUT ] || return 0
  for _s in $SG/sg*; do
    rd $_s/device/type; [ "$_r" = 5 ] || continue
    _q=$(cd -P $_s/device 2>/dev/null && pwd -P)
    while [ -n "$_q" ] && [ ! -f "$_q/idVendor" ]; do _q=${_q%/*}; done
    [ -n "$_q" ] || continue
    rd $_q/idVendor; _v=$_r; rd $_q/idProduct; [ "$_v:$_r" = $CDID ] || continue
    rd $_q/devnum; [ "$_r" != "$CDLAST" ] || continue
    CDLAST=$_r; CDN=$((CDN + 1)); rd $_s/dev
    log "dongle $CDID shows its driver disc (${_s##*/}): ejected -> $($CDOUT ${_r%%:*} ${_r##*:} 2>&1)"
    return 0
  done
}

bus_modem() {
  _hp=$(cd -P "$USB_SYS/usb$1" 2>/dev/null && pwd -P)
  case "$_hp" in *tcc-ehci*) return 0 ;; esac
  return 1
}

guard_bus() {
  GBUS=
  if [ -n "$DBUS" ]; then
    GBUS=$DBUS
    _hp=$(cd -P "$USB_SYS/usb$DBUS" 2>/dev/null && pwd -P)
    if [ -n "$_hp" ] && [ "$_hp" != "$BUSW" ]; then echo "$DBUS $_hp" > $ST/bus 2>/dev/null; BUSW=$_hp; fi
  elif [ -f $ST/bus ]; then
    _rb=; _rp=; read _rb _rp < $ST/bus 2>/dev/null
    _hp=$(cd -P "$USB_SYS/usb$_rb" 2>/dev/null && pwd -P)
    [ -n "$_rp" ] && [ "$_hp" = "$_rp" ] && GBUS=$_rb
  fi
  [ -n "$GBUS" ] || for _d in $USB_SYS/usb*; do
    case "$(cd -P "$_d" 2>/dev/null && pwd -P)" in */ehci-mux*) GBUS=${_d##*/usb}; break ;; esac
  done
  case "$GBUS" in ''|*[!0-9]*) GBUS=; return 1 ;; esac
  [ "$GBUS" -ge 1 ] && [ "$GBUS" -le 127 ] || { GBUS=; return 1; }
  bus_modem $GBUS && { GBUS=; return 1; }
  return 0
}

taken() {
  TAKEN=" "
  for _d in $USB_SYS/*; do
    case "${_d##*/}" in usb*|*:*) continue ;; esac
    rd $_d/busnum; [ "$_r" = "$GBUS" ] || continue
    rd $_d/idVendor; _v=$_r; rd $_d/idProduct; _p=$_r
    is_id "$_v:$_p" && continue
    rd $_d/devnum; case "$_r" in ''|*[!0-9]*) ;; *) TAKEN="$TAKEN$_r " ;; esac
  done
}

guard_arm() {
  GMADE=0
  taken
  v3 $GBUS; _gp=$USBFS/$N3
  [ -d $_gp ] && [ ! -L $_gp ] || return 0
  _g1=; [ -f $GUARDF ] && read _g1 < $GUARDF 2>/dev/null
  [ "$_g1" = "$BID" ] || { echo "$BID" > $GUARDF 2>/dev/null || return 0; }
  _i=2
  while [ $_i -le 127 ]; do
    v3 $_i; _s=$_gp/$N3
    if [ ! -e $_s ] && [ ! -L $_s ] && case "$TAKEN" in *" $_i "*) false ;; *) true ;; esac; then
      mkdir $_s 2>/dev/null && { echo "$_s" >> $GUARDF; GMADE=$((GMADE + 1)); }
    fi
    _i=$((_i + 1))
  done
  return 0
}

guard_swap() {
  [ -n "$DBUS" ] && [ "$DBUS" = "$GBUS" ] || return 0
  _s=$USBFS/$(n3 $DBUS)/$(n3 $DNUM)
  [ -d $_s ] && return 0
  if [ -e $_s ] && [ ! -L $_s ] && rm -f $_s 2>/dev/null && mkdir $_s 2>/dev/null; then
    echo "$_s" >> $GUARDF
    log "AOA guard: the dongle's node existed before the guard ($_s): replaced by an empty folder (the stock AOA request may already have reached it: unplug and replug the dongle if wlan0 doesn't come up)"
  fi
}

guard_others() {
  [ -n "$GBUS" ] && [ -f $GUARDF ] || return 0
  for _d in $USB_SYS/*; do
    case "${_d##*/}" in usb*|*:*) continue ;; esac
    rd $_d/busnum; [ "$_r" = "$GBUS" ] || continue
    rd $_d/idVendor; _v=$_r; rd $_d/idProduct; _p=$_r
    is_id "$_v:$_p" && continue
    rd $_d/devnum; _n=$_r
    case "$_n" in ''|*[!0-9]*) continue ;; esac
    _s=$USBFS/$(n3 $GBUS)/$(n3 $_n)
    [ -d $_s ] && [ ! -L $_s ] || continue
    grep -q "^$_s\$" $GUARDF 2>/dev/null || continue
    rmdir $_s 2>/dev/null && echo add > $_d/uevent 2>/dev/null && log "AOA guard: gave $_v:$_p its node back ($_s)"
  done
}

USIG=; GHOT=0; GAT=0; BUSW=
guard() {
  [ -f $ST/noguard ] && return 0
  _sig=; for _d in $USB_SYS/*; do case "${_d##*/}" in *:*) continue ;; esac; rd $_d/devnum; _sig="$_sig ${_d##*/}=$_r"; done
  up
  if [ "$_sig" != "$USIG" ]; then USIG=$_sig; GHOT=4; fi
  if [ $GHOT -gt 0 ]; then GHOT=$((GHOT - 1)); elif [ $_up -lt $GAT ]; then return 0; fi
  GAT=$((_up + 60))
  find_dongle
  guard_bus || return 0
  guard_arm
  [ $GMADE -gt 0 ] && log "AOA guard: bus $(n3 $GBUS), $GMADE free slots blocked"
  guard_swap
  guard_others
}

PSOUT=; PSAT=0; NL='
'
psnow() { up; PSOUT=$(ps 2>/dev/null); PSAT=$((_up + ${PS_GAP:-15})); }
psdue() { up; [ $_up -lt $PSAT ] && [ -n "$PSOUT" ] || psnow; }
nlive() {   # NLIVE: processes named like $1 in PSOUT that aren't zombies; no fork
  NLIVE=0; case "$PSOUT" in *$1*) ;; *) return 0 ;; esac
  _ifs=$IFS; IFS=$NL
  for _l in $PSOUT; do case "$_l" in *" Z "*) ;; *$1*) NLIVE=$((NLIVE + 1)) ;; esac; done
  IFS=$_ifs
}
live() { psdue; nlive "$1"; [ $NLIVE -gt 0 ]; }
stock_busy() { psnow; nlive hostapd; [ $NLIVE -gt 0 ] && return 0; nlive wpa_supplicant; [ $NLIVE -gt 0 ]; }   # before insmod: always asked fresh

APAT=0; APN=0
ours() {
  [ -d "$NET/$IFN/device/driver/module" ] || return 1
  rd "$NET/$IFN/ifindex"
  [ -n "$_r" ] || return 1
  [ "$OWNIX" != "$IFN:$_r:$MOD" ] || return 0
  _path=$(cd -P "$NET/$IFN/device/driver/module" 2>/dev/null && pwd -P)
  [ "$_path" = "$SYSMOD/$MOD" ] || { return 1; }
  OWNIX="$IFN:$_r:$MOD"
}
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
    up
    if [ "$_up" -ge "${FWTIME:-0}" ]; then
      FWTIME=$((_up + 15))
      FWSTATE=missing
      case "$(iptables -S NEM_WPP 2>/dev/null | grep 40515)" in *"-i $IFN "*) FWSTATE=present ;; esac
    fi
  else
    FWSTATE=unchecked; FWTIME=0
  fi
  if [ "$_route" = 1 ] && [ "$READY_AT" = 0 ]; then PSAT=0; fi
  _ha=0; _dh=0; _channel=na
  live hostapd && _ha=1
  live dnsmasq && _dh=1
  if [ -r "$RFI" ]; then
    rd "$RFI"; _rf=${_r#cur_ch=}; _rf=${_rf%%,*}
    case "$_rf" in ''|*[!0-9]*) ;; *) _channel=$_rf ;; esac
  fi
  _line="mode=$IFN route=$_route peer=$_peer tcp40515=$_tcp ch=$_channel fw40515=$FWSTATE hostapd=$_ha dnsmasq=$_dh"
  if [ "$_line" != "$XLAST" ]; then
    log "wifi: $_line"
    echo "$_line" > "$ST/wifi-now.txt"
    if [ -d "$NET/$IFN" ]; then echo "$_line" > "$ST/wifi-active.txt"; fi
    if [ "$_route" = 1 ]; then echo "$_line" > "$ST/wifi-last.txt"; fi
    XLAST=$_line
  fi
}
native_tick() {
  ours || { APAT=0; APN=0; return 0; }
  live hostapd && { APN=0; return 0; }
  up; [ "$_up" -ge "$APAT" ] || return 0
  APAT=$((_up + 30))
  [ "$APN" -lt 4 ] || return 0
  for _jar in /data/nemesis/apps/wireless.projection/bin/nemap.jar /data/nemesis/packages/wireless.projection/bin/nemap.jar; do
    [ -f "$_jar" ] || continue
    APN=$((APN + 1))
    _ans=$(CLASSPATH=$_jar app_process /system/bin NemAp up 2>&1)
    _rc=$?
    case "$_ans" in
      *"projection AP started"*) _result=start-request ;;
      *"no wifi service"*) _result=no-service ;;
      *"no AP configuration"*) _result=no-config ;;
      *"Exception"*) _result=exception ;;
      "") _result=silent ;;
      *) _result=other ;;
    esac
    log "wifi: NemAp up rc=$_rc attempt=$APN result=$_result"
    PSAT=0; return 0
  done
  [ "$APN" -ne 0 ] || log "wifi: Enable Wireless Features helper unavailable"
  APN=1
}
say() { am broadcast -a com.hkmc.intent.action.TOAST -e com.hkmc.intent.extra.TOAST_MESSAGE "$1" --ez com.hkmc.intent.extra.TOAST_POPUPSHOWING true >/dev/null 2>&1; }
untry() { rm -f $ST/try; sync & }

load() {
  pick $DNEED
  if [ ! -s $DRV ]; then log "driver: $DRV missing"; return 1; fi
  if [ -e $NET/$IFN ]; then log "driver: $IFN already exists (another driver has it), dongle not loaded this boot"; return 1; fi
  rm -f "$ST/rc" "$ST/rc.tmp"
  echo "$BID" > $ST/try.tmp 2>/dev/null && mv $ST/try.tmp $ST/try 2>/dev/null
  _t=; [ -f $ST/try ] && read _t < $ST/try 2>/dev/null
  [ "$_t" = "$BID" ] || { log "driver: can't write $ST/try, not loading"; return 1; }
  sync   # the marker is for a kernel that dies in insmod: /data itself writes only every 5 s
  log "driver: insmod $MOD ifname=$IFN (dongle $DID, bus $DBUS)"
  set -- "ifname=$IFN" "if2name=wlx%d"
  # NEMESIS reads the firmware ID from ro.build.product (model.region.build).
  if [ "$MOD" = 8851bu ]; then
    _product=$(getprop ro.build.product 2>/dev/null) || _product=
    case "$_product" in
      ""|.*|*[!A-Za-z0-9._-]*) _region= ;;
      *) _region=${_product#*.} ;;
    esac
    case "$_region" in
      KOR.?*)
        set -- "$@" rtw_country_code=KR
        log "driver: 8851bu country=KR" ;;
      *) log "driver: 8851bu country=default" ;;
    esac
  fi
  ( insmod "$DRV" "$@" > "$ST/insmod.out" 2>&1
    _exit=$?
    if echo "$_exit" > "$ST/rc.tmp" && mv "$ST/rc.tmp" "$ST/rc"; then
      rm -f "$ST/try"
      sync
    fi
  ) &
  _w=0
  while [ ! -f $ST/rc ] && [ $_w -lt 15 ]; do sleep 1; _w=$((_w + 1)); done
  _rc=; [ -f $ST/rc ] && read _rc < $ST/rc 2>/dev/null
  _o=; [ -s $ST/insmod.out ] && read -r _o < $ST/insmod.out 2>/dev/null
  if [ -z "$_rc" ]; then log "driver: insmod still running after 15 s"; return 1; fi
  if [ "$_rc" != 0 ] || ! has_mod $MOD; then log "driver: insmod failed (rc=$_rc ${_o})"; untry; return 1; fi
  untry; _w=0   # insmod came back: whatever wlan0 does now is no hang
  while [ ! -e $NET/$IFN ] && [ $_w -lt 10 ]; do sleep 1; _w=$((_w + 1)); done
  DSN=0
  if [ -e $NET/$IFN ]; then
    _dl=$(cd -P $NET/$IFN/device/driver 2>/dev/null && pwd -P)
    log "driver: loaded, $IFN is up as ${_dl##*/}"
    return 0
  fi
  log "driver: module loaded but no $IFN yet (is the dongle plugged in?)"
  find_dongle && say "Reconnect the USB Wi-Fi adapter." &
  return 0
}

DSN=0; _ds=
drvstat() {
  DSN=$((DSN - 1)); [ $DSN -lt 0 ] || return 0
  DSN=9; _ds=$(getprop wlan.driver.status 2>/dev/null)
  if has_mod $MOD && [ -e $NET/$IFN ] && [ "$_ds" != ok ] && [ ! -f $ST/noprop ]; then
    setprop wlan.driver.status ok 2>/dev/null
    log "wlan.driver.status: '$_ds' -> ok ($MOD holds $IFN)"
    _ds=ok
  fi
}

snap() {
  _sw=n; [ -e $NET/$IFN ] && _sw=y
  _sm=n; has_mod $MOD && _sm=y
  _sb=n; has_mod bcmdhd && _sb=y
  _sh=n; live hostapd && _sh=y
  _snap="$MOD=$_sm bcmdhd=$_sb $IFN=$_sw hostapd=$_sh driver.status=$_ds dongle=${DID:-none}"
}

WPREV=; OTHER=
# One root-only, atomically replaced record of the last confirmed AA phone.
# Never infer the Bluetooth address from an ARP entry.
LAST_IF=; LAST_PHONE=; QUERY_AT=0
PENDING=; TRIES=0; READY_AT=0; DEADLINE=0; NEXT_TRY=0
HAD_TCP=0; RC_LAST=
valid_phone() {
  case "$1" in
    00:00:00:00:00:00|FF:FF:FF:FF:FF:FF|02:00:00:00:00:00|*[!0-9A-Fa-f:]*|*::*|:*|*:|*:*:*:*:*:*:*) return 1 ;;
    ??:??:??:??:??:??) return 0 ;;
    *) return 1 ;;
  esac
}
rc_note() {
  [ "$RC_LAST" != "$1" ] || return 0
  RC_LAST=$1
  log "startup: $1"
  echo "$1" > "$ST/startup.txt"
}
remember_phone() {
  valid_phone "$PP_ADDR" || return 1
  if [ "$LAST_PHONE" != "$PP_ADDR" ]; then
    LAST_PHONE=$PP_ADDR
    rm -f "$ST/aa-phone.new"
    (umask 077; echo "$LAST_PHONE" > "$ST/aa-phone.new") &&
      chmod 600 "$ST/aa-phone.new" && mv "$ST/aa-phone.new" "$ST/aa-phone" ||
      { rc_note "phone confirmed, save failed"; return 0; }
  fi
  rc_note "wireless AA session confirmed"
}
pp_read() {
  PP_KIND=unknown; PP_ADDR=
  _pp=$(CLASSPATH="$APP/bin/projection-state.jar" app_process /system/bin ProjectionState 2>/dev/null) || return 1
  case "$_pp" in *PPSTATE"$NL"*"$NL"*"$NL"PPSTATE*) ;; *) return 1 ;; esac
  _pp=${_pp#*PPSTATE"$NL"}; _pp=${_pp%%"$NL"PPSTATE*}
  _aa=${_pp%%"$NL"*}; _cp=${_pp#*"$NL"}
  case "$_cp" in ''|null) ;; *) PP_KIND=other; return 0 ;; esac
  case "$_aa" in
    ''|null) PP_KIND=idle ;;
    *) valid_phone "$_aa" || return 1; PP_KIND=aa; PP_ADDR=$_aa ;;
  esac
  return 0
}
bt_ready() {
  _bt=$(CLASSPATH="$APP/bin/bt-check.jar" app_process /system/bin BtCheck "$PENDING" 2>/dev/null) ||
    { rc_note "Bluetooth query unavailable"; return 1; }
  case "$_bt" in *BTSTATE"$NL"*) _bt=${_bt#*BTSTATE"$NL"} ;; *) rc_note "Bluetooth result unavailable"; return 1 ;; esac
  case "$_bt" in
    12"$NL"*"$NL"true) BT_GATE=connected; return 0 ;;
    12"$NL"*"$NL"false) rc_note "waiting for the previous phone on Bluetooth" ;;
    12"$NL"1) BT_GATE=single-bond; return 0 ;;
    12"$NL"*) rc_note "Bluetooth target ambiguous, waiting" ;;
    *) rc_note "previous phone not paired or Bluetooth not ready" ;;
  esac
  return 1
}
startup_tick() {
  up; _now=$_up
  _ix=
  if ours; then _ix=$_r; fi
  if [ "$LAST_IF" != "$_ix" ]; then
    LAST_IF=$_ix; READY_AT=0; NEXT_TRY=0; TRIES=0; DEADLINE=0
    PENDING=; QUERY_AT=0; HAD_TCP=0; PSAT=0
    if [ -z "$_ix" ]; then rc_note "adapter absent"; return 0; fi
    # Arm only the first interface in a boot, even across service restarts.
    rd "$ST/aa-boot"
    if [ -n "$BID" ] && [ "$BID" != none ] && [ "$_r" != "$BID" ] &&
       echo "$BID" > "$ST/aa-boot.tmp" && mv "$ST/aa-boot.tmp" "$ST/aa-boot"; then
      rd "$ST/aa-phone"
      if valid_phone "$_r"; then LAST_PHONE=$_r; PENDING=$LAST_PHONE; fi
      if [ -n "$PENDING" ]; then rc_note "waiting for startup hotspot"
      else rc_note "waiting for first successful AA session"; fi
    else
      rc_note "hotspot support only, no AA request"
    fi
  fi
  [ -n "$_ix" ] || return 0
  if [ "$_route$_ha$_dh" != 111 ]; then
    if [ "$READY_AT" != 0 ]; then PENDING=; fi
    READY_AT=0; return 0
  fi
  if [ "$READY_AT" = 0 ]; then
    READY_AT=$((_now+9))
    [ "$DEADLINE" -gt 0 ] || DEADLINE=$((_now+90))
    [ -z "$PENDING" ] || rc_note "hotspot ready, allowing normal AA start"
  fi
  if [ -n "$PENDING" ] && [ "$_now" -ge "$DEADLINE" ]; then
    PENDING=; rc_note "AA retry window closed"
  fi
  if [ "$_tcp" = connected ] && [ "$HAD_TCP" = 0 ]; then QUERY_AT=0; HAD_TCP=1; fi
  [ "$_tcp" = connected ] || HAD_TCP=0
  [ "$_now" -ge "$QUERY_AT" ] || return 0
  if [ -z "$PENDING" ]; then
    [ "$_peer" = 1 ] || [ "$HAD_TCP" = 1 ] || return 0
  elif [ "$_now" -lt "$READY_AT" ] && [ "$HAD_TCP" = 0 ]; then return 0; fi
  QUERY_AT=$((_now+9))
  pp_read || { rc_note "projection state unavailable, no request"; return 0; }
  case "$PP_KIND" in
    other) PENDING=; QUERY_AT=$((_now+30)); rc_note "other projection active"; return 0 ;;
    aa)
      if [ "$HAD_TCP" = 1 ] || [ "$_peer" = 1 ]; then
        PENDING=; remember_phone; QUERY_AT=$((_now+60))
      else
        rc_note "AA still reported active, waiting"
      fi
      return 0 ;;
  esac
  [ -n "$PENDING" ] || { QUERY_AT=$((_now+24)); return 0; }
  [ "$HAD_TCP" = 0 ] && [ "$_now" -ge "$NEXT_TRY" ] && [ "$_now" -ge "$READY_AT" ] || return 0
  if [ "$TRIES" -ge 3 ]; then PENDING=; rc_note "AA retry limit reached"; return 0; fi
  bt_ready || return 0
  # Recheck after the helper returns. Do not request for a vanished adapter.
  ours && [ "$_r" = "$LAST_IF" ] || return 0
  TRIES=$((TRIES+1)); NEXT_TRY=$((_now+24))
  if am broadcast --user 0 -p com.daudio.app.phoneprojection \
    -a com.daudio.app.PhoneProjection.Wireless.SEND_CONNECTION_PHONEPROJECTION \
    --es deviceAddress "$PENDING" >/dev/null 2>&1; then
    rc_note "AA request $TRIES sent ($BT_GATE)"
  else
    rc_note "AA request $TRIES failed ($BT_GATE)"
  fi
}


round() {
  guard
  [ -f $ST/try ] && [ -f $ST/rc ] && untry
  if [ $LOADED = 0 ]; then
    if [ -z "$DEV" ]; then
      cd_out
      [ "$WLAST" = nodongle ] || { log "waiting for a supported USB Wi-Fi dongle"; WLAST=nodongle; }
    elif stock_busy && [ $WAITED -lt 60 ]; then
      QUIET=0; WAITED=$((WAITED + 1))
      [ "$WLAST" = busy ] || { log "stock Wi-Fi busy (hostapd/wpa_supplicant): waiting"; WLAST=busy; }
    else
      QUIET=$((QUIET + 1)); WAITED=$((WAITED + 1))
      if [ $QUIET -ge 2 ] || [ $WAITED -ge 60 ]; then
        if load; then LOADED=1; else LOADED=2; fi
      fi
    fi
  elif [ $LOADED = 1 ] && [ -n "$DEV" ] && [ "$DNEED" != "$MOD" ] && [ "$OTHER" != "$DID" ]; then
    OTHER=$DID; log "dongle $DID needs $DNEED, $MOD is loaded: after a restart of the head unit"
    say "Restart the head unit to use this adapter." &
  fi
  _wn=n; [ -e $NET/$IFN ] && _wn=y
  [ "$WPREV" = "$_wn" ] || DSN=0
  if ours; then drvstat; fi
  WPREV=$_wn
  if [ "$_wn" = y ]; then
    rd "$NET/$IFN/ifindex"
    if [ "$LAST_IF" != "$_r" ]; then APAT=0; APN=0; PSAT=0; FWTIME=0; fi
  fi
  native_tick
  xstatus
  startup_tick
  snap
  [ "$_snap" = "$LAST" ] || { log "$_snap"; LAST=$_snap; }
}
nap() {
  NAP=3
  if [ $LOADED = 0 ]; then
    [ -z "$DEV" ] || NAP=1
    _nn=1; while [ $_nn -lt $NAP ]; do sleep 1; guard; [ -z "$DEV" ] || return 0; _nn=$((_nn + 1)); done
    sleep 1; return 0
  fi
  sleep $NAP & wait $!
}

boot_policy() {
  SKIP=0
  rm -f "$ST/notice"
  rd "/dev/.$ID.1010-install"
  if [ "$_r" = "$BID" ] && [ "$BID" != none ] && ! loaded_mod; then
    SKIP=1
    echo "Installation complete. Connect the Wi-Fi adapter and restart the head unit." > "$ST/notice"
    log "driver: installation boot, waiting for restart before module load"
    return 0
  fi
  rd "$ST/try"
  if [ -n "$_r" ] && [ "$_r" != "$BID" ]; then
    rd "$ST/rc"
    case "$_r" in
      ''|*[!0-9]*)
        SKIP=1
        echo "Previous load interrupted. Restart once to retry." > "$ST/notice"
        log "driver: interrupted load, skipping this boot for safety. Restart once to retry" ;;
      *) log "driver: prior insmod returned rc=$_r before reboot" ;;
    esac
    untry
  fi
}
main() {
  [ ! -L "$ST" ] && mkdir -p "$ST" && chmod 700 "$ST" || exit 1
  bid
  echo "waiting for a wireless AA session" > "$ST/startup.txt"
  pick "$MOD"
  rm -f "$ST/wifi-last.txt" "$ST/wifi-active.txt" "$ST/wifi-now.txt"
  log "toucheat 1.0.10 starting on $IFN"
  trap 'exit 0' TERM
  case "$(getprop ro.board.platform 2>/dev/null)" in
    tcc803x) ;;
    *) log "not a tcc803x head unit: this driver is built for tcc803x, idle"; while :; do sleep 3600; done ;;
  esac
  boot_policy
  until [ "$(getprop sys.boot_completed 2>/dev/null)" = 1 ]; do guard; sleep 1; done
  log "Android is up"
  if [ -s "$ST/notice" ]; then
    rd "$ST/notice"
    say "$_r" &
  fi
  LOADED=0; [ $SKIP = 1 ] && LOADED=2
  loaded_mod && LOADED=1 && log "driver: $MOD already loaded (service restarted)"
  QUIET=0; WAITED=0; LAST=; WLAST=
  while :; do
    round
    nap
  done
}

loaded_mod || pick 88x2bu
[ "$TOUCHEAT_TEST_LIB" = 1 ] || main

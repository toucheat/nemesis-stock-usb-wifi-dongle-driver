#!/system/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# Updated by toucheat on 2027-01-01 for 1.1.4 with on-demand diagnostics.
# Modified by toucheat on 2026-12-31 from neev-c5g BlackR 0.1.14 for stock hotspot support.
# USB Wi-Fi Dongle Driver 1.1.4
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
pick() { MOD=$1; }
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

USIG=; GHOT=0; BUSW=; FORCE_USB=1
guard() {
  if [ -f "$ST/noguard" ]; then find_dongle; GHOT=0; return 0; fi
  _sig=; for _d in $USB_SYS/*; do case "${_d##*/}" in *:*) continue ;; esac; rd $_d/devnum; _sig="$_sig ${_d##*/}=$_r"; done
  if [ "$_sig" != "$USIG" ] || [ "$FORCE_USB" = 1 ]; then
    USIG=$_sig; GHOT=4; FORCE_USB=0
  fi
  [ "$GHOT" -gt 0 ] || return 0
  GHOT=$((GHOT - 1))
  find_dongle
  guard_bus || return 0
  guard_arm
  [ $GMADE -gt 0 ] && log "AOA guard: bus $(n3 $GBUS), $GMADE free slots blocked"
  guard_swap
  guard_others
}

PSOUT=; NL='
'
HOSTAPD=unknown
psnow() {
  PSOUT=$(ps 2>/dev/null)
  nlive hostapd
  HOSTAPD=n; [ "$NLIVE" -eq 0 ] || HOSTAPD=y
}

nlive() {   # NLIVE: processes named like $1 in PSOUT that aren't zombies; no fork
  NLIVE=0; case "$PSOUT" in *$1*) ;; *) return 0 ;; esac
  _ifs=$IFS; IFS=$NL
  for _l in $PSOUT; do case "$_l" in *" Z "*) ;; *$1*) NLIVE=$((NLIVE + 1)) ;; esac; done
  IFS=$_ifs
}
stock_busy() { psnow; [ "$HOSTAPD" = y ] && return 0; nlive wpa_supplicant; [ $NLIVE -gt 0 ]; }   # before insmod: always asked fresh

DRV_AT=0; APAT=0; APN=0
ours() {
  [ -d "$NET/$IFN/device/driver/module" ] || return 1
  rd "$NET/$IFN/ifindex"
  [ -n "$_r" ] || return 1
  [ "$OWNIX" != "$IFN:$_r:$MOD" ] || return 0
  _path=$(cd -P "$NET/$IFN/device/driver/module" 2>/dev/null && pwd -P)
  [ "$_path" = "$SYSMOD/$MOD" ] || { return 1; }
  OWNIX="$IFN:$_r:$MOD"
}
WATCH=$APP/bin/usb-events
WAIT_IP=0; READY_IF=; READY_USB=; AP_START=; AP_DONE=0; IP_TRIES=0; IP_AT=0
# Only a new physical adapter enumeration AND a new interface can request iAP2.
# The first ready interface, lease renewals and link flaps never trigger it.
local_ip() {
  if [ -x "$WATCH" ]; then
    "$WATCH" ipv4 && return 0
  fi
  ip -4 addr show dev wlan0 2>/dev/null | while read -r _k _v _rest; do
    [ "$_k" = inet ] || continue
    case "$_v" in 0.0.0.0/*) continue ;; esac
    echo "${_v%/*}"; break
  done
}
projection_ready() {
  [ -n "$DNUM" ] && [ "$DNEED" = "$MOD" ] || return 0
  _key=$DBUS:$DNUM
  # Confirm the USB parent when sysfs exposes it.
  rd "$NET/$IFN/device/../devnum"
  [ -z "$_r" ] || [ "$_r" = "$DNUM" ] || return 0
  [ "$READY_IF" != "$LAST_IF" ] || return 0
  if [ -z "$READY_IF" ] || [ "$READY_USB" = "$_key" ]; then
    # Initial connection or virtual interface reset. No address lookup.
    READY_IF=$LAST_IF; READY_USB=$_key
    return 0
  fi
  # A new adapter enumeration and interface are both required.
  WAIT_IP=1
  if [ "$IP_AT" -gt 0 ] && [ "$_up" -ge "$IP_AT" ]; then
    IP_AT=0; IP_TRIES=$((IP_TRIES-1))
  fi
  _ip=$(local_ip)
  if [ -z "$_ip" ]; then
    if [ "$IP_TRIES" -gt 0 ] && [ "$IP_AT" = 0 ]; then IP_AT=$((_up+1)); fi
    return 0
  fi
  ours && [ "$_r" = "$LAST_IF" ] || return 0
  READY_IF=$LAST_IF; READY_USB=$_key; WAIT_IP=0; IP_AT=0
  log "wifi: wlan0 IPv4=$_ip ifindex=$LAST_IF"
  log "wifi: USB replug, requesting CarPlay iAP2 once (ifindex=$LAST_IF)"
  am broadcast -a android.tcc.iap2.debug.trigger --ei comp 5 >/dev/null 2>&1
  log "wifi: iAP2 broadcast rc=$? (request only)"
}
native_tick() {
  [ -n "$LAST_IF" ] || return 0
  # The two short deadlines only check the property, without launching Java.
  if [ "$DRV_AT" -gt 0 ]; then
    up
    if [ "$_up" -ge "$DRV_AT" ]; then
      DRV_AT=0
      drvstat || return 0
      if [ "$REPAIRED" = 0 ] && [ "$_up" -lt "$((AP_START+2))" ]; then
        DRV_AT=$((AP_START+2))
      fi
    fi
  fi
  [ "$AP_DONE" != 2 ] || return 0
  if [ "$AP_DONE" = 1 ] && [ "$READY_IF" = "$LAST_IF" ]; then return 0; fi
  up
  if [ "$AP_DONE" = 0 ]; then
    [ "$APAT" -le "$_up" ] || return 0
    psnow
    if [ "$HOSTAPD" != y ]; then request_ap; fi
    [ "$HOSTAPD" = y ] || return 0
    AP_DONE=1; APAT=0; APN=0
  fi
  projection_ready
}
request_ap() {
  # Absolute uptime prevents event bursts and listener restarts resetting the window.
  up
  [ -n "$AP_START" ] || AP_START=$_up
  _age=$((_up - AP_START))
  if [ "$_age" -ge 180 ]; then
    APAT=0; AP_DONE=2
    log "wifi: hotspot startup timed out after 180s ($APN attempts)"
    return 0
  elif [ "$_age" -lt 10 ]; then APAT=$((AP_START + 10))
  elif [ "$_age" -lt 60 ]; then APAT=$((_up + 5))
  else APAT=$((_up + 10)); fi
  if [ "$APAT" -gt "$((AP_START+180))" ]; then APAT=$((AP_START+180)); fi
  for _jar in /data/nemesis/apps/wireless.projection/bin/nemap.jar /data/nemesis/packages/wireless.projection/bin/nemap.jar; do
    [ -f "$_jar" ] || continue
    [ "$CHECKED" = 1 ] || drvstat || return 0
    APN=$((APN + 1))
    _ans=$(CLASSPATH=$_jar app_process /system/bin NemAp up 2>&1)
    _rc=$?
    if [ "$APN" = 1 ]; then
      # Time from completion, including any app_process startup cost.
      up
      AP_START=$_up; DRV_AT=$((_up+1)); APAT=$((_up+10))
      case "$_ans" in
        *"no wifi service"*|*"no AP configuration"*|*"Exception"*) APAT=$((_up+2)) ;;
      esac
      [ "$_rc" = 0 ] || APAT=$((_up+2))
    fi
    case "$_ans" in
      *"projection AP started"*) _result=start-request ;;
      *"no wifi service"*) _result=no-service ;;
      *"no AP configuration"*) _result=no-config ;;
      *"Exception"*) _result=exception ;;
      "") _result=silent ;;
      *) _result=other ;;
    esac
    log "wifi: NemAp up rc=$_rc attempt=$APN result=$_result"
    psnow; return 0
  done
  if [ "$APN" = 0 ]; then
    log "wifi: Enable Wireless Features helper unavailable"
    APAT=$((AP_START+2))
  fi
  APN=$((APN+1))
}
say() { am broadcast -a com.hkmc.intent.action.TOAST -e com.hkmc.intent.extra.TOAST_MESSAGE "$1" --ez com.hkmc.intent.extra.TOAST_POPUPSHOWING true >/dev/null 2>&1; }
untry() { rm -f $ST/try; sync & }

load() {
  pick "$DNEED"
  case "$board:$MOD" in
    tcc803x:8812au) DRV="$DRVD/8812au.ko" ;;
    tcc803x:8851bu|tcc803x:88x2bu|tcc897x:8851bu|tcc897x:88x2bu)
      DRV="$DRVD/${MOD}_${board}.ko" ;;
    *) log "driver: no compatible module for board=${board:-unknown} module=$MOD ($DID)"; return 1 ;;
  esac
  log "driver: selected ${DRV##*/} for $board"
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
  if [ "$_rc" != 0 ] || ! has_mod $MOD; then log "driver: insmod failed (rc=$_rc ${_o})"; return 1; fi
  _w=0   # insmod came back: whatever wlan0 does now is no hang
  while [ ! -e $NET/$IFN ] && [ $_w -lt 10 ]; do sleep 1; _w=$((_w + 1)); done
  if [ -e $NET/$IFN ]; then
    _dl=$(cd -P $NET/$IFN/device/driver 2>/dev/null && pwd -P)
    log "driver: loaded, $IFN is up as ${_dl##*/}"
    return 0
  fi
  log "driver: module loaded but no $IFN yet (is the dongle plugged in?)"
  find_dongle && say "Reconnect the USB Wi-Fi adapter." &
  return 0
}

_ds=unknown
drvstat() {
  CHECKED=1; REPAIRED=0
  _ds=$(getprop wlan.driver.status 2>/dev/null)
  _attempt=1
  while [ "$_ds" != ok ] && [ ! -f "$ST/noprop" ]; do
    has_mod "$MOD" && ours && [ "$_r" = "$LAST_IF" ] || return 1
    _before=$_ds
    setprop wlan.driver.status ok 2>/dev/null
    _ds=$(getprop wlan.driver.status 2>/dev/null)
    if [ "$_ds" = ok ]; then
      REPAIRED=1
      log "wlan.driver.status: '$_before' -> ok ($MOD holds $IFN, attempt=$_attempt)"
      return 0
    fi
    if [ "$_attempt" -ge "${1:-1}" ]; then
      log "driver: failed to set wlan.driver.status after $_attempt attempt(s)"
      return 0
    fi
    sleep 1
    _attempt=$((_attempt + 1))
    has_mod "$MOD" && ours && [ "$_r" = "$LAST_IF" ] || return 1
    _ds=$(getprop wlan.driver.status 2>/dev/null)
  done
}

snap() {
  _sw=n; [ -e $NET/$IFN ] && _sw=y
  _sm=n; has_mod $MOD && _sm=y
  _sb=n; has_mod bcmdhd && _sb=y
  _sh=unknown; [ -z "$LAST_IF" ] || _sh=$HOSTAPD
  _snap="$MOD=$_sm bcmdhd=$_sb $IFN=$_sw hostapd=$_sh last_driver_status=$_ds dongle=${DID:-none}"
}

OTHER=; LAST_IF=
# Reset startup deadlines on interface change or removal.
interface_event() {
  CHECKED=0; _ix=
  if ours; then _ix=$_r; fi
  if [ "$LAST_IF" != "$_ix" ]; then
    LAST_IF=$_ix; DRV_AT=0; APAT=0; APN=0; _ds=unknown
    AP_START=; IP_TRIES=5; IP_AT=0; AP_DONE=0; WAIT_IP=0; HOSTAPD=unknown
    if [ -n "$_ix" ]; then drvstat 3 || LAST_IF=; fi
  fi
}

round() {
  guard
  [ -f $ST/try ] && [ -f $ST/rc ] && untry
  if [ $LOADED = 0 ]; then
    if [ -z "$DEV" ]; then
      cd_out
      [ "$WLAST" = nodongle ] || { log "waiting for a supported USB Wi-Fi dongle"; WLAST=nodongle; }
      NEXT_LOAD=0; QUIET=0; WAITED=0
    elif up; [ "$_up" -lt "${NEXT_LOAD:-0}" ]; then
      : # A burst of notifications must not consume the startup waits.
    elif stock_busy && [ $WAITED -lt 60 ]; then
      NEXT_LOAD=$((_up+1))
      QUIET=0; WAITED=$((WAITED + 1))
      [ "$WLAST" = busy ] || { log "stock Wi-Fi busy (hostapd/wpa_supplicant): waiting"; WLAST=busy; }
    else
      NEXT_LOAD=$((_up+1))
      QUIET=$((QUIET + 1)); WAITED=$((WAITED + 1))
      if [ $QUIET -ge 2 ] || [ $WAITED -ge 60 ]; then
        if load; then LOADED=1; else LOADED=2; fi
      fi
    fi
  elif [ $LOADED = 1 ] && [ -n "$DEV" ] && [ "$DNEED" != "$MOD" ] && [ "$OTHER" != "$DID" ]; then
    OTHER=$DID; log "dongle $DID needs $DNEED, $MOD is loaded: after a restart of the head unit"
    say "Restart the head unit to use this adapter." &
  fi
  interface_event
  native_tick
  snap
  [ "$_snap" = "$LAST" ] || { log "$_snap"; LAST=$_snap; }
}
# No recurring watchdogs. Deadlines only cover discovery and unfinished startup.
deadline() {
  NAP=0; up
  if [ "$GHOT" -gt 0 ] || { [ "$LOADED" = 0 ] && [ -n "$DEV" ]; }; then NAP=1; fi
  for _at in "$APAT" "$IP_AT" "$DRV_AT"; do
    [ "$_at" -gt 0 ] || continue
    _left=$((_at - _up)); [ "$_left" -gt 0 ] || _left=1
    if [ "$NAP" = 0 ] || [ "$_left" -lt "$NAP" ]; then NAP=$_left; fi
  done
}
# Replace the listener and its sockets, preserving the in-flight AP and USB state.
net_failure() {
  FORCE_USB=1
  if [ "$RETRIES" -ge 3 ]; then
    EVENTS=0
    log "driver: Netlink failed rc=$1 after 3 retries, 5s change detection fallback"
    return 0
  fi
  RETRIES=$((RETRIES+1))
  log "driver: Netlink failed rc=$1, retry $RETRIES/3"
  sleep 1 & WAITER=$!; wait "$WAITER"; WAITER=
  if [ -x "$WATCH" ] && "$WATCH" probe; then
    exec "$WATCH" reopen "$0" "$UF" "$RF" "$RETRIES" "$LOADED" "$MOD" "$QUIET" "$WAITED" "$NEXT_LOAD" "$CDN" "$CDLAST" "$LAST_IF" "$READY_IF" "$READY_USB" "$AP_START" "$AP_DONE" "$APAT" "$APN" "$IP_TRIES" "$IP_AT" "$HOSTAPD" "$_ds" "$OTHER" "$WLAST" "$WAIT_IP" "$DRV_AT"
  fi
  EVENTS=2
}
nap() {
  deadline
  if [ "$EVENTS" = 2 ]; then net_failure unavailable; return 0; fi
  if [ "$EVENTS" = 1 ]; then
    "$WATCH" wait "$UF" "$RF" "${LAST_IF:-0}" "$NAP" "$WAIT_IP" &
    WAITER=$!; wait "$WAITER"; _ev=$?; WAITER=
    case "$_ev" in
      0|11) ;;
      10) FORCE_USB=1 ;;
      12) FORCE_USB=1; log "driver: Netlink overflow, rescan" ;;
      *) net_failure "$_ev"; return 0 ;;
    esac
    if [ "$RETRIES" -gt 0 ]; then log "driver: Netlink recovered after $RETRIES retries"; RETRIES=0; fi
    return 0
  fi
  if [ "$NAP" = 0 ] || [ "$NAP" -gt 5 ]; then NAP=5; fi
  sleep "$NAP" & WAITER=$!; wait "$WAITER"; WAITER=
}
boot_policy() {
  SKIP=0
  rm -f "$ST/notice"
  rd "/dev/.$ID.1104-install"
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
# The packaged modules are ARMv7, 3.18.24-tcc. Never force insmod.
check_target() {
  read -r kernel < "$1/sys/kernel/osrelease" || kernel=$(uname -r 2>/dev/null)
  machine=$(uname -m 2>/dev/null) || machine=
  board=$(getprop ro.board.platform 2>/dev/null) || board=
  case "$board" in
    tcc803x|tcc897x) ;;
    '') problem="Driver load skipped: ro.board.platform is empty or unreadable."; return 1 ;;
    *) problem="Driver load skipped: unsupported ro.board.platform=$board. Expected tcc803x or tcc897x."; return 1 ;;
  esac
  if [ "$kernel" != 3.18.24-tcc ]; then
    problem="Unsupported kernel $kernel. Requires 3.18.24-tcc."
    return 1
  fi
  case "$machine" in
    armv7l|armv8l) return 0 ;;
    ''|unknown)
      # Older Android builds may ship without uname.
      if [ -r "$1/cpuinfo" ]; then
        while IFS= read -r line; do
          case "$line" in
            *"ARMv7 Processor"*|*"ARMv7-compatible processor"*) machine=ARMv7; return 0 ;;
          esac
        done < "$1/cpuinfo"
      fi
      [ "$board" = tcc803x ] && return 0 ;;
  esac
  problem="Unsupported kernel architecture ${machine:-unknown} (board ${board:-unknown}). Requires 32-bit ARMv7."
  return 1
}
main() {
  [ ! -L "$ST" ] && mkdir -p "$ST" && chmod 700 "$ST" || exit 1
  bid
  pick "$MOD"
  [ "$EVENTS" != 0 ] || log "toucheat 1.1.4 starting on $IFN"
  trap '[ -z "$WAITER" ] || kill "$WAITER" 2>/dev/null; exit 0' TERM INT
  if ! check_target "$PROC"; then
    echo "$problem" > "$ST/notice"
    log "driver: $problem"
    while :; do sleep 3600; done
  fi
  [ "$EVENTS" != 0 ] || log "driver: kernel=$kernel arch=${machine:-unknown} board=${board:-unknown}"
  if [ "$RESUMED" = 1 ]; then
    # Do not reset startup timers or request another session on recovery.
    RETRIES=$1; shift
    LOADED=$1; shift
    MOD=$1; shift
    QUIET=$1; shift
    WAITED=$1; shift
    NEXT_LOAD=$1; shift
    CDN=$1; shift
    CDLAST=$1; shift
    LAST_IF=$1; shift
    READY_IF=$1; shift
    READY_USB=$1; shift
    AP_START=$1; shift
    AP_DONE=$1; shift
    APAT=$1; shift
    APN=$1; shift
    IP_TRIES=$1; shift
    IP_AT=$1; shift
    HOSTAPD=$1; shift
    _ds=$1; shift
    OTHER=$1; shift
    WLAST=$1; shift
    WAIT_IP=$1; shift
    DRV_AT=$1; shift
    LAST=; FORCE_USB=1
  else
    if [ "$EVENTS" = 0 ]; then
      boot_policy
      until [ "$(getprop sys.boot_completed 2>/dev/null)" = 1 ]; do guard; sleep 1; done
      log "Android is up"
      # Subscribe after boot, before the first full scan. Preserve the
      # install/interrupted-load decision across the helper's exec.
      if [ -x "$WATCH" ] && "$WATCH" probe; then
        export SKIP
        exec "$WATCH" start "$0"
      fi
      EVENTS=2
    fi
    FORCE_USB=1
    if [ -s "$ST/notice" ]; then
      rd "$ST/notice"
      say "$_r" &
    fi
    LOADED=0; [ $SKIP = 1 ] && LOADED=2
    loaded_mod && LOADED=1 && log "driver: $MOD already loaded (service restarted)"
    QUIET=0; WAITED=0; LAST=; WLAST=
  fi
  if [ "$EVENTS" = 1 ]; then log "driver: Netlink USB + wlan0 active"
  elif [ "$EVENTS" = 2 ] && [ "$RETRIES" -ge 3 ]; then net_failure subscribe
  fi
  while :; do
    round
    nap
  done
}

loaded_mod || pick 88x2bu
EVENTS=0; RETRIES=0; RESUMED=0; UF=-1; RF=-1
if [ "$TOUCHEAT_TEST_LIB" != 1 ]; then
  case "$1" in
    --events|--resume)
      if [ "$1" = --resume ]; then RESUMED=1; fi
      UF=$2; RF=$3; shift 3
      if [ "$UF" -ge 6 ] && [ "$RF" -ge 6 ]; then EVENTS=1; else EVENTS=2; fi ;;
  esac
  main "$@"
fi

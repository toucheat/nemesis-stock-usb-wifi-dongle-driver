#!/system/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# Updated by toucheat on 2027-01-01 for 1.0.18 with on-demand diagnostics.
# Modified by toucheat on 2026-12-31 from neev-c5g BlackR 0.1.14 for stock hotspot support.
# The packaged modules are ARMv7, 3.18.24-tcc. Never force insmod.
check_target() {
  read -r kernel < "$1/sys/kernel/osrelease" || kernel=$(uname -r 2>/dev/null)
  machine=$(uname -m 2>/dev/null) || machine=
  board=$(getprop ro.board.platform 2>/dev/null) || board=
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
check_target /proc || { echo "$problem"; exit 1; }
# The installer starts services immediately. Avoid starting insmod during
# installation while the user is swapping USB devices and about to restart.
umask 077
ST=/data/local/tmp/toucheat.wifi.dongle.driver
if [ -d "$ST" ] && [ ! -L "$ST" ]; then
  rm -f "$ST/aa-phone" "$ST/aa-phone.new" "$ST/aa-boot" "$ST/aa-boot.tmp" "$ST/startup.txt" \
        "$ST/wifi-last.txt" "$ST/wifi-active.txt" "$ST/wifi-now.txt"
fi
mark=/dev/.toucheat.wifi.dongle.driver.1018-install
if [ ! -e /sys/module/8851bu/initstate ] && [ ! -e /sys/module/8812au/initstate ] && [ ! -e /sys/module/88x2bu/initstate ]; then
  read -r boot < /proc/sys/kernel/random/boot_id && [ -n "$boot" ] && echo "$boot" > "$mark"
fi
echo "Connect the adapter and restart the head unit after installation."
exit 0

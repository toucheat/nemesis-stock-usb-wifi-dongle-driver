#!/bin/bash
set -e
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/proc/sys/kernel/random" "$T/dev"
echo boot > "$T/proc/sys/kernel/random/boot_id"
sed -e "s@check_target /proc@check_target $T/proc@" -e "s@< /proc/@< $T/proc/@" -e "s@/data/local/tmp/@$T/data/@" -e "s@mark=/dev/@mark=$T/dev/@" -e "s@/sys/module/@$T/modules/@g" package/scripts/preinstall.sh > "$T/install"
sed -n '/^check_target()/,/^}/p' package/svc/dongle.sh > "$T/check"
. "$T/check"
uname(){ [ "$ARCH" != absent ] || return 1; echo "$ARCH"; }
getprop(){ echo "$BOARD"; }
run(){
 ARCH=$1; BOARD=$2; echo "$3" > "$T/proc/sys/kernel/osrelease"
 echo "$4" > "$T/proc/cpuinfo"
 rm -f "$T/dev/.toucheat.wifi.dongle.driver.1020-install"
 a=fail; b=fail
 ( . "$T/install" ) > "$T/result" && a=pass
 check_target "$T/proc" && b=pass
 [ "$a/$b" = "$5/${6:-$5}" ] || { cat "$T/result"; exit 1; }
 if [ "$a" = pass ];then grep -q boot "$T/dev/.toucheat.wifi.dongle.driver.1020-install";fi
 echo "$ARCH $BOARD $3 $a/$b"
}
run armv7l tcc803x 3.18.24-tcc '' pass
run armv7l other 3.18.24-tcc '' pass fail
run armv7l '' 3.18.24-tcc '' pass fail
run armv8l other 3.18.24-tcc '' pass fail
run absent tcc897x 3.18.24-tcc 'model name : ARMv7 Processor rev 1' pass
run absent tcc803x 3.18.24-tcc '' pass
run absent other 3.18.24-tcc '' fail
run armv7l tcc803x 4.9 '' fail
run aarch64 tcc803x 3.18.24-tcc '' fail
run x86_64 tcc897x 3.18.24-tcc '' fail

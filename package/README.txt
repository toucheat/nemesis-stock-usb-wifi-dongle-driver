USB Wi-Fi Dongle Driver
Version 1.1.4  /  Created by toucheat

This package adds a supported USB adapter as wlan0. Android manages the
hotspot and assigns IP addresses. The driver loads at startup and uses
the NemAp helper from Enable Wireless Features when available.

Compatibility
Gen5W vehicles without built-in Wi-Fi. The modules require a compatible
32-bit ARMv7 kernel (3.18.24-tcc). A different board name alone does
not block installation. Matching the release does not guarantee ABI
compatibility. Availability of Wi-Fi channels varies by region.
On TCC897x only 88x2bu and 8851bu are available (experimental).
TCC803x and TCC897x use unmodified Korea Projection 1.8.2 modules for
8851bu and 88x2bu (see drv/KP-NOTICE.txt). TCC803x retains BlackR for
8812au. If ro.board.platform is missing or is neither tcc803x nor tcc897x,
the service skips USB guard setup and driver loading. Check the NEMESIS
log or select Launch to see the reason.
Do not run korea.projection, jmk-wifi or usbwifi.hotspot alongside this driver.
Supported Realtek families on TCC803x include RTL8812BU, RTL8822BU, RTL8812AU,
RTL8831BU and RTL8851BU. Detection also depends on the USB device ID.
Use a system without an existing wlan0. Wireless projection requires
compatible phone projection software. The tested setup used Enable
Wireless Features and Wireless CarPlay and Improved Android Auto.

On Korean firmware (KOR), version 1.1.4 sets the 8851bu country code
to KR. Other or unknown firmware regions use driver defaults.

Installation
1. Park the vehicle. Update an existing toucheat.wifi.dongle.driver
   installation in place. Remove drivers with a different package ID
   first and restart the head unit before installing.
2. Extract the outer USB archive to the root of a FAT32 drive. Keep
   packages/toucheat.wifi.dongle.driver.zip intact. Insert and install.
3. Remove the installation drive, plug in the adapter and restart the
   head unit. Use Phone Projection to pair a new phone if necessary.

Startup and USB removal
Leave the adapter connected during use. The vehicle and projection
software handle phone connections. The driver does not request Android
Auto connections, query Bluetooth pairing or save phone addresses.

Test build. USB and wlan0 events wake the service. No periodic AOA refresh
or hostapd watchdog. After a Netlink error the service retries up to three times, one second apart.
If all retries fail, a 5-second fallback scans
for device and interface changes. Restart if the hotspot stops responding.
After the first hotspot request returns, check driver status at 1 second
and again at 2 seconds unless already repaired. An explicit initial
failure allows an early retry at 2 seconds. Otherwise wait 10 seconds
before retrying. Retry every 5 seconds until 60 seconds, then every
10 seconds until the 180-second cutoff.
Requests stop when hostapd is detected. IPv4 is checked only for
CarPlay after reinsertion and on demand in Launch diagnostics.
After USB reinsertion and a new ready wlan0, the service requests a CarPlay
iAP2 session once. Firmware support varies. This does not guarantee reconnection.
Launch includes the current local IPv4 address. Earlier addresses may be
in the exported log. Review before sharing.
Do not run usbwifi.native at the same time.
Reinserting the adapter can restore the hotspot. The driver does not
request Android Auto again after removal. If projection does not resume,
park and restart the head unit with the adapter connected.

Diagnostics and removal
Select Launch to view driver status. To save a report, use a writable USB
drive and select Launch. On a single-port unit, swap the adapter for the
drive without restarting. Live network details are available only
when wlan0 is present at Launch. Earlier driver and hotspot events are
included in dongle.log when available.
Each export creates a new folder under toucheat.wifi.dongle.driver-logs.
Files on the drive are preserved. NEMESIS may detect an installation
file on the drive independently. Dismiss any installation prompt.
Uninstall in NEMESIS and restart to unload the kernel module.

Third-party components
The original module notices, checksums and GPL text are in drv/.
The USB adapter service and cdout are derived from the Gen5W USB Wi-Fi
project at https://github.com/neev-c5g/usb-wifi-dongle-for-5w

When installed without a loaded driver, the service waits for the next
head unit boot before loading the module. If a previous module load was
interrupted, one boot is skipped for protection. Launch shows the status.

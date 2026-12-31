NEMESIS Stock USB Wi-Fi Dongle Driver
Version 1.0.10  /  Created by toucheat

This package adds a supported USB adapter as wlan0. Android manages the
hotspot and assigns IP addresses. The driver loads at startup and uses
the NemAp helper from Enable Wireless Features when available.

Compatibility
Gen5W vehicles without built-in Wi-Fi. Hardware and firmware compatibility
checks still apply. Availability of Wi-Fi channels varies by region.
Supported Realtek families include RTL8812BU, RTL8822BU, RTL8812AU,
RTL8831BU and RTL8851BU. Detection also depends on the USB device ID.
Use a system without an existing wlan0. Wireless projection requires
compatible phone projection software. The tested setup used Enable
Wireless Features and Wireless CarPlay and Improved Android Auto.

On Korean firmware (KOR), version 1.0.10 sets the 8851bu country code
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
Leave the adapter connected during use. The driver retains the 1.0.5
startup behavior. After an update, complete one wireless Android Auto
session to remember the phone. The normal startup connection can start
immediately. The backup request waits nine seconds after hotspot setup,
with up to three attempts within 90 seconds on the first interface only.
A single paired phone must match the saved address if individual Bluetooth
status is unavailable. The private address file is excluded from exports
and is removed on uninstall or package replacement.

Reinserting the adapter can restore the hotspot. The driver does not
request Android Auto again after removal. If projection does not resume,
park and restart the head unit with the adapter connected.

Diagnostics and removal
Select Launch to view driver status. To save a report, use a writable USB
drive and select Launch. On a single-port unit, swap the adapter for the
drive without restarting. The report retains the last active sample.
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

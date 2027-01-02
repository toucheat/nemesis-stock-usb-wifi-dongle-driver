# Attribution and changes

**1.1.4 · 2027-01-02 · toucheat**

This independent adaptation of [neev-c5g's BlackR 0.1.14](https://github.com/neev-c5g/usb-wifi-dongle-for-5w/releases/tag/v0.1.14) is distributed under [GPL-2.0-only](LICENSE), without warranty. Original copyrights remain with their holders.

The service retains upstream USB detection, the Android accessory guard and kernel module handling. Changes cover stock Android hotspot integration, hotspot recovery, package metadata, installation and removal, and manual diagnostics. The experimental reconnect helpers from 1.0.6 and 1.0.7 are excluded.

Version 1.0.10 sets the 8851bu country parameter to KR only for KOR firmware. Other and unknown regions retain the driver default. The installer remains open to all regions.

Versions 1.0.11–1.0.14 remove Android Auto startup requests and phone address storage, add a package icon, move detailed network diagnostics to Launch, and retry failed initial driver status writes up to twice. The service reuses hostapd checks and skips process polling while waiting for a dongle. USB guard timing is unchanged.

Version 1.0.15 checks kernel release and architecture during installation and startup instead of requiring a single board name. The original board ID remains a fallback when architecture detection is unavailable. Diagnostics include the machine architecture. Driver binaries are unchanged.

Version 1.0.17 selects unmodified 8851bu and 88x2bu modules from [Korea Projection 1.8.2](https://github.com/StopDragon/korea-projection/releases/tag/v1.8.2) for TCC897x. Only their filenames change. RTL8812AU is supported only on TCC803x. See [module hashes](package/drv/KP-NOTICE.txt) and [StopDragon's corresponding sources and build instructions](https://github.com/StopDragon/korea-projection/tree/v1.8.2/third-party).

Version 1.0.18 also selects Korea Projection 1.8.2's unmodified tcc803x-a builds of 8851bu and 88x2bu on TCC803x. The 8812au module and cdout remain from BlackR. Realtek Semiconductor Corp. is the original wireless driver author. See the two notices below for the packaged builds.

Version 1.0.19 removes the two generic BlackR fallback modules. Only tcc803x and tcc897x may start the USB guard and load drivers. An empty, unreadable or unsupported platform is logged and reported by Launch. All five remaining modules are unchanged from 1.0.18.

Version 1.1.4 adds a Netlink listener, conditional hotspot retries, a one-time CarPlay reconnect request after USB reinsertion, and IPv4 diagnostics. The five kernel modules and cdout are unchanged. The ARM helper [usb-events](package/bin/usb-events) is built from [watch.c](package/src/watch.c) with Zig 0.13.0 and statically linked musl. See the [musl copyright notice](package/src/musl-COPYRIGHT.txt) and [build instructions](README.md).

## External build inputs

[Korea Projection module hashes](package/drv/KP-NOTICE.txt) cover four platform-specific binaries. [StopDragon's source bundles](https://github.com/StopDragon/korea-projection/tree/v1.8.2/third-party) include the build instructions for both platforms.

The file [package/drv/NOTICE.txt](package/drv/NOTICE.txt) preserves the Realtek module credits, source revisions and binary SHA-256 values from BlackR. Refer to [Gen5W patches](https://github.com/neev-c5g/usb-wifi-dongle-for-5w/tree/v0.1.14/drivers/patches) and [upstream tools](https://github.com/neev-c5g/usb-wifi-dongle-for-5w/tree/v0.1.14/tools) for the port. The upstream cdout binary used by the build has SHA-256 `a6395baa0f41438f52e70b4f96411a3f6ed93b38393b38c206a5eec3f968251d`.

The repository contains the package source and original SVG icon. It omits third-party binaries, vehicle logs and xwtk packages. Before distributing built packages, supply the complete corresponding sources for the exact inputs, including the original Gen5W changes and build scripts, alongside this source. The reference links alone do not bundle those files.

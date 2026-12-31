# SPDX-License-Identifier: GPL-2.0-only
"""Build both NEMESIS archives locally from verified BlackR components."""
import argparse
import hashlib
import io
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

from tools.bt_check import DEX as BT
from tools.projection_state import DEX as PP

ROOT = Path(__file__).resolve().parent
SRC = ROOT / "package"
OUT = ROOT / "dist"
ID = "toucheat.wifi.dongle.driver"
VERSION = "1.0.10"
CDOUT = "a6395baa0f41438f52e70b4f96411a3f6ed93b38393b38c206a5eec3f968251d"


def archive(files):
    buf = io.BytesIO()
    with ZipFile(buf, "w") as z:
        for name, data in sorted(files.items()):
            info = ZipInfo(name, (2026, 12, 31, 0, 0, 0))
            info.create_system = 3
            executable = name.endswith(".sh") or name == "bin/cdout"
            info.external_attr = (0o100755 if executable else 0o100644) << 16
            z.writestr(info, data, compress_type=ZIP_DEFLATED)
    with ZipFile(buf) as z:
        if z.testzip():
            raise ValueError("Archive CRC failed")
    return buf.getvalue()


def build(path):
    files = {n: (SRC / n).read_bytes() for n in (
        "NEMESIS.data", "README.txt", "bin/diag.sh", "scripts/preinstall.sh",
        "scripts/preun.sh", "svc/dongle.sh", "drv/LICENSE-GPL-2.0.txt", "drv/NOTICE.txt")}
    hashes = {"bin/cdout": CDOUT}
    for line in files["drv/NOTICE.txt"].decode().splitlines():
        if line.endswith(".ko"):
            digest, name = line.split()
            hashes["drv/" + name] = digest
    if set(hashes) != {"bin/cdout", "drv/8812au.ko", "drv/88x2bu.ko", "drv/8851bu.ko"}:
        raise ValueError("Unexpected driver list")
    with ZipFile(path) as z:
        for name, digest in hashes.items():
            if z.getinfo(name).file_size > 32 * 1024 * 1024:
                raise ValueError(name)
            data = z.read(name)
            if hashlib.sha256(data).hexdigest() != digest:
                raise ValueError("Unexpected BlackR component: " + name)
            files[name] = data
    for name, dex in (("bt-check", BT), ("projection-state", PP)):
        files[f"bin/{name}.jar"] = archive({"classes.dex": dex})
    inner = archive(files)
    entry = f"packages/{ID}.zip"
    outer = archive({"NEMESIS.data": f"[nemesis]\nversion=1.0\ntype=install\npath={entry}\n".encode(),
                     entry: inner})
    OUT.mkdir(exist_ok=True)
    for name, data in [(f"{ID}-{VERSION}.zip", inner),
                       (f"NEMESIS-Stock-USB-WiFi-Dongle-Driver-{VERSION}-USB.zip", outer)]:
        (OUT / name).write_bytes(data)
        print(hashlib.sha256(data).hexdigest(), name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("blackr", type=Path, help="BlackR 0.1.14 inner package ZIP")
    build(parser.parse_args().blackr)

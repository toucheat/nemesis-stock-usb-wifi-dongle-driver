# SPDX-License-Identifier: GPL-2.0-only
"""Build both NEMESIS archives locally from verified BlackR and Korea Projection components."""
import argparse
import hashlib
import io
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parent
SRC = ROOT / "package"
OUT = ROOT / "dist"
ID = "toucheat.wifi.dongle.driver"
VERSION = "1.1.4"
CDOUT = "a6395baa0f41438f52e70b4f96411a3f6ed93b38393b38c206a5eec3f968251d"


def archive(files):
    buf = io.BytesIO()
    with ZipFile(buf, "w") as z:
        for name, data in sorted(files.items()):
            info = ZipInfo(name, (2027, 1, 1, 0, 0, 0))
            info.create_system = 3
            executable = name.endswith(".sh") or name in ("bin/cdout", "bin/usb-events")
            info.external_attr = (0o100755 if executable else 0o100644) << 16
            z.writestr(info, data, compress_type=ZIP_DEFLATED)
    with ZipFile(buf) as z:
        if z.testzip():
            raise ValueError("Archive CRC failed")
    return buf.getvalue()


def build(path,kp):
    files = {n: (SRC / n).read_bytes() for n in (
        "NEMESIS.data", "bin/usb-events", "src/watch.c", "src/musl-COPYRIGHT.txt", "files/icon.png", "README.txt", "bin/diag.sh", "scripts/preinstall.sh",
        "scripts/preun.sh", "svc/dongle.sh", "drv/LICENSE-GPL-2.0.txt", "drv/NOTICE.txt")}
    hashes = {"bin/cdout": CDOUT}
    for line in files["drv/NOTICE.txt"].decode().splitlines():
        if line.endswith(".ko"):
            digest, name = line.split()
            hashes["drv/" + name] = digest
    if set(hashes) != {"bin/cdout", "drv/8812au.ko"}:
        raise ValueError("Unexpected driver list")
    with ZipFile(path) as z:
        for name, digest in hashes.items():
            if z.getinfo(name).file_size > 32 * 1024 * 1024:
                raise ValueError(name)
            data = z.read(name)
            if hashlib.sha256(data).hexdigest() != digest:
                raise ValueError("Unexpected BlackR component: " + name)
            files[name] = data
    files["drv/KP-NOTICE.txt"] = (SRC / "drv/KP-NOTICE.txt").read_bytes()
    with ZipFile(kp) as outer:
        inner_kp = outer.read("packages/korea.projection.zip")
    with ZipFile(io.BytesIO(inner_kp)) as z:
        for source, board in (("tcc803x-a", "tcc803x"), ("tcc897x", "tcc897x")):
            for mod in ("8851bu", "88x2bu"):
                name = f"{mod}_{board}.ko"
                data = z.read(f"drv/{source}/{mod}.ko")
                expected = hashlib.sha256(data).hexdigest() + "  " + name
                if expected not in files["drv/KP-NOTICE.txt"].decode().splitlines():
                    raise ValueError("Unexpected Korea Projection driver " + name)
                files["drv/" + name] = data
    inner = archive(files)
    entry = f"packages/{ID}.zip"
    outer = archive({"NEMESIS.data": f"[nemesis]\nversion=1.0\ntype=install\npath={entry}\n".encode(),
                     entry: inner})
    OUT.mkdir(exist_ok=True)
    for name, data in [(f"{ID}-{VERSION}.zip", inner),
                       (f"USB-WiFi-Dongle-Driver-{VERSION}-USB.zip", outer)]:
        (OUT / name).write_bytes(data)
        print(hashlib.sha256(data).hexdigest(), name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("blackr", type=Path, help="BlackR 0.1.14 inner package ZIP")
    parser.add_argument("kp", type=Path, help="KP USB ZIP")
    args = parser.parse_args()
    build(args.blackr,args.kp)

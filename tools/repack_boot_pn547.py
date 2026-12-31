#!/usr/bin/env python3
"""
Repack LineageOS 20 (noblelte) boot.img with a custom Exynos 7420 kernel Image
and DTB (e.g. PN547/PN548AD enabled in exynos7420-noblelte_uni_open_09.dtb),
preserving the original ramdisk, DTBH metadata, boot header, and
SEANDROIDENFORCE trailer.
"""
import hashlib
import struct
import sys
from pathlib import Path


def align(n: int, page_size: int) -> int:
    return ((n + page_size - 1) // page_size) * page_size


def main() -> None:
    if len(sys.argv) != 5:
        print(f"Usage: {sys.argv[0]} <orig_boot.img> <new_Image> <new.dtb> <out_boot.img>")
        sys.exit(1)

    orig_path, img_path, dtb_path, out_path = map(Path, sys.argv[1:5])
    orig = orig_path.read_bytes()
    new_kernel = img_path.read_bytes()
    new_dtb = dtb_path.read_bytes()

    if orig[:8] != b"ANDROID!":
        raise ValueError("Input boot.img does not start with ANDROID! magic")
    if new_dtb[:4] != b"\xd0\x0d\xfe\xed":
        raise ValueError("Input DTB does not start with FDT magic (0xd00dfeed)")

    # Parse Android bootimg v0 header
    hdr = bytearray(orig[:2048])
    (k_sz, k_addr, r_sz, r_addr, s_sz, s_addr, tags_addr, pg_sz, dt_sz, os_ver) = struct.unpack(
        "<10I", hdr[8:48]
    )
    if pg_sz != 2048 or s_sz != 0:
        raise ValueError(f"Unexpected page_size={pg_sz} or second_size={s_sz}")

    off_k = pg_sz
    off_r = off_k + align(k_sz, pg_sz)
    off_dt = off_r + align(r_sz, pg_sz)

    ramdisk = orig[off_r : off_r + r_sz]
    orig_dtbh = orig[off_dt : off_dt + dt_sz]

    magic, ver, count = struct.unpack("<4sII", orig_dtbh[:12])
    if magic != b"DTBH" or count != 1:
        raise ValueError(f"Unexpected DTBH header: magic={magic} count={count}")

    chip, plat, sub, hw_rev, hw_end, dtb_off, _old_size, space = struct.unpack(
        "<8I", orig_dtbh[12:44]
    )
    dtb_hdr = bytearray(orig_dtbh[:dtb_off])
    padded_dtb = new_dtb + b"\x00" * (align(len(new_dtb), pg_sz) - len(new_dtb))
    struct.pack_into("<I", dtb_hdr, 36, len(padded_dtb))
    new_dtbh = bytes(dtb_hdr) + padded_dtb

    # Update header sizes and SHA-1 boot id
    struct.pack_into("<I", hdr, 8, len(new_kernel))
    struct.pack_into("<I", hdr, 16, len(ramdisk))
    struct.pack_into("<I", hdr, 24, 0)
    struct.pack_into("<I", hdr, 40, len(new_dtbh))

    sha = hashlib.sha1()
    sha.update(new_kernel)
    sha.update(struct.pack("<I", len(new_kernel)))
    sha.update(ramdisk)
    sha.update(struct.pack("<I", len(ramdisk)))
    sha.update(b"")
    sha.update(struct.pack("<I", 0))
    sha.update(new_dtbh)
    sha.update(struct.pack("<I", len(new_dtbh)))
    sha.update(struct.pack("<I", os_ver))
    digest = sha.digest()
    hdr[576 : 576 + 32] = digest + b"\x00" * (32 - len(digest))

    def pad(blob: bytes) -> bytes:
        return blob + b"\x00" * (align(len(blob), pg_sz) - len(blob))

    trailer = b"SEANDROIDENFORCE" if orig[-16:] == b"SEANDROIDENFORCE" else b""
    out_bytes = bytes(hdr) + pad(new_kernel) + pad(ramdisk) + pad(new_dtbh) + trailer
    out_path.write_bytes(out_bytes)

    print(f"OK -> {out_path} ({len(out_bytes)} bytes)")
    print(f"  kernel : {len(new_kernel)} bytes (was {k_sz})")
    print(f"  ramdisk: {len(ramdisk)} bytes (unchanged)")
    print(f"  dtbh   : {len(new_dtbh)} bytes (chip={chip}, hw_rev={hw_rev}..{hw_end})")
    print(f"  trailer: {trailer!r}")


if __name__ == "__main__":
    main()

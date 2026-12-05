#!/usr/bin/env python3
"""Add the physical cursor sizes that Qt-based apps ask for.

Qt (6.6, which WeChat ships) resolves the cursor theme with
`XCURSOR_SIZE * ceil(devicePixelRatio)` physical pixels and then divides the
returned image by that integer scale.  If the theme has no image of exactly
that size, libXcursor returns the nearest one and Qt decides the image is too
small for the logical size, drops the scale to 1 and paints the bitmap 1:1.
On a 1.25x output that inflates a 28px cursor to roughly 42-54px.

Bibata ships 12..96 in coarse steps, so a logical size whose 2x/3x multiple is
missing (26 -> 52, 28 -> 56, ...) triggers that fallback.  This script appends
the missing sizes by resampling the nearest larger image, keeping the theme
format, hotspot proportions and hotspot bounds intact.

Usage: add-cursor-sizes.py <icons-dir> <size> [<size> ...]
"""

from __future__ import annotations

import struct
import sys
from pathlib import Path

IMAGE_TYPE = 0xFFFD0002
IMAGE_HEADER_SIZE = 36


def read_xcursor(path: Path):
    data = path.read_bytes()
    magic, header_size, version, ntoc = struct.unpack("<4sIII", data[:16])
    if magic != b"Xcur" or header_size != 16:
        raise ValueError("not an Xcursor file")

    images = []
    for i in range(ntoc):
        typ, subtype, pos = struct.unpack("<III", data[16 + i * 12:16 + (i + 1) * 12])
        if typ != IMAGE_TYPE:
            continue
        fields = struct.unpack("<IIIIIIIII", data[pos:pos + IMAGE_HEADER_SIZE])
        width, height = fields[4], fields[5]
        pixels = data[pos + IMAGE_HEADER_SIZE:pos + IMAGE_HEADER_SIZE + width * height * 4]
        if len(pixels) != width * height * 4:
            raise ValueError("truncated image")
        images.append({
            "nominal": subtype,
            "width": width,
            "height": height,
            "xhot": fields[6],
            "yhot": fields[7],
            "delay": fields[8],
            "pixels": pixels,
        })
    return version, images


def _lerp(a: int, b: int, t: float) -> int:
    return int(a + (b - a) * t + 0.5)


def resample(img, size: int):
    """Bilinear resize of premultiplied ARGB pixels."""
    src = img["pixels"]
    src_w, src_h = img["width"], img["height"]
    dst_w = dst_h = size
    out = bytearray(dst_w * dst_h * 4)
    step_x = (src_w - 1) / max(dst_w - 1, 1)
    step_y = (src_h - 1) / max(dst_h - 1, 1)

    def argb(x: int, y: int) -> int:
        return struct.unpack_from("<I", src, (y * src_w + x) * 4)[0]

    for y in range(dst_h):
        fy = y * step_y
        y0 = int(fy)
        y1 = min(y0 + 1, src_h - 1)
        ty = fy - y0
        for x in range(dst_w):
            fx = x * step_x
            x0 = int(fx)
            x1 = min(x0 + 1, src_w - 1)
            tx = fx - x0
            p00, p10 = argb(x0, y0), argb(x1, y0)
            p01, p11 = argb(x0, y1), argb(x1, y1)
            value = 0
            for shift in (0, 8, 16, 24):
                top = _lerp((p00 >> shift) & 0xFF, (p10 >> shift) & 0xFF, tx)
                bottom = _lerp((p01 >> shift) & 0xFF, (p11 >> shift) & 0xFF, tx)
                value |= _lerp(top, bottom, ty) << shift
            struct.pack_into("<I", out, (y * dst_w + x) * 4, value)

    scale = size / img["nominal"]
    return {
        "nominal": size,
        "width": dst_w,
        "height": dst_h,
        "xhot": min(round(img["xhot"] * scale), dst_w - 1),
        "yhot": min(round(img["yhot"] * scale), dst_h - 1),
        "delay": img["delay"],
        "pixels": bytes(out),
    }


def write_xcursor(path: Path, version: int, images) -> None:
    header = struct.pack("<4sIII", b"Xcur", 16, version, len(images))
    toc = b""
    chunks = b""
    offset = 16 + len(images) * 12
    for img in images:
        toc += struct.pack("<III", IMAGE_TYPE, img["nominal"], offset + len(chunks))
        chunks += struct.pack(
            "<IIIIIIIII",
            IMAGE_HEADER_SIZE,
            IMAGE_TYPE,
            img["nominal"],
            1,
            img["width"],
            img["height"],
            img["xhot"],
            img["yhot"],
            img["delay"],
        )
        chunks += img["pixels"]
    path.write_bytes(header + toc + chunks)


def process(path: Path, sizes) -> bool:
    version, images = read_xcursor(path)
    existing = {img["nominal"] for img in images}
    added = []
    for size in sizes:
        if size in existing:
            continue
        larger = [img for img in images if img["nominal"] >= size]
        if larger:
            source = min(larger, key=lambda img: img["nominal"])
        else:
            source = max(images, key=lambda img: img["nominal"])
        added.append(resample(source, size))

    if not added:
        return False

    write_xcursor(path, version, sorted(images + added, key=lambda img: img["nominal"]))
    return True


def main(argv) -> int:
    if len(argv) < 3:
        print(__doc__, file=sys.stderr)
        return 2
    icons_dir = Path(argv[1])
    sizes = [int(value) for value in argv[2:]]
    changed = 0
    for theme in sorted(icons_dir.iterdir()):
        cursors = theme / "cursors"
        if not cursors.is_dir():
            continue
        for cursor in sorted(cursors.iterdir()):
            if cursor.is_symlink() or not cursor.is_file():
                continue
            try:
                if process(cursor, sizes):
                    changed += 1
            except Exception as exc:  # keep packaging, report the file
                print(f"warning: {cursor}: {exc}", file=sys.stderr)
    print(f"added {sizes} to {changed} cursor files")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))

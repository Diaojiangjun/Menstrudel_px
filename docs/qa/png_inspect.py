"""Minimal PNG reader for QA screenshots (no external deps).

Usage:
  python3 png_inspect.py <file.png> --at X,Y[,X,Y...]
  python3 png_inspect.py <file.png> --rows X [--step N] [--runs]
  python3 png_inspect.py <file.png> --band         # summarize row colors at column center
"""

import struct
import sys
import zlib


def read_png(path, max_rows=None):
    data = open(path, "rb").read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", "not a png"
    pos = 8
    idat = b""
    width = height = bitdepth = colortype = None
    while pos < len(data):
        (length,) = struct.unpack(">I", data[pos:pos + 4])
        ctype = data[pos + 4:pos + 8]
        chunk = data[pos + 8:pos + 8 + length]
        pos += 12 + length
        if ctype == b"IHDR":
            width, height, bitdepth, colortype, comp, filt, interlace = struct.unpack(
                ">IIBBBBB", chunk)
            assert bitdepth == 8 and interlace == 0, "unsupported png variant"
        elif ctype == b"IDAT":
            idat += chunk
        elif ctype == b"IEND":
            break
    if max_rows is not None:
        height = min(height, max_rows)
    channels = {0: 1, 2: 3, 4: 2, 6: 4}[colortype]
    raw = zlib.decompress(idat)
    stride = width * channels
    out = bytearray(width * height * channels)
    prev = bytearray(stride)
    ptr = 0
    for y in range(height):
        f = raw[ptr]
        ptr += 1
        line = bytearray(raw[ptr:ptr + stride])
        ptr += stride
        if f == 1:
            for i in range(channels, stride):
                line[i] = (line[i] + line[i - channels]) & 0xFF
        elif f == 2:
            for i in range(stride):
                line[i] = (line[i] + prev[i]) & 0xFF
        elif f == 3:
            for i in range(stride):
                left = line[i - channels] if i >= channels else 0
                line[i] = (line[i] + ((left + prev[i]) >> 1)) & 0xFF
        elif f == 4:
            for i in range(stride):
                a = line[i - channels] if i >= channels else 0
                b = prev[i]
                c = prev[i - channels] if i >= channels else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                line[i] = (line[i] + pr) & 0xFF
        out[y * stride:(y + 1) * stride] = line
        prev = line
    return width, height, channels, bytes(out)


def px(buf, w, ch, x, y):
    i = (y * w + x) * ch
    return tuple(buf[i:i + 3]) if ch >= 3 else (buf[i],) * 3


def find_color(w, h, ch, buf, target, tol, ymin=0, ymax=None, xmin=0, xmax=None):
    ymax = h if ymax is None else ymax
    xmax = w if xmax is None else xmax
    minx, miny, maxx, maxy, count = w, h, -1, -1, 0
    for y in range(ymin, ymax):
        for x in range(xmin, xmax, 2):
            c = px(buf, w, ch, x, y)
            if all(abs(a - b) <= tol for a, b in zip(c, target)):
                count += 1
                minx, maxx = min(minx, x), max(maxx, x)
                miny, maxy = min(miny, y), max(maxy, y)
    if count == 0:
        return None
    return (minx, miny, maxx, maxy, count)


def main():
    path = sys.argv[1]
    w, h, ch, buf = read_png(path)
    print(f"# {path} {w}x{h} channels={ch}")
    if "--crop" in sys.argv:
        parts = [int(v) for v in sys.argv[sys.argv.index("--crop") + 1].split(",")]
        out = sys.argv[sys.argv.index("--crop") + 2]
        cw, chh = crop(w, h, ch, buf, *parts, out)
        print(f"#CROP {out} {cw}x{chh}")
        return
    if "--find" in sys.argv:
        rgb = tuple(int(v) for v in sys.argv[sys.argv.index("--find") + 1].split(","))
        tol = 24
        if "--tol" in sys.argv:
            tol = int(sys.argv[sys.argv.index("--tol") + 1])
        ymin = int(sys.argv[sys.argv.index("--ymin") + 1]) if "--ymin" in sys.argv else 0
        ymax = int(sys.argv[sys.argv.index("--ymax") + 1]) if "--ymax" in sys.argv else h
        res = find_color(w, h, ch, buf, rgb, tol, ymin=ymin, ymax=ymax)
        if res:
            minx, miny, maxx, maxy, count = res
            print(f"#FOUND rgb~{rgb} tol={tol} bbox=({minx},{miny})-({maxx},{maxy}) "
                  f"center=({(minx + maxx) // 2},{(miny + maxy) // 2}) count={count}")
        else:
            print(f"#NOT FOUND rgb~{rgb} tol={tol}")
    if "--at" in sys.argv:
        coords = sys.argv[sys.argv.index("--at") + 1]
        for pair in coords.split(","):
            x, y = map(int, pair.split(":"))
            print(f"{x},{y} -> {px(buf, w, ch, x, y)}")
    if "--rows" in sys.argv:
        x = int(sys.argv[sys.argv.index("--rows") + 1])
        step = 20
        if "--step" in sys.argv:
            step = int(sys.argv[sys.argv.index("--step") + 1])
        prev = None
        for y in range(0, h, step):
            c = px(buf, w, ch, x, y)
            if prev is None or max(abs(a - b) for a, b in zip(c, prev)) > 24:
                print(f"y={y:5d} {c}")
            prev = c


def write_png(path, w, h, ch, buf):
    stride = w * ch
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw += buf[y * stride:(y + 1) * stride]
    color_type = {1: 0, 2: 4, 3: 2, 4: 6}[ch]
    def chunk(tag, data):
        return (struct.pack(">I", len(data)) + tag + data
                + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))
    ihdr = struct.pack(">IIBBBBB", w, h, 8, color_type, 0, 0, 0)
    out = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")
    open(path, "wb").write(out)


def crop(w, h, ch, buf, x0, y0, cw, chh, out_path):
    cw = min(cw, w - x0)
    chh = min(chh, h - y0)
    new = bytearray(cw * chh * ch)
    for y in range(chh):
        src = ((y0 + y) * w + x0) * ch
        dst = y * cw * ch
        new[dst:dst + cw * ch] = buf[src:src + cw * ch]
    write_png(out_path, cw, chh, ch, bytes(new))
    return cw, chh


if __name__ == "__main__":
    main()

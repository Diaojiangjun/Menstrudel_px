"""QA 像素取证工具（纯 Python，无第三方依赖）。

基于 docs/qa/png_inspect.py 的 PNG 解码器，补充本轮 UI 精修复验所需的
量化测量能力：

  python3 docs/qa/qa_probe.py <file.png> --at X:Y,X:Y      # 多点取色
  python3 docs/qa/qa_probe.py <file.png> --rect X,Y,W,H --stats
  python3 docs/qa/qa_probe.py <file.png> --find R,G,B --tol N --ymin A --ymax B
  python3 docs/qa/qa_probe.py <file.png> --row Y --xmin A --xmax B   # 行扫描分段
  python3 docs/qa/qa_probe.py <file.png> --col X --ymin A --ymax B   # 列扫描分段
  python3 docs/qa/qa_probe.py <file.png> --contrast FgHex BgHex      # WCAG 对比度
  python3 docs/qa/qa_probe.py <file.png> --circle CX,CY,R --report    # 圆形轮廓核查

设计要点：
- 所有取色一律从**原始 PNG** 读取，避免截图缩放带来的插值误差。
- `--stats` 输出区域内最常见颜色 / 唯一色数 / 是否存在"白色底板"。
"""

import struct
import sys
import zlib
from collections import Counter


def read_png(path):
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
            for i in range(channels, stride):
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


def hexc(c):
    return "#%02X%02X%02X" % c


def argval(argv, name, default=None):
    if name in argv:
        return argv[argv.index(name) + 1]
    return default


def has_flag(argv, name):
    return name in argv


def srgb_lum(c):
    def ch(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * ch(c[0]) + 0.7152 * ch(c[1]) + 0.0722 * ch(c[2])


def contrast(fg, bg):
    l1, l2 = srgb_lum(fg), srgb_lum(bg)
    if l1 < l2:
        l1, l2 = l2, l1
    return (l1 + 0.05) / (l2 + 0.05)


def parse_hex(s):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))


def find_color(w, h, ch, buf, target, tol, ymin=0, ymax=None, xmin=0, xmax=None):
    ymax = h if ymax is None else ymax
    xmax = w if xmax is None else xmax
    minx, miny, maxx, maxy, count = w, h, -1, -1, 0
    for y in range(ymin, ymax):
        for x in range(xmin, xmax):
            c = px(buf, w, ch, x, y)
            if all(abs(a - b) <= tol for a, b in zip(c, target)):
                count += 1
                minx, maxx = min(minx, x), max(maxx, x)
                miny, maxy = min(miny, y), max(maxy, y)
    if count == 0:
        return None
    return (minx, miny, maxx, maxy, count)


def seg_scan(get, start, end, tol=6, step=1):
    """按序扫描，把颜色相近的连续像素归为一段，返回 [(segStart, segEnd, color)]。"""
    segs = []
    cur_start = start
    cur_col = get(start)
    for v in range(start + step, end + 1, step):
        c = get(v)
        if max(abs(a - b) for a, b in zip(c, cur_col)) > tol:
            segs.append((cur_start, v - step, cur_col))
            cur_start = v
            cur_col = c
    segs.append((cur_start, end, cur_col))
    return segs


def main():
    path = sys.argv[1]
    w, h, ch, buf = read_png(path)
    print(f"# {path} {w}x{h} channels={ch}")

    if has_flag(sys.argv, "--at"):
        coords = argval(sys.argv, "--at")
        for pair in coords.split(","):
            x, y = map(int, pair.split(":"))
            c = px(buf, w, ch, x, y)
            print(f"  at({x},{y}) = {c} {hexc(c)}")

    if has_flag(sys.argv, "--rect"):
        parts = [int(v) for v in argval(sys.argv, "--rect").split(",")]
        x0, y0, rw, rh = parts
        cnt = Counter()
        n = 0
        for y in range(max(0, y0), min(h, y0 + rh)):
            for x in range(max(0, x0), min(w, x0 + rw)):
                cnt[px(buf, w, ch, x, y)] += 1
                n += 1
        top = cnt.most_common(6)
        print(f"  RECT ({x0},{y0},{rw},{rh}) pixels={n} unique={len(cnt)}")
        for c, k in top:
            print(f"    {hexc(c)} {c} x{k} ({100.0 * k / n:.1f}%)")

    if has_flag(sys.argv, "--find"):
        rgb = tuple(int(v) for v in argval(sys.argv, "--find").split(","))
        tol = int(argval(sys.argv, "--tol", 6))
        ymin = int(argval(sys.argv, "--ymin", 0))
        ymax = int(argval(sys.argv, "--ymax", h))
        xmin = int(argval(sys.argv, "--xmin", 0))
        xmax = int(argval(sys.argv, "--xmax", w))
        res = find_color(w, h, ch, buf, rgb, tol, ymin, ymax, xmin, xmax)
        if res:
            minx, miny, maxx, maxy, count = res
            print(f"  FOUND {hexc(rgb)} tol={tol} bbox=({minx},{miny})-({maxx},{maxy}) "
                  f"w={maxx - minx + 1} h={maxy - miny + 1} "
                  f"center=({(minx + maxx) // 2},{(miny + maxy) // 2}) count={count}")
        else:
            print(f"  NOT FOUND {hexc(rgb)} tol={tol} in y[{ymin},{ymax}) x[{xmin},{xmax})")

    if has_flag(sys.argv, "--row"):
        y = int(argval(sys.argv, "--row"))
        xmin = int(argval(sys.argv, "--xmin", 0))
        xmax = int(argval(sys.argv, "--xmax", w))
        tol = int(argval(sys.argv, "--tol", 6))
        segs = seg_scan(lambda x: px(buf, w, ch, x, y), xmin, xmax, tol)
        print(f"  ROW y={y} segments:")
        for a, b, c in segs:
            print(f"    x[{a}..{b}] len={b - a + 1} {hexc(c)} {c}")

    if has_flag(sys.argv, "--col"):
        x = int(argval(sys.argv, "--col"))
        ymin = int(argval(sys.argv, "--ymin", 0))
        ymax = int(argval(sys.argv, "--ymax", h))
        tol = int(argval(sys.argv, "--tol", 6))
        segs = seg_scan(lambda y: px(buf, w, ch, x, y), ymin, ymax, tol)
        print(f"  COL x={x} segments:")
        for a, b, c in segs:
            print(f"    y[{a}..{b}] len={b - a + 1} {hexc(c)} {c}")

    if has_flag(sys.argv, "--contrast"):
        fg = parse_hex(argval(sys.argv, "--contrast"))
        bg = parse_hex(sys.argv[sys.argv.index("--contrast") + 2])
        print(f"  CONTRAST {hexc(fg)} on {hexc(bg)} = {contrast(fg, bg):.2f}:1")

    if has_flag(sys.argv, "--circle"):
        parts = [int(v) for v in argval(sys.argv, "--circle").split(",")]
        cx, cy, r = parts
        center = px(buf, w, ch, cx, cy)
        ring = []
        for ang in range(0, 360, 15):
            import math
            a = math.radians(ang)
            x = int(round(cx + r * math.cos(a)))
            y = int(round(cy + r * math.sin(a)))
            if 0 <= x < w and 0 <= y < h:
                ring.append((ang, px(buf, w, ch, x, y)))
        print(f"  CIRCLE center=({cx},{cy}) {hexc(center)} {center} r={r}")
        for ang, c in ring:
            print(f"    angle{ang:4d} {hexc(c)} {c}")

    if has_flag(sys.argv, "--bbox"):
        """给定颜色，找它在指定区域内的紧凑包围盒（用于测选中圆是否正圆）。"""
        rgb = tuple(int(v) for v in argval(sys.argv, "--bbox").split(","))
        tol = int(argval(sys.argv, "--tol", 6))
        ymin = int(argval(sys.argv, "--ymin", 0))
        ymax = int(argval(sys.argv, "--ymax", h))
        xmin = int(argval(sys.argv, "--xmin", 0))
        xmax = int(argval(sys.argv, "--xmax", w))
        res = find_color(w, h, ch, buf, rgb, tol, ymin, ymax, xmin, xmax)
        if res:
            minx, miny, maxx, maxy, count = res
            print(f"  BBOX {hexc(rgb)} tol={tol} x[{minx}..{maxx}] y[{miny}..{maxy}] "
                  f"w={maxx - minx + 1} h={maxy - miny + 1} count={count} "
                  f"center=({(minx + maxx) // 2},{(miny + maxy) // 2})")
            # 每一行（仅关键行）左右端点，用于判断是否为圆
            for yy in range(miny, maxy + 1, max(1, (maxy - miny) // 8)):
                xs = [x for x in range(minx, maxx + 1)
                      if all(abs(a - b) <= tol for a, b in zip(px(buf, w, ch, x, yy), rgb))]
                if xs:
                    print(f"    y={yy}: x {xs[0]}..{xs[-1]} width={xs[-1] - xs[0] + 1}")
        else:
            print(f"  BBOX NOT FOUND {hexc(rgb)}")


if __name__ == "__main__":
    main()

"""QA 像素取证工具（raw RGBA 直读，绕开 PNG 解码误差）。

设备采集：`adb exec-out screencap > shot.raw` → 头部 12 字节 = width/height/format(1=RGBA_8888)。

常用命令：
  python3 docs/qa/qa_raw.py shot.raw --at X:Y,X:Y
  python3 docs/qa/qa_raw.py shot.raw --rect X,Y,W,H --stats
  python3 docs/qa/qa_raw.py shot.raw --find R,G,B --tol N [--ymin/--ymax/--xmin/--xmax]
  python3 docs/qa/qa_raw.py shot.raw --bbox R,G,B --tol N [--ymin/--ymax/--xmin/--xmax]
  python3 docs/qa/qa_raw.py shot.raw --row Y [--xmin A --xmax B] [--tol N]
  python3 docs/qa/qa_raw.py shot.raw --col X [--ymin A --ymax B] [--tol N]
  python3 docs/qa/qa_raw.py shot.raw --contrast FgHex BgHex
  python3 docs/qa/qa_raw.py shot.raw --circle CX,CY,R
  python3 docs/qa/qa_raw.py shot.raw --dp N          # 打印设备像素比
"""

import math
import struct
import sys
from collections import Counter


class Raw:
    def __init__(self, path):
        d = open(path, "rb").read()
        self.w, self.h, self.fmt = struct.unpack("<III", d[:12])
        assert self.fmt == 1, "expected RGBA_8888"
        self.d = d
        self.off = 12

    def px(self, x, y):
        i = self.off + (y * self.w + x) * 4
        return (self.d[i], self.d[i + 1], self.d[i + 2])

    def alpha(self, x, y):
        i = self.off + (y * self.w + x) * 4
        return self.d[i + 3]


def hexc(c):
    return "#%02X%02X%02X" % c


def argval(argv, name, default=None):
    return argv[argv.index(name) + 1] if name in argv else default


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


def find_color(r, target, tol, ymin=0, ymax=None, xmin=0, xmax=None):
    ymax = r.h if ymax is None else ymax
    xmax = r.w if xmax is None else xmax
    minx, miny, maxx, maxy, count = r.w, r.h, -1, -1, 0
    for y in range(ymin, min(ymax, r.h)):
        for x in range(xmin, min(xmax, r.w)):
            c = r.px(x, y)
            if all(abs(a - b) <= tol for a, b in zip(c, target)):
                count += 1
                minx, maxx = min(minx, x), max(maxx, x)
                miny, maxy = min(miny, y), max(maxy, y)
    if count == 0:
        return None
    return (minx, miny, maxx, maxy, count)


def seg_scan(get, start, end, tol=6):
    segs = []
    cur_start, cur_col = start, get(start)
    for v in range(start + 1, end + 1):
        c = get(v)
        if max(abs(a - b) for a, b in zip(c, cur_col)) > tol:
            segs.append((cur_start, v - 1, cur_col))
            cur_start, cur_col = v, c
    segs.append((cur_start, end, cur_col))
    return segs


def main():
    path = sys.argv[1]
    r = Raw(path)
    print(f"# {path} {r.w}x{r.h} fmt={r.fmt}")

    if has_flag(sys.argv, "--dp"):
        print(f"  DP_HINT (device px, density-dependent)")

    if has_flag(sys.argv, "--at"):
        for pair in argval(sys.argv, "--at").split(","):
            x, y = map(int, pair.split(":"))
            c = r.px(x, y)
            print(f"  at({x},{y}) = {c} {hexc(c)} alpha={r.alpha(x, y)}")

    if has_flag(sys.argv, "--rect"):
        x0, y0, rw, rh = [int(v) for v in argval(sys.argv, "--rect").split(",")]
        cnt = Counter()
        n = 0
        for y in range(max(0, y0), min(r.h, y0 + rh)):
            for x in range(max(0, x0), min(r.w, x0 + rw)):
                cnt[r.px(x, y)] += 1
                n += 1
        print(f"  RECT ({x0},{y0},{rw},{rh}) pixels={n} unique={len(cnt)}")
        for c, k in cnt.most_common(8):
            print(f"    {hexc(c)} {c} x{k} ({100.0 * k / n:.1f}%)")

    if has_flag(sys.argv, "--find"):
        rgb = tuple(int(v) for v in argval(sys.argv, "--find").split(","))
        tol = int(argval(sys.argv, "--tol", 6))
        ymin = int(argval(sys.argv, "--ymin", 0))
        ymax = int(argval(sys.argv, "--ymax", r.h))
        xmin = int(argval(sys.argv, "--xmin", 0))
        xmax = int(argval(sys.argv, "--xmax", r.w))
        res = find_color(r, rgb, tol, ymin, ymax, xmin, xmax)
        if res:
            minx, miny, maxx, maxy, count = res
            print(f"  FOUND {hexc(rgb)} tol={tol} bbox=({minx},{miny})-({maxx},{maxy}) "
                  f"w={maxx - minx + 1} h={maxy - miny + 1} "
                  f"center=({(minx + maxx) // 2},{(miny + maxy) // 2}) count={count}")
        else:
            print(f"  NOT FOUND {hexc(rgb)} tol={tol} in y[{ymin},{ymax}) x[{xmin},{xmax})")

    if has_flag(sys.argv, "--bbox"):
        rgb = tuple(int(v) for v in argval(sys.argv, "--bbox").split(","))
        tol = int(argval(sys.argv, "--tol", 6))
        ymin = int(argval(sys.argv, "--ymin", 0))
        ymax = int(argval(sys.argv, "--ymax", r.h))
        xmin = int(argval(sys.argv, "--xmin", 0))
        xmax = int(argval(sys.argv, "--xmax", r.w))
        res = find_color(r, rgb, tol, ymin, ymax, xmin, xmax)
        if res:
            minx, miny, maxx, maxy, count = res
            print(f"  BBOX {hexc(rgb)} tol={tol} x[{minx}..{maxx}] y[{miny}..{maxy}] "
                  f"w={maxx - minx + 1} h={maxy - miny + 1} count={count} "
                  f"center=({(minx + maxx) // 2},{(miny + maxy) // 2})")
            step = max(1, (maxy - miny) // 10)
            for yy in range(miny, maxy + 1, step):
                xs = [x for x in range(minx, maxx + 1)
                      if all(abs(a - b) <= tol for a, b in zip(r.px(x, yy), rgb))]
                if xs:
                    print(f"    y={yy}: x {xs[0]}..{xs[-1]} width={xs[-1] - xs[0] + 1}")
        else:
            print(f"  BBOX NOT FOUND {hexc(rgb)}")

    if has_flag(sys.argv, "--row"):
        y = int(argval(sys.argv, "--row"))
        xmin = int(argval(sys.argv, "--xmin", 0))
        xmax = int(argval(sys.argv, "--xmax", r.w))
        tol = int(argval(sys.argv, "--tol", 6))
        for a, b, c in seg_scan(lambda x: r.px(x, y), xmin, xmax, tol):
            print(f"  ROW y={y} x[{a}..{b}] len={b - a + 1} {hexc(c)} {c}")

    if has_flag(sys.argv, "--col"):
        x = int(argval(sys.argv, "--col"))
        ymin = int(argval(sys.argv, "--ymin", 0))
        ymax = int(argval(sys.argv, "--ymax", r.h))
        tol = int(argval(sys.argv, "--tol", 6))
        for a, b, c in seg_scan(lambda y: r.px(x, y), ymin, ymax, tol):
            print(f"  COL x={x} y[{a}..{b}] len={b - a + 1} {hexc(c)} {c}")

    if has_flag(sys.argv, "--contrast"):
        i = sys.argv.index("--contrast")
        fg = parse_hex(sys.argv[i + 1])
        bg = parse_hex(sys.argv[i + 2])
        print(f"  CONTRAST {hexc(fg)} on {hexc(bg)} = {contrast(fg, bg):.2f}:1")

    if has_flag(sys.argv, "--circle"):
        cx, cy, rad = [int(v) for v in argval(sys.argv, "--circle").split(",")]
        print(f"  CIRCLE center=({cx},{cy}) r={rad} "
              f"centerpx={r.px(cx, cy)} {hexc(r.px(cx, cy))}")
        for ang in range(0, 360, 20):
            a = math.radians(ang)
            x = int(round(cx + rad * math.cos(a)))
            y = int(round(cy + rad * math.sin(a)))
            if 0 <= x < r.w and 0 <= y < r.h:
                c = r.px(x, y)
                print(f"    angle{ang:4d} ({x},{y}) {hexc(c)} {c}")


if __name__ == "__main__":
    main()

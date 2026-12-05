"""Batch analysis of QA screenshots: page background luminance + status bar icon polarity.

Usage: python3 analyze_shots.py docs/qa/screenshots/dark/*.png
"""

import glob
import sys

from png_inspect import read_png  # noqa: E402  (same folder)


def px(buf, w, ch, x, y):
    i = (y * w + x) * ch
    return buf[i], buf[i + 1], buf[i + 2]


def lum(c):
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def status_bar_polarity(w, ch, buf):
    """Classify status bar icon color relative to the status bar background."""
    from collections import Counter
    cnt = Counter()
    for y in range(40, 110, 2):
        for x in range(20, w - 20, 2):
            cnt[px(buf, w, ch, x, y)] += 1
    bg = cnt.most_common(1)[0][0]
    bg_l = lum(bg)
    light = dark = 0
    for y in range(40, 110, 2):
        for x in range(20, w - 20, 2):
            c = px(buf, w, ch, x, y)
            if max(abs(a - b) for a, b in zip(c, bg)) < 50:
                continue
            v = lum(c)
            if v > bg_l + 40:
                light += 1
            elif v < bg_l - 40:
                dark += 1
    if light + dark < 30:
        return "无图标/低对比", light, dark
    if light > dark * 2:
        return "白/浅色图标", light, dark
    if dark > light * 2:
        return "黑/深色图标", light, dark
    return "混合", light, dark


def page_bg(w, h, ch, buf):
    """Sample the page background using the most common color in side margins."""
    from collections import Counter
    cnt = Counter()
    for y in range(200, h, 6):
        for x in (6, 12, 20, w - 8, w - 16):
            cnt[px(buf, w, ch, x, y)] += 1
    top = cnt.most_common(1)[0][0]
    return top, lum(top)


def main():
    files = sys.argv[1:] or sorted(glob.glob("docs/qa/screenshots/dark/[0-9]*.png"))
    print(f"{'file':38s} {'bg RGB':18s} {'bgLum':6s} {'判定':6s} {'状态栏图标':16s}")
    for f in files:
        w, h, ch, buf = read_png(f, max_rows=1100)
        bg, bg_l = page_bg(w, h, ch, buf)
        kind = "深色" if bg_l < 90 else ("浅色" if bg_l > 170 else "中灰")
        pol, light, dark = status_bar_polarity(w, ch, buf)
        name = f.split("/")[-1][:37]
        print(f"{name:38s} {str(bg):18s} {bg_l:6.0f} {kind:6s} {pol:16s}")
        if kind == "浅色" and pol.startswith("白"):
            print(f"{'':38s}   ^^ 浅色背景 + 浅色状态栏图标 = 不可读")


main()

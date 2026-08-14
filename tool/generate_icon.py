"""Generate a 1024x1024 app icon for 知序 using only Python stdlib.

Output: assets/icon/app_icon_1024.png
"""

import math
import struct
import zlib
from pathlib import Path

WIDTH = 1024
HEIGHT = 1024

# Brand colors
C_TOP = (0xF5, 0x8C, 0xA5)
C_MID = (0xE1, 0x5F, 0x86)
C_BOT = (0xB2, 0x3A, 0x63)
WHITE = (0xFF, 0xFF, 0xFF)


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def lerp_color(c1, c2, t):
    return tuple(int(lerp(x, y, t)) for x, y in zip(c1, c2))


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def sd_rounded_rect(px, py, cx, cy, w, h, r):
    """Signed distance to a rounded rectangle."""
    dx = abs(px - cx) - (w / 2 - r)
    dy = abs(py - cy) - (h / 2 - r)
    outside = math.hypot(max(dx, 0.0), max(dy, 0.0))
    inside = min(max(dx, dy), 0.0)
    return outside + inside - r


def sd_circle(px, py, cx, cy, r):
    return math.hypot(px - cx, py - cy) - r


def sd_arc_ring(px, py, cx, cy, radius, thickness, start_angle, end_angle):
    """Signed distance to an arc-shaped ring (counter-clockwise)."""
    dx = px - cx
    dy = py - cy
    d = math.hypot(dx, dy)
    angle = math.atan2(dy, dx)
    # Normalize angle to [start, start + 2pi)
    while angle < start_angle:
        angle += 2 * math.pi
    in_angle = angle <= end_angle
    ring_dist = abs(d - radius) - thickness / 2
    if in_angle:
        return ring_dist
    # Outside angular range: distance to closest arc endpoint
    a0x = cx + radius * math.cos(start_angle)
    a0y = cy + radius * math.sin(start_angle)
    a1x = cx + radius * math.cos(end_angle)
    a1y = cy + radius * math.sin(end_angle)
    d0 = math.hypot(px - a0x, py - a0y) - thickness / 2
    d1 = math.hypot(px - a1x, py - a1y) - thickness / 2
    return max(ring_dist, min(d0, d1))


def make_icon():
    cx, cy = WIDTH / 2, HEIGHT / 2
    pixels = bytearray(WIDTH * HEIGHT * 4)

    for y in range(HEIGHT):
        # Vertical gradient background
        t = y / (HEIGHT - 1)
        if t < 0.5:
            bg = lerp_color(C_TOP, C_MID, t * 2)
        else:
            bg = lerp_color(C_MID, C_BOT, (t - 0.5) * 2)

        for x in range(WIDTH):
            # Rounded square mask
            d_rect = sd_rounded_rect(x, y, cx, cy, WIDTH, HEIGHT, 220)
            alpha_rect = 1.0 - smoothstep(-1.0, 1.0, d_rect)

            # White ring arc: open at upper-right (crescent gap)
            ring_alpha = 0.0
            ring_dist = sd_arc_ring(x, y, cx, cy, 270, 74,
                                    math.radians(-30), math.radians(240))
            ring_alpha = 1.0 - smoothstep(-1.2, 1.2, ring_dist)

            # Central dot
            dot_dist = sd_circle(x, y, cx, cy, 54)
            dot_alpha = 1.0 - smoothstep(-1.2, 1.2, dot_dist)

            # Small accent dot near the gap
            gap_dot_dist = sd_circle(x, y,
                                     cx + 270 * math.cos(math.radians(255)),
                                     cy + 270 * math.sin(math.radians(255)),
                                     22)
            gap_dot_alpha = 1.0 - smoothstep(-1.2, 1.2, gap_dot_dist)

            # Combine white elements
            white_alpha = max(ring_alpha, dot_alpha, gap_dot_alpha)

            r = int(lerp(bg[0], WHITE[0], white_alpha))
            g = int(lerp(bg[1], WHITE[1], white_alpha))
            b = int(lerp(bg[2], WHITE[2], white_alpha))
            a = int(255 * alpha_rect)

            idx = (y * WIDTH + x) * 4
            pixels[idx + 0] = r
            pixels[idx + 1] = g
            pixels[idx + 2] = b
            pixels[idx + 3] = a

    return bytes(pixels)


def png_chunk(chunk_type: bytes, data: bytes) -> bytes:
    chunk = chunk_type + data
    crc = zlib.crc32(chunk) & 0xFFFFFFFF
    return struct.pack(">I", len(data)) + chunk + struct.pack(">I", crc)


def write_png(path: Path, rgba: bytes, width: int, height: int):
    # PNG signature
    signature = b'\x89PNG\r\n\x1a\n'

    # IHDR
    ihdr_data = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    ihdr = png_chunk(b'IHDR', ihdr_data)

    # IDAT: each row starts with filter byte 0
    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw.extend(rgba[y * stride:(y + 1) * stride])
    compressed = zlib.compress(bytes(raw), level=9)
    idat = png_chunk(b'IDAT', compressed)

    # IEND
    iend = png_chunk(b'IEND', b'')

    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(signature + ihdr + idat + iend)


if __name__ == '__main__':
    project_root = Path(__file__).resolve().parent.parent
    output = project_root / 'assets' / 'icon' / 'app_icon_1024.png'
    rgba = make_icon()
    write_png(output, rgba, WIDTH, HEIGHT)
    print(f'Icon written to {output}')

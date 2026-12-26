#!/usr/bin/env python3
"""Layered 2.5D parallax pixel-art amphitheatre for Rudis (job 25, Option A).

Run it from the project folder:   python3 tools/make_arena_art.py

Writes 368x180 RGBA layers into assets/art/arena/ (drawn at 4x; the extra
48 px, 24 per side, leave room for the parallax shift of the 320 px screen):
  sky.png          - far sky, distant hills and a hazy Roman skyline
  upper.png        - upper amphitheatre wall with arched openings
  velarium_N.png   - swaying linen velarium awnings + hanging banners (4 frames)
  stands.png       - mid-ground stone seating tiers (cavea)
  crowd_N.png      - pixel spectators, idle bob (frames 0-1) and cheering (2-3)
  podium.png       - foreground podium wall, pulvinar box, barred gates, raked sand

Palette follows the original assets/art/arena.png. 100% original, made with
Pillow, free to use (CC0). Fixed seed: re-running gives identical files.
"""
import math
import os
import random
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "art", "arena")
W, H = 368, 180

SKY_TOP = (66, 114, 166)
SKY_MID = (90, 140, 188)
SKY_LOW = (124, 168, 204)
SKY_HAZE = (166, 194, 210)
CLOUD = (242, 238, 226)
CLOUD_SHADE = (206, 214, 218)
HILL_FAR = (150, 160, 150)
HILL_NEAR = (132, 146, 128)
TOWN = (176, 166, 150)
TOWN_DARK = (150, 140, 126)
ROOF = (166, 104, 76)

STONE_LIGHT = (214, 198, 170)
STONE = (188, 170, 142)
STONE_MID = (170, 152, 130)
STONE_SHADE = (146, 128, 106)
ARCH_DARK = (74, 62, 52)
ARCH_DEEP = (52, 42, 36)

SEAT_A = (174, 156, 132)
SEAT_B = (158, 140, 118)
SEAT_C = (164, 146, 124)
SEAT_EDGE = (124, 110, 94)
SEAT_SHADOW = (112, 98, 82)
VOM_DARK = (58, 48, 40)

LINEN = (236, 226, 200)
LINEN_SHADE = (210, 196, 166)
LINEN_DARK = (184, 168, 138)
RED = (168, 40, 34)
RED_DARK = (112, 28, 26)
GOLD = (214, 176, 84)
MAST = (96, 66, 40)

PODIUM = (188, 170, 140)
PODIUM_LIGHT = (206, 188, 158)
PODIUM_SHADE = (158, 140, 114)
MORTAR = (146, 128, 106)
GATE_BAR = (72, 62, 54)
GATE_BAR_LIGHT = (96, 84, 72)
GATE_INSIDE = (40, 34, 30)

SAND_TOP = (232, 206, 146)
SAND_A = (218, 188, 128)
SAND_B = (198, 166, 108)
SAND_C = (174, 142, 88)

TUNICS = [
    (196, 64, 52), (52, 92, 168), (214, 184, 72), (226, 218, 200),
    (88, 140, 80), (150, 80, 140), (206, 120, 60), (120, 60, 50),
]
SKINS = [(226, 184, 142), (204, 158, 118), (176, 128, 92), (238, 204, 168)]
HAIRS = [(50, 36, 26), (30, 24, 20), (110, 76, 40), (80, 52, 30)]


def new_layer():
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


def build_sky():
    img = Image.new("RGBA", (W, H), SKY_TOP + (255,))
    d = ImageDraw.Draw(img)
    rng = random.Random(11)
    for y0, y1, c in [(0, 6, SKY_TOP), (6, 16, SKY_MID), (16, 26, SKY_LOW), (26, H, SKY_HAZE)]:
        d.rectangle([0, y0, W, y1 - 1], fill=c + (255,))
    for y_edge, ca, cb in [(6, SKY_TOP, SKY_MID), (16, SKY_MID, SKY_LOW), (26, SKY_LOW, SKY_HAZE)]:
        for x in range(W):
            if (x + y_edge) % 2 == 0:
                img.putpixel((x, y_edge - 1), cb + (255,))
            if (x + y_edge) % 4 == 0:
                img.putpixel((x, y_edge), ca + (255,))
    for cx, cy, cw in [(70, 17, 30), (180, 12, 22), (290, 18, 34), (340, 11, 16)]:
        d.ellipse([cx - cw // 2, cy - 3, cx + cw // 2, cy + 3], fill=CLOUD + (255,))
        d.ellipse([cx - cw // 4, cy - 6, cx + cw // 5, cy + 1], fill=CLOUD + (255,))
        d.rectangle([cx - cw // 2 + 2, cy + 2, cx + cw // 2 - 2, cy + 3], fill=CLOUD_SHADE + (255,))
    for x in range(W):
        h1 = 19 + int(2 * math.sin(x / 37.0) + 1 * math.sin(x / 13.0))
        for y in range(h1, 60):
            img.putpixel((x, y), HILL_FAR + (255,))
        h2 = 23 + int(1.5 * math.sin(x / 23.0 + 1.7))
        for y in range(h2, 60):
            img.putpixel((x, y), HILL_NEAR + (255,))
    x = 0
    while x < W:
        bw = rng.randint(8, 18)
        bh = rng.randint(5, 11)
        bh = rng.randint(3, 6)
        top = 29 - bh
        d.rectangle([x, top, x + bw - 1, 29], fill=TOWN + (255,))
        d.polygon([(x - 1, top), (x + bw // 2, top - 3), (x + bw, top)], fill=ROOF + (255,))
        d.line([x + bw - 1, top, x + bw - 1, 29], fill=TOWN_DARK + (255,))
        if rng.random() < 0.35:
            d.rectangle([x + bw // 2 - 1, top + 3, x + bw // 2, top + 5], fill=TOWN_DARK + (255,))
        x += bw + rng.randint(0, 3)
    tx = 150
    d.rectangle([tx, 23, tx + 26, 29], fill=(196, 188, 172, 255))
    for cx in range(tx + 2, tx + 26, 4):
        d.line([cx, 24, cx, 28], fill=(160, 152, 138, 255))
    d.polygon([(tx - 2, 23), (tx + 13, 20), (tx + 28, 23)], fill=(186, 176, 160, 255))
    d.rectangle([tx - 2, 28, tx + 28, 29], fill=(160, 152, 138, 255))
    for cx in [40, 52, 250, 318, 326]:
        d.polygon([(cx, 19), (cx - 2, 29), (cx + 2, 29)], fill=(70, 96, 64, 255))
    for y in range(27, 30):
        for x in range(W):
            if (x + y) % 3 == 0:
                p = img.getpixel((x, y))
                img.putpixel((x, y), tuple((p[i] + SKY_HAZE[i]) // 2 for i in range(3)) + (255,))
    d.rectangle([0, 29, W, H], fill=SKY_HAZE + (255,))
    return img


def arch(d, cx, base_y, w, h, fill, outline=None):
    r = w // 2
    d.rectangle([cx - r, base_y - h + r, cx + r - 1, base_y], fill=fill)
    d.ellipse([cx - r, base_y - h, cx + r - 1, base_y - h + 2 * r], fill=fill)
    if outline:
        d.arc([cx - r - 1, base_y - h - 1, cx + r, base_y - h + 2 * r + 1], 180, 360, fill=outline)


def build_upper():
    img = new_layer()
    d = ImageDraw.Draw(img)
    top, bottom = 29, 50
    d.rectangle([0, top, W, bottom - 1], fill=STONE + (255,))
    d.rectangle([0, top, W, top + 1], fill=STONE_LIGHT + (255,))
    d.rectangle([0, top + 2, W, top + 2], fill=STONE_MID + (255,))
    d.rectangle([0, bottom - 2, W, bottom - 1], fill=STONE_SHADE + (255,))
    for y in range(top + 4, bottom - 2, 5):
        d.line([0, y, W, y], fill=STONE_MID + (255,))
        off = 4 if ((y - top) // 5) % 2 else 0
        for x in range(off, W, 9):
            d.line([x, y, x, min(y + 4, bottom - 3)], fill=STONE_MID + (255,))
    for cx in range(8, W, 17):
        arch(d, cx, bottom - 4, 9, 13, ARCH_DARK + (255,), STONE_LIGHT + (255,))
        arch(d, cx, bottom - 4, 6, 11, ARCH_DEEP + (255,))
        d.line([cx + 8, top + 4, cx + 8, bottom - 3], fill=STONE_LIGHT + (255,))
    return img


def build_velarium(frame):
    img = new_layer()
    d = ImageDraw.Draw(img)
    phase = frame * math.pi / 2.0
    masts = list(range(6, W, 44))
    for mx in masts:
        d.rectangle([mx, 2, mx + 1, 30], fill=MAST + (255,))
        d.rectangle([mx, 1, mx + 1, 2], fill=GOLD + (255,))
    for i in range(len(masts) - 1):
        x0 = masts[i] + 2
        x1 = masts[i + 1]
        sway = math.sin(phase + i * 0.9)
        for x in range(x0, x1):
            t = (x - x0) / max(1, x1 - x0)
            sag = math.sin(math.pi * t) * (6 + 1.5 * sway)
            wave = math.sin(t * math.pi * 4 + phase) * 1.2
            yb = int(round(6 + sag * 0.55 + wave))
            stripe = ((x - x0) // 5) % 2 == 0
            col = LINEN if stripe else (226, 206, 170)
            d.line([x, 4, x, yb], fill=col + (255,))
            img.putpixel((x, yb), LINEN_DARK + (255,))
            if (x - x0) % 5 == 0 and yb + 1 < H:
                img.putpixel((x, yb + 1), RED + (255,))
            if int(sag) > 3 and yb - 2 > 4:
                img.putpixel((x, 5), LINEN_SHADE + (255,))
        d.line([x0, 4, x1 - 1, 4], fill=LINEN_SHADE + (255,))
    for k, mx in enumerate(masts):
        if k % 2 == 0:
            continue
        flut = int(round(math.sin(phase + k) * 1.5))
        bx = mx + 2
        col = RED if k % 4 == 1 else (40, 70, 130)
        d.polygon([(bx, 6), (bx + 7 + flut, 7), (bx + 6 + flut, 20), (bx + 3 + flut, 18),
                   (bx + flut, 20), (bx, 19)], fill=col + (255,))
        d.line([bx, 6, bx + 7 + flut, 7], fill=GOLD + (255,))
        d.point((bx + 3 + flut // 2, 12), fill=GOLD + (255,))
    return img


def build_stands():
    img = new_layer()
    d = ImageDraw.Draw(img)
    top, bottom = 50, 110
    rows = 6
    rh = (bottom - top) // rows
    for r in range(rows):
        y0 = top + r * rh
        base = [SEAT_A, SEAT_B, SEAT_C][r % 3]
        d.rectangle([0, y0, W, y0 + rh - 1], fill=base + (255,))
        d.line([0, y0, W, y0], fill=tuple(min(255, c + 18) for c in base) + (255,))
        d.line([0, y0 + rh - 1, W, y0 + rh - 1], fill=SEAT_EDGE + (255,))
        for sx in range(14, W, 46):
            d.rectangle([sx, y0, sx + 2, y0 + rh - 1], fill=SEAT_SHADOW + (255,))
            d.line([sx + 1, y0, sx + 1, y0 + rh - 1], fill=tuple(min(255, c + 10) for c in SEAT_SHADOW) + (255,))
    for vx in range(36, W, 62):
        arch(d, vx, top + 3 * rh - 1, 9, 8, VOM_DARK + (255,), STONE_LIGHT + (255,))
    for vx in range(66, W, 62):
        arch(d, vx, top + 5 * rh - 1, 9, 8, VOM_DARK + (255,), STONE_LIGHT + (255,))
    return img


def draw_spectator(d, x, y, tunic, skin, hair, pose):
    d.point((x + 1, y - 5), fill=skin + (255,))
    d.point((x + 1, y - 6), fill=hair + (255,))
    d.rectangle([x, y - 4, x + 2, y - 2], fill=tunic + (255,))
    d.point((x, y - 1), fill=(70, 56, 44, 255))
    d.point((x + 2, y - 1), fill=(70, 56, 44, 255))
    if pose == 2:
        d.point((x - 1, y - 5), fill=skin + (255,))
        d.point((x + 3, y - 5), fill=skin + (255,))
        d.point((x - 1, y - 6), fill=skin + (255,))
        d.point((x + 3, y - 6), fill=skin + (255,))
    elif pose == 3:
        d.point((x - 1, y - 5), fill=skin + (255,))
        d.point((x + 3, y - 4), fill=skin + (255,))
        d.point((x - 2, y - 6), fill=skin + (255,))
        d.point((x + 4, y - 5), fill=skin + (255,))


def build_crowd(frame):
    img = new_layer()
    d = ImageDraw.Draw(img)
    rng = random.Random(23)
    top = 50
    rows = 6
    rh = 10
    cheering = frame >= 2
    for r in range(rows):
        feet = top + (r + 1) * rh - 2
        x = 2 + (r * 3) % 5
        k = 0
        while x < W - 4:
            tunic = TUNICS[rng.randrange(len(TUNICS))]
            skin = SKINS[rng.randrange(len(SKINS))]
            hair = HAIRS[rng.randrange(len(HAIRS))]
            gap = rng.choice([4, 5, 5, 6])
            on_stair = any(sx - 1 <= x <= sx + 3 for sx in range(14, W, 46))
            near_vom = any(abs(x - vx) < 6 for vx in list(range(36, W, 62)) + list(range(66, W, 62)))
            if not on_stair and not (near_vom and r in (2, 4)) and rng.random() > 0.08:
                if cheering:
                    pose = 2 if (k + r + frame) % 2 == 0 else 3
                    bob = -1 if (k + frame) % 2 == 0 else -2
                else:
                    pose = 0
                    bob = -1 if (frame == 1 and (k + r) % 3 == 0) else 0
                draw_spectator(d, x, feet + bob, tunic, skin, hair, pose)
            x += gap
            k += 1
    return img


def build_podium():
    img = new_layer()
    d = ImageDraw.Draw(img)
    rng = random.Random(5)
    top, floor = 110, 150
    d.rectangle([0, top, W, top + 1], fill=(196, 70, 58, 255))
    d.rectangle([0, top + 2, W, top + 3], fill=RED_DARK + (255,))
    d.rectangle([0, top + 4, W, floor - 1], fill=PODIUM + (255,))
    course = 7
    y = top + 4
    row = 0
    while y < floor:
        d.line([0, y, W, y], fill=MORTAR + (255,))
        off = 0 if row % 2 == 0 else 11
        for x in range(off, W, 22):
            d.line([x, y, x, min(y + course - 1, floor - 1)], fill=MORTAR + (255,))
            d.line([x + 1, y + 1, min(x + 20, W - 1), y + 1], fill=PODIUM_LIGHT + (255,))
        y += course
        row += 1
    for px in range(10, W, 74):
        d.rectangle([px, top + 4, px + 4, floor - 1], fill=PODIUM_LIGHT + (255,))
        d.line([px + 4, top + 4, px + 4, floor - 1], fill=PODIUM_SHADE + (255,))
        d.rectangle([px - 1, top + 4, px + 5, top + 5], fill=STONE_LIGHT + (255,))
    for gx in [80, 184, 288]:
        arch(d, gx, floor, 30, 32, GATE_INSIDE + (255,), PODIUM_LIGHT + (255,))
        arch(d, gx, floor, 26, 30, (30, 25, 22, 255))
        for bx in range(gx - 11, gx + 12, 4):
            d.line([bx, floor - 26, bx, floor - 1], fill=GATE_BAR + (255,))
            d.point((bx, floor - 20), fill=GATE_BAR_LIGHT + (255,))
        for by in (floor - 22, floor - 10):
            d.line([gx - 12, by, gx + 11, by], fill=GATE_BAR + (255,))
    bx0, bx1 = 160, 208
    d.rectangle([bx0, top - 12, bx1, top + 20], fill=PODIUM_LIGHT + (255,))
    d.rectangle([bx0, top - 14, bx1, top - 12], fill=RED + (255,))
    d.rectangle([bx0, top - 15, bx1, top - 15], fill=GOLD + (255,))
    for x in range(bx0, bx1 + 1):
        col = RED if ((x - bx0) // 4) % 2 == 0 else LINEN
        d.line([x, top - 12, x, top - 9], fill=col + (255,))
    d.rectangle([bx0 + 3, top - 8, bx1 - 3, top + 14], fill=(92, 70, 60, 255))
    for cx in (bx0, bx0 + 16, bx1 - 17, bx1 - 1):
        d.rectangle([cx, top - 8, cx + 1, top + 18], fill=STONE_LIGHT + (255,))
    for i, sx in enumerate(range(bx0 + 7, bx1 - 6, 6)):
        d.rectangle([sx, top + 6, sx + 3, top + 13], fill=[(220, 214, 200), (170, 50, 120), (230, 220, 190)][i % 3] + (255,))
        d.point((sx + 1, top + 4), fill=SKINS[i % len(SKINS)] + (255,))
        d.point((sx + 2, top + 4), fill=SKINS[(i + 1) % len(SKINS)] + (255,))
    d.rectangle([bx0, top + 15, bx1, top + 20], fill=RED + (255,))
    d.line([bx0, top + 15, bx1, top + 15], fill=GOLD + (255,))
    d.line([bx0, top + 20, bx1, top + 20], fill=RED_DARK + (255,))
    d.rectangle([0, floor, W, floor + 1], fill=SAND_TOP + (255,))
    for y0, y1, c in [(floor + 2, floor + 8, SAND_A), (floor + 9, floor + 18, SAND_B), (floor + 19, H - 1, SAND_C)]:
        d.rectangle([0, y0, W, y1], fill=c + (255,))
    for y_edge, cb in [(floor + 9, SAND_A), (floor + 19, SAND_B)]:
        for x in range(W):
            if x % 2 == 0:
                img.putpixel((x, y_edge), cb + (255,))
    for i in range(900):
        x = rng.randrange(W)
        y = rng.randrange(floor + 2, H)
        p = img.getpixel((x, y))
        delta = rng.choice([-12, -8, 8, 12])
        img.putpixel((x, y), tuple(max(0, min(255, p[k] + delta)) for k in range(3)) + (255,))
    vp_x, vp_y = W / 2.0, -60.0
    for gx in range(-200, W + 200, 40):
        for y in range(floor + 4, H):
            t = (y - vp_y) / (floor - vp_y)
            x = int(round(vp_x + (gx - vp_x) * t))
            if 0 <= x < W and (y // 2) % 2 == 0:
                p = img.getpixel((x, y))
                img.putpixel((x, y), tuple(max(0, p[k] - 10) for k in range(3)) + (255,))
    for y in range(floor + 2, floor + 5):
        for x in range(W):
            p = img.getpixel((x, y))
            img.putpixel((x, y), tuple(max(0, p[k] - 14 + (y - floor) * 3) for k in range(3)) + (255,))
    for i in range(14):
        x = rng.randrange(10, W - 30)
        y = rng.randrange(floor + 8, H - 3)
        ln = rng.randint(6, 18)
        for k in range(ln):
            p = img.getpixel((min(W - 1, x + k), y))
            img.putpixel((min(W - 1, x + k), y), tuple(max(0, p[j] - 9) for j in range(3)) + (255,))
    return img


def save(img, name):
    path = os.path.join(OUT, name)
    img.save(path)
    print("wrote", os.path.normpath(path))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    save(build_sky(), "sky.png")
    save(build_upper(), "upper.png")
    for f in range(4):
        save(build_velarium(f), "velarium_%d.png" % f)
    save(build_stands(), "stands.png")
    for f in range(4):
        save(build_crowd(f), "crowd_%d.png" % f)
    save(build_podium(), "podium.png")

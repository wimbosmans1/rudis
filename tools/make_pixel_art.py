#!/usr/bin/env python3
"""
Generates original retro pixel art (Prince of Persia 1989 style) for Rudis:
  - assets/art/arena.png          (320x180, displayed at 4x = 1280x720)
  - assets/art/murmillo_sheet.png (832x64 = 13 frames of 64x64, displayed at 4x)

All art is 100% original pixel-plotted art using Pillow.
"""
import math
import os
import random
from PIL import Image

OUT_DIR = "/workspace/rudis/assets/art"
os.makedirs(OUT_DIR, exist_ok=True)


# =============================================================================
# 1. ARENA (320 x 180)
# =============================================================================
def build_arena():
    W, H = 320, 180
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    px = img.load()
    rng = random.Random(42)

    bayer = [
        [0, 8, 2, 10],
        [12, 4, 14, 6],
        [3, 11, 1, 9],
        [15, 7, 13, 5],
    ]

    def dither_band(y, y0, y1, c1, c2):
        t = max(0.0, min(1.0, (y - y0) / max(1, (y1 - y0))))
        for x in range(W):
            thresh = (bayer[y & 3][x & 3] + 0.5) / 16.0
            px[x, y] = c2 if t > thresh else c1

    # --- SKY (rows 0..46) ---
    sky_pal = [
        (66, 114, 166, 255),
        (90, 140, 188, 255),
        (124, 168, 204, 255),
        (166, 194, 210, 255),
        (208, 204, 180, 255),
    ]
    for y in range(0, 48):
        if y < 12:
            dither_band(y, 0, 12, sky_pal[0], sky_pal[1])
        elif y < 24:
            dither_band(y, 12, 24, sky_pal[1], sky_pal[2])
        elif y < 36:
            dither_band(y, 24, 36, sky_pal[2], sky_pal[3])
        else:
            dither_band(y, 36, 48, sky_pal[3], sky_pal[4])

    # Soft sunlit clouds with warm underside
    def draw_cloud(cx, cy, rw, rh):
        c_hi = (242, 238, 226, 255)
        c_mid = (218, 218, 212, 255)
        c_shd = (182, 190, 196, 255)
        for dy in range(-rh, rh + 1):
            for dx in range(-rw, rw + 1):
                if dy > 1:
                    continue
                nx = dx / float(rw)
                ny = dy / float(rh)
                if nx * nx + ny * ny <= 1.0:
                    xx, yy = cx + dx, cy + dy
                    if 0 <= xx < W and 0 <= yy < 44:
                        if dy == 1:
                            px[xx, yy] = c_shd
                        elif dy == 0:
                            px[xx, yy] = c_mid
                        else:
                            px[xx, yy] = c_hi

    for cx, cy, rw, rh in [
        (58, 17, 18, 5), (72, 16, 14, 6), (84, 18, 12, 4),
        (218, 14, 16, 5), (232, 13, 14, 6), (244, 15, 11, 4),
        (146, 20, 15, 4), (158, 19, 12, 5),
    ]:
        draw_cloud(cx, cy, rw, rh)

    # --- UPPER AMPHITHEATRE WALL & ARCHED COLONNADE (rows 28..48) ---
    stone_hi = (214, 198, 170, 255)
    stone_mid = (188, 170, 142, 255)
    stone_shd = (152, 134, 110, 255)
    arch_dark = (74, 62, 52, 255)

    for y in range(28, 48):
        for x in range(W):
            edge_lift = int(((x - W / 2.0) / (W / 2.0)) ** 2 * 4)
            top_y = 32 - edge_lift
            if y < top_y:
                continue
            if y == top_y:
                px[x, y] = stone_hi
            elif y == top_y + 1:
                px[x, y] = stone_mid
            elif y == top_y + 2:
                px[x, y] = stone_shd
            else:
                ax = x % 16
                ay = y - (top_y + 3)
                in_arch = (
                    (4 <= ax <= 11 and ay >= 3)
                    or (5 <= ax <= 10 and ay == 2)
                    or (6 <= ax <= 9 and ay == 1)
                )
                if in_arch:
                    px[x, y] = arch_dark if ay < 6 else (88, 74, 62, 255)
                else:
                    if ax == 3:
                        px[x, y] = stone_hi
                    elif ax == 12:
                        px[x, y] = stone_shd
                    else:
                        px[x, y] = stone_mid

    # Wooden velarium masts & sun awnings at left/right corners
    wood = (96, 66, 44, 255)
    sail_hi = (224, 210, 184, 255)
    sail_shd = (186, 168, 140, 255)
    banner_red = (158, 44, 38, 255)
    banner_drk = (112, 28, 26, 255)

    for mx in [14, 46, 274, 306]:
        for y in range(18, 34):
            px[mx, y] = wood
            if mx + 1 < W:
                px[mx + 1, y] = (124, 88, 58, 255)

    for x in range(0, 48):
        sag = int(math.sin((x % 32) / 32.0 * math.pi) * 3)
        y_top = 20 + sag
        for dy in range(5):
            yy = y_top + dy
            if 0 <= yy < H:
                if dy == 0:
                    px[x, yy] = sail_hi
                elif dy == 4:
                    px[x, yy] = banner_red if (x // 6) % 2 == 0 else sail_shd
                else:
                    px[x, yy] = sail_hi if dy < 3 else sail_shd
    for x in range(272, W):
        sag = int(math.sin(((x - 272) % 32) / 32.0 * math.pi) * 3)
        y_top = 20 + sag
        for dy in range(5):
            yy = y_top + dy
            if 0 <= yy < H:
                if dy == 0:
                    px[x, yy] = sail_hi
                elif dy == 4:
                    px[x, yy] = banner_red if (x // 6) % 2 == 0 else sail_shd
                else:
                    px[x, yy] = sail_hi if dy < 3 else sail_shd

    # --- TIERED SEATING / CAVEA (rows 47..94) ---
    tier_tops = [47, 56, 65, 75, 85]
    tier_bot = 94
    for idx, ty in enumerate(tier_tops):
        next_y = tier_tops[idx + 1] if idx + 1 < len(tier_tops) else tier_bot
        t_step = idx * 6
        c_seat = (146 + t_step, 128 + t_step, 106 + t_step, 255)
        c_riser = (106 + t_step, 92 + t_step, 76 + t_step, 255)
        c_hi = (168 + t_step, 150 + t_step, 126 + t_step, 255)
        for y in range(ty, next_y):
            for x in range(W):
                if y == ty:
                    px[x, y] = c_hi
                elif y >= next_y - 2:
                    px[x, y] = c_riser
                else:
                    px[x, y] = c_seat

    # Vomitoria (shadowed stone entry tunnels)
    for vx in [36, 98, 222, 284]:
        for y in range(58, 76):
            for dx in range(-6, 7):
                xx = vx + dx
                if 0 <= xx < W:
                    if y < 61 and abs(dx) > (y - 57) * 2:
                        continue
                    if abs(dx) == 6 or y == 58:
                        px[xx, y] = stone_shd
                    else:
                        px[xx, y] = (58, 48, 40, 255)

    # Pixel-art spectators (muted, atmospheric)
    crowd_tunics = [
        (178, 162, 138, 255),
        (158, 92, 74, 255),
        (166, 134, 86, 255),
        (106, 118, 136, 255),
        (126, 122, 92, 255),
        (146, 76, 68, 255),
    ]
    skin_crowd = (182, 144, 114, 255)
    hair_crowd = (74, 54, 42, 255)

    for idx, ty in enumerate(tier_tops):
        y_base = (tier_tops[idx + 1] if idx + 1 < len(tier_tops) else tier_bot) - 2
        x = 3
        while x < W - 4:
            if 138 <= x <= 182 and idx >= 2:
                x += 5
                continue
            if any(abs(x - vx) <= 7 for vx in [36, 98, 222, 284]) and idx in (1, 2):
                x += 5
                continue
            if rng.random() < 0.84:
                tunic = crowd_tunics[rng.randint(0, len(crowd_tunics) - 1)]
                tunic_shd = (max(0, tunic[0] - 24), max(0, tunic[1] - 22), max(0, tunic[2] - 20), 255)
                px[x + 1, y_base - 4] = hair_crowd
                px[x + 1, y_base - 3] = skin_crowd
                for dy in range(-2, 1):
                    px[x, y_base + dy] = tunic_shd
                    px[x + 1, y_base + dy] = tunic
                    px[x + 2, y_base + dy] = tunic_shd
            x += rng.randint(4, 6)

    # --- IMPERIAL / EDITOR'S BOX (PULVINAR) ---
    box_x0, box_x1 = 138, 182
    for y in range(68, 94):
        for x in range(box_x0 + 2, box_x1 - 1):
            px[x, y] = (72, 56, 48, 255)
    for y in range(64, 71):
        for x in range(box_x0, box_x1 + 1):
            if y == 64:
                px[x, y] = (206, 174, 96, 255)
            elif y == 70:
                px[x, y] = (196, 162, 84, 255) if (x % 2 == 0) else banner_drk
            else:
                px[x, y] = banner_red if (x % 4 != 0) else banner_drk
    for col_x in [box_x0 + 1, box_x0 + 13, box_x1 - 14, box_x1 - 2]:
        for y in range(70, 94):
            px[col_x, y] = (224, 212, 190, 255)
            px[col_x + 1, y] = (194, 180, 158, 255)
            px[col_x + 2, y] = (154, 140, 120, 255)
    ex = 160
    px[ex, 78] = (212, 176, 144, 255)
    px[ex - 1, 79] = (226, 218, 202, 255)
    px[ex, 79] = (176, 48, 44, 255)
    px[ex + 1, 79] = (226, 218, 202, 255)
    for dx in (-2, -1, 0, 1, 2):
        px[ex + dx, 80] = (226, 218, 202, 255)
        px[ex + dx, 81] = (196, 184, 166, 255)
    for y in range(84, 94):
        for x in range(box_x0, box_x1 + 1):
            if y == 84:
                px[x, y] = stone_hi
            elif 86 <= y <= 90 and box_x0 + 4 <= x <= box_x1 - 4:
                px[x, y] = banner_red if y < 90 else (196, 162, 84, 255)
            else:
                px[x, y] = stone_mid if y < 92 else stone_shd

    # --- ARENA PODIUM WALL (rows 94..150) ---
    wall_hi = (206, 188, 158, 255)
    wall_mid = (188, 170, 140, 255)
    wall_alt = (180, 162, 134, 255)
    wall_shd = (158, 140, 114, 255)
    mortar = (138, 120, 96, 255)
    trim_red = (148, 46, 40, 255)
    trim_drk = (108, 32, 28, 255)

    for x in range(W):
        px[x, 94] = (222, 206, 178, 255)
        px[x, 95] = wall_hi
        px[x, 96] = wall_shd
        px[x, 97] = trim_red
        px[x, 98] = trim_drk
        px[x, 99] = mortar
        px[x, 100] = wall_shd

    course_h = 8
    for y in range(101, 150):
        course = (y - 101) // course_h
        cy = (y - 101) % course_h
        offset = 10 if (course % 2 == 1) else 0
        for x in range(W):
            bx = (x + offset) % 20
            block_id = ((x + offset) // 20) + course * 17
            base_c = wall_mid if (block_id % 3 != 0) else wall_alt
            if cy == 0 or bx == 0:
                px[x, y] = mortar
            elif cy == 1 or bx == 1:
                px[x, y] = wall_hi
            elif bx == 19 or cy == course_h - 1:
                px[x, y] = wall_shd
            elif ((x * 13 + y * 7) % 29) == 0:
                px[x, y] = wall_shd
            else:
                px[x, y] = base_c

    # Arched gladiator/beast gates (carceres) with iron bars
    for gx in [52, 160, 268]:
        gw = 14
        gtop = 114
        for y in range(gtop, 150):
            for dx in range(-gw - 2, gw + 3):
                xx = gx + dx
                if not (0 <= xx < W):
                    continue
                if y < gtop + 12:
                    ry = (gtop + 12) - y
                    rad_sq = dx * dx + ry * ry
                    if rad_sq > (gw + 2) * (gw + 2):
                        continue
                    elif rad_sq > (gw - 1) * (gw - 1):
                        px[xx, y] = wall_hi if dx < 0 else wall_shd
                        continue
                else:
                    if abs(dx) >= gw:
                        px[xx, y] = wall_hi if dx < 0 else wall_shd
                        continue
                if (dx % 4 == 0) or (y in (126, 138)):
                    px[xx, y] = (72, 62, 54, 255)
                elif (dx % 4 == 1):
                    px[xx, y] = (54, 46, 40, 255)
                else:
                    px[xx, y] = (86, 74, 62, 255) if y > 134 else (64, 54, 46, 255)

    # Vertical pilasters
    for px_col in [10, 106, 214, 310]:
        for y in range(100, 150):
            for dx in range(-3, 4):
                xx = px_col + dx
                if 0 <= xx < W:
                    if dx == -3 or dx == 3:
                        px[xx, y] = mortar
                    elif dx == -2:
                        px[xx, y] = (216, 200, 170, 255)
                    elif dx == 2:
                        px[xx, y] = wall_shd
                    else:
                        px[xx, y] = wall_hi if (y % 8 != 0) else wall_mid
        for dx in range(-4, 5):
            xx = px_col + dx
            if 0 <= xx < W:
                px[xx, 100] = (224, 208, 180, 255)
                px[xx, 101] = wall_shd
                px[xx, 148] = wall_hi
                px[xx, 149] = wall_shd

    for x in range(W):
        px[x, 149] = mortar

    # --- SAND FLOOR / HARENA (rows 150..180) ---
    sand_hi = (232, 206, 146, 255)
    sand_mid = (218, 188, 128, 255)
    sand_shd = (198, 166, 108, 255)
    sand_drk = (174, 142, 88, 255)
    sand_deep = (148, 118, 72, 255)

    for y in range(150, H):
        if y == 150:
            for x in range(W):
                px[x, y] = sand_drk
        elif y < 158:
            dither_band(y, 151, 158, sand_hi, sand_mid)
        elif y < 168:
            dither_band(y, 158, 168, sand_mid, sand_shd)
        elif y < 176:
            dither_band(y, 168, 176, sand_shd, sand_drk)
        else:
            dither_band(y, 176, 180, sand_drk, sand_deep)

    for _ in range(90):
        sx = rng.randint(0, W - 8)
        sy = rng.randint(152, H - 3)
        slen = rng.randint(3, 10)
        scol = sand_hi if sy < 162 and rng.random() < 0.5 else sand_shd
        if sy > 170:
            scol = sand_deep
        for dx in range(slen):
            if sx + dx < W:
                px[sx + dx, sy] = scol

    for _ in range(70):
        gx = rng.randint(1, W - 2)
        gy = rng.randint(152, H - 2)
        px[gx, gy] = sand_drk if gy < 168 else sand_deep

    out_path = os.path.join(OUT_DIR, "arena.png")
    img.save(out_path)
    print(f"Saved {out_path} ({W}x{H})")
    return img


# =============================================================================
# 2. MURMILLO PIXEL-ART SPRITESHEET (13 poses x 64x64)
# =============================================================================
PAL = {
    "OUT":      (30, 20, 16, 255),
    "SKIN_HI":  (242, 198, 158, 255),
    "SKIN_MID": (218, 166, 124, 255),
    "SKIN_SHD": (176, 124, 86, 255),
    "SKIN_DRK": (132, 86, 56, 255),
    "MTL_HI":   (236, 238, 244, 255),
    "MTL_MID":  (182, 186, 196, 255),
    "MTL_SHD":  (124, 128, 142, 255),
    "MTL_DRK":  (70, 74, 86, 255),
    "BRZ_HI":   (242, 208, 118, 255),
    "BRZ_MID":  (198, 154, 68, 255),
    "BRZ_SHD":  (138, 100, 38, 255),
    "LTH_HI":   (154, 108, 70, 255),
    "LTH_MID":  (114, 76, 46, 255),
    "LTH_DRK":  (76, 48, 28, 255),
    "WOOD_HI":  (162, 118, 72, 255),
    "WOOD_DRK": (98, 66, 38, 255),
    "TEAM_HI":  (228, 72, 62, 255),
    "TEAM_MID": (194, 42, 36, 255),
    "TEAM_SHD": (142, 26, 24, 255),
    "TEAM_DRK": (92, 16, 18, 255),
}

POSES = [
    "idle",          # 0
    "step_fwd",      # 1
    "step_back",     # 2
    "high_windup",   # 3
    "high_strike",   # 4
    "low_windup",    # 5
    "low_strike",    # 6
    "block_high",    # 7
    "block_low",     # 8
    "charge",        # 9
    "roll",          # 10
    "hurt",          # 11
    "dead",          # 12
]


class PixelCanvas:
    def __init__(self, w=64, h=64):
        self.w = w
        self.h = h
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.px = self.img.load()

    def dot(self, x, y, col):
        xi, yi = int(round(x)), int(round(y))
        if 0 <= xi < self.w and 0 <= yi < self.h:
            self.px[xi, yi] = PAL[col] if isinstance(col, str) else col

    def rect(self, x, y, w, h, col):
        for yy in range(int(round(y)), int(round(y + h))):
            for xx in range(int(round(x)), int(round(x + w))):
                self.dot(xx, yy, col)

    def circle(self, cx, cy, r, col):
        r2 = r * r
        for yy in range(int(math.floor(cy - r)), int(math.ceil(cy + r)) + 1):
            for xx in range(int(math.floor(cx - r)), int(math.ceil(cx + r)) + 1):
                if (xx - cx) ** 2 + (yy - cy) ** 2 <= r2:
                    self.dot(xx, yy, col)

    def line(self, x0, y0, x1, y1, col, thickness=1):
        steps = max(1, int(math.ceil(math.hypot(x1 - x0, y1 - y0) * 2)))
        for i in range(steps + 1):
            t = i / float(steps)
            x = x0 + (x1 - x0) * t
            y = y0 + (y1 - y0) * t
            if thickness <= 1:
                self.dot(x, y, col)
            else:
                self.circle(x, y, (thickness - 1) * 0.5, col)

    def limb(self, x0, y0, x1, y1, thickness, col_hi, col_mid, col_shd):
        steps = max(1, int(math.ceil(math.hypot(x1 - x0, y1 - y0) * 2)))
        dx, dy = x1 - x0, y1 - y0
        r = thickness * 0.5
        for i in range(steps + 1):
            t = i / float(steps)
            cx = x0 + dx * t
            cy = y0 + dy * t
            for oy in range(-int(math.ceil(r)), int(math.ceil(r)) + 1):
                for ox in range(-int(math.ceil(r)), int(math.ceil(r)) + 1):
                    if ox * ox + oy * oy <= r * r:
                        proj = ox * 0.5 - oy * 0.85
                        if proj > r * 0.35:
                            c = col_hi
                        elif proj < -r * 0.3:
                            c = col_shd
                        else:
                            c = col_mid
                        self.dot(cx + ox, cy + oy, c)

    def add_outline(self, col="OUT"):
        out_c = PAL[col]
        to_mark = []
        for y in range(self.h):
            for x in range(self.w):
                if self.px[x, y][3] == 0:
                    for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                        if 0 <= nx < self.w and 0 <= ny < self.h and self.px[nx, ny][3] > 0:
                            to_mark.append((x, y))
                            break
        for x, y in to_mark:
            self.px[x, y] = out_c


def draw_helmet(c: PixelCanvas, hx, hy):
    """
    Iconic Roman Murmillo galea helmet:
    - Tall, smooth sweeping dorsal crest (like a Roman horsehair/fish fin plume)
      curving smoothly from the brow up and back down the neck guard.
    - Broad angled brim, domed steel bowl, perforated visor grille.
    """
    # Sweeping dorsal crest (tall arc over crown, cascading down the back)
    crest_profile = [
        # (dx, top_dy, bot_dy)
        (3, -7, -5),
        (2, -8, -5),
        (1, -9, -5),
        (0, -9, -5),
        (-1, -9, -5),
        (-2, -9, -5),
        (-3, -8, -5),
        (-4, -8, -4),
        (-5, -7, -3),
        (-6, -6, -1),
        (-7, -4, 1),
        (-8, -2, 2),
    ]
    for dx, top_dy, bot_dy in crest_profile:
        for dy in range(top_dy, bot_dy + 1):
            if dy == top_dy:
                col = "TEAM_HI"
            elif dy == bot_dy:
                col = "TEAM_DRK"
            elif dy >= bot_dy - 1:
                col = "TEAM_SHD"
            else:
                col = "TEAM_MID"
            c.dot(hx + dx, hy + dy, col)

    # Bronze crest-box mount on top of helmet dome
    c.line(hx - 4, hy - 5, hx + 3, hy - 5, "BRZ_HI", 1)
    c.line(hx - 4, hy - 4, hx + 3, hy - 4, "BRZ_SHD", 1)

    # Domed steel bowl
    for dy in range(-4, 4):
        for dx in range(-5, 6):
            if dx * dx * 0.8 + dy * dy <= 21:
                if dy <= -2 and dx >= -1:
                    col = "MTL_HI"
                elif dx <= -3 or dy >= 2:
                    col = "MTL_SHD"
                else:
                    col = "MTL_MID"
                c.dot(hx + dx, hy + dy, col)

    # Broad angled murmillo brim + back neck guard
    c.line(hx - 7, hy + 3, hx + 6, hy + 3, "MTL_SHD", 1)
    c.line(hx - 6, hy + 2, hx + 6, hy + 2, "MTL_HI", 1)
    c.dot(hx - 7, hy + 4, "MTL_DRK")
    c.dot(hx - 6, hy + 4, "MTL_SHD")

    # Perforated visor faceplate (facing right)
    for dy in range(-2, 3):
        for dx in range(1, 6):
            if dy in (-1, 1) and dx in (2, 4):
                c.dot(hx + dx, hy + dy, "MTL_DRK")
            elif dx == 5:
                c.dot(hx + dx, hy + dy, "MTL_HI")
            else:
                c.dot(hx + dx, hy + dy, "MTL_SHD")
    # Bronze brow band
    c.line(hx - 3, hy - 2, hx + 5, hy - 2, "BRZ_MID", 1)


def draw_scutum(c: PixelCanvas, sx, sy, w=8, h=22, angled=0):
    """Large curved Roman rectangular scutum shield with bronze rim, team face, gold trim, umbo boss."""
    for dy in range(h):
        ox = int(round(angled * (dy - h * 0.5) / float(h)))
        for dx in range(w):
            xx = sx + dx + ox
            yy = sy + dy
            if (dy == 0 or dy == h - 1) and (dx == 0 or dx == w - 1):
                continue
            if dy == 0 or dy == h - 1 or dx == 0 or dx == w - 1:
                c.dot(xx, yy, "BRZ_HI" if (dx == w - 1 or dy == 0) else "BRZ_SHD")
            else:
                if dx == w - 2:
                    col = "TEAM_HI"
                elif dx == 1:
                    col = "TEAM_DRK"
                elif dx == 2:
                    col = "TEAM_SHD"
                else:
                    col = "TEAM_MID"
                mid_y = h // 2
                if abs(dy - mid_y) in (4, 5) and 2 <= dx <= w - 3:
                    col = "BRZ_HI" if dx >= w - 3 else "BRZ_MID"
                c.dot(xx, yy, col)

    # Central protruding bronze shield boss (umbo)
    by = sy + h // 2
    bx = sx + w - 2
    for dy in (-2, -1, 0, 1, 2):
        for dx in (-1, 0, 1, 2):
            if abs(dx) == 2 and abs(dy) == 2:
                continue
            if dx >= 1 and dy <= 0:
                c.dot(bx + dx, by + dy, "BRZ_HI")
            elif dx == -1 or dy == 2:
                c.dot(bx + dx, by + dy, "BRZ_SHD")
            else:
                c.dot(bx + dx, by + dy, "BRZ_MID")


def draw_gladius(c: PixelCanvas, hx, hy, angle_rad, length=14):
    """Roman short sword (gladius) with bronze pommel, crossguard, and gleaming steel blade."""
    dx = math.cos(angle_rad)
    dy = math.sin(angle_rad)
    px_n, py_n = -dy, dx

    c.dot(hx - dx * 2, hy - dy * 2, "BRZ_HI")
    c.dot(hx - dx * 1, hy - dy * 1, "WOOD_DRK")
    c.dot(hx, hy, "WOOD_HI")

    for s in (-2, -1, 0, 1, 2):
        c.dot(hx + dx * 1 + px_n * s, hy + dy * 1 + py_n * s, "BRZ_HI" if s == 0 else "BRZ_MID")

    for i in range(2, length + 1):
        bx = hx + dx * i
        by = hy + dy * i
        c.dot(bx, by, "MTL_HI" if i > length - 4 else "MTL_MID")
        if i < length - 2:
            c.dot(bx + px_n * 0.9, by + py_n * 0.9, "MTL_HI")
            c.dot(bx - px_n * 0.9, by - py_n * 0.9, "MTL_SHD")


def draw_gladiator_pose(pose_name: str) -> Image.Image:
    c = PixelCanvas(64, 64)

    if pose_name == "dead":
        # Knocked out flat on the sand
        draw_scutum(c, 15, 47, w=17, h=9, angled=0)
        c.limb(9, 56, 22, 57, 4, "SKIN_MID", "SKIN_SHD", "SKIN_DRK")
        c.limb(13, 57, 25, 58, 4, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
        c.line(12, 57, 19, 58, "MTL_MID", 3)
        c.dot(10, 57, "LTH_MID")
        c.rect(24, 53, 7, 6, "TEAM_MID")
        c.rect(24, 53, 7, 2, "TEAM_HI")
        c.rect(30, 53, 2, 6, "LTH_MID")
        c.rect(32, 53, 10, 6, "SKIN_MID")
        c.rect(32, 53, 10, 2, "SKIN_HI")
        c.rect(32, 57, 10, 2, "SKIN_SHD")
        c.limb(38, 56, 46, 58, 3, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
        draw_gladius(c, 47, 58, 0.05, length=11)
        draw_helmet(c, 47, 53)
        c.add_outline()
        return c.img

    if pose_name == "roll":
        # Compact acrobatic Prince of Persia forward tumble roll
        c.circle(30, 49, 9, "SKIN_SHD")
        c.circle(31, 48, 8, "SKIN_MID")
        c.circle(27, 48, 6, "TEAM_MID")
        c.circle(26, 46, 4, "TEAM_HI")
        # Tucked shin greave curling under
        c.limb(21, 53, 29, 58, 4, "MTL_HI", "MTL_MID", "MTL_SHD")
        c.dot(20, 53, "LTH_MID")
        # Helmet tucked neatly into chest/shoulder
        draw_helmet(c, 34, 47)
        # Scutum tucked across the back/side of the roll
        draw_scutum(c, 25, 42, w=7, h=14, angled=4)
        c.add_outline()
        return c.img

    # --- STANDING / COMBAT POSES ---
    lean_x = 0
    crouch_y = 0
    back_foot = (22, 59)
    front_foot = (38, 59)
    shield_pos = (33, 23)  # raised ready shield (Wim's raised guard!)
    shield_h = 20
    shield_w = 8
    shield_ang = 0
    shield_in_front = False
    # Hold sword clearly angled forward-up from behind/beside shield so BOTH blade & shield read!
    hand_pos = (39, 31)
    sword_ang = -0.82
    head_off = (0, 0)

    if pose_name == "idle":
        pass
    elif pose_name == "step_fwd":
        lean_x = 2
        front_foot = (43, 58)
        back_foot = (24, 59)
        shield_pos = (35, 23)
        hand_pos = (41, 31)
        sword_ang = -0.75
    elif pose_name == "step_back":
        lean_x = -2
        back_foot = (17, 58)
        front_foot = (35, 59)
        shield_pos = (32, 23)
        hand_pos = (37, 32)
        sword_ang = -0.95
    elif pose_name == "high_windup":
        lean_x = -3
        back_foot = (20, 59)
        front_foot = (37, 59)
        shield_pos = (33, 24)
        hand_pos = (22, 22)
        sword_ang = -2.20   # sword cocked high & back behind helmet!
        head_off = (-1, 0)
    elif pose_name == "high_strike":
        lean_x = 4
        crouch_y = 1
        back_foot = (20, 59)
        front_foot = (42, 59)
        shield_pos = (29, 25)
        hand_pos = (43, 29)
        sword_ang = -0.06   # full horizontal high slash forward!
        head_off = (2, 0)
    elif pose_name == "low_windup":
        lean_x = -2
        crouch_y = 4
        back_foot = (20, 59)
        front_foot = (38, 59)
        shield_pos = (33, 26)
        hand_pos = (21, 39)
        sword_ang = 2.75    # sword drawn low & back!
    elif pose_name == "low_strike":
        lean_x = 4
        crouch_y = 5
        back_foot = (19, 59)
        front_foot = (43, 59)
        shield_pos = (29, 28)
        hand_pos = (44, 44)
        sword_ang = 0.28    # low forward slash!
        head_off = (2, 1)
    elif pose_name == "block_high":
        lean_x = 1
        back_foot = (21, 59)
        front_foot = (38, 59)
        shield_pos = (36, 19)  # shield thrust HIGH and forward!
        shield_h = 24
        shield_w = 9
        shield_in_front = True
        hand_pos = (32, 31)
        sword_ang = -1.35
    elif pose_name == "block_low":
        lean_x = 1
        crouch_y = 5
        back_foot = (21, 59)
        front_foot = (38, 59)
        shield_pos = (36, 35)  # shield thrust LOW covering knees & shins!
        shield_h = 24
        shield_w = 9
        shield_in_front = True
        hand_pos = (34, 43)
        sword_ang = 0.22
    elif pose_name == "charge":
        lean_x = 5
        crouch_y = 3
        back_foot = (16, 58)
        front_foot = (41, 59)
        shield_pos = (39, 22)  # huge shield rammed far forward!
        shield_h = 25
        shield_w = 9
        shield_ang = 2
        shield_in_front = True
        hand_pos = (32, 39)
        sword_ang = 0.45
        head_off = (3, 2)
    elif pose_name == "hurt":
        lean_x = -4
        crouch_y = 1
        back_foot = (21, 59)
        front_foot = (37, 59)
        shield_pos = (26, 26)
        shield_ang = -2
        hand_pos = (24, 34)
        sword_ang = -2.35
        head_off = (-3, 1)

    hip_x = 30 + lean_x // 2
    hip_y = 43 + crouch_y
    shldr_x = 30 + lean_x
    shldr_y = 28 + crouch_y

    # --- 1. BACK LEG ---
    bk_x = (hip_x - 2 + back_foot[0]) * 0.5 - 2
    bk_y = (hip_y + back_foot[1]) * 0.5
    c.limb(hip_x - 2, hip_y, bk_x, bk_y, 5, "SKIN_MID", "SKIN_SHD", "SKIN_DRK")
    c.limb(bk_x, bk_y, back_foot[0], back_foot[1] - 1, 4, "SKIN_MID", "SKIN_SHD", "SKIN_DRK")
    c.line(back_foot[0] - 2, back_foot[1], back_foot[0] + 2, back_foot[1], "LTH_DRK", 2)

    # --- 2. FRONT LEG + BRONZE/STEEL GREAVE ---
    fk_x = (hip_x + 2 + front_foot[0]) * 0.5 + 3
    fk_y = (hip_y + front_foot[1]) * 0.5
    c.limb(hip_x + 2, hip_y, fk_x, fk_y, 5, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
    c.limb(fk_x, fk_y, front_foot[0], front_foot[1] - 1, 4, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
    c.limb(fk_x + 0.5, fk_y + 1, front_foot[0] + 0.5, front_foot[1] - 2, 4, "MTL_HI", "MTL_MID", "MTL_SHD")
    c.dot(fk_x + 1, fk_y, "BRZ_HI")
    c.line(front_foot[0] - 1, front_foot[1], front_foot[0] + 3, front_foot[1], "LTH_MID", 2)

    # --- 3. LOINCLOTH (SUBLIGACULUM) & LEATHER BELT (BALTEUS) ---
    for dy in range(0, 7):
        w_half = 5 + (1 if dy >= 3 else 0)
        for dx in range(-w_half, w_half + 1):
            xx = hip_x + dx
            yy = hip_y - 2 + dy
            if dy == 6:
                col = "TEAM_DRK"
            elif dx >= 2:
                col = "TEAM_HI"
            elif dx <= -3:
                col = "TEAM_DRK"
            elif dx <= -1:
                col = "TEAM_SHD"
            else:
                col = "TEAM_MID"
            c.dot(xx, yy, col)
    for dx in range(-5, 6):
        c.dot(hip_x + dx, hip_y - 3, "LTH_HI" if dx >= 1 else "LTH_DRK")
        c.dot(hip_x + dx, hip_y - 2, "LTH_MID")
    c.rect(hip_x + 1, hip_y - 3, 2, 2, "BRZ_HI")

    # --- 4. V-TAPERED ATHLETIC GLADIATOR TORSO ---
    for y in range(shldr_y, hip_y - 3):
        t = (y - shldr_y) / max(1.0, float((hip_y - 3) - shldr_y))
        cx = shldr_x + (hip_x - shldr_x) * t
        # Broad athletic shoulders (half_w=7 at top) tapering to waist (half_w=4.5)
        half_w = int(round(6.8 - t * 2.3))
        for dx in range(-half_w, half_w + 1):
            if dx >= half_w - 2:
                col = "SKIN_HI"
            elif dx <= -half_w + 1:
                col = "SKIN_DRK"
            elif dx <= -half_w + 3:
                col = "SKIN_SHD"
            else:
                col = "SKIN_MID"
            # Pectoral & oblique definition
            if y == shldr_y + 4 and -1 <= dx <= 3:
                col = "SKIN_SHD"
            elif y == shldr_y + 2 and 1 <= dx <= 3:
                col = "SKIN_HI"
            c.dot(cx + dx, y, col)
    # Leather diagonal balteus strap
    c.line(shldr_x - 3, shldr_y, hip_x + 3, hip_y - 3, "LTH_MID", 1)

    # --- 5. SHIELD (behind sword arm unless blocking/charging) ---
    if not shield_in_front:
        draw_scutum(c, shield_pos[0], shield_pos[1] + crouch_y // 2, w=shield_w, h=shield_h, angled=shield_ang)

    # --- 6. MURMILLO HELMET ---
    draw_helmet(c, shldr_x + head_off[0], shldr_y - 6 + head_off[1])

    # --- 7. SWORD ARM (WITH MANICA ARMGUARD) + GLADIUS ---
    elbow_x = (shldr_x + 2 + hand_pos[0]) * 0.5 - 1
    elbow_y = (shldr_y + 2 + hand_pos[1]) * 0.5 + 2
    c.limb(shldr_x + 1, shldr_y + 2, elbow_x, elbow_y, 4, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
    c.limb(elbow_x, elbow_y, hand_pos[0], hand_pos[1], 4, "LTH_HI", "LTH_MID", "LTH_DRK")
    c.circle(hand_pos[0], hand_pos[1], 1.5, "SKIN_HI")
    draw_gladius(c, hand_pos[0], hand_pos[1], sword_ang, length=14)

    # --- 8. SHIELD IN FRONT (for block_high, block_low, charge) ---
    if shield_in_front:
        draw_scutum(c, shield_pos[0], shield_pos[1], w=shield_w, h=shield_h, angled=shield_ang)

    c.add_outline()
    return c.img


def build_murmillo_sheet():
    fw, fh = 64, 64
    sheet = Image.new("RGBA", (fw * len(POSES), fh), (0, 0, 0, 0))
    for i, name in enumerate(POSES):
        frame = draw_gladiator_pose(name)
        sheet.paste(frame, (i * fw, 0))
    out_path = os.path.join(OUT_DIR, "murmillo_sheet.png")
    sheet.save(out_path)
    print(f"Saved {out_path} ({sheet.width}x{sheet.height}, {len(POSES)} poses)")
    return sheet


if __name__ == "__main__":
    build_arena()
    build_murmillo_sheet()

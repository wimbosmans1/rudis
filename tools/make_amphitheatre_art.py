#!/usr/bin/env python3
"""
Sprint 4 (Job 32): Generates crisp retro pixel-art postcard illustrations
(192x108, nearest-neighbour) for the 8 historical Roman amphitheatres in
assets/art/amphitheatres/<id>.png.

Style matches Rudis's Prince-of-Persia / 16-bit travertine-and-bronze palette.
"""
import math
import os
from PIL import Image

OUT_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "assets", "art", "amphitheatres",
)
os.makedirs(OUT_DIR, exist_ok=True)

W, H = 192, 108
INK = (26, 18, 14, 255)
BRONZE_HI = (242, 208, 118, 255)
BRONZE = (196, 150, 66, 255)
BRONZE_DK = (92, 62, 24, 255)


def lerp_c(a, b, t):
    return (
        int(a[0] + (b[0] - a[0]) * t),
        int(a[1] + (b[1] - a[1]) * t),
        int(a[2] + (b[2] - a[2]) * t),
        255,
    )


def shade(c, f):
    return (
        max(0, min(255, int(c[0] * f))),
        max(0, min(255, int(c[1] * f))),
        max(0, min(255, int(c[2] * f))),
        255,
    )


class Card:
    def __init__(self):
        self.img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
        self.px = self.img.load()

    def p(self, x, y, c):
        if 0 <= x < W and 0 <= y < H:
            self.px[x, y] = c

    def rect(self, x0, y0, x1, y1, c):
        for y in range(max(0, y0), min(H, y1 + 1)):
            for x in range(max(0, x0), min(W, x1 + 1)):
                self.px[x, y] = c

    def hline(self, x0, x1, y, c):
        if 0 <= y < H:
            for x in range(max(0, x0), min(W, x1 + 1)):
                self.px[x, y] = c

    def vline(self, x, y0, y1, c):
        if 0 <= x < W:
            for y in range(max(0, y0), min(H, y1 + 1)):
                self.px[x, y] = c

    def sky_gradient(self, top, mid, bot, horizon_y=64):
        for y in range(horizon_y):
            t = y / max(1, horizon_y - 1)
            c = lerp_c(top, mid, t * 2.0) if t < 0.5 else lerp_c(mid, bot, (t - 0.5) * 2.0)
            # Subtle 2x2 Bayer-style dither band
            for x in range(W):
                self.px[x, y] = c

    def ground(self, horizon_y, col_a, col_b):
        for y in range(horizon_y, H):
            t = (y - horizon_y) / max(1, H - horizon_y - 1)
            c = lerp_c(col_a, col_b, t)
            for x in range(W):
                # subtle pixel texture
                if ((x * 7 + y * 13) % 19) == 0:
                    self.px[x, y] = shade(c, 0.90)
                elif ((x * 11 + y * 5) % 23) == 0:
                    self.px[x, y] = shade(c, 1.07)
                else:
                    self.px[x, y] = c

    def sun(self, cx, cy, r, col_core, col_glow):
        for y in range(cy - r - 4, cy + r + 5):
            for x in range(cx - r - 4, cx + r + 5):
                d = math.hypot(x - cx, y - cy)
                if d <= r:
                    self.p(x, y, col_core)
                elif d <= r + 3 and (x + y) % 2 == 0:
                    self.p(x, y, col_glow)

    def hill_range(self, horizon_y, col, amp=10, freq=0.045, phase=0.0):
        for x in range(W):
            h = int(amp * (0.5 + 0.5 * math.sin(x * freq + phase) * math.cos(x * freq * 0.43 + 1.1)))
            for y in range(horizon_y - h, horizon_y):
                self.p(x, y, col)

    def cypress(self, x, base_y, h, col_dk, col_hi):
        for dy in range(h):
            w = max(1, int(3.0 * math.sin(math.pi * (dy / max(1, h - 1)))))
            y = base_y - dy
            for dx in range(-w, w + 1):
                self.p(x + dx, y, col_hi if dx < 0 else col_dk)
        self.vline(x, base_y, base_y + 2, (74, 48, 28, 255))

    def palm(self, x, base_y, h, trunk_c, leaf_c):
        for dy in range(h):
            ox = int(math.sin(dy * 0.18) * 1.5)
            self.p(x + ox, base_y - dy, trunk_c)
            self.p(x + ox + 1, base_y - dy, shade(trunk_c, 0.8))
        tx, ty = x + int(math.sin(h * 0.18) * 1.5), base_y - h
        for dx, dy in [(-6, 1), (-5, 0), (-4, -1), (-3, -1), (-2, 0),
                       (2, 0), (3, -1), (4, -1), (5, 0), (6, 1),
                       (-4, -3), (-3, -2), (-1, -2), (1, -2), (3, -2), (4, -3), (0, -3)]:
            self.p(tx + dx, ty + dy, leaf_c)

    def draw_amphitheatre(
        self,
        cx,
        base_y,
        rx,
        tiers,
        tier_h,
        stone_hi,
        stone,
        stone_sh,
        arch_dark,
        banner_c,
        broken_right=False,
        attic=False,
        velarium=False,
        earth_mound=False,
    ):
        total_h = tiers * tier_h + (8 if attic else 0)
        # Drop shadow on ground
        for x in range(cx - rx - 6, cx + rx + 8):
            dist = abs(x - cx) / max(1, rx + 6)
            if dist <= 1.0:
                sh_h = int(4 * (1.0 - dist * dist)) + 1
                for dy in range(sh_h):
                    self.p(x, base_y + dy, (42, 30, 22, 255))

        # Optional earthen bank base (Pompeii)
        if earth_mound:
            for y in range(base_y - 12, base_y):
                spread = int((y - (base_y - 12)) * 1.2)
                self.hline(cx - rx - spread, cx + rx + spread, y, (112, 102, 66, 255))

        # Curved elliptical outer wall
        for x in range(cx - rx, cx + rx + 1):
            nx = (x - cx) / max(1.0, float(rx))
            if abs(nx) > 1.0:
                continue
            curve = int(round(6.0 * (1.0 - nx * nx)))
            y_bot = base_y + curve - 4
            # Optional iconic broken wing (Colosseum / Verona)
            local_tiers = tiers
            has_attic = attic
            if broken_right and nx > 0.35:
                local_tiers = max(1, tiers - 1)
                has_attic = False
            local_h = local_tiers * tier_h + (7 if has_attic else 0)
            y_top = y_bot - local_h

            # Lighting across the curved facade (left lit, right shaded)
            if nx < -0.25:
                col = stone_hi
            elif nx < 0.35:
                col = stone
            else:
                col = stone_sh

            self.vline(x, y_top, y_bot, col)
            self.p(x, y_top, INK)
            self.p(x, y_bot, INK)
            # Horizontal cornice bands between tiers
            for t in range(1, local_tiers + 1):
                cy = y_bot - t * tier_h
                self.p(x, cy, stone_hi if nx < 0.2 else stone_sh)
                self.p(x, cy + 1, INK if (x % 2 == 0) else shade(col, 0.72))

            # Subtle stone joints
            if (x % 9 == 0) and (y_top + 3 < y_bot):
                for jy in range(y_top + 3, y_bot - 2, 6):
                    self.p(x, jy, shade(col, 0.80))

        # Arched arcades across each tier (foreshortened near edges!)
        num_arches = max(9, rx // 5)
        for t in range(tiers):
            for i in range(num_arches):
                ang = -math.pi * 0.44 + (math.pi * 0.88) * (i + 0.5) / num_arches
                nx = math.sin(ang)
                if broken_right and nx > 0.35 and t >= tiers - 1:
                    continue
                ax = int(cx + nx * (rx - 4))
                aw = max(1, int(round(3.2 * math.cos(ang))))
                curve = int(round(6.0 * (1.0 - nx * nx)))
                y_bot = base_y + curve - 4 - t * tier_h - 1
                ah = tier_h - 4
                y_top = y_bot - ah
                # Draw arch opening
                for dy in range(ah + 1):
                    yy = y_bot - dy
                    if dy >= ah - 1:
                        hw = max(0, aw - 1)
                    else:
                        hw = aw
                    for dx in range(-hw, hw + 1):
                        self.p(ax + dx, yy, arch_dark)
                # Arch keystone highlight
                self.p(ax, y_top - 1, stone_hi)

        # Attic windows + velarium masts
        if attic:
            for i in range(num_arches):
                ang = -math.pi * 0.40 + (math.pi * 0.80) * (i + 0.5) / num_arches
                nx = math.sin(ang)
                if broken_right and nx > 0.35:
                    continue
                ax = int(cx + nx * (rx - 5))
                curve = int(round(6.0 * (1.0 - nx * nx)))
                y_attic = base_y + curve - 4 - tiers * tier_h - 4
                if i % 2 == 0:
                    self.rect(ax - 1, y_attic, ax, y_attic + 2, arch_dark)
                if velarium and i % 2 == 1:
                    self.vline(ax, y_attic - 6, y_attic - 1, (108, 76, 44, 255))
                    # Small swaying velarium pennant
                    self.hline(ax + 1, ax + 3, y_attic - 5, banner_c)
                    self.hline(ax + 1, ax + 2, y_attic - 4, shade(banner_c, 0.82))

        # Banners at main entrance
        self.rect(cx - 2, base_y - 6, cx + 2, base_y + 1, arch_dark)
        self.vline(cx - 5, base_y - 10, base_y, banner_c)
        self.vline(cx + 5, base_y - 10, base_y, banner_c)

    def frame(self):
        # Crisp 2px bronze/ink postcard border
        self.hline(0, W - 1, 0, INK)
        self.hline(0, W - 1, H - 1, INK)
        self.vline(0, 0, H - 1, INK)
        self.vline(W - 1, 0, H - 1, INK)
        self.hline(1, W - 2, 1, BRONZE_HI)
        self.vline(1, 1, H - 2, BRONZE)
        self.hline(1, W - 2, H - 2, BRONZE_DK)
        self.vline(W - 2, 1, H - 2, BRONZE_DK)
        self.hline(2, W - 3, 2, INK)
        self.hline(2, W - 3, H - 3, INK)
        self.vline(2, 2, H - 3, INK)
        self.vline(W - 3, 2, H - 3, INK)

    def save(self, name):
        self.frame()
        path = os.path.join(OUT_DIR, name)
        self.img.save(path)
        print("wrote", name, self.img.size)


def make_pompeii():
    c = Card()
    c.sky_gradient((76, 126, 178, 255), (156, 186, 206, 255), (226, 204, 166, 255), 68)
    c.sun(36, 24, 6, (255, 244, 198, 255), (242, 214, 152, 255))
    # Mount Vesuvius silhouette with gentle volcanic smoke plume
    for x in range(86, 188):
        dist = abs(x - 142)
        mh = max(0, 46 - int(dist * 0.85))
        if dist < 9:
            mh -= (9 - dist) // 2  # crater dip
        for y in range(68 - mh, 68):
            col = (94, 84, 98, 255) if x < 142 else (72, 64, 78, 255)
            c.p(x, y, col)
    # Smoke wisps drifting right
    for i in range(26):
        sx = 142 + i
        sy = 24 - int(i * 0.45) + int(math.sin(i * 0.4) * 1.5)
        for dy in range(-2 - i // 8, 2):
            if (sx + sy + dy) % 2 == 0:
                c.p(sx, sy + dy, (216, 212, 214, 255))
    c.ground(68, (152, 134, 92, 255), (112, 92, 62, 255))
    c.cypress(18, 74, 16, (44, 76, 42, 255), (68, 106, 56, 255))
    c.cypress(26, 76, 13, (44, 76, 42, 255), (68, 106, 56, 255))
    # Pompeii: lower 2-tier wall on earthen mound with exterior stairs
    c.draw_amphitheatre(
        96, 80, 62, tiers=2, tier_h=12,
        stone_hi=(212, 186, 146, 255), stone=(186, 156, 118, 255), stone_sh=(142, 116, 86, 255),
        arch_dark=(52, 36, 28, 255), banner_c=(174, 46, 38, 255),
        attic=False, velarium=False, earth_mound=True,
    )
    # Exterior double staircase silhouette on front-left
    for step in range(10):
        c.hline(42 + step, 56 + step, 78 - step, (206, 178, 138, 255))
    c.save("pompeii.png")


def make_capua():
    c = Card()
    c.sky_gradient((88, 138, 186, 255), (174, 194, 206, 255), (236, 208, 158, 255), 68)
    c.sun(156, 22, 6, (255, 240, 186, 255), (242, 206, 138, 255))
    c.hill_range(68, (112, 120, 96, 255), amp=12, freq=0.035, phase=0.5)
    c.ground(68, (162, 140, 94, 255), (122, 98, 64, 255))
    c.cypress(16, 76, 18, (42, 74, 40, 255), (66, 104, 54, 255))
    c.cypress(174, 77, 16, (42, 74, 40, 255), (66, 104, 54, 255))
    c.draw_amphitheatre(
        96, 82, 68, tiers=3, tier_h=12,
        stone_hi=(222, 202, 164, 255), stone=(194, 172, 134, 255), stone_sh=(148, 128, 96, 255),
        arch_dark=(48, 34, 26, 255), banner_c=(156, 36, 36, 255),
        attic=True, velarium=True,
    )
    c.save("capua.png")


def make_puteoli():
    c = Card()
    c.sky_gradient((64, 132, 198, 255), (138, 190, 224, 255), (218, 228, 226, 255), 64)
    c.sun(32, 20, 6, (255, 248, 214, 255), (242, 226, 170, 255))
    # Coastal bay of Pozzuoli in background
    for y in range(60, 72):
        for x in range(W):
            wcol = (66, 122, 168, 255) if (x + y * 3) % 7 != 0 else (154, 204, 232, 255)
            c.p(x, y, wcol)
    c.ground(72, (194, 176, 134, 255), (154, 134, 96, 255))
    c.draw_amphitheatre(
        96, 82, 64, tiers=3, tier_h=11,
        stone_hi=(232, 222, 200, 255), stone=(204, 192, 168, 255), stone_sh=(156, 144, 124, 255),
        arch_dark=(44, 38, 36, 255), banner_c=(48, 108, 168, 255),
        attic=True, velarium=True,
    )
    c.save("puteoli.png")


def make_colosseum():
    c = Card()
    c.sky_gradient((78, 122, 178, 255), (168, 184, 200, 255), (238, 198, 146, 255), 68)
    c.sun(158, 22, 7, (255, 242, 190, 255), (246, 204, 132, 255))
    c.hill_range(68, (118, 108, 102, 255), amp=8, freq=0.05, phase=1.2)
    c.ground(68, (176, 148, 102, 255), (132, 102, 68, 255))
    # Iconic 4-tier Flavian facade (3 arched tiers + tall attic) with classic broken right wing
    c.draw_amphitheatre(
        96, 84, 72, tiers=3, tier_h=13,
        stone_hi=(226, 206, 168, 255), stone=(198, 176, 138, 255), stone_sh=(148, 128, 98, 255),
        arch_dark=(44, 30, 24, 255), banner_c=(176, 38, 32, 255),
        broken_right=True, attic=True, velarium=True,
    )
    c.save("colosseum.png")


def make_verona():
    c = Card()
    c.sky_gradient((74, 126, 184, 255), (154, 186, 214, 255), (226, 214, 204, 255), 66)
    # Distant Alpine foothills
    c.hill_range(66, (124, 136, 158, 255), amp=18, freq=0.04, phase=2.0)
    c.ground(66, (166, 146, 120, 255), (124, 104, 82, 255))
    c.cypress(20, 74, 15, (42, 72, 46, 255), (66, 102, 64, 255))
    # Pink Verona limestone with outer wing
    c.draw_amphitheatre(
        96, 82, 66, tiers=3, tier_h=12,
        stone_hi=(232, 198, 186, 255), stone=(206, 168, 156, 255), stone_sh=(156, 122, 114, 255),
        arch_dark=(52, 34, 34, 255), banner_c=(154, 42, 58, 255),
        broken_right=True, attic=False, velarium=False,
    )
    c.save("verona.png")


def make_arles():
    c = Card()
    c.sky_gradient((62, 124, 194, 255), (140, 184, 222, 255), (232, 216, 180, 255), 68)
    c.sun(34, 20, 6, (255, 246, 200, 255), (242, 218, 148, 255))
    c.hill_range(68, (128, 138, 116, 255), amp=9, freq=0.04, phase=0.2)
    c.ground(68, (176, 154, 112, 255), (138, 114, 78, 255))
    c.cypress(16, 76, 17, (46, 80, 44, 255), (72, 112, 58, 255))
    c.cypress(172, 75, 16, (46, 80, 44, 255), (72, 112, 58, 255))
    # Provençal 2-tier honey limestone
    c.draw_amphitheatre(
        96, 82, 62, tiers=2, tier_h=14,
        stone_hi=(234, 216, 176, 255), stone=(208, 188, 148, 255), stone_sh=(162, 142, 108, 255),
        arch_dark=(52, 38, 28, 255), banner_c=(186, 68, 36, 255),
        attic=True, velarium=True,
    )
    c.save("arles.png")


def make_nimes():
    c = Card()
    c.sky_gradient((58, 118, 190, 255), (136, 182, 222, 255), (228, 222, 200, 255), 68)
    c.sun(160, 20, 6, (255, 248, 208, 255), (240, 222, 160, 255))
    c.hill_range(68, (124, 134, 120, 255), amp=8, freq=0.05, phase=2.4)
    c.ground(68, (186, 172, 138, 255), (144, 130, 98, 255))
    # Best-preserved pale cream 2-tier facade + attic
    c.draw_amphitheatre(
        96, 82, 61, tiers=2, tier_h=14,
        stone_hi=(238, 230, 212, 255), stone=(212, 202, 182, 255), stone_sh=(164, 154, 138, 255),
        arch_dark=(48, 40, 38, 255), banner_c=(122, 48, 112, 255),
        attic=True, velarium=True,
    )
    c.save("nimes.png")


def make_el_djem():
    c = Card()
    c.sky_gradient((146, 112, 74, 255), (222, 168, 96, 255), (248, 214, 144, 255), 68)
    c.sun(158, 24, 8, (255, 246, 196, 255), (248, 196, 108, 255))
    # Desert dunes
    c.hill_range(68, (208, 164, 98, 255), amp=9, freq=0.03, phase=1.0)
    c.ground(68, (214, 168, 98, 255), (174, 126, 68, 255))
    c.palm(18, 76, 18, (124, 84, 48, 255), (72, 114, 52, 255))
    c.palm(174, 78, 16, (124, 84, 48, 255), (72, 114, 52, 255))
    # Monumental golden sandstone 3-tier facade
    c.draw_amphitheatre(
        96, 84, 66, tiers=3, tier_h=13,
        stone_hi=(242, 204, 132, 255), stone=(214, 172, 102, 255), stone_sh=(164, 124, 68, 255),
        arch_dark=(56, 36, 22, 255), banner_c=(186, 52, 30, 255),
        attic=False, velarium=False,
    )
    c.save("el_djem.png")


if __name__ == "__main__":
    make_pompeii()
    make_capua()
    make_puteoli()
    make_colosseum()
    make_verona()
    make_arles()
    make_nimes()
    make_el_djem()

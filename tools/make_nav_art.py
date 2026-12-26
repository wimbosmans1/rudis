#!/usr/bin/env python3
"""
Generates the retro Roman pixel-art navigation UI for Rudis (Job 24):
  assets/art/ui/rudis_banner.png     carved travertine / bronze title plaque with the wooden rudis
  assets/art/ui/icon_free_play.png   crossed gladius and trident
  assets/art/ui/icon_new_career.png  wooden rudis with a laurel leaf
  assets/art/ui/icon_load_career.png Roman wax tablet / scroll
  assets/art/ui/icon_save.png        stylus and wax seal on a tablet
  assets/art/ui/icon_back.png        bronze Roman left arrow
  assets/art/ui/icon_options.png     bronze Roman lyre (Job 27 Options)
  assets/art/ui/icon_options.png     bronze Roman lyre (Job 27 Options)
  assets/art/ui/panel_frame.png      9-slice travertine + bronze panel frame
  assets/art/ui/button_normal.png    9-slice dark-wood / bronze button
  assets/art/ui/button_hover.png
  assets/art/ui/button_pressed.png

Palette follows tools/make_pixel_art.py (Prince of Persia 1989 style arena and
gladiator sheets): warm travertine stone, bronze/gold trim, dark wood outlines.
All art is original and pixel-plotted with Pillow. Re-run:  python3 tools/make_nav_art.py
"""
import os
from PIL import Image

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "art", "ui")
os.makedirs(OUT_DIR, exist_ok=True)

# Palette (RGBA)
T = (0, 0, 0, 0)
INK = (30, 20, 16, 255)
STONE_HI = (206, 188, 158, 255)
STONE = (188, 170, 140, 255)
STONE_MID = (158, 140, 114, 255)
STONE_SH = (138, 120, 96, 255)
STONE_DK = (104, 88, 68, 255)
BRONZE_HI = (242, 208, 118, 255)
BRONZE = (198, 154, 68, 255)
BRONZE_MID = (138, 100, 38, 255)
BRONZE_DK = (86, 60, 22, 255)
WOOD_HI = (214, 168, 104, 255)
WOOD = (176, 124, 68, 255)
WOOD_MID = (132, 88, 44, 255)
WOOD_DK = (78, 50, 24, 255)
DARKWOOD = (62, 40, 26, 255)
DARKWOOD_HI = (92, 62, 38, 255)
DARKWOOD_DK = (38, 24, 16, 255)
IRON_HI = (236, 238, 244, 255)
IRON = (176, 180, 192, 255)
IRON_SH = (124, 128, 142, 255)
IRON_DK = (70, 72, 84, 255)
WAX = (150, 34, 30, 255)
WAX_HI = (206, 70, 58, 255)
WAX_DK = (92, 16, 18, 255)
LAUREL = (96, 132, 58, 255)
LAUREL_HI = (146, 178, 84, 255)
LAUREL_DK = (52, 78, 34, 255)
PARCH = (226, 206, 160, 255)
PARCH_SH = (190, 166, 118, 255)


class Canvas:
    def __init__(self, w, h):
        self.img = Image.new("RGBA", (w, h), T)
        self.px = self.img.load()
        self.w, self.h = w, h

    def p(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[x, y] = c

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.p(x, y, c)

    def hline(self, x0, x1, y, c):
        for x in range(x0, x1 + 1):
            self.p(x, y, c)

    def vline(self, x, y0, y1, c):
        for y in range(y0, y1 + 1):
            self.p(x, y, c)

    def save(self, name):
        self.img.save(os.path.join(OUT_DIR, name))
        print("wrote", name, self.img.size)


def stamp(cv, ox, oy, rows, legend):
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch != "." and ch in legend:
                cv.p(ox + i, oy + j, legend[ch])


def outline(cv, colour=INK):
    """Add a 1px outline around every opaque pixel (into transparent neighbours)."""
    src = cv.img.copy().load()
    for y in range(cv.h):
        for x in range(cv.w):
            if src[x, y][3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < cv.w and 0 <= ny < cv.h and src[nx, ny][3] != 0 and src[nx, ny] != colour:
                    cv.p(x, y, colour)
                    break


# ---------------------------------------------------------------------------
# Wooden rudis, drawn diagonally from lower-left (pommel) to upper-right (tip)
# ---------------------------------------------------------------------------
def draw_rudis(cv, x0, y0, length, legend_extra=None):
    # Each step moves +1 x, -1 y. Blade is 3 px thick perpendicular.
    for i in range(length):
        x, y = x0 + i, y0 - i
        if i < 2:
            # pommel knob
            for dx, dy in ((0, 0), (1, 0), (0, 1), (-1, 0), (0, -1), (1, 1), (-1, -1)):
                cv.p(x + dx, y + dy, WOOD_DK if dx + dy > 0 else WOOD_MID)
        elif i < 6:
            # grip
            cv.p(x, y - 1, WOOD_MID)
            cv.p(x, y, WOOD if i % 2 else WOOD_DK)
            cv.p(x, y + 1, WOOD_DK)
        elif i == 6:
            # guard
            for k in range(-3, 4):
                cv.p(x + k, y + k, BRONZE if abs(k) < 3 else BRONZE_DK)
                cv.p(x + k, y + k - 1, BRONZE_HI if abs(k) < 2 else BRONZE_MID)
        elif i < length - 2:
            cv.p(x, y - 1, WOOD_HI)
            cv.p(x, y, WOOD)
            cv.p(x, y + 1, WOOD_MID)
        else:
            cv.p(x, y - 1, WOOD_HI)
            cv.p(x, y, WOOD)
    tipx, tipy = x0 + length, y0 - length
    cv.p(tipx, tipy, WOOD_HI)
    cv.p(tipx, tipy + 1, WOOD)


def banner():
    W, H = 112, 40
    cv = Canvas(W, H)
    # Outer ink edge, bronze rim, carved travertine face.
    cv.rect(1, 1, W - 2, H - 2, INK)
    cv.rect(2, 2, W - 3, H - 3, BRONZE_DK)
    cv.hline(2, W - 3, 2, BRONZE)
    cv.vline(2, 2, H - 3, BRONZE)
    cv.hline(3, W - 4, H - 3, BRONZE_DK)
    cv.rect(4, 4, W - 5, H - 5, STONE)
    cv.hline(4, W - 5, 4, STONE_HI)
    cv.vline(4, 4, H - 5, STONE_HI)
    cv.hline(4, W - 5, H - 5, STONE_SH)
    cv.vline(W - 5, 4, H - 5, STONE_SH)
    cv.hline(5, W - 6, H - 6, STONE_MID)
    # Stone speckle
    for (x, y) in [(12, 9), (30, 30), (47, 8), (66, 31), (83, 10), (99, 28), (22, 20), (90, 20), (57, 33), (75, 7)]:
        cv.p(x, y, STONE_MID)
    for (x, y) in [(18, 31), (40, 12), (70, 9), (95, 12), (8, 22)]:
        cv.p(x, y, STONE_HI)
    # Corner bronze studs
    for (cx, cy) in [(6, 6), (W - 7, 6), (6, H - 7), (W - 7, H - 7)]:
        cv.rect(cx - 1, cy - 1, cx + 1, cy + 1, BRONZE_MID)
        cv.p(cx, cy, BRONZE_HI)
    # Carved inner groove
    cv.hline(10, W - 11, 7, STONE_SH)
    cv.hline(10, W - 11, H - 8, STONE_HI)
    # The wooden rudis across the plaque, slightly rising to the right.
    y = 27
    x = 16
    # pommel
    cv.rect(x, y - 2, x + 3, y + 2, WOOD_DK)
    cv.rect(x + 1, y - 1, x + 2, y + 1, WOOD_MID)
    # grip with bronze rings
    cv.rect(x + 4, y - 1, x + 15, y + 1, WOOD)
    cv.hline(x + 4, x + 15, y - 1, WOOD_HI)
    cv.hline(x + 4, x + 15, y + 1, WOOD_MID)
    for gx in (x + 6, x + 10, x + 14):
        cv.vline(gx, y - 1, y + 1, WOOD_DK)
    # guard
    cv.rect(x + 16, y - 4, x + 18, y + 4, BRONZE_MID)
    cv.vline(x + 16, y - 4, y + 3, BRONZE)
    cv.p(x + 16, y - 4, BRONZE_HI)
    # blade
    cv.rect(x + 19, y - 2, x + 70, y + 2, WOOD)
    cv.hline(x + 19, x + 70, y - 2, WOOD_HI)
    cv.hline(x + 19, x + 70, y + 2, WOOD_MID)
    cv.hline(x + 19, x + 70, y + 1, WOOD)
    for gx in range(x + 24, x + 68, 9):
        cv.p(gx, y, WOOD_MID)
    # rounded tip
    cv.rect(x + 71, y - 1, x + 73, y + 1, WOOD)
    cv.p(x + 71, y - 1, WOOD_HI)
    cv.p(x + 74, y, WOOD_MID)
    # outline the sword
    sword = cv.img.copy().load()
    pts = []
    for yy in range(H):
        for xx in range(W):
            pass
    # Laurel sprigs at both ends
    def sprig(sx, sy, flip):
        d = -1 if flip else 1
        for k in range(6):
            cv.p(sx + d * k * 2, sy - k, LAUREL_DK)
        for k in range(6):
            lx, ly = sx + d * k * 2, sy - k
            cv.p(lx + d, ly - 2, LAUREL)
            cv.p(lx + d * 2, ly - 2, LAUREL_HI)
            cv.p(lx, ly + 2, LAUREL)
            cv.p(lx + d, ly + 2, LAUREL_HI)
    sprig(9, 30, False)
    sprig(W - 10, 30, True)
    cv.save("rudis_banner.png")


def icon_free_play():
    cv = Canvas(32, 32)
    # Gladius from lower-left to upper-right
    for i in range(20):
        x, y = 6 + i, 25 - i
        cv.p(x, y, IRON_HI)
        cv.p(x + 1, y, IRON)
        cv.p(x, y + 1, IRON_SH)
    cv.p(26, 5, IRON_HI)
    cv.p(27, 4, IRON)
    # gladius guard + grip
    for k in range(-2, 3):
        cv.p(7 + k, 24 + k, BRONZE if k < 2 else BRONZE_MID)
    cv.rect(3, 27, 5, 29, WOOD_MID)
    cv.p(2, 30, BRONZE)
    # Trident from lower-right to upper-left
    for i in range(20):
        x, y = 25 - i, 25 - i
        cv.p(x, y, WOOD_HI)
        cv.p(x, y + 1, WOOD_MID)
    # trident head
    hx, hy = 5, 5
    cv.p(hx, hy, IRON)
    for k in range(1, 5):
        cv.p(hx - k + 1, hy - k + 1, IRON_HI)
    cv.p(hx + 1, hy - 4, IRON)
    cv.p(hx - 4, hy + 1, IRON)
    cv.p(7, 3, IRON_SH)
    cv.p(3, 7, IRON_SH)
    cv.p(4, 4, IRON)
    cv.p(2, 2, IRON_HI)
    cv.p(8, 2, IRON_HI)
    cv.p(2, 8, IRON_HI)
    # butt of trident shaft
    cv.p(27, 27, BRONZE)
    cv.p(28, 28, BRONZE_MID)
    outline(cv)
    cv.save("icon_free_play.png")


def icon_new_career():
    cv = Canvas(32, 32)
    draw_rudis(cv, 5, 27, 22)
    # Laurel leaf beside the blade
    leaf = [
        "..........",
        ".......gg.",
        ".....gGGg.",
        "...gGGLGg.",
        "..gGLGGg..",
        ".gGLGg....",
        ".gGg......",
        "dg........",
        "d.........",
    ]
    stamp(cv, 17, 15, leaf, {"g": LAUREL, "G": LAUREL_HI, "L": (186, 208, 110, 255), "d": LAUREL_DK})
    # small second leaf
    leaf2 = [
        ".gg.",
        "gGGg",
        "gGg.",
        "d...",
    ]
    stamp(cv, 12, 8, leaf2, {"g": LAUREL, "G": LAUREL_HI, "d": LAUREL_DK})
    outline(cv)
    cv.save("icon_new_career.png")


def tablet(cv, x0, y0, x1, y1):
    cv.rect(x0, y0, x1, y1, WOOD_DK)
    cv.rect(x0 + 1, y0 + 1, x1 - 1, y1 - 1, WOOD_MID)
    cv.hline(x0 + 1, x1 - 1, y0 + 1, WOOD)
    cv.vline(x0 + 1, y0 + 1, y1 - 1, WOOD)
    # wax face
    cv.rect(x0 + 3, y0 + 3, x1 - 3, y1 - 3, (58, 36, 24, 255))
    cv.rect(x0 + 4, y0 + 4, x1 - 4, y1 - 4, (44, 28, 20, 255))


def icon_load_career():
    cv = Canvas(32, 32)
    # Scroll behind, on the right
    cv.rect(20, 6, 29, 27, PARCH_SH)
    cv.rect(21, 7, 28, 26, PARCH)
    cv.rect(19, 4, 30, 7, PARCH_SH)
    cv.hline(20, 29, 5, PARCH)
    cv.rect(19, 26, 30, 29, PARCH_SH)
    cv.hline(20, 29, 28, PARCH)
    for yy in (11, 14, 17, 20):
        cv.hline(22, 27, yy, STONE_SH)
    # Wax tablet (diptych) in front
    tablet(cv, 2, 5, 21, 28)
    cv.vline(11, 6, 27, WOOD_DK)
    cv.vline(12, 6, 27, WOOD)
    for yy in (10, 13, 16, 19, 22):
        cv.hline(5, 9, yy, PARCH_SH)
        cv.hline(14, 18, yy, PARCH_SH)
    # hinge dots
    cv.p(11, 8, BRONZE)
    cv.p(11, 25, BRONZE)
    outline(cv)
    cv.save("icon_load_career.png")


def icon_save():
    cv = Canvas(32, 32)
    tablet(cv, 3, 4, 24, 29)
    for yy in (9, 12, 15):
        cv.hline(7, 20, yy, PARCH_SH)
    # wax seal with ribbon
    cv.rect(12, 22, 13, 28, WAX_DK)
    cv.rect(15, 22, 16, 28, WAX_DK)
    for dy in range(-4, 5):
        for dx in range(-4, 5):
            if dx * dx + dy * dy <= 16:
                cv.p(14 + dx, 21 + dy, WAX)
    for dy in range(-3, 2):
        for dx in range(-3, 1):
            if dx * dx + dy * dy <= 8:
                cv.p(14 + dx, 21 + dy, WAX_HI)
    cv.p(14, 21, BRONZE_HI)
    cv.p(13, 20, BRONZE)
    # Stylus lying diagonally, bone/bronze
    for i in range(16):
        x, y = 14 + i, 17 - i
        cv.p(x, y, PARCH if i > 2 else IRON)
        cv.p(x + 1, y, PARCH_SH if i > 2 else IRON_SH)
    cv.p(13, 18, IRON_DK)
    cv.p(30, 1, BRONZE_HI)
    outline(cv)
    cv.save("icon_save.png")


def icon_back():
    cv = Canvas(32, 32)
    # Bronze arrow pointing left, with a stepped Roman shaft.
    rows = {
        15: (4, 27),
    }
    # arrow head
    for k in range(9):
        x = 3 + k
        cv.vline(x, 15 - k, 16 + k, BRONZE)
        cv.p(x, 15 - k, BRONZE_HI)
    # shaft
    cv.rect(12, 12, 27, 19, BRONZE)
    cv.hline(12, 27, 12, BRONZE_HI)
    cv.hline(12, 27, 13, BRONZE_HI)
    cv.hline(12, 27, 19, BRONZE_DK)
    cv.hline(12, 27, 18, BRONZE_MID)
    # tail notch
    cv.rect(25, 12, 27, 19, BRONZE_MID)
    cv.vline(27, 12, 19, BRONZE_DK)
    # head highlight edge
    for k in range(9):
        cv.p(3 + k, 15 - k, BRONZE_HI)
    outline(cv)
    cv.save("icon_back.png")


def icon_options():
    """Bronze lyre (kithara): two curved arms, a crossbar and five strings."""
    cv = Canvas(32, 32)
    # sound box at the bottom
    cv.rect(10, 23, 21, 28, BRONZE_MID)
    cv.rect(11, 23, 20, 26, BRONZE)
    cv.hline(11, 20, 23, BRONZE_HI)
    cv.hline(10, 21, 28, BRONZE_DK)
    # curved arms rising from the box and curling outward
    left = [(10, 22), (8, 20), (7, 18), (6, 15), (6, 12), (7, 9), (8, 7), (9, 5), (8, 3)]
    for x, y in left:
        cv.rect(x, y, x + 1, y + 1, BRONZE)
        cv.p(x, y, BRONZE_HI)
        cv.p(x + 1, y + 1, BRONZE_MID)
    for x, y in left:
        mx = 31 - (x + 1)
        cv.rect(mx, y, mx + 1, y + 1, BRONZE)
        cv.p(mx + 1, y, BRONZE_HI)
        cv.p(mx, y + 1, BRONZE_MID)
    # crossbar (yoke)
    cv.rect(7, 6, 24, 8, BRONZE)
    cv.hline(7, 24, 6, BRONZE_HI)
    cv.hline(7, 24, 8, BRONZE_DK)
    cv.p(6, 7, BRONZE_MID)
    cv.p(25, 7, BRONZE_MID)
    # strings
    for x in (11, 13, 15, 17, 19):
        cv.vline(x, 9, 23, PARCH)
        cv.p(x, 9, PARCH_SH)
    outline(cv)
    cv.save("icon_options.png")



def icon_arenas():
    """Miniature Roman amphitheatre facade: two tiers of travertine arches."""
    cv = Canvas(32, 32)
    # Curved stone facade body
    cv.rect(4, 11, 27, 26, STONE)
    cv.hline(5, 26, 10, STONE_HI)
    cv.hline(4, 27, 11, STONE_HI)
    cv.hline(4, 27, 18, BRONZE)
    cv.hline(4, 27, 26, STONE_DK)
    cv.vline(26, 11, 26, STONE_SH)
    cv.vline(27, 11, 26, STONE_DK)
    # Upper & lower arches
    for ax in (7, 13, 19, 24):
        cv.rect(ax, 13, ax + 2, 17, DARKWOOD_DK)
        cv.p(ax + 1, 12, STONE_HI)
        cv.rect(ax, 20, ax + 2, 25, DARKWOOD_DK)
        cv.p(ax + 1, 19, STONE_HI)
    # Velarium masts & crimson pennants
    for mx in (7, 15, 23):
        cv.vline(mx, 6, 9, WOOD_DK)
        cv.hline(mx + 1, mx + 3, 6, WAX_HI)
        cv.hline(mx + 1, mx + 2, 7, WAX)
    outline(cv)
    cv.save("icon_arenas.png")


def nine_slice_frame(name, face, face_hi, face_lo, rim, rim_hi, rim_lo, size=48, inner=10):
    cv = Canvas(size, size)
    s = size - 1
    cv.rect(0, 0, s, s, INK)
    cv.rect(1, 1, s - 1, s - 1, rim_lo)
    cv.hline(1, s - 1, 1, rim)
    cv.vline(1, 1, s - 1, rim)
    cv.hline(2, s - 2, 2, rim_hi)
    cv.vline(2, 2, s - 2, rim_hi)
    cv.hline(2, s - 2, s - 2, rim_lo)
    cv.vline(s - 2, 2, s - 2, rim_lo)
    cv.rect(4, 4, s - 4, s - 4, INK)
    cv.rect(5, 5, s - 5, s - 5, face)
    cv.hline(5, s - 5, 5, face_hi)
    cv.vline(5, 5, s - 5, face_hi)
    cv.hline(5, s - 5, s - 5, face_lo)
    cv.vline(s - 5, 5, s - 5, face_lo)
    # corner studs on the rim
    for (cx, cy) in [(2, 2), (s - 2, 2), (2, s - 2), (s - 2, s - 2)]:
        cv.p(cx, cy, BRONZE_HI)
    cv.save(name)


def panel_frame():
    # Travertine outer band, bronze inner line, dark translucent centre drawn by code? Keep centre dark wood.
    cv = Canvas(48, 48)
    s = 47
    cv.rect(0, 0, s, s, INK)
    cv.rect(1, 1, s - 1, s - 1, STONE_SH)
    cv.hline(1, s - 1, 1, STONE_HI)
    cv.vline(1, 1, s - 1, STONE_HI)
    cv.hline(2, s - 2, 2, STONE)
    cv.vline(2, 2, s - 2, STONE)
    cv.hline(1, s - 1, s - 1, STONE_DK)
    cv.vline(s - 1, 1, s - 1, STONE_DK)
    # stone joints
    for x in (12, 24, 36):
        cv.p(x, 2, STONE_SH)
        cv.p(x + 3, s - 2, STONE_MID)
    cv.rect(4, 4, s - 4, s - 4, BRONZE_DK)
    cv.hline(4, s - 4, 4, BRONZE)
    cv.vline(4, 4, s - 4, BRONZE)
    cv.hline(5, s - 5, 5, BRONZE_HI)
    cv.vline(5, 5, s - 5, BRONZE_MID)
    cv.rect(6, 6, s - 6, s - 6, INK)
    cv.rect(7, 7, s - 7, s - 7, (30, 20, 15, 242))
    cv.hline(7, s - 7, 7, (20, 13, 10, 242))
    cv.vline(7, 7, s - 7, (20, 13, 10, 242))
    for (cx, cy) in [(2, 2), (s - 2, 2), (2, s - 2), (s - 2, s - 2)]:
        cv.rect(cx - 1, cy - 1, cx + 1, cy + 1, BRONZE_MID)
        cv.p(cx, cy, BRONZE_HI)
    cv.save("panel_frame.png")


if __name__ == "__main__":
    banner()
    icon_free_play()
    icon_new_career()
    icon_load_career()
    icon_save()
    icon_back()
    icon_options()
    icon_arenas()
    panel_frame()
    nine_slice_frame("button_normal.png", DARKWOOD, DARKWOOD_HI, DARKWOOD_DK, BRONZE, BRONZE_HI, BRONZE_DK, 32, 8)
    nine_slice_frame("button_hover.png", (84, 54, 32, 255), (116, 80, 46, 255), DARKWOOD, BRONZE_HI, (255, 232, 160, 255), BRONZE_MID, 32, 8)
    nine_slice_frame("button_pressed.png", (40, 25, 16, 255), DARKWOOD_DK, (26, 16, 10, 255), BRONZE_MID, BRONZE, BRONZE_DK, 32, 8)

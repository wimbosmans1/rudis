#!/usr/bin/env python3
"""
Generates the other five gladiator types in the same original retro pixel-art
style (Prince of Persia 1989 inspired) as the approved murmillo sheet made by
tools/make_pixel_art.py. That generator and the murmillo/arena art are reused
unchanged; this script only adds:

  assets/art/retiarius_sheet.png
  assets/art/secutor_sheet.png
  assets/art/thraex_sheet.png
  assets/art/hoplomachus_sheet.png
  assets/art/provocator_sheet.png

Each sheet is 14 frames of 96x80 (displayed at 4x). Frames 0..12 are the same
poses as the murmillo sheet; frame 13 is the type's own signature pose
(net throw, shield rush, curved cut, spear thrust, shield bash).

Frame layout: the body is drawn in the murmillo's own 64x64 coordinates and
placed 16 px from the left and 16 px from the top, so the feet anchor is (46, 76).
The extra width leaves room for the long trident and spear.

Team colours use the same four key tones as the murmillo sheet, so the game
recolours them the same way for the red player and the blue opponent.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_pixel_art as m  # noqa: E402  (palette, PixelCanvas, helmet, scutum, gladius)

PAL = m.PAL
PAL.update({
    "HAIR_HI": (104, 72, 46, 255),
    "HAIR":    (70, 46, 30, 255),
    "HAIR_DRK": (44, 28, 18, 255),
    "NET":     (226, 214, 176, 255),
    "NET_SHD": (172, 156, 118, 255),
    "ROPE":    (150, 120, 70, 255),
})

OUT_DIR = m.OUT_DIR
FW, FH = 96, 80  # 16 px of headroom so raised tridents and spears are not cut off
OX = 16  # body offset inside the wider frame
OY = 16  # headroom above the murmillo's 64 px frame
ANCHOR = (30 + OX, 60 + OY)

POSES = list(m.POSES) + ["signature"]  # 14 frames

TYPES = ["retiarius", "secutor", "thraex", "hoplomachus", "provocator"]


# ---------------------------------------------------------------------------
# Pose parameters: the same values the murmillo uses for each pose.
# ---------------------------------------------------------------------------
def pose_params(pose):
    p = dict(lean_x=0, crouch_y=0, back_foot=(22, 59), front_foot=(38, 59),
             shield_pos=(33, 23), shield_h=20, shield_w=8, shield_ang=0,
             shield_in_front=False, hand_pos=(39, 31), sword_ang=-0.82,
             head_off=(0, 0))
    if pose == "step_fwd":
        p.update(lean_x=2, front_foot=(43, 58), back_foot=(24, 59),
                 shield_pos=(35, 23), hand_pos=(41, 31), sword_ang=-0.75)
    elif pose == "step_back":
        p.update(lean_x=-2, back_foot=(17, 58), front_foot=(35, 59),
                 shield_pos=(32, 23), hand_pos=(37, 32), sword_ang=-0.95)
    elif pose == "high_windup":
        p.update(lean_x=-3, back_foot=(20, 59), front_foot=(37, 59),
                 shield_pos=(33, 24), hand_pos=(22, 22), sword_ang=-2.20,
                 head_off=(-1, 0))
    elif pose == "high_strike":
        p.update(lean_x=4, crouch_y=1, back_foot=(20, 59), front_foot=(42, 59),
                 shield_pos=(29, 25), hand_pos=(43, 29), sword_ang=-0.06,
                 head_off=(2, 0))
    elif pose == "low_windup":
        p.update(lean_x=-2, crouch_y=4, back_foot=(20, 59), front_foot=(38, 59),
                 shield_pos=(33, 26), hand_pos=(21, 39), sword_ang=2.75)
    elif pose == "low_strike":
        p.update(lean_x=4, crouch_y=5, back_foot=(19, 59), front_foot=(43, 59),
                 shield_pos=(29, 28), hand_pos=(44, 44), sword_ang=0.28,
                 head_off=(2, 1))
    elif pose == "block_high":
        p.update(lean_x=1, back_foot=(21, 59), front_foot=(38, 59),
                 shield_pos=(36, 19), shield_h=24, shield_w=9,
                 shield_in_front=True, hand_pos=(32, 31), sword_ang=-1.35)
    elif pose == "block_low":
        p.update(lean_x=1, crouch_y=5, back_foot=(21, 59), front_foot=(38, 59),
                 shield_pos=(36, 35), shield_h=24, shield_w=9,
                 shield_in_front=True, hand_pos=(34, 43), sword_ang=0.22)
    elif pose == "charge":
        p.update(lean_x=5, crouch_y=3, back_foot=(16, 58), front_foot=(41, 59),
                 shield_pos=(39, 22), shield_h=25, shield_w=9, shield_ang=2,
                 shield_in_front=True, hand_pos=(32, 39), sword_ang=0.45,
                 head_off=(3, 2))
    elif pose == "hurt":
        p.update(lean_x=-4, crouch_y=1, back_foot=(21, 59), front_foot=(37, 59),
                 shield_pos=(26, 26), shield_ang=-2, hand_pos=(24, 34),
                 sword_ang=-2.35, head_off=(-3, 1))
    return p


# ---------------------------------------------------------------------------
# Weapons
# ---------------------------------------------------------------------------
def draw_shaft_weapon(c, hx, hy, ang, back, front, shaft="WOOD_HI", shaft_shd="WOOD_DRK"):
    dx, dy = math.cos(ang), math.sin(ang)
    nx, ny = -dy, dx
    steps = int(back + front)
    for i in range(-int(back), int(front) + 1):
        x = hx + dx * i
        y = hy + dy * i
        c.dot(x, y, shaft)
        if abs(nx) + abs(ny) > 0:
            c.dot(x + nx * 0.9, y + ny * 0.9, shaft_shd)
    return dx, dy, nx, ny


def draw_trident(c, hx, hy, ang, back=12, front=22):
    """Long trident (fuscina): wooden shaft, three steel prongs."""
    dx, dy, nx, ny = draw_shaft_weapon(c, hx, hy, ang, back, front)
    tx, ty = hx + dx * front, hy + dy * front
    # cross bar
    for s in (-2.4, -1.2, 0, 1.2, 2.4):
        c.dot(tx + nx * s, ty + ny * s, "MTL_SHD")
    for s in (-2.4, 0, 2.4):
        for i in range(1, 6):
            c.dot(tx + nx * s + dx * i, ty + ny * s + dy * i,
                  "MTL_HI" if i >= 4 else "MTL_MID")
    # hand grip
    c.dot(hx, hy, "LTH_DRK")


def draw_spear(c, hx, hy, ang, back=9, front=27):
    """Long spear (hasta) with a leaf-shaped steel head."""
    dx, dy, nx, ny = draw_shaft_weapon(c, hx, hy, ang, back, front)
    tx, ty = hx + dx * front, hy + dy * front
    for i in range(0, 7):
        w = 1.4 if 1 <= i <= 4 else 0.6
        c.dot(tx + dx * i, ty + dy * i, "MTL_HI")
        if w > 1:
            c.dot(tx + dx * i + nx * w, ty + dy * i + ny * w, "MTL_MID")
            c.dot(tx + dx * i - nx * w, ty + dy * i - ny * w, "MTL_SHD")
    c.dot(hx, hy, "LTH_DRK")
    # butt spike
    bx, by = hx - dx * back, hy - dy * back
    c.dot(bx - dx, by - dy, "BRZ_MID")


def draw_sica(c, hx, hy, ang, length=12):
    """Short curved sword (sica), bending clearly forward toward the tip."""
    dx, dy = math.cos(ang), math.sin(ang)
    nx, ny = -dy, dx
    c.dot(hx - dx * 2, hy - dy * 2, "BRZ_HI")
    c.dot(hx - dx, hy - dy, "WOOD_DRK")
    for i in range(1, length + 1):
        t = i / float(length)
        bend = 5.5 * t * t * t + 1.0 * t
        x = hx + dx * i + nx * bend
        y = hy + dy * i + ny * bend
        c.dot(x, y, "MTL_HI" if i > length - 3 else "MTL_MID")
        # blade thickness on the outside of the curve
        c.dot(x - nx * 0.9, y - ny * 0.9, "MTL_SHD")
        c.dot(x + nx * 0.9, y + ny * 0.9, "MTL_HI")
    c.dot(hx + nx * 1.5, hy + ny * 1.5, "BRZ_MID")
    c.dot(hx - nx * 1.5, hy - ny * 1.5, "BRZ_MID")


def draw_net_bundle(c, cx, cy, r=5):
    """Folded net held in the left hand: pale rope mesh with weighted edge."""
    for dy in range(-r, r + 2):
        for dx in range(-r, r + 1):
            # slightly pear-shaped bundle
            if (dx / float(r)) ** 2 + (dy / float(r + 1)) ** 2 <= 1.0:
                mesh = ((dx + r) % 3 == 0) or ((dy + r) % 3 == 0)
                c.dot(cx + dx, cy + dy, "NET_SHD" if mesh else "NET")
    # lead weights along the bottom edge
    for dx in (-3, 0, 3):
        c.dot(cx + dx, cy + r + 1, "MTL_SHD")


def draw_bare_head(c, hx, hy):
    """Retiarius: bare head with short dark hair and a simple face in profile."""
    for dy in range(-4, 5):
        for dx in range(-4, 5):
            if dx * dx + dy * dy <= 19:
                col = "SKIN_MID"
                if dx >= 2 and dy <= 0:
                    col = "SKIN_HI"
                elif dx <= -2:
                    col = "SKIN_SHD"
                c.dot(hx + dx, hy + dy, col)
    # hair on top and back
    for dx in range(-4, 4):
        c.dot(hx + dx, hy - 4, "HAIR_HI" if dx > -2 else "HAIR")
        c.dot(hx + dx, hy - 3, "HAIR" if dx < 2 else "HAIR_HI")
    for dy in range(-2, 3):
        c.dot(hx - 4, hy + dy, "HAIR")
        c.dot(hx - 3, hy + dy, "HAIR_DRK" if dy > 0 else "HAIR")
    c.dot(hx - 4, hy + 3, "HAIR_DRK")
    # eye, nose, mouth, chin
    c.dot(hx + 2, hy - 1, "OUT")
    c.dot(hx + 5, hy, "SKIN_HI")
    c.dot(hx + 3, hy + 2, "SKIN_DRK")
    c.dot(hx + 1, hy + 4, "SKIN_SHD")


def _bowl(c, hx, hy, rx=5, top=-4, bot=3):
    for dy in range(top, bot + 1):
        for dx in range(-rx, rx + 1):
            if (dx / float(rx)) ** 2 + ((dy + 0.5) / 4.2) ** 2 <= 1.0:
                if dy <= -2 and dx >= -1:
                    col = "MTL_HI"
                elif dx <= -rx + 2 or dy >= bot - 1:
                    col = "MTL_SHD"
                else:
                    col = "MTL_MID"
                c.dot(hx + dx, hy + dy, col)


def draw_secutor_helmet(c, hx, hy):
    """Smooth, rounded egg-shaped helmet with two small eye holes, no crest."""
    for dy in range(-6, 6):
        for dx in range(-5, 6):
            v = (dy + 0.5) / (6.0 if dy < 0 else 5.5)
            if (dx / 5.2) ** 2 + v * v <= 1.0:
                if dy <= -3 and dx >= -1:
                    col = "MTL_HI"
                elif dx <= -3 or dy >= 4:
                    col = "MTL_SHD"
                else:
                    col = "MTL_MID"
                c.dot(hx + dx, hy + dy, col)
    # smooth front ridge line
    c.line(hx + 4, hy - 3, hx + 5, hy + 3, "MTL_HI", 1)
    # two small round eye holes
    c.dot(hx + 2, hy - 1, "OUT")
    c.dot(hx + 4, hy - 1, "OUT")
    # lower rim
    c.line(hx - 4, hy + 5, hx + 4, hy + 5, "MTL_DRK", 1)


def draw_thraex_helmet(c, hx, hy):
    """Brimmed helmet with a visor grille and a griffin crest: the griffin's
    head and beak point forward, its neck rises from the crown."""
    _bowl(c, hx, hy)
    # broad brim all around
    c.line(hx - 8, hy + 3, hx + 8, hy + 3, "MTL_SHD", 1)
    c.line(hx - 7, hy + 2, hx + 7, hy + 2, "MTL_HI", 1)
    # visor grille
    for dy in (-1, 1):
        for dx in (2, 4, 6):
            c.dot(hx + dx, hy + dy, "MTL_DRK")
    for dy in range(-1, 3):
        c.dot(hx + 7, hy + dy, "MTL_SHD")
    # crest base on the crown
    c.line(hx - 5, hy - 5, hx + 2, hy - 5, "BRZ_MID", 1)
    # griffin neck rising and curving forward
    neck = [(-4, -6), (-4, -7), (-3, -8), (-3, -9), (-2, -10), (-1, -10), (0, -10)]
    for dx, dy in neck:
        c.dot(hx + dx, hy + dy, "TEAM_MID")
        c.dot(hx + dx - 1, hy + dy, "TEAM_SHD")
    # flowing crest feathers trailing back from the neck
    for dx, dy in [(-5, -6), (-6, -5), (-6, -6), (-7, -4), (-5, -7), (-7, -5)]:
        c.dot(hx + dx, hy + dy, "TEAM_HI" if dy < -5 else "TEAM_MID")
    # griffin head, facing forward (+x)
    for dx, dy in [(0, -11), (1, -11), (2, -11), (-1, -11),
                   (0, -12), (1, -12), (2, -12),
                   (1, -13), (2, -13)]:
        c.dot(hx + dx, hy + dy, "TEAM_HI" if dy == -13 or dx == 2 else "TEAM_MID")
    c.dot(hx + 1, hy - 12, "OUT")          # eye
    # beak, hooked
    c.dot(hx + 3, hy - 12, "BRZ_HI")
    c.dot(hx + 4, hy - 12, "BRZ_HI")
    c.dot(hx + 4, hy - 11, "BRZ_MID")
    c.dot(hx + 3, hy - 11, "BRZ_MID")
    # small ear tuft
    c.dot(hx - 1, hy - 13, "TEAM_SHD")


def draw_hoplomachus_helmet(c, hx, hy):
    """Brimmed helmet with cheek guards and a tall plume falling back."""
    _bowl(c, hx, hy)
    c.line(hx - 7, hy + 3, hx + 7, hy + 3, "MTL_SHD", 1)
    c.line(hx - 6, hy + 2, hx + 6, hy + 2, "MTL_HI", 1)
    # cheek guard
    for dy in range(3, 7):
        c.dot(hx + 3, hy + dy, "MTL_MID")
        c.dot(hx + 4, hy + dy, "MTL_SHD")
    c.dot(hx + 1, hy + 1, "OUT")
    # crest holder
    c.line(hx - 3, hy - 5, hx + 2, hy - 5, "BRZ_MID", 1)
    # tall plume: rises above the crown, then sweeps back and down
    plume = [
        (1, -6), (1, -7), (0, -8), (0, -9), (-1, -10), (-2, -11),
        (-3, -11), (-4, -11), (-5, -10), (-6, -9), (-7, -8), (-8, -7),
        (-9, -6), (-9, -5), (-10, -4),
    ]
    for i, (dx, dy) in enumerate(plume):
        c.dot(hx + dx, hy + dy, "TEAM_HI")
        c.dot(hx + dx + 1, hy + dy, "TEAM_MID")
        c.dot(hx + dx, hy + dy + 1, "TEAM_MID" if i < 6 else "TEAM_SHD")
        if i >= 4:
            c.dot(hx + dx + 1, hy + dy + 1, "TEAM_SHD")
        if i >= 9:
            c.dot(hx + dx, hy + dy + 2, "TEAM_DRK")


def draw_provocator_helmet(c, hx, hy):
    """Rounded helmet with a visor, flat top, no crest."""
    _bowl(c, hx, hy, rx=5, top=-4, bot=4)
    c.line(hx - 6, hy + 4, hx + 6, hy + 4, "MTL_SHD", 1)
    # visor with two horizontal slits
    for dy in range(-2, 4):
        for dx in range(1, 6):
            c.dot(hx + dx, hy + dy, "MTL_SHD")
    for dx in range(2, 6):
        c.dot(hx + dx, hy - 1, "MTL_DRK")
        c.dot(hx + dx, hy + 1, "MTL_DRK")
    c.dot(hx + 5, hy + 3, "MTL_HI")


# ---------------------------------------------------------------------------
# Shields and armour
# ---------------------------------------------------------------------------
def draw_small_square_shield(c, sx, sy, w=8, h=9):
    """Thraex parmula: small square shield with bronze rim and boss."""
    for dy in range(h):
        for dx in range(w):
            if dy in (0, h - 1) or dx in (0, w - 1):
                c.dot(sx + dx, sy + dy, "BRZ_HI" if (dx == w - 1 or dy == 0) else "BRZ_SHD")
            else:
                if dx == w - 2:
                    col = "TEAM_HI"
                elif dx == 1:
                    col = "TEAM_SHD"
                else:
                    col = "TEAM_MID"
                c.dot(sx + dx, sy + dy, col)
    c.dot(sx + w // 2, sy + h // 2, "BRZ_HI")
    c.dot(sx + w // 2 + 1, sy + h // 2, "BRZ_MID")


def draw_round_shield(c, cx, cy, r=5):
    """Hoplomachus small round shield."""
    for dy in range(-r - 1, r + 2):
        for dx in range(-r - 1, r + 2):
            d2 = dx * dx + dy * dy
            if d2 <= (r + 0.6) ** 2:
                if d2 >= (r - 0.6) ** 2:
                    c.dot(cx + dx, cy + dy, "BRZ_HI" if dx + dy < 0 else "BRZ_SHD")
                else:
                    if dx >= 2:
                        col = "TEAM_HI"
                    elif dx <= -2:
                        col = "TEAM_SHD"
                    else:
                        col = "TEAM_MID"
                    c.dot(cx + dx, cy + dy, col)
    c.dot(cx, cy, "BRZ_HI")
    c.dot(cx + 1, cy, "BRZ_MID")
    c.dot(cx, cy + 1, "BRZ_SHD")


def draw_breastplate(c, cx, top, w=12, h=8):
    """Provocator chest plate (cardiophylax) with bronze rivets."""
    for dy in range(h):
        for dx in range(w):
            x = cx - w // 2 + dx
            if (dy == 0 or dy == h - 1) and dx in (0, w - 1):
                continue
            if dx in (0, w - 1) or dy in (0, h - 1):
                c.dot(x, top + dy, "MTL_DRK")
            elif dx >= w - 3:
                c.dot(x, top + dy, "MTL_HI")
            elif dx <= 2:
                c.dot(x, top + dy, "MTL_SHD")
            else:
                c.dot(x, top + dy, "MTL_MID")
    for dx, dy in ((2, 2), (w - 3, 2), (2, h - 3), (w - 3, h - 3)):
        c.dot(cx - w // 2 + dx, top + dy, "BRZ_HI")


def draw_galerus(c, sx, sy):
    """Retiarius shoulder guard (galerus): a tall bronze plate on the left
    shoulder that rises beside the head and curls over at the top."""
    # sx, sy = lower-left of the plate
    for dy in range(0, 11):
        w = 5
        for dx in range(w):
            if dy >= 9 and dx >= 3:
                continue  # top curls inward
            if dx == 0:
                col = "BRZ_SHD"
            elif dx >= w - 2:
                col = "BRZ_HI"
            else:
                col = "BRZ_MID"
            if dy in (3, 6):
                col = "BRZ_SHD" if dx < w - 1 else "BRZ_MID"
            c.dot(sx + dx, sy + 10 - dy, col)
    # curled top lip leaning back
    c.dot(sx - 1, sy + 1, "BRZ_HI")
    c.dot(sx - 2, sy + 2, "BRZ_MID")
    c.dot(sx, sy, "BRZ_HI")


def draw_manica_arm(c, kind, sx, sy):
    """Padded arm guard on the left (shield/net) arm, visible at the shoulder."""
    if kind == "retiarius":
        return
    for dy in range(5):
        for dx in range(4):
            c.dot(sx + dx, sy + dy, "LTH_MID" if dy % 2 == 0 else "LTH_HI")


# ---------------------------------------------------------------------------
# Body (legs, loincloth, torso) copied from the approved murmillo drawing.
# ---------------------------------------------------------------------------
def draw_body_standing(c, kind, p):
    lean_x, crouch_y = p["lean_x"], p["crouch_y"]
    back_foot, front_foot = p["back_foot"], p["front_foot"]
    hip_x = 30 + lean_x // 2
    hip_y = 43 + crouch_y
    shldr_x = 30 + lean_x
    shldr_y = 28 + crouch_y

    bk_x = (hip_x - 2 + back_foot[0]) * 0.5 - 2
    bk_y = (hip_y + back_foot[1]) * 0.5
    c.limb(hip_x - 2, hip_y, bk_x, bk_y, 5, "SKIN_MID", "SKIN_SHD", "SKIN_DRK")
    c.limb(bk_x, bk_y, back_foot[0], back_foot[1] - 1, 4, "SKIN_MID", "SKIN_SHD", "SKIN_DRK")
    c.line(back_foot[0] - 2, back_foot[1], back_foot[0] + 2, back_foot[1], "LTH_DRK", 2)

    fk_x = (hip_x + 2 + front_foot[0]) * 0.5 + 3
    fk_y = (hip_y + front_foot[1]) * 0.5
    c.limb(hip_x + 2, hip_y, fk_x, fk_y, 5, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
    c.limb(fk_x, fk_y, front_foot[0], front_foot[1] - 1, 4, "SKIN_HI", "SKIN_MID", "SKIN_SHD")

    if kind in ("secutor", "provocator"):
        # one greave on the front shin
        c.limb(fk_x + 0.5, fk_y + 1, front_foot[0] + 0.5, front_foot[1] - 2, 4, "MTL_HI", "MTL_MID", "MTL_SHD")
        c.dot(fk_x + 1, fk_y, "BRZ_HI")
    elif kind in ("thraex", "hoplomachus"):
        # two long greaves, from above the knee down to the foot
        c.limb(bk_x, bk_y - 2, back_foot[0], back_foot[1] - 2, 4, "MTL_MID", "MTL_SHD", "MTL_DRK")
        c.limb(fk_x - 1, fk_y - 3, front_foot[0] + 0.5, front_foot[1] - 2, 4, "MTL_HI", "MTL_MID", "MTL_SHD")
        c.dot(fk_x, fk_y - 3, "BRZ_HI")
    elif kind == "retiarius":
        # wrapped shin bindings, no metal greave
        for k in (0.35, 0.6):
            x = fk_x + (front_foot[0] - fk_x) * k
            y = fk_y + (front_foot[1] - 1 - fk_y) * k
            c.line(x - 1.5, y, x + 1.5, y + 0.5, "LTH_MID", 1)
    c.line(front_foot[0] - 1, front_foot[1], front_foot[0] + 3, front_foot[1], "LTH_MID", 2)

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

    for y in range(shldr_y, hip_y - 3):
        t = (y - shldr_y) / max(1.0, float((hip_y - 3) - shldr_y))
        cx = shldr_x + (hip_x - shldr_x) * t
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
            if y == shldr_y + 4 and -1 <= dx <= 3:
                col = "SKIN_SHD"
            elif y == shldr_y + 2 and 1 <= dx <= 3:
                col = "SKIN_HI"
            c.dot(cx + dx, y, col)
    if kind != "provocator":
        c.line(shldr_x - 3, shldr_y, hip_x + 3, hip_y - 3, "LTH_MID", 1)
    else:
        draw_breastplate(c, int(round((shldr_x + hip_x) * 0.5)) + 1, shldr_y + 1, w=13, h=9)
    return hip_x, hip_y, shldr_x, shldr_y


# ---------------------------------------------------------------------------
# Equipment placement per type
# ---------------------------------------------------------------------------
def shield_for(kind, p, pose):
    """Returns (draw_fn, x, y) for the type's shield, or None for the retiarius."""
    sx, sy = p["shield_pos"]
    sy += p["crouch_y"] // 2 if not p["shield_in_front"] else 0
    if kind == "secutor":
        return ("scutum", sx, sy, p["shield_w"], p["shield_h"], p["shield_ang"])
    if kind == "provocator":
        return ("scutum", sx, sy - 2, p["shield_w"], p["shield_h"] + 3, p["shield_ang"])
    if kind == "thraex":
        if pose == "block_low":
            return ("square", 36, 44, 8, 9, 0)
        if pose == "block_high":
            return ("square", 36, 20, 8, 9, 0)
        return ("square", sx, sy + 6, 8, 9, 0)
    if kind == "hoplomachus":
        if pose == "block_low":
            return ("round", 40, 48, 5, 0, 0)
        if pose == "block_high":
            return ("round", 40, 25, 5, 0, 0)
        return ("round", sx + 4, sy + 10, 5, 0, 0)
    return None


def draw_shield_item(c, item):
    if item is None:
        return
    kind = item[0]
    if kind == "scutum":
        m.draw_scutum(c, item[1], item[2], w=item[3], h=item[4], angled=item[5])
    elif kind == "square":
        draw_small_square_shield(c, item[1], item[2], item[3], item[4])
    elif kind == "round":
        draw_round_shield(c, item[1], item[2], item[3])


def weapon_hand_angle(kind, p, pose):
    """Weapon hand and angle. Pole weapons are held more level than swords."""
    hand = p["hand_pos"]
    ang = p["sword_ang"]
    if kind in ("retiarius", "hoplomachus"):
        if pose in ("idle", "step_fwd", "step_back"):
            ang = -0.55 if kind == "retiarius" else -0.35
        elif pose == "block_high":
            ang = -1.25
        elif pose == "block_low":
            ang = 0.45
        elif pose == "high_windup":
            # Pulled back along the shaft, tip still pointing forward: a thrust, not a swing.
            hand = (24, 33)
            ang = -0.04
        elif pose == "high_strike":
            hand = (48, 32)
            ang = 0.0
        elif pose == "low_windup":
            hand = (23, 42)
            ang = 0.28
        elif pose == "low_strike":
            hand = (48, 42)
            ang = 0.22
    return hand, ang


def draw_weapon(c, kind, hand, ang, pose):
    hx, hy = hand
    if kind == "retiarius":
        draw_trident(c, hx, hy, ang)
    elif kind == "hoplomachus":
        draw_spear(c, hx, hy, ang)
    elif kind == "thraex":
        draw_sica(c, hx, hy, ang)
    else:
        m.draw_gladius(c, hx, hy, ang, length=14)


def draw_head(c, kind, hx, hy):
    if kind == "retiarius":
        draw_bare_head(c, hx, hy)
    elif kind == "secutor":
        draw_secutor_helmet(c, hx, hy)
    elif kind == "thraex":
        draw_thraex_helmet(c, hx, hy)
    elif kind == "hoplomachus":
        draw_hoplomachus_helmet(c, hx, hy)
    elif kind == "provocator":
        draw_provocator_helmet(c, hx, hy)


def draw_offhand_extras(c, kind, shldr_x, shldr_y, pose):
    """Retiarius: galerus on the shoulder and the net in the other hand."""
    if kind != "retiarius":
        return
    draw_galerus(c, shldr_x - 8, shldr_y - 7)
    if pose in ("block_high", "block_low"):
        return
    # net arm: bent, holding the folded net in front of the hip
    nx, ny = shldr_x + 8, shldr_y + 11
    c.limb(shldr_x - 4, shldr_y + 3, shldr_x - 6, shldr_y + 9, 3, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
    c.limb(shldr_x - 6, shldr_y + 9, nx, ny, 3, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
    draw_net_bundle(c, nx + 2, ny + 2, 4)


# ---------------------------------------------------------------------------
# Special poses: roll, dead, signature
# ---------------------------------------------------------------------------
def draw_roll(c, kind):
    c.circle(30, 49, 9, "SKIN_SHD")
    c.circle(31, 48, 8, "SKIN_MID")
    c.circle(27, 48, 6, "TEAM_MID")
    c.circle(26, 46, 4, "TEAM_HI")
    if kind in ("thraex", "hoplomachus"):
        c.limb(21, 53, 29, 58, 4, "MTL_HI", "MTL_MID", "MTL_SHD")
    elif kind == "retiarius":
        c.limb(21, 53, 29, 58, 4, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
    else:
        c.limb(21, 53, 29, 58, 4, "MTL_HI", "MTL_MID", "MTL_SHD")
    c.dot(20, 53, "LTH_MID")
    draw_head(c, kind, 34, 47)
    if kind == "retiarius":
        draw_galerus(c, 22, 36)
        draw_net_bundle(c, 22, 52, 3)
    elif kind == "thraex":
        draw_small_square_shield(c, 25, 42)
    elif kind == "hoplomachus":
        draw_round_shield(c, 29, 47, 5)
    elif kind == "provocator":
        m.draw_scutum(c, 25, 41, w=7, h=16, angled=4)
    else:
        m.draw_scutum(c, 25, 42, w=7, h=14, angled=4)


def draw_dead(c, kind):
    # equipment lying on the sand behind the body
    if kind in ("secutor",):
        m.draw_scutum(c, 15, 47, w=17, h=9, angled=0)
    elif kind == "provocator":
        m.draw_scutum(c, 13, 47, w=19, h=9, angled=0)
    elif kind == "thraex":
        draw_small_square_shield(c, 16, 50, 9, 8)
    elif kind == "hoplomachus":
        draw_round_shield(c, 20, 53, 5)
    elif kind == "retiarius":
        draw_net_bundle(c, 18, 54, 4)
    c.limb(9, 56, 22, 57, 4, "SKIN_MID", "SKIN_SHD", "SKIN_DRK")
    c.limb(13, 57, 25, 58, 4, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
    if kind != "retiarius":
        c.line(12, 57, 19, 58, "MTL_MID", 3)
    c.dot(10, 57, "LTH_MID")
    c.rect(24, 53, 7, 6, "TEAM_MID")
    c.rect(24, 53, 7, 2, "TEAM_HI")
    c.rect(30, 53, 2, 6, "LTH_MID")
    c.rect(32, 53, 10, 6, "SKIN_MID")
    c.rect(32, 53, 10, 2, "SKIN_HI")
    c.rect(32, 57, 10, 2, "SKIN_SHD")
    if kind == "provocator":
        for yy in range(53, 58):
            for xx in range(33, 41):
                c.dot(xx, yy, "MTL_MID" if yy < 56 else "MTL_SHD")
    c.limb(38, 56, 46, 58, 3, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
    if kind == "retiarius":
        draw_trident(c, 48, 58, -0.02, back=4, front=24)
        draw_galerus(c, 36, 50)
    elif kind == "hoplomachus":
        draw_spear(c, 47, 58, -0.02, back=6, front=28)
    elif kind == "thraex":
        draw_sica(c, 47, 58, -0.1)
    else:
        m.draw_gladius(c, 47, 58, 0.05, length=11)
    draw_head(c, kind, 47, 53)


def draw_signature(c, kind):
    base = "charge"
    p = pose_params(base)
    if kind == "retiarius":
        # Net throw: body turned, net arm swung forward, trident held back.
        p = pose_params("high_strike")
        p.update(hand_pos=(24, 36), sword_ang=2.55)
        _, _, shldr_x, shldr_y = draw_body_standing(c, kind, p)
        # trident held back and low in the right hand
        hx, hy = p["hand_pos"]
        c.limb(shldr_x + 1, shldr_y + 2, hx, hy, 4, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
        draw_trident(c, hx, hy, p["sword_ang"], back=10, front=18)
        draw_head(c, kind, shldr_x + 2, shldr_y - 6)
        draw_galerus(c, shldr_x - 8, shldr_y - 7)
        # throwing arm stretched forward, net just released
        ax, ay = shldr_x + 15, shldr_y + 1
        c.limb(shldr_x - 3, shldr_y + 2, shldr_x + 6, shldr_y + 1, 4, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
        c.limb(shldr_x + 6, shldr_y + 1, ax, ay, 3, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
        c.circle(ax, ay, 1.5, "SKIN_HI")
        # the net spreading open in front of the throwing hand
        cx0 = ax + 9
        for dy in range(-8, 9):
            for dx in range(-6, 8):
                if (dx / 7.0) ** 2 + (dy / 8.5) ** 2 <= 1.0:
                    edge = (dx / 7.0) ** 2 + (dy / 8.5) ** 2 > 0.72
                    mesh = (dx % 3 == 0) or (dy % 3 == 0)
                    if edge or mesh:
                        c.dot(cx0 + dx, ay + dy, "NET" if not edge else "NET_SHD")
        for dx in (-4, 0, 4):
            c.dot(cx0 + dx, ay + 9, "MTL_SHD")
        c.line(ax + 1, ay, cx0 - 6, ay, "ROPE", 1)
        return
    if kind == "thraex":
        # Curved cut: sica swung out and hooking around the opponent's shield.
        p = pose_params("high_strike")
        p.update(hand_pos=(42, 32), sword_ang=0.55, crouch_y=2)
    elif kind == "hoplomachus":
        # Spear thrust: body lunging, spear level and straight forward.
        p = pose_params("high_strike")
        p.update(hand_pos=(42, 33), sword_ang=0.0, crouch_y=3, lean_x=5)
    elif kind == "provocator":
        # Shield bash: shield driven forward at chest height.
        p = pose_params("charge")
        p.update(shield_pos=(40, 24))
    elif kind == "secutor":
        # Shield rush: same bull rush as the murmillo charge.
        p = pose_params("charge")

    shield = shield_for(kind, p, "signature" if kind in ("provocator",) else base)
    if kind == "provocator":
        shield = ("scutum", 40, 21, 9, 27, 2)
    hip_x, hip_y, shldr_x, shldr_y = draw_body_standing(c, kind, p)
    hand, ang = weapon_hand_angle(kind, p, base)
    if kind in ("thraex", "hoplomachus"):
        hand, ang = p["hand_pos"], p["sword_ang"]

    if not p["shield_in_front"]:
        draw_shield_item(c, shield)
    draw_head(c, kind, shldr_x + p["head_off"][0], shldr_y - 6 + p["head_off"][1])
    elbow_x = (shldr_x + 2 + hand[0]) * 0.5 - 1
    elbow_y = (shldr_y + 2 + hand[1]) * 0.5 + 2
    c.limb(shldr_x + 1, shldr_y + 2, elbow_x, elbow_y, 4, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
    c.limb(elbow_x, elbow_y, hand[0], hand[1], 4, "LTH_HI", "LTH_MID", "LTH_DRK")
    c.circle(hand[0], hand[1], 1.5, "SKIN_HI")
    if kind == "hoplomachus":
        draw_spear(c, hand[0], hand[1], ang, back=14, front=30)
    else:
        draw_weapon(c, kind, hand, ang, base)
    if p["shield_in_front"]:
        draw_shield_item(c, shield)


def draw_type_pose(kind, pose):
    c = m.PixelCanvas(64, 64)
    if pose == "dead":
        draw_dead(c, kind)
    elif pose == "roll":
        draw_roll(c, kind)
    elif pose == "signature":
        draw_signature(c, kind)
    else:
        p = pose_params(pose)
        shield = shield_for(kind, p, pose)
        hip_x, hip_y, shldr_x, shldr_y = draw_body_standing(c, kind, p)
        hand, ang = weapon_hand_angle(kind, p, pose)
        in_front = p["shield_in_front"]
        if kind == "retiarius":
            in_front = False
        if not in_front:
            draw_shield_item(c, shield)
        draw_head(c, kind, shldr_x + p["head_off"][0], shldr_y - 6 + p["head_off"][1])
        elbow_x = (shldr_x + 2 + hand[0]) * 0.5 - 1
        elbow_y = (shldr_y + 2 + hand[1]) * 0.5 + 2
        c.limb(shldr_x + 1, shldr_y + 2, elbow_x, elbow_y, 4, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
        forearm = ("LTH_HI", "LTH_MID", "LTH_DRK")
        c.limb(elbow_x, elbow_y, hand[0], hand[1], 4, *forearm)
        c.circle(hand[0], hand[1], 1.5, "SKIN_HI")
        draw_weapon(c, kind, hand, ang, pose)
        draw_offhand_extras(c, kind, shldr_x, shldr_y, pose)
        if kind == "retiarius" and pose in ("block_high", "block_low"):
            # no shield: the trident is held across the body, with the net hand up
            pass
        if in_front:
            draw_shield_item(c, shield)
    c.add_outline()

    frame = m.Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    frame.paste(c.img, (OX, OY))
    return frame


def build_sheet(kind):
    sheet = m.Image.new("RGBA", (FW * len(POSES), FH), (0, 0, 0, 0))
    for i, pose in enumerate(POSES):
        sheet.paste(draw_type_pose(kind, pose), (i * FW, 0))
    path = os.path.join(OUT_DIR, f"{kind}_sheet.png")
    sheet.save(path)
    print(f"Saved {path} ({sheet.width}x{sheet.height}, {len(POSES)} frames)")


if __name__ == "__main__":
    for t in TYPES:
        build_sheet(t)

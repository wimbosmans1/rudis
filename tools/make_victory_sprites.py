#!/usr/bin/env python3
"""
Sprint 1 (Job 29): victory helmet-off pose, drawn on the same layered
pixel-art sprite system as tools/make_layered_sprites.py.

For each of the 6 types one victory frame is drawn with the original
PixelCanvas and equipment drawing functions, recording which layer painted
each pixel exactly like make_layered_sprites.py, then split into the four
layers and given the four gear tiers (Worn, Standard, Fine Forged, Masterwork).

  helmeted types (murmillo, secutor, thraex, hoplomachus, provocator):
      bare head with a visible face, the weapon arm raised holding the
      removed helmet aloft (the helmet keeps its gear-tier look).
  retiarius (never wears a helmet): raises the trident arm in triumph.

Output (assets/art/layers/), 4 rows = gear tiers, one frame wide:
  <kind>_victory_<layer>.png
  murmillo: 64x64 per row -> 64 x 256
  others:   96x80 per row -> 96 x 320

  python3 tools/make_victory_sprites.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_layered_sprites as L  # noqa: E402  (installs the pixel recorder)
import make_pixel_art as m  # noqa: E402
import make_type_sheets as t  # noqa: E402
from PIL import Image  # noqa: E402

OUT_DIR = L.OUT_DIR
LAYERS = L.LAYERS
TYPES = L.TYPES
TIERS = L.TIERS

KIND_NAMES = {
    "murmillo": 0, "retiarius": 1, "secutor": 2, "thraex": 3, "hoplomachus": 4, "provocator": 5,
}


def _weapon_arm(c, kind, shldr_x, shldr_y, hand):
    """Raised weapon arm: upper arm bare, forearm in the manica (leather)."""
    elbow = ((shldr_x + 2 + hand[0]) * 0.5 + 3, (shldr_y + 2 + hand[1]) * 0.5 - 1)
    c.limb(shldr_x + 1, shldr_y + 2, elbow[0], elbow[1], 4, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
    c.limb(elbow[0], elbow[1], hand[0], hand[1], 4, "LTH_HI", "LTH_MID", "LTH_DRK")
    c.circle(hand[0], hand[1], 1.5, "SKIN_HI")


def draw_victory(kind):
    """Draws the victory pose. Murmillo: 64x64. Other types: the wider
    96x80 frame, drawn through an offset canvas so the raised helmet uses
    the 16 px of headroom above the body."""
    if kind == "murmillo":
        c = m.PixelCanvas(64, 64)
    else:
        c = _OffsetCanvas(t.FW, t.FH, t.OX, t.OY)
    p = t.pose_params("idle")
    if kind == "murmillo":
        # Same standing body as the murmillo idle pose.
        hip_x, hip_y, shldr_x, shldr_y = 30, 43, 30, 28
        c.limb(hip_x - 2, hip_y, (hip_x - 2 + 22) * 0.5 - 2, (hip_y + 59) * 0.5, 5, "SKIN_MID", "SKIN_SHD", "SKIN_DRK")
        c.limb((hip_x - 2 + 22) * 0.5 - 2, (hip_y + 59) * 0.5, 22, 58, 4, "SKIN_MID", "SKIN_SHD", "SKIN_DRK")
        c.line(20, 59, 24, 59, "LTH_DRK", 2)
        fk_x = (hip_x + 2 + 38) * 0.5 + 3
        fk_y = (hip_y + 59) * 0.5
        c.limb(hip_x + 2, hip_y, fk_x, fk_y, 5, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
        c.limb(fk_x, fk_y, 38, 58, 4, "SKIN_HI", "SKIN_MID", "SKIN_SHD")
        c.limb(fk_x + 0.5, fk_y + 1, 38.5, 57, 4, "MTL_HI", "MTL_MID", "MTL_SHD")
        c.dot(fk_x + 1, fk_y, "BRZ_HI")
        c.line(37, 59, 41, 59, "LTH_MID", 2)
        for dy in range(0, 7):
            w_half = 5 + (1 if dy >= 3 else 0)
            for dx in range(-w_half, w_half + 1):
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
                c.dot(hip_x + dx, hip_y - 2 + dy, col)
        for dx in range(-5, 6):
            c.dot(hip_x + dx, hip_y - 3, "LTH_HI" if dx >= 1 else "LTH_DRK")
            c.dot(hip_x + dx, hip_y - 2, "LTH_MID")
        c.rect(hip_x + 1, hip_y - 3, 2, 2, "BRZ_HI")
        for y in range(shldr_y, hip_y - 3):
            tt = (y - shldr_y) / max(1.0, float((hip_y - 3) - shldr_y))
            cx = shldr_x + (hip_x - shldr_x) * tt
            half_w = int(round(6.8 - tt * 2.3))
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
        c.line(shldr_x - 3, shldr_y, hip_x + 3, hip_y - 3, "LTH_MID", 1)
        m.draw_scutum(c, 33, 23, w=8, h=20, angled=0)
    else:
        hip_x, hip_y, shldr_x, shldr_y = t.draw_body_standing(c, kind, p)
        shield = t.shield_for(kind, p, "idle")
        t.draw_shield_item(c, shield)

    head_x, head_y = shldr_x, shldr_y - 6
    # Bare head with a visible face (the helmet has been taken off).
    t.draw_bare_head(c, head_x, head_y)

    if kind == "retiarius":
        # No helmet: the trident arm is thrust straight up in triumph.
        hand = (shldr_x + 9, shldr_y - 17)
        _weapon_arm(c, kind, shldr_x, shldr_y, hand)
        t.draw_trident(c, hand[0], hand[1], -1.5708, back=4, front=16)
        t.draw_offhand_extras(c, kind, shldr_x, shldr_y, "idle")
    else:
        # Weapon arm raised, holding the removed helmet aloft above the head.
        # Other types have headroom above the body; the murmillo frame does not,
        # so his helmet is held high in front of the raised arm instead.
        if kind == "murmillo":
            hand = (shldr_x + 12, shldr_y - 12)
            hx, hy = hand[0] + 7, hand[1] - 4
        else:
            hand = (shldr_x + 9, shldr_y - 17)
            hx, hy = hand[0] + 1, hand[1] - 7
        _weapon_arm(c, kind, shldr_x, shldr_y, hand)
        if kind == "murmillo":
            m.draw_helmet(c, hx, hy)
        else:
            t.draw_head(c, kind, hx, hy)
        if kind != "murmillo":
            t.draw_offhand_extras(c, kind, shldr_x, shldr_y, "idle")
    c.add_outline()
    return c


class _OffsetCanvas(m.PixelCanvas):
    """PixelCanvas that shifts every draw by (ox, oy)."""

    def __init__(self, w, h, ox, oy):
        super().__init__(w, h)
        self.ox, self.oy = ox, oy

    def dot(self, x, y, col):
        super().dot(x + self.ox, y + self.oy, col)


def render_recorded_victory(kind):
    L.REC.owner = {}
    L.REC.stack = ["body"]
    created = []
    orig_init = m.PixelCanvas.__init__

    def init(self, w=64, h=64):
        orig_init(self, w, h)
        created.append(self)

    m.PixelCanvas.__init__ = init
    sys.settrace(L._tracer)
    try:
        c = draw_victory(kind)
    finally:
        sys.settrace(None)
        m.PixelCanvas.__init__ = orig_init
    frame = c.img
    owner = dict(L.REC.owner)
    return frame, owner


def build():
    os.makedirs(OUT_DIR, exist_ok=True)
    for kind in TYPES:
        frame, owner = render_recorded_victory(kind)
        base = L.split_layers(frame, owner)
        fw, fh = frame.size
        sheets = {Ln: Image.new("RGBA", (fw, fh * len(TIERS)), (0, 0, 0, 0)) for Ln in LAYERS}
        for tier in range(len(TIERS)):
            tl = L.tier_layers(base, tier, kind)
            for Ln in LAYERS:
                sheets[Ln].paste(tl[Ln], (0, tier * fh))
        for Ln in LAYERS:
            path = os.path.join(OUT_DIR, f"{kind}_victory_{Ln}.png")
            clean = Image.new("RGBA", sheets[Ln].size, (0, 0, 0, 0))
            clean.paste(sheets[Ln], (0, 0), sheets[Ln].getchannel("A"))
            clean.save(path)
        print(f"{kind}: victory pose, 4 layers x {len(TIERS)} tiers -> {OUT_DIR}/{kind}_victory_*.png")


if __name__ == "__main__":
    build()

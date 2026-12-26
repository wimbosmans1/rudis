#!/usr/bin/env python3
"""
Job 26: layered gladiator sprites so weaponry and armour can change.

Splits the approved pixel-art gladiators (tools/make_pixel_art.py for the
murmillo, tools/make_type_sheets.py for the other five types) into four
aligned layers per type, without redrawing anything:

  body    skin, loincloth (subligaculum), belt (balteus), sandals/legs,
          bare head (retiarius)
  armour  helmet + crest/plume, manica arm guard, greaves / shin bindings,
          galerus (retiarius), cardiophylax breastplate (provocator)
  shield  scutum, parmula, round hoplon, or the retiarius net (rete)
  weapon  gladius, sica, hasta spear, or tridens trident

The split records which drawing step painted each pixel (last painter wins,
exactly like the original painter's order), so stacking the four layers
rebuilds the original sheet pixel for pixel. Each layer also carries its own
share of the dark outline.

Output (assets/art/layers/), one sheet per type and layer, 4 rows = gear tiers:
  row 0 Worn, row 1 Standard (identical to the approved art),
  row 2 Fine Forged, row 3 Masterwork.
  murmillo: 13 frames of 64x64 per row  -> 832 x 256
  others:   14 frames of 96x80 per row  -> 1344 x 320

  python3 tools/make_layered_sprites.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_pixel_art as m  # noqa: E402
import make_type_sheets as t  # noqa: E402
from PIL import Image  # noqa: E402

OUT_DIR = os.path.join(m.OUT_DIR, "layers")
LAYERS = ("body", "armour", "shield", "weapon")
TYPES = ["murmillo"] + list(t.TYPES)
TIERS = ("worn", "standard", "fine", "masterwork")
STANDARD = 1

# ---------------------------------------------------------------------------
# Recording which layer painted each pixel.
# ---------------------------------------------------------------------------
FUNC_LAYER = {
    "draw_helmet": "armour", "draw_secutor_helmet": "armour", "draw_thraex_helmet": "armour",
    "draw_hoplomachus_helmet": "armour", "draw_provocator_helmet": "armour",
    "draw_breastplate": "armour", "draw_galerus": "armour", "draw_manica_arm": "armour",
    "draw_bare_head": "body",
    "draw_scutum": "shield", "draw_small_square_shield": "shield", "draw_round_shield": "shield",
    "draw_net_bundle": "shield",
    "draw_gladius": "weapon", "draw_trident": "weapon", "draw_spear": "weapon", "draw_sica": "weapon",
    "draw_shaft_weapon": "weapon",
}

# Lines inside the pose code that draw armour / weapons / nets inline.
# Keyed by (file, line number); verified against the generators by the
# pixel-exact rebuild check at the end of this script.
LINE_LAYER = {
    # murmillo: dead pose greave, roll greave, standing greave, manica forearm
    ("make_pixel_art.py", 645): "armour",
    ("make_pixel_art.py", 646): "body",
    ("make_pixel_art.py", 666): "armour",
    ("make_pixel_art.py", 667): "body",
    ("make_pixel_art.py", 802): "armour",
    ("make_pixel_art.py", 804): "body",
    ("make_pixel_art.py", 861): "armour",
    ("make_pixel_art.py", 862): "body",
    # other types: greaves and shin bindings, dead greave, dead breastplate,
    # weapon-arm manica, retiarius net throw
    ("make_type_sheets.py", 440): "armour",
    ("make_type_sheets.py", 442): "body",
    ("make_type_sheets.py", 444): "armour",
    ("make_type_sheets.py", 447): "body",
    ("make_type_sheets.py", 448): "armour",
    ("make_type_sheets.py", 453): "body",
    ("make_type_sheets.py", 614): "armour",
    ("make_type_sheets.py", 616): "body",
    ("make_type_sheets.py", 618): "armour",
    ("make_type_sheets.py", 619): "body",
    ("make_type_sheets.py", 649): "armour",
    ("make_type_sheets.py", 650): "body",
    ("make_type_sheets.py", 658): "armour",
    ("make_type_sheets.py", 661): "body",
    ("make_type_sheets.py", 684): "body",
    ("make_type_sheets.py", 690): "body",
    ("make_type_sheets.py", 694): "shield",
    ("make_type_sheets.py", 736): "armour",
    ("make_type_sheets.py", 737): "body",
    ("make_type_sheets.py", 769): "armour",
    ("make_type_sheets.py", 770): "body",
    ("make_type_sheets.py", 600): "body",
    ("make_type_sheets.py", 602): "shield",
}


class _Recorder:
    def __init__(self):
        self.owner = {}
        self.stack = ["body"]


REC = _Recorder()
_orig_dot = m.PixelCanvas.dot


def _dot(self, x, y, col):
    xi, yi = int(round(x)), int(round(y))
    _orig_dot(self, x, y, col)
    if 0 <= xi < self.w and 0 <= yi < self.h:
        REC.owner[(xi, yi)] = REC.stack[-1]


m.PixelCanvas.dot = _dot


def _tracer(frame, event, arg):
    fn = os.path.basename(frame.f_code.co_filename)
    if fn not in ("make_pixel_art.py", "make_type_sheets.py"):
        return None
    name = frame.f_code.co_name
    if event == "call":
        REC.stack.append(FUNC_LAYER.get(name, REC.stack[-1]))
        return _tracer
    if event == "line":
        key = (fn, frame.f_lineno)
        if key in LINE_LAYER and name not in FUNC_LAYER:
            REC.stack[-1] = LINE_LAYER[key]
    elif event == "return":
        if len(REC.stack) > 1:
            REC.stack.pop()
    return _tracer


def render_recorded(kind, pose):
    """Draws one pose with the original generator and returns
    (frame image, owner map) in frame coordinates."""
    REC.owner = {}
    REC.stack = ["body"]
    created = []
    orig_init = m.PixelCanvas.__init__

    def init(self, w=64, h=64):
        orig_init(self, w, h)
        created.append(self)

    m.PixelCanvas.__init__ = init
    sys.settrace(_tracer)
    try:
        if kind == "murmillo":
            frame = m.draw_gladiator_pose(pose)
            ox = oy = 0
        else:
            frame = t.draw_type_pose(kind, pose)
            ox, oy = t.OX, t.OY
    finally:
        sys.settrace(None)
        m.PixelCanvas.__init__ = orig_init
    canvas = created[0]
    owner = {(x + ox, y + oy): lay for (x, y), lay in REC.owner.items()}
    return frame, owner, canvas.img


def split_layers(frame, owner):
    """Visible-pixel split: every opaque pixel goes to the layer that painted
    it last; outline pixels go to the layer of the neighbouring piece."""
    w, h = frame.size
    px = frame.load()
    own = {}
    for y in range(h):
        for x in range(w):
            if px[x, y][3] > 0 and (x, y) in owner:
                own[(x, y)] = owner[(x, y)]
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0 or (x, y) in own:
                continue
            pick = None
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1),
                           (x - 1, y - 1), (x + 1, y - 1), (x - 1, y + 1), (x + 1, y + 1)):
                if (nx, ny) in own:
                    pick = own[(nx, ny)]
                    break
            own[(x, y)] = pick or "body"
    layers = {L: Image.new("RGBA", (w, h), (0, 0, 0, 0)) for L in LAYERS}
    for (x, y), L in own.items():
        layers[L].putpixel((x, y), px[x, y])
    return layers


# ---------------------------------------------------------------------------
# Gear tiers
# ---------------------------------------------------------------------------
PAL = dict(m.PAL)
PAL.update({k: v for k, v in t.PAL.items()})


def rgb(name):
    return PAL[name][:3]


METAL = ["MTL_HI", "MTL_MID", "MTL_SHD", "MTL_DRK"]
BRONZE = ["BRZ_HI", "BRZ_MID", "BRZ_SHD"]
LEATHER = ["LTH_HI", "LTH_MID", "LTH_DRK"]
WOOD = ["WOOD_HI", "WOOD_DRK"]
NETC = ["NET", "NET_SHD", "ROPE"]
TEAM = ["TEAM_HI", "TEAM_MID", "TEAM_SHD", "TEAM_DRK"]

TIER_COLOURS = {
    # Worn: dull rust-tinted iron, weathered leather, dark battered bronze.
    0: {
        "MTL_HI": (176, 146, 120), "MTL_MID": (132, 104, 84), "MTL_SHD": (90, 68, 54), "MTL_DRK": (54, 40, 32),
        "BRZ_HI": (160, 124, 72), "BRZ_MID": (116, 86, 48), "BRZ_SHD": (76, 54, 30),
        "LTH_HI": (124, 96, 70), "LTH_MID": (92, 70, 50), "LTH_DRK": (60, 44, 32),
        "WOOD_HI": (128, 104, 78), "WOOD_DRK": (82, 64, 46),
        "NET": (176, 164, 132), "NET_SHD": (128, 116, 90), "ROPE": (112, 92, 60),
    },
    # Fine Forged: bright polished steel, rich burnished bronze / brass.
    2: {
        "MTL_HI": (255, 255, 255), "MTL_MID": (216, 224, 236), "MTL_SHD": (150, 160, 180), "MTL_DRK": (84, 92, 112),
        "BRZ_HI": (255, 232, 140), "BRZ_MID": (232, 184, 72), "BRZ_SHD": (164, 116, 36),
        "LTH_HI": (176, 124, 78), "LTH_MID": (132, 86, 50), "LTH_DRK": (86, 52, 28),
        "WOOD_HI": (184, 136, 82), "WOOD_DRK": (112, 76, 42),
        "NET": (240, 232, 200), "NET_SHD": (190, 176, 136), "ROPE": (166, 134, 78),
    },
    # Masterwork: gleaming silvered steel, ornate gilded gold.
    3: {
        "MTL_HI": (255, 255, 255), "MTL_MID": (236, 242, 252), "MTL_SHD": (176, 190, 214), "MTL_DRK": (104, 118, 146),
        "BRZ_HI": (255, 244, 170), "BRZ_MID": (250, 206, 70), "BRZ_SHD": (184, 132, 28),
        "LTH_HI": (150, 62, 52), "LTH_MID": (112, 40, 36), "LTH_DRK": (70, 24, 24),
        "WOOD_HI": (120, 52, 44), "WOOD_DRK": (76, 30, 28),
        "NET": (246, 240, 214), "NET_SHD": (214, 184, 96), "ROPE": (206, 164, 70),
    },
}

GOLD = (250, 206, 70, 255)
GOLD_HI = (255, 244, 170, 255)
CRIMSON = (176, 28, 40, 255)
CRIMSON_HI = (222, 52, 58, 255)
RUST = (120, 62, 36, 255)
OUTLINE = PAL["OUT"]


def _is(p, names):
    return p[3] > 0 and p[:3] in {rgb(n) for n in names}


def recolour(img, tier, layer):
    if tier == STANDARD:
        return img
    table = TIER_COLOURS[tier]
    out = img.copy()
    px = out.load()
    lut = {rgb(k): v for k, v in table.items()}
    for y in range(out.height):
        for x in range(out.width):
            p = px[x, y]
            if p[3] == 0 or p[:3] == OUTLINE[:3]:
                continue
            if p[:3] in lut:
                # Body leather (belt, sandals) stays as approved; only gear changes.
                if layer == "body":
                    continue
                px[x, y] = lut[p[:3]] + (255,)
    return out


def _opaque(img, x, y):
    return 0 <= x < img.width and 0 <= y < img.height and img.getpixel((x, y))[3] > 0


BRASS = {"MTL_HI": (255, 226, 128), "MTL_MID": (226, 176, 70), "MTL_SHD": (160, 112, 36), "MTL_DRK": (104, 70, 22)}


def tier_details(img, tier, layer, kind):
    """Tier-specific pixel details on top of the recoloured layer."""
    px = img.load()
    w, h = img.size
    out3 = OUTLINE[:3]
    if tier == 2 and layer == "armour":
        # Rich burnished bronze / brass armour (helmet, greaves, manica...).
        lut = {TIER_COLOURS[2][n]: BRASS[n] for n in METAL}
        for y in range(h):
            for x in range(w):
                p = px[x, y]
                if p[3] > 0 and p[:3] in lut:
                    px[x, y] = lut[p[:3]] + (255,)
    if tier == 0 and layer in ("armour", "shield", "weapon"):
        # Rust spots and chips on worn gear.
        for y in range(h):
            for x in range(w):
                p = px[x, y]
                if p[3] > 0 and p[:3] != out3 and (x * 7 + y * 13) % 9 == 0:
                    px[x, y] = RUST
    if tier == 0 and layer == "shield":
        # Plain, weathered wooden shield face: drain most of the paint.
        team = {rgb(n) for n in TEAM}
        for y in range(h):
            for x in range(w):
                p = px[x, y]
                if p[3] > 0 and p[:3] in team:
                    px[x, y] = (int(p[0] * 0.45 + 118 * 0.55), int(p[1] * 0.45 + 90 * 0.55),
                                int(p[2] * 0.45 + 62 * 0.55), 255)
    if tier == 2 and layer == "shield":
        # Reinforced rim and boss: bright brass glints.
        for y in range(h):
            for x in range(w):
                if px[x, y][:3] == TIER_COLOURS[2]["BRZ_HI"]:
                    px[x, y] = (255, 244, 180, 255)
    if tier == 3 and layer in ("armour", "shield"):
        # Imperial crimson trim with gold studs along the gear edges.
        edge = []
        for y in range(h):
            for x in range(w):
                p = px[x, y]
                if p[3] == 0 or p[:3] == out3:
                    continue
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if not _opaque(img, nx, ny) or img.getpixel((nx, ny))[:3] == out3:
                        edge.append((x, y))
                        break
        for (x, y) in edge:
            px[x, y] = GOLD_HI if (x + y) % 3 == 0 else CRIMSON
    if tier == 3 and layer == "shield":
        # Gilded boss: bronze boss pixels turn bright gold.
        golds = {TIER_COLOURS[3][n] for n in BRONZE}
        for y in range(h):
            for x in range(w):
                if px[x, y][:3] in golds and px[x, y][:3] != CRIMSON[:3]:
                    px[x, y] = GOLD_HI
    if tier == 3 and layer == "weapon":
        # Master-crafted weapon: gold fittings, silvered blade with a gold fuller glint.
        for y in range(h):
            for x in range(w):
                if px[x, y][:3] == TIER_COLOURS[3]["BRZ_MID"]:
                    px[x, y] = GOLD_HI
    if tier == 2 and layer == "weapon":
        # Polished blade: bright edge pixels.
        for y in range(h):
            for x in range(w):
                if px[x, y][:3] == TIER_COLOURS[2]["MTL_HI"]:
                    px[x, y] = (255, 255, 255, 255)
    return img


def crest_pixels(armour):
    px = armour.load()
    team = {rgb(n) for n in TEAM}
    return [(x, y) for y in range(armour.height) for x in range(armour.width)
            if px[x, y][3] > 0 and px[x, y][:3] in team]


def grow_crest(armour, composite, steps, tier):
    """Fuller crest / plume: extend team-coloured crest pixels upward and
    backward into empty space, then outline the new pixels."""
    crest = crest_pixels(armour)
    if not crest or steps <= 0:
        return
    occupied = set()
    cpx = composite.load()
    for y in range(composite.height):
        for x in range(composite.width):
            if cpx[x, y][3] > 0:
                occupied.add((x, y))
    apx = armour.load()
    added = []
    frontier = set(crest)
    for s in range(steps):
        new = set()
        for (x, y) in frontier:
            for nx, ny in ((x, y - 1), (x - 1, y - 1), (x - 1, y)):
                if (nx, ny) in occupied or not (0 <= nx < armour.width and 0 <= ny < armour.height):
                    continue
                occupied.add((nx, ny))
                new.add((nx, ny))
        for (x, y) in new:
            src = None
            for nx, ny in ((x, y + 1), (x + 1, y + 1), (x + 1, y)):
                if _opaque(armour, nx, ny):
                    src = armour.getpixel((nx, ny))
                    break
            apx[x, y] = src or PAL["TEAM_MID"]
        added.extend(new)
        frontier = new
        if not new:
            break
    # Outline around the grown crest.
    for (x, y) in added:
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if 0 <= nx < armour.width and 0 <= ny < armour.height and (nx, ny) not in occupied:
                apx[nx, ny] = OUTLINE
                occupied.add((nx, ny))
    if tier == 3:
        for (x, y) in crest + added:
            if apx[x, y][:3] != OUTLINE[:3] and (x + y) % 2 == 0:
                apx[x, y] = GOLD_HI if apx[x, y][:3] == rgb("TEAM_HI") else CRIMSON_HI


def fade_crest(armour):
    """Worn crest: faded, dusty cloth."""
    px = armour.load()
    for (x, y) in crest_pixels(armour):
        r, g, b, a = px[x, y]
        px[x, y] = (int(r * 0.62 + 70), int(g * 0.62 + 52), int(b * 0.62 + 44), a)


def compose(layers):
    size = layers["body"].size
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    for L in LAYERS:
        out.alpha_composite(layers[L])
    return out


def tier_layers(base, tier, kind):
    if tier == STANDARD:
        return {L: base[L].copy() for L in LAYERS}
    out = {L: recolour(base[L], tier, L) for L in LAYERS}
    for L in ("armour", "shield", "weapon"):
        tier_details(out[L], tier, L, kind)
    if tier == 0:
        fade_crest(out["armour"])
    if tier in (2, 3):
        comp = compose(base)
        grow_crest(out["armour"], comp, 1 if tier == 2 else 2, tier)
    return out


def build():
    os.makedirs(OUT_DIR, exist_ok=True)
    problems = 0
    for kind in TYPES:
        poses = list(m.POSES) if kind == "murmillo" else list(t.POSES)
        fw, fh = (64, 64) if kind == "murmillo" else (t.FW, t.FH)
        ref = Image.open(os.path.join(m.OUT_DIR, f"{kind}_sheet.png")).convert("RGBA")
        sheets = {L: Image.new("RGBA", (fw * len(poses), fh * len(TIERS)), (0, 0, 0, 0)) for L in LAYERS}
        for i, pose in enumerate(poses):
            frame, owner, _ = render_recorded(kind, pose)
            base = split_layers(frame, owner)
            want = ref.crop((i * fw, 0, (i + 1) * fw, fh))
            if compose(base).tobytes() != want.tobytes():
                problems += 1
                print(f"MISMATCH {kind} {pose}: layered standard differs from approved sheet")
            for tier in range(len(TIERS)):
                tl = tier_layers(base, tier, kind)
                for L in LAYERS:
                    sheets[L].paste(tl[L], (i * fw, tier * fh))
        for L in LAYERS:
            path = os.path.join(OUT_DIR, f"{kind}_{L}.png")
            clean = Image.new("RGBA", sheets[L].size, (0, 0, 0, 0))
            clean.paste(sheets[L], (0, 0), sheets[L].getchannel("A"))
            clean.save(path)
        print(f"{kind}: 4 layers x {len(TIERS)} tiers x {len(poses)} frames -> {OUT_DIR}/{kind}_*.png")
    if problems:
        print(f"{problems} frame(s) did not rebuild exactly")
        sys.exit(1)
    print("All standard-tier frames rebuild the approved sheets pixel for pixel.")


if __name__ == "__main__":
    build()

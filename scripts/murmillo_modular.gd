class_name MurmilloModular
extends RefCounted

## Modular video-animated Murmillo sprite compositor & frame mapper (Free Play).
## Job 95: 1.5x sharper packed source atlas (240x216 logical cells, 162 px
## standing height) with lazy per-frame compositing and LRU config cache for
## fast iPhone web responsiveness and bounded texture memory.

const ATLAS_PATH := "res://assets/art/fighters/modular/murmillo_modular_atlas.png"
const HELMETS_PATH := "res://assets/art/fighters/modular/murmillo_helmets_atlas.png"
const WEAPONS_PATH := "res://assets/art/fighters/modular/murmillo_weapons_atlas.png"
const META_PATH := "res://assets/art/fighters/modular/murmillo_modular_meta.json"

const HEIGHT_OPTIONS := ["short", "average", "tall"]
const WEIGHT_OPTIONS := ["lean", "athletic", "heavy"]
const HELMET_OPTIONS := ["pompeii", "chieti", "imperial"]
const WEAPON_OPTIONS := ["pompeii", "mainz", "fulham"]
const TIER_NAMES := ["Worn", "Standard", "Fine Forged", "Masterwork"]

const MAX_CACHE_ENTRIES := 4

static var _loaded := false
static var _atlas_img: Image = null
static var _atlas_bytes: PackedByteArray
static var _atlas_w := 0
static var _atlas_h := 0
static var _helm_img: Image = null
static var _helm_bytes: PackedByteArray
static var _helm_w := 0
static var _weap_img: Image = null
static var _weap_bytes: PackedByteArray
static var _weap_w := 0
static var _meta: Dictionary = {}

## Per-config caches: config_key -> Dictionary{ frame_idx: ImageTexture }
static var _frame_cache: Dictionary = {}
static var _flash_frame_cache: Dictionary = {}
static var _palette_cache: Dictionary = {}
static var _cache_order: Array[String] = []
static var _replacement_tip_cache: Dictionary = {}

const SKIN_RAMP := [
	Color8(92, 48, 28), Color8(126, 70, 40), Color8(160, 96, 56), Color8(192, 124, 76),
	Color8(216, 152, 102), Color8(234, 178, 130), Color8(244, 202, 158), Color8(252, 222, 186),
]

const TIER_BRONZE := [
	[Color8(42,36,32), Color8(62,54,48), Color8(82,72,64), Color8(102,90,78), Color8(122,108,94), Color8(142,126,110), Color8(162,146,128), Color8(182,166,148)],
	[Color8(64,42,20), Color8(96,64,28), Color8(128,88,38), Color8(162,114,50), Color8(192,142,66), Color8(218,170,86), Color8(236,198,116), Color8(250,224,158)],
	[Color8(68,52,36), Color8(104,82,54), Color8(142,114,76), Color8(180,148,100), Color8(210,180,128), Color8(232,208,162), Color8(246,230,196), Color8(255,248,232)],
	[Color8(84,48,10), Color8(126,76,14), Color8(168,108,20), Color8(208,142,28), Color8(236,176,42), Color8(250,208,74), Color8(255,232,124), Color8(255,248,188)],
]

const TIER_STEEL := [
	[Color8(48,48,50), Color8(68,68,72), Color8(90,90,94), Color8(112,112,116), Color8(134,134,138), Color8(156,156,160), Color8(178,178,182), Color8(198,198,202)],
	[Color8(56,60,68), Color8(84,90,100), Color8(114,122,134), Color8(146,154,168), Color8(178,186,200), Color8(206,214,226), Color8(228,234,244), Color8(246,250,255)],
	[Color8(66,74,88), Color8(100,112,130), Color8(136,150,170), Color8(172,188,208), Color8(204,218,236), Color8(228,238,248), Color8(244,248,255), Color8(255,255,255)],
	[Color8(78,74,64), Color8(116,112,100), Color8(156,154,142), Color8(194,192,180), Color8(224,222,208), Color8(242,238,218), Color8(252,246,222), Color8(255,252,238)],
]

const TIER_SHIELD_BASE := [
	Color8(112, 74, 48),
	Color8(158, 36, 30),
	Color8(148, 22, 34),
	Color8(132, 18, 44),
]

const OUTLINE_R := 27
const OUTLINE_G := 20
const OUTLINE_B := 16


static func default_config() -> Dictionary:
	return {
		"height": "average",
		"weight": "athletic",
		"helmet": "pompeii",
		"weapon": "pompeii",
		"tier": 1,
		"plume": true,
		"render_3d": false,
		"team_color": Color(0.78, 0.16, 0.14),
	}


static func height_cm_for(height_key: String) -> float:
	match height_key:
		"short": return 160.0
		"tall": return 184.0
		_: return 172.0


static func weight_kg_for(weight_key: String) -> float:
	match weight_key:
		"lean": return 68.0
		"heavy": return 94.0
		_: return 80.0


static func resolution_scale() -> float:
	if not ensure_loaded():
		return 1.0
	return maxf(float(_meta.get("resolution_scale", 1.0)), 0.5)


static func ensure_loaded() -> bool:
	if _loaded:
		return _atlas_img != null and not _meta.is_empty()
	_loaded = true
	if not FileAccess.file_exists(META_PATH):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	_meta = parsed

	var a_tex := load(ATLAS_PATH) as Texture2D
	var h_tex := load(HELMETS_PATH) as Texture2D
	var w_tex := load(WEAPONS_PATH) as Texture2D
	if a_tex == null or h_tex == null or w_tex == null:
		return false
	_atlas_img = a_tex.get_image()
	if _atlas_img.get_format() != Image.FORMAT_RGBA8:
		_atlas_img.convert(Image.FORMAT_RGBA8)
	_atlas_w = _atlas_img.get_width()
	_atlas_h = _atlas_img.get_height()
	_atlas_bytes = _atlas_img.get_data()

	_helm_img = h_tex.get_image()
	if _helm_img.get_format() != Image.FORMAT_RGBA8:
		_helm_img.convert(Image.FORMAT_RGBA8)
	_helm_w = _helm_img.get_width()
	_helm_bytes = _helm_img.get_data()

	_weap_img = w_tex.get_image()
	if _weap_img.get_format() != Image.FORMAT_RGBA8:
		_weap_img.convert(Image.FORMAT_RGBA8)
	_weap_w = _weap_img.get_width()
	_weap_bytes = _weap_img.get_data()
	return true


static func config_key(cfg: Dictionary) -> String:
	var tc: Color = cfg.get("team_color", Color(0.78, 0.16, 0.14))
	return "%s|%s|%s|%s|%d|%d|%s" % [
		str(cfg.get("height", "average")),
		str(cfg.get("weight", "athletic")),
		str(cfg.get("helmet", "pompeii")),
		str(cfg.get("weapon", "pompeii")),
		int(cfg.get("tier", 1)),
		1 if bool(cfg.get("plume", true)) else 0,
		tc.to_html(false),
	]


static func _make_ramp_bytes(base: Color) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(24)
	var dark := base.darkened(0.68)
	var light := base.lightened(0.55)
	for i in 8:
		var t := float(i) / 7.0
		var c := dark.lerp(base, t / 0.55) if t < 0.55 else base.lerp(light, (t - 0.55) / 0.45)
		out[i * 3 + 0] = c.r8
		out[i * 3 + 1] = c.g8
		out[i * 3 + 2] = c.b8
	return out


static func _colors_to_bytes(arr: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(24)
	for i in 8:
		var c: Color = arr[i]
		out[i * 3 + 0] = c.r8
		out[i * 3 + 1] = c.g8
		out[i * 3 + 2] = c.b8
	return out


static func _touch_cache_key(key: String) -> void:
	var pos := _cache_order.find(key)
	if pos >= 0:
		_cache_order.remove_at(pos)
	_cache_order.append(key)
	while _cache_order.size() > MAX_CACHE_ENTRIES:
		var evict: String = _cache_order.pop_front()
		_frame_cache.erase(evict)
		_flash_frame_cache.erase(evict)
		_palette_cache.erase(evict)


static func _get_palette(key: String, cfg: Dictionary) -> Dictionary:
	if _palette_cache.has(key):
		return _palette_cache[key]
	var height_key := str(cfg.get("height", "average"))
	var weight_key := str(cfg.get("weight", "athletic"))
	var helm_style := str(cfg.get("helmet", "pompeii"))
	var weap_style := str(cfg.get("weapon", "pompeii"))
	var tier := clampi(int(cfg.get("tier", 1)), 0, 3)
	var show_plume := bool(cfg.get("plume", true))
	var team_col: Color = cfg.get("team_color", Color(0.78, 0.16, 0.14))

	var wx := 0.86 if weight_key == "lean" else (1.18 if weight_key == "heavy" else 1.0)
	var hy := 0.91 if height_key == "short" else (1.11 if height_key == "tall" else 1.0)
	var plume_base := Color(0.86, 0.28, 0.22) if (team_col.r > 0.55 and team_col.g < 0.30) else team_col.lightened(0.18)
	var helm_idx := HELMET_OPTIONS.find(helm_style)
	if helm_idx < 0: helm_idx = 0
	var weap_idx := WEAPON_OPTIONS.find(weap_style)
	if weap_idx < 0: weap_idx = 0

	var pal := {
		"wx": wx, "hy": hy, "inv_wx": 1.0 / wx, "inv_hy": 1.0 / hy,
		"helm_style": helm_style, "weap_style": weap_style,
		"helm_idx": helm_idx, "weap_idx": weap_idx,
		"tier": tier, "show_plume": show_plume,
		"skin_b": _colors_to_bytes(SKIN_RAMP),
		"cloth_b": _make_ramp_bytes(team_col),
		"bronze_b": _colors_to_bytes(TIER_BRONZE[tier]),
		"gold_b": _colors_to_bytes(TIER_BRONZE[3]),
		"steel_b": _colors_to_bytes(TIER_STEEL[tier]),
		"silver_b": _colors_to_bytes(TIER_STEEL[2]),
		"sh_field_b": _make_ramp_bytes(TIER_SHIELD_BASE[tier]),
		"plume_b": _make_ramp_bytes(plume_base),
	}
	_palette_cache[key] = pal
	return pal


## Composites a single frame lazily on demand and caches its ImageTexture.
static func get_frame_texture(cfg: Dictionary, frame_idx: int) -> Texture2D:
	if not ensure_loaded():
		return null
	var frames_arr: Array = _meta["frames"]
	var fi := clampi(frame_idx, 0, frames_arr.size() - 1)
	var key := config_key(cfg)
	if _frame_cache.has(key):
		var cfg_frames: Dictionary = _frame_cache[key]
		if cfg_frames.has(fi):
			return cfg_frames[fi]
	else:
		_frame_cache[key] = {}
		_flash_frame_cache[key] = {}
		_touch_cache_key(key)

	var pal := _get_palette(key, cfg)
	var fw: int = int(_meta["frame_w"])
	var fh: int = int(_meta["frame_h"])
	var anchor_arr: Array = _meta["anchor"]
	var ay: float = float(anchor_arr[1])
	var hc: int = int(_meta["helmet_cell"])
	var wc: Array = _meta["weapon_cell"]
	var ww: int = int(wc[0])
	var wh: int = int(wc[1])
	var whilt: Array = _meta["weapon_hilt"]
	var whx: float = float(whilt[0])
	var why: float = float(whilt[1])
	var ref_len: float = maxf(float(_meta.get("weapon_ref_len", 50.0)), 12.0)
	var rsc := resolution_scale()
	var hand_occ_r2 := 22.0 * rsc * rsc

	var wx: float = float(pal["wx"])
	var hy: float = float(pal["hy"])
	var inv_wx: float = float(pal["inv_wx"])
	var inv_hy: float = float(pal["inv_hy"])
	var helm_style: String = str(pal["helm_style"])
	var weap_style: String = str(pal["weap_style"])
	var helm_idx: int = int(pal["helm_idx"])
	var weap_idx: int = int(pal["weap_idx"])
	var tier: int = int(pal["tier"])
	var show_plume: bool = bool(pal["show_plume"])
	var skin_b: PackedByteArray = pal["skin_b"]
	var cloth_b: PackedByteArray = pal["cloth_b"]
	var bronze_b: PackedByteArray = pal["bronze_b"]
	var gold_b: PackedByteArray = pal["gold_b"]
	var steel_b: PackedByteArray = pal["steel_b"]
	var silver_b: PackedByteArray = pal["silver_b"]
	var sh_field_b: PackedByteArray = pal["sh_field_b"]
	var plume_b: PackedByteArray = pal["plume_b"]

	var fm: Dictionary = frames_arr[fi]
	var body_d: Dictionary = fm["body"]
	var head_d: Dictionary = fm["head"]
	var weap_d: Dictionary = fm["weapon"]
	var shld_d: Dictionary = fm["shield"]
	var bcx: float = float(body_d["cx"])

	# Source packing rect: [px, py, pw, ph, ox, oy] in packed atlas (fallback to grid if v2)
	var px0 := 0
	var py0 := 0
	var pw := fw
	var ph := fh
	var pox := 0
	var poy := 0
	if fm.has("pack"):
		var pk: Array = fm["pack"]
		px0 = int(pk[0])
		py0 = int(pk[1])
		pw = int(pk[2])
		ph = int(pk[3])
		pox = int(pk[4])
		poy = int(pk[5])
	else:
		var cols: int = int(_meta.get("cols", 16))
		px0 = (fi % cols) * fw
		py0 = int(fi / cols) * fh
	var p_x1 := pox + pw
	var p_y1 := poy + ph

	var out_bytes := PackedByteArray()
	out_bytes.resize(fw * fh * 4)
	var z_buf := PackedByteArray()
	z_buf.resize(fw * fh)
	var weapon_angle_override := NAN

	var out_x0 := fw - 1
	var out_y0 := fh - 1
	var out_x1 := 0
	var out_y1 := 0

	# 1. Body slots (2=skin, 3=cloth, 4=armour) within tight warped bbox
	var bbox: Array = fm.get("bbox", [0, 0, fw - 1, fh - 1])
	if int(bbox[2]) >= int(bbox[0]):
		var by0 := maxi(0, int(floor(ay + (float(bbox[1]) - ay) * hy)) - 1)
		var by1 := mini(fh - 1, int(ceil(ay + (float(bbox[3]) - ay) * hy)) + 1)
		var bx0 := maxi(0, int(floor(bcx + (float(bbox[0]) - bcx) * wx)) - 1)
		var bx1 := mini(fw - 1, int(ceil(bcx + (float(bbox[2]) - bcx) * wx)) + 1)
		if bx0 < out_x0: out_x0 = bx0
		if by0 < out_y0: out_y0 = by0
		if bx1 > out_x1: out_x1 = bx1
		if by1 > out_y1: out_y1 = by1
		for ly in range(by0, by1 + 1):
			var sy := int(round(ay + (float(ly) - ay) * inv_hy))
			if sy < poy or sy >= p_y1: continue
			var src_row := (py0 + sy - poy) * _atlas_w + px0 - pox
			var dst_row := ly * fw
			for lx in range(bx0, bx1 + 1):
				var sx := int(round(bcx + (float(lx) - bcx) * inv_wx))
				if sx < pox or sx >= p_x1: continue
				var s_off := (src_row + sx) * 4
				if _atlas_bytes[s_off + 3] == 0: continue
				var sid := _atlas_bytes[s_off]
				if sid < 2 or sid > 4: continue
				var lidx := ((int(_atlas_bytes[s_off + 1]) * 7 + 127) >> 8) * 3
				var ramp := skin_b if sid == 2 else (cloth_b if sid == 3 else bronze_b)
				var d_off := (dst_row + lx) * 4
				out_bytes[d_off] = ramp[lidx]
				out_bytes[d_off + 1] = ramp[lidx + 1]
				out_bytes[d_off + 2] = ramp[lidx + 2]
				out_bytes[d_off + 3] = 255
				z_buf[dst_row + lx] = sid

	# 2. Helmet + Optional Plume (undistorted, anchored to warped head)
	if bool(head_d["visible"]):
		var raw_cx: float = float(head_d["cx"])
		var raw_cy: float = float(head_d["cy"])
		var h_cx := bcx + (raw_cx - bcx) * wx
		var h_cy := ay + (raw_cy - ay) * hy
		var hdx := int(round(h_cx - raw_cx))
		var hdy := int(round(h_cy - raw_cy))
		if show_plume:
			var pbox: Array = fm.get("pbox", [0, 0, -1, -1])
			if int(pbox[2]) >= int(pbox[0]):
				var ply0 := maxi(poy, int(pbox[1]))
				var ply1 := mini(p_y1 - 1, int(pbox[3]))
				var plx0 := maxi(pox, int(pbox[0]))
				var plx1 := mini(p_x1 - 1, int(pbox[2]))
				out_x0 = mini(out_x0, maxi(0, plx0 + hdx))
				out_y0 = mini(out_y0, maxi(0, ply0 + hdy))
				out_x1 = maxi(out_x1, mini(fw - 1, plx1 + hdx))
				out_y1 = maxi(out_y1, mini(fh - 1, ply1 + hdy))
				for ly in range(ply0, ply1 + 1):
					var ny := ly + hdy
					if ny < 0 or ny >= fh: continue
					var src_row := (py0 + ly - poy) * _atlas_w + px0 - pox
					var dst_row := ny * fw
					for lx in range(plx0, plx1 + 1):
						var s_off := (src_row + lx) * 4
						if _atlas_bytes[s_off + 3] == 0 or _atlas_bytes[s_off] != 6: continue
						var nx := lx + hdx
						if nx < 0 or nx >= fw: continue
						var lidx := ((int(_atlas_bytes[s_off + 1]) * 7 + 127) >> 8) * 3
						var d_off := (dst_row + nx) * 4
						out_bytes[d_off] = plume_b[lidx]
						out_bytes[d_off + 1] = plume_b[lidx + 1]
						out_bytes[d_off + 2] = plume_b[lidx + 2]
						out_bytes[d_off + 3] = 255
						z_buf[dst_row + nx] = 6
		if helm_style == "pompeii":
			var hbox: Array = fm.get("hbox", [0, 0, -1, -1])
			if int(hbox[2]) >= int(hbox[0]):
				var hy0 := maxi(poy, int(hbox[1]))
				var hy1 := mini(p_y1 - 1, int(hbox[3]))
				var hx0 := maxi(pox, int(hbox[0]))
				var hx1 := mini(p_x1 - 1, int(hbox[2]))
				out_x0 = mini(out_x0, maxi(0, hx0 + hdx))
				out_y0 = mini(out_y0, maxi(0, hy0 + hdy))
				out_x1 = maxi(out_x1, mini(fw - 1, hx1 + hdx))
				out_y1 = maxi(out_y1, mini(fh - 1, hy1 + hdy))
				for ly in range(hy0, hy1 + 1):
					var ny := ly + hdy
					if ny < 0 or ny >= fh: continue
					var src_row := (py0 + ly - poy) * _atlas_w + px0 - pox
					var dst_row := ny * fw
					for lx in range(hx0, hx1 + 1):
						var s_off := (src_row + lx) * 4
						if _atlas_bytes[s_off + 3] == 0 or _atlas_bytes[s_off] != 5: continue
						var nx := lx + hdx
						if nx < 0 or nx >= fw: continue
						var lidx := ((int(_atlas_bytes[s_off + 1]) * 7 + 127) >> 8) * 3
						var d_off := (dst_row + nx) * 4
						out_bytes[d_off] = bronze_b[lidx]
						out_bytes[d_off + 1] = bronze_b[lidx + 1]
						out_bytes[d_off + 2] = bronze_b[lidx + 2]
						out_bytes[d_off + 3] = 255
						z_buf[dst_row + nx] = 5
		else:
			var ang := deg_to_rad(float(head_d["angle_deg"]))
			var ca := cos(ang)
			var sa := sin(ang)
			var half := float(hc) * 0.5
			var hx_off := helm_idx * hc
			var hrad := int(ceil(half * 1.42))
			var y_min := maxi(0, int(floor(h_cy)) - hrad)
			var y_max := mini(fh - 1, int(ceil(h_cy)) + hrad)
			var x_min := maxi(0, int(floor(h_cx)) - hrad)
			var x_max := mini(fw - 1, int(ceil(h_cx)) + hrad)
			out_x0 = mini(out_x0, x_min)
			out_y0 = mini(out_y0, y_min)
			out_x1 = maxi(out_x1, x_max)
			out_y1 = maxi(out_y1, y_max)
			for ry in range(y_min, y_max + 1):
				var dy_h := float(ry) - h_cy
				var dst_row := ry * fw
				for rx in range(x_min, x_max + 1):
					var dx_h := float(rx) - h_cx
					var px := int(round(dx_h * ca + dy_h * sa + half))
					var py := int(round(-dx_h * sa + dy_h * ca + half))
					if px < 0 or px >= hc or py < 0 or py >= hc: continue
					var h_off := (py * _helm_w + hx_off + px) * 4
					if _helm_bytes[h_off + 3] == 0: continue
					var hs := _helm_bytes[h_off]
					if hs == 0: continue
					var d_off := (dst_row + rx) * 4
					if hs == 1:
						out_bytes[d_off] = OUTLINE_R
						out_bytes[d_off + 1] = OUTLINE_G
						out_bytes[d_off + 2] = OUTLINE_B
					else:
						var lidx := ((int(_helm_bytes[h_off + 1]) * 7 + 127) >> 8) * 3
						out_bytes[d_off] = bronze_b[lidx]
						out_bytes[d_off + 1] = bronze_b[lidx + 1]
						out_bytes[d_off + 2] = bronze_b[lidx + 2]
					out_bytes[d_off + 3] = 255
					z_buf[dst_row + rx] = 5

	# 3. Shield (undistorted, anchored to warped shield center, with tier emblems)
	if bool(shld_d["visible"]):
		var sbox: Array = fm.get("sbox", [0, 0, -1, -1])
		if int(sbox[2]) >= int(sbox[0]):
			var raw_sx: float = float(shld_d["cx"])
			var raw_sy: float = float(shld_d["cy"])
			var sdx := int(round(bcx + (raw_sx - bcx) * wx - raw_sx))
			var sdy := int(round(ay + (raw_sy - ay) * hy - raw_sy))
			var sy0 := maxi(poy, int(sbox[1]))
			var sy1 := mini(p_y1 - 1, int(sbox[3]))
			var sx0 := maxi(pox, int(sbox[0]))
			var sx1 := mini(p_x1 - 1, int(sbox[2]))
			out_x0 = mini(out_x0, maxi(0, sx0 + sdx))
			out_y0 = mini(out_y0, maxi(0, sy0 + sdy))
			out_x1 = maxi(out_x1, mini(fw - 1, sx1 + sdx))
			out_y1 = maxi(out_y1, mini(fh - 1, sy1 + sdy))
			for ly in range(sy0, sy1 + 1):
				var ny := ly + sdy
				if ny < 0 or ny >= fh: continue
				var src_row := (py0 + ly - poy) * _atlas_w + px0 - pox
				var dst_row := ny * fw
				for lx in range(sx0, sx1 + 1):
					var s_off := (src_row + lx) * 4
					if _atlas_bytes[s_off + 3] == 0 or _atlas_bytes[s_off] != 7: continue
					var nx := lx + sdx
					if nx < 0 or nx >= fw: continue
					var code := _atlas_bytes[s_off + 2]
					var lidx := ((int(_atlas_bytes[s_off + 1]) * 7 + 127) >> 8) * 3
					var ramp := sh_field_b
					if code >= 190:
						ramp = bronze_b
					elif tier >= 1 and code == 160:
						ramp = bronze_b
					elif tier >= 2 and code == 100:
						ramp = gold_b if tier == 3 else silver_b
					var d_off := (dst_row + nx) * 4
					out_bytes[d_off] = ramp[lidx]
					out_bytes[d_off + 1] = ramp[lidx + 1]
					out_bytes[d_off + 2] = ramp[lidx + 2]
					out_bytes[d_off + 3] = 255
					z_buf[dst_row + nx] = 7

	# 4. Weapon (undistorted, anchored to warped hilt)
	if bool(weap_d["visible"]):
		var raw_hx: float = float(weap_d["hx"])
		var raw_hy: float = float(weap_d["hy"])
		# Job 95: on full-extension thrust frames where a stray mask pixel pulls raw_hx
		# back (making length > 1.15 * ref_len), anchor the hilt ref_len behind the blade tip.
		var raw_len: float = float(weap_d["length"])
		var eff_hx := raw_hx
		var eff_hy := raw_hy
		var eff_len := raw_len
		if raw_len > ref_len * 1.15:
			var a_rad := deg_to_rad(float(weap_d["angle_deg"]))
			eff_hx = raw_hx + cos(a_rad) * (raw_len - ref_len)
			eff_hy = raw_hy + sin(a_rad) * (raw_len - ref_len)
			eff_len = ref_len
		var w_hx := bcx + (eff_hx - bcx) * wx
		var w_hy := ay + (eff_hy - ay) * hy
		# Some source metadata points away from the drawn sword. Attach replacement
		# swords to the hand and tip actually drawn in the wind-up frames.
		if weap_style != "pompeii" and WINDUP_SWORD_PIXELS.has(fi):
			var sword: Array = WINDUP_SWORD_PIXELS[fi]
			var hand: Vector2 = sword[0]
			var end: Vector2 = sword[1]
			eff_hx = hand.x
			eff_hy = hand.y
			w_hx = bcx + (hand.x - bcx) * wx
			w_hy = ay + (hand.y - ay) * hy
			var replacement_end := _replacement_weapon_tip(weap_idx)
			eff_len = hand.distance_to(end) * ref_len / maxf(1.0, replacement_end.x - whx) if replacement_end.is_finite() else end.distance_to(hand)
			weapon_angle_override = (end - hand).angle()
		if weap_style == "pompeii":
			var wbox: Array = fm.get("wbox", [0, 0, -1, -1])
			if int(wbox[2]) >= int(wbox[0]):
				var dx := int(round(w_hx - eff_hx))
				var dy := int(round(w_hy - eff_hy))
				var wy0_b := maxi(poy, int(wbox[1]))
				var wy1_b := mini(p_y1 - 1, int(wbox[3]))
				var wx0_b := maxi(pox, int(wbox[0]))
				var wx1_b := mini(p_x1 - 1, int(wbox[2]))
				out_x0 = mini(out_x0, maxi(0, wx0_b + dx))
				out_y0 = mini(out_y0, maxi(0, wy0_b + dy))
				out_x1 = maxi(out_x1, mini(fw - 1, wx1_b + dx))
				out_y1 = maxi(out_y1, mini(fh - 1, wy1_b + dy))
				for ly in range(wy0_b, wy1_b + 1):
					var ny := ly + dy
					if ny < 0 or ny >= fh: continue
					var src_row := (py0 + ly - poy) * _atlas_w + px0 - pox
					var dst_row := ny * fw
					for lx in range(wx0_b, wx1_b + 1):
						var s_off := (src_row + lx) * 4
						if _atlas_bytes[s_off + 3] == 0 or _atlas_bytes[s_off] != 8: continue
						var nx := lx + dx
						if nx < 0 or nx >= fw: continue
						var lidx := ((int(_atlas_bytes[s_off + 1]) * 7 + 127) >> 8) * 3
						var d_off := (dst_row + nx) * 4
						out_bytes[d_off] = steel_b[lidx]
						out_bytes[d_off + 1] = steel_b[lidx + 1]
						out_bytes[d_off + 2] = steel_b[lidx + 2]
						out_bytes[d_off + 3] = 255
						z_buf[dst_row + nx] = 8
		else:
			var ang := weapon_angle_override if not is_nan(weapon_angle_override) else deg_to_rad(float(weap_d["angle_deg"]))
			var ca := cos(ang)
			var sa := sin(ang)
			var len_ratio := clampf(eff_len / ref_len, 0.50, 1.10)
			var inv_len := 1.0 / len_ratio
			var wy0 := weap_idx * wh
			var rad := int(ceil(float(ww) * len_ratio + float(wh) * 0.6))
			var y_min := maxi(0, int(floor(w_hy)) - rad)
			var y_max := mini(fh - 1, int(ceil(w_hy)) + rad)
			var x_min := maxi(0, int(floor(w_hx)) - rad)
			var x_max := mini(fw - 1, int(ceil(w_hx)) + rad)
			out_x0 = mini(out_x0, x_min)
			out_y0 = mini(out_y0, y_min)
			out_x1 = maxi(out_x1, x_max)
			out_y1 = maxi(out_y1, y_max)
			for ry in range(y_min, y_max + 1):
				var dy_w := float(ry) - w_hy
				var dst_row := ry * fw
				for rx in range(x_min, x_max + 1):
					var dx_w := float(rx) - w_hx
					var lx_p := (dx_w * ca + dy_w * sa) * inv_len
					var ly_p := -dx_w * sa + dy_w * ca
					var px := int(round(lx_p + whx))
					var py := int(round(ly_p + why))
					if px < 0 or px >= ww or py < 0 or py >= wh: continue
					var w_off := ((wy0 + py) * _weap_w + px) * 4
					if _weap_bytes[w_off + 3] == 0: continue
					var ws := _weap_bytes[w_off]
					if ws == 0: continue
					if z_buf[dst_row + rx] == 2 and (dx_w * dx_w + dy_w * dy_w) < hand_occ_r2:
						continue
					var d_off := (dst_row + rx) * 4
					if ws == 1:
						out_bytes[d_off] = OUTLINE_R
						out_bytes[d_off + 1] = OUTLINE_G
						out_bytes[d_off + 2] = OUTLINE_B
					else:
						var lidx := ((int(_weap_bytes[w_off + 1]) * 7 + 127) >> 8) * 3
						var ramp := steel_b if ws == 8 else (bronze_b if ws == 9 else skin_b)
						out_bytes[d_off] = ramp[lidx]
						out_bytes[d_off + 1] = ramp[lidx + 1]
						out_bytes[d_off + 2] = ramp[lidx + 2]
					out_bytes[d_off + 3] = 255
					z_buf[dst_row + rx] = 8
	# 5. Crisp 1px pixel-art outer outline around final silhouette
	var ox0 := maxi(1, out_x0 - 1)
	var oy0 := maxi(1, out_y0 - 1)
	var ox1 := mini(fw - 2, out_x1 + 1)
	var oy1 := mini(fh - 2, out_y1 + 1)
	for ly in range(oy0, oy1 + 1):
		var dst_row := ly * fw
		for lx in range(ox0, ox1 + 1):
			if z_buf[dst_row + lx] != 0: continue
			if z_buf[dst_row + lx - 1] != 0 or z_buf[dst_row + lx + 1] != 0 or z_buf[dst_row - fw + lx] != 0 or z_buf[dst_row + fw + lx] != 0:
				var d_off := (dst_row + lx) * 4
				out_bytes[d_off] = OUTLINE_R
				out_bytes[d_off + 1] = OUTLINE_G
				out_bytes[d_off + 2] = OUTLINE_B
				out_bytes[d_off + 3] = 255

	var out_img := Image.create_from_data(fw, fh, false, Image.FORMAT_RGBA8, out_bytes)
	var tex := ImageTexture.create_from_image(out_img)
	(_frame_cache[key] as Dictionary)[fi] = tex
	return tex


static func get_frame_flash_texture(cfg: Dictionary, frame_idx: int) -> Texture2D:
	if not ensure_loaded():
		return null
	var frames_arr: Array = _meta["frames"]
	var fi := clampi(frame_idx, 0, frames_arr.size() - 1)
	var key := config_key(cfg)
	if _flash_frame_cache.has(key):
		var fl_dict: Dictionary = _flash_frame_cache[key]
		if fl_dict.has(fi):
			return fl_dict[fi]
	var base_tex := get_frame_texture(cfg, fi)
	if base_tex == null:
		return null
	var img := base_tex.get_image()
	var rgba_bytes := img.get_data()
	var fbytes := PackedByteArray()
	fbytes.resize(rgba_bytes.size())
	var i := 0
	var n := rgba_bytes.size()
	while i < n:
		if rgba_bytes[i + 3] > 0:
			fbytes[i] = 255
			fbytes[i + 1] = 255
			fbytes[i + 2] = 255
			fbytes[i + 3] = 255
		i += 4
	var fimg := Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, fbytes)
	var ftex := ImageTexture.create_from_image(fimg)
	(_flash_frame_cache[key] as Dictionary)[fi] = ftex
	return ftex


## Backwards-compatible entry point: returns lazily composited guard frame (0).
static func get_texture(cfg: Dictionary) -> Texture2D:
	return get_frame_texture(cfg, 0)


static func get_flash_texture(cfg: Dictionary) -> Texture2D:
	return get_frame_flash_texture(cfg, 0)


static func get_cache_stats() -> Dictionary:
	var cached_frames := 0
	var cached_flash := 0
	for k in _frame_cache.keys():
		cached_frames += (_frame_cache[k] as Dictionary).size()
	for k in _flash_frame_cache.keys():
		cached_flash += (_flash_frame_cache[k] as Dictionary).size()
	var fw: int = int(_meta.get("frame_w", 240))
	var fh: int = int(_meta.get("frame_h", 216))
	var frame_bytes := fw * fh * 4
	var source_bytes := _atlas_bytes.size() + _helm_bytes.size() + _weap_bytes.size()
	return {
		"configs": _frame_cache.size(),
		"frames": cached_frames,
		"flash_frames": cached_flash,
		"frame_kb": int(round(float(frame_bytes) / 1024.0)),
		"cached_mb": snappedf(float((cached_frames + cached_flash) * frame_bytes) / (1024.0 * 1024.0), 0.01),
		"source_mb": snappedf(float(source_bytes) / (1024.0 * 1024.0), 0.01),
		"atlas_size": Vector2i(_atlas_w, _atlas_h),
	}


static func frame_rect(_frame_idx: int) -> Rect2:
	if not ensure_loaded():
		return Rect2(0, 0, 240, 216)
	return Rect2(0, 0, float(_meta["frame_w"]), float(_meta["frame_h"]))


static func anchor() -> Vector2:
	if not ensure_loaded():
		return Vector2(120.0, 201.0)
	var a: Array = _meta["anchor"]
	return Vector2(float(a[0]), float(a[1]))


static func frame_size() -> Vector2:
	if not ensure_loaded():
		return Vector2(240.0, 216.0)
	return Vector2(float(_meta["frame_w"]), float(_meta["frame_h"]))


static func move_frame(move_name: String, t: float, loop := false) -> int:
	if not ensure_loaded():
		return 0
	var moves: Dictionary = _meta["moves"]
	if not moves.has(move_name):
		return 0
	var md: Dictionary = moves[move_name]
	var start: int = int(md["start"])
	var cnt: int = int(md["count"])
	if cnt <= 1:
		return start
	if loop:
		var phase := fposmod(t, 1.0)
		return start + clampi(int(floor(phase * float(cnt))), 0, cnt - 1)
	return start + clampi(int(round(clampf(t, 0.0, 1.0) * float(cnt - 1))), 0, cnt - 1)


## Job 96 review: the modular attack strips play the cocked wind-up pose only at
## the very start, so by mid wind-up the weapon was already extended and the tell
## read as a strike. Hold the cocked frames across the wind-up, then play the
## strike and recovery frames over the rest of the move. Visual only.
##
## Job 100: the held cocked frame is kept (the tell stays readable), but the
## frames are now spread over the attack's own phases instead of freezing one
## frame for the whole wind-up and rushing the rest through active + recovery:
##   lead-in   early pull-back: guard -> in-between -> cocked pose
##   cocked    held from early in the pull-back until ATTACK_EXTEND_START of the wind-up
##   extend    last part of the wind-up (the strike): cocked -> full extension,
##             reaching full extension exactly when the hit becomes active
##   active    full extension held / follow-through
##   recovery  weapon returns to guard, ending on the guard frame
## Frame lists are local indices into each move strip, chosen by inspecting the frames.
const WINDUP_COCKED := {
	"high_stab": [2, 2],      ## Job 97: frame 2 (v2 f15) raises the gladius overhead cleanly.
	"low_thrust": [2, 3],     ## Job 97: frames 2..3 (v2 f12..13) draw the gladius back low at hip height.
	"shield_press": [2, 3],   ## Frames 2..3 draw the gladius back behind the scutum.
}

const WINDUP_FULL_COCKED_FRAC := 0.10 ## ASSUMED (Job 98 follow-up): reach the fully cocked frame early and hold it.

## Job 100 (ASSUMED): fraction of the wind-up at which the held cocked pose starts
## moving into the strike. The body tell stays pulled back until 88% of the
## wind-up, so the arm starts forward a little earlier and the blade is fully
## extended when the hit becomes active.
const ATTACK_EXTEND_START := 0.72
const LEAD_IN_S := 0.05            ## ASSUMED (Job 100): lead-in length before the cocked pose.

const ATTACK_PLAY := {
	# 32 guard, 33 raising, 34-36 overhead cocked (35 was skipped on purpose in
	# Job 96 because the old frame 35 thrust forward; the Job 97 redo frame 35 is
	# a clean cocked pose, so it is used again), 37-40 thrust, 41-42 extended,
	# 43-45 return to guard.
	"high_stab": {"lead": [0, 1], "cock": [2, 3, 4], "extend": [5, 6, 7, 8], "active": [8, 9, 10], "recover": [11, 12, 13]},
	# 46 guard, 47 lowering, 48-49 drawn back low, 50-57 low thrust extended
	# (49 -> 50 is one big step in the source strip, so the cocked 49 is kept
	# until the hit becomes active), 58-59 return to guard.
	"low_thrust": {"lead": [0, 1], "cock": [2, 3], "extend": [3], "active": [4, 5, 6, 7, 8, 9, 10, 11], "recover": [12, 13]},
	# 76 guard, 77 crouching, 78-79 shield pushed forward and sword drawn back,
	# 80-82 press, 83-87 return to guard.
	"shield_press": {"lead": [0, 1], "cock": [2, 3], "extend": [4, 5, 6], "active": [6], "recover": [7, 8, 9, 10, 11]},
}


static func _seq_pick(seq: Array, u: float) -> int:
	var n := seq.size()
	if n <= 1:
		return int(seq[0]) if n == 1 else 0
	return int(seq[clampi(int(floor(clampf(u, 0.0, 1.0) * float(n))), 0, n - 1)])


static func _attack_frame(fighter: Fighter, mv: String, total: float, windup_override := -1.0) -> int:
	var md: Dictionary = _meta["moves"][mv]
	var start: int = int(md["start"])
	var windup := windup_override
	var pullback := -1.0
	var active := 0.0
	if windup < 0.0:
		var data: Dictionary = fighter.current_attack_timing()
		windup = float(data["windup"])
		pullback = float(data["pullback"])
		active = float(data["active"])
	else:
		# Shield press: the rush after the wind-up is its "active" part.
		active = maxf(total - windup - (Fighter.CHARGE_RECOVERY / maxf(float(fighter.skill), 0.5) + float(fighter._attack_extra_recovery)), 0.0)
	var play: Dictionary = ATTACK_PLAY[mv]
	var st: float = fighter._state_time
	# Lead-in lasts about 3 frames at 60 fps so the guard and in-between frames
	# are actually seen, but never more than ~45% of the pull-back.
	var cocked_at := LEAD_IN_S
	if pullback > 0.0:
		cocked_at = minf(cocked_at, 0.45 * pullback)
	cocked_at = minf(cocked_at, 0.2 * windup)
	var extend_at := maxf(ATTACK_EXTEND_START * windup, cocked_at + 0.001)
	if st < windup:
		if st < cocked_at:
			return start + _seq_pick(play["lead"], st / maxf(cocked_at, 0.001))
		if st < extend_at:
			return start + _seq_pick(play["cock"], (st - cocked_at) / maxf(extend_at - cocked_at, 0.001))
		return start + _seq_pick(play["extend"], (st - extend_at) / maxf(windup - extend_at, 0.001))
	if st < windup + active:
		return start + _seq_pick(play["active"], (st - windup) / maxf(active, 0.001))
	var rec := maxf(total - windup - active, 0.001)
	return start + _seq_pick(play["recover"], (st - windup - active) / rec)


static func _base_frame_index_for(fighter: Fighter) -> int:
	if not ensure_loaded():
		return 0
	if fighter.victory_pose and fighter.state != Fighter.State.DEAD:
		return move_frame("victory", 1.0)
	# Job 99: the modular appeal frames show a standing fighter. Keep the
	# approved fall animation and its final lying frame throughout the verdict.
	if fighter.state == Fighter.State.DEAD:
		return move_frame("fall", clampf(fighter._state_time / 0.55, 0.0, 1.0))
	if fighter.appeal_pose:
		return move_frame("fall", 1.0)
	match fighter.state:
		Fighter.State.DEAD:
			var t_fall := clampf(fighter._state_time / 0.55, 0.0, 1.0)
			return move_frame("fall", t_fall)
		Fighter.State.DODGE:
			var t_dodge := clampf(fighter._state_time / maxf(Fighter.DODGE_TIME, 0.05), 0.0, 1.0)
			return move_frame("back_step", t_dodge)
		Fighter.State.HURT:
			var t_hurt := clampf(fighter._state_time / maxf(fighter._hurt_duration, 0.05), 0.0, 1.0)
			return move_frame("hurt", t_hurt)
		Fighter.State.SPECIAL:
			var total_sp: float = Fighter.CHARGE_WINDUP + float(fighter._charge_rush_time()) + Fighter.CHARGE_RECOVERY / maxf(float(fighter.skill), 0.5) + float(fighter._attack_extra_recovery)
			return _attack_frame(fighter, "shield_press", total_sp, Fighter.CHARGE_WINDUP)
		Fighter.State.BLOCK:
			var mv := "block_low" if fighter.block_height == Fighter.AttackKind.LOW else "block_high"
			var t_blk := clampf(fighter._block_age / 0.14, 0.0, 0.65)
			return move_frame(mv, t_blk)
		Fighter.State.ATTACK:
			var data: Dictionary = fighter.current_attack_timing()
			var total_atk: float = maxf(float(data["windup"]) + float(data["active"]) + float(data["recovery"]), 0.1)
			var mv := "low_thrust" if fighter._current_attack == Fighter.AttackKind.LOW else "high_stab"
			return _attack_frame(fighter, mv, total_atk)
		Fighter.State.WALK:
			var fwd: bool = (fighter._walk_anim_dir * float(fighter.facing) > 0.0)
			var wv: Dictionary = _vis.get(fighter.get_instance_id(), {})
			return move_frame("advance" if fwd else "retreat", _walk_phase(fighter, wv), true)
		_:
			if fighter.get("_get_up_timer") != null and float(fighter._get_up_timer) > 0.0:
				var t_up := 1.0 - clampf(float(fighter._get_up_timer) / 0.65, 0.0, 1.0)
				return move_frame("get_up", t_up)
			# P3 (Job 95): slower, heavier breathing cadence when fatigued.
			var fat := fighter._physique_fatigue_level()
			var breath_rate := lerpf(0.55, 0.28, clampf((fat - 0.25) / 0.75, 0.0, 1.0))
			return move_frame("idle", fighter._breathe_time * breath_rate, true)


## Job 100: smoother transitions between moves. Visual only: the combat state,
## input and timing are never changed or delayed, and hurt / fall / get-up are
## never delayed. When the fighter returns to idle or walk from an attack,
## signature, block or back-step, the picture:
##   1. plays a few brief existing in-between frames (the rest of that move's
##      own return-to-guard frames, e.g. the shield lowering after a block), and
##   2. enters the idle breathing or walk cycle on the frame whose pose is
##      closest to the pose just shown, instead of cutting to whatever frame the
##      cycle happens to be on.
## Any new action (attack, block, hurt, fall, ...) cancels the in-between frames
## at once. The closest-pose table is precomputed from the default atlas frames.
const BRIDGE_FRAME_S := 0.04      ## ASSUMED: seconds per in-between frame (~2-3 frames at 60 fps).
const BRIDGE_MAX_FRAMES := 3

## For every atlas frame: [closest idle frame, closest advance frame, closest retreat frame].
const CLOSEST_POSE := [
	0, 8, 20, 1, 8, 20, 2, 15, 20, 3, 19, 30, 4, 8, 20, 5, 19, 20, 6, 19, 30, 7, 19, 20, 0, 8, 20, 2, 9, 27, 3, 10, 31, 2, 11, 30, 3, 12, 31, 2, 13, 24, 3, 14, 31, 2, 15, 24, 6, 16, 31, 2, 17, 27, 3, 18, 31, 0, 19, 20, 0, 8, 20, 3, 10, 21, 2, 15, 22, 3, 10, 23, 2, 15, 24, 6, 17, 25, 3, 11, 26, 2, 17, 27, 3, 11, 28, 6, 17, 29, 6, 11, 30, 3, 10, 31, 0, 8, 20, 5, 19, 20, 7, 15, 20, 7, 15, 20, 7, 15, 20, 0, 8, 20, 0, 8, 20, 0, 8, 20, 0, 8, 20, 0, 8, 20, 0, 8, 20, 4, 8, 20, 0, 8, 20, 0, 8, 20, 0, 8, 20, 6, 19, 20, 3, 17, 26, 3, 10, 31, 1, 8, 20, 1, 8, 20, 1, 8, 20, 1, 8, 20, 1, 8, 20, 1, 8, 20, 1, 8, 20, 1, 8, 20, 6, 19, 20, 0, 8, 20, 0, 8, 20, 0, 8, 20, 0, 19, 20, 5, 8, 20, 5, 8, 20, 5, 8, 20, 0, 19, 20, 0, 8, 20, 0, 8, 20, 3, 19, 30, 3, 19, 30, 3, 11, 30, 3, 11, 30, 3, 11, 30, 3, 19, 21, 0, 8, 20, 0, 8, 20, 1, 8, 20, 6, 18, 31, 6, 17, 29, 6, 16, 27, 7, 16, 22, 2, 15, 22, 2, 17, 25, 4, 19, 20, 5, 19, 20, 0, 8, 20, 0, 8, 20, 0, 8, 20, 0, 8, 20, 0, 19, 20, 2, 8, 20, 0, 8, 20, 0, 8, 20, 0, 8, 20, 0, 8, 20, 0, 19, 20, 0, 8, 20, 0, 8, 20, 0, 8, 20, 6, 11, 28, 3, 12, 21, 6, 18, 31, 6, 16, 31, 6, 11, 31, 3, 11, 28, 0, 8, 20, 0, 8, 20, 0, 8, 20, 0, 8, 20, 1, 8, 20, 1, 11, 30, 3, 11, 30, 4, 11, 30, 1, 8, 30, 1, 19, 20, 1, 19, 20, 3, 8, 30, 3, 19, 21, 3, 19, 23, 3, 19, 27, 3, 19, 31, 3, 19, 27, 3, 19, 27, 3, 19, 27, 3, 19, 31, 3, 19, 21, 3, 19, 21, 3, 19, 21, 7, 8, 20, 3, 10, 31, 3, 10, 21, 3, 11, 21, 3, 10, 21, 3, 10, 21, 6, 17, 29, 2, 15, 20, 0, 8, 20, 5, 8, 20, 3, 8, 29, 5, 8, 20, 0, 8, 20,
]

## Per fighter visual memory (instance id -> Dictionary). Only read by drawing.
static var _vis: Dictionary = {}


static func _closest_pose(frame: int, column: int) -> int:
	if frame < 0 or frame * 3 + column >= CLOSEST_POSE.size():
		return -1
	return int(CLOSEST_POSE[frame * 3 + column])


## Remaining return-to-guard frames of the move the previous frame belongs to.
static func _bridge_frames(prev: int) -> Array:
	var tail: Array = []
	if prev >= 32 and prev <= 45:
		tail = [43, 44, 45]
	elif prev >= 46 and prev <= 59:
		tail = [58, 59]
	elif prev >= 60 and prev <= 67:
		tail = [66, 67] if prev >= 62 else []   ## shield lowering after a high block
	elif prev >= 68 and prev <= 75:
		tail = [74, 75] if prev >= 69 else []   ## shield rising back after a low block
	elif prev >= 76 and prev <= 87:
		tail = [84, 85, 86, 87]
	elif prev >= 88 and prev <= 97:
		tail = [96, 97]
	var out: Array = []
	for f in tail:
		if int(f) > prev:
			out.append(int(f))
	if out.size() > BRIDGE_MAX_FRAMES:
		out = out.slice(out.size() - BRIDGE_MAX_FRAMES)
	return out


static func _is_resting(fighter: Fighter) -> bool:
	if fighter.state != Fighter.State.IDLE and fighter.state != Fighter.State.WALK:
		return false
	if fighter.victory_pose or fighter.appeal_pose:
		return false
	if fighter.get("_get_up_timer") != null and float(fighter._get_up_timer) > 0.0:
		return false
	return true


static func _idle_phase(fighter: Fighter) -> float:
	var fat := fighter._physique_fatigue_level()
	var breath_rate := lerpf(0.55, 0.28, clampf((fat - 0.25) / 0.75, 0.0, 1.0))
	return fighter._breathe_time * breath_rate


## Job 100 follow-up: the modular walk frames follow the distance actually
## travelled instead of the fixed-rate _walk_anim_phase (which gameplay keeps).
## One full 12-frame cycle spans WALK_CYCLE_PX of travel. Measured from the
## source advance / retreat videos: the planted foot slides back ~20 screen px
## per advance step and ~22 px per retreat step, and the 12 sampled frames
## (every 6th video frame) cover ~5.6 advance / ~6.2 retreat steps.
const WALK_CYCLE_PX_ADVANCE := 113.0  ## measured (ASSUMED sampling)
const WALK_CYCLE_PX_RETREAT := 136.0  ## measured (ASSUMED sampling)

static func _walk_phase(fighter: Fighter, v: Dictionary) -> float:
	var fwd := _walk_forward(fighter)
	var dir := 1 if fwd else -1
	var x := fighter.position.x
	if not v.has("walk_x"):
		v["walk_x"] = x
		v["walk_phase"] = fposmod(fighter._walk_anim_phase, 1.0)
		v["walk_pdir"] = dir
	var dx := absf(x - float(v["walk_x"]))
	v["walk_x"] = x
	if fighter.state == Fighter.State.WALK and dx < 60.0:
		var cyc := WALK_CYCLE_PX_ADVANCE if fwd else WALK_CYCLE_PX_RETREAT
		v["walk_phase"] = fposmod(float(v["walk_phase"]) + dx / cyc, 1.0)
	return float(v["walk_phase"])


static func _walk_forward(fighter: Fighter) -> bool:
	return fighter._walk_anim_dir * float(fighter.facing) > 0.0


## Cycle frame for idle / walk, shifted so the cycle continues from the matched pose.
static func _rest_frame(fighter: Fighter, v: Dictionary) -> int:
	if fighter.state == Fighter.State.WALK:
		var fwd := _walk_forward(fighter)
		var mv := "advance" if fwd else "retreat"
		var md: Dictionary = _meta["moves"][mv]
		var cnt: int = int(md["count"])
		if int(v.get("walk_dir", 0)) != (1 if fwd else -1):
			# Direction changed: restart that cycle on the closest pose.
			var target := _closest_pose(int(v.get("shown", -1)), 1 if fwd else 2)
			var k := target - int(md["start"])
			var want := (float(k) + 0.5) / float(cnt)
			v["walk_off"] = want - fposmod(_walk_phase(fighter, v), 1.0)
			v["walk_dir"] = 1 if fwd else -1
		return move_frame(mv, _walk_phase(fighter, v) + float(v.get("walk_off", 0.0)), true)
	v["walk_dir"] = 0
	return move_frame("idle", _idle_phase(fighter) + float(v.get("idle_off", 0.0)), true)


static func _match_rest_pose(fighter: Fighter, v: Dictionary, pose: int) -> void:
	if fighter.state == Fighter.State.WALK:
		var fwd := _walk_forward(fighter)
		var md: Dictionary = _meta["moves"]["advance" if fwd else "retreat"]
		var target := _closest_pose(pose, 1 if fwd else 2)
		var k := target - int(md["start"])
		var want := (float(k) + 0.5) / float(int(md["count"]))
		v["walk_off"] = want - fposmod(_walk_phase(fighter, v), 1.0)
		v["walk_dir"] = 1 if fwd else -1
	else:
		var target := _closest_pose(pose, 0)
		var want := (float(target) + 0.5) / 8.0
		v["idle_off"] = want - fposmod(_idle_phase(fighter), 1.0)


## Job 100 follow-up: foot lock for the modular Murmillo (visual only).
## Measured on the default atlas frames (240x216 cells, anchor x 120): centre of
## the rear (left) foot and of the front (right) foot at sole level, and how far
## the front sole sits above the ground line (atlas px).
const FOOT_REAR_X := [
	65.5, 65.5, 65.5, 65.5, 65.5, 65.5, 65.5, 65.5, 65.5, 64.0, 73.0, 65.5, 69.5, 67.0, 64.0, 68.0, 61.0, 69.0, 61.0, 66.5, 65.5, 52.5, 81.0, 50.0, 76.0, 82.0, 55.5, 84.0, 57.0, 80.0, 61.5, 73.5, 65.5, 66.0, 64.0, 62.5, 61.5, 57.5, 50.0, 46.5, 45.0, 44.5, 45.0, 52.0, 63.5, 65.5, 65.5, 65.5, 63.0, 62.5, 43.5, 43.5, 43.5, 43.5, 43.5, 43.5, 43.5, 43.5, 50.5, 66.0, 65.5, 65.5, 62.0, 61.5, 61.5, 61.5, 64.5, 66.0, 65.5, 65.5, 65.5, 65.5, 65.5, 66.0, 66.0, 66.0, 65.5, 67.0, 50.0, 38.0, 38.0, 38.0, 38.5, 44.5, 59.5, 65.0, 65.5, 66.0, 65.5, 66.0, 66.0, 60.0, 60.0, 60.0, 60.0, 60.0, 66.0, 66.0, 65.5, 65.5, 67.0, 67.5, 67.5, 67.5, 67.0, 66.0, 66.0, 66.0,
]
const FOOT_FRONT_X := [
	151.5, 151.5, 151.5, 151.5, 151.5, 151.5, 151.5, 151.5, 151.5, 158.5, 163.0, 157.5, 168.0, 152.0, 171.5, 150.0, 171.0, 152.5, 171.0, 151.5, 152.0, 156.0, 129.5, 158.5, 146.5, 135.5, 156.5, 130.5, 156.5, 139.5, 157.0, 144.5, 151.5, 152.5, 152.0, 151.0, 151.0, 150.0, 148.0, 146.0, 144.0, 144.0, 144.0, 147.0, 151.0, 151.5, 151.5, 151.5, 150.0, 150.0, 147.0, 147.0, 147.0, 147.0, 147.0, 147.0, 147.0, 147.0, 147.0, 151.5, 151.5, 151.5, 152.0, 154.5, 154.0, 154.0, 152.5, 151.5, 151.5, 151.5, 152.5, 159.5, 159.5, 159.5, 151.5, 151.5, 152.0, 152.0, 149.0, 138.0, 138.0, 137.5, 136.5, 141.0, 146.0, 150.5, 152.0, 152.0, 151.5, 151.5, 152.5, 152.0, 151.5, 151.5, 151.5, 151.5, 151.5, 151.5, 152.0, 152.0, 159.5, 158.5, 157.5, 156.5, 156.0, 153.5, 151.5, 151.5,
]
const FOOT_FRONT_LIFT := [
	5, 5, 5, 5, 5, 5, 5, 5, 5, 11, 0, 7, 0, 7, 0, 7, 4, 7, 2, 5, 5, 0, 6, 0, 7, 3, 4, 5, 6, 3, 7, 1, 5, 7, 7, 7, 7, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 4, 4, 4, 4, 4, 4, 4, 4, 5, 5, 5, 5, 6, 7, 7, 7, 5, 5, 5, 5, 5, 4, 4, 4, 5, 5, 5, 5, 4, 4, 4, 4, 4, 6, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 7, 7, 7, 7, 7, 5, 5, 5,
]
const FOOT_GUARD_REAR := 65.5
const FOOT_GUARD_FRONT := 151.5
const FOOT_STEP_LIFT := 6        ## front sole this far above the ground = front foot stepping
const FOOT_RELEASE_RATE := 9.0   ## ASSUMED: 1/s, eases the walk lock back while a foot steps
const FOOT_IDLE_RELEASE_PX_S := 40.0 ## ASSUMED: slow glide back after stopping (px/s)

## Planted-foot drift of this frame relative to the guard stance, in local
## (facing) screen px. Positive = the planted foot is drawn further forward.
static func _foot_drift_local(frame: int, front: bool) -> float:
	if frame < 0 or frame >= FOOT_REAR_X.size():
		return 0.0
	var sc := Fighter.OPT3_SCALE / resolution_scale()
	if front:
		return (float(FOOT_FRONT_X[frame]) - FOOT_GUARD_FRONT) * sc
	return (float(FOOT_REAR_X[frame]) - FOOT_GUARD_REAR) * sc


## Horizontal offset (local, facing space) that replaces the whole-sprite
## swing / tell / block / hurt offsets for the modular Murmillo and keeps the
## planted foot on its spot on the sand. Never changes position.x.
##
## Planted moves (attack, signature, block, hurt, idle): cancel the rear foot's
## drift inside the drawn frames.
## Walking: the body moves in short steps separated by pauses. While a step is
## moving, the planted rear foot stays where the step started; when the step
## ends (the pause, or the walk ending) the offset is back to the plain drift
## compensation, so nothing is carried over and the feet never jump sideways
## while planted.
static func foot_lock_offset(fighter: Fighter, frame: int) -> float:
	var id := fighter.get_instance_id()
	if not _vis.has(id):
		_vis[id] = {"resting": _is_resting(fighter), "shown": frame, "bridge": [], "bridge_t": 0.0, "last_pf": Engine.get_physics_frames(), "idle_off": 0.0, "walk_off": 0.0, "walk_dir": 0}
	var v: Dictionary = _vis[id]
	var x := fighter.position.x
	var st := fighter.state
	var grounded_pose := st == Fighter.State.DEAD or fighter.appeal_pose or fighter.victory_pose
	if fighter.get("_get_up_timer") != null and float(fighter._get_up_timer) > 0.0:
		grounded_pose = true
	if grounded_pose or frame < 0 or frame >= FOOT_REAR_X.size():
		v["step_on"] = false
		return 0.0
	var drift := -_foot_drift_local(frame, false)
	var dx := 0.0
	if v.has("step_prev_x"):
		dx = x - float(v["step_prev_x"])
	v["step_prev_x"] = x
	if st != Fighter.State.WALK:
		v["walk_lock_on"] = false
		return drift
	# Walking: while the same walk frame is shown, cancel the body's travel so
	# both feet stay on their spot, including through the pause between steps.
	# When the drawn frame changes, the new pose is the step, so the offset
	# returns to 0 on that frame instead of snapping later while feet are planted.
	if not bool(v.get("walk_lock_on", false)) or int(v.get("walk_lock_frame", -1)) != frame:
		v["walk_lock_on"] = true
		v["walk_lock_frame"] = frame
		v["walk_lock_x"] = x
		return 0.0
	return float(v["walk_lock_x"]) - x


static func frame_index_for(fighter: Fighter) -> int:
	var base := _base_frame_index_for(fighter)
	if not _loaded:
		return base
	var id := fighter.get_instance_id()
	var resting := _is_resting(fighter)
	if not _vis.has(id):
		if _vis.size() > 64:
			_vis.clear()
		_vis[id] = {"resting": resting, "shown": base, "bridge": [], "bridge_t": 0.0, "last_pf": Engine.get_physics_frames(), "idle_off": 0.0, "walk_off": 0.0, "walk_dir": 0}
		return base
	var v: Dictionary = _vis[id]
	var pf := Engine.get_physics_frames()
	var dt := 0.0
	if pf != int(v["last_pf"]):
		dt = float(pf - int(v["last_pf"])) / float(Engine.physics_ticks_per_second)
		v["last_pf"] = pf
	var was_resting: bool = bool(v["resting"])
	var prev_shown: int = int(v["shown"])
	var out := base
	if not resting:
		# Any action cancels the in-between frames and is shown immediately.
		v["bridge"] = []
		v["resting"] = false
		v["shown"] = out
		return out
	if not was_resting:
		v["bridge"] = _bridge_frames(prev_shown)
		v["bridge_t"] = 0.0
		v["resting"] = true
		if (v["bridge"] as Array).is_empty():
			_match_rest_pose(fighter, v, prev_shown)
	var bridge: Array = v["bridge"]
	if not bridge.is_empty():
		v["bridge_t"] = float(v["bridge_t"]) + dt
		var bi := int(floor(float(v["bridge_t"]) / BRIDGE_FRAME_S))
		if bi < bridge.size():
			out = int(bridge[bi])
			v["shown"] = out
			return out
		v["bridge"] = []
		_match_rest_pose(fighter, v, int(bridge[bridge.size() - 1]))
	elif was_resting and fighter.state == Fighter.State.IDLE and int(v.get("prev_state", -1)) == Fighter.State.WALK:
		# Walk -> idle: continue breathing from the closest idle pose.
		_match_rest_pose(fighter, v, prev_shown)
	elif was_resting and fighter.state == Fighter.State.WALK and int(v.get("prev_state", -1)) == Fighter.State.IDLE:
		var fwd := _walk_forward(fighter)
		var md: Dictionary = _meta["moves"]["advance" if fwd else "retreat"]
		var target := _closest_pose(prev_shown, 1 if fwd else 2)
		var want := (float(target - int(md["start"])) + 0.5) / float(int(md["count"]))
		v["walk_off"] = want - fposmod(_walk_phase(fighter, v), 1.0)
		v["walk_dir"] = 1 if fwd else -1
	v["prev_state"] = fighter.state
	out = _rest_frame(fighter, v)
	v["shown"] = out
	return out


# [hand, blade tip] measured on the default sword pixels of each source frame.
const WINDUP_SWORD_PIXELS := {
	32: [Vector2(90, 128), Vector2(144, 114)],  ## approved high_stab 0
	34: [Vector2(104, 96), Vector2(165, 93)],  ## approved high_stab 2
	35: [Vector2(103, 95), Vector2(165, 95)],  ## approved high_stab 3
	47: [Vector2(82, 131), Vector2(144, 114)],
	48: [Vector2(106, 122), Vector2(55, 92)],   ## Follow-up: blade points up and back; tip is the upper-left end.
	49: [Vector2(102, 112), Vector2(68, 88)],   ## Follow-up: tip is the upper-left end, not the hilt.
	78: [Vector2(66, 115), Vector2(117, 149)],
	79: [Vector2(55, 116), Vector2(106, 151)],
	# Follow-up: frames where the tracked sword metadata pointed away from the drawn
	# sword, so swapped swords floated off the hand. [hand, blade tip] read from the
	# default sword drawn in each frame.
	14: [Vector2(92, 118), Vector2(32, 122)],
	15: [Vector2(98, 112), Vector2(36, 128)],
	41: [Vector2(165, 90), Vector2(218, 90)],  ## approved high_stab 9
	42: [Vector2(162, 91), Vector2(216, 89)],  ## approved high_stab 10
	63: [Vector2(86, 129), Vector2(143, 116)],  ## approved block_high 3
	64: [Vector2(86, 129), Vector2(142, 116)],  ## approved block_high 4
	65: [Vector2(86, 129), Vector2(142, 116)],  ## approved block_high 5
	66: [Vector2(89, 128), Vector2(144, 114)],  ## approved block_high 6

	# Approved redo frames: hand and tip of the sword drawn in the new frames,
	# so swapped gladii stay on the drawn blade.
	33: [Vector2(102, 110), Vector2(161, 96)],  ## high_stab 1
	36: [Vector2(104, 95), Vector2(165, 95)],
	37: [Vector2(111, 97), Vector2(174, 95)],
	38: [Vector2(135, 93), Vector2(203, 91)],
	39: [Vector2(157, 91), Vector2(215, 89)],
	40: [Vector2(165, 90), Vector2(218, 90)],
	43: [Vector2(136, 103), Vector2(194, 89)],
	44: [Vector2(102, 121), Vector2(158, 100)],
	45: [Vector2(91, 127), Vector2(145, 113)],
	60: [Vector2(89, 128), Vector2(144, 115)],
	61: [Vector2(90, 128), Vector2(144, 114)],
	62: [Vector2(89, 128), Vector2(143, 114)],
	67: [Vector2(90, 128), Vector2(144, 115)],
	108: [Vector2(89, 128), Vector2(144, 115)],
	109: [Vector2(89, 129), Vector2(144, 116)],
	110: [Vector2(89, 132), Vector2(144, 116)],
	111: [Vector2(89, 140), Vector2(142, 122)],
	112: [Vector2(85, 151), Vector2(138, 132)],
	113: [Vector2(80, 160), Vector2(135, 141)],
	114: [Vector2(77, 169), Vector2(131, 149)],
	115: [Vector2(78, 178), Vector2(131, 157)],
	116: [Vector2(80, 188), Vector2(132, 168)],
	117: [Vector2(93, 190), Vector2(144, 199)],  ## fall 9, blade points left
	118: [Vector2(110, 194), Vector2(159, 199)],
	119: [Vector2(120, 195), Vector2(169, 195)],
	120: [Vector2(127, 195), Vector2(176, 199)],
	121: [Vector2(130, 193), Vector2(177, 196)],
	122: [Vector2(130, 195), Vector2(177, 198)],
	123: [Vector2(130, 195), Vector2(177, 198)],
	124: [Vector2(130, 195), Vector2(177, 198)],
	125: [Vector2(128, 194), Vector2(177, 197)],
	126: [Vector2(121, 191), Vector2(171, 176)],
	127: [Vector2(102, 192), Vector2(151, 179)],
	128: [Vector2(90, 191), Vector2(143, 185)],
	129: [Vector2(86, 192), Vector2(138, 189)],
	130: [Vector2(108, 175), Vector2(159, 184)],
	131: [Vector2(113, 169), Vector2(166, 175)],
	132: [Vector2(107, 163), Vector2(157, 168)],
	133: [Vector2(120, 154), Vector2(173, 153)],
	134: [Vector2(121, 140), Vector2(175, 136)],
	135: [Vector2(106, 123), Vector2(160, 116)],
	136: [Vector2(89, 125), Vector2(144, 112)],
	137: [Vector2(89, 128), Vector2(144, 115)],
}

static func _replacement_weapon_tip(weap_idx: int) -> Vector2:
	if _replacement_tip_cache.has(weap_idx):
		return _replacement_tip_cache[weap_idx]
	var wc: Array = _meta["weapon_cell"]
	var ww: int = int(wc[0])
	var wh: int = int(wc[1])
	var why: float = float((_meta["weapon_hilt"] as Array)[1])
	var best := Vector2.INF
	for y in wh:
		for x in ww:
			var off := ((weap_idx * wh + y) * _weap_w + x) * 4
			if off + 3 >= _weap_bytes.size():
				continue
			if _weap_bytes[off + 3] == 0 or _weap_bytes[off] == 0:
				continue
			if not best.is_finite() or x > best.x or (x == int(best.x) and absf(y - why) < absf(best.y - why)):
				best = Vector2(x, y)
	return best

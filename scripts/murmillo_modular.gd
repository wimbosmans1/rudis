class_name MurmilloModular
extends RefCounted

## Modular video-animated Murmillo sprite compositor & frame mapper (Free Play).
## Composites layered marker-coded frames once per configuration using tight
## per-slot bounding boxes and caches the resulting ImageTexture in a small LRU
## cache for iPhone memory safety.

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

static var _tex_cache: Dictionary = {}
static var _raw_cache: Dictionary = {}
static var _flash_cache: Dictionary = {}
static var _cache_order: Array[String] = []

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


static func ensure_loaded() -> bool:
	if _loaded:
		return _atlas_img != null and not _meta.is_empty()
	_loaded = true
	var parsed = null
	if ResourceLoader.exists(META_PATH):
		var jres := load(META_PATH) as JSON
		if jres != null:
			parsed = jres.data
	if parsed == null and FileAccess.file_exists(META_PATH):
		parsed = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	_meta = parsed

	_atlas_img = _load_rgba_image(ATLAS_PATH)
	_helm_img = _load_rgba_image(HELMETS_PATH)
	_weap_img = _load_rgba_image(WEAPONS_PATH)
	if _atlas_img == null or _helm_img == null or _weap_img == null:
		return false
	_atlas_w = _atlas_img.get_width()
	_atlas_h = _atlas_img.get_height()
	_atlas_bytes = _atlas_img.get_data()
	_helm_w = _helm_img.get_width()
	_helm_bytes = _helm_img.get_data()
	_weap_w = _weap_img.get_width()
	_weap_bytes = _weap_img.get_data()
	return true


static func _load_rgba_image(res_path: String) -> Image:
	var img: Image = null
	if ResourceLoader.exists(res_path):
		var tex := load(res_path) as Texture2D
		if tex != null:
			img = tex.get_image()
	if img == null:
		img = Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img == null:
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img = img.duplicate() as Image
		img.convert(Image.FORMAT_RGBA8)
	return img


static func config_key(cfg: Dictionary) -> String:
	var tc: Color = cfg.get("team_color", Color(0.78, 0.16, 0.14))
	return "%s|%s|%s|%s|%d|%d|%02x%02x%02x" % [
		str(cfg.get("height", "average")),
		str(cfg.get("weight", "athletic")),
		str(cfg.get("helmet", "pompeii")),
		str(cfg.get("weapon", "pompeii")),
		clampi(int(cfg.get("tier", 1)), 0, 3),
		1 if bool(cfg.get("plume", true)) else 0,
		int(round(tc.r * 255.0)),
		int(round(tc.g * 255.0)),
		int(round(tc.b * 255.0)),
	]


static func _make_ramp_bytes(base: Color) -> PackedByteArray:
	var mults := [0.28, 0.42, 0.56, 0.72, 0.88, 1.04, 1.22, 1.42]
	var out := PackedByteArray()
	out.resize(24)
	for i in 8:
		var m: float = mults[i]
		var add: float = 0.08 if m > 1.1 else 0.0
		out[i * 3 + 0] = clampi(int(round((base.r * m + add) * 255.0)), 0, 255)
		out[i * 3 + 1] = clampi(int(round((base.g * m + add) * 255.0)), 0, 255)
		out[i * 3 + 2] = clampi(int(round((base.b * m + add) * 255.0)), 0, 255)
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


static func get_texture(cfg: Dictionary) -> Texture2D:
	if not ensure_loaded():
		return null
	var key := config_key(cfg)
	if _tex_cache.has(key):
		return _tex_cache[key]

	var fw: int = int(_meta["frame_w"])
	var fh: int = int(_meta["frame_h"])
	var cols: int = int(_meta["cols"])
	var anchor_arr: Array = _meta["anchor"]
	var ay: float = float(anchor_arr[1])
	var frames_arr: Array = _meta["frames"]
	var hc: int = int(_meta["helmet_cell"])
	var wc: Array = _meta["weapon_cell"]
	var ww: int = int(wc[0])
	var wh: int = int(wc[1])
	var whilt: Array = _meta["weapon_hilt"]
	var whx: float = float(whilt[0])
	var why: float = float(whilt[1])
	var ref_len: float = maxf(float(_meta.get("weapon_ref_len", 50.0)), 12.0)

	var height_key := str(cfg.get("height", "average"))
	var weight_key := str(cfg.get("weight", "athletic"))
	var helm_style := str(cfg.get("helmet", "pompeii"))
	var weap_style := str(cfg.get("weapon", "pompeii"))
	var tier := clampi(int(cfg.get("tier", 1)), 0, 3)
	var show_plume := bool(cfg.get("plume", true))
	var team_col: Color = cfg.get("team_color", Color(0.78, 0.16, 0.14))

	var wx := 0.86 if weight_key == "lean" else (1.18 if weight_key == "heavy" else 1.0)
	var hy := 0.91 if height_key == "short" else (1.11 if height_key == "tall" else 1.0)
	var inv_wx := 1.0 / wx
	var inv_hy := 1.0 / hy

	var skin_b := _colors_to_bytes(SKIN_RAMP)
	var cloth_b := _make_ramp_bytes(team_col)
	var bronze_b := _colors_to_bytes(TIER_BRONZE[tier])
	var gold_b := _colors_to_bytes(TIER_BRONZE[3])
	var steel_b := _colors_to_bytes(TIER_STEEL[tier])
	var silver_b := _colors_to_bytes(TIER_STEEL[2])
	var sh_field_b := _make_ramp_bytes(TIER_SHIELD_BASE[tier])
	var plume_base := Color(0.86, 0.28, 0.22) if (team_col.r > 0.55 and team_col.g < 0.30) else team_col.lightened(0.18)
	var plume_b := _make_ramp_bytes(plume_base)

	var helm_idx := HELMET_OPTIONS.find(helm_style)
	if helm_idx < 0: helm_idx = 0
	var weap_idx := WEAPON_OPTIONS.find(weap_style)
	if weap_idx < 0: weap_idx = 0

	var out_bytes := PackedByteArray()
	out_bytes.resize(_atlas_w * _atlas_h * 4)
	var z_buf := PackedByteArray()
	z_buf.resize(fw * fh)

	for fi in frames_arr.size():
		var fm: Dictionary = frames_arr[fi]
		var body_d: Dictionary = fm["body"]
		var head_d: Dictionary = fm["head"]
		var weap_d: Dictionary = fm["weapon"]
		var shld_d: Dictionary = fm["shield"]
		var bcx: float = float(body_d["cx"])

		var fr := int(fi / cols)
		var fc := fi % cols
		var cell_x0 := fc * fw
		var cell_y0 := fr * fh
		z_buf.fill(0)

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
				if sy < 0 or sy >= fh: continue
				var src_row := (cell_y0 + sy) * _atlas_w + cell_x0
				var dst_row := (cell_y0 + ly) * _atlas_w + cell_x0
				var z_row := ly * fw
				for lx in range(bx0, bx1 + 1):
					var sx := int(round(bcx + (float(lx) - bcx) * inv_wx))
					if sx < 0 or sx >= fw: continue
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
					z_buf[z_row + lx] = sid

		# 2. Helmet + Optional Plume (undistorted, anchored to warped head!)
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
					var py0 := int(pbox[1])
					var py1 := int(pbox[3])
					var px0 := int(pbox[0])
					var px1 := int(pbox[2])
					out_x0 = mini(out_x0, maxi(0, px0 + hdx))
					out_y0 = mini(out_y0, maxi(0, py0 + hdy))
					out_x1 = maxi(out_x1, mini(fw - 1, px1 + hdx))
					out_y1 = maxi(out_y1, mini(fh - 1, py1 + hdy))
					for ly in range(py0, py1 + 1):
						var ny := ly + hdy
						if ny < 0 or ny >= fh: continue
						var src_row := (cell_y0 + ly) * _atlas_w + cell_x0
						var dst_row := (cell_y0 + ny) * _atlas_w + cell_x0
						var z_row := ny * fw
						for lx in range(px0, px1 + 1):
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
							z_buf[z_row + nx] = 6
			if helm_style == "pompeii":
				var hbox: Array = fm.get("hbox", [0, 0, -1, -1])
				if int(hbox[2]) >= int(hbox[0]):
					var hy0 := int(hbox[1])
					var hy1 := int(hbox[3])
					var hx0 := int(hbox[0])
					var hx1 := int(hbox[2])
					out_x0 = mini(out_x0, maxi(0, hx0 + hdx))
					out_y0 = mini(out_y0, maxi(0, hy0 + hdy))
					out_x1 = maxi(out_x1, mini(fw - 1, hx1 + hdx))
					out_y1 = maxi(out_y1, mini(fh - 1, hy1 + hdy))
					for ly in range(hy0, hy1 + 1):
						var ny := ly + hdy
						if ny < 0 or ny >= fh: continue
						var src_row := (cell_y0 + ly) * _atlas_w + cell_x0
						var dst_row := (cell_y0 + ny) * _atlas_w + cell_x0
						var z_row := ny * fw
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
							z_buf[z_row + nx] = 5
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
					var dst_row := (cell_y0 + ry) * _atlas_w + cell_x0
					var z_row := ry * fw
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
						z_buf[z_row + rx] = 5

		# 3. Shield (undistorted, anchored to warped shield center, with tier emblems!)
		if bool(shld_d["visible"]):
			var sbox: Array = fm.get("sbox", [0, 0, -1, -1])
			if int(sbox[2]) >= int(sbox[0]):
				var raw_sx: float = float(shld_d["cx"])
				var raw_sy: float = float(shld_d["cy"])
				var sdx := int(round(bcx + (raw_sx - bcx) * wx - raw_sx))
				var sdy := int(round(ay + (raw_sy - ay) * hy - raw_sy))
				var sy0 := int(sbox[1])
				var sy1 := int(sbox[3])
				var sx0 := int(sbox[0])
				var sx1 := int(sbox[2])
				out_x0 = mini(out_x0, maxi(0, sx0 + sdx))
				out_y0 = mini(out_y0, maxi(0, sy0 + sdy))
				out_x1 = maxi(out_x1, mini(fw - 1, sx1 + sdx))
				out_y1 = maxi(out_y1, mini(fh - 1, sy1 + sdy))
				for ly in range(sy0, sy1 + 1):
					var ny := ly + sdy
					if ny < 0 or ny >= fh: continue
					var src_row := (cell_y0 + ly) * _atlas_w + cell_x0
					var dst_row := (cell_y0 + ny) * _atlas_w + cell_x0
					var z_row := ny * fw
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
						z_buf[z_row + nx] = 7

		# 4. Weapon (undistorted, anchored to warped hilt, drawn cleanly in front of shield edge with hand occlusion!)
		if bool(weap_d["visible"]):
			var raw_hx: float = float(weap_d["hx"])
			var raw_hy: float = float(weap_d["hy"])
			var w_hx := bcx + (raw_hx - bcx) * wx
			var w_hy := ay + (raw_hy - ay) * hy
			if weap_style == "pompeii":
				var wbox: Array = fm.get("wbox", [0, 0, -1, -1])
				if int(wbox[2]) >= int(wbox[0]):
					var dx := int(round(w_hx - raw_hx))
					var dy := int(round(w_hy - raw_hy))
					var wy0_b := int(wbox[1])
					var wy1_b := int(wbox[3])
					var wx0_b := int(wbox[0])
					var wx1_b := int(wbox[2])
					out_x0 = mini(out_x0, maxi(0, wx0_b + dx))
					out_y0 = mini(out_y0, maxi(0, wy0_b + dy))
					out_x1 = maxi(out_x1, mini(fw - 1, wx1_b + dx))
					out_y1 = maxi(out_y1, mini(fh - 1, wy1_b + dy))
					for ly in range(wy0_b, wy1_b + 1):
						var ny := ly + dy
						if ny < 0 or ny >= fh: continue
						var src_row := (cell_y0 + ly) * _atlas_w + cell_x0
						var dst_row := (cell_y0 + ny) * _atlas_w + cell_x0
						var z_row := ny * fw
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
							z_buf[z_row + nx] = 8
			else:
				var ang := deg_to_rad(float(weap_d["angle_deg"]))
				var ca := cos(ang)
				var sa := sin(ang)
				var len_ratio := clampf(float(weap_d["length"]) / ref_len, 0.50, 1.10)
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
					var dst_row := (cell_y0 + ry) * _atlas_w + cell_x0
					var z_row := ry * fw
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
						if z_buf[z_row + rx] == 2 and (dx_w * dx_w + dy_w * dy_w) < 22.0:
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
						z_buf[z_row + rx] = 8

		# 5. Crisp 1px pixel-art outer outline around final silhouette (only inside tight occupied bbox!)
		var ox0 := maxi(1, out_x0 - 1)
		var oy0 := maxi(1, out_y0 - 1)
		var ox1 := mini(fw - 2, out_x1 + 1)
		var oy1 := mini(fh - 2, out_y1 + 1)
		for ly in range(oy0, oy1 + 1):
			var z_row := ly * fw
			var dst_row := (cell_y0 + ly) * _atlas_w + cell_x0
			for lx in range(ox0, ox1 + 1):
				if z_buf[z_row + lx] != 0: continue
				if z_buf[z_row + lx - 1] != 0 or z_buf[z_row + lx + 1] != 0 or z_buf[z_row - fw + lx] != 0 or z_buf[z_row + fw + lx] != 0:
					var d_off := (dst_row + lx) * 4
					out_bytes[d_off] = OUTLINE_R
					out_bytes[d_off + 1] = OUTLINE_G
					out_bytes[d_off + 2] = OUTLINE_B
					out_bytes[d_off + 3] = 255

	var out_img := Image.create_from_data(_atlas_w, _atlas_h, false, Image.FORMAT_RGBA8, out_bytes)
	var tex := ImageTexture.create_from_image(out_img)
	_cache_put(key, tex, out_bytes)
	return tex


static func _cache_put(key: String, tex: Texture2D, rgba_bytes: PackedByteArray) -> void:
	_tex_cache[key] = tex
	_raw_cache[key] = rgba_bytes
	_cache_order.append(key)
	while _cache_order.size() > MAX_CACHE_ENTRIES:
		var evict: String = _cache_order.pop_front()
		_tex_cache.erase(evict)
		_raw_cache.erase(evict)
		_flash_cache.erase(evict)


static func get_flash_texture(cfg: Dictionary) -> Texture2D:
	var key := config_key(cfg)
	if _flash_cache.has(key):
		return _flash_cache[key]
	if not _raw_cache.has(key):
		get_texture(cfg)
	if not _raw_cache.has(key):
		return null
	var rgba_bytes: PackedByteArray = _raw_cache[key]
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
	var fimg := Image.create_from_data(_atlas_w, _atlas_h, false, Image.FORMAT_RGBA8, fbytes)
	var ftex := ImageTexture.create_from_image(fimg)
	_flash_cache[key] = ftex
	return ftex


static func frame_rect(frame_idx: int) -> Rect2:
	if not ensure_loaded():
		return Rect2(0, 0, 160, 144)
	var fw: int = int(_meta["frame_w"])
	var fh: int = int(_meta["frame_h"])
	var cols: int = int(_meta["cols"])
	var total: int = (_meta["frames"] as Array).size()
	var idx := clampi(frame_idx, 0, total - 1)
	var r := int(idx / cols)
	var c := idx % cols
	return Rect2(c * fw, r * fh, fw, fh)


static func anchor() -> Vector2:
	if not ensure_loaded():
		return Vector2(80.0, 134.0)
	var a: Array = _meta["anchor"]
	return Vector2(float(a[0]), float(a[1]))


static func frame_size() -> Vector2:
	if not ensure_loaded():
		return Vector2(160.0, 144.0)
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


static func frame_index_for(fighter: Fighter) -> int:
	if not ensure_loaded():
		return 0
	if fighter.victory_pose and fighter.state != Fighter.State.DEAD:
		return move_frame("victory", 1.0)
	if fighter.appeal_pose:
		return move_frame("appeal", 1.0)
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
			var total_sp: float = Fighter.CHARGE_WINDUP + float(fighter._charge_rush_time()) + Fighter.CHARGE_RECOVERY / maxf(float(fighter.skill), 0.5)
			var t_sp := clampf(fighter._state_time / maxf(total_sp, 0.1), 0.0, 1.0)
			return move_frame("shield_press", t_sp)
		Fighter.State.BLOCK:
			var mv := "block_low" if fighter.block_height == Fighter.AttackKind.LOW else "block_high"
			var t_blk := clampf(fighter._block_age / 0.14, 0.0, 0.65)
			return move_frame(mv, t_blk)
		Fighter.State.ATTACK:
			var data: Dictionary = fighter.attack_timing(fighter._current_attack)
			var total_atk: float = maxf(float(data["windup"]) + float(data["active"]) + float(data["recovery"]), 0.1)
			var t_atk := clampf(fighter._state_time / total_atk, 0.0, 1.0)
			var mv := "low_thrust" if fighter._current_attack == Fighter.AttackKind.LOW else "high_stab"
			return move_frame(mv, t_atk)
		Fighter.State.WALK:
			var fwd: bool = (fighter._walk_anim_dir * float(fighter.facing) > 0.0)
			return move_frame("advance" if fwd else "retreat", fighter._walk_anim_phase, true)
		_:
			if fighter.get("_get_up_timer") != null and float(fighter._get_up_timer) > 0.0:
				var t_up := 1.0 - clampf(float(fighter._get_up_timer) / 0.65, 0.0, 1.0)
				return move_frame("get_up", t_up)
			return move_frame("idle", fighter._breathe_time * 0.55, true)

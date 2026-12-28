class_name BloodFx
extends Node2D
## Job 6 + Job 53: Three-tier Violence setting (purely visual/FX).
##   FAMILY_FRIENDLY ("family_friendly"): zero blood; spawns playful comic bonk/star/air-puff/SQUEAK/BONK VFX.
##   MEDIUM ("medium", alias LIGHT): historical bronze/steel combat with ZERO blood particles or sand stains.
##   FULL ("full", alias REALISTIC, default): full blood spray scaled with damage + crimson sand stains.
## Nothing here touches combat physics, damage, hitboxes or the AI.
## Every number below is ASSUMED (chosen for the look, not measured).

enum Level { FAMILY_FRIENDLY = 0, MEDIUM = 1, FULL = 2, LIGHT = 1, REALISTIC = 2 }

const LEVEL_NAMES := ["Family Friendly", "Medium (No Blood)", "Full (Historical)"]
const LEVEL_MODES := ["family_friendly", "medium", "full"]
const LEVEL_DESCRIPTIONS := [
	"Inflatable toy gear, cardboard armour, squeaky SFX & comic bonk VFX — zero blood.",
	"Historical bronze & steel gear and sounds, with zero blood.",
	"Historical gear, sounds, blood spray & crimson sand stains.",
]
const DEFAULT_LEVEL := Level.FULL
const SETTINGS_PATH := "user://settings.cfg"
const SETTINGS_SECTION := "rudis"
const SETTINGS_KEY := "violence"
const SETTINGS_MODE_KEY := "violence_mode"

## Full (Historical): 10-16 drops by damage, +3 on a finishing blow.
const REALISTIC_MIN_DROPS := 10
const REALISTIC_MAX_DROPS := 16
const REALISTIC_KO_EXTRA := 3
const REALISTIC_FULL_DAMAGE := 20.0
const REALISTIC_MAX_LIFETIME := 1.4
const MAX_STAINS := 40

const GRAVITY := 900.0
const PIXEL := 3.0
const BLOOD := Color(0.62, 0.04, 0.06)
const BLOOD_DARK := Color(0.40, 0.02, 0.04)
const STAIN := Color(0.46, 0.05, 0.06)
const STAIN_DARK := Color(0.32, 0.03, 0.04)

## Job 53: Zero-blood comic VFX sprites for Family-Friendly mode.
const COMIC_TEXTURES := {
	"bonk_stars": preload("res://assets/art/vfx/family_friendly/bonk_stars.png"),
	"air_puff": preload("res://assets/art/vfx/family_friendly/air_puff.png"),
	"squeak_badge": preload("res://assets/art/vfx/family_friendly/squeak_badge.png"),
	"bonk_badge": preload("res://assets/art/vfx/family_friendly/bonk_badge.png"),
}
const MAX_COMIC_FX := 24
const COMIC_SCALE := 1.8

var level: int = DEFAULT_LEVEL
var wide_world := false
var world_right := Arena.WORLD_WIDTH
## When false, the setting is not read from or written to disk (tests).
var persist := true
## Record of comic VFX keys spawned in Family-Friendly mode (for tests).
var comic_fx_spawned: Array[String] = []

var _drops: Array[Dictionary] = []
var _stains: Array[Dictionary] = []
var _comic_fx: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	# Above the arena and the fighters so drops, stains, and comic badges stay visible.
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if persist:
		level = load_saved_level()


static func mode_of(lvl: int) -> String:
	return LEVEL_MODES[clampi(lvl, Level.FAMILY_FRIENDLY, Level.FULL)]


static func level_from_mode(mode: String) -> int:
	var m := mode.strip_edges().to_lower()
	match m:
		"family_friendly":
			return Level.FAMILY_FRIENDLY
		"medium", "light", "no_blood":
			return Level.MEDIUM
		"full", "realistic", "historical":
			return Level.FULL
		_:
			return DEFAULT_LEVEL


static func load_saved_level(path: String = SETTINGS_PATH) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return DEFAULT_LEVEL
	if cfg.has_section_key(SETTINGS_SECTION, SETTINGS_MODE_KEY):
		var mode_val: Variant = cfg.get_value(SETTINGS_SECTION, SETTINGS_MODE_KEY, "")
		if typeof(mode_val) == TYPE_STRING and LEVEL_MODES.has(String(mode_val)):
			return level_from_mode(String(mode_val))
		return DEFAULT_LEVEL
	var value: Variant = cfg.get_value(SETTINGS_SECTION, SETTINGS_KEY, DEFAULT_LEVEL)
	if typeof(value) != TYPE_INT:
		return DEFAULT_LEVEL
	var v := int(value)
	if v < Level.FAMILY_FRIENDLY or v > Level.FULL:
		return DEFAULT_LEVEL
	return v


func _save_level() -> void:
	if not persist:
		return
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)  # keep any other keys; missing file is fine
	cfg.set_value(SETTINGS_SECTION, SETTINGS_KEY, level)
	cfg.set_value(SETTINGS_SECTION, SETTINGS_MODE_KEY, mode_of(level))
	cfg.save(SETTINGS_PATH)  # web storage may be unavailable: ignore failure


func violence_mode() -> String:
	return mode_of(level)


## Switch mode. Anything below Full clears blood drops and sand stains;
## leaving Family-Friendly clears comic bonk/star VFX.
func set_level(new_level: int) -> void:
	level = clampi(new_level, Level.FAMILY_FRIENDLY, Level.FULL)
	if level != Level.FULL:
		_drops.clear()
		_stains.clear()
	if level != Level.FAMILY_FRIENDLY:
		_comic_fx.clear()
	_save_level()
	queue_redraw()


func clear_all() -> void:
	_drops.clear()
	_stains.clear()
	_comic_fx.clear()
	queue_redraw()


func drop_count() -> int:
	return _drops.size()


func stain_count() -> int:
	return _stains.size()


func comic_fx_count() -> int:
	return _comic_fx.size()


func _spawn_comic(kind: String, pos: Vector2, vel: Vector2, lifetime: float, scale_mult: float = 1.0) -> void:
	if not COMIC_TEXTURES.has(kind):
		return
	comic_fx_spawned.append(kind)
	_comic_fx.append({
		"kind": kind,
		"pos": pos,
		"vel": vel,
		"life": lifetime,
		"max_life": lifetime,
		"scale": COMIC_SCALE * scale_mult,
	})
	while _comic_fx.size() > MAX_COMIC_FX:
		_comic_fx.pop_front()
	queue_redraw()


## A clean, unblocked weapon hit landed on "victim". impact is in this
## node's local space (the arena space).
func on_weapon_hit(impact: Vector2, away: float, damage: float, finishing: bool) -> void:
	if damage <= 0.0:
		return
	if level == Level.FAMILY_FRIENDLY:
		_spawn_comic("bonk_stars", impact + Vector2(0.0, -14.0), Vector2(away * 28.0, -48.0), 0.50, 1.15 if finishing else 1.0)
		var badge := "bonk_badge" if (finishing or damage >= 14.0) else "squeak_badge"
		_spawn_comic(badge, impact + Vector2(away * 14.0, -34.0), Vector2(away * 18.0, -64.0), 0.62, 1.15 if finishing else 0.95)
		_spawn_comic("air_puff", impact + Vector2(-away * 8.0, 2.0), Vector2(away * 52.0, -16.0), 0.36, 0.90)
		return
	if level == Level.MEDIUM:
		return
	var t := clampf(damage / REALISTIC_FULL_DAMAGE, 0.0, 1.0)
	var count := REALISTIC_MIN_DROPS + int(round(t * float(REALISTIC_MAX_DROPS - REALISTIC_MIN_DROPS)))
	if finishing:
		count += REALISTIC_KO_EXTRA
	var lifetime := REALISTIC_MAX_LIFETIME
	for i in count:
		var speed := _rng.randf_range(90.0, 240.0)
		var vx := away * speed * _rng.randf_range(0.3, 1.0) + _rng.randf_range(-40.0, 40.0)
		var vy := -_rng.randf_range(60.0, 230.0)
		_drops.append({
			"pos": impact + Vector2(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-4.0, 4.0)),
			"vel": Vector2(vx, vy),
			"life": lifetime,
			"size": PIXEL * (2.0 if _rng.randf() < 0.3 else 1.0),
			"stains": true,
		})
	queue_redraw()


## Job 53: Shield block / parry comic puff in Family-Friendly mode.
func on_block_hit(impact: Vector2, away: float) -> void:
	if level != Level.FAMILY_FRIENDLY:
		return
	_spawn_comic("air_puff", impact, Vector2(away * 42.0, -24.0), 0.38, 1.0)
	_spawn_comic("bonk_stars", impact + Vector2(0.0, -10.0), Vector2(away * 16.0, -32.0), 0.32, 0.72)


## Job 53: Playful comic KO burst in Family-Friendly mode (zero blood).
func on_knockout(impact: Vector2) -> void:
	if level != Level.FAMILY_FRIENDLY:
		return
	_spawn_comic("bonk_stars", impact + Vector2(0.0, -22.0), Vector2(0.0, -44.0), 0.75, 1.35)
	_spawn_comic("bonk_badge", impact + Vector2(0.0, -52.0), Vector2(0.0, -56.0), 0.85, 1.25)
	_spawn_comic("air_puff", impact + Vector2(0.0, 6.0), Vector2(0.0, -18.0), 0.50, 1.15)


func _physics_process(delta: float) -> void:
	if _drops.is_empty() and _comic_fx.is_empty():
		return
	if not _drops.is_empty():
		var keep: Array[Dictionary] = []
		for d in _drops:
			var vel: Vector2 = d["vel"]
			vel.y += GRAVITY * delta
			var pos: Vector2 = d["pos"] + vel * delta
			d["vel"] = vel
			d["pos"] = pos
			d["life"] = float(d["life"]) - delta
			if pos.y >= Arena.FLOOR_Y and vel.y > 0.0:
				if bool(d["stains"]) and level == Level.FULL:
					_add_stain(pos.x)
				continue
			if float(d["life"]) <= 0.0:
				continue
			keep.append(d)
		_drops = keep
	if not _comic_fx.is_empty():
		var keep_fx: Array[Dictionary] = []
		for fx in _comic_fx:
			var vel: Vector2 = fx["vel"]
			vel *= maxf(0.0, 1.0 - delta * 3.5)
			fx["vel"] = vel
			fx["pos"] = (fx["pos"] as Vector2) + vel * delta
			fx["life"] = float(fx["life"]) - delta
			if float(fx["life"]) > 0.0:
				keep_fx.append(fx)
		_comic_fx = keep_fx
	queue_redraw()


func _add_stain(x: float) -> void:
	x = clampf(x, 8.0, (world_right if wide_world else Arena.WIDTH) - 8.0)
	_stains.append({
		"pos": Vector2(x, Arena.FLOOR_Y + _rng.randf_range(2.0, 22.0)),
		"w": _rng.randi_range(2, 4),
	})
	while _stains.size() > MAX_STAINS:
		_stains.pop_front()


static func _snap(v: Vector2) -> Vector2:
	return Vector2(floorf(v.x / PIXEL) * PIXEL, floorf(v.y / PIXEL) * PIXEL)


func _draw() -> void:
	for s in _stains:
		var p := _snap(s["pos"])
		var w := float(s["w"]) * PIXEL
		draw_rect(Rect2(p, Vector2(w, PIXEL)), STAIN)
		draw_rect(Rect2(p + Vector2(PIXEL, PIXEL), Vector2(maxf(w - 2.0 * PIXEL, PIXEL), PIXEL)), STAIN_DARK)
		draw_rect(Rect2(p + Vector2(-PIXEL, 0), Vector2(PIXEL, PIXEL)), STAIN_DARK)
	for d in _drops:
		var p := _snap(d["pos"])
		var size := float(d["size"])
		draw_rect(Rect2(p, Vector2(size, size)), BLOOD)
		draw_rect(Rect2(p + Vector2(0, size - PIXEL), Vector2(PIXEL, PIXEL)), BLOOD_DARK)
	for fx in _comic_fx:
		var tex: Texture2D = COMIC_TEXTURES.get(String(fx["kind"]), null)
		if tex == null:
			continue
		var life := float(fx["life"])
		var max_life := maxf(float(fx["max_life"]), 0.001)
		var progress := 1.0 - clampf(life / max_life, 0.0, 1.0)
		var pop := lerpf(0.75, 1.12, minf(progress * 4.0, 1.0))
		var alpha := clampf(life / minf(max_life * 0.45, 0.22), 0.0, 1.0)
		var sz := tex.get_size() * float(fx["scale"]) * pop
		var pos: Vector2 = fx["pos"]
		draw_texture_rect(tex, Rect2(pos - sz * 0.5, sz), false, Color(1.0, 1.0, 1.0, alpha))

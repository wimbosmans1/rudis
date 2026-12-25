class_name BloodFx
extends Node2D
## Violence setting (job 6): purely visual pixel-art blood.
## FAMILY_FRIENDLY (default): no blood at all, the game looks exactly as before.
## LIGHT: a small, brief burst of red pixel drops on a clean unblocked weapon hit.
## REALISTIC: a fuller spray, scaled modestly with damage and heavier on a
## finishing blow, plus crimson pixel stains on the sand where drops land.
## Nothing here touches combat physics, damage, hitboxes or the AI.
## Every number below is ASSUMED (chosen for the look, not measured).

enum Level { FAMILY_FRIENDLY, LIGHT, REALISTIC }

const LEVEL_NAMES := ["Family-Friendly", "Light", "Realistic"]
const SETTINGS_PATH := "user://settings.cfg"
const SETTINGS_SECTION := "rudis"
const SETTINGS_KEY := "violence"

## Light: 5 drops (within ~4-6), gone after 0.35 s, never leaves a stain.
const LIGHT_DROPS := 5
const LIGHT_LIFETIME := 0.35
## Realistic: 10-16 drops by damage, +3 on a finishing blow.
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

var level: int = Level.FAMILY_FRIENDLY
## When false, the setting is not read from or written to disk (tests).
var persist := true

var _drops: Array[Dictionary] = []
var _stains: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	# Above the arena and the fighters so drops and stains stay visible.
	z_index = 2
	if persist:
		level = load_saved_level()


static func load_saved_level(path: String = SETTINGS_PATH) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return Level.FAMILY_FRIENDLY
	var value: Variant = cfg.get_value(SETTINGS_SECTION, SETTINGS_KEY, Level.FAMILY_FRIENDLY)
	if typeof(value) != TYPE_INT:
		return Level.FAMILY_FRIENDLY
	var v := int(value)
	if v < Level.FAMILY_FRIENDLY or v > Level.REALISTIC:
		return Level.FAMILY_FRIENDLY
	return v


func _save_level() -> void:
	if not persist:
		return
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)  # keep any other keys; missing file is fine
	cfg.set_value(SETTINGS_SECTION, SETTINGS_KEY, level)
	cfg.save(SETTINGS_PATH)  # web storage may be unavailable: ignore failure


## Switch mode. Going down to Family-Friendly clears drops and stains;
## going to Light clears the sand stains.
func set_level(new_level: int) -> void:
	level = clampi(new_level, Level.FAMILY_FRIENDLY, Level.REALISTIC)
	if level == Level.FAMILY_FRIENDLY:
		clear_all()
	elif level == Level.LIGHT:
		_stains.clear()
	_save_level()
	queue_redraw()


func clear_all() -> void:
	_drops.clear()
	_stains.clear()
	queue_redraw()


func drop_count() -> int:
	return _drops.size()


func stain_count() -> int:
	return _stains.size()


## A clean, unblocked weapon hit landed on "victim". impact is in this
## node's local space (the arena space).
func on_weapon_hit(impact: Vector2, away: float, damage: float, finishing: bool) -> void:
	if level == Level.FAMILY_FRIENDLY or damage <= 0.0:
		return
	var count := LIGHT_DROPS
	var lifetime := LIGHT_LIFETIME
	if level == Level.REALISTIC:
		var t := clampf(damage / REALISTIC_FULL_DAMAGE, 0.0, 1.0)
		count = REALISTIC_MIN_DROPS + int(round(t * float(REALISTIC_MAX_DROPS - REALISTIC_MIN_DROPS)))
		if finishing:
			count += REALISTIC_KO_EXTRA
		lifetime = REALISTIC_MAX_LIFETIME
	for i in count:
		var speed := _rng.randf_range(90.0, 240.0) if level == Level.REALISTIC else _rng.randf_range(70.0, 150.0)
		var vx := away * speed * _rng.randf_range(0.3, 1.0) + _rng.randf_range(-40.0, 40.0)
		var vy := -_rng.randf_range(60.0, 230.0)
		_drops.append({
			"pos": impact + Vector2(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-4.0, 4.0)),
			"vel": Vector2(vx, vy),
			"life": lifetime,
			"size": PIXEL * (2.0 if _rng.randf() < 0.3 else 1.0),
			"stains": level == Level.REALISTIC,
		})
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _drops.is_empty():
		return
	var keep: Array[Dictionary] = []
	for d in _drops:
		var vel: Vector2 = d["vel"]
		vel.y += GRAVITY * delta
		var pos: Vector2 = d["pos"] + vel * delta
		d["vel"] = vel
		d["pos"] = pos
		d["life"] = float(d["life"]) - delta
		if pos.y >= Arena.FLOOR_Y and vel.y > 0.0:
			if bool(d["stains"]) and level == Level.REALISTIC:
				_add_stain(pos.x)
			continue
		if float(d["life"]) <= 0.0:
			continue
		keep.append(d)
	_drops = keep
	queue_redraw()


func _add_stain(x: float) -> void:
	x = clampf(x, 8.0, Arena.WIDTH - 8.0)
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

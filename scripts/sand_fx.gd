class_name SandFx
extends Node2D
## Job 25: kicked-up sand dust. Lightweight retro pixel puffs in the warm
## ochre colours of the arena floor, drawn with _draw() (no particles, no
## shaders). Decoration only: it never changes combat.
##
##  - footsteps: small puffs behind the moving foot, rate-limited;
##  - attacks / lunges: a medium kick-up at the feet;
##  - rolls, shield charges and pursuits: a trailing burst of puffs;
##  - knockdowns / knock-out falls: a larger settling sand cloud.
##
## Every number is ASSUMED (chosen for the look).

const PIXEL := Arena.ART_SCALE  ## Native Option 3 pixel size (Job 92).
const MAX_PUFFS := 90
const GRAVITY := 260.0

const SAND_LIGHT := Color(0.91, 0.81, 0.57)
const SAND := Color(0.84, 0.72, 0.48)
const SAND_DARK := Color(0.72, 0.58, 0.36)

## Smallest time between two footstep puffs of one fighter.
const STEP_GAP := 0.16

var fighters: Array[Fighter] = []
## Total puffs spawned, per kind, for the automatic test.
var spawned := {"step": 0, "lunge": 0, "roll": 0, "charge": 0, "knockdown": 0}

var _puffs: Array[Dictionary] = []
var _track := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.seed = 25


func setup(list: Array) -> void:
	fighters.clear()
	for f in list:
		fighters.append(f)
		_track[f] = {"state": f.state, "stepping": false, "x": f.position.x, "step_timer": 0.0, "trail": 0.0}


func puff_count() -> int:
	return _puffs.size()


func clear_all() -> void:
	_puffs.clear()
	for f in fighters:
		if is_instance_valid(f):
			_track[f] = {"state": f.state, "stepping": false, "x": f.position.x, "step_timer": 0.0, "trail": 0.0}
	queue_redraw()


func _physics_process(delta: float) -> void:
	for f in fighters:
		if is_instance_valid(f):
			_watch(f, delta)
	_update_puffs(delta)


func _watch(f: Fighter, delta: float) -> void:
	var t: Dictionary = _track[f]
	var st: int = f.state
	var prev: int = int(t["state"])
	var feet := Vector2(f.position.x, Arena.FLOOR_Y)
	if st != prev:
		if st == Fighter.State.DODGE:
			_burst(feet, 9 if f.use_option3_sprites else 7, "roll", -float(f._dodge_direction))
		elif st == Fighter.State.ATTACK:
			var is_low := f._current_attack == Fighter.AttackKind.LOW
			_burst(feet + Vector2(-float(f.facing) * 10.0, 0.0), 7 if is_low else 4, "lunge", -float(f.facing))
			if is_low:
				_burst(feet + Vector2(float(f.facing) * 28.0, 0.0), 3, "step", float(f.facing))
		elif st == Fighter.State.SPECIAL:
			var sig := f.signature_kind()
			if sig == Fighter.Signature.CHARGE or sig == Fighter.Signature.SHIELD_BASH:
				_burst(feet, 6, "charge", -float(f.facing))
			else:
				_burst(feet, 4, "lunge", -float(f.facing))
		elif st == Fighter.State.DEAD:
			t["fall_stage"] = 0
			if not f.use_option3_sprites:
				_burst(feet + Vector2(float(f.facing) * 30.0, 0.0), 12, "knockdown", 0.0)
		elif st == Fighter.State.HURT and prev != Fighter.State.DEAD:
			_burst(feet, 3, "lunge", 0.0)
	# Job 92: dust coincides with the knee contact and the body hitting the sand.
	if st == Fighter.State.DEAD and f.use_option3_sprites:
		var stage := int(t.get("fall_stage", 0))
		if stage < 1 and f._state_time >= Fighter.OPT3_KNOCKDOWN_KNEE:
			_burst(feet, 5, "knockdown", 0.0)
			stage = 1
		if stage < 2 and f._state_time >= Fighter.OPT3_KNOCKDOWN_IMPACT:
			_burst(feet + Vector2(float(f.facing) * 18.0, 0.0), 16, "knockdown", 0.0)
			stage = 2
		t["fall_stage"] = stage
	elif st != Fighter.State.DEAD:
		t["fall_stage"] = 0
	# Trailing sand while rolling or rushing forward.
	if st == Fighter.State.DODGE or (st == Fighter.State.SPECIAL and absf(f.position.x - float(t["x"])) > 0.5):
		t["trail"] = float(t["trail"]) - delta
		if float(t["trail"]) <= 0.0:
			t["trail"] = 0.06
			var back := -signf(f.position.x - float(t["x"]))
			_spawn(feet + Vector2(back * 24.0, 0.0), Vector2(back * _rng.randf_range(20.0, 60.0), -_rng.randf_range(30.0, 70.0)),
				_rng.randf_range(0.35, 0.55), _rng.randf_range(1.0, 2.0), "roll" if st == Fighter.State.DODGE else "charge", false)
	# Footsteps: a small puff when a step lands.
	t["step_timer"] = maxf(float(t["step_timer"]) - delta, 0.0)
	var stepping: bool = f._stepping
	var moved := absf(f.position.x - float(t["x"])) > 0.05
	if f.use_option3_sprites:
		# Emit at each drawn foot-contact frame of the four-frame walk.
		var frame := f.option3_frame_index() if st == Fighter.State.WALK else -1
		var contact := frame in [1, 22, 2, 23, 15]
		var last_frame := int(t.get("walk_frame", -1))
		if contact and frame != last_frame and float(t["step_timer"]) <= 0.0:
			t["step_timer"] = STEP_GAP
			var dir := signf(f._walk_anim_dir)
			var foot := feet + Vector2(-dir * 38.0, 0.0)
			for i in 2:
				_spawn(foot + Vector2(_rng.randf_range(-8.0, 8.0), 0.0),
					Vector2(-dir * _rng.randf_range(10.0, 30.0), -_rng.randf_range(18.0, 36.0)),
					_rng.randf_range(0.28, 0.42), _rng.randf_range(1.0, 1.6), "step", true)
		t["walk_frame"] = frame
	elif bool(t["stepping"]) and not stepping and moved and float(t["step_timer"]) <= 0.0:
		t["step_timer"] = STEP_GAP
		var dir := signf(f.position.x - float(t["x"]))
		_spawn(feet + Vector2(-dir * 14.0 + _rng.randf_range(-4.0, 4.0), 0.0),
			Vector2(-dir * _rng.randf_range(10.0, 30.0), -_rng.randf_range(18.0, 36.0)),
			_rng.randf_range(0.28, 0.42), _rng.randf_range(0.8, 1.3), "step", true)
	t["stepping"] = stepping
	t["state"] = st
	t["x"] = f.position.x


func _burst(at: Vector2, count: int, kind: String, drift: float) -> void:
	for i in count:
		var spread := _rng.randf_range(-1.0, 1.0)
		var vx := spread * (70.0 if kind != "knockdown" else 110.0) + drift * 40.0
		var vy := -_rng.randf_range(25.0, 80.0 if kind != "knockdown" else 120.0)
		var life := _rng.randf_range(0.35, 0.6) if kind != "knockdown" else _rng.randf_range(0.6, 1.0)
		var size := _rng.randf_range(1.0, 2.2) if kind != "knockdown" else _rng.randf_range(1.5, 3.0)
		_spawn(at + Vector2(_rng.randf_range(-18.0, 18.0), 0.0), Vector2(vx, vy), life, size, kind, true)


func _spawn(at: Vector2, vel: Vector2, life: float, size: float, kind: String, count_it: bool) -> void:
	if _puffs.size() >= MAX_PUFFS:
		_puffs.pop_front()
	_puffs.append({
		"pos": at, "vel": vel, "life": life, "max_life": life, "size": size,
		"tone": _rng.randi() % 3,
	})
	if count_it or kind == "roll" or kind == "charge":
		spawned[kind] = int(spawned[kind]) + 1


func _update_puffs(delta: float) -> void:
	var alive: Array[Dictionary] = []
	for p in _puffs:
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			continue
		var v: Vector2 = p["vel"]
		v.y += GRAVITY * delta * 0.45
		v.x *= 1.0 - 2.2 * delta
		p["vel"] = v
		p["pos"] = (p["pos"] as Vector2) + v * delta
		alive.append(p)
	_puffs = alive
	queue_redraw()


func _draw() -> void:
	for p in _puffs:
		var frac := float(p["life"]) / float(p["max_life"])
		var grow := 1.0 + (1.0 - frac) * 0.8
		var n := maxi(1, int(roundf(float(p["size"]) * grow)))
		var pos: Vector2 = p["pos"]
		var x := floorf(pos.x / PIXEL) * PIXEL
		var y := minf(floorf(pos.y / PIXEL) * PIXEL, Arena.FLOOR_Y)
		var tone := int(p["tone"])
		var c: Color = SAND if tone == 0 else (SAND_LIGHT if tone == 1 else SAND_DARK)
		c.a = clampf(frac * 1.2, 0.0, 0.85)
		# Cluster of whole native pixels, anchored to the same grid as the fighters.
		var left := x - floorf(float(n) * 0.5) * PIXEL
		var rows := maxi(1, int(ceilf(float(n) * 0.6)))
		draw_rect(Rect2(left, y - float(rows) * PIXEL, float(n) * PIXEL, float(rows) * PIXEL), c)
		var c2 := c
		c2.a *= 0.7
		draw_rect(Rect2(left - PIXEL, y - PIXEL, PIXEL, PIXEL), c2)
		draw_rect(Rect2(left + float(n) * PIXEL, y - float(rows) * PIXEL, PIXEL, PIXEL), c2)
		if n >= 2:
			var hi := SAND_LIGHT
			hi.a = c.a * 0.8
			draw_rect(Rect2(left + PIXEL * floorf(float(n - 1) * 0.5), y - float(rows + 1) * PIXEL,
				maxf(1.0, float(n - 1)) * PIXEL, PIXEL), hi)

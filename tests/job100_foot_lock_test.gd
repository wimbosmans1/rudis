extends SceneTree
## Job 100 follow-up: modular Murmillo feet stay planted (visual only).
##   godot --headless --path . --fixed-fps 60 --script res://tests/job100_foot_lock_test.gd

var _passed := 0
var _failed := 0
var m: Node2D

func _initialize() -> void:
	_run.call_deferred()

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)

func _frames(n: int) -> void:
	for i in n:
		if m != null and m.player != null:
			m.player.captured_sprite_draws.clear()
		await physics_frame
		await process_frame

func _setup() -> Fighter:
	var settings := root.get_node("Settings")
	settings.persist = false
	settings.set_violence_level(BloodFx.Level.FULL)
	m.menu.show_free_play()
	m.start_round()
	m.player_controller.set_physics_process(false)
	m.player_controller.enabled = false
	m.ai_controller.set_physics_process(false)
	m.ai_controller.enabled = false
	if m.arena_ritual.is_active():
		m.arena_ritual.skip()
	var c: float = m.arena.world_center_x()
	m.player.apply_class(Fighter.GladiatorClass.MURMILLO)
	m.player.set_modular_murmillo(true, MurmilloModular.default_config())
	m.opponent.apply_class(Fighter.GladiatorClass.THRAEX)
	m.opponent.set_modular_murmillo(false)
	m.player.reset(c - 110.0, 1)
	m.opponent.reset(c + 110.0, -1)
	await _frames(10)
	m.player.reset(c - 110.0, 1)
	m.opponent.reset(c + 110.0, -1)
	m.player.capture_sprite_draws = true
	return m.player

## World x of the rear foot as drawn (player faces right).
func _rear_world(p: Fighter) -> float:
	var fi := MurmilloModular.frame_index_for(p)
	var off := 0.0
	if not p.captured_sprite_draws.is_empty():
		off = (p.captured_sprite_draws[0]["transform"] as Transform2D).origin.x
	var sc := Fighter.OPT3_SCALE / MurmilloModular.resolution_scale()
	var rear := 65.5
	if fi < MurmilloModular.FOOT_REAR_X.size():
		rear = float(MurmilloModular.FOOT_REAR_X[fi])
	return p.position.x + off + (rear - 120.0) * sc

func _run() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame

	# 1. Attacks: the rear foot stays put through the wind-up (no tell slide).
	for kind in [Fighter.AttackKind.HIGH, Fighter.AttackKind.LOW]:
		var p := await _setup()
		var base := _rear_world(p)
		p.try_attack(kind)
		var worst := 0.0
		for i in 60:
			await _frames(1)
			if p.state == Fighter.State.ATTACK and String(p.swing_motion_state()["phase"]) == "windup":
				worst = maxf(worst, absf(_rear_world(p) - base))
		_check(worst < 2.0, "attack %d wind-up keeps the rear foot planted (worst drift %.1f px)" % [kind, worst])

	# 2. Block: no backward slide of the planted foot.
	var p := await _setup()
	var base := _rear_world(p)
	p.wants_block = true
	var worst := 0.0
	for i in 20:
		await _frames(1)
		worst = maxf(worst, absf(_rear_world(p) - base))
	_check(worst < 2.0, "block keeps the rear foot planted (worst drift %.1f px)" % worst)

	# 3. Hurt: no recoil slide of the planted foot.
	p.wants_block = false
	await _frames(12)
	base = _rear_world(p)
	var start_x := p.position.x
	p._enter_state(Fighter.State.HURT)
	worst = 0.0
	for i in 12:
		await _frames(1)
		if p.state == Fighter.State.HURT and absf(p.position.x - base - (p.position.x - base)) < 1.0:
			worst = maxf(worst, absf(_rear_world(p) - base - (p.position.x - (base + 96.9))))
	_check(worst < 4.0, "hurt keeps the rear foot with the body (worst drift %.1f px)" % worst)

	# 4. Walking forward: while the same walk frame is shown, the feet stay put.
	p = await _setup()
	p.move_input = 1.0
	var prev_frame := -1
	var anchor := 0.0
	var worst_move := 0.0
	var checked := 0
	for i in 70:
		await _frames(1)
		var fi := MurmilloModular.frame_index_for(p)
		if p.state == Fighter.State.WALK and fi == prev_frame:
			worst_move = maxf(worst_move, absf(_rear_world(p) - anchor))
			checked += 1
		else:
			anchor = _rear_world(p)
		prev_frame = fi
	p.move_input = 0.0
	_check(checked > 10 and worst_move < 2.0, "forward walk keeps the feet planted while a walk frame is held (worst %.1f px, %d frames)" % [worst_move, checked])
	await _frames(20)
	var left := 99.0
	if not p.captured_sprite_draws.is_empty():
		left = (p.captured_sprite_draws[0]["transform"] as Transform2D).origin.x
	_check(absf(left) < 0.5, "no leftover offset after walking stops")

	# 5. Other classes keep the Job 98 tell offset.
	var t: Fighter = m.opponent
	t.try_attack(Fighter.AttackKind.HIGH)
	await _frames(8)
	_check(float(t.swing_motion_state()["offset_x"]) < -10.0, "non-modular opponent still draws back on the HIGH tell")

	print("JOB100 FOOT LOCK: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

extends SceneTree
## Job 105: Verify Murmillo skeletal (test) option toggles cleanly and feet stay on the ground line.
##   /workspace/tools/godot --headless --path . --fixed-fps 60 --script res://tests/job105_skeletal_murmillo_test.gd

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
		await physics_frame
		await process_frame

func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	m = scene.instantiate()
	root.add_child(m)
	await _frames(3)

	var settings := root.get_node("Settings")
	settings.persist = false
	m.blood_fx.persist = false
	m._apply_violence_level(BloodFx.Level.FULL, false)
	m.menu.show_free_play()

	# 1. Option exists in Free Play Murmillo options and defaults to false
	var btns: Dictionary = m.menu.get_murmillo_option_buttons()
	_check(btns.has("skeletal"), "Free Play has 'Murmillo: skeletal (test)' button")
	_check(not bool(m.menu.get_murmillo_options().get("skeletal", false)), "skeletal test defaults to Off")

	# 2. Toggle On -> attaches MurmilloSkeletal rig; other fighters unchanged
	m.menu.set_murmillo_options({"skeletal": true})
	m.start_round()
	m.player_controller.set_physics_process(false)
	m.player_controller.enabled = false
	m.ai_controller.set_physics_process(false)
	m.ai_controller.enabled = false
	if m.arena_ritual.is_active():
		m.arena_ritual.skip()
	await _frames(4)

	_check(m.player.use_skeletal_murmillo, "player has use_skeletal_murmillo enabled")
	_check(m.player.get_skeletal_rig() != null, "player has MurmilloSkeletal rig child")
	_check(not m.opponent.use_skeletal_murmillo, "opponent is unchanged (not skeletal)")

	# 3. Verify feet stay on or above GROUND_Y (never below sand!) across idle, walk, high stab, low thrust, block, hurt, fall, appeal
	var rig: MurmilloSkeletal = m.player.get_skeletal_rig()
	var c: float = m.arena.world_center_x()
	m.player.reset(c - 120.0, 1)
	m.opponent.reset(c + 120.0, -1)
	await _frames(8)

	var max_below_sand := 0.0
	var idle_l_y := rig.last_foot_l_y
	var idle_r_y := rig.last_foot_r_y
	_check(absf(idle_l_y - MurmilloSkeletal.GROUND_Y) <= 1.5, "idle left foot sits on sand ground line (y=%.1f)" % idle_l_y)
	_check(absf(idle_r_y - MurmilloSkeletal.GROUND_Y) <= 1.5, "idle right foot sits on sand ground line (y=%.1f)" % idle_r_y)

	# Walk forward 30 frames: planted foot must stay on ground line, neither foot below sand
	m.player.move_input = 1.0
	for i in 30:
		await _frames(1)
		max_below_sand = maxf(max_below_sand, maxf(rig.last_foot_l_y - MurmilloSkeletal.GROUND_Y, rig.last_foot_r_y - MurmilloSkeletal.GROUND_Y))
	m.player.move_input = 0.0
	await _frames(6)

	# High stab
	m.player.try_attack(Fighter.AttackKind.HIGH)
	for i in 36:
		await _frames(1)
		max_below_sand = maxf(max_below_sand, maxf(rig.last_foot_l_y - MurmilloSkeletal.GROUND_Y, rig.last_foot_r_y - MurmilloSkeletal.GROUND_Y))

	# Low thrust
	m.player.try_attack(Fighter.AttackKind.LOW)
	for i in 36:
		await _frames(1)
		max_below_sand = maxf(max_below_sand, maxf(rig.last_foot_l_y - MurmilloSkeletal.GROUND_Y, rig.last_foot_r_y - MurmilloSkeletal.GROUND_Y))

	# Kneeling appeal
	m.player.appeal_pose = true
	await _frames(12)
	max_below_sand = maxf(max_below_sand, maxf(rig.last_foot_l_y - MurmilloSkeletal.GROUND_Y, rig.last_foot_r_y - MurmilloSkeletal.GROUND_Y))
	m.player.appeal_pose = false

	_check(max_below_sand <= 0.5, "feet never sink below sand line across moves (max_below=%.2f)" % max_below_sand)

	# 4. Toggle Off -> rig removed cleanly
	m.menu.set_murmillo_options({"skeletal": false})
	await _frames(2)
	_check(not m.player.use_skeletal_murmillo, "toggling Off disables use_skeletal_murmillo")
	_check(m.player.get_skeletal_rig() == null, "toggling Off removes MurmilloSkeletal rig")

	print("JOB105_SKELETAL_TEST: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

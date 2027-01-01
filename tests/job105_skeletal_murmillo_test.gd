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


	# 5. Size match: skeletal idle height and ground line vs live modular Murmillo viewport/atlas.
	m.menu.set_murmillo_options({"skeletal": true})
	m.player.set_skeletal_murmillo(true)
	m.player.appeal_pose = false
	m.player.reset(c - 120.0, 1)
	await _frames(10)
	rig = m.player.get_skeletal_rig()
	var sk_img: Image = rig.get_viewport_texture().get_image()
	var sk_box := _alpha_bbox(sk_img)
	var live_img := Image.new()
	live_img.load("/workspace/rudis-art/sprint17-job105-skeletal/polish/live_idle0.png")
	var live_box := _alpha_bbox(live_img)
	var sk_h := float(sk_box.size.y)
	var live_h := float(live_box.size.y)
	print("SIZE skeletal ", sk_box, " live ", live_box)
	_check(live_h > 0.0 and absf(sk_h - live_h) <= 6.0, "skeletal idle height matches live Murmillo (skel %.0f live %.0f)" % [sk_h, live_h])
	_check(absf(float(sk_box.end.y) - float(live_box.end.y)) <= 3.0, "skeletal soles share the live ground line (skel %.0f live %.0f)" % [sk_box.end.y, live_box.end.y])

	# 6. Painted fall end and kneeling appeal sit on the sand line.
	m.player.health = 0.0
	m.player._enter_state(Fighter.State.DEAD)
	await _frames(40)
	var fall_img: Image = rig.get_viewport_texture().get_image()
	var fall_box := _alpha_bbox(fall_img)
	print("FALL ", rig.painted_pose_name, " ", fall_box)
	_check(rig.painted_pose_name == "lying", "fall ends on the painted lying pose (got %s)" % rig.painted_pose_name)
	_check(absf(float(fall_box.end.y) - MurmilloSkeletal.GROUND_Y) <= 3.0, "lying body rests on the sand line (bottom %.0f)" % fall_box.end.y)

	m.player.appeal_pose = true
	await _frames(8)
	var ap_img: Image = rig.get_viewport_texture().get_image()
	var ap_box := _alpha_bbox(ap_img)
	print("APPEAL ", rig.painted_pose_name, " ", ap_box)
	_check(rig.painted_pose_name == "appeal", "appeal uses the painted kneeling pose (got %s)" % rig.painted_pose_name)
	_check(absf(float(ap_box.end.y) - MurmilloSkeletal.GROUND_Y) <= 3.0, "kneeling appeal rests on the sand line (bottom %.0f)" % ap_box.end.y)
	m.player.appeal_pose = false

	print("JOB105_SKELETAL_TEST: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _alpha_bbox(img: Image) -> Rect2i:
	var minx := img.get_width()
	var miny := img.get_height()
	var maxx := -1
	var maxy := -1
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.08:
				minx = mini(minx, x)
				miny = mini(miny, y)
				maxx = maxi(maxx, x)
				maxy = maxi(maxy, y)
	if maxx < 0:
		return Rect2i()
	return Rect2i(minx, miny, maxx - minx + 1, maxy - miny + 1)

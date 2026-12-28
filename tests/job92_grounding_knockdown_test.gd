extends SceneTree
## Job 92: 40-frame sheets, grounded lighting, knockdown and fluent combat motion.

const FighterScript := preload("res://scripts/fighter.gd")

var _passed := 0
var _failed := 0
var _sheets := 0
var a: Fighter
var b: Fighter

func _init() -> void:
	call_deferred("_run")

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)

func _run() -> void:
	await process_frame
	_check(Fighter.OPT3_COLS == 8 and Fighter.OPT3_ROWS == 5 and Fighter.OPT3_VFRAMES == 5 and Fighter.OPT3_FRAME_COUNT == 40,
		"Fighter grid is 8x5 = 40 frames")
	_check(is_equal_approx(Arena.FLOOR_Y, 661.0), "Floor remains at 661")
	_check(is_equal_approx(Fighter.WALK_CYCLE_HZ, 1.15), "Walk cadence remains 1.15 Hz")
	_check(is_equal_approx(Fighter.DODGE_TIME, 0.40) and is_equal_approx(Fighter.HURT_TIME, 0.32), "Dodge and hurt durations unchanged")
	_test_sheets("res://assets/art/fighters")
	_check(_sheets == 60, "All 60 fighter sheets loaded (got %d)" % _sheets)
	_test_shaders()
	for family in [false, true]:
		for cls in Fighter.CLASS_ORDER:
			_test_fighter(cls, family)
	await _test_scene()
	print("Job 92 tests: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _test_sheets(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		_check(false, "Can open " + dir)
		return
	for subdir in d.get_directories():
		_test_sheets(dir.path_join(subdir))
	for file in d.get_files():
		if not file.ends_with(".png"):
			continue
		_sheets += 1
		var path := dir.path_join(file)
		var tex := load(path) as Texture2D
		var ok := tex != null and tex.get_width() == 1024 and tex.get_height() == 640
		_check(ok, "%s loads as 1024x640" % path)
		if not ok:
			continue
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		var aligned := true
		for idx in 40:
			var r := Fighter.option3_frame_rect(idx)
			if not Rect2(0, 0, 1024, 640).encloses(r):
				aligned = false
				continue
			var used := img.get_region(Rect2i(r)).get_used_rect()
			if used.size.x == 0 or used.size.y == 0:
				aligned = false
			if idx >= 32 and (used.end.y != 120 or used.position.x <= 0 or used.end.x >= 128 or used.position.y <= 0):
				aligned = false
		_check(aligned, "%s contains 40 nonempty frames with grounded new row" % path)

func _test_shaders() -> void:
	for entry in [
		["res://shaders/fighter_lighting.gdshader", ["frame_rect", "facing", "flash", "opacity"]],
		["res://shaders/fighter_shadow.gdshader", ["facing", "body_scale", "lean", "shadow_projection"]],
	]:
		var sh := load(entry[0]) as Shader
		_check(sh != null and sh.get_mode() == Shader.MODE_CANVAS_ITEM, "%s loads as a canvas shader" % entry[0])
		if sh == null:
			continue
		var names: Array = []
		for u in sh.get_shader_uniform_list():
			names.append(str(u["name"]))
		var all_found := true
		for n in entry[1]:
			if not names.has(n):
				all_found = false
		_check(all_found, "%s exposes compiled uniforms %s" % [entry[0], str(names)])

func _reset(dir: int = 1) -> void:
	a.wants_block = false
	a.move_input = 0.0
	b.wants_block = false
	b.move_input = 0.0
	if dir == 1:
		a.reset(500.0, 1)
		b.reset(1300.0, -1)
	else:
		a.reset(1300.0, -1)
		b.reset(500.0, 1)
	a.position.y = Arena.FLOOR_Y
	b.position.y = Arena.FLOOR_Y
	a.stamina = a.max_stamina
	a._face_opponent()

func _add(seq: Array, idx: int) -> void:
	if seq.is_empty() or int(seq[seq.size() - 1]) != idx:
		seq.append(idx)

func _simulate(st: int) -> Array:
	var seq: Array = [a.option3_frame_index()]
	for i in 600:
		a._physics_process(1.0 / 120.0)
		if a.state != st:
			break
		_add(seq, a.option3_frame_index())
	return seq

func _test_fighter(cls: int, family: bool) -> void:
	a = FighterScript.new()
	b = FighterScript.new()
	a.apply_class(cls)
	b.apply_class(Fighter.GladiatorClass.MURMILLO)
	a.opponent = b
	b.opponent = a
	root.add_child(a)
	root.add_child(b)
	a.set_physics_process(false)
	b.set_physics_process(false)
	a.set_family_friendly_sprites(family)
	a.is_left_handed = family
	var label := "%s family=%s" % [a.option3_class_slug(), str(family)]
	var dir := -1 if family else 1

	_reset(dir)
	var idle: Array = [a.option3_frame_index()]
	var natural := true
	for i in 252:
		a._physics_process(1.0 / 120.0)
		_add(idle, a.option3_frame_index())
		var m := a.swing_motion_state()
		if not is_equal_approx(float(m["scale_x"]), 1.0) or not is_equal_approx(float(m["scale_y"]), 1.0) or float(m["offset_y"]) != 0.0:
			natural = false
	_check(idle.slice(0, 5) == [0, 35, 18, 35, 0] and natural, "%s idle breathing without scale pulse: %s" % [label, str(idle)])

	var sand := SandFx.new()
	root.add_child(sand)
	sand.set_physics_process(false)
	sand.setup([a])

	_reset(dir)
	sand.clear_all()
	a.move_input = float(dir)
	var walk: Array = []
	for i in 108:
		a._physics_process(1.0 / 120.0)
		sand._physics_process(1.0 / 120.0)
		_add(walk, a.option3_frame_index())
	var walk_cycle: Array = [1, 24, 22, 25]
	var has_walk := true
	for f in walk_cycle:
		if not walk.has(f):
			has_walk = false
	_check(walk[0] == 35 and has_walk, "%s walk enters through 35 and cycles: %s" % [label, str(walk)])
	_check(int(sand.spawned["step"]) > 0, "%s foot contacts raise sand" % label)
	a.move_input = 0.0
	var stopped := false
	for i in 60:
		a._physics_process(1.0 / 120.0)
		if a.state == Fighter.State.IDLE:
			stopped = true
			break
	_check(stopped and a.option3_frame_index() == 35, "%s walk exits through 35" % label)

	_reset(dir)
	sand.clear_all()
	sand.setup([a])
	var dodged := false
	if a.can_roll():
		dodged = a.try_dodge(-float(dir))
	else:
		# Heavy shield classes cannot roll; still verify their dodge visuals.
		_check(not a.try_dodge(-float(dir)), "%s heavy shield class retains its no-roll rule" % label)
		a._dodge_direction = -float(dir)
		a._enter_state(Fighter.State.DODGE)
		dodged = true
	sand._physics_process(0.001)
	var dodge := _simulate(Fighter.State.DODGE)
	_check(dodged and dodge == [36, 10, 36, 38], "%s dodge sequence: %s" % [label, str(dodge)])
	_check(int(sand.spawned["roll"]) >= 7, "%s dodge kicks up sand" % label)

	_reset(dir)
	a._hurt_duration = Fighter.HURT_TIME
	a._enter_state(Fighter.State.HURT)
	var hurt := _simulate(Fighter.State.HURT)
	_check(hurt == [11, 37, 11, 38], "%s hurt sequence: %s" % [label, str(hurt)])

	_reset(dir)
	a._apply_parry_stagger()
	var parry := _simulate(Fighter.State.HURT)
	_check(parry == [20, 37, 20, 38], "%s parry stagger sequence: %s" % [label, str(parry)])

	for kind in [Fighter.AttackKind.HIGH, Fighter.AttackKind.LOW]:
		_reset(dir)
		var started := a.try_attack(kind)
		var data: Dictionary = a.attack_timing(kind)
		var active_ok := true
		var seq: Array = [a.option3_frame_index()]
		for i in 600:
			a._physics_process(1.0 / 240.0)
			if a.state != Fighter.State.ATTACK:
				break
			var idx := a.option3_frame_index()
			_add(seq, idx)
			if a._state_time >= float(data["windup"]) and a._state_time < float(data["windup"]) + float(data["active"]):
				if idx != (6 if kind == Fighter.AttackKind.LOW else 4):
					active_ok = false
		var expected: Array = [38, 5, 28, 6, 29, 38, 30, 0] if kind == Fighter.AttackKind.LOW else [38, 3, 26, 4, 27, 38, 30, 0]
		_check(started and seq == expected and active_ok, "%s attack %d recovery and active frames: %s" % [label, kind, str(seq)])

	_reset(dir)
	a._enter_state(Fighter.State.BLOCK)
	a.wants_block = true
	a._physics_process(0.1)
	a.wants_block = false
	a._physics_process(0.001)
	var block_seq: Array = [a.option3_frame_index()]
	for i in 20:
		a._physics_process(0.01)
		_add(block_seq, a.option3_frame_index())
	_check(block_seq == [38, 30, 0], "%s block release recovers through guard: %s" % [label, str(block_seq)])

	_reset(dir)
	a._enter_state(Fighter.State.BLOCK)
	a._enter_state(Fighter.State.IDLE)
	var cancelled := a.try_attack(Fighter.AttackKind.HIGH)
	_check(cancelled and a.state == Fighter.State.ATTACK and a._exit_visual == "", "%s new attack cancels block recovery" % label)
	_reset(dir)
	a._enter_state(Fighter.State.BLOCK)
	a._enter_state(Fighter.State.IDLE)
	a.move_input = float(dir)
	_check(a.option3_frame_index() != 38 and a.option3_frame_index() != 30, "%s movement input cancels visual recovery immediately" % label)

	_reset(dir)
	var sig_started := a.try_signature()
	var sig := _simulate(Fighter.State.SPECIAL)
	var tail: Array = sig.slice(maxi(0, sig.size() - 3))
	_check(sig_started and sig.has(31) and tail == [39, 38, 0], "%s signature finishes with flourish: %s" % [label, str(sig)])

	_reset(dir)
	a.victory_pose = true
	var salute := a.option3_frame_index()
	a._physics_process(0.16)
	_check(salute == 39 and a.option3_frame_index() == 17, "%s victory salute then victory pose" % label)

	# Transition blending preserves continuity and settles within 90 ms.
	_reset(dir)
	a._hurt_duration = Fighter.HURT_TIME
	a._enter_state(Fighter.State.HURT)
	a._physics_process(0.07)
	var before := a.swing_motion_state()
	a._enter_state(Fighter.State.IDLE)
	var after := a.swing_motion_state()
	_check(is_equal_approx(float(before["offset_x"]), float(after["offset_x"])) and is_equal_approx(float(before["lean_rad"]), float(after["lean_rad"])),
		"%s visual offset and lean are continuous across state changes" % label)
	a._physics_process(0.091)
	var settled := a.swing_motion_state()
	_check(absf(float(settled["offset_x"])) < 0.001 and absf(float(settled["lean_rad"])) < 0.001, "%s transition blend settles within 90 ms" % label)

	# Lighting and shadows follow the rendered facing for both directions.
	for facing_dir in [1, -1]:
		_reset(facing_dir)
		_sync(a)
		var light := a._lit_body.material as ShaderMaterial
		var shadow := a._cast_shadow.material as ShaderMaterial
		var rect: Vector4 = light.get_shader_parameter("frame_rect")
		var projection: Vector2 = shadow.get_shader_parameter("shadow_projection")
		var lf := float(light.get_shader_parameter("facing"))
		var sf := float(shadow.get_shader_parameter("facing"))
		_check(a.facing == facing_dir and signf(a.scale.x) == float(facing_dir) and lf == float(facing_dir) and sf == float(facing_dir)
			and sf * projection.x * signf(a.scale.x) > 0.0 and a.option3_sheet_path().find("/scaeva/") < 0,
			"%s faces %d with world-locked sunlight and rightward shadow" % [label, facing_dir])
		_check(is_equal_approx(rect.z, 0.125) and is_equal_approx(rect.w, 0.2) and a._lit_body.visible and a._cast_shadow.visible
			and a._lit_body.show_behind_parent and a._cast_shadow.show_behind_parent,
			"%s renders separate lit body and cast shadow" % label)
		_check(not Fighter.option3_contacts(a.option3_sheet_path(), a.option3_frame_index()).is_empty(), "%s has sole contact spans" % label)

	_reset(dir)
	a._enter_state(Fighter.State.DODGE)
	_sync(a)
	_check(is_equal_approx(float((a._lit_body.material as ShaderMaterial).get_shader_parameter("opacity")), 1.0), "%s dodge is fully opaque" % label)

	_reset(dir)
	sand.clear_all()
	for k in sand.spawned:
		sand.spawned[k] = 0
	sand.setup([a])
	a._take_damage(10000.0)
	sand._physics_process(0.0)
	var fall: Array = [a.option3_frame_index()]
	var early_dust := int(sand.spawned["knockdown"])
	var impact_dust := -1
	var grounded := true
	for i in 100:
		a._physics_process(0.01)
		sand._physics_process(0.01)
		var idx := a.option3_frame_index()
		_add(fall, idx)
		if idx == 34 and impact_dust < 0:
			impact_dust = int(sand.spawned["knockdown"])
		if not is_equal_approx(a.position.y, Arena.FLOOR_Y) or float(a.swing_motion_state()["offset_y"]) != 0.0:
			grounded = false
	_check(fall == [32, 33, 34, 12], "%s knockdown sequence: %s" % [label, str(fall)])
	_check(early_dust == 0 and impact_dust >= 16 and grounded, "%s knockdown dust starts on contact and fighter stays grounded" % label)
	_check(Fighter.OPT3_KNOCKDOWN_SETTLED < 1.2, "%s knockdown settles before the verdict" % label)
	_sync(a)
	var dead_rect: Vector4 = (a._lit_body.material as ShaderMaterial).get_shader_parameter("frame_rect")
	_check(is_equal_approx(dead_rect.x, 0.5) and is_equal_approx(dead_rect.y, 0.2), "%s lighting follows the current fallen frame" % label)

	sand._burst(Vector2(a.position.x, Arena.FLOOR_Y), 150, "knockdown", 0.0)
	_check(sand.puff_count() == SandFx.MAX_PUFFS and SandFx.MAX_PUFFS == 90, "%s sand effects respect the 90-puff cap" % label)
	sand.free()
	a.free()
	b.free()

func _sync(f: Fighter) -> void:
	var path := f.option3_sheet_path()
	var tex := f._option3_texture_for(path, f.body_color)
	f._sync_visual_layers(tex, path, f.option3_frame_index(), Fighter.OPT3_SCALE, Fighter.OPT3_SCALE, f.swing_motion_state())


func _test_scene() -> void:
	var settings := root.get_node_or_null("/root/Settings")
	if settings != null:
		settings.persist = false
	var m: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.blood_fx.persist = false
	m.start_round()
	await process_frame
	var fg: Node2D = m.combat_world.get_node_or_null("ForegroundSandDust")
	_check(fg != null and fg == m.arena.foreground_dust, "Main combat scene creates the foreground dust layer")
	if fg != null:
		_check(fg.z_index > m.player.z_index and fg.z_index > m.opponent.z_index and fg.z_index > m.sand_fx.z_index
			and fg.z_index < 5 and m.hud is CanvasLayer, "Foreground dust is above fighters and below the HUD")
		_check(fg.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Foreground dust uses nearest filtering")
	_check(is_equal_approx(SandFx.PIXEL, Arena.ART_SCALE) and m.sand_fx.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,
		"Sand puffs use native nearest-filtered pixels")
	_check(m.player._lit_body != null and m.opponent._lit_body != null, "Both main-scene fighters have lighting layers")
	m.player.reset(Arena.WORLD_CENTER_X - 210.0, 1)
	m.opponent.reset(Arena.WORLD_CENTER_X + 210.0, -1)
	_check(is_equal_approx(m.player.position.y, 661.0) and is_equal_approx(m.opponent.position.y, 661.0), "Main-scene fighters remain on FLOOR_Y")
	m.queue_free()
	await process_frame

extends SceneTree
## Job 97: Verify feet stay planted on the floor and inside the shadow for all 6 classes,
## modular Murmillo frames are grounded and all weapon variants render, and walk cycle
## does not slide in place when blocked.

var _passed := 0
var _failed := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)

func _measure_mod_max_y(f: Fighter, fi: int, xform: Transform2D) -> float:
	var cfg := f._effective_modular_murmillo_config()
	var tex := MurmilloModular.get_frame_texture(cfg, fi)
	var img := tex.get_image()
	var anc := MurmilloModular.anchor()
	var sc := Fighter.OPT3_SCALE / MurmilloModular.resolution_scale()
	var w := img.get_width()
	var h := img.get_height()
	var max_y := -999.0
	for py in range(maxi(0, int(anc.y) - 36), h):
		for px in range(0, w, 2):
			if img.get_pixel(px, py).a > 0.5:
				var tp := xform * Vector2((float(px) - anc.x) * sc, (float(py) - anc.y) * sc)
				if tp.y > max_y:
					max_y = tp.y
	return max_y

func _measure_opt3_max_y(f: Fighter, xform: Transform2D) -> float:
	var path := f.option3_sheet_path()
	var tex := f._option3_texture_for(path, f.body_color)
	var idx := f.option3_frame_index()
	var src := f.option3_frame_rect(idx)
	var img := tex.get_image()
	var ps := f.physique_scale()
	var scx := Fighter.OPT3_SCALE * ps.x
	var scy := Fighter.OPT3_SCALE * ps.y
	var max_y := -999.0
	for dy in range(90, 128):
		for dx in range(0, 128, 2):
			if img.get_pixel(int(src.position.x) + dx, int(src.position.y) + dy).a > 0.5:
				var tp := xform * Vector2((float(dx) - Fighter.OPT3_ANCHOR.x) * scx, (float(dy) - Fighter.OPT3_ANCHOR.y) * scy)
				if tp.y > max_y:
					max_y = tp.y
	return max_y

## Combined source-pixel -> fighter transform of one recorded sprite draw.
func _drawn_sprite_transform(g: Fighter, d: Dictionary) -> Transform2D:
	var dest: Rect2 = d["dest"]
	var size: Vector2 = d["source_size"]
	var rect_xf := Transform2D(Vector2(dest.size.x / size.x, 0.0), Vector2(0.0, dest.size.y / size.y), dest.position)
	return g.transform * (d["transform"] as Transform2D) * rect_xf


func _is_undistorted(xf: Transform2D) -> bool:
	var lx := xf.x.length()
	var ly := xf.y.length()
	return lx > 0.0 and ly > 0.0 and absf(xf.x.dot(xf.y)) <= 0.0005 * lx * ly and absf(lx - ly) <= 0.001 * maxf(lx, ly)


# Redraw and collect the sprite draws actually issued by _draw().
func _capture(g: Fighter) -> Array[Dictionary]:
	g.captured_sprite_draws.clear()
	g.capture_sprite_draws = true
	g.queue_redraw()
	await process_frame
	await process_frame
	g.capture_sprite_draws = false
	return g.captured_sprite_draws.duplicate()


func _test_undistorted_sprites() -> void:
	_check(_is_undistorted(Transform2D(Vector2(-2, 0), Vector2(0, 2), Vector2.ZERO)), "Mirroring with uniform scale is allowed")
	_check(not _is_undistorted(Transform2D(Vector2.RIGHT, Vector2(0.1, 1), Vector2.ZERO)), "Distortion check detects shear")
	_check(not _is_undistorted(Transform2D(Vector2(1.1, 0), Vector2(0, 1), Vector2.ZERO)), "Distortion check detects unequal x/y scale")
	var fighter_script := load("res://scripts/fighter.gd") as GDScript
	var modes: Array = [["modular", Fighter.GladiatorClass.MURMILLO], ["legacy", Fighter.GladiatorClass.MURMILLO], ["legacy", Fighter.GladiatorClass.THRAEX]]
	for cls in Fighter.GladiatorClass.values():
		modes.append(["option3", cls])
		modes.append(["family", cls])
	var states := [
		[Fighter.State.IDLE, Fighter.AttackKind.HIGH, 0.0],
		[Fighter.State.WALK, Fighter.AttackKind.HIGH, 0.0],
		[Fighter.State.ATTACK, Fighter.AttackKind.HIGH, 0.5],
		[Fighter.State.ATTACK, Fighter.AttackKind.HIGH, 1.0],
		[Fighter.State.ATTACK, Fighter.AttackKind.HIGH, 1.5],
		[Fighter.State.ATTACK, Fighter.AttackKind.LOW, 0.5],
		[Fighter.State.ATTACK, Fighter.AttackKind.LOW, 1.0],
		[Fighter.State.SPECIAL, Fighter.AttackKind.HIGH, 0.1],
		[Fighter.State.SPECIAL, Fighter.AttackKind.HIGH, 0.45],
		[Fighter.State.BLOCK, Fighter.AttackKind.HIGH, 0.12],
		[Fighter.State.BLOCK, Fighter.AttackKind.LOW, 0.12],
		[Fighter.State.HURT, Fighter.AttackKind.HIGH, 0.1],
		[Fighter.State.DODGE, Fighter.AttackKind.HIGH, 0.1],
		[Fighter.State.DEAD, Fighter.AttackKind.HIGH, 0.5],
	]
	var g: Fighter = fighter_script.new()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	for mode in modes:
		var kind: String = mode[0]
		var cls: int = mode[1]
		g.reset(420.0, 1)
		g.apply_class(cls)
		g.use_option3_sprites = kind != "legacy"
		g.set_modular_murmillo(kind == "modular", MurmilloModular.default_config() if kind == "modular" else {})
		g.set_family_friendly_sprites(kind == "family")
		var ok := true
		var motion_ok := true
		var draws := 0
		var detail := ""
		for i in states.size():
			var pose: Array = states[i]
			g.state = pose[0]
			g._current_attack = pose[1]
			g.block_height = pose[1]
			g._attack_outcome = ""
			g.victory_pose = false
			g.appeal_pose = false
			g.facing = 1 if i % 2 == 0 else -1
			g.scale.x = g.facing
			g.stamina = 0.0 if i == 1 or i == 0 else g.max_stamina
			g._breathe_time = 0.6 + float(i) * 0.37
			g._walk_anim_phase = 0.25
			g._block_age = 0.12
			g._hurt_duration = 0.35
			g._flash = 0.05 if i % 3 == 0 else 0.0
			if g.state == Fighter.State.ATTACK:
				var d: Dictionary = g.current_attack_timing()
				var phase: float = pose[2]
				if phase < 1.0:
					g._state_time = float(d["windup"]) * phase
				elif phase < 1.5:
					g._state_time = float(d["windup"]) + float(d["active"]) * 0.5
				else:
					g._state_time = float(d["windup"]) + float(d["active"]) + float(d["recovery"]) * 0.3
			else:
				g._state_time = float(pose[2])
			var recorded: Array[Dictionary] = await _capture(g)
			if recorded.is_empty():
				ok = false
				detail += " state %d drew no sprite;" % int(g.state)
			for rec in recorded:
				draws += 1
				var xf := _drawn_sprite_transform(g, rec)
				var pose_xf: Transform2D = rec["transform"]
				var translated := pose_xf.x.is_equal_approx(Vector2.RIGHT) and pose_xf.y.is_equal_approx(Vector2.DOWN)
				if not _is_undistorted(xf) or not translated:
					ok = false
					detail += " state %d: %s;" % [int(g.state), str(xf)]
			if recorded.size() > 0 and kind != "legacy":
				var motion := g.swing_motion_state()
				var pose_xf: Transform2D = recorded[0]["transform"]
				var expected_xf := g._fighter_motion_transform(motion, kind == "modular")
				if kind == "modular":
					# Job 100 follow-up: the modular Murmillo no longer takes the tell /
					# lunge / block / hurt slide or the tired offset; it draws with the
					# hit-stop shake plus the foot-lock offset only.
					var shake := 0.0
					if g._hitstop_timer > 0.0 and g._hitstop_shake_amp > 0.0:
						shake = 1.0 if fmod(g._hitstop_timer * 120.0, 2.0) < 1.0 else -1.0
						shake *= g._hitstop_shake_amp
					var lock_motion := motion.duplicate()
					lock_motion["offset_x"] = shake + MurmilloModular.foot_lock_offset(g, MurmilloModular.frame_index_for(g))
					expected_xf = g._fighter_motion_transform(lock_motion, false)
				if not pose_xf.is_equal_approx(expected_xf):
					motion_ok = false
		_check(ok and draws > 0, "%s %s draws every pose without shear, unequal x/y scale or rotation (%d draws)%s" % [kind, Fighter.class_name_of(cls), draws, detail])
		_check(motion_ok, "%s %s drawn sprite follows the motion transform" % [kind, Fighter.class_name_of(cls)])
	g.free()


func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var fighter_script := load("res://scripts/fighter.gd") as GDScript
	var f: Fighter = fighter_script.new()
	var opp: Fighter = fighter_script.new()
	root.add_child(f)
	root.add_child(opp)
	f.opponent = opp
	opp.opponent = f
	f.reset(420.0, 1)
	opp.reset(980.0, -1)

	# 1. Plain translation keeps y=0 strictly on the floor, even if an older caller passes deformation values
	var xform_ok := true
	for lean in [-0.35, -0.22, -0.12, 0.0, 0.12, 0.21, 0.35]:
		var xf := f._fighter_pose_transform(-26.0, 0.0, lean, 1.0, 0.90)
		if not xf.is_equal_approx(Transform2D(Vector2.RIGHT, Vector2.DOWN, Vector2(-26.0, 0.0))):
			xform_ok = false
		for fx in [-80.0, -50.0, 0.0, 50.0, 80.0]:
			var p := xf * Vector2(fx, 0.0)
			if absf(p.y) > 0.001:
				xform_ok = false
	_check(xform_ok, "Fighter pose transform only translates and keeps every floor point (x, 0) strictly at y = 0")

	# 2. All 14 modular Murmillo moves grounded at anchor (no sinking below floor or floating)
	_check(MurmilloModular.ensure_loaded(), "MurmilloModular loads cleanly")
	f.gladiator_class = Fighter.GladiatorClass.MURMILLO
	f.set_modular_murmillo(true, MurmilloModular.default_config())
	var standing_moves := [
		"idle", "advance", "retreat", "high_stab", "low_thrust",
		"block_high", "block_low", "shield_press", "back_step", "hurt", "victory", "appeal"
	]
	for mv in standing_moves:
		var s := MurmilloModular.move_frame(mv, 0.0)
		var e := MurmilloModular.move_frame(mv, 1.0)
		var ok := true
		for fi in range(s, e + 1):
			var my := _measure_mod_max_y(f, fi, Transform2D.IDENTITY)
			if my > 2.0 or my < -4.0:
				ok = false
		_check(ok, "Modular Murmillo move '%s' (%d..%d) has all frames grounded on floor" % [mv, s, e])

	# 3. Live combat poses for Modular Murmillo: never below floor or shadow
	var mod_poses := [
		["high_windup", Fighter.State.ATTACK, Fighter.AttackKind.HIGH, 0.50, ""],
		["high_active", Fighter.State.ATTACK, Fighter.AttackKind.HIGH, 1.15, ""],
		["high_whiff_rec", Fighter.State.ATTACK, Fighter.AttackKind.HIGH, 1.65, "whiff"],
		["high_block_rec", Fighter.State.ATTACK, Fighter.AttackKind.HIGH, 1.65, "blocked"],
		["low_windup", Fighter.State.ATTACK, Fighter.AttackKind.LOW, 0.50, ""],
		["low_active", Fighter.State.ATTACK, Fighter.AttackKind.LOW, 1.15, ""],
		["sig_windup", Fighter.State.SPECIAL, Fighter.AttackKind.HIGH, 0.50, ""],
		["sig_active", Fighter.State.SPECIAL, Fighter.AttackKind.HIGH, 1.30, ""],
		["block_high", Fighter.State.BLOCK, Fighter.AttackKind.HIGH, 0.12, ""],
		["block_low", Fighter.State.BLOCK, Fighter.AttackKind.LOW, 0.12, ""],
		["hurt", Fighter.State.HURT, Fighter.AttackKind.HIGH, 0.12, ""],
	]
	for p in mod_poses:
		f.state = p[1]
		f._current_attack = p[2]
		f.block_height = p[2]
		f._attack_outcome = p[4]
		if p[1] == Fighter.State.ATTACK:
			var d: Dictionary = f.current_attack_timing()
			var t_frac: float = p[3]
			if t_frac < 1.0:
				f._state_time = float(d["windup"]) * t_frac
			elif t_frac < 1.5:
				f._state_time = float(d["windup"]) + float(d["active"]) * 0.5
			else:
				f._state_time = float(d["windup"]) + float(d["active"]) + float(d["recovery"]) * 0.3
		elif p[1] == Fighter.State.SPECIAL:
			f._state_time = Fighter.CHARGE_WINDUP * 0.5 if float(p[3]) < 1.0 else Fighter.CHARGE_WINDUP + 0.12
		elif p[1] == Fighter.State.BLOCK:
			f._block_age = float(p[3])
		else:
			f._hurt_duration = 0.35
			f._state_time = float(p[3])
		var motion := f.swing_motion_state()
		var xf := f._fighter_pose_transform(float(motion["offset_x"]), float(motion["offset_y"]), float(motion["lean_rad"]), float(motion["scale_x"]), float(motion["scale_y"]))
		var fi := MurmilloModular.frame_index_for(f)
		var my := _measure_mod_max_y(f, fi, xf)
		var sh := f.ground_shadow_spec()
		var sh_bot := float((sh["centre"] as Vector2).y) + float(sh["outer_half_h"])
		_check(my <= 2.0 and my < sh_bot, "Modular Murmillo '%s' foot stays on floor and inside shadow (y=%.1f, shadow_bot=%.1f)" % [p[0], my, sh_bot])

	# 4. Wind-up frames render on modular Murmillo for Pompeii, Mainz, Fulham
	for weap in ["pompeii", "mainz", "fulham"]:
		var cfg := MurmilloModular.default_config()
		cfg["weapon"] = weap
		for fi in [34, 48, 49, 78, 79]:
			var weapon_tex := MurmilloModular.get_frame_texture(cfg, fi)
			_check(weapon_tex != null and weapon_tex.get_size() == MurmilloModular.frame_size(), "Modular Murmillo weapon '%s' frame %d renders at full frame size" % [weap, fi])

	# 5. All 5 other classes: feet stay on floor and inside shadow at peak wind-up pull-back
	var others := [
		[Fighter.GladiatorClass.SECUTOR, "secutor"],
		[Fighter.GladiatorClass.THRAEX, "thraex"],
		[Fighter.GladiatorClass.RETIARIUS, "retiarius"],
		[Fighter.GladiatorClass.HOPLOMACHUS, "hoplomachus"],
		[Fighter.GladiatorClass.PROVOCATOR, "provocator"],
	]
	for pair in others:
		f.gladiator_class = pair[0]
		f.set_modular_murmillo(false, {})
		for mode in ["high_windup", "low_windup", "sig_windup"]:
			if mode == "sig_windup":
				f.state = Fighter.State.SPECIAL
				f._state_time = 0.14
			else:
				f.state = Fighter.State.ATTACK
				f._current_attack = Fighter.AttackKind.LOW if mode == "low_windup" else Fighter.AttackKind.HIGH
				var d: Dictionary = f.current_attack_timing()
				f._state_time = float(d["windup"]) * 0.50
			var motion := f.swing_motion_state()
			var xf := f._fighter_pose_transform(float(motion["offset_x"]), float(motion["offset_y"]), float(motion["lean_rad"]), float(motion["scale_x"]), float(motion["scale_y"]))
			var my := _measure_opt3_max_y(f, xf)
			var sh := f.ground_shadow_spec()
			var sh_bot := float((sh["centre"] as Vector2).y) + float(sh["outer_half_h"])
			_check(my <= 2.0 and my < sh_bot, "%s '%s' foot stays on floor and inside shadow (y=%.1f, shadow_bot=%.1f)" % [pair[1], mode, my, sh_bot])

	# 6. Foot-sliding check: walk phase pauses when blocked against opponent, advances when moving
	f.gladiator_class = Fighter.GladiatorClass.MURMILLO
	f.set_modular_murmillo(true, MurmilloModular.default_config())
	f.reset(f.arena_right, 1)
	opp.reset(f.arena_right - 300.0, -1)
	f.move_input = 1.0
	f.state = Fighter.State.WALK
	f._stepping = true
	f._step_dir = 1.0
	f._step_pause = 0.0
	for _i in 10:
		f._physics_process(1.0 / 60.0)
	var stalled_phase := f._walk_anim_phase
	for _i in 10:
		f._physics_process(1.0 / 60.0)
	_check(absf(f._walk_anim_phase - stalled_phase) < 0.001, "Walk phase pauses when pinned with zero floor travel (before=%.3f, after=%.3f)" % [stalled_phase, f._walk_anim_phase])

	f.reset(400.0, 1)
	opp.reset(980.0, -1)
	f.move_input = 1.0
	for _i in 20:
		f._physics_process(1.0 / 60.0)
	_check(f._walk_anim_phase > 0.10, "Walk phase advances smoothly when moving freely (phase=%.3f)" % f._walk_anim_phase)

	f.visible = false
	opp.visible = false
	await _test_undistorted_sprites()
	f.free()
	opp.free()
	print("JOB97_FEET_GROUNDED_TEST: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

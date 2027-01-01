extends SceneTree

const FPS := 24
const DT := 1.0 / float(FPS)
const OUT_ROOT := "/workspace/rudis-art/sprint16-job102-3d/captures"

func _init() -> void:
	call_deferred("_run")

func _step_frames(m: Node2D, p: Fighter, o: Fighter, a: Arena, count: int, dir: String, frame_idx: int) -> int:
	for _i in range(count):
		p._physics_process(DT)
		p.queue_redraw()
		o.queue_redraw()
		a._process(DT)
		await process_frame
		await process_frame
		var img := root.get_texture().get_image()
		# Crop clean 960x540 central arena view focused on the two fighters
		img.save_png("%s/f_%04d.png" % [dir, frame_idx])
		frame_idx += 1
	return frame_idx

func _record_mode(m: Node2D, use_3d: bool, tag: String) -> void:
	var a: Arena = m.arena
	var p: Fighter = m.player
	var o: Fighter = m.opponent
	var c := a.world_center_x()

	var mcfg := MurmilloModular.default_config()
	mcfg["render_3d"] = use_3d
	m.menu.set_murmillo_options(mcfg)
	p.set_modular_murmillo(true, mcfg)
	p.set_3d_murmillo(use_3d)
	o.set_3d_murmillo(false)

	# --- 1. WALK (advance & retreat) ---
	var d_walk := "%s/%s_walk" % [OUT_ROOT, tag]
	DirAccess.make_dir_recursive_absolute(d_walk)
	p.reset(c - 260.0, 1)
	o.reset(c + 240.0, -1)
	p.set_3d_murmillo(use_3d)
	a.reset_camera()
	for _w in 6:
		a._process(DT)
		await process_frame
	# Save crisp guard still
	root.get_texture().get_image().save_png("%s/%s_guard_still.png" % [OUT_ROOT, tag])

	var fi := 0
	p.move_input = 0.0
	fi = await _step_frames(m, p, o, a, 12, d_walk, fi)
	p.move_input = 1.0
	fi = await _step_frames(m, p, o, a, 32, d_walk, fi)
	p.move_input = 0.0
	fi = await _step_frames(m, p, o, a, 8, d_walk, fi)
	p.move_input = -1.0
	fi = await _step_frames(m, p, o, a, 32, d_walk, fi)
	p.move_input = 0.0
	fi = await _step_frames(m, p, o, a, 10, d_walk, fi)
	print("Recorded ", tag, " walk: ", fi, " frames")

	# --- 2. ATTACKS (high stab, low thrust, shield press) ---
	var d_atk := "%s/%s_attacks" % [OUT_ROOT, tag]
	DirAccess.make_dir_recursive_absolute(d_atk)
	p.reset(c - 150.0, 1)
	o.reset(c + 150.0, -1)
	p.set_3d_murmillo(use_3d)
	a.reset_camera()
	for _w in 4:
		a._process(DT)
		await process_frame

	fi = 0
	fi = await _step_frames(m, p, o, a, 8, d_atk, fi)
	p.try_attack(Fighter.AttackKind.HIGH)
	fi = await _step_frames(m, p, o, a, 20, d_atk, fi)
	fi = await _step_frames(m, p, o, a, 8, d_atk, fi)
	p.try_attack(Fighter.AttackKind.LOW)
	fi = await _step_frames(m, p, o, a, 20, d_atk, fi)
	fi = await _step_frames(m, p, o, a, 8, d_atk, fi)
	p.try_signature()
	fi = await _step_frames(m, p, o, a, 22, d_atk, fi)
	fi = await _step_frames(m, p, o, a, 10, d_atk, fi)
	print("Recorded ", tag, " attacks: ", fi, " frames")

	# --- 3. BLOCK & HURT ---
	var d_blk := "%s/%s_block_hurt" % [OUT_ROOT, tag]
	DirAccess.make_dir_recursive_absolute(d_blk)
	p.reset(c - 150.0, 1)
	o.reset(c + 150.0, -1)
	p.set_3d_murmillo(use_3d)
	a.reset_camera()
	for _w in 4:
		a._process(DT)
		await process_frame

	fi = 0
	fi = await _step_frames(m, p, o, a, 8, d_blk, fi)
	p.wants_block = true
	p.block_height = Fighter.AttackKind.HIGH
	fi = await _step_frames(m, p, o, a, 18, d_blk, fi)
	p.block_height = Fighter.AttackKind.LOW
	fi = await _step_frames(m, p, o, a, 18, d_blk, fi)
	p.wants_block = false
	fi = await _step_frames(m, p, o, a, 8, d_blk, fi)
	p._hurt_duration = 0.45
	p._flash = Fighter.FLASH_TIME
	p._enter_state(Fighter.State.HURT)
	fi = await _step_frames(m, p, o, a, 18, d_blk, fi)
	fi = await _step_frames(m, p, o, a, 10, d_blk, fi)
	print("Recorded ", tag, " block_hurt: ", fi, " frames")

	# --- 4. FALL, APPEAL, GET-UP & VICTORY ---
	var d_fv := "%s/%s_fall_verdict" % [OUT_ROOT, tag]
	DirAccess.make_dir_recursive_absolute(d_fv)
	p.reset(c - 150.0, 1)
	o.reset(c + 170.0, -1)
	p.set_3d_murmillo(use_3d)
	a.reset_camera()
	for _w in 4:
		a._process(DT)
		await process_frame

	fi = 0
	fi = await _step_frames(m, p, o, a, 8, d_fv, fi)
	p._enter_state(Fighter.State.DEAD)
	fi = await _step_frames(m, p, o, a, 28, d_fv, fi)
	p.appeal_pose = true
	fi = await _step_frames(m, p, o, a, 26, d_fv, fi)
	p.appeal_pose = false
	p._enter_state(Fighter.State.IDLE)
	p.play_get_up(1.0)
	fi = await _step_frames(m, p, o, a, 26, d_fv, fi)
	p._get_up_timer = 0.0
	p.victory_pose = true
	fi = await _step_frames(m, p, o, a, 26, d_fv, fi)
	print("Recorded ", tag, " fall_verdict: ", fi, " frames")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_ROOT)
	var settings := root.get_node_or_null("GameSettings")
	if settings != null:
		settings.persist = false
	var m: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.blood_fx.persist = false
	m._apply_violence_level(BloodFx.Level.MEDIUM, false)
	m.menu.set_selected_arena_id("colosseum")
	m.start_round()
	m.player_controller.set_physics_process(false)
	m.ai_controller.set_physics_process(false)
	m.player.set_physics_process(false)
	m.opponent.set_physics_process(false)
	m.hud.visible = false
	m.touch_controls.visible = false
	if m.arena_ritual != null and m.arena_ritual.is_active():
		m.arena_ritual.skip()
	m.arena.set_process(false)

	# Ensure Live-3D Colosseum is loaded
	for _i in 10:
		await process_frame

	await _record_mode(m, false, "live2d")
	await _record_mode(m, true, "real3d")

	print("CAPTURE_JOB102_DONE")
	quit(0)

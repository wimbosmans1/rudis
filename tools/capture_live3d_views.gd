extends SceneTree
## Captures real Godot 4.7.2 Live-3D (HD-2D) Colosseum + 2D fighter screenshots
## at Left Gate, Centre Pulvinar, Right Gate, and Wide Centre Separation.

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var settings := root.get_node_or_null("/root/Settings")
	if settings != null:
		settings.persist = false
	var m: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.blood_fx.persist = false
	m.menu.set_selected_arena_id("colosseum")
	m.start_round()
	m.player_controller.set_physics_process(false)
	m.ai_controller.set_physics_process(false)
	m.player.set_physics_process(false)
	m.opponent.set_physics_process(false)
	if m.arena_ritual != null and m.arena_ritual.is_active():
		m.arena_ritual.skip()
	# Hide HUD & touch controls for clean pure-arena + fighter inspection (keep one with HUD too)
	var a: Arena = m.arena
	a.set_process(false)
	var b := a.fighter_bounds()
	var c := a.world_center_x()

	var out_dir := "/workspace/rudis-art/sprint12-job91-oval-arena-blender/previews/live3d_godot"
	DirAccess.make_dir_recursive_absolute(out_dir)

	print("LIVE 3D ACTIVE:", a.is_live_3d())
	if a.is_live_3d():
		print("FLOOR_Y projected:", a._backdrop_3d.projected_floor_screen_y(), "px/m:", a._backdrop_3d.projected_px_per_m())

	var shots := [
		["left_gate.png", b.x + 120.0, b.x + 500.0, true],
		["centre_pulvinar.png", c - 210.0, c + 210.0, true],
		["right_gate.png", b.y - 500.0, b.y - 120.0, true],
		["centre_wide.png", c - 460.0, c + 460.0, false],
	]

	for s in shots:
		var fname: String = s[0]
		var px: float = s[1]
		var ox: float = s[2]
		var show_hud: bool = s[3]
		m.hud.visible = show_hud
		m.touch_controls.visible = false
		m.player.reset(px, 1)
		m.opponent.reset(ox, -1)
		a.reset_camera()
		# Wait 4 frames so SubViewport renders and updates ViewportTexture cleanly
		for _i in 4:
			await process_frame
		var img := root.get_texture().get_image()
		var full_path := out_dir + "/" + fname
		img.save_png(full_path)
		print("SAVED:", full_path, "cam_x_m=", a._backdrop_3d.camera_x_meters(), "floor_y=", a._backdrop_3d.projected_floor_screen_y(), "px_per_m=", a._backdrop_3d.projected_px_per_m())

	m.queue_free()
	await process_frame
	quit(0)

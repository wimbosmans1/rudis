extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var settings := root.get_node_or_null("GameSettings")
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
	var a: Arena = m.arena
	a.set_process(false)
	var b := a.fighter_bounds()
	var c := a.world_center_x()

	var out_dir := "/workspace/rudis-art/sprint12-job91-oval-arena-live3d-v2/previews_final"
	DirAccess.make_dir_recursive_absolute(out_dir)

	# 1. 16:9 (1280x720) 9-position sweep
	var n := 9
	for i in range(n):
		var frac := float(i) / float(n - 1)
		var mid := lerpf(b.x + 150.0, b.y - 150.0, frac)
		var px := clampf(mid - 160.0, b.x + 40.0, b.y - 40.0)
		var ox := clampf(mid + 160.0, b.x + 40.0, b.y - 40.0)
		m.hud.visible = (i == 0 or i == 4 or i == 8)
		m.touch_controls.visible = false
		m.player.reset(px, 1)
		m.opponent.reset(ox, -1)
		a.reset_camera()
		for _f in 5:
			await process_frame
		var img := root.get_texture().get_image()
		var fname := "sweep_%02d.png" % i
		img.save_png(out_dir + "/" + fname)
		print("16:9 ", fname, " cam_x_m=", snappedf(a._backdrop_3d.camera_x_meters(), 0.01),
			" floor_y=", snappedf(a._backdrop_3d.projected_floor_screen_y(), 0.05),
			" ppm=", snappedf(a._backdrop_3d.projected_px_per_m(), 0.1))

	# 2. iPhone 17 Pro 19.5:9 landscape (1566x720) with simulated asymmetric side-strip layout (left strip 110 px, right strip 220 px)
	get_root().size = Vector2i(1566, 720)
	get_root().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	m.touch_controls.visible = false
	m.hud.visible = true
	var area := Rect2(110.0, 12.0, 1236.0, 695.25)
	var z := area.size.x / Arena.WIDTH
	m.position = area.position
	m.scale = Vector2(z, z)
	m.hud.offset = area.position
	m.hud.scale = Vector2(z, z)
	for _f in 4:
		await process_frame
	for entry in [["iphone_left.png", b.x + 150.0], ["iphone_centre.png", c], ["iphone_right.png", b.y - 150.0]]:
		var fname: String = entry[0]
		var mid: float = entry[1]
		var px := clampf(mid - 160.0, b.x + 40.0, b.y - 40.0)
		var ox := clampf(mid + 160.0, b.x + 40.0, b.y - 40.0)
		m.player.reset(px, 1)
		m.opponent.reset(ox, -1)
		a.reset_camera()
		for _f in 5:
			await process_frame
		var img := root.get_texture().get_image()
		img.save_png(out_dir + "/" + fname)
		var left_black := 0
		var right_black := 0
		for yy in range(0, img.get_height(), 4):
			var cl := img.get_pixel(4, yy)
			var cr := img.get_pixel(img.get_width() - 5, yy)
			if cl.r < 0.02 and cl.g < 0.02 and cl.b < 0.02: left_black += 1
			if cr.r < 0.02 and cr.g < 0.02 and cr.b < 0.02: right_black += 1
		print("IPHONE ", fname, " img=", img.get_size(), " vp=", a._backdrop_3d.viewport.size,
			" vr=", a._backdrop_3d.current_view_rect(),
			" floor_y=", snappedf(a._backdrop_3d.projected_floor_screen_y(), 0.05),
			" ppm=", snappedf(a._backdrop_3d.projected_px_per_m(), 0.1),
			" left_black=", left_black, " right_black=", right_black)

	m.queue_free()
	await process_frame
	quit(0)

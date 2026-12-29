extends SceneTree
## Job 91 Live-3D (HD-2D) Colosseum prototype tests:
## Verifies GLB loading, SubViewport + Camera3D (1.4 m / 50 mm / +12 deg),
## exact FLOOR_Y = 661.0 & metric scale alignment from left gate to right gate,
## zero NaN/errors, and clean fallback to 2D panoramic / layered arenas.

var _passed := 0
var _failed := 0
var m: Node2D
var a: Arena

func _init() -> void:
	call_deferred("_run")

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		print("FAIL: ", msg)

func _near(x: float, y: float, eps: float = 0.25) -> bool:
	return not is_nan(x) and not is_nan(y) and absf(x - y) <= eps

func _place(p: float, o: float) -> void:
	m.player.reset(p, 1)
	m.opponent.reset(o, -1)

func _run() -> void:
	await process_frame
	var settings := root.get_node_or_null("/root/Settings")
	if settings != null:
		settings.persist = false
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.blood_fx.persist = false
	m.menu.set_selected_arena_id("colosseum")
	m.start_round()
	m.player_controller.set_physics_process(false)
	m.ai_controller.set_physics_process(false)
	m.player.set_physics_process(false)
	m.opponent.set_physics_process(false)
	a = m.arena
	a.set_process(false)

	_test_glb_and_rig()
	_test_camera_tracking_and_floor_lock()
	_test_wide_iphone_fullscreen_frustum()
	_test_fallback_and_arena_switch()

	print("Job 91 Live-3D tests: %d passed, %d failed" % [_passed, _failed])
	m.queue_free()
	await process_frame
	quit(0 if _failed == 0 else 1)

func _test_glb_and_rig() -> void:
	_check(ResourceLoader.exists("res://assets/art/arena/colosseum_3d/colosseum.glb"), "Colosseum GLB exists in assets")
	_check(a.is_live_3d(), "Colosseum activates Live-3D HD-2D backdrop")
	_check(a._backdrop_3d != null, "Arena3DBackdrop node is instantiated")
	if not a.is_live_3d():
		return
	var bd: Arena3DBackdrop = a._backdrop_3d
	_check(bd.viewport != null and bd.viewport.own_world_3d, "SubViewport owns its own World3D")
	_check(bd.viewport.msaa_3d == Viewport.MSAA_DISABLED, "MSAA is disabled for crisp HD-2D & WebGL2 speed")
	_check(bd.viewport.size == Arena3DBackdrop.VIEWPORT_SIZE, "SubViewport uses crisp HD-2D resolution")
	_check(bd.camera != null and bd.camera.current, "Camera3D is active inside SubViewport")
	_check(bd.arena_instance != null, "Colosseum GLB scene is instanced under WorldRoot")
	_check(bd.get_texture() != null, "ViewportTexture is available for Arena._draw()")
	_check(_near(bd.camera.position.y, 1.4, 0.001), "Camera3D height is exactly 1.4 m")
	_check(_near(bd.camera.rotation_degrees.x, 12.0, 0.01), "Camera3D upward pitch is exactly +12 deg")
	_check(_near(Arena3DBackdrop.CAMERA_LENS_MM, 50.0, 0.001), "Camera3D focal length constant is 50 mm")
	_check(a.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Arena displays SubViewport with nearest-neighbour crispness")

func _test_camera_tracking_and_floor_lock() -> void:
	if not a.is_live_3d():
		return
	var bd: Arena3DBackdrop = a._backdrop_3d
	var b := a.fighter_bounds()
	var c := a.world_center_x()

	_place(c - 210.0, c + 210.0)
	a.reset_camera()
	_check(_near(bd.camera_x_meters(), 0.0, 0.01), "Centre camera sits at X = 0.0 m")
	_check(_near(bd.projected_floor_screen_y(), Arena.FLOOR_Y, 0.2), "Centre Z=0 sand floor locks to FLOOR_Y (661.0)")
	_check(_near(bd.projected_px_per_m(), Arena3DBackdrop.SCREEN_PX_PER_M * a.arena_camera_zoom, 0.5), "Centre 3D metric scale matches 145 * zoom px/m")

	var all_floor_ok := true
	var all_scale_ok := true
	var all_finite := true
	var prev_x := -999.0
	var monotonic := true
	var x := b.x
	while x <= b.y - 200.0:
		for gap in [220.0, 880.0]:
			if x + float(gap) > b.y:
				continue
			_place(x, x + float(gap))
			a.reset_camera()
			a.update_camera(1.0 / 60.0)
			var cx := bd.camera_x_meters()
			var fy := bd.projected_floor_screen_y()
			var ppm := bd.projected_px_per_m()
			all_finite = all_finite and not is_nan(cx) and not is_nan(fy) and not is_nan(ppm)
			all_floor_ok = all_floor_ok and _near(fy, Arena.FLOOR_Y, 0.25)
			all_scale_ok = all_scale_ok and _near(ppm, Arena3DBackdrop.SCREEN_PX_PER_M * a.arena_camera_zoom, 0.6)
			if gap == 220.0:
				if cx < prev_x - 0.01:
					monotonic = false
				prev_x = cx
		x += 500.0

	_check(all_finite, "3D camera tracking produces zero NaN values across full oval")
	_check(all_floor_ok, "3D sand floor remains locked to FLOOR_Y=661.0 from left gate to right gate")
	_check(all_scale_ok, "3D metric px/m scale remains locked to 2D CombatWorld zoom across full oval")
	_check(monotonic, "3D camera X advances monotonically from left gate to right gate")
	_check(bd.camera_x_meters() > 15.0, "Right gate camera reaches positive 3D meters")

	_place(b.x + 10.0, b.x + 250.0)
	a.reset_camera()
	_check(bd.camera_x_meters() < -15.0, "Left gate camera reaches negative 3D meters")

func _test_fallback_and_arena_switch() -> void:
	a.set_use_live_3d(false)
	_check(not a.is_live_3d(), "Disabling live 3D falls back cleanly")
	_check(a.is_single_oval(), "2D single-oval panorama remains active as fallback")

	a.set_use_live_3d(true)
	_check(a.is_live_3d(), "Re-enabling live 3D restores Colosseum 3D backdrop")

	a.set_arena("pompeii")
	_check(a.is_live_3d(), "Job 85: Pompeii loads its own Live-3D GLB")
	_check(a._backdrop_3d.loaded_arena_id == "pompeii" and not ("colosseum" in a._backdrop_3d.glb_path),
		"Non-Colosseum arena (Pompeii) does not use Colosseum 3D GLB")
	_check(not a.is_single_oval(), "Pompeii does not use Colosseum 2D single-oval panorama")

	a.set_arena("colosseum")
	_check(a.is_live_3d(), "Switching back to Colosseum restores Live-3D backdrop")

func _test_wide_iphone_fullscreen_frustum() -> void:
	if not a.is_live_3d():
		return
	var bd: Arena3DBackdrop = a._backdrop_3d
	var c := a.world_center_x()
	# Simulate iPhone 17 Pro 19.5:9 landscape with asymmetric side touch-control strips
	var wide_vr := Rect2(-114.0, -12.0, 1622.0, 746.0)
	bd.sync_camera(c, 0.72, c, wide_vr)
	_check(bd.viewport.size.x > bd.viewport.size.y * 2.0, "SubViewport dynamically expands horizontally for 19.5:9 iPhone landscape")
	_check(_near(bd.projected_floor_screen_y(), Arena.FLOOR_Y, 0.25), "Asymmetric iPhone wide frustum keeps Z=0 locked to FLOOR_Y=661.0")
	_check(_near(bd.projected_px_per_m(), Arena3DBackdrop.SCREEN_PX_PER_M * 0.72, 0.6), "Asymmetric iPhone wide frustum preserves 1:1 metric scale")
	# Restore standard 16:9 rect
	bd.sync_camera(c, 0.72, c, Rect2(0.0, 0.0, Arena.WIDTH, Arena.HEIGHT))

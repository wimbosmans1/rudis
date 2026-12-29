extends SceneTree
## Job 85: 45 Live-3D Historical Arenas wiring, camera bounds, Sutri offset,
## on-demand loading/unloading, Free Play & Career flows, and 2D fallback tests.

const Arena3DCatalogRef := preload("res://scripts/arena_3d_catalog.gd")

var passed := 0
var failed := 0
var m: Node2D
var a: Arena


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", label)


func _near(v: float, target: float, tol: float = 0.5) -> bool:
	return absf(v - target) <= tol


func _has_mesh_named(node: Node, needle: String) -> bool:
	if node is MeshInstance3D and needle in node.name.to_lower():
		return true
	for c in node.get_children():
		if _has_mesh_named(c, needle):
			return true
	return false


func _has_sand_shader(node: Node) -> bool:
	if node is MeshInstance3D and "sand" in node.name.to_lower():
		var mi := node as MeshInstance3D
		if mi.get_surface_override_material(0) is ShaderMaterial:
			return true
	for c in node.get_children():
		if _has_sand_shader(c):
			return true
	return false


func _run() -> void:
	var settings := root.get_node_or_null("GameSettings")
	if settings != null:
		settings.persist = false
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.blood_fx.persist = false
	a = m.arena

	_test_catalog_45_mappings()
	_test_all_45_camera_and_bounds()
	await _test_representative_glb_loads_and_sutri()
	await _test_free_play_and_career_on_demand()
	await _test_unload_and_fallback()

	print("Job 85 45-Arenas Live-3D tests: %d passed, %d failed" % [passed, failed])
	m.queue_free()
	await process_frame
	quit(0 if failed == 0 else 1)


func _test_catalog_45_mappings() -> void:
	var game_ids := HistoricalData.amphitheatre_ids()
	_check(game_ids.size() == 45, "HistoricalData has 45 amphitheatres")
	_check(Arena3DCatalogRef.ARENAS.size() == 45, "Arena3DCatalog has all 45 amphitheatres")

	var all_mapped := true
	var all_urls_ok := true
	var all_local_ok := true
	for id in game_ids:
		var cfg := Arena3DCatalogRef.get_arena(id)
		if cfg.is_empty():
			all_mapped = false
			continue
		if id == "colosseum":
			if not bool(cfg.get("bundled", false)) or not ResourceLoader.exists(str(cfg.get("res_path", ""))):
				all_urls_ok = false
		else:
			var url := str(cfg.get("web_url", ""))
			var sha := str(cfg.get("sha256_12", ""))
			if bool(cfg.get("bundled", true)) or not url.begins_with("arenas/" + id + ".glb?v=") or sha.length() != 12:
				all_urls_ok = false
			var lp := Arena3DCatalogRef.resolve_local_glb_path(id)
			if lp.is_empty() or not FileAccess.file_exists(lp):
				all_local_ok = false

	_check(all_mapped, "All 45 HistoricalData venue IDs map 1-to-1 to Arena3DCatalog")
	_check(all_urls_ok, "Colosseum is bundled and all 44 new venues have versioned relative web URLs")
	_check(all_local_ok, "All 44 new venue GLBs resolve locally for native/editor/headless runs")


func _test_all_45_camera_and_bounds() -> void:
	var all_bounds_ok := true
	var all_cam_ok := true
	var all_zoom_ok := true
	var max_reach := (Arena.WIDTH * 0.5 - Arena.FRAME_MARGIN) / Arena.OVAL_ZOOM_CLOSE

	for id in HistoricalData.amphitheatre_ids():
		a.set_arena(id, false)
		var cfg := a.live_3d_config()
		var c := a.world_center_x()
		var fb := a.fighter_bounds()
		var cb := a.active_camera_bounds(Arena.OVAL_ZOOM_CLOSE)
		var z_close := a.active_target_zoom(200.0)
		var z_wide := a.active_target_zoom(1200.0)

		if fb.x >= fb.y or fb.x < 0.0 or fb.y > a.world_width():
			all_bounds_ok = false
		if id != "colosseum":
			var play_half := float(cfg["playable_half_width_m"]) * Arena3DBackdrop.SCREEN_PX_PER_M
			var cam_max := float(cfg["camera_max_x_m"]) * Arena3DBackdrop.SCREEN_PX_PER_M
			if (fb.y - c) > play_half + 0.5 or (fb.y - c) > cam_max + max_reach + 0.5:
				all_bounds_ok = false
			if (cb.y - c) > cam_max + 0.5 or (c - cb.x) > cam_max + 0.5:
				all_cam_ok = false
		if not (_near(z_close, Arena.OVAL_ZOOM_CLOSE, 0.01) and _near(z_wide, Arena.OVAL_ZOOM_WIDE, 0.01)):
			all_zoom_ok = false

	_check(all_bounds_ok, "All 45 arenas keep fighter bounds inside physical walls/gates and visible camera frame")
	_check(all_cam_ok, "All 44 new arenas clamp 2D/3D camera travel to ellipse-bounded camera_max_x_m")
	_check(all_zoom_ok, "All 45 arenas use consistent 70-72% Live-3D metric framing zoom")


func _test_representative_glb_loads_and_sutri() -> void:
	Arena3DBackdrop.clear_cache()
	var sample_ids := ["pompeii", "sutri", "verona", "arles", "leptis_magna", "xanten", "colosseum"]
	for id in sample_ids:
		a.set_arena(id, true)
		await process_frame
		_check(a.is_live_3d(), "GLB loads cleanly for " + id)
		var bd: Arena3DBackdrop = a._backdrop_3d
		_check(bd.loaded_arena_id == id, "Backdrop tracks loaded_arena_id == " + id)
		_check(_has_mesh_named(bd.arena_instance, "crowd"), "Crowd strips mesh present in " + id)
		_check(_has_sand_shader(bd.arena_instance), "Procedural sand detail shader applied in " + id)

		# Verify floor lock & 1:1 metric scale
		a.reset_camera()
		_check(_near(bd.projected_floor_screen_y(), Arena.FLOOR_Y, 0.25), id + " locks Z=0 to FLOOR_Y=661.0")
		_check(_near(bd.projected_px_per_m(), Arena3DBackdrop.SCREEN_PX_PER_M * a.arena_camera_zoom, 0.6), id + " preserves 145 px/m scale")

		if id == "sutri":
			_check(_near(bd.play_axis_z_m, -4.601, 0.002), "Sutri play_axis_z_m == -4.601")
			_check(_near(bd.arena_instance.position.z, 4.601, 0.002), "Sutri shifts arena_instance.position.z by +4.601 (no double-apply)")
			_check(_near(bd.camera.position.z, Arena3DBackdrop.compute_camera_distance_m(a.arena_camera_zoom), 0.01),
				"Sutri keeps camera.position.z at standard relative Z distance")
			var fb := a.fighter_bounds()
			m.player.reset(fb.y - 200.0, 1)
			m.opponent.reset(fb.y - 10.0, -1)
			a.reset_camera()
			_check(_near(bd.camera_x_meters(), 4.574, 0.05), "Sutri right extreme clamps 3D camera to +4.574 m")
			m.player.reset(fb.x + 10.0, 1)
			m.opponent.reset(fb.x + 200.0, -1)
			a.reset_camera()
			_check(_near(bd.camera_x_meters(), -4.574, 0.05), "Sutri left extreme clamps 3D camera to -4.574 m")


func _test_free_play_and_career_on_demand() -> void:
	# Browsing Free Play menu should NOT download/instantiate external 3D arena
	m.menu.set_selected_arena_id("verona")
	m.menu.arena_chosen.emit("verona")
	await process_frame
	_check(a.arena_id == "verona", "Free Play selection updates arena_id to verona")
	_check(not a.is_live_3d(), "Browsing Free Play menu defers external 3D load until fight starts")

	# Starting Free Play bout loads Verona on demand
	m.start_round()
	await process_frame
	_check(a.is_live_3d() and a._backdrop_3d.loaded_arena_id == "verona", "Free Play start_round loads Verona Live-3D")

	# Career bout loads career.current_arena_id on demand
	m.career.start_new(CareerState.Role.SLAVE)
	m.career.current_arena_id = "arles"
	m.start_career_bout()
	await process_frame
	_check(a.is_live_3d() and a._backdrop_3d.loaded_arena_id == "arles", "Career start_career_bout loads Arles Live-3D")

	# Verify only one ArenaMeshRoot exists (previous arena freed)
	var mesh_roots := 0
	for child in a._backdrop_3d.world_root.get_children():
		if child.name.begins_with("ArenaMeshRoot"):
			mesh_roots += 1
	_check(mesh_roots == 1, "Switching arenas frees the previous ArenaMeshRoot (only 1 active)")

	# Leaving fight to title unloads external 3D arena
	m._on_career_back_to_title()
	await process_frame
	_check(not a.is_live_3d(), "Returning to title frees external 3D arena")


func _test_unload_and_fallback() -> void:
	a.set_arena("pompeii", true)
	await process_frame
	_check(a.is_live_3d(), "Pompeii loaded before unload test")
	a.unload_live_3d()
	await process_frame
	_check(not a.is_live_3d() and a._backdrop_3d.arena_instance == null, "unload_live_3d frees arena_instance cleanly")

	# Simulate download failure / offline fallback
	Arena3DBackdrop.clear_cache()
	var bd: Arena3DBackdrop = a._backdrop_3d
	bd.force_remote_load = true
	bd.remote_base_url = ""
	a.set_arena("nimes", true)
	await process_frame
	_check(not a.is_live_3d() and not a.is_loading_live_3d(), "Missing remote/local GLB falls back cleanly without hanging")
	_check(not bd.last_error.is_empty(), "Failure records diagnostic last_error")
	_check(a.fighter_bounds().x < a.fighter_bounds().y, "Fallback fight still has valid playable fighter bounds")
	_check(_near(a.world_to_screen(Vector2(a.world_center_x(), Arena.FLOOR_Y)).y, Arena.FLOOR_Y, 0.25),
		"Fallback fight keeps FLOOR_Y aligned")

	# Restore normal mode
	bd.force_remote_load = false
	a.set_arena("colosseum", true)
	await process_frame
	_check(a.is_live_3d() and bd.loaded_arena_id == "colosseum", "Colosseum restores cleanly after fallback test")

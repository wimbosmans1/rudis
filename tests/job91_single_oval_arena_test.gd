extends SceneTree
## Job 91: single-oval Colosseum, non-repeating layers and wider camera.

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

func _near(x: float, y: float, eps: float = 0.1) -> bool:
	return absf(x - y) <= eps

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

	_test_layers()
	_test_bounds()
	_test_camera()
	_test_facing()
	_test_fallback()

	print("Job 91 tests: %d passed, %d failed" % [_passed, _failed])
	m.queue_free()
	await process_frame
	quit(0 if _failed == 0 else 1)

func _test_layers() -> void:
	_check(a.is_single_oval(), "Colosseum uses the single-oval panorama")
	_check(a._oval_textures.size() == 5, "Five panorama layers are loaded")
	if not a.is_single_oval():
		return
	_check(_near(a.world_width(), 8000.0), "World width matches the 3000 px panorama")
	_check(a.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Arena uses nearest-neighbour filtering")
	for i in a._oval_textures.size():
		var tiles: Array = a._oval_textures[i]
		_check(tiles.size() == 3, "Layer %d has three mobile tiles" % i)
		var total := 0
		for k in tiles.size():
			var tex := tiles[k] as Texture2D
			_check(tex != null, "Layer %d tile %d loads" % [i, k])
			if tex == null:
				continue
			total += tex.get_width()
			_check(tex.get_width() <= 1000 and tex.get_height() <= 849, "Layer %d tile %d fits mobile texture limits" % [i, k])
			var tile := a.single_oval_tile(i, k)
			_check(not bool(tile["mirrored"]), "Layer %d tile %d is not mirrored" % [i, k])
			var mapped := a.layer_tiles(tex, Arena.PARALLAX_PODIUM)
			_check(mapped.size() == 1 and not bool(mapped[0]["mirrored"]), "Layer %d tile %d is drawn only once" % [i, k])
			if k > 0:
				var prev: Rect2 = a.single_oval_tile(i, k - 1)["rect"]
				var cur: Rect2 = tile["rect"]
				_check(_near(prev.end.x, cur.position.x), "Layer %d tiles %d and %d are contiguous" % [i, k - 1, k])
		_check(total == 3000, "Layer %d spans exactly one panorama" % i)

func _test_bounds() -> void:
	var b := a.fighter_bounds()
	var c := a.world_center_x()
	_check(_near(m.player.position.x, c - Arena.SPAWN_OFFSET) and _near(m.opponent.position.x, c + Arena.SPAWN_OFFSET), "Fighters spawn around the Colosseum centre")
	_check(b.x >= 200.0 * Arena.ART_SCALE, "Left fighter bound is inside Porta Sanavivaria")
	_check(b.y <= 2800.0 * Arena.ART_SCALE, "Right fighter bound is inside Porta Libitinaria")
	_check(_near(b.x + b.y, a.world_width()), "Fighter bounds are symmetric")
	for f in [m.player, m.opponent]:
		_check(_near(f.arena_left, b.x) and _near(f.arena_right, b.y), "%s uses the Colosseum gate bounds" % f.name)
		_check(_near(f.position.y, 661.0), "%s remains grounded at 661" % f.name)
	_check(Arena.FLOOR_Y == 661.0, "FLOOR_Y remains 661")
	_check(_near(m.blood_fx.world_right, a.world_width()), "Combat effects use the expanded world")

	_place(b.x + 10.0, b.x + 400.0)
	m.player.position.x = -500.0
	m.player._physics_process(1.0 / 60.0)
	_check(_near(m.player.position.x, b.x), "Player stops inside the left gate")
	_place(b.y - 400.0, b.y - 10.0)
	m.opponent.position.x = a.world_width() + 500.0
	m.opponent._physics_process(1.0 / 60.0)
	_check(_near(m.opponent.position.x, b.y), "Opponent stops inside the right gate")

func _inside(r: Rect2) -> bool:
	return r.position.x >= 0.0 and r.position.y >= 0.0 and r.end.x <= Arena.WIDTH and r.end.y <= Arena.HEIGHT

func _test_camera() -> void:
	var b := a.fighter_bounds()
	var c := a.world_center_x()
	var view := Rect2(0, 0, Arena.WIDTH, Arena.HEIGHT)
	_place(c - 210.0, c + 210.0)
	a.reset_camera()
	_check(_near(a.arena_camera_x, c), "Camera starts at the centre")
	_check(_near(a.arena_camera_zoom, a.active_target_zoom(420.0), 0.001), "Centre camera uses dynamic combat zoom")
	_check(a.arena_camera_zoom >= Arena.OVAL_ZOOM_WIDE and a.arena_camera_zoom <= Arena.OVAL_ZOOM_CLOSE, "Centre zoom sits within combat zoom range")

	_place(b.x, b.x + 176.0)
	a.reset_camera()
	_check(a.single_oval_tile(2, 0)["rect"].position.x <= 0.1, "Left camera never shows a gap past the panorama edge")
	_check(a.oval_native_rect_to_screen(a._oval["left_gate"]).intersects(view), "Left gate arch is visible at left end")

	_place(b.y - 176.0, b.y)
	a.reset_camera()
	_check(a.single_oval_tile(2, 2)["rect"].end.x >= Arena.WIDTH - 0.1, "Right camera never shows a gap past the panorama edge")
	_check(a.oval_native_rect_to_screen(a._oval["right_gate"]).intersects(view), "Right gate arch is visible at right end")

	_place(c - 210.0, c + 210.0)
	a.reset_camera()
	_place(c - 490.0, c + 490.0)
	a.update_camera(1.0 / 60.0)
	_check(a.arena_camera_zoom < Arena.OVAL_ZOOM_CLOSE and a.arena_camera_zoom > Arena.OVAL_ZOOM_WIDE, "Zoom changes smoothly between close and wide framing")

	var bounded := true
	var covered := true
	var framed := true
	var grounded := true
	var locked := true
	var zoom_ok := true
	var x := b.x
	while x <= b.y:
		for gap in [176.0, 420.0, 980.0]:
			if x + float(gap) > b.y:
				continue
			_place(x, x + float(gap))
			a.reset_camera()
			for step in 3:
				a.update_camera(1.0 / 60.0)
			var cb := a.active_camera_bounds(a.arena_camera_zoom)
			bounded = bounded and a.arena_camera_x >= cb.x - 0.1 and a.arena_camera_x <= cb.y + 0.1
			zoom_ok = zoom_ok and a.arena_camera_zoom >= Arena.OVAL_ZOOM_WIDE - 0.001 and a.arena_camera_zoom <= Arena.OVAL_ZOOM_CLOSE + 0.001
			for i in [0, 2]:
				var first: Rect2 = a.single_oval_tile(i, 0)["rect"]
				var last: Rect2 = a.single_oval_tile(i, 2)["rect"]
				covered = covered and first.position.x <= 0.1 and last.end.x >= Arena.WIDTH - 0.1
			for f in [m.player, m.opponent]:
				var sp := a.world_to_screen(f.position)
				framed = framed and view.has_point(sp)
				grounded = grounded and _near(sp.y, 661.0) and _near(f.position.y, 661.0)
			var floor_art := a.world_to_screen(a.oval_native_to_world(Vector2(1500, 827)))
			grounded = grounded and _near(floor_art.y, 661.0)
			var p := Vector2(c, 500)
			locked = locked and (a.layer_transform(Arena.PARALLAX_PODIUM) * p).distance_to(a.world_to_screen(p)) < 0.1
			locked = locked and (a.layer_transform(Arena.PARALLAX_SAND) * p).distance_to(a.world_to_screen(p)) < 0.1
		x += 400.0
	_check(bounded, "Camera stays within the single oval across the world")
	_check(covered, "Sky and arena cover the viewport at every camera position")
	_check(framed, "Both fighters remain visible across the world")
	_check(grounded, "Fighters and artwork share the fixed floor line")
	_check(locked, "Podium and sand remain aligned with the fighting world")
	_check(zoom_ok, "Camera zoom remains between 70 and 72 percent")
	_check(m.combat_world.transform.is_equal_approx(a.world_to_screen_transform()), "Combat world follows the arena camera")

func _test_facing() -> void:
	var c := a.world_center_x()
	for family in [false, true]:
		for lefty in [false, true]:
			m.player.set_family_friendly_sprites(family)
			m.player.is_left_handed = lefty
			for dir in [1, -1]:
				m.player.reset(c, -dir)
				m.opponent.reset(c + float(dir) * 300.0, dir)
				m.player._face_opponent()
				m.opponent._face_opponent()
				_check(m.player.facing == dir and m.opponent.facing == -dir,
					"Fighters face each other: family=%s left-handed=%s direction=%d" % [family, lefty, dir])
				_check(signf(m.player.scale.x) == float(dir), "Player visual direction matches facing")
	m.player.is_left_handed = false
	m.player.set_family_friendly_sprites(false)

func _test_fallback() -> void:
	a.set_use_live_3d(false)
	m.menu.set_selected_arena_id("pompeii")
	m.start_round()
	_check(not a.is_single_oval(), "Other venues retain the original 2D fallback backdrop when Live-3D is disabled")
	_check(_near(a.world_width(), Arena.WORLD_WIDTH), "Fallback venue retains its original world width")
	_check(_near(m.player.position.x, Arena.WORLD_CENTER_X - Arena.SPAWN_OFFSET), "Fallback venue retains original spawn positions")
	_check(_near(m.player.arena_left, Arena.WORLD_LEFT) and _near(m.player.arena_right, Arena.WORLD_RIGHT), "Fallback venue retains original fighter bounds")
	_check(a.layer_tiles(Arena.SKY, Arena.PARALLAX_SKY).size() > 1, "Fallback backdrop retains its original tiling")

	a.set_use_live_3d(true)
	m.menu.set_selected_arena_id("colosseum")
	m.start_round()
	_check(a.is_single_oval() and a._oval_textures.size() == 5, "Switching back restores the Colosseum panorama")
	_check(_near(m.player.position.x, a.world_center_x() - Arena.SPAWN_OFFSET), "Switching back restores Colosseum spawn positions")
	_check(_near(a.arena_camera_x, a.world_center_x()), "Switching back restores the Colosseum camera")

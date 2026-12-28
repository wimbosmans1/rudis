extends SceneTree
## Job 89: wide spatial arena, tracking camera and seamless parallax layers.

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
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)

func _near(x: float, y: float, eps: float = 0.05) -> bool:
	return absf(x - y) <= eps

func _place(p: float, o: float) -> void:
	m.player.reset(p, 1)
	m.opponent.reset(o, -1)

func _settle(frames: int = 180) -> void:
	for i in frames:
		a.update_camera(1.0 / 60.0)

func _framed() -> bool:
	for f in [m.player, m.opponent]:
		var sx: float = a.world_to_screen(f.position).x
		if sx < Arena.FRAME_MARGIN - 0.1 or sx > Arena.WIDTH - Arena.FRAME_MARGIN + 0.1:
			return false
	return true

func _run() -> void:
	await process_frame
	var settings := root.get_node_or_null("/root/Settings")
	if settings != null:
		settings.persist = false
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.blood_fx.persist = false
	# Job 91: retain coverage of the original parallax arena used by other venues.
	m.menu.set_selected_arena_id("pompeii")
	m.start_round()
	m.player_controller.set_physics_process(false)
	m.ai_controller.set_physics_process(false)
	m.player.set_physics_process(false)
	m.opponent.set_physics_process(false)
	a = m.arena
	a.set_process(false)

	_test_world()
	_test_separation()
	_test_camera()
	_test_layers()
	await _test_alignment_and_ui()
	_test_facing()

	print("Job 89 tests: %d passed, %d failed" % [_passed, _failed])
	m.queue_free()
	await process_frame
	quit(0 if _failed == 0 else 1)


func _test_world() -> void:
	_check(Arena.WIDTH == 1280.0 and Arena.HEIGHT == 720.0, "Reference viewport remains 1280x720")
	_check(Arena.WORLD_WIDTH >= 2000.0, "World is at least 2000 px wide")
	_check(Arena.WORLD_RIGHT - Arena.WORLD_LEFT >= 1800.0, "Fighting floor is at least 1800 px wide")
	_check(Arena.WORLD_LEFT >= 0.0 and Arena.WORLD_RIGHT <= Arena.WORLD_WIDTH, "Fighting bounds lie inside the world")
	_check(_near(m.player.position.x, Arena.WORLD_CENTER_X - 210.0) and _near(m.opponent.position.x, Arena.WORLD_CENTER_X + 210.0),
		"Fighters spawn symmetrically around the world centre")
	_check(_near(m.player.position.x + m.opponent.position.x, Arena.WORLD_WIDTH), "Spawn positions are mirrored")
	for f in [m.player, m.opponent]:
		_check(f.arena_left == Arena.WORLD_LEFT and f.arena_right == Arena.WORLD_RIGHT, "%s uses the wide world bounds" % f.name)
		_check(_near(f.position.y, Arena.FLOOR_Y), "%s stands on the floor" % f.name)
	_check(_near(a.arena_camera_x, Arena.WORLD_CENTER_X), "Camera starts at the world centre")


func _test_separation() -> void:
	_place(Arena.WORLD_CENTER_X - 200.0, Arena.WORLD_CENTER_X + 200.0)
	m.player.position.x = Arena.WORLD_LEFT
	m.player._physics_process(1.0 / 60.0)
	_check(absf(m.player.position.x - m.opponent.position.x) <= Arena.MAX_FIGHTER_SEPARATION + 0.01,
		"Player cannot move beyond maximum separation")
	_place(Arena.WORLD_CENTER_X - 200.0, Arena.WORLD_CENTER_X + 200.0)
	m.opponent.position.x = Arena.WORLD_RIGHT
	m.opponent._physics_process(1.0 / 60.0)
	_check(absf(m.player.position.x - m.opponent.position.x) <= Arena.MAX_FIGHTER_SEPARATION + 0.01,
		"Opponent cannot move beyond maximum separation")

	_place(Arena.WORLD_CENTER_X - 490.0, Arena.WORLD_CENTER_X + 490.0)
	m.player.move_input = -1.0
	m.opponent.move_input = 1.0
	var held := true
	for i in 120:
		m.player._physics_process(1.0 / 60.0)
		m.opponent._physics_process(1.0 / 60.0)
		if absf(m.player.position.x - m.opponent.position.x) > Arena.MAX_FIGHTER_SEPARATION + 0.01:
			held = false
	_check(held, "Walking apart never exceeds maximum separation")

	_place(Arena.WORLD_LEFT + 10.0, Arena.WORLD_LEFT + 400.0)
	m.player.position.x = -500.0
	m.player._physics_process(1.0 / 60.0)
	_check(_near(m.player.position.x, Arena.WORLD_LEFT), "Player stops at the left world boundary")
	_place(Arena.WORLD_RIGHT - 400.0, Arena.WORLD_RIGHT - 10.0)
	m.opponent.position.x = 5000.0
	m.opponent._physics_process(1.0 / 60.0)
	_check(_near(m.opponent.position.x, Arena.WORLD_RIGHT), "Opponent stops at the right world boundary")

	var all_framed := true
	var x := Arena.WORLD_LEFT
	while x <= Arena.WORLD_RIGHT:
		for gap in [176.0, 260.0, 420.0, 520.0, 860.0, Arena.MAX_FIGHTER_SEPARATION]:
			if x + float(gap) > Arena.WORLD_RIGHT:
				continue
			_place(x, x + float(gap))
			a.reset_camera()
			if not _framed():
				all_framed = false
		x += 94.0
	_check(all_framed, "Both fighters remain framed across the world at every separation")


func _test_camera() -> void:
	_place(Arena.WORLD_CENTER_X - 260.0, Arena.WORLD_CENTER_X + 260.0)
	a.reset_camera()
	_place(Arena.WORLD_CENTER_X - 360.0, Arena.WORLD_CENTER_X + 160.0)
	var start: float = a.arena_camera_x
	a.update_camera(1.0 / 60.0)
	var b := Arena.camera_bounds(a.arena_camera_zoom)
	var target := clampf(Arena.WORLD_CENTER_X - 100.0, b.x, b.y)
	_check(a.arena_camera_x < start and a.arena_camera_x > target, "Camera eases toward the left instead of snapping")
	_check(_near(a.arena_camera_x, lerpf(start, target, (1.0 / 60.0) * 5.5), 1.0), "Camera uses the specified smoothing")

	var cases := [
		{"name": "left", "p": Arena.WORLD_LEFT, "o": Arena.WORLD_LEFT + 520.0},
		{"name": "centre", "p": Arena.WORLD_CENTER_X - 260.0, "o": Arena.WORLD_CENTER_X + 260.0},
		{"name": "right", "p": Arena.WORLD_RIGHT - 520.0, "o": Arena.WORLD_RIGHT},
	]
	for c in cases:
		_place(float(c["p"]), float(c["o"]))
		var bounded := true
		for i in 240:
			a.update_camera(1.0 / 60.0)
			var bounds := Arena.camera_bounds(a.arena_camera_zoom)
			if a.arena_camera_x < bounds.x - 0.01 or a.arena_camera_x > bounds.y + 0.01:
				bounded = false
		var bounds2 := Arena.camera_bounds(a.arena_camera_zoom)
		var mid := (float(c["p"]) + float(c["o"])) * 0.5
		_check(bounded, "Camera stays within world bounds at %s" % c["name"])
		_check(_near(a.arena_camera_x, clampf(mid, bounds2.x, bounds2.y), 0.5), "Camera settles on clamped midpoint at %s" % c["name"])
		_check(_framed(), "Both fighters are framed at %s" % c["name"])
		_check(_near(a.screen_to_world(Vector2.ZERO).x, 0.0, 0.5) or a.screen_to_world(Vector2.ZERO).x > 0.0,
			"Left view edge does not reveal space before the world at %s" % c["name"])
		_check(a.screen_to_world(Vector2(Arena.WIDTH, 0.0)).x <= Arena.WORLD_WIDTH + 0.5,
			"Right view edge does not reveal space after the world at %s" % c["name"])

	_place(Arena.WORLD_CENTER_X - 100.0, Arena.WORLD_CENTER_X + 100.0)
	var before: float = a.arena_camera_zoom
	a.update_camera(1.0 / 60.0)
	_check(a.arena_camera_zoom < Arena.ZOOM_CLOSE and a.arena_camera_zoom != before, "Zoom changes smoothly")
	_settle()
	_check(a.arena_camera_zoom > 1.0 and _near(a.arena_camera_zoom, 1.05, 0.002), "Close quarters zoom in")
	_check(_near(a.world_to_screen(Vector2(a.arena_camera_x, Arena.FLOOR_Y)).y, Arena.FLOOR_Y), "Close zoom keeps the floor line fixed")

	_place(Arena.WORLD_CENTER_X - 260.0, Arena.WORLD_CENTER_X + 260.0)
	_settle()
	_check(_near(a.arena_camera_zoom, 1.0, 0.002), "Mid-range uses neutral zoom")

	_place(Arena.WORLD_CENTER_X - 490.0, Arena.WORLD_CENTER_X + 490.0)
	_settle()
	_check(a.arena_camera_zoom < 1.0 and _near(a.arena_camera_zoom, 0.92, 0.002), "Wide spacing zooms out")
	_check(_near(a.world_to_screen(Vector2(a.arena_camera_x, Arena.FLOOR_Y)).y, Arena.FLOOR_Y), "Wide zoom keeps the floor line fixed")
	var state: Dictionary = a.camera_state()
	_check(_near(float(state["x"]), a.arena_camera_x) and _near(float(state["zoom"]), a.arena_camera_zoom), "Camera state reports current camera")
	state["x"] = -1.0
	_check(a.arena_camera_x > 0.0, "Changing a camera state snapshot does not change the camera")

	a.update_camera(5.0)
	_check(a.arena_camera_zoom >= Arena.ZOOM_WIDE and a.arena_camera_zoom <= Arena.ZOOM_CLOSE, "Large time steps keep zoom bounded")

	m._reset_fighters()
	_check(_near(a.arena_camera_x, Arena.WORLD_CENTER_X), "New bout resets the camera")


func _test_layers() -> void:
	_check(Arena.PARALLAX_SAND == 1.0 and Arena.PARALLAX_SAND > Arena.PARALLAX_PODIUM
		and Arena.PARALLAX_PODIUM > Arena.PARALLAX_STANDS and Arena.PARALLAX_STANDS > Arena.PARALLAX_UPPER
		and Arena.PARALLAX_UPPER > Arena.PARALLAX_SKY and Arena.PARALLAX_SKY > 0.0,
		"Five depth layers have strictly decreasing parallax")
	var layers := [
		["sand", Arena.PODIUM, Arena.PARALLAX_SAND],
		["podium", Arena.PODIUM, Arena.PARALLAX_PODIUM],
		["stands", Arena.STANDS, Arena.PARALLAX_STANDS],
		["crowd", Arena.CROWD_CHEER[0], Arena.PARALLAX_STANDS],
		["upper", Arena.UPPER, Arena.PARALLAX_UPPER],
		["velarium", Arena.VELARIUM[0], Arena.PARALLAX_UPPER],
		["sky", Arena.SKY, Arena.PARALLAX_SKY],
	]
	var positions := [
		["left", Arena.WORLD_LEFT, Arena.WORLD_LEFT + 980.0],
		["centre", Arena.WORLD_CENTER_X - 490.0, Arena.WORLD_CENTER_X + 490.0],
		["right", Arena.WORLD_RIGHT - 980.0, Arena.WORLD_RIGHT],
	]
	for layout in ["desktop", "ultrawide phone"]:
		if layout != "desktop":
			# Simulate a phone layout: the arena view is scaled and offset, leaving
			# extra screen space around it.
			m.scale = Vector2(0.5, 0.5)
			m.position = Vector2(120.0, 180.0)
		for p in positions:
			_place(float(p[1]), float(p[2]))
			a.reset_camera()
			_check(_near(a.arena_camera_zoom, Arena.ZOOM_WIDE), "%s %s uses minimum zoom" % [layout, p[0]])
			var view := a.visible_view_rect()
			for l in layers:
				var tiles := a.layer_tiles(l[1], float(l[2]))
				var covered := not tiles.is_empty()
				if covered:
					var first: Rect2 = tiles[0]["rect"]
					var last: Rect2 = tiles[tiles.size() - 1]["rect"]
					covered = first.position.x < view.position.x and last.end.x > view.end.x
				for i in range(1, tiles.size()):
					var prev: Rect2 = tiles[i - 1]["rect"]
					var cur: Rect2 = tiles[i]["rect"]
					if not _near(prev.end.x, cur.position.x, 0.05) or bool(tiles[i - 1]["mirrored"]) == bool(tiles[i]["mirrored"]):
						covered = false
				_check(covered, "%s covers %s %s with contiguous mirrored tiles" % [l[0], layout, p[0]])
		if layout != "desktop":
			var phone_view := a.visible_view_rect()
			_check(phone_view.position.x < 0.0 and phone_view.end.x > Arena.WIDTH, "Phone viewport includes the areas beside the fighting view")
			m.scale = Vector2.ONE
			m.position = Vector2.ZERO

	_place(Arena.WORLD_LEFT, Arena.WORLD_LEFT + 520.0)
	a.reset_camera()
	var left_shifts: Array[float] = []
	var factors := [Arena.PARALLAX_SAND, Arena.PARALLAX_PODIUM, Arena.PARALLAX_STANDS, Arena.PARALLAX_UPPER, Arena.PARALLAX_SKY]
	for f in factors:
		left_shifts.append(a.layer_shift(f))
	_place(Arena.WORLD_RIGHT - 520.0, Arena.WORLD_RIGHT)
	a.reset_camera()
	var previous := INF
	var monotonic := true
	for i in factors.size():
		var travel := absf(a.layer_shift(factors[i]) - left_shifts[i])
		if travel <= 0.0 or travel >= previous:
			monotonic = false
		previous = travel
	_check(monotonic, "Actual layer travel decreases from sand to sky")
	var sand_point := a.layer_transform(Arena.PARALLAX_SAND) * Vector2(640.0, Arena.FLOOR_Y)
	var world_point := a.world_to_screen(Vector2(Arena.WORLD_CENTER_X, Arena.FLOOR_Y))
	_check(sand_point.distance_to(world_point) < 0.05, "Foreground sand is locked to world coordinates")


func _test_alignment_and_ui() -> void:
	var hud_before: Transform2D = m.hud.transform
	var touch_before: Transform2D = m.touch_controls.transform
	var menu_before: Transform2D = m.menu.transform
	var ritual_before: Transform2D = m.arena_ritual.get_global_transform()
	var faction_before: Transform2D = m.faction_hud.get_global_transform()

	_place(Arena.WORLD_RIGHT - 300.0, Arena.WORLD_RIGHT - 80.0)
	a.reset_camera()
	var world: Node2D = m.combat_world
	for n in [m.player, m.opponent, m.blood_fx, m.sand_fx]:
		_check(n.get_parent() == world, "%s belongs to the scrolling combat world" % n.name)
	for f in [m.player, m.opponent]:
		var expected := a.world_to_screen(f.position)
		var actual: Vector2 = m.get_global_transform().affine_inverse() * f.get_global_transform().origin
		_check(actual.distance_to(expected) < 0.05, "%s is rendered at its camera position" % f.name)
	_check(m.blood_fx.get_global_transform().is_equal_approx(world.get_global_transform())
		and m.sand_fx.get_global_transform().is_equal_approx(world.get_global_transform()),
		"Sand and blood effects share the fighter camera transform")

	m.blood_fx.set_level(BloodFx.Level.FULL)
	m.blood_fx.clear_all()
	m.blood_fx._add_stain(1900.0)
	_check(m.blood_fx._stains.size() == 1 and _near(float(m.blood_fx._stains[0]["pos"].x), 1900.0),
		"Blood stains remain at their position on the right side of the wide world")
	m.sand_fx.clear_all()
	m.sand_fx._burst(Vector2(1850.0, Arena.FLOOR_Y), 3, "step", 0.0)
	_check(m.sand_fx.puff_count() == 3 and _near(float(m.sand_fx._puffs[0]["pos"].x), 1850.0, 18.1),
		"Sand effects spawn at wide world coordinates")

	var v: VerdictScene = m.verdict_scene
	v.start("mitte", m.opponent, m.player, BloodFx.Level.MEDIUM, "", true)
	_check(_near(v._umpire_x, (m.player.position.x + m.opponent.position.x) * 0.5), "Referee stands between the fighters in world space")
	var ur := v.umpire_draw_rect(v._umpire_x)
	var soles := ur.position.y + VerdictScene.UMPIRE_GROUND_ROW * VerdictScene.UMPIRE_SCALE * a.arena_camera_zoom
	_check(_near(soles, Arena.FLOOR_Y, 0.1), "Referee soles remain on the projected floor")
	_check(_near(ur.position.x + VerdictScene.UMPIRE_CENTER_X * VerdictScene.UMPIRE_SCALE * a.arena_camera_zoom,
		a.world_to_screen(Vector2(v._umpire_x, Arena.FLOOR_Y)).x, 0.1), "Referee follows the camera horizontally")
	var expected_box := a.layer_transform(Arena.PARALLAX_PODIUM) * VerdictScene.PULVINAR_STANDS_RECT.position
	_check(v.pulvinar_box_rect().position.distance_to(expected_box) < 0.05, "Editor highlight follows the podium pulvinar")
	_check(v.get_parent() == m and v.transform == Transform2D.IDENTITY, "Verdict banners remain in screen space")
	v.stop()

	_check(m.hud is CanvasLayer and m.touch_controls is CanvasLayer and m.menu is CanvasLayer, "HUD, touch controls and menu use CanvasLayers")
	_check(m.hud.transform == hud_before and m.touch_controls.transform == touch_before and m.menu.transform == menu_before,
		"Camera movement does not move HUD, touch controls or menu")
	_check(m.arena_ritual.get_global_transform() == ritual_before and m.faction_hud.get_global_transform() == faction_before,
		"Bout intro and faction banner remain pinned")

	m.touch_controls.force_touch = true
	m.use_touch_layout()
	var layout_pos: Vector2 = m.position
	var layout_scale: Vector2 = m.scale
	var hud_offset: Vector2 = m.hud.offset
	var hud_scale: Vector2 = m.hud.scale
	var button_positions := {}
	for key in m.touch_controls.buttons:
		button_positions[key] = m.touch_controls.buttons[key].position
	_place(Arena.WORLD_LEFT, Arena.WORLD_LEFT + 520.0)
	_settle(60)
	var buttons_same := true
	for key in button_positions:
		if m.touch_controls.buttons[key].position != button_positions[key]:
			buttons_same = false
	_check(buttons_same and not button_positions.is_empty(), "Touch buttons stay fixed while the camera scrolls")
	_check(m.position == layout_pos and m.scale == layout_scale and m.hud.offset == hud_offset and m.hud.scale == hud_scale,
		"Phone layout and HUD remain independent of the camera")
	m.touch_controls.force_touch = false
	m.apply_layout()

func _alpha_difference(img: Image, reference: Image, mirrored: bool) -> int:
	var n := 0
	for y in range(0, 128, 4):
		for x in range(0, 128, 4):
			var sx := 127 - x if mirrored else x
			if (img.get_pixel(sx, y).a >= 0.5) != (reference.get_pixel(x, y).a >= 0.5):
				n += 1
	return n


func _idle_image(path: String) -> Image:
	var img := (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	return img.get_region(Rect2i(0, 0, 128, 128))


func _test_facing() -> void:
	var p: Fighter = m.player
	var o: Fighter = m.opponent
	for family in [false, true]:
		for cls in Fighter.CLASS_ORDER:
			p.apply_class(cls)
			p.set_family_friendly_sprites(family)
			var slug := p.option3_class_slug()
			var reference_path := ("res://assets/art/fighters/family_friendly/sheets/%s_sheet.png" if family else "res://assets/art/fighters/sheets/%s_sheet.png") % slug
			var reference := _idle_image(reference_path)
			for lefty in [false, true]:
				p.is_left_handed = lefty
				o.is_left_handed = false
				var selected := p.option3_sheet_path()
				var img := _idle_image(selected)
				var right_facing := selected.find("/scaeva/") < 0 and _alpha_difference(img, reference, false) < _alpha_difference(img, reference, true)
				for dir in [1, -1]:
					p.reset(Arena.WORLD_CENTER_X, -dir)
					o.reset(Arena.WORLD_CENTER_X + float(dir) * 300.0, dir)
					p._face_opponent()
					o._face_opponent()
					var visual_dir := signf(p.get_global_transform().x.x) * (1.0 if right_facing else -1.0)
					var toward := signf(o.position.x - p.position.x)
					_check(p.facing == dir and visual_dir == toward and right_facing,
						"%s family=%s left-handed=%s faces opponent at facing %d" % [slug, str(family), str(lefty), dir])
				_check(p.has_scaeva_edge_against(o) == lefty,
					"%s family=%s left-handed=%s keeps its combat mechanics" % [slug, str(family), str(lefty)])

	# Left-handed fighters also show their build and height variants.
	p.apply_class(Fighter.GladiatorClass.MURMILLO)
	p.set_family_friendly_sprites(false)
	p.is_left_handed = true
	p.height_cm = 172.0
	p.body_mass_kg = 78.0
	p.strength = p._base_class_strength
	p.body_mass_kg = 65.0
	_check(p.option3_sheet_path().find("/builds/lean/") >= 0, "Left-handed lean fighter uses the right-facing lean sheet")
	p.body_mass_kg = 90.0
	_check(p.option3_sheet_path().find("/builds/heavy/") >= 0, "Left-handed heavy fighter uses the right-facing heavy sheet")
	p.body_mass_kg = 78.0
	p.height_cm = 160.0
	_check(p.option3_sheet_path().find("/heights/short/") >= 0, "Left-handed short fighter uses the right-facing short sheet")
	p.height_cm = 185.0
	_check(p.option3_sheet_path().find("/heights/tall/") >= 0, "Left-handed tall fighter uses the right-facing tall sheet")

extends SceneTree
## Job 44: Scene & Hotspot Redirect + In-Arena Verdict test suite.
##   godot --headless --path . --fixed-fps 60 --script res://tests/scene_hotspots_test.gd

var _main: Node2D
var _passes := 0
var _failures := 0


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _inside_vp(r: Rect2) -> bool:
	var vp := Rect2(Vector2.ZERO, Vector2(1280.0, 720.0))
	return r.size.x > 0.0 and r.size.y >= 60.0 and vp.encloses(r)


func _check_hotspots_clean(view: SceneHotspotView, expected_count: int, label: String) -> void:
	var rects: Dictionary = view.get_visible_hotspot_rects()
	_check(rects.size() == expected_count, "%s renders %d visible hotspots (got %d)" % [label, expected_count, rects.size()])
	var keys := rects.keys()
	var all_inside := true
	var any_overlap := false
	for i in keys.size():
		var r1: Rect2 = rects[keys[i]]
		if not _inside_vp(r1):
			all_inside = false
		for j in range(i + 1, keys.size()):
			var r2: Rect2 = rects[keys[j]]
			if r1.intersects(r2):
				any_overlap = true
	_check(all_inside, "%s: all hotspots are >= 60px tall and inside 1280x720" % label)
	_check(not any_overlap, "%s: zero pairwise hotspot overlap" % label)


func _run() -> void:
	await _wait(3)
	var menu = _main.menu
	var ludus: LudusScreen = menu.get_ludus_screen()

	# 1. Entry Scene — Roman Forum / Arena Archway (5 spatial hotspots)
	var entry: SceneHotspotView = menu.get_entry_scene()
	_check(entry != null and entry.scene_kind == "entry", "Entry Scene is a SceneHotspotView ('entry')")
	_check_hotspots_clean(entry, 5, "Entry Scene")

	# Tapping Scholar's Column (About) opens About cleanly.
	entry.get_hotspot_button("scholars_column").pressed.emit()
	await _wait(2)
	_check(menu.is_about_visible(), "Entry Scene Scholar's Column hotspot opens About")
	menu.show_title()
	await _wait(2)

	# 2. Hub 1 — Ludus Courtyard (Slave & Free Gladiator)
	for role in [CareerState.Role.SLAVE, CareerState.Role.FREE_GLADIATOR]:
		var c := CareerState.new()
		c.start_role(role, Fighter.GladiatorClass.MURMILLO, 101)
		_main.career = c
		menu.show_ludus(c)
		await _wait(2)
		_check(ludus.get_active_hub_kind() == "ludus", "%s uses Ludus Courtyard hub" % c.role_name())
		_check_hotspots_clean(ludus.get_hub_scene(), 7, "%s Ludus Courtyard" % c.role_name())

	# Tap Armoury Rack -> opens Equipment; close back to scene.
	ludus.get_hub_hotspot("armoury").pressed.emit()
	await _wait(2)
	_check(ludus.is_gear_visible(), "Ludus Armoury Rack hotspot opens Equipment overlay")
	ludus.close_gear()

	# Tap Palus Post -> opens Training focused panel; close back to scene.
	ludus.get_hub_hotspot("palus").pressed.emit()
	await _wait(2)
	_check(ludus.is_hub_panel_visible("training"), "Ludus Palus Post hotspot opens Training panel")
	ludus.close_hub_panel()
	_check(not ludus.is_hub_panel_visible(), "Closing Training panel returns cleanly to uncluttered scene")

	# Tap Roman Milestone -> opens World overlay; close back to scene.
	ludus.get_hub_hotspot("milestone").pressed.emit()
	await _wait(2)
	_check(ludus.is_world_visible(), "Ludus Roman Milestone hotspot opens World overlay")
	ludus.close_world()

	# 3. Hub 2 — Lanista's Yard
	var lan := CareerState.new()
	lan.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.THRAEX, 202)
	_main.career = lan
	menu.show_ludus(lan)
	await _wait(2)
	_check(ludus.get_active_hub_kind() == "lanista", "Lanista uses Lanista's Yard hub")
	_check_hotspots_clean(ludus.get_hub_scene(), 6, "Lanista's Yard")
	ludus.get_hub_hotspot("desk").pressed.emit()
	await _wait(2)
	_check(ludus.is_ledger_visible(), "Lanista's Desk hotspot opens Ledger overlay")
	ludus.close_ledger()

	# 4. Hub 3 — Curia & Pulvinar (Editor / Senator / Emperor)
	for role in [CareerState.Role.EDITOR, CareerState.Role.SENATOR, CareerState.Role.EMPEROR]:
		var pol := CareerState.new()
		pol.start_role(role, Fighter.GladiatorClass.MURMILLO, 303)
		_main.career = pol
		menu.show_ludus(pol)
		await _wait(2)
		_check(ludus.get_active_hub_kind() == "curia", "%s uses Curia & Pulvinar hub" % pol.role_name())
		var want_n := 6 if role == CareerState.Role.EMPEROR else 5
		_check_hotspots_clean(ludus.get_hub_scene(), want_n, "%s Curia & Pulvinar" % pol.role_name())
		if role == CareerState.Role.EMPEROR:
			var before_emp: bool = pol.emperor_steps_in
			ludus.get_hub_hotspot("imperial_stand").pressed.emit()
			await _wait(1)
			_check(pol.emperor_steps_in != before_emp, "Emperor Imperial Stand hotspot toggles stepping into the sand")

	# Tap Munus Wax Tablet -> opens Curia overlay.
	ludus.get_hub_hotspot("munus").pressed.emit()
	await _wait(2)
	_check(ludus.is_politics_visible(), "Curia Munus Wax Tablet hotspot opens Curia overlay")
	ludus.close_politics()

	# 5. In-Arena Verdict (no separate Verdict Scene cut/dimmed curtain)
	_main.start_round()
	await _wait(4)
	var vs: VerdictScene = _main.verdict_scene
	_check(vs.is_in_arena_verdict() and not vs.has_opaque_curtain(),
		"Verdict runs directly inside the live arena with no opaque/dimmed curtain")
	_check(Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(vs.pulvinar_box_rect()),
		"Editor's pulvinar box highlight rect sits inside the live arena stands")
	vs.start("mitte", _main.player, _main.opponent, 0)
	vs.time = VerdictScene.T_VERDICT + 0.1
	vs.verdict_revealed = true
	await _wait(2)
	_check(_main.arena.visible and vs.visible and vs.editor_plate() != null and vs.umpire_texture() != null,
		"Live arena stays visible during verdict with editor plate in pulvinar and 4x summa rudis on sand")
	vs.stop()

	print("SCENE HOTSPOTS TEST SUMMARY: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

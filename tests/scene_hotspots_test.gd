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



## Job 52: every visible hotspot shows readable words: non-empty button label
## and caption plaque, both fitting without clipping, dark backing, and no
## plaque overlapping another hotspot button or plaque.
func _check_hotspot_words(view: SceneHotspotView, label: String) -> void:
	var rects: Dictionary = view.get_visible_hotspot_rects()
	var plaques: Dictionary = view.get_visible_plaque_rects()
	var words_ok := true
	var fits_ok := true
	var overlap := false
	var detail := ""
	for id in rects.keys():
		var btn: Button = view.get_hotspot_button(id)
		var sub := view.get_hotspot_subtitle(id)
		if btn.text.strip_edges().is_empty() or sub.strip_edges().is_empty() or not plaques.has(id):
			words_ok = false
			detail += " [%s empty]" % id
		if not view.hotspot_label_fits(id) or not view.hotspot_plaque_fits(id):
			fits_ok = false
			detail += " [%s clipped: '%s' / '%s']" % [id, btn.text, sub]
		var pr: Rect2 = plaques.get(id, Rect2())
		if not Rect2(Vector2.ZERO, Vector2(1280.0, 720.0)).encloses(pr):
			overlap = true
			detail += " [%s plaque outside]" % id
		for other in rects.keys():
			if other != id and pr.intersects(rects[other]):
				overlap = true
				detail += " [%s plaque hits %s]" % [id, other]
			if other != id and plaques.has(other) and pr.intersects(plaques[other]):
				overlap = true
				detail += " [%s plaque hits %s plaque]" % [id, other]
	_check(words_ok, "%s: every hotspot has button words and a caption plaque%s" % [label, detail])
	_check(fits_ok, "%s: every hotspot label and caption fits without clipping%s" % [label, detail])
	_check(not overlap, "%s: caption plaques overlap no hotspot or other plaque%s" % [label, detail])
	_check(view.get_plaque_backing_alpha() >= 0.9, "%s: caption plaques have a dark high-contrast backing" % label)


## Job 44 Phase 2: approved pixel-art backgrounds and landmark alignment.
func _check_background(view: SceneHotspotView, file: String, label: String) -> void:
	var path := "res://assets/art/scenes/" + file
	var tex := view.get_background_texture()
	var loaded := tex != null and view.background_texture_path == path and tex.resource_path == path
	_check(loaded and tex.get_size() == Vector2(320, 180), "%s loads approved 320x180 background %s" % [label, file])
	var bg := view.get_background_rect()
	var canvas := Rect2(Vector2.ZERO, view.size)
	_check(view.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
		and absf(bg.size.x / bg.size.y - 16.0 / 9.0) < 0.001
		and bg.grow(0.5).encloses(canvas),
		"%s background covers the scene with nearest filtering and unchanged aspect ratio" % label)
	var transparent := true
	for id in view.get_visible_hotspot_rects().keys():
		var btn := view.get_hotspot_button(id)
		var style := btn.get_theme_stylebox("normal") as StyleBoxFlat
		if style == null or style.bg_color.a > 0.2:
			transparent = false
	_check(transparent, "%s hotspots leave the pixel art visible" % label)


func _check_ludus_alignment(view: SceneHotspotView, slave: bool, label: String) -> void:
	var bg := view.get_background_rect()
	# Points on the actual objects in the approved v4 courtyard image.
	var landmarks := {
		"palus": Vector2(0.372, 0.60),
		"edictum": Vector2(0.484, 0.566),
		"gate": Vector2(0.909, 0.52),
	}
	if not slave:
		landmarks["armoury"] = Vector2(0.248, 0.55)
		landmarks["hospital"] = Vector2(0.125, 0.55)
		landmarks["cella"] = Vector2(0.60, 0.45)
	var rects := view.get_visible_hotspot_rects()
	var aligned := rects.size() == landmarks.size()
	var clean := true
	var local_canvas := Rect2(Vector2.ZERO, view.size)
	var plaques := view.get_visible_plaque_rects()
	var keys := rects.keys()
	for id in landmarks.keys():
		var btn := view.get_hotspot_button(id)
		if btn == null or not btn.visible:
			aligned = false
			continue
		var r := Rect2(btn.position, btn.size)
		var point: Vector2 = bg.position + (landmarks[id] as Vector2) * bg.size
		if not r.has_point(point):
			aligned = false
	for i in keys.size():
		var id: String = keys[i]
		var r: Rect2 = rects[id]
		if r.size.x < 44.0 or r.size.y < 44.0:
			clean = false
		var btn := view.get_hotspot_button(id)
		if not local_canvas.encloses(Rect2(btn.position, btn.size)):
			clean = false
		var pr: Rect2 = plaques.get(id, Rect2())
		if not view.get_global_rect().encloses(pr):
			clean = false
		for j in range(i + 1, keys.size()):
			if r.intersects(rects[keys[j]]):
				clean = false
	_check(aligned, "%s: every Ludus hotspot contains its painted landmark" % label)
	_check(clean, "%s: Ludus hotspots are touch-sized, non-overlapping, and captions stay in the scene" % label)


func _set_latin(on: bool) -> void:
	var st := root.get_node_or_null("Settings")
	if st != null:
		st.set_use_latin_terms(on)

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
		var slave: bool = role == CareerState.Role.SLAVE
		_check_hotspots_clean(ludus.get_hub_scene(), 3 if slave else 6, "%s Ludus Courtyard" % c.role_name())
		var vis: Dictionary = ludus.get_hub_scene().get_visible_hotspot_rects()
		var hidden_ids := ["milestone", "armoury", "hospital", "cella"] if slave else ["milestone"]
		var shown_ids := ["palus", "edictum", "gate"] if slave else ["palus", "armoury", "hospital", "cella", "edictum", "gate"]
		var hid_ok := true
		for id in hidden_ids:
			if vis.has(id):
				hid_ok = false
		var shown_ok := true
		for id in shown_ids:
			if not vis.has(id):
				shown_ok = false
		_check(hid_ok, "%s Ludus Courtyard hides %s" % [c.role_name(), ", ".join(hidden_ids)])
		_check(shown_ok, "%s Ludus Courtyard shows %s" % [c.role_name(), ", ".join(shown_ids)])
		if slave:
			var gate: Button = ludus.get_hub_hotspot("gate")
			_check(gate.text == "TRAINER'S ORDERS" and not gate.disabled,
				"Slave arena gate reads 'TRAINER'S ORDERS' and is ready (%s)" % gate.text)
			_check(ludus.get_hub_scene().get_hotspot_subtitle("gate").begins_with("March to"),
				"Slave gate caption names the lanista-assigned venue (%s)" % ludus.get_hub_scene().get_hotspot_subtitle("gate"))
			var sub := ludus.get_hub_scene().get_scene_subtitle()
			_check(not sub.contains("Armoury") and not sub.contains("Infirmary") and not sub.contains("Cella") and not sub.contains("Milestone"),
				"Slave courtyard caption does not advertise hidden hotspots (%s)" % sub)
			ludus.get_hub_hotspot("edictum").pressed.emit()
			await _wait(2)
			_check(ludus.is_hub_panel_visible("edictum"), "Slave Wall Edictum opens the booked-bout poster")
			var choice_visible := false
			for cb in [ludus.get_contract_button(0), ludus.get_contract_button(1)]:
				if cb != null and (cb as Button).is_visible_in_tree():
					choice_visible = true
			_check(not choice_visible, "Slave sees no contract choice on the booked-bout poster")
			ludus.close_hub_panel()
			_check(RomanUniverse.is_venue_active(c.current_arena_id, c.year),
				"Slave bout 1 venue assigned by the lanista is active in %d (%s)" % [c.year, c.current_arena_id])

	# Job 46: Slave automatic lanista care prevents HP / gear soft-locks across bouts.
	var sc := CareerState.new()
	sc.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 111)
	var venues := {}
	var care_ok := true
	var active_ok := true
	for b in 4:
		sc.record_bout_result(true, 22.0)
		if not sc.active:
			break
		var raw_hp := sc.health
		_main.career = sc
		menu.show_ludus(sc)
		await _wait(1)
		if sc.health < 60.0 or sc.gear_condition < 99.9 or sc.health < raw_hp:
			care_ok = false
		if not RomanUniverse.is_venue_active(sc.current_arena_id, sc.year):
			active_ok = false
		venues[sc.current_arena_id] = true
	_check(care_ok, "Slave lanista care restores HP (>= 60) and services issued gear (100%) after each bout")
	_check(sc.last_log.contains("Your lanista had the medicus treat your wounds and serviced your issued gear."),
		"Slave care logs the lanista's medicus and gear note")
	_check(active_ok, "Every lanista-assigned Slave venue is active for its era")
	_check(venues.size() >= 2, "The lanista sends the Slave to different venues across bouts (%s)" % str(venues.keys()))
	var direct := CareerState.new()
	direct.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 112)
	direct.record_bout_result(true, 40.0)
	_check(is_equal_approx(direct.health, 40.0) and direct.gear_condition < 100.0,
		"CareerState.record_bout_result itself still carries HP and wear (care happens on the ludus screen)")

	# Free Gladiator keeps Equipment.
	var fc := CareerState.new()
	fc.start_role(CareerState.Role.FREE_GLADIATOR, Fighter.GladiatorClass.MURMILLO, 113)
	_main.career = fc
	menu.show_ludus(fc)
	await _wait(2)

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

	# Free Gladiator has no World hotspot (Job 46).
	_check(not ludus.get_hub_scene().get_visible_hotspot_rects().has("milestone"), "Free Gladiator Ludus Courtyard hides World")

	# 3. Hub 2 — Lanista's Yard
	var lan := CareerState.new()
	lan.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.THRAEX, 202)
	_main.career = lan
	menu.show_ludus(lan)
	await _wait(2)
	_check(ludus.get_active_hub_kind() == "lanista", "Lanista uses Lanista's Yard hub")
	_check_hotspots_clean(ludus.get_hub_scene(), 6, "Lanista's Yard")
	_check(ludus.get_hub_scene().get_visible_hotspot_rects().has("milestone"), "Lanista's Yard still shows World")
	ludus.get_hub_hotspot("milestone").pressed.emit()
	await _wait(2)
	_check(ludus.is_world_visible(), "Lanista Roman Milestone hotspot opens World overlay")
	ludus.close_world()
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
		_check(ludus.get_hub_scene().get_visible_hotspot_rects().has("milestone"), "%s Curia still shows World" % pol.role_name())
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


	# Job 52: readable words on every hotspot, in English and Latin.
	for latin in [false, true]:
		_set_latin(latin)
		var mode := "Latin" if latin else "English"
		menu.show_title()
		await _wait(3)
		_check_hotspot_words(menu.get_entry_scene(), "Entry Scene (%s)" % mode)
		for role in [CareerState.Role.SLAVE, CareerState.Role.FREE_GLADIATOR, CareerState.Role.LANISTA,
				CareerState.Role.EDITOR, CareerState.Role.SENATOR, CareerState.Role.EMPEROR]:
			var wc := CareerState.new()
			wc.start_role(role, Fighter.GladiatorClass.MURMILLO, 520)
			_main.career = wc
			menu.show_ludus(wc)
			await _wait(3)
			_check_hotspot_words(ludus.get_hub_scene(), "%s hub (%s)" % [wc.role_name(), mode])
	_set_latin(false)
	await _wait(2)

	# Job 44 Phase 2 backgrounds across all roles, then fallback behaviour.
	menu.show_title()
	await _wait(2)
	_check_background(menu.get_entry_scene(), "entry_forum.png", "Entry Scene")
	for role in [CareerState.Role.SLAVE, CareerState.Role.FREE_GLADIATOR, CareerState.Role.LANISTA,
			CareerState.Role.EDITOR, CareerState.Role.SENATOR, CareerState.Role.EMPEROR]:
		var ac := CareerState.new()
		ac.start_role(role, Fighter.GladiatorClass.MURMILLO, 620)
		_main.career = ac
		menu.show_ludus(ac)
		await _wait(3)
		var av: SceneHotspotView = ludus.get_hub_scene()
		var file := "ludus_courtyard.png"
		if role == CareerState.Role.LANISTA:
			file = "lanista_yard.png"
		elif ac.is_political_role():
			file = "curia_pulvinar.png"
		_check_background(av, file, ac.role_name())
		if file == "ludus_courtyard.png":
			_check_ludus_alignment(av, role == CareerState.Role.SLAVE, ac.role_name())

	var fallback := SceneHotspotView.new()
	fallback.size = Vector2(1280, 720)
	root.add_child(fallback)
	var fb := Button.new()
	fb.text = "Test"
	fallback.register_hotspot("test", fb, Rect2(20, 20, 200, 70), "Caption", "palus")
	fallback.background_texture_path = "res://assets/art/scenes/ludus_courtyard.png"
	_check(fallback.get_background_texture() != null, "Optional background texture path loads pixel art")
	fallback.set_scene("ludus", "res://assets/art/scenes/does_not_exist.png")
	_check(fallback.get_background_texture() == null and fb.get_theme_stylebox("normal") is StyleBoxTexture,
		"Missing background falls back to the procedural scene and original hotspot style")
	fallback.set_scene("ludus", "")
	_check(fallback.get_background_texture() == null and fallback.get_hotspot_button("test") == fb,
		"Empty background path keeps the fallback scene and interactive hotspots")
	fallback.queue_free()
	await _wait(1)

	print("SCENE HOTSPOTS TEST SUMMARY: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

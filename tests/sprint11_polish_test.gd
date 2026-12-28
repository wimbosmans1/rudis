extends SceneTree
## Sprint 11 Polish (Jobs 79-82).
##   godot --headless --path . --fixed-fps 60 --script res://tests/sprint11_polish_test.gd

var _main: Node2D
var _menu
var _ludus: LudusScreen
var _passes := 0
var _failures := 0
var _actions: Array[String] = []
var _arena_entries := 0


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _check(ok: bool, msg: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + msg)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int = 2) -> void:
	for _i in frames:
		await process_frame


func _tap(c: Control) -> void:
	var pos := c.get_global_transform_with_canvas() * (c.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)
	await process_frame
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = pos
	t.pressed = true
	root.push_input(t, true)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.position = pos
	down.global_position = pos
	down.pressed = true
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.device = InputEvent.DEVICE_ID_EMULATION
	root.push_input(down, true)
	await _wait(2)
	var tu := InputEventScreenTouch.new()
	tu.index = 0
	tu.position = pos
	tu.pressed = false
	root.push_input(tu, true)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = pos
	up.global_position = pos
	up.pressed = false
	up.device = InputEvent.DEVICE_ID_EMULATION
	root.push_input(up, true)
	await _wait(2)


func _largest(view: SceneHotspotView, key: String) -> Button:
	var best: Button = null
	for b in view.get_fitted_hotspot_buttons(key):
		var btn := b as Button
		if best == null or btn.size.x * btn.size.y > best.size.x * best.size.y:
			best = btn
	return best


func _tap_hub(id: String) -> void:
	var key := _ludus.get_active_hub_scene_name() + "/" + id
	var b := _largest(_ludus.get_hub_scene(), key)
	_check(b != null and b.is_visible_in_tree(), "Hotspot is available: " + key)
	if b != null:
		await _tap(b)


func _tap_inf(id: String) -> void:
	var b := _largest(_ludus.get_infirmary_scene(), id)
	_check(b != null and b.is_visible_in_tree(), "Infirmary hotspot is available: " + id)
	if b != null:
		await _tap(b)


func _career(role: int) -> CareerState:
	var c := CareerState.new()
	c.start_role(role, Fighter.GladiatorClass.MURMILLO, 1100 + role)
	c.sacramentum_taken = true
	c.owned_by_real_ludus = true
	c.ludus_tier = 2
	if role == CareerState.Role.LANISTA:
		c.roster.append(c._make_roster_fighter("Marcus Testus", Fighter.GladiatorClass.MURMILLO, 1, 0.0, 0.0, 0.0))
		c.selected_fighter_index = 0
		c._sync_from_selected_fighter()
	c.summons_forced = 0
	_main.career = c
	_menu.show_ludus(c)
	return c


func _resize(vp: Vector2i) -> void:
	root.size = vp
	root.content_scale_size = vp
	_ludus.size = Vector2(vp)
	await _wait(3)


func _visible_buttons(n: Node) -> Array:
	var out: Array = []
	for b in n.find_children("*", "BaseButton", true, false):
		if (b as Control).is_visible_in_tree():
			out.append(b)
	return out


func _mouse(c: Control) -> void:
	var pos := c.get_global_transform_with_canvas() * (c.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)
	await process_frame
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = pos
		e.global_position = pos
		e.pressed = down
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(e, true)
		await _wait(2)


func _press(c: Control, touch: bool) -> void:
	if touch:
		await _tap(c)
	else:
		await _mouse(c)


func _reset_fight() -> void:
	_main._end_bout_presentation()
	_main.round_active = false
	_main.in_career_mode = false


func _run() -> void:
	await _wait(3)
	_menu = _main.menu
	_ludus = _menu.get_ludus_screen()
	Terminology.set_use_latin(false)
	_ludus.enter_arena_pressed.connect(func() -> void: _arena_entries += 1)

	for vp in [Vector2i(1280, 720), Vector2i(1566, 720)]:
		await _resize(vp)
		for touch in [true, false]:
			var tag := "%dx%d %s" % [vp.x, vp.y, "touch" if touch else "mouse"]
			_menu.show_title()
			await _wait(3)
			var entry: SceneHotspotView = _menu.get_entry_scene()
			_check(entry.get_hotspot_button("arenas") == null and _menu.get_main_menu_screen().find_child("EntryArenas", true, false) == null,
				tag + ": no separate Arenas hotspot on the title screen")
			var routes := {
				"recruitment_notice": [2, Vector2(132, 238)],
				"arena_arch": [1, Vector2(247, 101)],
				"wax_tablets": [3, Vector2(359, 238)],
				"scholars_column": [8, Vector2(39, 211)],
				"tuning_lyre": [5, Vector2(445, 211)],
			}
			for key in routes.keys():
				_menu.show_title()
				await _wait(2)
				var b := _largest(entry, str(key))
				var bg := entry.get_background_rect()
				var cap: Vector2 = routes[key][1]
				var point := bg.position + cap / Vector2(480, 270) * bg.size
				_check(b != null and Rect2(b.position, b.size).grow(1.0).has_point(point), tag + ": " + str(key) + " sits on its painted landmark")
				await _press(b, touch)
				_check(int(_menu.get_page()) == int(routes[key][0]), "%s: %s opens page %d (got %d)" % [tag, key, routes[key][0], int(_menu.get_page())])

			_menu.show_title()
			await _wait(2)
			var load_btn: Button = _menu.get_load_career_button()
			_check(load_btn.get_parent() == entry and entry.get_hotspot_button("wax_tablets") == load_btn,
				tag + ": Load Career is the Retiarius hotspot, not a floating button")
			var parts: Array[Rect2] = []
			var overlap := false
			for key in entry.get_visible_hotspot_rects().keys():
				for b in entry.get_fitted_hotspot_buttons(str(key)):
					var r := (b as Button).get_global_rect()
					for other in parts:
						var inter := other.intersection(r)
						if inter.size.x > 0.5 and inter.size.y > 0.5:
							overlap = true
					parts.append(r)
			_check(not overlap and entry.get_visible_hotspot_rects().size() == 5, tag + ": five title hotspots do not overlap")
			for sb in entry.get_fitted_hotspot_buttons("wax_tablets"):
				_menu.show_title()
				await _wait(2)
				await _press(sb as Control, touch)
				_check(_menu.is_slots_visible(), tag + ": every Retiarius region opens Load Career")

			_menu.show_title()
			await _wait(2)
			await _press(_menu.get_about_button(), touch)
			var about: AboutScreen = _menu.get_about_screen()
			var ab := about.get_amphitheatres_tab_button()
			_check(ab.is_visible_in_tree() and ab.size.x >= 96.0 and ab.size.y >= 96.0 and ab.text.contains("Arenas"),
				"%s: About has a touch-friendly Arenas button %s" % [tag, str(ab.size)])
			var atlas: AmphitheatresScreen = _menu.get_amphitheatres_screen()
			_check(atlas.offset_top >= about.get_top_bar().get_global_rect().end.y - 1.0, tag + ": About atlas sits below its top bar")
			var vp_rect := Rect2(Vector2.ZERO, Vector2(vp)).grow(1.0)
			_check(vp_rect.encloses(atlas.get_global_rect()) and vp_rect.encloses(atlas.get_timeline_tab_button().get_global_rect()),
				"%s: About atlas fits the screen %s" % [tag, str(atlas.get_global_rect())])
			var atlas_min := atlas.get_combined_minimum_size()
			_check(atlas_min.y <= atlas.size.y + 1.0, "%s: About atlas content is not squeezed (min %s, size %s)" % [tag, str(atlas_min), str(atlas.size)])
			await _press(ab, touch)
			_check(int(_menu.get_page()) == 6 and atlas.visible, tag + ": About Arenas opens the atlas")
			await _press(atlas.get_back_button(), touch)
			_check(_menu.is_about_visible(), tag + ": atlas Back returns to About")
			await _press(about.get_back_button(), touch)
			_check(_menu.is_title_visible() and not atlas.visible, tag + ": About Back returns to title")

	await _resize(Vector2i(1280, 720))

	# --- Job 80: fight log ---
	var c := _career(CareerState.Role.SLAVE)
	c.summons_forced = 0
	await _wait(2)
	await _tap_hub("career_info")
	_check(_ludus.is_hub_panel_visible("slave_career") and not _ludus.is_world_visible(), "Slave Career opens the fight log")
	_check(_ludus.get_slave_career_text() == "No bouts fought yet.", "Empty fight log: " + _ludus.get_slave_career_text())
	_check(_visible_buttons(_ludus._hub_panel_sections["slave_career"]).is_empty(), "Slave Career has no extra tabs or buttons")
	_ludus.close_hub_panel()

	var outcomes := ["win", "missio", "draw"]
	for oc in outcomes:
		var who := c.opponent_plain_name()
		var date := c.current_date_label()
		var arena := c.current_arena_data()
		var kind := Fighter.class_name_of(c.opponent_kind)
		var money := c.denarii
		var res: Dictionary
		if oc == "win":
			res = c.record_bout_result(true, 80.0)
		elif oc == "missio":
			c.forced_missio_roll = 0.0
			c.forced_periit_roll = 1.0
			res = c.record_bout_result(false, 20.0)
		else:
			res = c.record_draw(false)
		var f: Dictionary = c.fight_history.back()
		var want := "Win" if oc == "win" else ("Missio (spared)" if oc == "missio" else "Draw (stantes missi)")
		_check(str(f["opponent"]) == who and str(f["date"]) == date and str(f["venue"]) == str(arena["name"])
			and str(f["city"]) == str(arena["location"]).split(",")[0] and str(f["type"]) == kind
			and str(f["result"]) == want and int(f["money"]) == c.denarii - money,
			"Recorded %s bout accurately: %s (%s)" % [oc, str(f), str(res.get("outcome", ""))])
	_check(c.fight_history.size() == 3 and int(c.fight_history[0]["money"]) > 0, "Three bouts recorded; the win paid denarii")

	var path := "user://sprint11_polish_test.cfg"
	_check(c.save_to_disk(path), "Career with fight history saves")
	var loaded := CareerState.new()
	_check(loaded.load_from_disk(path) and loaded.fight_history == c.fight_history, "Fight history survives save and load")
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.erase_section_key("career", "fight_history")
	cfg.save(path)
	var legacy := CareerState.new()
	_check(legacy.load_from_disk(path) and legacy.legacy_fights_unrecorded > 0, "Older save loads and notes unrecorded earlier bouts")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	for vp in [Vector2i(1280, 720), Vector2i(1566, 720)]:
		_main.career = c
		_menu.show_ludus(c)
		await _resize(vp)
		_ludus.navigate_hub(false)
		await _wait(2)
		await _tap_hub("career_info")
		var log_text := _ludus.get_slave_career_text()
		var all_fields := true
		for f in c.fight_history:
			for field in ["Who: " + str(f["opponent"]), "When: " + str(f["date"]), "Where: " + str(f["venue"]) + ", " + str(f["city"]),
					"Type: " + str(f["type"]), "Result: " + str(f["result"]), "Money won: %d Denarii" % int(f["money"])]:
				if not log_text.contains(Terminology.display(str(field))) and not log_text.contains(str(field)):
					all_fields = false
		_check(all_fields, "%s: Slave Career shows all six fields for every fight\n%s" % [str(vp), log_text])
		_check(not _ludus.is_world_visible(), "%s: Slave Career does not show the World" % str(vp))
		_ludus.close_hub_panel()

	# Death is recorded too.
	var dead := CareerState.new()
	dead.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 4242)
	dead.forced_missio_roll = 1.0
	dead.record_bout_result(false, 0.0)
	_check(dead.fight_history.size() == 1 and str(dead.fight_history[0]["result"]) == "Loss (killed)" and int(dead.fight_history[0]["money"]) == 0,
		"Fatal loss is recorded with no money won")

	# --- Job 80: concise announcements ---
	for role in [CareerState.Role.SLAVE, CareerState.Role.FREE_GLADIATOR, CareerState.Role.LANISTA]:
		var a := _career(role)
		a.summons_forced = 0
		await _resize(Vector2i(1566, 720))
		var rt := a.role_name()
		_ludus.open_hub_panel("edictum")
		await _wait(3)
		var sec: Control = _ludus._hub_panel_sections["edictum"]
		var buttons := _visible_buttons(sec)
		var bad := false
		for b in _visible_buttons(_ludus._hub_panel_overlay):
			var tx := (str((b as Button).text) + " " + Terminology.source_of(b as Button)).to_lower()
			if tx.contains("cena") or tx.contains("feast") or tx.contains("atlas") or tx.contains("amphitheatre"):
				bad = true
		_check(not bad, rt + ": Next Bout has no Feast or Atlas button")
		var want_buttons := 1 if role == CareerState.Role.SLAVE else 2
		_check(buttons.size() == want_buttons, "%s: Next Bout shows only action/close controls (%d)" % [rt, buttons.size()])
		var txt := _ludus._edictum_label.text
		_check(txt.split("\n").size() == 4 and txt.contains(a.opponent_plain_name()) and txt.contains(Fighter.class_name_of(a.opponent_kind))
			and txt.contains(a.current_date_label()) and txt.contains(str(a.current_arena_data()["name"])),
			rt + ": Next Bout is a concise four-line summary: " + txt.replace("\n", " | "))
		_check(not _ludus._bout_label.is_visible_in_tree() and not _ludus._bout_header_label.is_visible_in_tree(), rt + ": duplicate bout details are hidden")
		_ludus.close_hub_panel()

	# --- Job 81: summons ---
	await _resize(Vector2i(1280, 720))
	var s := _career(CareerState.Role.SLAVE)
	s.summons_forced = 0
	await _wait(2)
	_arena_entries = 0
	var checks := _ludus.summons_checks
	await _tap_hub("palus_training")
	_check(_ludus.get_active_hub_scene_name() == "ludus_courtyard" and not _ludus.is_summons_visible() and _ludus.summons_checks == checks + 1,
		"Slave navigation rolls exactly one summons check; non-triggered path continues")
	var gate := _ludus.get_hub_hotspot("arena_gate")
	var gate_visible := false
	for b in _ludus.get_hub_scene().get_fitted_hotspot_buttons("ludus_courtyard/arena_gate"):
		if (b as Button).is_visible_in_tree():
			gate_visible = true
	_check(not gate_visible and (gate == null or not gate.is_visible_in_tree()), "Slave courtyard has no visible Arena Gate")
	_ludus.activate_sprint11_hotspot("ludus_courtyard", "arena_gate")
	_ludus.get_enter_arena_button().pressed.emit()
	await _wait(2)
	_check(_arena_entries == 0 and not _main.round_active, "Slave cannot enter the arena manually")

	var seed_a := CareerState.new()
	seed_a.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 77)
	seed_a.sacramentum_taken = true
	seed_a.seed_slave_summons(1234)
	var yes := 0
	for i in 200:
		if seed_a.roll_slave_summons():
			yes += 1
	_check(yes > 20 and yes < 85, "Seeded summons rolls are probabilistic (%d / 200)" % yes)

	# Every hub screen can trigger a summons.
	var routes2 := [
		["slave_cella", "cella_rest"], ["slave_cella", "palus_training"], ["slave_cella", "edictum_bout"],
		["slave_cella", "career_info"], ["ludus_courtyard", "palus_training"], ["ludus_courtyard", "edictum_board"],
		["ludus_courtyard", "cella_door"],
	]
	for route in routes2:
		_ludus._hide_summons()
		_ludus.close_hub_panel()
		_ludus.set_slave_summons_mode(0)
		_ludus.navigate_hub(route[0] == "ludus_courtyard")
		await _wait(2)
		_ludus.set_slave_summons_mode(1)
		await _tap_hub(str(route[1]))
		_check(_ludus.is_summons_visible(), "Summons can trigger from %s/%s" % [route[0], route[1]])
	var modal_buttons := _visible_buttons(_ludus._summons_overlay)
	_check(modal_buttons.size() == 1 and modal_buttons[0] == _ludus.get_summons_go_button(), "Summons modal has a single Go to Fight button")
	_check(_ludus._summons_body.text.contains(s.opponent_plain_name()) and _ludus._summons_body.text.contains(str(s.current_arena_data()["name"])),
		"Summons modal names the opponent and venue")
	_ludus.open_hub_panel("training")
	_check(not _ludus.is_hub_panel_visible("training") or _ludus.is_summons_visible(), "Summons blocks further navigation")
	_check(Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(_ludus.get_summons_go_button().get_global_rect()), "Go to Fight is on screen")
	await _tap(_ludus.get_summons_go_button())
	_check(_arena_entries == 1 and _main.round_active and _main.in_career_mode and not _ludus.is_summons_visible(),
		"Go to Fight launches the career bout")
	_reset_fight()

	# Returning to the hub and guaranteed summons when time runs out.
	s = _career(CareerState.Role.SLAVE)
	s.summons_forced = 0
	_ludus.open_hub_panel("cella")
	s.summons_forced = 1
	_ludus.get_hub_panel_close_button().pressed.emit()
	_check(_ludus.is_summons_visible(), "Returning from a panel to the hub can trigger a summons")
	_ludus._hide_summons()
	s.summons_forced = 0
	s.quarter_hours_left = 0
	_ludus.open_hub_panel("cella")
	_check(_ludus.is_summons_visible(), "Exhausted pre-bout time guarantees a summons")
	_ludus._hide_summons()
	s.active = false
	_check(not s.roll_slave_summons(), "No summons when no bout is available")
	s.active = true
	_menu.show_ludus(s)
	_check(_ludus.is_summons_visible(), "Loading a Slave with no time left summons him")
	_ludus._hide_summons()

	for role in [CareerState.Role.FREE_GLADIATOR, CareerState.Role.LANISTA]:
		var o := _career(role)
		o.summons_forced = 1
		_ludus.navigate_hub(true)
		await _wait(2)
		var g := _ludus.get_hub_hotspot("arena_gate")
		_check(g != null and g.is_visible_in_tree() and not _ludus.is_summons_visible(), o.role_name() + ": keeps the Arena Gate and gets no Slave summons")
		var before := _arena_entries
		await _mouse(g)
		_check(_arena_entries == before + 1 and _main.round_active, o.role_name() + ": Arena Gate still launches the bout")
		_reset_fight()

	# --- Job 82: training and fatigue ---
	for role in [CareerState.Role.SLAVE, CareerState.Role.FREE_GLADIATOR, CareerState.Role.LANISTA]:
		for full in [false, true]:
			var t := _career(role)
			t.summons_forced = 0
			t.owned_by_real_ludus = full
			t.ludus_tier = 2 if full else 0
			t.training_tools_tier = 1 if full else 0
			_ludus.refresh(t)
			_ludus.open_hub_panel("training")
			await _wait(2)
			var rt2 := "%s %s" % [t.role_name(), "full ludus" if full else "basic yard"]
			var sec2: Control = _ludus._hub_panel_sections["training"]
			var shown := _visible_buttons(sec2)
			var want2 := 9 if full else 3
			_check(shown.size() == want2, "%s: shows %d available training buttons (got %d)" % [rt2, want2, shown.size()])
			var clean := true
			for b in shown:
				var tx2 := (str((b as Button).text) + " " + Terminology.source_of(b as Button)).to_lower()
				if tx2.contains("locked") or tx2.contains("rest") or tx2.contains("recover") or tx2.contains("drop fatigue"):
					clean = false
			_check(clean, rt2 + ": no locked, rest or recovery buttons in Training")

			for id in ["palus", "conditioning", "sparring", "palus_train", "train_strength", "train_speed", "train_endurance", "train_toughness", "train_skill"]:
				# Keep every stat below its ceiling so each action can actually train.
				t.strength_bonus = -0.1
				t.speed_bonus = -0.1
				t.endurance_bonus = -0.1
				t.toughness_bonus = -0.1
				t.skill_bonus = -0.1
				t.actions_left = 2
				t.fatigue = 10.0
				t.quarter_hours_left = t.quarter_hours_max
				var h0 := t.quarter_hours_left
				var r2 := _do_training(t, str(id))
				var available: bool = full or id in ["palus", "palus_train", "train_skill"]
				if available:
					_check(bool(r2.get("ok", false)) and t.quarter_hours_left < h0 and t.fatigue > 10.0,
						"%s: %s costs time and adds fatigue (%dh -> %dh)" % [rt2, id, h0, t.quarter_hours_left])
				else:
					_check(not bool(r2.get("ok", false)) and t.quarter_hours_left == h0,
						"%s: unavailable %s cannot be run" % [rt2, id])
				t.actions_left = 2
				t.fatigue = 0.0
				t.quarter_hours_left = 0
				_check(not bool(_do_training(t, str(id)).get("ok", false)) and t.quarter_hours_left == 0,
					"%s: %s cannot run with no time left" % [rt2, id])
			_ludus.close_hub_panel()

	# Bed rest for every home and the infirmary.
	for setup in [["slave", ""], ["free", "bunk"], ["free", "insula"], ["free", "domus"], ["infirmary", ""], ["lanista", ""]]:
		var role2 := CareerState.Role.FREE_GLADIATOR
		if setup[0] == "slave":
			role2 = CareerState.Role.SLAVE
		elif setup[0] == "lanista":
			role2 = CareerState.Role.LANISTA
		var b2 := _career(role2)
		b2.summons_forced = 0
		if str(setup[1]) != "":
			b2.free_housing = str(setup[1])
		b2.fatigue = 80.0
		_ludus.refresh(b2)
		await _wait(2)
		var bed: Button = _ludus._slave_rest_button
		if setup[0] == "infirmary":
			_ludus.navigate_hub(true)
			_ludus.open_hub_panel("hospital")
			await _wait(2)
			_ludus.activate_infirmary_hotspot("recovery_cot")
			bed = _ludus._infirmary_recover_button
		else:
			_ludus.open_hub_panel("cella")
		await _wait(3)
		_ludus._hub_panel_scroll.ensure_control_visible(bed)
		await _wait(2)
		var hb := b2.quarter_hours_left
		var visible_bed := bed.is_visible_in_tree() and not bed.disabled
		if visible_bed:
			await _tap(bed)
		_check(visible_bed and b2.fatigue < 80.0 and b2.quarter_hours_left < hb,
			"%s %s: bed rest reduces fatigue (80 -> %d)" % [setup[0], setup[1], int(b2.fatigue)])
		_ludus.close_hub_panel()

	var q := _career(CareerState.Role.FREE_GLADIATOR)
	q.free_housing = "domus"
	q.fatigue = 70.0
	q.health = 50.0
	q.denarii = 200
	q.advance_quarter()
	_check(q.fatigue == 70.0, "A new quarter does not reduce fatigue by itself")
	q.rest_or_heal()
	_check(q.fatigue == 70.0, "Medical treatment does not reduce fatigue")
	q.rest_quarter()
	_check(q.fatigue == 70.0, "Skipping a quarter does not reduce fatigue")
	q.work_as_hired_doctor()
	_check(q.fatigue == 70.0, "Working as a hired doctor does not reduce fatigue")

	root.content_scale_size = Vector2i(1280, 720)
	root.size = Vector2i(1280, 720)
	print("SPRINT11_POLISH_RESULT passes=%d failures=%d" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)


func _do_training(t: CareerState, id: String) -> Dictionary:
	if id in ["palus", "conditioning", "sparring"]:
		return t.complete_training_drill(id, 0.8)
	if id == "palus_train":
		return t.palus_train()
	return t.train(id.trim_prefix("train_"))

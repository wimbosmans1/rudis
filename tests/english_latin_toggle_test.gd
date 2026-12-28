extends SceneTree
## Job 45: English / Latin terminology toggle.
##   godot --headless --path . --fixed-fps 60 --script res://tests/english_latin_toggle_test.gd

const SETTINGS := "user://settings.cfg"

var _main: Node2D
var _passes := 0
var _failures := 0


func _initialize() -> void:
	CareerState.summons_test_default = 0  # Regression suite: random summons are tested in sprint11_polish_test.
	_delete_settings()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _delete_settings() -> void:
	if FileAccess.file_exists(SETTINGS):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _settings() -> Node:
	return root.get_node_or_null("Settings")


func _check_toggle(btn: Button, hotspots: Dictionary, what: String) -> void:
	_check(btn != null and btn.is_visible_in_tree(), "%s: Terms toggle is visible" % what)
	if btn == null:
		return
	var r := btn.get_global_rect()
	_check(r.size.y >= 44.0 and r.size.x >= 44.0, "%s: Terms toggle is >= 44 px (%s)" % [what, str(r.size)])
	_check(Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(r), "%s: Terms toggle sits inside 1280x720 (%s)" % [what, str(r)])
	var overlap := false
	for id in hotspots:
		if (hotspots[id] as Rect2).grow(3.0).intersects(r):
			overlap = true
	_check(not overlap, "%s: Terms toggle does not overlap any hotspot" % what)


func _run() -> void:
	await _wait(4)
	var menu = _main.menu
	var ludus: LudusScreen = menu.get_ludus_screen()
	var st := _settings()
	_check(st != null and not bool(st.use_latin_terms), "Default terminology is plain English")
	_check(not Terminology.use_latin(), "Terminology helper reports English by default")

	# 1. Entry Scene pill.
	var entry: SceneHotspotView = menu.get_entry_scene()
	var tb: Button = menu.get_terms_button()
	_check_toggle(tb, entry.get_visible_hotspot_rects(), "Entry Scene")
	_check(tb != null and tb.text == "Terms: English", "Entry pill shows the current mode 'Terms: English' (%s)" % (tb.text if tb else ""))

	# 2. Options row, synchronized.
	menu.show_options()
	await _wait(2)
	var oe: Button = menu.get_terms_option_button(false)
	var ol: Button = menu.get_terms_option_button(true)
	_check(oe != null and ol != null and oe.is_visible_in_tree() and ol.is_visible_in_tree(), "Options shows English and Latin term choices")
	_check(oe != null and oe.get_global_rect().size.y >= 44.0 and ol.get_global_rect().size.y >= 44.0, "Options term choices are >= 44 px tall")
	_check(oe != null and oe.modulate.r > ol.modulate.r - 0.01 and oe.modulate.g > 0.8, "Options highlights English by default")
	menu.show_title()
	await _wait(2)

	# 3. Hubs: default English captions, toggle to Latin and back.
	var roles := [
		[CareerState.Role.SLAVE, "ludus", "palus_training", "Training", "Palus"],
		[CareerState.Role.FREE_GLADIATOR, "ludus", "housing_desk", "Housing", "Domus"],
		[CareerState.Role.LANISTA, "lanista", "lanista_desk", "Lanista's desk", "Rationes"],
		[CareerState.Role.EDITOR, "curia", "games_sponsor", "Sponsor games", "Munera"],
	]
	for spec in roles:
		var c := CareerState.new()
		c.start_role(int(spec[0]), Fighter.GladiatorClass.MURMILLO, 404)
		_main.career = c
		menu.show_ludus(c)
		await _wait(3)
		var hub: SceneHotspotView = ludus.get_hub_scene()
		_check(ludus.get_active_hub_kind() == str(spec[1]), "%s hub active" % c.role_name())
		var hb: Button = ludus.get_terms_button()
		_check_toggle(hb, hub.get_visible_hotspot_rects(), "%s hub" % str(spec[1]))
		var clear := hb != null
		for id in hub.get_visible_hotspot_rects().keys():
			for part in hub.get_fitted_hotspot_buttons(str(id)):
				var pb := part as Button
				if pb.visible and hb != null and hb.get_global_rect().intersects(pb.get_global_rect()):
					clear = false
		_check(clear, "%s hub: Terms toggle clear of hotspot buttons" % str(spec[1]))
		var spot: Button = ludus.get_hub_hotspot(str(spec[2]))
		_check(spot.text == str(spec[3]), "%s hub: '%s' hotspot reads plain English by default (%s)" % [str(spec[1]), str(spec[2]), spot.text])
		var sub_en := hub.get_hotspot_subtitle(str(spec[2]))
		var scene_en := hub.get_scene_subtitle() + " " + hub.scene_title

		hb.pressed.emit()
		await _wait(3)
		_check(Terminology.use_latin(), "%s hub: tapping the pill switches to Latin" % str(spec[1]))
		_check(spot.text == str(spec[4]), "%s hub: hotspot reads Latin after toggle (%s)" % [str(spec[1]), spot.text])
		_check(hb.text == "Terms: Latin", "%s hub: pill shows 'Terms: Latin' (%s)" % [str(spec[1]), hb.text])
		_check(menu.get_terms_button().text == "Terms: Latin", "Entry pill stays in sync with the hub pill")

		hb.pressed.emit()
		await _wait(3)
		_check(not Terminology.use_latin(), "%s hub: tapping again switches back to English" % str(spec[1]))
		_check(spot.text == str(spec[3]), "%s hub: hotspot reads English again (%s)" % [str(spec[1]), spot.text])
		_check(hub.get_hotspot_subtitle(str(spec[2])) == sub_en, "%s hub: caption stable across round trip" % str(spec[1]))
		_check(not scene_en.is_empty(), "%s hub: scene caption available" % str(spec[1]))

	# 4. Hub titles / scene captions and modal panel titles.
	var lan := CareerState.new()
	lan.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.THRAEX, 505)
	_main.career = lan
	menu.show_ludus(lan)
	await _wait(3)
	var hub2: SceneHotspotView = ludus.get_hub_scene()
	_check(Terminology.display(hub2.scene_title) == "TRAINER'S YARD & OFFICE", "Lanista hub title in English (%s)" % Terminology.display(hub2.scene_title))
	_check(hub2.get_hotspot_subtitle("lanista_yard/lanista_desk").contains("Coins"), "Lanista desk caption in English (%s)" % hub2.get_hotspot_subtitle("desk"))
	_check(hub2.get_hotspot_subtitle("lanista_yard/edictum_scrolls") == "Next Bout", "Edictum caption in English (%s)" % hub2.get_hotspot_subtitle("edictum"))
	ludus.open_hub_panel("edictum")
	await _wait(3)
	var panel_title: Label = ludus._hub_panel_title
	_check(panel_title.text.contains("ARENA FIGHT POSTER") and not panel_title.text.contains("PRE-FIGHT FEAST"),
		"Edictum modal title in plain English (%s)" % panel_title.text)
	Terminology.set_use_latin(true)
	await _wait(3)
	_check(panel_title.text.contains("WALL EDICTUM") and not panel_title.text.contains("CENA LIBERA"),
		"Edictum modal title in Latin after switching (%s)" % panel_title.text)
	_check(hub2.get_hotspot_subtitle("lanista_yard/lanista_desk").contains("Denarii"), "Lanista desk caption in Latin (%s)" % hub2.get_hotspot_subtitle("desk"))
	Terminology.set_use_latin(false)
	await _wait(3)
	_check(panel_title.text.contains("ARENA FIGHT POSTER"), "Edictum modal title back to English (%s)" % panel_title.text)
	ludus.close_hub_panel()

	# Status strip money in English, getter keeps Latin for existing checks.
	var money: Label = ludus._bar_money_label
	_check(money.text.contains("Coins"), "Status strip shows Coins in English (%s)" % money.text)
	_check(str(ludus.get_status_bar_texts()["money"]).contains("Denarii"), "Status getter still returns the Latin money text")

	# 5. In-arena verdict callouts.
	var vs: VerdictScene = _main.verdict_scene
	_check(vs.pulvinar_callout_text() == "IMPERIAL BOX · SPONSOR", "Verdict pulvinar callout in English (%s)" % vs.pulvinar_callout_text())
	vs.verdict = "mitte"
	_check(vs.displayed_banner_text() == "SPARE HIM" and vs.verdict_banner_text() == "MITTE", "Mitte banner reads 'SPARE HIM' in English")
	vs.verdict = "iugula"
	_check(vs.displayed_banner_text() == "FINISH HIM", "Iugula banner reads 'FINISH HIM' in English")
	_check(Terminology.to_english("Porta Sanavivaria") == "Gate of Life" and Terminology.to_english("PORTA LIBITINENSIS") == "GATE OF DEATH",
		"Arena gates read Gate of Life / Gate of Death in English")
	Terminology.set_use_latin(true)
	_check(vs.pulvinar_callout_text() == "PULVINAR · EDITOR" and vs.displayed_banner_text() == "IUGULA", "Verdict callouts in Latin after switching")
	Terminology.set_use_latin(false)

	# 6. Options row switches the shared setting.
	menu.show_title()
	menu.show_options()
	await _wait(2)
	ol.pressed.emit()
	await _wait(2)
	_check(Terminology.use_latin() and ol.modulate.b < 0.6, "Options Latin choice switches to Latin and is highlighted")
	oe.pressed.emit()
	await _wait(2)
	_check(not Terminology.use_latin(), "Options English choice switches back to English")

	# 7. Persistence across save / load.
	Terminology.set_use_latin(true)
	st.load_settings()
	_check(bool(st.use_latin_terms), "Latin choice persists after reloading settings.cfg")
	Terminology.set_use_latin(false)
	st.load_settings()
	_check(not bool(st.use_latin_terms), "English choice persists after reloading settings.cfg")
	var cfg := ConfigFile.new()
	_check(cfg.load(SETTINGS) == OK and cfg.has_section_key("rudis", "use_latin_terms"), "settings.cfg stores use_latin_terms")

	_delete_settings()
	# Job 46: Slave vs Free Gladiator hub wording in both modes.
	var sc := CareerState.new()
	sc.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 606)
	_main.career = sc
	menu.show_ludus(sc)
	await _wait(3)
	var sh: SceneHotspotView = ludus.get_hub_scene()
	ludus.navigate_hub(true)
	var sg: Button = ludus._enter_arena_button
	_check(sg.text == "TRAINER'S ORDERS", "Slave gate reads 'TRAINER'S ORDERS' in English (%s)" % sg.text)
	_check(sh.get_scene_subtitle().contains("lanista's orders") or sh.get_scene_subtitle().contains("trainer's orders") or sh.get_scene_subtitle().contains("trainer summons"),
		"Slave courtyard caption mentions the orders in English (%s)" % sh.get_scene_subtitle())
	var fc := CareerState.new()
	fc.start_role(CareerState.Role.FREE_GLADIATOR, Fighter.GladiatorClass.MURMILLO, 607)
	_main.career = fc
	menu.show_ludus(fc)
	await _wait(3)
	ludus.navigate_hub(true)
	_check(ludus.get_hub_scene().get_hotspot_subtitle("ludus_courtyard/arena_gate").begins_with("Enter Arena"), "Free Gladiator gate reads 'Enter Arena' (%s)" % ludus.get_hub_scene().get_hotspot_subtitle("ludus_courtyard/arena_gate"))
	_check(ludus.get_hub_hotspot("armoury_door").text == "Armoury" and ludus.get_hub_hotspot("valetudinarium_door").text == "Infirmary",
		"Free Gladiator shows Equipment and Infirmary in English")
	Terminology.set_use_latin(true)
	await _wait(3)
	_main.career = sc
	menu.show_ludus(sc)
	ludus.navigate_hub(true)
	await _wait(3)
	_check(sg.text == "IUSSU LANISTAE", "Slave gate reads 'IUSSU LANISTAE' in Latin (%s)" % sg.text)
	_check(sh.get_scene_subtitle().contains("lanista"), "Slave courtyard caption mentions the lanista in Latin (%s)" % sh.get_scene_subtitle())
	_main.career = fc
	menu.show_ludus(fc)
	await _wait(3)
	_check(ludus.get_hub_hotspot("housing_desk").text == "Domus", "Free Gladiator quarters read 'Domus' in Latin (%s)" % ludus.get_hub_hotspot("housing_desk").text)
	Terminology.set_use_latin(false)
	await _wait(2)

	print("ENGLISH LATIN TOGGLE TEST SUMMARY: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

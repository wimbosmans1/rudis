extends SceneTree
## Sprint 4 (Job 32): Historical Amphitheatres Atlas, Timeline (264 BC - AD 404),
## Playable Historical Arenas (Free Play + Career), and backwards-compatible save/load.
##   godot --headless --path . --fixed-fps 60 --script res://tests/amphitheatres_timeline_test.gd

const TEST_SAVE := "user://test_sprint4_career.cfg"
const TEST_LEGACY_SAVE := "user://test_sprint4_old_career.cfg"

var _passes := 0
var _failures := 0


func _initialize() -> void:
	CareerState.summons_test_default = 0  # Regression suite: random summons are tested in sprint11_polish_test.
	_cleanup()
	_run.call_deferred()


func _cleanup() -> void:
	for p in [TEST_SAVE, TEST_LEGACY_SAVE]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _spawn() -> Node2D:
	var main: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _wait(3)
	return main


func _run() -> void:
	# 1. Verify EVERY amphitheatre from Fik Meijer's "List of Amphitheatres" appendix
	# (45 entries; Pozzuoli/Puteoli is listed twice) & their PNG pictures.
	var venues := HistoricalData.all_amphitheatres()
	_check(venues.size() == HistoricalData.MEIJER_APPENDIX_COUNT and venues.size() == 45,
		"HistoricalData has all 45 amphitheatres from Meijer's appendix (got %d)" % venues.size())
	var expected_ids: Array[String] = [
		"albenga", "albano_laziale", "ancona", "arezzo", "arles", "augst", "avenches",
		"bordeaux", "budapest", "cagliari", "capua", "catania", "carthage", "cimiez",
		"el_djem", "frascati", "frejus", "nocera", "italica", "leptis_magna", "lecce",
		"limoges", "lucera", "lyon", "merida", "milan", "nimes", "paestum", "perigueux",
		"carnuntum", "pompeii", "puteoli_republican", "puteoli", "pula", "rimini",
		"colosseum", "saintes", "split", "sutri", "syracuse", "tarragona", "trier",
		"verona", "windisch", "xanten",
	]
	var missing: Array[String] = []
	for eid in expected_ids:
		if not HistoricalData.has_amphitheatre(eid):
			missing.append(eid)
	_check(missing.is_empty() and expected_ids.size() == 45,
		"Every Meijer appendix venue is present (missing: %s)" % str(missing))
	var ids_seen: Dictionary = {}
	var dup := false
	for oid in HistoricalData.AMPHITHEATRE_ORDER:
		if ids_seen.has(oid):
			dup = true
		ids_seen[oid] = true
	_check(not dup and HistoricalData.AMPHITHEATRE_ORDER.size() == 45, "Amphitheatre order lists 45 unique IDs")
	for legacy_id in ["pompeii", "capua", "puteoli", "colosseum", "verona", "arles", "nimes", "el_djem"]:
		_check(HistoricalData.has_amphitheatre(legacy_id), "Original Sprint 4 ID kept for save compatibility: %s" % legacy_id)
	var bad_fields: Array[String] = []
	var bad_pics: Array[String] = []
	var standins: Array[String] = []
	var seen_pics: Dictionary = {}
	var shared_pics: Array[String] = []
	for v in venues:
		var id := str(v["id"])
		var pic := str(v["picture_path"])
		var expected_pic := "res://assets/art/amphitheatres/%s.png" % id
		if pic != expected_pic or bool(v.get("picture_placeholder", false)):
			standins.append(id)
		if seen_pics.has(pic):
			shared_pics.append(id)
		seen_pics[pic] = id
		var tex := UiArt.tex(pic) if ResourceLoader.exists(pic) else null
		if tex == null or tex.get_width() != 384 or tex.get_height() != 216:
			bad_pics.append(id)
		var cap := str(v["capacity"])
		var cap_ok := not cap.is_empty() and (int(v["capacity_num"]) > 0 or cap == "Unknown")
		var theme: Dictionary = v.get("arena_theme", {})
		if str(v["name"]).is_empty() or str(v["location"]).is_empty() or str(v["dimensions"]).is_empty() \
				or not cap_ok or str(v["games_from"]).is_empty() or str(v["games_to"]).is_empty() \
				or str(v["games_period"]).is_empty() or str(v["summary"]).is_empty() \
				or str(v.get("region", "")).is_empty() or not v.has("era_year") \
				or not theme.has("sky_tint") or not theme.has("landmark"):
			bad_fields.append(id)
	_check(bad_pics.is_empty(), "Every venue picture loads at 384x216 (bad: %s)" % str(bad_pics))
	_check(standins.is_empty() and shared_pics.is_empty() and seen_pics.size() == 45,
		"All 45 venues use their own distinct assets/art/amphitheatres/<id>.png with no stand-ins (stand-ins: %s, shared: %s)" % [str(standins), str(shared_pics)])
	_check(bad_fields.is_empty(), "Every venue has name, location, dimensions, capacity, dates, region, era, theme & summary (bad: %s)" % str(bad_fields))
	var region_total := 0
	for rg in HistoricalData.REGIONS:
		region_total += HistoricalData.amphitheatre_ids_in_region(rg).size()
	_check(region_total == 45, "Region groups cover all 45 venues (got %d)" % region_total)

	_check(ResourceLoader.exists(UiArt.ICON_ARENAS) and UiArt.tex(UiArt.ICON_ARENAS) != null,
		"Arenas nav icon exists and loads")

	# 2. Verify chronological ordering of the 264 BC - AD 404 timeline.
	var timeline := HistoricalData.all_timeline()
	_check(timeline.size() >= 9, "Timeline has at least 9 milestones (got %d)" % timeline.size())
	_check(int(timeline[0]["year"]) == -264, "Timeline starts in 264 BC")
	_check(int(timeline[timeline.size() - 1]["year"]) == 404, "Timeline ends in AD 404")
	var ordered := true
	for i in range(1, timeline.size()):
		if int(timeline[i]["year"]) < int(timeline[i - 1]["year"]):
			ordered = false
	_check(ordered, "Timeline milestones are chronologically ordered")

	# 3. Main Menu Amphitheatres button -> Atlas -> select every venue -> Timeline -> Back.
	var main := await _spawn()
	var menu: CanvasLayer = main.menu
	var amph_btn: Button = menu.get_amphitheatres_button()
	_check(amph_btn != null and amph_btn.is_visible_in_tree(),
		"Main Menu displays Amphitheatres button")
	amph_btn.pressed.emit()
	await _wait(2)
	_check(menu.is_amphitheatres_visible(), "Tapping Amphitheatres opens Atlas screen")

	var atlas: AmphitheatresScreen = menu.get_amphitheatres_screen()
	for id in HistoricalData.AMPHITHEATRE_ORDER:
		var btn := atlas.get_list_button(id)
		_check(btn != null, "Atlas list has button for %s" % id)
		if btn != null:
			btn.pressed.emit()
			await _wait(1)
			var texts := atlas.get_detail_texts()
			var pic_rect := atlas.get_picture_rect()
			_check(atlas.get_selected_id() == id and pic_rect.texture != null
				and not str(texts["dimensions"]).is_empty()
				and not str(texts["capacity"]).is_empty()
				and not str(texts["location"]).is_empty()
				and not str(texts["games"]).is_empty(),
				"Selecting %s updates picture, location, dimensions, capacity, and game dates" % id)

	# Atlas region filter cycles and keeps the list usable.
	_check(atlas.get_region_filter() == "All" and atlas.visible_list_count() == 45,
		"Atlas list shows all 45 venues under Region: All (got %d)" % atlas.visible_list_count())
	_check(atlas.get_list_scroll() != null, "Atlas venue list is scrollable")
	atlas.get_region_button().pressed.emit()
	await _wait(1)
	var gaul_n := HistoricalData.amphitheatre_ids_in_region(atlas.get_region_filter()).size()
	_check(atlas.get_region_filter() == "Italy" and atlas.visible_list_count() == gaul_n and gaul_n > 0,
		"Region filter button narrows the list to %s (%d venues)" % [atlas.get_region_filter(), atlas.visible_list_count()])
	for i in HistoricalData.REGIONS.size():
		atlas.cycle_region_filter(1)
	_check(atlas.get_region_filter() == "All" and atlas.visible_list_count() == 45,
		"Region filter cycles back to All (45 venues)")
	atlas.get_list_button("windisch").pressed.emit()
	await _wait(1)
	_check(atlas.get_selected_id() == "windisch" and atlas.get_picture_rect().texture != null,
		"Selecting a newly added venue (Windisch) shows its details and picture")

	# Switch to Timeline tab & verify milestones render
	atlas.get_timeline_tab_button().pressed.emit()
	await _wait(2)
	_check(atlas.get_active_tab() == AmphitheatresScreen.Tab.TIMELINE
		and atlas.get_timeline_row_count() == timeline.size(),
		"Timeline tab displays all %d milestones" % timeline.size())

	# Back button returns to Main Menu
	atlas.get_back_button().pressed.emit()
	await _wait(2)
	_check(not menu.is_amphitheatres_visible() and menu.get_page() == menu.Page.MAIN,
		"Atlas Back button returns cleanly to Main Menu")

	# 4. Free Play arena picker changes active arena & distinct visuals in combat.
	menu.get_free_play_button().pressed.emit()
	await _wait(2)
	_check(menu.is_free_play_visible(), "Free Play setup screen opens")
	var start_arena: String = menu.get_selected_arena_id()
	menu.get_arena_next_button().pressed.emit()
	await _wait(2)
	var next_arena: String = menu.get_selected_arena_id()
	_check(next_arena != start_arena, "Free Play Next Arena changes selected arena (%s -> %s)" % [start_arena, next_arena])
	_check(main.arena.arena_id == next_arena, "Arena node updates live to %s" % next_arena)
	# Cycle through the whole roster with Next and confirm every venue is reachable.
	var seen: Dictionary = {menu.get_selected_arena_id(): true}
	for i in HistoricalData.AMPHITHEATRE_ORDER.size():
		menu.get_arena_next_button().pressed.emit()
		seen[menu.get_selected_arena_id()] = true
	_check(seen.size() == 45, "Free Play Next cycles through all 45 venues (saw %d)" % seen.size())
	var before_region := HistoricalData.region_of(menu.get_selected_arena_id())
	menu.get_arena_value_button().pressed.emit()
	await _wait(1)
	var after_region := HistoricalData.region_of(menu.get_selected_arena_id())
	_check(after_region != before_region and main.arena.arena_id == menu.get_selected_arena_id(),
		"Free Play quick pick (tap arena name) jumps to next region (%s -> %s)" % [before_region, after_region])
	menu.set_selected_arena_id("leptis_magna")
	main.start_round()
	await _wait(2)
	_check(main.arena.arena_id == "leptis_magna" and main.hud.get_arena_title().contains("LEPTIS"),
		"Combat starts in a newly added venue (Leptis Magna) with its HUD title")
	menu.set_selected_arena_id("pompeii")

	menu.set_selected_arena_id("pompeii")
	main.start_round()
	await _wait(2)
	_check(main.arena.arena_id == "pompeii", "Combat starts in selected Free Play arena (pompeii)")
	var pompeii_theme: Dictionary = main.arena.get_arena_theme()
	_check(str(pompeii_theme.get("landmark", "")) == "vesuvius"
		and pompeii_theme.get("sky_tint", Color.WHITE) != Color.WHITE,
		"Pompeii applies distinct visual theme and Vesuvius landmark")
	_check(main.hud.get_arena_title().contains("POMPEII"),
		"HUD displays active arena title (got '%s')" % main.hud.get_arena_title())

	# 5. Career timeline & arena progression + save/load + backwards compatibility.
	var c := CareerState.new()
	c.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 42)
	_check(c.current_arena_id == "pompeii" and c.timeline_index == 1,
		"Slave Bout 1 starts in Pompeii at c. 80 BC milestone")

	c.bout_number = 3
	c.schedule_next_bout()
	_check(c.current_arena_id == "capua" and c.timeline_index == 2,
		"Slave Bout 3 advances to Capua at 73-71 BC Spartacus milestone")

	c.bout_number = 5
	c.schedule_next_bout()
	_check(c.current_arena_id == "puteoli" and c.timeline_index == 3,
		"Slave Bout 5 advances to Puteoli at 42 BC milestone")

	c.start_role(CareerState.Role.FREE_GLADIATOR, Fighter.GladiatorClass.THRAEX, 43)
	_check(c.current_arena_id == "verona" and c.timeline_index == 4,
		"Free Gladiator Bout 1 starts in Verona at Augustus era")
	c.bout_number = 6
	c.schedule_next_bout()
	_check(c.current_arena_id == "colosseum" and c.timeline_index == 6,
		"Free Gladiator Bout 6 reaches Colosseum at Trajan peak")

	var late_unlocks := HistoricalData.unlocked_arena_ids_for_career(2, 1, 7)
	_check(late_unlocks.size() == 45, "Late lanista career unlocks the full 45-venue roster (got %d)" % late_unlocks.size())
	var early_unlocks := HistoricalData.unlocked_arena_ids_for_career(0, 1, 0)
	_check(early_unlocks == (["pompeii"] as Array[String]), "Slave Bout 1 unlocks only Pompeii (unchanged)")

	# Round-trip save & load
	_check(c.save_to_disk(TEST_SAVE), "Career saves with arena & timeline fields")
	var loaded := CareerState.new()
	_check(loaded.load_from_disk(TEST_SAVE), "Career loads cleanly from disk")
	_check(loaded.current_arena_id == "colosseum" and loaded.timeline_index == 6,
		"Loaded career preserves current_arena_id (%s) and timeline_index (%d)" % [
			loaded.current_arena_id, loaded.timeline_index])

	# Backwards compatibility: older save file missing current_arena_id / timeline_index
	var old_cfg := ConfigFile.new()
	old_cfg.load(TEST_SAVE)
	old_cfg.erase_section_key("career", "current_arena_id")
	old_cfg.erase_section_key("career", "timeline_index")
	old_cfg.save(TEST_LEGACY_SAVE)
	var old_loaded := CareerState.new()
	_check(old_loaded.load_from_disk(TEST_LEGACY_SAVE), "Older save without arena keys loads cleanly")
	_check(old_loaded.current_arena_id == "colosseum" and old_loaded.timeline_index == 6,
		"Older save derives safe default arena (%s) and timeline (%d)" % [
			old_loaded.current_arena_id, old_loaded.timeline_index])

	# Open Atlas from Ludus and return to Ludus
	main.start_career_mode(true)
	await _wait(2)
	var ludus_arenas_btn: Button = menu._ludus_screen.get_arenas_button()
	_check(ludus_arenas_btn == null,
		"Job 80: Ludus Next Bout no longer displays the Arenas button")
	menu._ludus_screen.amphitheatres_pressed.emit()
	await _wait(2)
	_check(menu.is_amphitheatres_visible() and atlas.get_selected_id() == main.career.current_arena_id,
		"Ludus Arenas button opens Atlas focused on current career arena (%s)" % main.career.current_arena_id)
	atlas.get_back_button().pressed.emit()
	await _wait(2)
	_check(not menu.is_amphitheatres_visible() and menu._ludus_screen.visible,
		"Back from Career Atlas returns cleanly to Ludus")

	main.queue_free()
	_cleanup()
	print("SUMMARY: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

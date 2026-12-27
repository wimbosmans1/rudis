extends SceneTree
## Sprint 7 (Jobs 36 & 34) targeted test suite:
##   godot --headless --path . --fixed-fps 60 --script res://tests/sprint7_test.gd

const TEST_SAVE := "user://career_sprint7_test.cfg"
const TEST_OLD_SAVE := "user://career_sprint7_old_save.cfg"
const TEST_LEGACY := "user://legacy_sprint7_test.cfg"

var _main: Node2D
var _passes := 0
var _failures := 0


func _initialize() -> void:
	_clear_files()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _clear_files() -> void:
	for path in [TEST_SAVE, TEST_OLD_SAVE, TEST_LEGACY, CareerState.SAVE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _run() -> void:
	await _wait(3)
	_test_regional_calendars_and_45_venues()
	_test_historical_events_and_no_duplicates()
	_test_ai_ecosystem_and_market_recruiting()
	_test_save_load_and_backward_compat()
	_test_fighter_aging_and_veteran_modifiers()
	await _test_new_career_eras_and_world_ui()
	_clear_files()
	print("")
	print("Sprint 7 tests: %d passed, %d failed." % [_passes, _failures])
	quit(0 if _failures == 0 else 1)


# ---------------------------------------------------------------------------
# 1. Regional calendars & active-date filtering across all 45 venues
# ---------------------------------------------------------------------------
func _test_regional_calendars_and_45_venues() -> void:
	var grouped := RomanUniverse.all_venues_by_region()
	var total := 0
	for region in HistoricalData.REGIONS:
		var ids: Array = grouped.get(region, [])
		total += ids.size()
		var org := RomanUniverse.organizer_for(region, 100, 0)
		_check(not org.is_empty(), "region %s has an era-appropriate organizer (%s)" % [region, org])
	_check(total == 45, "all 45 amphitheatres are organized across the 7 regions (got %d)" % total)

	# Pompeii: active 73 BC & AD 55, banned AD 59-69, active AD 70-79, buried AD 80+.
	_check(RomanUniverse.is_venue_active("pompeii", -73), "Pompeii active in 73 BC")
	_check(RomanUniverse.is_venue_active("pompeii", 55), "Pompeii active in AD 55")
	_check(not RomanUniverse.is_venue_active("pompeii", 59) and RomanUniverse.venue_status("pompeii", 59)["status"] == "banned",
		"Pompeii banned in AD 59 (10-year Senate ban)")
	_check(not RomanUniverse.is_venue_active("pompeii", 65), "Pompeii still banned in AD 65")
	_check(not RomanUniverse.is_venue_active("pompeii", 69), "Pompeii still banned in AD 69")
	_check(RomanUniverse.is_venue_active("pompeii", 70), "Pompeii reopens in AD 70")
	_check(RomanUniverse.is_venue_active("pompeii", 79), "Pompeii active in AD 79 before eruption")
	_check(not RomanUniverse.is_venue_active("pompeii", 80) and RomanUniverse.venue_status("pompeii", 80)["status"] == "destroyed",
		"Pompeii closed forever after AD 79 Vesuvius eruption")

	# Pompeii excluded from active_munera_for_quarter during ban & after Vesuvius.
	var m_ban := RomanUniverse.active_munera_for_quarter(62, 1)
	var pompeii_in_ban := false
	for m in m_ban:
		if str(m["arena_id"]) == "pompeii":
			pompeii_in_ban = true
	_check(not pompeii_in_ban, "Pompeii excluded from AD 62 Q1 regional munera during Senate ban")

	var m_80_q1 := RomanUniverse.active_munera_for_quarter(80, 1)
	var pompeii_in_80 := false
	var colosseum_in_80_q1 := false
	for m in m_80_q1:
		if str(m["arena_id"]) == "pompeii":
			pompeii_in_80 = true
		if str(m["arena_id"]) == "colosseum":
			colosseum_in_80_q1 = true
	_check(not pompeii_in_80, "Pompeii excluded from AD 80 Q1 munera after Vesuvius")
	_check(colosseum_in_80_q1, "Colosseum active in AD 80 Q1 (March Quinquatrus peak)")

	# Augustus's Roman calendar: Colosseum runs Q1 & Q4, not Q2/Q3; unbuilt in AD 79.
	_check(not RomanUniverse.is_venue_active("colosseum", 79), "Colosseum not yet open in AD 79")
	var m_80_q3 := RomanUniverse.active_munera_for_quarter(80, 3)
	var colosseum_in_q3 := false
	for m in m_80_q3:
		if str(m["arena_id"]) == "colosseum":
			colosseum_in_q3 = true
	_check(not colosseum_in_q3, "Colosseum avoids Q3 summer heat per Augustus's March/December calendar")

	var m_80_q4 := RomanUniverse.active_munera_for_quarter(80, 4)
	var colosseum_in_q4 := false
	for m in m_80_q4:
		if str(m["arena_id"]) == "colosseum":
			colosseum_in_q4 = true
	_check(colosseum_in_q4, "Colosseum active in AD 80 Q4 (December Saturnalia peak)")

	# El Djem: unbuilt in AD 80, active in AD 230.
	_check(not RomanUniverse.is_venue_active("el_djem", 80), "El Djem not yet built in AD 80")
	_check(RomanUniverse.is_venue_active("el_djem", 230), "El Djem active in AD 230")


# ---------------------------------------------------------------------------
# 2. All 12 landmark historical events & figures fire cleanly once
# ---------------------------------------------------------------------------
func _test_historical_events_and_no_duplicates() -> void:
	var events := RomanUniverse.all_historical_events()
	_check(events.size() == 12, "all 12 landmark historical events encoded (got %d)" % events.size())
	var expected_years := [-264, -73, -42, -22, 59, 65, 79, 80, 107, 177, 185, 404]
	var seen: Array = []
	for y in expected_years:
		var fired := RomanUniverse.check_historical_events(y, 4, seen)
		_check(fired.size() == 1, "historical event fires at year %d (%s)" % [y, str(fired[0]["title"]) if not fired.is_empty() else "NONE"])
		if not fired.is_empty():
			seen.append(str(fired[0]["id"]))
		# Re-checking same year/quarter must not duplicate.
		var dup := RomanUniverse.check_historical_events(y, 4, seen)
		_check(dup.is_empty(), "historical event at year %d does not duplicate once seen" % y)


# ---------------------------------------------------------------------------
# 3. Quarterly AI ecosystem tick & living market recruiting
# ---------------------------------------------------------------------------
func _test_ai_ecosystem_and_market_recruiting() -> void:
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 707, "spartacus_73bc")
	c.denarii = 400
	_check(c.market_gladiators().size() >= 6, "initial living AI gladiator pool populated (%d)" % c.market_gladiators().size())
	_check(c.rival_ludi().size() == 4, "4 rival ludi initialized")

	# Advance 5 quarters and confirm Chronicle dispatches + AI bouts + Spartacus 73 BC Q2 event.
	for _i in 5:
		c.advance_quarter()
	var chron := c.world_chronicle()
	_check(chron.size() >= 3 and chron.size() <= RomanUniverse.MAX_CHRONICLE_ENTRIES,
		"World Chronicle records dispatches and stays capped <= %d (got %d)" % [RomanUniverse.MAX_CHRONICLE_ENTRIES, chron.size()])
	_check(c.seen_historical_events.has("spartacus_73bc"), "advancing through 73 BC Q2 triggers Spartacus uprising event")

	# Recruit a named AI gladiator from the living market as Lanista.
	var market_before := c.market_gladiators()
	var target: Dictionary = market_before[0]
	var target_id := int(target["id"])
	var target_name := str(target["name"])
	var target_cost := int(target["cost"])
	var denarii_before := c.denarii
	var roster_before := c.living_roster_count()
	var rec := c.recruit_market_gladiator(target_id)
	_check(bool(rec["ok"]), "Lanista can recruit named AI gladiator %s from living market" % target_name)
	_check(c.denarii == denarii_before - target_cost, "recruiting deducts fair tier-based cost (%dd)" % target_cost)
	_check(c.living_roster_count() == roster_before + 1, "recruited AI gladiator joins Lanista roster")
	var found_on_roster := false
	for rf in c.roster:
		if str(rf.get("name", "")) == target_name:
			found_on_roster = true
	_check(found_on_roster, "recruited AI fighter keeps their name (%s) on the roster" % target_name)
	var still_in_market := false
	for mf in c.market_gladiators():
		if int(mf.get("id", -1)) == target_id:
			still_in_market = true
	_check(not still_in_market, "recruited AI fighter is removed from the living market")

	# Slave career cannot recruit from market.
	var cs := CareerState.new()
	cs.legacy_path = TEST_LEGACY
	cs.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 708)
	cs.denarii = 500
	var slave_rec := cs.recruit_market_gladiator(int(cs.market_gladiators()[0]["id"]))
	_check(not bool(slave_rec["ok"]), "Slave gladiator cannot recruit from market")


# ---------------------------------------------------------------------------
# 4. Save/load round-trip & backward compatibility with older saves
# ---------------------------------------------------------------------------
func _test_save_load_and_backward_compat() -> void:
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(CareerState.Role.EDITOR, Fighter.GladiatorClass.MURMILLO, 808, "colosseum_80ad")
	for _i in 4:
		c.advance_quarter()
	_check(c.save_to_disk(TEST_SAVE), "Sprint 7 career saves cleanly to disk")

	var loaded := CareerState.new()
	loaded.legacy_path = TEST_LEGACY
	_check(loaded.load_from_disk(TEST_SAVE), "Sprint 7 career loads cleanly from disk")
	_check(loaded.year == c.year and loaded.quarter == c.quarter, "year & quarter preserved on reload")
	_check(loaded.fighter_age == c.fighter_age, "fighter_age preserved on reload (%d)" % loaded.fighter_age)
	_check(loaded.starting_era_id == "colosseum_80ad", "starting_era_id preserved on reload")
	_check(loaded.seen_historical_events.has("colosseum_80ad"), "seen_historical_events preserved on reload")
	_check(loaded.market_gladiators().size() > 0 and loaded.world_chronicle().size() > 0, "world_state preserved on reload")

	# Simulate an older save missing all Sprint 7 keys.
	var cfg := ConfigFile.new()
	cfg.set_value("career", "active", true)
	cfg.set_value("career", "role", CareerState.Role.SLAVE)
	cfg.set_value("career", "player_kind", Fighter.GladiatorClass.MURMILLO)
	cfg.set_value("career", "year", -73)
	cfg.set_value("career", "quarter", 1)
	cfg.save(TEST_OLD_SAVE)

	var old_loaded := CareerState.new()
	old_loaded.legacy_path = TEST_LEGACY
	_check(old_loaded.load_from_disk(TEST_OLD_SAVE), "older save without Sprint 7 keys loads cleanly")
	_check(old_loaded.fighter_age == RomanUniverse.DEFAULT_FIGHTER_AGE,
		"older save defaults fighter_age to 20 (got %d)" % old_loaded.fighter_age)
	_check(old_loaded.market_gladiators().size() >= 6, "older save lazily initializes living world_state")


# ---------------------------------------------------------------------------
# 5. Fighter aging across 4+ quarters & veteran age >= 35 modifiers
# ---------------------------------------------------------------------------
func _test_fighter_aging_and_veteran_modifiers() -> void:
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 909)
	_check(c.fighter_age == 20, "new career starts at age 20 (ASSUMED)")
	var base_mods := c.player_modifiers()
	var m20 := RomanUniverse.aging_modifiers(20)
	var m34 := RomanUniverse.aging_modifiers(34)
	_check(absf(float(m20["skill_delta"])) < 0.0001 and absf(float(m20["endurance_delta"])) < 0.0001,
		"age 20 has zero aging modifiers (baseline untouched)")
	_check(absf(float(m34["skill_delta"])) < 0.0001 and absf(float(m34["endurance_delta"])) < 0.0001,
		"age 34 still has zero aging modifiers")

	# Advance 4 quarters -> age 21; advance 4 more -> age 22.
	for _i in 4:
		c.advance_quarter()
	_check(c.fighter_age == 21, "fighter ages +1 year after 4 quarters (got %d)" % c.fighter_age)
	for _i in 4:
		c.advance_quarter()
	_check(c.fighter_age == 22, "fighter ages +2 years after 8 quarters (got %d)" % c.fighter_age)

	# Veteran age >= 35: +skill bonus, gradual endurance taper; age >= 42: retirement nudge.
	c.fighter_age = 36
	var vet_mods := c.player_modifiers()
	_check(float(vet_mods["skill_delta"]) > float(base_mods["skill_delta"]),
		"veteran age 36 grants +skill bonus over age 20 baseline")
	_check(float(vet_mods["endurance_delta"]) < float(base_mods["endurance_delta"]),
		"veteran age 36 applies gradual endurance taper")
	_check(not bool(RomanUniverse.aging_modifiers(36)["retire_nudge"]), "age 36 does not yet nudge retirement")
	_check(bool(RomanUniverse.aging_modifiers(42)["retire_nudge"]), "age 42 triggers retirement nudge")


# ---------------------------------------------------------------------------
# 6. Selectable New Career eras & lazy World overlay UI (fits 1280x720)
# ---------------------------------------------------------------------------
func _test_new_career_eras_and_world_ui() -> void:
	var menu = _main.menu
	var ludus: LudusScreen = menu.get_ludus_screen()

	# Verify zero ScrollContainers added at startup & World overlay is lazy.
	_check(not ludus.is_world_visible(), "World overlay is hidden/unbuilt at startup")
	var startup_scrolls := ludus.find_children("*", "ScrollContainer", true, false).size()
	_check(startup_scrolls == 0, "LudusScreen still has zero startup ScrollContainers (got %d)" % startup_scrolls)

	# Open New Career, check Era picker and 1280x720 fit.
	menu.show_new_career()
	await _wait(2)
	var era_btns: Dictionary = menu.get_era_buttons()
	_check(era_btns["value"] != null and (era_btns["value"] as Button).text.contains("AD 80"),
		"New Career defaults to AD 80 — Colosseum era")
	menu.cycle_era(1)
	await _wait(1)
	_check(menu.get_selected_era_id() == "decree_177ad", "cycling era moves to AD 177 — Price Decree")
	menu.select_era("colosseum_80ad")
	await _wait(1)
	_check((era_btns["value"] as Button).text.contains("AD 80"), "selecting Colosseum era updates Era button")

	# Start career in AD 80 — Colosseum and verify year == 80.
	menu.get_start_career_button().pressed.emit()
	await _wait(3)
	_check(_main.career.year == 80 and _main.career.starting_era_id == "colosseum_80ad",
		"New Career with AD 80 era starts career in AD 80 (got %d)" % _main.career.year)

	# Open World overlay via World button and check contents + 1280x720 fit.
	var w_btn: Button = ludus.get_world_button()
	_check(w_btn != null and w_btn.text == "World", "Ludus top bar has 'World' button")
	w_btn.pressed.emit()
	await _wait(2)
	_check(ludus.is_world_visible(), "clicking World opens World Chronicle & Market overlay")
	var texts := ludus.get_world_texts()
	_check(str(texts["title"]).contains("AD 80") and str(texts["title"]).contains("Age 20"),
		"World overlay header shows active Era, Year, and Fighter Age")
	_check(str(texts["munera"]).contains("Colosseum"), "World overlay lists Colosseum in AD 80 Q1 munera")
	_check(not str(texts["chronicle"]).is_empty(), "World overlay displays World Chronicle entries")

	var rect := ludus.world_overlay_rect()
	var fits := rect.position.x >= -1.0 and rect.position.y >= -1.0 		and rect.position.x + rect.size.x <= 1281.0 and rect.position.y + rect.size.y <= 721.0
	_check(fits, "World overlay fits cleanly inside 1280x720 (rect=%s)" % str(rect))

	ludus.get_world_close_button().pressed.emit()
	await _wait(1)
	_check(not ludus.is_world_visible(), "World overlay closes cleanly on Back")

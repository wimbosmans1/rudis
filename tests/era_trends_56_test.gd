extends SceneTree
## Job 56: historical era trends, amphitheatre upgrades, dispatches and UI.

const ET = preload("res://scripts/era_trends.gd")
const TEST_SAVE := "user://test_era56_save.cfg"
const TEST_LEGACY := "user://test_era56_legacy.cfg"

var _passed := 0
var _failed := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS  " + msg)
	else:
		_failed += 1
		print("FAIL  " + msg)

func _initialize() -> void:
	call_deferred("_run")

func _new_period() -> Dictionary:
	return {"bouts": 0, "deaths": 0, "natural": 0, "plague": 0, "fighter_quarters": 0, "tax": 0, "sine": 0}

func _structures(w: Dictionary) -> Dictionary:
	var out := {"timber": 0, "stone": 0, "monumental": 0}
	for aid in w["amphitheatres"]:
		var st := str(w["amphitheatres"][aid].get("structure", ""))
		out[st] = int(out.get(st, 0)) + 1
	return out

func _free_pct(t: Dictionary) -> float:
	return 100.0 * float(t["free_gladiators"]) / float(maxi(1, int(t["fighters"])))

func _negative(w: Dictionary) -> int:
	var n := 0
	for aid in w["amphitheatres"]:
		var v: Dictionary = w["amphitheatres"][aid]
		for p in v["politicians"]:
			if int(p["treasury"]) < 0:
				n += 1
		for l in v["ludi"]:
			if int(l["treasury"]) < 0:
				n += 1
			for f in l["fighters"]:
				if int(f.get("peculium", 0)) < 0:
					n += 1
	return n

func _rate(p: Dictionary) -> float:
	return 100.0 * float(p["deaths"]) / float(maxi(1, int(p["bouts"])))

func _run() -> void:
	var original_latin := Terminology.use_latin()
	_test_long_simulation()
	_test_late_empire_and_compatibility()
	_test_determinism()
	await _test_ui()
	if Terminology.use_latin() != original_latin:
		Terminology.set_use_latin(original_latin)
	for p in [TEST_SAVE, TEST_LEGACY]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	print("ERA TRENDS (JOB 56) SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_long_simulation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8080
	var w := RomanUniverse.create_initial_world(80, 1, rng)
	var seen: Array = []
	_check(str(w["era_state"]["current_emperor"]) == "Titus", "AD 80 starts under Titus")
	_check(is_zero_approx(float(w["era_state"]["crowd_bloodlust_mod"])), "AD 80 crowd bloodlust starts at zero")
	_check(str(w["amphitheatres"]["colosseum"]["structure"]) == "monumental" and str(w["amphitheatres"]["capua"]["structure"]) == "stone",
		"AD 80 Rome is monumental and Capua is stone")
	var initial_structures := _structures(w)
	_check(int(initial_structures["timber"]) > 0, "AD 80 has timber provincial venues (%s)" % str(initial_structures))

	var year := 80
	var quarter := 1
	var elapsed := 0
	var cumulative := _new_period()
	var early := _new_period()
	var third := _new_period()
	var plague := _new_period()
	var pre_plague := _new_period()
	var events := {}
	var duplicates := 0
	var bad_text := 0
	var bad_recent := 0
	var max_log := 0
	var neg := 0
	var free_100 := 0.0
	var free_108 := 0.0
	var free_160 := 0.0
	var tax_state := false
	var tax_total := 0
	var cap_state := false
	var fee_before := 0.0
	var fee_after := 0.0
	var inflation_before := 0.0
	var plague_state := false
	var fire_state := false
	var reopened := false
	var emperors := {}
	var war_price := 1.0
	var peace_price := 1.0
	var early_upgrades := 0
	var categories := ["imperial", "war", "economy", "construction", "calamity", "culture"]
	var bad_category := 0

	for q in range(1, 681):
		quarter += 1
		if quarter > 4:
			quarter = 1
			year += 1
		var before := 0
		for aid in w["amphitheatres"]:
			for l in w["amphitheatres"][aid]["ludi"]:
				before += (l["fighters"] as Array).size()
		var t0 := Time.get_ticks_usec()
		var tick := RomanUniverse.tick_world(w, year, quarter, seen, rng)
		elapsed += Time.get_ticks_usec() - t0
		var e: Dictionary = tick["economy"]
		var s: Dictionary = w["era_state"]
		var periods: Array = [cumulative]
		if q <= 40:
			periods.append(early)
		if year >= 200 and q <= 680:
			periods.append(third)
		if year >= 165 and year <= 172:
			periods.append(plague)
		if year >= 157 and year <= 164:
			periods.append(pre_plague)
		for p in periods:
			p["bouts"] += int(e["bouts_fought"])
			p["deaths"] += int(e["arena_deaths"])
			p["natural"] += int(e["fighter_natural_deaths"])
			p["plague"] += int(e.get("plague_deaths", 0))
			p["fighter_quarters"] += before
			p["tax"] += int(e.get("lanista_tax", 0))
			p["sine"] += int(e.get("sine_missione_bouts", 0))

		if (w["recent_events"] as Array).size() > 3:
			bad_recent += 1
		for ev in w["chronicle_log"]:
			if int(ev["year"]) == year and int(ev["quarter"]) == quarter and not events.has(str(ev["id"])):
				events[str(ev["id"])] = ev.duplicate()
				for field in ["title_en", "title_la", "body_en", "body_la", "effect_en", "effect_la"]:
					if str(ev.get(field, "")).strip_edges().is_empty():
						bad_text += 1
				for field in ["id", "year", "quarter", "category", "amphitheatre_id", "important"]:
					if not ev.has(field):
						bad_text += 1
				if not categories.has(str(ev["category"])):
					bad_category += 1
				if str(ev["category"]) == "construction" and year < 90:
					early_upgrades += 1
		var ids := {}
		for ev in w["recent_events"]:
			if int(ev["year"]) != year or int(ev["quarter"]) != quarter:
				bad_recent += 1
			if ids.has(str(ev["id"])):
				duplicates += 1
			ids[str(ev["id"])] = true
		max_log = maxi(max_log, (w["chronicle_log"] as Array).size())
		neg += _negative(w)

		if quarter == 1 and year in [81, 96, 97, 98, 117, 118, 138, 139, 161, 180, 181, 193, 194]:
			emperors[year] = str(s["current_emperor"])
		if year == 100 and quarter == 4:
			free_100 = _free_pct(RomanUniverse.world_population_totals(w))
		if year == 101 and quarter == 2:
			war_price = float(s["slave_price_mult"])
		if year == 108 and quarter == 2:
			free_108 = _free_pct(RomanUniverse.world_population_totals(w))
		if year == 160 and quarter == 4:
			free_160 = _free_pct(RomanUniverse.world_population_totals(w))
			peace_price = float(s["slave_price_mult"])
		if year == 165 and quarter == 2:
			plague_state = float(s["plague_severity"]) > 0.0
		if year == 176 and quarter == 4:
			fee_before = float(e["mean_appearance_fee"])
			inflation_before = float(s["fee_inflation"])
		if year == 177 and quarter == 1:
			tax_state = is_equal_approx(float(s["lanista_tax_rate"]), ET.LANISTA_TAX)
		if year == 177:
			tax_total += int(e.get("lanista_tax", 0))
		if year == 177 and quarter == 3:
			cap_state = bool(s["price_cap_active"])
			fee_after = float(e["mean_appearance_fee"])
		if year == 217 and quarter == 3:
			fire_state = str((s["arena_disruption"] as Dictionary).get("amphitheatre_id", "")) == "colosseum"
		if year == 223 and quarter == 1:
			reopened = (s["arena_disruption"] as Dictionary).is_empty()

		if q in [40, 160, 400, 680]:
			var t := RomanUniverse.world_population_totals(w)
			var st := _structures(w)
			print("ERA_BENCH AD80-%d quarters=%d runtime_ms=%.1f fighters=%d ludi=%d slave=%.1f%% free=%.1f%% death/bout=%.2f%% bouts/fighter/year=%.2f money=%d timber=%d stone=%d monumental=%d skill=%.1f str=%.1f end=%.1f brv=%.1f" % [
				80 + int(q / 4), q, float(elapsed) / 1000.0, int(t["fighters"]), int(t["ludi"]),
				100.0 - _free_pct(t), _free_pct(t), _rate(cumulative),
				8.0 * float(cumulative["bouts"]) / float(maxi(1, int(cumulative["fighter_quarters"]))),
				int(t["total_denarii_held"]), int(st["timber"]), int(st["stone"]), int(st["monumental"]),
				float(t["mean_skill"]), float(t["mean_strength"]), float(t["mean_endurance"]), float(t["mean_bravery"])])
			_check(float(elapsed) / 1000.0 / float(q) < 100.0, "%d quarters run quickly (%.1f ms total)" % [q, float(elapsed) / 1000.0])
			if q == 40:
				_check(int(t["fighters"]) >= 1300 and int(t["fighters"]) <= 1550, "AD 80-90 population remains steady")
				_check(_rate(early) >= 18.0 and _rate(early) <= 25.0, "AD 80-90 death rate remains historical (%.2f%%)" % _rate(early))
				_check(_free_pct(t) >= 23.0 and _free_pct(t) <= 32.0, "AD 80-90 free share remains steady (%.1f%%)" % _free_pct(t))

	var expected := {
		"era_colosseum_80": 80, "era_domitian_81": 81, "era_nerva_96": 96, "era_trajan_98": 98,
		"era_dacian_101": 101, "era_dacian_105": 105, "era_triumph_107": 107,
		"era_hadrian_117": 117, "era_hadrian_sale": 119, "era_antoninus_138": 138,
		"era_plague_165": 165, "era_marcomannic_166": 166, "era_tax_177": 177,
		"era_price_cap_177": 177, "era_commodus_180": 180, "era_commodus_185": 185,
		"era_women_ban_200": 200, "era_fire_217": 217, "era_reopen_223": 223,
	}
	for id in expected:
		var got := int((events[id] as Dictionary)["year"]) if events.has(id) else -1
		_check(got == int(expected[id]), "%s fires in AD %d (got %d)" % [id, int(expected[id]), got])

	_check(str(emperors.get(97, "")) == "Nerva" and str(emperors.get(98, "")) == "Trajan" and str(emperors.get(118, "")) == "Hadrian" and str(emperors.get(181, "")) == "Commodus",
		"emperor changes at historical successions (%s)" % str(emperors))
	_check(early_upgrades > 0, "early regional stone dedications occur before AD 90 (%d)" % early_upgrades)
	_check(bad_text == 0 and bad_category == 0, "all dispatches have complete English and Latin text and valid categories")
	_check(bad_recent == 0 and duplicates == 0, "recent_events contains only the latest quarter, at most three unique events")
	_check(max_log == ET.MAX_LOG, "chronicle log is capped at %d entries (max %d)" % [ET.MAX_LOG, max_log])
	_check(neg == 0, "zero negative treasuries throughout 680 quarters (got %d)" % neg)

	print("ERA_TRENDS early_death=%.2f%% third_century_death=%.2f%% third_sine=%d free AD100=%.1f%% AD108=%.1f%% AD160=%.1f%% AD250=%.1f%%" % [
		_rate(early), _rate(third), int(third["sine"]), free_100, free_108, free_160, _free_pct(RomanUniverse.world_population_totals(w))])
	print("ERA_ECONOMY inflation_176=%.3f fee_176=%.2f fee_177_cap=%.2f tax_177=%d war_slave_price=%.2f peace_slave_price=%.2f" % [
		inflation_before, fee_before, fee_after, tax_total, war_price, peace_price])
	print("ERA_PLAGUE natural_157_164=%d natural_165_172=%d plague_deaths_165_172=%d diverted_munera=%d" % [
		int(pre_plague["natural"]), int(plague["natural"]), int(plague["plague"]), int(w["era_state"]["diverted_munera"])])

	_check(_rate(third) >= 30.0 and _rate(third) <= 52.0 and _rate(third) > _rate(early) + 10.0,
		"fatality rises from %.2f%% to %.2f%% of bouts by the third century" % [_rate(early), _rate(third)])
	_check(int(third["sine"]) > 0 and int(early["sine"]) == 0, "sine missione bouts appear only in later eras")
	_check(free_108 < free_100 - 3.0, "free share dips during Dacian captive floods (%.1f%% -> %.1f%%)" % [free_100, free_108])
	_check(free_160 > free_108 + 5.0 and free_160 > free_100, "free auctorati rise during the Pax Romana (%.1f%% in AD 160)" % free_160)
	_check(war_price < 1.0 and peace_price > 1.0, "slave prices fall in war and rise in peace")
	var final_st := _structures(w)
	_check(int(final_st["timber"]) < int(initial_structures["timber"]), "provincial timber amphitheatres upgrade to stone")
	var arles: Dictionary = w["amphitheatres"]["arles"]
	_check(int(arles["capacity_num"]) > int(arles["base_capacity_num"]), "upgraded Arles gains seating capacity")
	_check(inflation_before > 0.1, "organic fee inflation builds before AD 177")
	_check(tax_state and tax_total > 0, "AD 177 lanista tax takes effect (%d denarii collected)" % tax_total)
	_check(cap_state and fee_after < fee_before, "AD 177 price cap lowers appearance fees (%.2f -> %.2f)" % [fee_before, fee_after])
	_check(plague_state and int(plague["plague"]) > 0 and int(plague["natural"]) > int(pre_plague["natural"]),
		"Antonine plague raises mortality")
	_check(fire_state and reopened and int(w["era_state"]["diverted_munera"]) > 0,
		"AD 217 fire diverts Rome's games until the AD 223 reopening")
	_check(not bool(w["era_state"]["female_gladiators_allowed"]), "women's arena bouts end after AD 200")

	var inflated := ET.defaults()
	inflated["fee_inflation"] = 0.3
	var venue := {"ludi": [{"reputation": 90}], "structure": "stone", "upgraded_year": 0}
	var high := ET.bout_fees(inflated, venue, 20, 10)
	inflated["price_cap_active"] = true
	var capped := ET.bout_fees(inflated, venue, 20, 10)
	_check(int(high[0]) > 20 and int(capped[0]) == ET.price_cap(20), "fee calculation applies inflation and then the cap")
	inflated["lanista_tax_rate"] = ET.LANISTA_TAX
	_check(ET.lanista_tax(inflated, 20) == 3, "profit tax calculation takes 30%% of assessed profit")


func _advance_to(w: Dictionary, rng: RandomNumberGenerator, seen: Array, target_year: int, target_quarter: int, found: Dictionary) -> void:
	var s: Dictionary = w["era_state"]
	var year := int(s["year"])
	var quarter := int(s["quarter"])
	while ET.stamp(year, quarter) < ET.stamp(target_year, target_quarter):
		quarter += 1
		if quarter > 4:
			quarter = 1
			year += 1
		RomanUniverse.tick_world(w, year, quarter, seen, rng)
		for ev in w["chronicle_log"]:
			if int(ev["year"]) == year and int(ev["quarter"]) == quarter:
				found[str(ev["id"])] = int(ev["year"])


func _test_late_empire_and_compatibility() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 325
	var found := {}
	var seen: Array = []

	var w := RomanUniverse.create_initial_world(325, 3, rng)
	_check(int(w["era_state"]["late_empire_ban_stage"]) == 0, "no late-Empire ban before Constantine's AD 325 edict")
	_advance_to(w, rng, seen, 327, 4, found)
	_check(int(found.get("era_constantine_325", 0)) == 325 and int(w["era_state"]["late_empire_ban_stage"]) == 1,
		"AD 325 Constantine's restriction fires")
	var ludi_325 := int(RomanUniverse.world_population_totals(w)["ludi"])
	_check(ludi_325 < 106, "AD 325 restriction reduces the number of schools (%d)" % ludi_325)

	var w367 := RomanUniverse.create_initial_world(367, 1, rng)
	_check(int(w367["era_state"]["late_empire_ban_stage"]) == 2, "starting in AD 367 applies Valentinian's restriction")
	var initial367 := false
	for ev in w367["recent_events"]:
		if str(ev["id"]) == "era_valentinian_367":
			initial367 = true
	_check(initial367, "AD 367 Valentinian dispatch fires on the starting quarter")

	var w399 := RomanUniverse.create_initial_world(398, 4, rng)
	_advance_to(w399, rng, seen, 399, 2, found)
	_check(int(found.get("era_honorius_399", 0)) == 399 and int(w399["era_state"]["late_empire_ban_stage"]) == 3,
		"AD 399 Honorius restricts gladiator schools")
	var w404 := RomanUniverse.create_initial_world(403, 4, rng)
	_advance_to(w404, rng, seen, 405, 1, found)
	_check(int(found.get("era_telemachus_404", 0)) == 404, "AD 404 Telemachus and Honorius dispatch fires")
	_check(str(w404["era_state"]["current_emperor"]) == "Honorius", "AD 404 emperor is Honorius")
	_check(_negative(w404) == 0 and _negative(w399) == 0 and _negative(w) == 0, "late-Empire treasuries remain non-negative")

	# Save/load and legacy backfill through the career.
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 5656)
	c.advance_quarter()
	_check(c.save_to_disk(TEST_SAVE), "era career saves")
	var loaded := CareerState.new()
	loaded.legacy_path = TEST_LEGACY
	_check(loaded.load_from_disk(TEST_SAVE), "era career loads")
	_check(str(loaded.world_state["era_state"]["current_emperor"]) == "Titus" and (loaded.world_state["chronicle_log"] as Array).size() == (c.world_state["chronicle_log"] as Array).size(),
		"era state and chronicle survive save/load")

	var cfg := ConfigFile.new()
	cfg.load(TEST_SAVE)
	var old: Dictionary = cfg.get_value("career", "world_state", {})
	old.erase("era_state")
	old.erase("recent_events")
	old.erase("chronicle_log")
	for aid in old["amphitheatres"]:
		old["amphitheatres"][aid].erase("structure")
		old["amphitheatres"][aid].erase("tier")
	cfg.set_value("career", "world_state", old)
	cfg.save(TEST_SAVE)
	var legacy := CareerState.new()
	legacy.legacy_path = TEST_LEGACY
	_check(legacy.load_from_disk(TEST_SAVE), "legacy career without era data loads")
	_check(legacy.world_state.has("era_state") and legacy.world_state.has("recent_events") and legacy.world_state.has("chronicle_log"),
		"legacy save backfills era state and event logs")
	_check(legacy.world_amphitheatre("colosseum").has("structure"), "legacy save backfills amphitheatre structures")
	legacy.advance_quarter()
	var inaugurals := 0
	for ev in legacy.world_state["chronicle_log"]:
		if str(ev["id"]) == "era_colosseum_80":
			inaugurals += 1
	_check(inaugurals == 0, "legacy save does not replay a past inauguration")

	var later := RomanUniverse.create_initial_world(180, 1, rng)
	later.erase("era_state")
	later.erase("recent_events")
	later.erase("chronicle_log")
	ET.ensure(later, 180, 1, false)
	_check(bool(later["era_state"]["price_cap_active"]) and str(later["era_state"]["current_emperor"]) == "Commodus",
		"legacy AD 180 save reconstructs the active price cap and emperor")


func _test_determinism() -> void:
	var results: Array = []
	for i in 2:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1234
		var w := RomanUniverse.create_initial_world(80, 1, rng)
		var seen: Array = []
		var found := {}
		_advance_to(w, rng, seen, 83, 4, found)
		results.append(var_to_bytes([w["era_state"], w["chronicle_log"], RomanUniverse.world_population_totals(w)]))
	_check(results[0] == results[1], "same seed produces identical era states and dispatches")


func _test_ui() -> void:
	var m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 7070)
	c.advance_quarter()
	m.career = c
	m.in_career_mode = true
	Terminology.set_use_latin(false)
	m.menu.show_ludus(c)
	m.refresh_era_dispatch()
	await process_frame
	var l: LudusScreen = m.menu.get_ludus_screen()
	var banner := l.get_era_dispatch()
	_check(banner != null and banner.visible, "hub shows a dispatch banner after an important event")
	if banner != null:
		_check(l._era_dispatch_title.text.contains("IMPERIAL HERALD") and l._era_dispatch_title.text.contains("Titus Opens the Colosseum"),
			"dispatch banner displays plain English")
		_check(not l._era_dispatch_body.text.is_empty() and l._era_dispatch_effect.text.begins_with("Effect:"),
			"dispatch banner shows narrative and gameplay effect")
		Terminology.set_use_latin(true)
		await process_frame
		_check(l._era_dispatch_title.text.contains("ACTA DIURNA") and l._era_dispatch_body.text.contains("munera"),
			"dispatch banner switches to Latin terminology")
		var rect := banner.get_global_rect()
		_check(rect.position.x >= 0 and rect.end.x <= 1280 and rect.position.y >= 0 and rect.end.y <= 720,
			"dispatch banner fits the 1280x720 screen (%s)" % str(rect))

	l.open_world(c)
	await process_frame
	_check(l._wld_era_label.text.contains("Titus") and l._wld_era_label.text.contains("AD 80"),
		"World Directory shows emperor and date")
	l.set_world_chronicle_tab(true)
	await process_frame
	_check(l._wld_era_scroll.visible and not l._wld_cols.visible, "Chronicle tab opens in the World Directory")
	var has_touch := false
	for ch in l._wld_era_scroll.get_children():
		if ch is TouchScroll:
			has_touch = true
	_check(has_touch, "Chronicle uses TouchScroll")
	var chronicle_text := ""
	for ch in l._wld_era_list.get_children():
		if ch is PanelContainer and ch.get_child_count() > 0:
			chronicle_text += str((ch.get_child(0) as Label).text) + "\n"
	_check(chronicle_text.contains("Titus Opens the Colosseum"), "Chronicle lists the Colosseum inauguration")
	Terminology.set_use_latin(false)
	await process_frame
	var english_text := ""
	for ch in l._wld_era_list.get_children():
		if ch is PanelContainer and ch.get_child_count() > 0:
			english_text += str((ch.get_child(0) as Label).text) + "\n"
	_check(english_text.contains("hundred days of games"), "Chronicle switches to plain English")
	await process_frame
	var wr := l.world_overlay_rect()
	_check(wr.position.y >= 0 and wr.end.y <= 720, "World Directory fits the screen (%s)" % str(wr))
	l.set_world_chronicle_tab(false)
	_check(l._wld_cols.visible and not l._wld_era_scroll.visible, "Chronicle tab returns to the directory")
	l.close_world()

	# Avoid writing the player's default career save during the dismissal test.
	c.active = false
	l.dismiss_era_dispatch()
	c.active = true
	_check(banner != null and not banner.visible, "dispatch banner can be dismissed")
	l.refresh(c)
	_check(banner != null and not banner.visible, "dismissed dispatch stays hidden after refresh")
	c.advance_quarter()
	l.refresh(c)
	_check(banner != null and not banner.visible, "quiet quarter shows no dispatch banner")
	Terminology.set_use_latin(false)
	m.queue_free()
	await process_frame

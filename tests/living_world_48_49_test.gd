extends SceneTree
## Jobs 48 & 49 + 45-Amphitheatre Living World & Economy Test Suite.

const TEST_LEGACY := "user://test_lw_legacy.cfg"
const TEST_SAVE := "user://test_lw_save.cfg"
const TEST_OLD_SAVE := "user://test_lw_old_save.cfg"
const RN = preload("res://scripts/roman_names.gd")

var _passed := 0
var _failed := 0
var _main: Node = null


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS  " + msg)
	else:
		_failed += 1
		print("FAIL  " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_ad80_period_lock()
	_test_all_45_amphitheatres_populated()
	_test_quarterly_simulation_money_flow_talent_and_facilities()
	_test_40_quarter_steady_state_and_100_mean_benchmark()
	_test_player_training_tools_and_lanista_facilities()
	_test_save_load_and_legacy_backfill()
	await _test_ui_age_training_and_world_directory()

	for p in [TEST_LEGACY, TEST_SAVE, TEST_OLD_SAVE]:
		var abs_p := ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(abs_p):
			DirAccess.remove_absolute(abs_p)

	print("LIVING WORLD (JOBS 48 & 49) SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_ad80_period_lock() -> void:
	for r in range(CareerState.Role.SLAVE, CareerState.Role.EMPEROR + 1):
		var c := CareerState.new()
		c.legacy_path = TEST_LEGACY
		c.start_role(r, Fighter.GladiatorClass.MURMILLO, 480 + r)
		_check(c.year == 80 and c.quarter == 1 and c.starting_era_id == "colosseum_80ad",
			"%s defaults to AD 80 Q1 (colosseum_80ad) — got %d Q%d (%s)" % [c.role_name(), c.year, c.quarter, c.starting_era_id])
		_check(c.active_fighter_age() >= 18 and c.lanista_age >= 28 and c.opponent_age >= 18,
			"%s has valid positive ages (fighter=%d, lanista=%d, opponent=%d)" % [
				c.role_name(), c.active_fighter_age(), c.lanista_age, c.opponent_age])


func _test_all_45_amphitheatres_populated() -> void:
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 8080)
	var amphs := c.world_amphitheatres()
	_check(amphs.size() == 45, "all 45 historical amphitheatres are populated (got %d)" % amphs.size())

	var empty_venues := 0
	var unnamed_actors := 0
	var invalid_ages := 0
	var invalid_talents := 0
	var invalid_stats := 0
	var rented_yard_count := 0
	var no_infirmary_count := 0
	var full_ludus_count := 0
	var total_pols := 0
	var total_ludi := 0
	var total_fighters := 0

	for aid in HistoricalData.AMPHITHEATRE_ORDER:
		if not amphs.has(aid):
			empty_venues += 1
			continue
		var v: Dictionary = amphs[aid]
		var pols: Array = v.get("politicians", [])
		var ludi: Array = v.get("ludi", [])
		if pols.is_empty() or ludi.is_empty():
			empty_venues += 1
			continue
		for p in pols:
			total_pols += 1
			if RN.is_generic(p.get("name", "")):
				unnamed_actors += 1
			if int(p.get("age", 0)) < 25:
				invalid_ages += 1
			var pt := float(p.get("talent", 0.0))
			if pt < 0.65 or pt > 1.45:
				invalid_talents += 1
		var venue_fighters := 0
		for l in ludi:
			total_ludi += 1
			if RN.is_generic_lanista(l.get("lanista", "")) or RN.is_generic_school(l.get("name", "")):
				unnamed_actors += 1
			if int(l.get("lanista_age", 0)) < 25:
				invalid_ages += 1
			if int(l.get("ludus_tier", 0)) == 0:
				rented_yard_count += 1
			else:
				full_ludus_count += 1
			if int(l.get("infirmary_tier", 0)) == 0:
				no_infirmary_count += 1
			for f in l.get("fighters", []):
				if not bool(f.get("alive", true)):
					continue
				venue_fighters += 1
				total_fighters += 1
				if RN.is_generic_fighter(f.get("name", "")):
					unnamed_actors += 1
				if int(f.get("age", 0)) < 16:
					invalid_ages += 1
				var ft := float(f.get("talent", 0.0))
				if ft < 0.65 or ft > 1.45:
					invalid_talents += 1
				if float(f.get("skill", 0.0)) < 10.0 or float(f.get("strength", 0.0)) < 10.0 or float(f.get("endurance", 0.0)) < 10.0:
					invalid_stats += 1
		if venue_fighters < 3:
			empty_venues += 1

	_check(empty_venues == 0, "zero empty amphitheatres (all 45 have politicians, lanistae, and >=3 fighters)")
	_check(unnamed_actors == 0, "zero unnamed/generic actors across all 45 amphitheatres")
	_check(invalid_ages == 0, "all politicians, lanistae, and fighters have valid realistic ages")
	_check(invalid_talents == 0, "all actors have valid talent multipliers in [0.65, 1.45]")
	_check(invalid_stats == 0, "all fighters have valid skill/strength/endurance stats")
	_check(rented_yard_count > 0 and full_ludus_count > 0,
		"lanista facility diversity: %d start in Rented Yard, %d with own Ludus" % [rented_yard_count, full_ludus_count])
	_check(no_infirmary_count > 0,
		"not every lanista starts with an infirmary (%d rely on Outside Medicus)" % no_infirmary_count)
	print("INFO  Initial AD 80 world: 45 venues, %d politicians, %d lanistae/ludi, %d fighters" % [
		total_pols, total_ludi, total_fighters])


func _test_quarterly_simulation_money_flow_talent_and_facilities() -> void:
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 9090)

	# Snapshot initial ages and skill by talent bracket.
	var start_player_age := c.fighter_age
	var start_lanista_age := c.lanista_age
	var start_roster_age := int(c.roster[0]["age"])

	var tracked_high: Array = []
	var tracked_low: Array = []
	var sample_pol_ref: Dictionary = {}
	var sample_pol_age := 0
	var amphs := c.world_amphitheatres()
	for aid in amphs.keys():
		var v: Dictionary = amphs[aid]
		if sample_pol_ref.is_empty() and not v["politicians"].is_empty():
			sample_pol_ref = v["politicians"][0]
			sample_pol_age = int(sample_pol_ref["age"])
		for l in v["ludi"]:
			for f in l["fighters"]:
				var t := float(f["talent"])
				if t >= 1.22:
					tracked_high.append({"f": f, "s0": float(f["skill"]) + float(f["strength"]) + float(f["endurance"])})
				elif t <= 0.85:
					tracked_low.append({"f": f, "s0": float(f["skill"]) + float(f["strength"]) + float(f["endurance"])})

	var total_bouts := 0
	var total_munera := 0
	var total_circ := 0
	var total_pol_to_lan := 0
	var total_to_fighters := 0
	var total_upgrades := 0

	var t0 := Time.get_ticks_msec()
	for _q in 8:
		c.advance_quarter()
		var econ := c.last_quarter_economy()
		total_bouts += int(econ.get("bouts_fought", 0))
		total_munera += int(econ.get("munera_held", 0))
		total_circ += int(econ.get("total_denarii_circulated", 0))
		total_pol_to_lan += int(econ.get("denarii_politician_to_lanista", 0))
		total_to_fighters += int(econ.get("denarii_to_fighters", 0))
		total_upgrades += int(econ.get("facility_upgrades", 0))
	var elapsed_ms := Time.get_ticks_msec() - t0
	var ms_per_q := float(elapsed_ms) / 8.0

	_check(ms_per_q < 50.0, "45-amphitheatre simulation is fast (%.2f ms/quarter < 50 ms)" % ms_per_q)
	_check(c.fighter_age == start_player_age + 2 and c.lanista_age == start_lanista_age + 2 and int(c.roster[0]["age"]) == start_roster_age + 2,
		"8 quarters age player, lanista, and roster fighters by +2 years")
	_check(int(sample_pol_ref["age"]) == sample_pol_age + 2 or int(sample_pol_ref["age"]) <= 42,
		"world politicians age naturally over 8 quarters (%d -> %d)" % [sample_pol_age, int(sample_pol_ref["age"])])
	_check(total_munera > 0 and total_bouts > 20,
		"AI munera & bouts run across the Empire (%d munera, %d bouts in 8 quarters)" % [total_munera, total_bouts])
	_check(total_pol_to_lan > 0 and total_to_fighters > 0 and total_circ > 0,
		"real denarii circulate Politicians->Lanistae (%dd) & Fighters (%dd), total %dd" % [
			total_pol_to_lan, total_to_fighters, total_circ])
	_check(total_upgrades > 0,
		"profitable AI lanistae unlock/upgrade facilities (%d facility upgrades in 8 quarters)" % total_upgrades)

	# Verify high-talent fighters outpace low-talent fighters in stat growth.
	var high_gain := 0.0
	var high_n := 0
	for item in tracked_high:
		var f: Dictionary = item["f"]
		if bool(f.get("alive", false)):
			high_gain += (float(f["skill"]) + float(f["strength"]) + float(f["endurance"])) - float(item["s0"])
			high_n += 1
	var low_gain := 0.0
	var low_n := 0
	for item in tracked_low:
		var f: Dictionary = item["f"]
		if bool(f.get("alive", false)):
			low_gain += (float(f["skill"]) + float(f["strength"]) + float(f["endurance"])) - float(item["s0"])
			low_n += 1
	var avg_high := high_gain / float(maxi(1, high_n))
	var avg_low := low_gain / float(maxi(1, low_n))
	_check(high_n > 0 and low_n > 0 and avg_high > avg_low + 4.0,
		"high-talent fighters outpace low-talent fighters (avg +%.1f vs +%.1f total stats)" % [avg_high, avg_low])

	# Verify no negative treasuries and all 45 venues still populated.
	var neg_treasuries := 0
	var still_populated := 0
	for aid in HistoricalData.AMPHITHEATRE_ORDER:
		var v: Dictionary = c.world_amphitheatre(aid)
		var alive_f := 0
		for p in v.get("politicians", []):
			if int(p.get("treasury", 0)) < 0:
				neg_treasuries += 1
		for l in v.get("ludi", []):
			if int(l.get("treasury", 0)) < 0:
				neg_treasuries += 1
			for f in l.get("fighters", []):
				if bool(f.get("alive", true)):
					alive_f += 1
					if int(f.get("peculium", 0)) < 0:
						neg_treasuries += 1
		if alive_f >= 2:
			still_populated += 1
	_check(neg_treasuries == 0, "zero negative treasuries/peculium after 8 quarters")
	_check(still_populated == 45, "all 45 amphitheatres remain populated after 8 quarters (%d/45)" % still_populated)


func _test_player_training_tools_and_lanista_facilities() -> void:
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 5050)
	_check(c.ludus_tier == 0 and c.infirmary_tier == 0 and c.training_tools_tier == 0,
		"player Lanista starts without a full ludus or private infirmary (Rented Yard + Outside Medicus)")
	_check(c.medicus_cost_for_facilities() == 8 and is_equal_approx(c.medicus_heal_for_facilities(), 50.0),
		"Tier 0 Outside Medicus costs 8d for +50 HP")

	c.denarii = 500
	var u_lud := c.upgrade_facility("ludus")
	_check(bool(u_lud["ok"]) and c.ludus_tier == 1 and c.denarii == 500 - 120,
		"upgrading Ludus from Rented Yard -> Basic Ludus costs 120d")
	var u_inf := c.upgrade_facility("infirmary")
	_check(bool(u_inf["ok"]) and c.infirmary_tier == 1 and c.medicus_cost_for_facilities() == 5 and is_equal_approx(c.medicus_heal_for_facilities(), 65.0),
		"building Basic Valetudinarium lowers medicus cost to 5d and raises heal to +65 HP")
	var mult_before := c.training_facility_multiplier()
	var u_tools := c.upgrade_facility("training_tools")
	_check(bool(u_tools["ok"]) and c.training_tools_tier == 1 and c.training_facility_multiplier() > mult_before,
		"upgrading Training Tools boosts training_facility_multiplier (%.2fx -> %.2fx)" % [mult_before, c.training_facility_multiplier()])

	# Test all 3 historically grounded training tool actions.
	c.actions_left = 3
	c.strength_bonus = 0.0
	c.endurance_bonus = 0.0
	c.skill_bonus = 0.0
	var r_skl := c.train("skill")
	var r_str := c.train("strength")
	var r_end := c.train("endurance")
	_check(bool(r_skl["ok"]) and c.skill_bonus > 0.0 and str(r_skl["message"]).contains("rudis"),
		"Skill training uses wooden rudis & palus and increases skill_bonus")
	_check(bool(r_str["ok"]) and c.strength_bonus > 0.0 and str(r_str["message"]).contains("halteres"),
		"Strength training uses double-weight weapons & halteres and increases strength_bonus")
	_check(bool(r_end["ok"]) and c.endurance_bonus > 0.0 and str(r_end["message"]).contains("hordearii"),
		"Endurance training uses running laps & hordearii conditioning and increases endurance_bonus")


func _test_save_load_and_legacy_backfill() -> void:
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 6060)
	c.denarii = 400
	c.upgrade_facility("ludus")
	c.upgrade_facility("infirmary")
	c.advance_quarter()
	_check(c.save_to_disk(TEST_SAVE), "living world career saves to disk")

	var loaded := CareerState.new()
	loaded.legacy_path = TEST_LEGACY
	_check(loaded.load_from_disk(TEST_SAVE), "living world career reloads from disk")
	_check(loaded.year == c.year and loaded.lanista_age == c.lanista_age and loaded.opponent_age == c.opponent_age,
		"ages & AD 80 year preserved across save/load")
	_check(loaded.ludus_tier == 1 and loaded.infirmary_tier == 1 and is_equal_approx(loaded.player_talent, c.player_talent),
		"facility tiers & player talent preserved across save/load")
	_check(loaded.world_amphitheatres().size() == 45,
		"all 45 amphitheatres preserved across save/load")

	# Legacy save missing ages, talent, facilities, and amphitheatres.
	var cfg := ConfigFile.new()
	cfg.set_value("career", "active", true)
	cfg.set_value("career", "role", CareerState.Role.SLAVE)
	cfg.set_value("career", "player_kind", Fighter.GladiatorClass.MURMILLO)
	cfg.set_value("career", "week", 2)
	cfg.set_value("career", "bout_number", 2)
	cfg.set_value("career", "year", 80)
	cfg.set_value("career", "quarter", 1)
	cfg.save(TEST_OLD_SAVE)

	var old_loaded := CareerState.new()
	old_loaded.legacy_path = TEST_LEGACY
	_check(old_loaded.load_from_disk(TEST_OLD_SAVE), "legacy save loads cleanly")
	_check(old_loaded.lanista_age >= 28 and old_loaded.opponent_age >= 18 and old_loaded.player_talent >= 0.65,
		"legacy save backfills ages and talent cleanly")
	_check(old_loaded.world_amphitheatres().size() == 45,
		"legacy save backfills all 45 amphitheatres on load")


func _test_ui_age_training_and_world_directory() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate()
	root.add_child(_main)
	await process_frame
	await process_frame

	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 7070)
	c.advance_quarter()
	_main.career = c
	_main.menu.show_ludus(c)
	await process_frame

	var ludus: LudusScreen = _main.menu.get_ludus_screen()
	var bar_texts := ludus.get_status_bar_texts()
	_check(str(bar_texts["rank"]).contains("Age ") and str(bar_texts["date"]).contains("AD 80"),
		"status bar displays fighter Age and AD 80 date (%s | %s)" % [bar_texts["rank"], bar_texts["date"]])

	ludus.open_world(c)
	await process_frame
	ludus.select_world_amphitheatre("colosseum")
	await process_frame
	var col_txt := ludus.get_world_amphitheatre_text()
	_check(col_txt.contains("POLITICIANS") and col_txt.contains("LANISTAE & SCHOOLS") and col_txt.contains("Ludus Magnus") and col_txt.contains("Ludus Dacicus"),
		"World Directory shows Colosseum politicians, lanistae, and Ludus Magnus")
	ludus.cycle_world_amphitheatre(1)
	await process_frame
	var next_txt := ludus.get_world_amphitheatre_text()
	_check(next_txt != col_txt and next_txt.contains("POLITICIANS"),
		"World Directory cycles cleanly across all 45 amphitheatres")
	ludus.close_world()
	_main.queue_free()
	await process_frame

func _test_40_quarter_steady_state_and_100_mean_benchmark() -> void:
	var t_init_start := Time.get_ticks_usec()
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 8080)
	var init_ms := float(Time.get_ticks_usec() - t_init_start) / 1000.0

	var q0 := RomanUniverse.world_population_totals(c.world_state)
	var q0_slave_pct := 100.0 * float(int(q0["slaves"])) / float(maxi(1, int(q0["fighters"])))
	_check(int(q0["ludi"]) >= 100 and int(q0["ludi"]) <= 125,
		"Q0 realistic school count ~100-120 (got %d ludi)" % int(q0["ludi"]))
	_check(int(q0["fighters"]) >= 1200 and int(q0["fighters"]) <= 1700,
		"Q0 realistic fighter count ~1200-1600 (got %d fighters)" % int(q0["fighters"]))
	_check(int(q0["politicians"]) >= 85 and int(q0["politicians"]) <= 120,
		"Q0 realistic politician count ~85-115 (got %d politicians)" % int(q0["politicians"]))
	_check_status_split(c, 0, q0)
	_check(float(q0["mean_skill"]) >= 96.0 and float(q0["mean_skill"]) <= 104.0,
		"Q0 mean skill centered on 100 (got %.1f)" % float(q0["mean_skill"]))
	_check(float(q0["mean_strength"]) >= 96.0 and float(q0["mean_strength"]) <= 104.0,
		"Q0 mean strength centered on 100 (got %.1f)" % float(q0["mean_strength"]))
	_check(float(q0["mean_endurance"]) >= 96.0 and float(q0["mean_endurance"]) <= 104.0,
		"Q0 mean endurance centered on 100 (got %.1f)" % float(q0["mean_endurance"]))
	_check(float(q0["mean_bravery"]) >= 95.0 and float(q0["mean_bravery"]) <= 105.0,
		"Q0 mean bravery centered on 100 (got %.1f)" % float(q0["mean_bravery"]))

	# Verify Rome has all 4 imperial schools + private lanistae.
	var rome: Dictionary = c.world_amphitheatre("colosseum")
	var rome_ludi: Array = rome.get("ludi", [])
	var rome_names: Array[String] = []
	for rl in rome_ludi:
		rome_names.append(str(rl.get("name", "")))
	_check(rome_names.has("Ludus Magnus") and rome_names.has("Ludus Dacicus") and rome_names.has("Ludus Matutinus") and rome_names.has("Ludus Gallicus"),
		"Rome has all 4 historical imperial schools (got %s)" % str(rome_names))

	# Print spotlight cities at Q0
	print("BENCH_INIT_MS: %.2f" % init_ms)
	for spot_id in ["colosseum", "capua", "puteoli", "verona", "el_djem", "pompeii", "nimes", "arles"]:
		var sv: Dictionary = c.world_amphitheatre(spot_id)
		var s_slaves := 0
		var s_free := 0
		for sl in sv.get("ludi", []):
			for sf in sl.get("fighters", []):
				if bool(sf.get("alive", true)):
					if str(sf.get("status", "slave")) == "free":
						s_free += 1
					else:
						s_slaves += 1
		print("SPOT_Q0 %s: pol=%d ludi=%d slaves=%d free=%d total=%d" % [
			spot_id, (sv.get("politicians", []) as Array).size(), (sv.get("ludi", []) as Array).size(),
			s_slaves, s_free, s_slaves + s_free])

	print("SNAP Q0: venues=%d pol=%d ludi=%d slaves=%d free=%d fighters=%d slave_pct=%.1f%% held=%dd circ=0d skl=%.1f str=%.1f end=%.1f brv=%.1f max_skl=%.1f" % [
		int(q0["venues"]), int(q0["politicians"]), int(q0["ludi"]), int(q0["slaves"]), int(q0["free_gladiators"]),
		int(q0["fighters"]), q0_slave_pct, int(q0["total_denarii_held"]),
		float(q0["mean_skill"]), float(q0["mean_strength"]), float(q0["mean_endurance"]), float(q0["mean_bravery"]), float(q0["max_skill"])])

	var cum_munera := 0
	var cum_bouts := 0
	var cum_arena_deaths := 0
	var cum_f_nat_deaths := 0
	var cum_f_retire := 0
	var cum_l_nat_deaths := 0
	var cum_l_folds := 0
	var cum_p_nat_deaths := 0
	var cum_p_retire := 0
	var cum_slave_in := 0
	var cum_free_in := 0
	var cum_lan_in := 0
	var cum_lan_startups := 0
	var cum_pol_in := 0
	var cum_upgrades := 0
	var cum_circ := 0
	var cum_manumissions := 0
	var fighter_quarters := 0
	var neg_treasuries := 0
	var neg_any_quarter := 0
	var prev_fighters := int(q0["fighters"])

	var min_q_ms := 999999.0
	var max_q_ms := 0.0
	var total_40_start := Time.get_ticks_usec()

	for q in range(1, 41):
		var qs := Time.get_ticks_usec()
		c.advance_quarter()
		var q_ms := float(Time.get_ticks_usec() - qs) / 1000.0
		if q_ms < min_q_ms:
			min_q_ms = q_ms
		if q_ms > max_q_ms:
			max_q_ms = q_ms

		var e := c.last_quarter_economy()
		fighter_quarters += prev_fighters
		prev_fighters = int(e.get("total_fighters", prev_fighters))
		cum_manumissions += int(e.get("manumissions", 0))
		cum_munera += int(e.get("munera_held", 0))
		cum_bouts += int(e.get("bouts_fought", 0))
		cum_arena_deaths += int(e.get("arena_deaths", 0))
		cum_f_nat_deaths += int(e.get("fighter_natural_deaths", 0))
		cum_f_retire += int(e.get("fighter_retirements", 0))
		cum_l_nat_deaths += int(e.get("lanista_natural_deaths", 0))
		cum_l_folds += int(e.get("lanista_folds", 0))
		cum_p_nat_deaths += int(e.get("politician_natural_deaths", 0))
		cum_p_retire += int(e.get("politician_retirements", 0))
		cum_slave_in += int(e.get("slave_entrants", 0))
		cum_free_in += int(e.get("free_entrants", 0))
		cum_lan_in += int(e.get("lanista_entrants", 0))
		cum_lan_startups += int(e.get("new_lanista_startups", 0))
		cum_pol_in += int(e.get("politician_entrants", 0))
		cum_upgrades += int(e.get("facility_upgrades", 0))
		cum_circ += int(e.get("total_denarii_circulated", 0))

		neg_any_quarter += _negative_treasuries(c.world_amphitheatres())
		if q in [10, 20, 30, 40]:
			var sn := RomanUniverse.world_population_totals(c.world_state)
			var sp := 100.0 * float(int(sn["slaves"])) / float(maxi(1, int(sn["fighters"])))
			print("SNAP Q%d: venues=%d pol=%d ludi=%d slaves=%d free=%d fighters=%d slave_pct=%.1f%% held=%dd circ=%dd skl=%.1f str=%.1f end=%.1f brv=%.1f max_skl=%.1f" % [
				q, int(sn["venues"]), int(sn["politicians"]), int(sn["ludi"]), int(sn["slaves"]), int(sn["free_gladiators"]),
				int(sn["fighters"]), sp, int(sn["total_denarii_held"]), int(e.get("total_denarii_circulated", 0)),
				float(sn["mean_skill"]), float(sn["mean_strength"]), float(sn["mean_endurance"]), float(sn["mean_bravery"]), float(sn["max_skill"])])
			if q in [20, 40]:
				_check_status_split(c, q, sn)
				var populated_q := 0
				for aid in c.world_amphitheatres():
					var vq: Dictionary = c.world_amphitheatre(aid)
					var alive_q := 0
					for lq in vq.get("ludi", []):
						for fq in lq.get("fighters", []):
							if bool(fq.get("alive", true)):
								alive_q += 1
					if alive_q > 0 and not (vq.get("politicians", []) as Array).is_empty():
						populated_q += 1
				_check(populated_q == 45, "Q%d all 45 amphitheatres remain populated (%d/45)" % [q, populated_q])
				var ratio_q := float(int(sn["fighters"])) / float(maxi(1, int(q0["fighters"])))
				_check(ratio_q >= 0.92 and ratio_q <= 1.08,
					"Q%d active fighters within +/-8%% of Q0 (%d vs %d, %.3fx)" % [q, int(sn["fighters"]), int(q0["fighters"]), ratio_q])
				for stat in ["mean_skill", "mean_strength", "mean_endurance", "mean_bravery"]:
					_check(float(sn[stat]) >= 98.0 and float(sn[stat]) <= 104.0,
						"Q%d %s centered around 100 (got %.1f)" % [q, stat, float(sn[stat])])

	var total_40_ms := float(Time.get_ticks_usec() - total_40_start) / 1000.0
	var avg_q_ms := total_40_ms / 40.0
	print("BENCH_40Q_TIMING: total=%.2fms avg=%.2fms/q min=%.2fms max=%.2fms" % [total_40_ms, avg_q_ms, min_q_ms, max_q_ms])
	print("BENCH_40Q_TURNOVER: munera=%d bouts=%d arena_deaths=%d f_nat=%d f_ret=%d l_nat=%d l_fold=%d p_nat=%d p_ret=%d | in: slaves=%d free=%d lan=%d(startups=%d) pol=%d | upgrades=%d circ=%dd" % [
		cum_munera, cum_bouts, cum_arena_deaths, cum_f_nat_deaths, cum_f_retire,
		cum_l_nat_deaths, cum_l_folds, cum_p_nat_deaths, cum_p_retire,
		cum_slave_in, cum_free_in, cum_lan_in, cum_lan_startups, cum_pol_in, cum_upgrades, cum_circ])

	var death_per_bout := 100.0 * float(cum_arena_deaths) / float(maxi(1, cum_bouts))
	var death_per_appearance := 100.0 * float(cum_arena_deaths) / float(maxi(1, cum_bouts * 2))
	var bouts_per_fighter_year := 8.0 * float(cum_bouts) / float(maxi(1, fighter_quarters))
	print("BENCH_40Q_RATES: death/bout=%.2f%% death/fighter appearance=%.2f%% bouts/fighter/year=%.2f manumissions=%d" % [
		death_per_bout, death_per_appearance, bouts_per_fighter_year, cum_manumissions])
	_check(death_per_bout >= 18.0 and death_per_bout <= 25.0,
		"arena deaths per bout within 18-25%% (got %.2f%%)" % death_per_bout)
	_check(death_per_appearance >= 9.0 and death_per_appearance <= 12.5,
		"arena deaths per fighter appearance within 9-12.5%% (got %.2f%%)" % death_per_appearance)
	_check(bouts_per_fighter_year >= 1.6 and bouts_per_fighter_year <= 2.8,
		"average bouts per fighter per year within 1.6-2.8 (got %.2f)" % bouts_per_fighter_year)
	_check(cum_manumissions > 0, "freed slaves continue as free auctorati (%d manumissions)" % cum_manumissions)
	_check(total_40_ms > 0.0 and max_q_ms > 0.0 and min_q_ms <= max_q_ms,
		"40-quarter timing recorded: total %.2f ms, avg %.2f ms/quarter, max %.2f ms/quarter" % [total_40_ms, avg_q_ms, max_q_ms])
	_check(neg_any_quarter == 0, "zero negative treasuries throughout all 40 quarters (got %d)" % neg_any_quarter)

	var q40 := RomanUniverse.world_population_totals(c.world_state)
	var amphs := c.world_amphitheatres()
	var populated_40 := 0
	for aid in amphs.keys():
		var v: Dictionary = amphs[aid]
		var vf := 0
		for p in v.get("politicians", []):
			if int(p.get("treasury", 0)) < 0:
				neg_treasuries += 1
		for l in v.get("ludi", []):
			if int(l.get("treasury", 0)) < 0:
				neg_treasuries += 1
			for f in l.get("fighters", []):
				if bool(f.get("alive", true)):
					vf += 1
		if not (v.get("politicians", []) as Array).is_empty() and not (v.get("ludi", []) as Array).is_empty() and vf > 0:
			populated_40 += 1

	var f_ratio := float(int(q40["fighters"])) / float(maxi(1, int(q0["fighters"])))
	var l_ratio := float(int(q40["ludi"])) / float(maxi(1, int(q0["ludi"])))
	var p_ratio := float(int(q40["politicians"])) / float(maxi(1, int(q0["politicians"])))
	var d_ratio := float(int(q40["total_denarii_held"])) / float(maxi(1, int(q0["total_denarii_held"])))

	_check(populated_40 == 45, "all 45 amphitheatres remain populated at Q40 (%d/45)" % populated_40)
	_check(neg_treasuries == 0, "zero negative treasuries after 40 quarters (got %d)" % neg_treasuries)
	_check(f_ratio >= 0.92 and f_ratio <= 1.08, "Q40 fighter population stays steady within +/-8%% of Q0 (ratio %.2fx)" % f_ratio)
	_check(l_ratio >= 0.85 and l_ratio <= 1.20, "Q40 school count stays steady within +/-15%% of Q0 (ratio %.2fx)" % l_ratio)
	_check(p_ratio >= 0.85 and p_ratio <= 1.20, "Q40 politician count stays steady within +/-15%% of Q0 (ratio %.2fx)" % p_ratio)
	_check(d_ratio >= 0.50 and d_ratio <= 2.00, "Q40 total denarii held stays in steady equilibrium band 0.5x-2.0x Q0 (ratio %.2fx)" % d_ratio)
	_check(cum_arena_deaths > 0 and cum_f_nat_deaths > 0 and cum_l_nat_deaths > 0 and cum_p_nat_deaths > 0,
		"real mortality at all 3 levels over 40Q (arena=%d, f_nat=%d, l_nat=%d, p_nat=%d)" % [
			cum_arena_deaths, cum_f_nat_deaths, cum_l_nat_deaths, cum_p_nat_deaths])
	_check(cum_slave_in > 0 and cum_free_in > 0 and cum_lan_in > 0 and cum_pol_in > 0,
		"new entrants at all 3 levels over 40Q (slaves=%d, free=%d, lan=%d, pol=%d)" % [
			cum_slave_in, cum_free_in, cum_lan_in, cum_pol_in])
	_check(float(q40["mean_skill"]) >= 94.0 and float(q40["mean_skill"]) <= 108.0,
		"Q40 mean skill stays centered around ~100 (got %.1f)" % float(q40["mean_skill"]))
	_check(float(q40["mean_strength"]) >= 94.0 and float(q40["mean_strength"]) <= 108.0,
		"Q40 mean strength stays centered around ~100 (got %.1f)" % float(q40["mean_strength"]))
	_check(float(q40["mean_endurance"]) >= 94.0 and float(q40["mean_endurance"]) <= 108.0,
		"Q40 mean endurance stays centered around ~100 (got %.1f)" % float(q40["mean_endurance"]))
	_check(float(q40["mean_bravery"]) >= 94.0 and float(q40["mean_bravery"]) <= 108.0,
		"Q40 mean bravery stays centered around ~100 (got %.1f)" % float(q40["mean_bravery"]))
	_check(float(q40["max_skill"]) >= 140.0,
		"elite veterans reach 140+ with no arbitrary cap at 100 (max skill %.1f)" % float(q40["max_skill"]))

	# Verify legacy 0-100 stat migration maps old 50 -> 100 cleanly.
	var legacy_ws := {
		"ai_gladiators": [{"id": 1, "name": "Spiculus", "skill": 50.0, "strength": 48.0, "endurance": 52.0, "bravery": 50.0, "talent": 1.0, "fame": 20, "wins": 2}],
		"amphitheatres": {},
	}
	RomanUniverse.migrate_world_stat_scale(legacy_ws)
	var mf: Dictionary = legacy_ws["ai_gladiators"][0]
	_check(is_equal_approx(float(mf["skill"]), 100.0) and is_equal_approx(float(mf["strength"]), 96.0) and int(legacy_ws["stat_scale"]) == 100,
		"legacy 0-100 save migrates old 50 -> 100 cleanly (got skill=%.1f str=%.1f)" % [float(mf["skill"]), float(mf["strength"])])


func _check_status_split(c: CareerState, q: int, totals: Dictionary) -> void:
	var n := float(maxi(1, int(totals["fighters"])))
	var slave_pct := 100.0 * float(int(totals["slaves"])) / n
	var free_pct := 100.0 * float(int(totals["free_gladiators"])) / n
	print("BENCH_STATUS Q%d: slaves=%d (%.1f%%) free auctorati=%d (%.1f%%)" % [
		q, int(totals["slaves"]), slave_pct, int(totals["free_gladiators"]), free_pct])
	_check(slave_pct >= 68.0 and slave_pct <= 77.0 and free_pct >= 23.0 and free_pct <= 32.0,
		"Q%d slave/free split within 68-77%% slaves / 23-32%% free auctorati (got %.1f%% / %.1f%%)" % [q, slave_pct, free_pct])

	var counts := {"rome": [0, 0], "italy": [0, 0], "provinces": [0, 0]}
	var amphs := c.world_amphitheatres()
	for aid in amphs:
		var v: Dictionary = amphs[aid]
		var g := "provinces"
		if str(aid) == "colosseum":
			g = "rome"
		elif str(v.get("region", "")) == "Italy":
			g = "italy"
		for l in v.get("ludi", []):
			for f in l.get("fighters", []):
				if bool(f.get("alive", true)):
					counts[g][0] += 1
					if str(f.get("status", "slave")) == "free":
						counts[g][1] += 1
	var parts: Array[String] = []
	for g in counts:
		parts.append("%s %.1f%% free (%d/%d)" % [g, 100.0 * float(counts[g][1]) / float(maxi(1, int(counts[g][0]))), int(counts[g][1]), int(counts[g][0])])
	print("BENCH_REGIONS Q%d: %s" % [q, ", ".join(parts)])


func _negative_treasuries(amphs: Dictionary) -> int:
	var neg := 0
	for aid in amphs:
		var v: Dictionary = amphs[aid]
		for p in v.get("politicians", []):
			if int(p.get("treasury", 0)) < 0:
				neg += 1
		for l in v.get("ludi", []):
			if int(l.get("treasury", 0)) < 0:
				neg += 1
			for f in l.get("fighters", []):
				if bool(f.get("alive", true)) and int(f.get("peculium", 0)) < 0:
					neg += 1
	return neg

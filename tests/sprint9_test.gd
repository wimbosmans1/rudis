extends SceneTree
## Sprint 9 Headless Verification Suite (Jobs 39, 61, 41, 67).
## Exercises:
##   - Job 39: quarterly hour budget, fatigue, realistic stat decay on neglect,
##     5 tiered facilities affecting gains/healing/capacity, slave transfer proceeds
##     going to selling lanista (not slave) & upgrading facilities/circuit.
##   - Job 61: interactive mini-game outcome math (palus, conditioning, sparring),
##     small provincial yard blocking sparring until bought by a real ludus,
##     earned gear & infirmary upgrades via wins/fame, cross-region trade trigger.
##   - Job 41: all 3 slave origins + Sacramentum flag + legacy save load compat +
##     English & Latin strings + Emperor abolition endgame hook.
##   - Job 67: freed rudiarius cannot instantly own a school without renting/buying
##     premises, hired doctor option works, newly opened school starts with 0 fighters,
##     facility-gated training unlocks work, Slave Market + Auctorati recruiting
##     enforces budget & barracks capacity, and Enter Arena is disabled at 0 fighters.

const LT = preload("res://scripts/ludus_training.gd")

const TEST_SAVE := "user://sprint9_test_career.cfg"
const TEST_LEGACY := "user://sprint9_test_legacy.cfg"
const TEST_OLD_SAVE := "user://sprint9_old_save.cfg"

var _passed := 0
var _failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS  %s" % msg)
	else:
		_failed += 1
		printerr("FAIL  %s" % msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== SPRINT 9 TEST SUITE (Jobs 39, 61, 41, 67) ===")
	_test_job39_hours_decay_facilities_transfer()
	_test_job61_minigame_progression_and_trades()
	_test_job41_origins_sacramentum_compat_and_bilingual()
	_test_job67_free_to_lanista_premises_zero_start_and_recruiting()

	# Clean up test files
	for p in [TEST_SAVE, TEST_LEGACY, TEST_OLD_SAVE]:
		var abs_p := ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(abs_p):
			DirAccess.remove_absolute(abs_p)

	print("SPRINT 9 SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_job39_hours_decay_facilities_transfer() -> void:
	print("--- Job 39: Workout Hours, Stat Decay, 5 Facilities & Slave Transfer ---")
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 901, "colosseum_80ad", "pow")

	# 1. Quarterly hour budget exists and scales down with injury
	_check(c.quarter_hours_max >= 120 and c.quarter_hours_left == c.quarter_hours_max,
		"fresh fighter receives realistic quarterly workout hour budget (%dh)" % c.quarter_hours_max)
	var injured_hrs := LT.effective_quarter_hours(40.0, c.kitchen_tier, c.barracks_tier)
	_check(injured_hrs < c.quarter_hours_max and injured_hrs >= LT.QUARTER_MIN_HOURS,
		"low HP reduces quarterly workout hours (%dh < %dh)" % [injured_hrs, c.quarter_hours_max])

	# 2. Running a drill consumes hours & adds fatigue; recovery drops fatigue & spends hours
	var hrs_before := c.quarter_hours_left
	var d_res := c.complete_training_drill("palus", 0.85)
	_check(bool(d_res["ok"]) and c.quarter_hours_left == hrs_before - int(LT.DRILL_SPECS["palus"]["hours"]) and c.fatigue > 0.0,
		"palus drill deducts workout hours (%d -> %d) and raises fatigue (%.1f)" % [hrs_before, c.quarter_hours_left, c.fatigue])
	var fat_before := c.fatigue
	var rec_res := c.recover_in_ludus()
	_check(bool(rec_res["ok"]) and c.fatigue < fat_before,
		"ludus recovery spends hours and reduces fatigue (%.1f -> %.1f)" % [fat_before, c.fatigue])

	# 3. Realistic stat decay on neglect across quarters
	c.strength_bonus = 0.10
	c.endurance_bonus = 0.10
	c.skill_bonus = 0.10
	c.trained_this_quarter = {"strength": false, "conditioning": false, "weapon": false}
	c.neglect_counts = {"strength": 0, "conditioning": 0, "weapon": 0}
	c.advance_quarter() # 1st missed quarter (grace)
	var after_q1_end := c.endurance_bonus
	c.advance_quarter() # 2nd consecutive missed quarter -> decay triggers
	_check(c.endurance_bonus < after_q1_end and c.strength_bonus < 0.10 and c.skill_bonus < 0.10,
		"neglecting drills across quarters causes gradual stat decay (END %.3f -> %.3f)" % [after_q1_end, c.endurance_bonus])
	_check(not c.last_decay_note_en.is_empty() and not c.last_decay_note_la.is_empty(),
		"stat decay sets English & Latin notes")

	# 4. All 5 tiered Lanista facilities exist and affect healing/hours/capacity
	var lan := CareerState.new()
	lan.legacy_path = TEST_LEGACY
	lan.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.THRAEX, 902)
	lan.denarii = 2000
	var cap0 := lan.barracks_roster_capacity()
	var heal0 := lan.medicus_heal_for_facilities()
	var hrs0 := lan.quarter_hours_max
	for fid in ["ludus", "infirmary", "kitchen", "barracks", "armoury"]:
		var up := lan.upgrade_facility(fid)
		_check(bool(up["ok"]) and int(up["tier"]) == 1, "upgraded facility '%s' to tier 1 (%s)" % [fid, str(up["label"])])
	_check(lan.barracks_roster_capacity() > cap0, "upgrading Barracks raises fighter capacity (%d -> %d)" % [cap0, lan.barracks_roster_capacity()])
	_check(lan.medicus_heal_for_facilities() > heal0, "upgrading Infirmary increases heal HP (%.0f -> %.0f)" % [heal0, lan.medicus_heal_for_facilities()])
	_check(lan.quarter_hours_max > hrs0, "upgrading Kitchen & Barracks increases quarterly hours (%d -> %d)" % [hrs0, lan.quarter_hours_max])

	# 5. Slave sale/transfer proceeds go to SELLING lanista, NOT the slave
	var sl := CareerState.new()
	sl.legacy_path = TEST_LEGACY
	sl.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 903, "colosseum_80ad", "market")
	var old_lanista := sl.lanista_name
	var old_peculium := sl.denarii
	var tr := sl.transfer_slave_to_lanista(1)
	_check(bool(tr["ok"]) and sl.lanista_name != old_lanista and sl.owned_by_real_ludus,
		"slave transfer changes lanista (%s -> %s) and moves to a real ludus" % [old_lanista, sl.lanista_name])
	_check(sl.denarii == old_peculium and int(sl.last_transfer_record["sale_price_to_seller"]) > 0 and int(sl.last_transfer_record["slave_received"]) == 0,
		"sale proceeds (%dd) go to selling lanista, NOT slave (peculium preserved at %dd)" % [
			int(sl.last_transfer_record["sale_price_to_seller"]), sl.denarii])
	_check(sl.ludus_tier >= 2 and sl.infirmary_tier >= 1 and sl.kitchen_tier >= 1,
		"wealthier buyer upgrades slave's ludus facilities")


func _test_job61_minigame_progression_and_trades() -> void:
	print("--- Job 61: Interactive Mini-Game, Small-Yard Gate, Earned Upgrades & Cross-Region Trades ---")
	var s := CareerState.new()
	s.legacy_path = TEST_LEGACY
	s.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.THRAEX, 910, "colosseum_80ad", "pow")

	# 1. Small provincial yard starts with worn gear, NO real ludus, sparring & conditioning locked
	_check(not s.owned_by_real_ludus and s.gear_tier == CareerState.GearTier.WORN and s.ludus_tier == 0,
		"fresh slave starts in small provincial yard with worn school-issue gear")
	_check(bool(s.can_run_drill("palus")["ok"]), "Palus Post Strike Drill is unlocked in small provincial yard")
	_check(not bool(s.can_run_drill("conditioning")["ok"]), "Conditioning Drill is locked in bare Tier 0 provincial yard")
	_check(not bool(s.can_run_drill("sparring")["ok"]), "Doctor-Led Tactical Sparring is BLOCKED in small provincial yard")

	# 2. Interactive mini-game score scaling (Poor < Solid < Masterwork)
	var pots := s.active_fighter_potentials()
	var st100 := s.effective_stats_100()
	var ceils := {"skill": 140.0, "strength": 140.0, "speed": 140.0, "endurance": 140.0, "toughness": 140.0, "bravery": 140.0}
	var r_poor := LT.evaluate_drill_result("palus", 0.25, pots, 1.0, 1.0, 0.0, st100, ceils)
	var r_solid := LT.evaluate_drill_result("palus", 0.65, pots, 1.0, 1.0, 0.0, st100, ceils)
	var r_master := LT.evaluate_drill_result("palus", 0.92, pots, 1.0, 1.0, 0.0, st100, ceils)
	_check(str(r_poor["grade"]) == "poor" and str(r_solid["grade"]) == "solid" and str(r_master["grade"]) == "masterwork",
		"mini-game scores map cleanly to poor / solid / masterwork grades")
	_check(float(r_poor["gains"]["skill"]) < float(r_solid["gains"]["skill"]) and float(r_solid["gains"]["skill"]) < float(r_master["gains"]["skill"]),
		"masterwork execution awards higher skill gain than solid and poor (%.3f < %.3f < %.3f)" % [
			float(r_poor["gains"]["skill"]), float(r_solid["gains"]["skill"]), float(r_master["gains"]["skill"])])

	# 3. Earned gear upgrades & cross-region transfer after wins/fame
	s.wins = 2
	s.fame = 28
	var p1 := s.evaluate_slave_progression()
	_check(bool(p1["transferred"]) and s.owned_by_real_ludus and s.slave_region_tier == 1,
		"2 wins / 28 fame triggers cross-region transfer to a real Capua ludus")
	_check(bool(p1["upgraded"]) and s.gear_tier == CareerState.GearTier.STANDARD and s.infirmary_tier >= 1,
		"wins & popularity earn upgrade to reinforced gear & valetudinarium care")
	_check(bool(s.can_run_drill("conditioning")["ok"]) and bool(s.can_run_drill("sparring")["ok"]),
		"transfer to real ludus unlocks Conditioning & Doctor-Led Tactical Sparring")
	var sp_res := s.complete_training_drill("sparring", 0.88)
	_check(bool(sp_res["ok"]) and str(sp_res["grade"]) == "masterwork",
		"Doctor-Led Tactical Sparring executes cleanly once in a real ludus")

	# 4. Standout wins trigger Rome transfer & ornate champion gear
	s.wins = 4
	s.fame = 68
	var p2 := s.evaluate_slave_progression()
	_check(bool(p2["transferred"]) and s.slave_region_tier == 2 and s.current_arena_id == "colosseum",
		"standout record (4 wins, 68 fame) triggers transfer to Rome / Colosseum tier")
	_check(s.gear_tier == CareerState.GearTier.MASTERWORK and s.infirmary_tier >= 2,
		"standout slave earns ornate champion gear & full valetudinarium care")


func _test_job41_origins_sacramentum_compat_and_bilingual() -> void:
	print("--- Job 41: Slave Origins, Sacramentum Oath, Legacy Save Compat & Bilingual ---")
	for oid in ["pow", "criminal", "market"]:
		var c := CareerState.new()
		c.legacy_path = TEST_LEGACY
		c.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 920, "colosseum_80ad", oid)
		_check(c.slave_origin_id == oid and not c.sacramentum_taken,
			"Slave origin '%s' initializes cleanly with sacramentum_taken=false" % oid)
		var en_t := LT.origin_title(oid, false)
		var la_t := LT.origin_title(oid, true)
		_check(not en_t.is_empty() and not la_t.is_empty() and en_t != la_t,
			"origin '%s' has distinct English ('%s') & Latin ('%s') titles" % [oid, en_t, la_t])

	# Market origin grants extra starting peculium (+8d)
	var c_pow := CareerState.new()
	c_pow.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 921, "colosseum_80ad", "pow")
	var c_mkt := CareerState.new()
	c_mkt.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 921, "colosseum_80ad", "market")
	_check(c_mkt.denarii == c_pow.denarii + 8, "Slave Market origin grants +8d starting peculium (%d vs %d)" % [c_mkt.denarii, c_pow.denarii])

	# Sacramentum oath strings & acceptance + Emperor abolition hook persistence
	_check(LT.sacramentum_text(true).contains("Uri, vinciri, verberari, ferroque necari"),
		"Latin Sacramentum contains authentic Fik Meijer oath")
	_check(LT.sacramentum_text(false).contains("burned, bound, beaten"),
		"English Sacramentum contains authentic translation")
	c_pow.take_sacramentum()
	c_pow.emperor_abolition_phase = "decree_issued"
	c_pow.emperor_abolition_decree_year = 85
	c_pow.save_to_disk(TEST_SAVE)
	var loaded := CareerState.new()
	loaded.legacy_path = TEST_LEGACY
	_check(loaded.load_from_disk(TEST_SAVE) and loaded.sacramentum_taken and loaded.slave_origin_id == "pow" and loaded.emperor_abolition_phase == "decree_issued",
		"Sprint 9 fields (origin, sacramentum, abolition hook) round-trip through save/load")

	# Backward compatibility with pre-Sprint-9 save file
	var old_cfg := ConfigFile.new()
	old_cfg.set_value("career", "active", true)
	old_cfg.set_value("career", "role", CareerState.Role.SLAVE)
	old_cfg.set_value("career", "player_kind", Fighter.GladiatorClass.MURMILLO)
	old_cfg.set_value("career", "wins", 1)
	old_cfg.set_value("career", "denarii", 25)
	old_cfg.set_value("career", "health", 90.0)
	old_cfg.save(TEST_OLD_SAVE)
	var compat := CareerState.new()
	compat.legacy_path = TEST_LEGACY
	_check(compat.load_from_disk(TEST_OLD_SAVE) and compat.quarter_hours_max >= 100 and compat.sacramentum_taken and compat.slave_origin_id == "market",
		"legacy pre-Sprint-9 save loads cleanly with sensible Sprint 9 defaults")


func _test_job67_free_to_lanista_premises_zero_start_and_recruiting() -> void:
	print("--- Job 67: Free-to-Lanista Premises, Hired Doctor, 0-Fighter Start & Recruiting ---")
	# 1. Freed rudiarius with low funds cannot instantly own a school
	var f := CareerState.new()
	f.legacy_path = TEST_LEGACY
	f.start_role(CareerState.Role.FREE_GLADIATOR, Fighter.GladiatorClass.HOPLOMACHUS, 930)
	f.denarii = 20
	_check(not bool(f.can_found_school("rented")["ok"]) and not f.promote_to_lanista("rented"),
		"Free gladiator with 20d cannot rent premises (needs %dd)" % LT.PREMISES_RENT_DEPOSIT)
	_check(not bool(f.can_found_school("owned")["ok"]),
		"Free gladiator with 20d cannot buy compound outright (needs %dd)" % LT.PREMISES_BUY_COST)

	# 2. Hired doctor option lets freed fighter earn denarii to afford renting premises
	var doc1 := f.work_as_hired_doctor()
	_check(bool(doc1["ok"]) and f.denarii == 20 + LT.DOCTOR_QUARTER_WAGE and f.hired_doctor_quarters == 1,
		"work_as_hired_doctor pays +%dd wage (treasury now %dd)" % [LT.DOCTOR_QUARTER_WAGE, f.denarii])
	_check(bool(f.can_found_school("rented")["ok"]),
		"after working as hired doctor, free gladiator can afford to rent premises")

	# 3. Founding school starts with 0 fighters and bare Tier 0 facilities
	_check(f.promote_to_lanista("rented") and f.role == CareerState.Role.LANISTA and f.premises_type == "rented",
		"promote_to_lanista('rented') opens rented yard")
	_check(f.roster.is_empty() and f.living_roster_count() == 0,
		"newly opened Lanista school starts with 0 fighters (no auto-spawned fighters)")
	_check(not f.can_enter_arena(), "Enter Arena is disabled while Lanista roster has 0 fighters")
	_check(f.ludus_tier == 0 and f.infirmary_tier == 0 and f.kitchen_tier == 0 and f.barracks_tier == 0 and f.armoury_tier == 0,
		"newly opened school starts with all 5 facilities bare at Tier 0")

	# 4. Ground-up recruiting: Slave Market + Free Auctorati enforcing budget & barracks capacity
	f.denarii = 400
	f.generate_lanista_auctorati_offers()
	_check(f.lanista_auctorati_offers.size() == 3, "Lanista receives 3 quarterly Free Auctorati volunteer offers")
	var sig := f.sign_auctoratus_recruit(0)
	_check(bool(sig["ok"]) and f.living_roster_count() == 1 and f.can_enter_arena(),
		"signing a Free Auctoratus adds fighter #1 and enables Enter Arena")

	# Recruit from Slave Market too
	var mkt := f.market_gladiators()
	_check(not mkt.is_empty(), "Slave Market has generated AI candidates")
	var rec_m := f.recruit_market_gladiator(int(mkt[0]["id"]))
	_check(bool(rec_m["ok"]) and f.living_roster_count() == 2,
		"buying a slave from the Slave Market adds fighter #2")

	# Fill remaining barracks slot (tier 0 capacity = 3) and verify 4th recruit is blocked until Barracks upgrade
	var sig2 := f.sign_auctoratus_recruit(0)
	_check(bool(sig2["ok"]) and f.living_roster_count() == 3, "filled Barracks Tier 0 capacity (3/3)")
	var blocked := f.sign_auctoratus_recruit(0)
	_check(not bool(blocked["ok"]), "cannot recruit past Barracks Tier 0 capacity (3/3)")
	f.upgrade_facility("barracks")
	_check(f.barracks_roster_capacity() == 5 and bool(f.can_sign_auctoratus_recruit(0)["ok"]),
		"upgrading Barracks to Tier 1 raises capacity to 5 and unlocks recruiting")

	# 5. Facility-gated training unlocks in player-owned Lanista school
	f.denarii = 800
	_check(bool(f.can_run_drill("palus")["ok"]) and not bool(f.can_run_drill("conditioning")["ok"]) and not bool(f.can_run_drill("sparring")["ok"]),
		"bare Lanista yard unlocks only Palus drill (Conditioning & Sparring locked)")
	f.upgrade_facility("ludus") # Tier 1 -> Conditioning unlocked
	_check(bool(f.can_run_drill("conditioning")["ok"]) and not bool(f.can_run_drill("sparring")["ok"]),
		"Yard Tier 1 unlocks Conditioning while Sparring still requires Tier 2")
	f.upgrade_facility("ludus") # Tier 2 -> Sparring unlocked
	_check(bool(f.can_run_drill("sparring")["ok"]), "Yard Tier 2 unlocks Doctor-Led Tactical Sparring")
	_check(not f.can_upgrade_facility("ludus"), "rented premises caps Yard expansion at Tier 2")
	var bo := f.buy_out_rented_premises()
	_check(bool(bo["ok"]) and f.premises_type == "owned", "buying out rented premises switches to owned")
	f.denarii = 500
	_check(f.can_upgrade_facility("ludus"), "owned compound unlocks Tier 3 Imperial-Grade Complex")

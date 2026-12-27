extends SceneTree
## Sprint 2 (Job 30) verification suite:
## 1. Three-way choice after winning the Rudis (retire, sign auctoramentum, become lanista) + autosave.
## 2. Real auctoramentum contracts (fixed bouts, locked class, 20% slave vs 25% free bonus share).
## 3. Ludus ranks (Tiro -> Veteranus -> Secundus Palus -> Primus Palus), real stats & palus training.
## 4. Persistent top status bar across Slave / Free / Lanista Ludus & Result screens inside 1280x720.
## 5. Quarterly time progression (Q1->Q2->Q3->Q4->next year Q1, rest quarter) & pre-Sprint-2 save compatibility.

const G := Fighter.GladiatorClass
const R := CareerState.Role
const LR := CareerState.LudusRank
const TEST_LEGACY := "user://sprint2_test_legacy.cfg"
const TEST_OLD_SAVE := "user://sprint2_test_old_career.cfg"
const TEST_SLOT := 9

var _failures := 0
var _checks := 0
var _main: Node2D


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		printerr("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _wait(frames: int) -> void:
	for _i in frames:
		await physics_frame


func _cleanup() -> void:
	LegacyState.clear_save(TEST_LEGACY)
	CareerState.delete_slot(TEST_SLOT)
	var tmp := CareerState.new()
	tmp.clear_save(TEST_OLD_SAVE)
	tmp.clear_save()


func _run() -> void:
	_cleanup()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _wait(3)
	_main.career.legacy_path = TEST_LEGACY

	# ==================================================================
	# 1. Quarterly time progression (Q1->Q2->Q3->Q4->next year, no year 0)
	# ==================================================================
	var cal := CareerState.new()
	cal.legacy_path = TEST_LEGACY
	cal.start_new(G.MURMILLO, 101)
	_check(cal.year == 80 and cal.quarter == 1 and cal.current_date_label() == "AD 80 · Q1 (Winter)",
		"new career starts in AD 80 · Q1 (Winter)")
	cal.record_bout_result(true, 80.0)
	_check(cal.year == 80 and cal.quarter == 2 and cal.current_date_label() == "AD 80 · Q2 (Spring)",
		"Bout 1 win advances time by 1 quarter to Q2 (Spring)")
	cal.record_bout_result(true, 80.0)
	_check(cal.quarter == 3 and cal.current_date_label() == "AD 80 · Q3 (Summer)",
		"Bout 2 win advances to Q3 (Summer)")
	cal.record_bout_result(true, 80.0)
	_check(cal.quarter == 4 and cal.current_date_label() == "AD 80 · Q4 (Autumn)",
		"Bout 3 win advances to Q4 (Autumn)")
	cal.record_bout_result(true, 80.0)
	_check(cal.year == 81 and cal.quarter == 1 and cal.current_date_label() == "AD 81 · Q1 (Winter)",
		"Q4 -> Q1 rolls over from AD 80 to AD 81")

	# Skip year 0 when crossing BC -> AD.
	cal.year = -1
	cal.quarter = 4
	cal.advance_quarter()
	_check(cal.year == 1 and cal.quarter == 1 and cal.current_date_label() == "AD 1 · Q1 (Winter)",
		"crossing 1 BC Q4 skips year 0 and lands on AD 1 · Q1 (Winter)")

	# Rest a Quarter heals +40 HP, refreshes actions, advances Q+1.
	cal.health = 45.0
	cal.actions_left = 0
	var rq := cal.rest_quarter()
	_check(bool(rq["ok"]) and is_equal_approx(cal.health, 85.0) and cal.actions_left == CareerState.ACTIONS_PER_WEEK,
		"rest_quarter heals +40 HP and refreshes quarter actions")
	_check(cal.quarter == 2 and not rq.has("xp_gain") and not str(rq["message"]).contains("XP"),
		"rest_quarter advances quarter without awarding XP")

	# ==================================================================
	# 2. Bonus share math: 20% Slave vs 25% Free Gladiator
	# ==================================================================
	var slave_c := CareerState.new()
	slave_c.start_role(R.SLAVE, G.MURMILLO, 202)
	var sp := slave_c.compute_bout_payout(100)
	_check(is_equal_approx(slave_c.bonus_share_rate(), 0.20) and int(sp["bonus_purse"]) == 20 and int(sp["total_payout"]) == 120,
		"Slave gladiator receives 20% bonus share (100d base -> +20d = 120d)")

	var free_c := CareerState.new()
	free_c.start_role(R.FREE_GLADIATOR, G.THRAEX, 203)
	var fp := free_c.compute_bout_payout(100)
	_check(is_equal_approx(free_c.bonus_share_rate(), 0.25) and int(fp["bonus_purse"]) == 25 and int(fp["total_payout"]) == 125,
		"Free gladiator receives 25% bonus share (100d base -> +25d = 125d)")

	# Live bout payout check.
	var s_before := slave_c.denarii
	var s_spec_purse := int(slave_c.current_bout_spec()["purse"])
	var s_win := slave_c.record_bout_result(true, 75.0)
	_check(int(s_win["bonus_share_pct"]) == 20 and slave_c.denarii == s_before + int(round(float(s_spec_purse) * 1.20)),
		"Slave bout win pays base purse + 20% bonus share")

	# ==================================================================
	# 3. Real Auctoramentum contracts: fixed bouts, locked class, countdown
	# ==================================================================
	_check(free_c.contract_offers.size() == 3, "Free Gladiator receives 3 auctoramentum contract offers")
	_check(int(free_c.contract_offers[0]["bouts_total"]) == 3 and int(free_c.contract_offers[1]["bouts_total"]) == 5 and int(free_c.contract_offers[2]["bouts_total"]) == 8,
		"Auctoramentum offers cover 3, 5, and 8 bout durations")

	# Sign the 3-bout offer (index 0).
	var d_before_sign := free_c.denarii
	var sign_res := free_c.sign_auctoramentum(0)
	_check(bool(sign_res["ok"]) and free_c.has_active_contract() and free_c.is_class_locked_by_contract(),
		"sign_auctoramentum activates contract and locks weapon class")
	_check(free_c.denarii == d_before_sign + int(free_c.contract_offers[0]["signing_fee"]),
		"sign_auctoramentum pays upfront signing fee")
	_check(not free_c.set_player_class(G.RETIARIUS),
		"set_player_class is refused while bound by an active auctoramentum")
	_check(free_c.stage_total_bouts() == 3 and int(free_c.active_contract["bouts_remaining"]) == 3,
		"3-bout auctoramentum tracks 3 bouts remaining")

	# Fight all 3 bouts of the contract.
	var f_b1 := free_c.record_bout_result(true, 80.0)
	_check(str(f_b1["outcome"]) == "win" and int(f_b1["bonus_share_pct"]) == 25 and int(free_c.active_contract["bouts_remaining"]) == 2,
		"Auctoramentum Bout 1 pays 25% share and decrements bouts_remaining to 2")
	free_c.record_bout_result(true, 80.0)
	_check(int(free_c.active_contract["bouts_remaining"]) == 1,
		"Auctoramentum Bout 2 decrements bouts_remaining to 1")
	var f_b3 := free_c.record_bout_result(true, 80.0)
	_check(str(f_b3["outcome"]) == "free_champion" and free_c.status == "free_champion" and not free_c.has_active_contract(),
		"Winning final auctoramentum bout completes the contract (free_champion)")

	# Continue as Free Gladiator generates fresh offers.
	_check(free_c.continue_as_free_gladiator() and free_c.active and not free_c.has_active_contract() and free_c.contract_offers.size() == 3,
		"continue_as_free_gladiator opens fresh auctoramentum offers")

	# ==================================================================
	# 4. Ludus ranks, real stats & Palus training
	# ==================================================================
	var rk := CareerState.new()
	rk.start_new(G.SECUTOR, 303)
	_check(rk.ludus_rank() == LR.TIRO and rk.ludus_rank_name() == "Tiro" and not ("level" in rk) and not ("xp" in rk),
		"new slave starts as Tiro without level or XP")

	# Palus post training adds +2% END, +2% SKL and consumes 1 action.
	# Start below this fighter's personal ceilings so the full gain is possible.
	rk.endurance_bonus = minf(rk.endurance_bonus, rk._max_bonus_for_ceiling("endurance", rk.train_cap_for_role()) - 0.05)
	rk.skill_bonus = minf(rk.skill_bonus, rk._max_bonus_for_ceiling("skill", rk.train_cap_for_role()) - 0.05)
	var end_pre := rk.endurance_bonus
	var skl_pre := rk.skill_bonus
	var p1 := rk.palus_train()
	_check(bool(p1["ok"]) and rk.actions_left == 1 and not p1.has("xp_gain") and not p1.has("level"),
		"palus_train consumes 1 action and awards no XP")
	_check(is_equal_approx(rk.endurance_bonus, end_pre + CareerState.PALUS_STAT_STEP) and is_equal_approx(rk.skill_bonus, skl_pre + CareerState.PALUS_STAT_STEP),
		"palus_train raises endurance and skill by +2% each")

	# Training boosts Fighter stats in the shared combat model.
	var f_node: Fighter = _main.player
	f_node.apply_class(G.SECUTOR)
	f_node.apply_career_modifiers(rk.player_modifiers())
	var base_str := f_node.strength
	var base_end := f_node.endurance
	var base_skl := f_node.skill

	rk.strength_bonus += 0.05
	rk.endurance_bonus += 0.05
	rk.skill_bonus += 0.05
	f_node.apply_class(G.SECUTOR)
	f_node.apply_career_modifiers(rk.player_modifiers())
	_check(f_node.strength > base_str and f_node.endurance > base_end and f_node.skill > base_skl,
		"higher real stats improve Fighter strength, endurance, and skill in combat model")

	# Verify all 4 Ludus ranks in order.
	_check(CareerState.compute_ludus_rank(0, 0, 100.0) == LR.TIRO, "0 wins -> Tiro")
	_check(CareerState.compute_ludus_rank(2, 0, 100.0) == LR.VETERANUS, "2 wins, average 100 -> Veteranus")
	_check(CareerState.compute_ludus_rank(4, 0, 100.0) == LR.SECUNDUS_PALUS, "4 wins, average 100 -> Secundus Palus")
	_check(CareerState.compute_ludus_rank(6, 0, 100.0) == LR.PRIMUS_PALUS, "6 wins, average 100 -> Primus Palus")

	# ==================================================================
	# 5. Three-way choice after winning the Rudis + autosave persistence
	# ==================================================================
	# Path A: Retire as a free man.
	var r_retire := CareerState.new()
	r_retire.legacy_path = TEST_LEGACY
	r_retire.start_new(G.MURMILLO, 401)
	r_retire.current_slot = TEST_SLOT
	r_retire.bout_number = CareerState.TOTAL_BOUTS
	r_retire.wins = 5
	var freed_a := r_retire.record_bout_result(true, 80.0)
	_check(str(freed_a["outcome"]) == "freed", "Slave Bout 6 win triggers Rudis (freed)")
	_check(r_retire.retire_as_free_man() and r_retire.status == "retired" and not r_retire.active,
		"Choice 1: retire_as_free_man closes career honorably with status='retired'")
	_check(r_retire.autosave() and CareerState.slot_occupied(TEST_SLOT),
		"Retired career autosaves cleanly into active slot")
	var leg_ret := LegacyState.load_or_default(TEST_LEGACY)
	_check(leg_ret.free_retirements == 1 and leg_ret.is_role_unlocked(R.FREE_GLADIATOR),
		"Honorable retirement recorded in Legacy and Free Gladiator unlocked")
	var loaded_ret := CareerState.new()
	_check(loaded_ret.load_from_slot(TEST_SLOT) and loaded_ret.status == "retired",
		"Autosaved retired slot reloads with status='retired'")

	# Path B: Sign an auctoramentum contract (Free Gladiator).
	var r_free := CareerState.new()
	r_free.legacy_path = TEST_LEGACY
	r_free.start_new(G.HOPLOMACHUS, 402)
	r_free.current_slot = TEST_SLOT
	r_free.bout_number = CareerState.TOTAL_BOUTS
	r_free.record_bout_result(true, 75.0)
	_check(r_free.promote_to_free_gladiator() and r_free.role == R.FREE_GLADIATOR and r_free.contract_offers.size() == 3,
		"Choice 2: promote_to_free_gladiator enters Free Gladiator with 3 auctoramentum offers")
	_check(r_free.autosave(), "Free Gladiator promotion autosaves to slot")

	# Path C: Become a Lanista directly after winning the Rudis.
	LegacyState.clear_save(TEST_LEGACY)
	var r_lan := CareerState.new()
	r_lan.legacy_path = TEST_LEGACY
	r_lan.start_new(G.PROVOCATOR, 403)
	r_lan.current_slot = TEST_SLOT
	r_lan.bout_number = CareerState.TOTAL_BOUTS
	r_lan.wins = 5
	r_lan.record_bout_result(true, 75.0)
	_check(r_lan.promote_to_lanista() and r_lan.role == R.LANISTA and r_lan.roster.size() == 2 and int(r_lan.roster[0]["wins"]) == r_lan.wins and not r_lan.roster[0].has("level") and not r_lan.roster[0].has("xp"),
		"Choice 3: promote_to_lanista directly after Rudis founds 2-fighter ludus preserving champion record")
	_check(LegacyState.load_or_default(TEST_LEGACY).is_role_unlocked(R.LANISTA),
		"Direct Rudis -> Lanista unlocks Lanista in Legacy")
	_check(r_lan.autosave(), "Direct Rudis -> Lanista autosaves to slot")

	# ==================================================================
	# 6. Backward-compatible loading of pre-Sprint-2 save file
	# ==================================================================
	var old_cfg := ConfigFile.new()
	old_cfg.set_value("career", "active", true)
	old_cfg.set_value("career", "role", R.FREE_GLADIATOR)
	old_cfg.set_value("career", "player_kind", G.MURMILLO)
	old_cfg.set_value("career", "week", 4)
	old_cfg.set_value("career", "bout_number", 2)
	old_cfg.set_value("career", "wins", 2)
	old_cfg.set_value("career", "fame", 45)
	old_cfg.set_value("career", "denarii", 60)
	old_cfg.set_value("career", "health", 82.0)
	old_cfg.save(TEST_OLD_SAVE)

	var compat := CareerState.new()
	_check(compat.load_from_disk(TEST_OLD_SAVE), "pre-Sprint-2 career save loads without error")
	_check(compat.year == CareerState.START_YEAR and compat.quarter == 1 and not ("level" in compat) and not ("xp" in compat),
		"pre-Sprint-2 save defaults missing year/quarter safely")
	_check(compat.contract_offers.size() == 3 and compat.contracts.size() == 2,
		"pre-Sprint-2 Free Gladiator save populates auctoramentum offers cleanly")

	# ==================================================================
	# 7. UI & Persistent Top Status Bar across Slave, Free, Lanista & Result
	# ==================================================================
	_main.new_career_slot = TEST_SLOT
	_main.menu.select_role(R.SLAVE)
	_main.start_career_mode(true)
	await _wait(2)
	var ls: LudusScreen = _main.menu.get_ludus_screen()
	var bar := ls.get_status_bar()
	var bar_texts := ls.get_status_bar_texts()
	_check(bar.visible and bar_texts["hp"].contains("100/100") and bar_texts["money"].contains("Denarii") and bar_texts["rank"].contains("Tiro") and bar_texts["date"].contains("AD 80"),
		"Slave Ludus persistent top status bar shows HP, money, rank, and date/quarter")
	var slave_min := ls.get_ludus_root().get_combined_minimum_size()
	_check(slave_min.x <= 1280.0 and slave_min.y <= 720.0,
		"Slave Ludus with status bar fits inside 1280x720 (%.0fx%.0f)" % [slave_min.x, slave_min.y])

	# Palus drill & Rest a Quarter buttons update status bar live & autosave.
	var ui_skill_before: float = _main.career.skill_bonus
	ls.get_action_button("palus_train").pressed.emit()
	await _wait(2)
	_check(_main.career.actions_left == 1 and _main.career.skill_bonus > ui_skill_before,
		"UI Palus Post Drill button executes palus_train and updates career")

	_main.career.health = 50.0
	_main.menu.refresh_ludus(_main.career)
	await _wait(1)
	ls.get_action_button("rest_quarter").pressed.emit()
	await _wait(2)
	bar_texts = ls.get_status_bar_texts()
	_check(_main.career.quarter == 2 and bar_texts["date"].contains("Q2") and bar_texts["hp"].contains("90/100"),
		"UI Rest a Quarter button advances status bar to Q2 and heals HP live")

	# Trigger Rudis 3-way choice UI and verify all 3 choice buttons are visible + status bar stays visible.
	_main.career.bout_number = CareerState.TOTAL_BOUTS
	var ui_freed: Dictionary = _main.career.record_bout_result(true, 80.0)
	_main.menu.show_career_result(_main.career, ui_freed)
	await _wait(2)
	_check(bar.visible and ls.get_result_primary_button().visible and ls.get_result_alt_button().visible and ls.get_result_retire_button().visible,
		"Rudis result screen keeps status bar visible and presents all 3 choice buttons")
	_check(ls.get_popularity_bar().value > 0.0,
		"Popularity ProgressBar updates live with fighter Fame (%.0f)" % ls.get_popularity_bar().value)

	# Click primary -> Sign Auctoramentum -> Free Gladiator Ludus with 3 offers.
	ls.get_result_primary_button().pressed.emit()
	await _wait(2)
	_check(_main.career.role == R.FREE_GLADIATOR and ls.is_ludus_visible() and ls.get_auctoramentum_button(0).visible,
		"Choosing Sign Auctoramentum opens Free Gladiator Ludus with auctoramentum offer buttons")
	var free_min := ls.get_ludus_root().get_combined_minimum_size()
	_check(free_min.x <= 1280.0 and free_min.y <= 720.0,
		"Free Gladiator Ludus fits inside 1280x720 (%.0fx%.0f)" % [free_min.x, free_min.y])

	# Sign offer 0 via UI button.
	ls.get_auctoramentum_button(0).pressed.emit()
	await _wait(2)
	_check(_main.career.has_active_contract() and ls.get_contract_button(0).visible,
		"Clicking auctoramentum offer button signs contract and reveals weekly bout pairings")

	# Complete contract and choose Become a Lanista via UI -> check Lanista Ludus fit & status bar.
	_main.career.active_contract["bouts_remaining"] = 1
	var ui_fc: Dictionary = _main.career.record_bout_result(true, 85.0)
	_main.menu.show_career_result(_main.career, ui_fc)
	await _wait(2)
	ls.get_result_primary_button().pressed.emit()
	await _wait(2)
	_check(_main.career.role == R.LANISTA and ls.is_ludus_visible() and bar.visible,
		"Completing auctoramentum and choosing Become a Lanista opens Lanista Ludus with status bar")
	var lan_min := ls.get_ludus_root().get_combined_minimum_size()
	_check(lan_min.x <= 1280.0 and lan_min.y <= 720.0,
		"Lanista Ludus with status bar & roster fits inside 1280x720 (%.0fx%.0f)" % [lan_min.x, lan_min.y])

	_cleanup()
	print("SPRINT 2 TEST SUMMARY: %d / %d checks passed." % [_checks - _failures, _checks])
	quit(0 if _failures == 0 else 1)

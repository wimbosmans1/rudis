extends SceneTree
## Targeted test suite for Phase 2 Career Progression & Legacy Unlocks (Job 10):
## Slave -> Free Gladiator -> Lanista, persistent user://legacy.cfg, contracts,
## Masterwork gear, Lanista roster management, permadeath/bankruptcy, and UI fit.
##   godot --headless --path . --fixed-fps 60 --script res://tests/career_phase2_test.gd

const TEST_CAREER_SAVE := "user://career_phase2_test.cfg"
const TEST_LEGACY_SAVE := "user://legacy_phase2_test.cfg"

var _main: Node2D
var _passes := 0
var _failures := 0


func _remove_if_exists(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _initialize() -> void:
	_remove_if_exists(CareerState.SAVE_PATH)
	_remove_if_exists(LegacyState.SAVE_PATH)
	_remove_if_exists(TEST_CAREER_SAVE)
	_remove_if_exists(TEST_LEGACY_SAVE)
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
		await physics_frame


func _run() -> void:
	await _wait(3)
	var G := Fighter.GladiatorClass
	var R := CareerState.Role

	# ------------------------------------------------------------------
	# 1. LegacyState persistence & survival across permadeath
	# ------------------------------------------------------------------
	var leg := LegacyState.new()
	_check(leg.is_role_unlocked(R.SLAVE) and not leg.is_role_unlocked(R.FREE_GLADIATOR) and not leg.is_role_unlocked(R.LANISTA),
		"fresh LegacyState unlocks only Slave")
	_check(not leg.has_history() and leg.summary_text() == "", "fresh LegacyState has no history summary")

	leg.record_run_started(R.SLAVE)
	leg.record_rudis_earned(118)
	_check(leg.is_role_unlocked(R.FREE_GLADIATOR) and leg.rudis_earned == 1 and leg.best_fame == 118 and leg.highest_role == R.FREE_GLADIATOR,
		"recording Rudis unlocks Free Gladiator and updates lifetime stats")
	_check(leg.save_to_disk(TEST_LEGACY_SAVE), "LegacyState saves to disk")

	var leg_loaded := LegacyState.new()
	_check(leg_loaded.load_from_disk(TEST_LEGACY_SAVE), "LegacyState loads from disk")
	_check(leg_loaded.is_role_unlocked(R.FREE_GLADIATOR) and leg_loaded.rudis_earned == 1 and leg_loaded.runs_played == 1 and leg_loaded.best_fame == 118,
		"loaded LegacyState preserves unlocks, rudis_earned, runs_played, best_fame")
	_check(leg_loaded.summary_text().contains("1 Rudis") and leg_loaded.summary_text().contains("Free Gladiator"),
		"LegacyState summary_text formats compact 1-line summary")

	# ------------------------------------------------------------------
	# 2. Slave Bout 6 -> Rudis -> Seamless promotion to Free Gladiator
	# ------------------------------------------------------------------
	_remove_if_exists(TEST_LEGACY_SAVE)
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY_SAVE
	c.start_new(G.RETIARIUS, 404)
	c.strength_bonus = 0.08
	c.endurance_bonus = 0.06
	c.skill_bonus = 0.10
	c.gear_tier = CareerState.GearTier.FINE_FORGED
	c.gear_condition = 92.0
	c.denarii = 48
	c.fame = 95
	c.bout_number = CareerState.TOTAL_BOUTS
	c.wins = 5

	var rudis_out := c.record_bout_result(true, 74.0)
	_check(str(rudis_out["outcome"]) == "freed" and c.status == "freed" and not c.active,
		"Slave Bout 6 victory returns 'freed' outcome")
	var leg_after_rudis := LegacyState.load_or_default(TEST_LEGACY_SAVE)
	_check(leg_after_rudis.is_role_unlocked(R.FREE_GLADIATOR) and leg_after_rudis.rudis_earned == 1,
		"winning Slave Bout 6 permanently unlocks Free Gladiator in legacy file")

	var pre_denarii := c.denarii
	var pre_fame := c.fame
	var pre_hp := c.health
	var pre_cond := c.gear_condition
	var promoted_free := c.promote_to_free_gladiator()
	_check(promoted_free and c.active and c.role == R.FREE_GLADIATOR and c.bout_number == 1,
		"promote_to_free_gladiator seamlessly continues same run in Free Gladiator role")
	_check(c.player_kind == G.RETIARIUS and is_equal_approx(c.strength_bonus, 0.08) and is_equal_approx(c.skill_bonus, 0.10),
		"promoted Free Gladiator preserves exact class and Layer 1 training")
	_check(c.gear_tier == CareerState.GearTier.FINE_FORGED and is_equal_approx(c.gear_condition, pre_cond) and is_equal_approx(c.health, pre_hp),
		"promoted Free Gladiator preserves gear tier, condition and HP")
	_check(c.denarii == pre_denarii + CareerState.RUDIS_FREEDOM_BONUS and c.fame == pre_fame,
		"promoted Free Gladiator keeps fame and receives Rudis freedom bonus (+%dd)" % CareerState.RUDIS_FREEDOM_BONUS)
	_check(c.contracts.size() == 2, "promoted Free Gladiator generates 2 weekly contracts")

	# Permadeath as Free Gladiator keeps Legacy unlocks intact!
	c.forced_missio_roll = 0.99
	var dead_free := c.record_bout_result(false, 0.0)
	_check(str(dead_free["outcome"]) == "dead" and not c.active, "Free Gladiator defeat with high roll causes permadeath")
	var leg_after_death := LegacyState.load_or_default(TEST_LEGACY_SAVE)
	_check(leg_after_death.is_role_unlocked(R.FREE_GLADIATOR) and leg_after_death.rudis_earned == 1,
		"Legacy unlocks survive permadeath intact")

	# ------------------------------------------------------------------
	# 3. Free Gladiator fresh start, contracts, Masterwork gear, Lanista unlock
	# ------------------------------------------------------------------
	var fg := CareerState.new()
	fg.legacy_path = TEST_LEGACY_SAVE
	fg.start_role(R.FREE_GLADIATOR, G.THRAEX, 505)
	_check(fg.role == R.FREE_GLADIATOR and fg.gear_tier == CareerState.GearTier.STANDARD and fg.denarii == CareerState.FREE_START_DENARII and fg.fame == CareerState.FREE_START_FAME,
		"fresh Free Gladiator starts with Standard gear, 40 Denarii and 30 Fame")
	_check(is_equal_approx(fg.strength_bonus, 0.0) and is_equal_approx(fg.endurance_bonus, 0.0) and is_equal_approx(fg.skill_bonus, 0.0),
		"fresh Free Gladiator starts at veteran 0% baseline (no rookie penalty)")

	# All 6 classes get 2 realistic contracts where High-Stakes is tougher & pays more.
	var contracts_ok := true
	for kind in Fighter.CLASS_ORDER:
		var tmp := CareerState.new()
		tmp.start_role(R.FREE_GLADIATOR, kind, 600 + int(kind))
		if tmp.contracts.size() != 2:
			contracts_ok = false
			break
		var std_c: Dictionary = tmp.contracts[0]
		var hi_c: Dictionary = tmp.contracts[1]
		if not Fighter.is_realistic_pairing(kind, int(std_c["opponent_kind"])):
			contracts_ok = false
		if not Fighter.is_realistic_pairing(kind, int(hi_c["opponent_kind"])):
			contracts_ok = false
		if int(hi_c["purse"]) <= int(std_c["purse"]) or int(hi_c["fame"]) <= int(std_c["fame"]):
			contracts_ok = false
		if float(hi_c["reaction_time"]) >= float(std_c["reaction_time"]):
			contracts_ok = false
	_check(contracts_ok, "Free Gladiator Standard & High-Stakes contracts obey realistic pairings and reward scaling for all 6 types")

	var std_purse := int(fg.current_bout_spec()["purse"])
	_check(fg.select_contract(1) and fg.selected_contract_index == 1 and int(fg.current_bout_spec()["purse"]) > std_purse,
		"select_contract(1) switches to High-Stakes contract with higher purse")

	# Higher training cap (+24%) and Masterwork gear upgrade (85d).
	fg.strength_bonus = 0.20
	fg.actions_left = 2
	var tr_res := fg.train("strength")
	_check(bool(tr_res["ok"]) and is_equal_approx(fg.strength_bonus, 0.24) and not fg.can_train("strength"),
		"Free Gladiator can train up to +24% cap")

	fg.gear_tier = CareerState.GearTier.FINE_FORGED
	fg.denarii = 100
	fg.actions_left = 2
	_check(fg.next_upgrade_cost() == 85 and fg.next_upgrade_name() == "Masterwork",
		"Free Gladiator next upgrade after Fine Forged is Masterwork (85d)")
	var mw_res := fg.upgrade_gear()
	_check(bool(mw_res["ok"]) and fg.gear_tier == CareerState.GearTier.MASTERWORK and fg.denarii == 15,
		"upgrading to Masterwork advances tier and deducts 85 Denarii")
	_check(not fg.can_upgrade_gear(), "cannot upgrade past Masterwork")

	var f_node: Fighter = _main.player
	f_node.apply_class(G.THRAEX)
	var base_blk := f_node.block_strength
	f_node.apply_career_modifiers({"gear_tier": CareerState.GearTier.MASTERWORK, "gear_condition": 100.0})
	_check(is_equal_approx(f_node.damage_multiplier, 1.10) and is_equal_approx(f_node.taken_scale, 0.92) and f_node.block_strength > base_blk,
		"Masterwork gear applies +10% weapon dmg, -8% dmg taken and +7% block on Fighter")

	# Completing Free Gladiator Bout 6 unlocks Lanista and promotes seamlessly.
	fg.bout_number = CareerState.FREE_TOTAL_BOUTS
	fg.wins = 5
	fg.denarii = 60
	var fg_champ := fg.record_bout_result(true, 80.0)
	_check(str(fg_champ["outcome"]) == "free_champion" and fg.status == "free_champion",
		"winning Free Gladiator Bout 6 returns 'free_champion'")
	var leg_lanista := LegacyState.load_or_default(TEST_LEGACY_SAVE)
	_check(leg_lanista.is_role_unlocked(R.LANISTA) and leg_lanista.highest_role == R.LANISTA,
		"completing Free Gladiator circuit permanently unlocks Lanista in legacy file")

	var pre_lan_denarii := fg.denarii
	_check(fg.promote_to_lanista() and fg.active and fg.role == R.LANISTA and fg.roster.size() == 2,
		"promote_to_lanista founds a 2-fighter Capua ludus")
	_check(fg.denarii == pre_lan_denarii + CareerState.LANISTA_PROMOTION_BONUS and int(fg.roster[0]["kind"]) == G.THRAEX and int(fg.roster[0]["gear_tier"]) == CareerState.GearTier.MASTERWORK,
		"promoted Lanista carries champion fighter (with Masterwork gear) + founding bonus")

	# ------------------------------------------------------------------
	# 4. Lanista roster management, save/load, permadeath, bankruptcy, milestone
	# ------------------------------------------------------------------
	var lan := CareerState.new()
	lan.legacy_path = TEST_LEGACY_SAVE
	lan.start_role(R.LANISTA, G.MURMILLO, 707)
	_check(lan.role == R.LANISTA and lan.living_roster_count() == 2 and lan.denarii == CareerState.LANISTA_START_DENARII,
		"fresh Lanista starts with 2 living fighters and 75 Denarii")

	# Per-fighter training persists across selection switches.
	var f0_str0 := float(lan.roster[0]["strength_bonus"])
	var f1_str0 := float(lan.roster[1]["strength_bonus"])
	lan.train("strength")
	_check(is_equal_approx(float(lan.roster[0]["strength_bonus"]), f0_str0 + CareerState.TRAIN_STEP),
		"training updates selected Lanista fighter #0")
	_check(lan.select_fighter(1) and is_equal_approx(lan.strength_bonus, f1_str0),
		"selecting fighter #1 switches active stats cleanly")
	_check(Fighter.is_realistic_pairing(lan.player_kind, lan.opponent_kind),
		"switching active Lanista fighter keeps opponent pairing realistic")

	# Recruit up to max 3.
	lan.actions_left = 2
	var rec := lan.recruit_gladiator(G.HOPLOMACHUS)
	_check(bool(rec["ok"]) and lan.living_roster_count() == 3 and lan.denarii == CareerState.LANISTA_START_DENARII - CareerState.RECRUIT_COST,
		"Recruit adds 3rd fighter for 35 Denarii")
	lan.denarii = 200
	lan.actions_left = 2
	_check(not lan.can_recruit(), "cannot recruit past max roster of 3")

	# Save/load round-trip for Lanista roster.
	_check(lan.save_to_disk(TEST_CAREER_SAVE), "Lanista career saves to disk")
	var lan_loaded := CareerState.new()
	_check(lan_loaded.load_from_disk(TEST_CAREER_SAVE) and lan_loaded.role == R.LANISTA and lan_loaded.roster.size() == 3 and lan_loaded.selected_fighter_index == 1,
		"Lanista career loads roster, role and selected fighter from disk")
	lan_loaded.clear_save(TEST_CAREER_SAVE)

	# Fighter permadeath while another fighter survives -> ludus continues.
	lan.select_fighter(2)
	lan.forced_missio_roll = 0.99
	var fd_out := lan.record_bout_result(false, 0.0)
	_check(str(fd_out["outcome"]) == "fighter_dead" and lan.active and lan.living_roster_count() == 2 and not bool(lan.roster[2]["alive"]),
		"Lanista fighter permadeath removes that fighter while ludus continues")
	_check(bool(lan.selected_fighter().get("alive", false)), "Lanista auto-selects a living fighter after a death")

	# Bankruptcy when last fighter dies and denarii < RECRUIT_COST.
	var bank := CareerState.new()
	bank.legacy_path = TEST_LEGACY_SAVE
	bank.start_role(R.LANISTA, G.SECUTOR, 808)
	bank.roster[1]["alive"] = false
	bank.denarii = 10
	bank.forced_missio_roll = 0.99
	var b_out := bank.record_bout_result(false, 0.0)
	_check(str(b_out["outcome"]) == "bankrupt" and not bank.active and bank.status == "bankrupt",
		"Lanista goes bankrupt when 0 living fighters remain and denarii < 35")
	_check(LegacyState.load_or_default(TEST_LEGACY_SAVE).is_role_unlocked(R.LANISTA),
		"Legacy unlocks survive Lanista bankruptcy")

	# Master of Capua milestone at 6 Lanista wins & 200+ Fame.
	var mile := CareerState.new()
	mile.legacy_path = TEST_LEGACY_SAVE
	mile.start_role(R.LANISTA, G.PROVOCATOR, 909)
	mile.lanista_wins = CareerState.LANISTA_MILESTONE_BOUTS - 1
	mile.fame = 190
	var m_out := mile.record_bout_result(true, 75.0)
	_check(str(m_out["outcome"]) == "lanista_milestone" and mile.active and mile.lanista_milestone_reached,
		"reaching 6 Lanista wins & 200+ Fame triggers Master of Capua milestone while keeping ludus active")

	# ------------------------------------------------------------------
	# 5. End-to-end UI: Title role selector, Legacy display, all 3 Ludus views & Result fit
	# ------------------------------------------------------------------
	_main.career.legacy_path = TEST_LEGACY_SAVE
	var fresh_leg := LegacyState.new()
	_main.menu.set_legacy(fresh_leg)
	_check(not _main.menu.get_role_button(R.SLAVE).disabled, "New Career: Slave role button is enabled initially")
	_check(_main.menu.get_role_button(R.FREE_GLADIATOR).disabled and _main.menu.get_role_button(R.FREE_GLADIATOR).text.contains("Locked"),
		"New Career: Free Gladiator role button is disabled & marked Locked initially")
	_check(_main.menu.get_role_button(R.LANISTA).disabled and _main.menu.get_role_button(R.LANISTA).text.contains("Locked"),
		"New Career: Lanista role button is disabled & marked Locked initially")
	_check(not _main.menu.get_legacy_label().visible, "Main Menu: Legacy summary hidden before any runs/Rudis")

	var full_leg := LegacyState.load_or_default(TEST_LEGACY_SAVE)
	full_leg.record_run_started(R.SLAVE)
	_main.menu.set_legacy(full_leg)
	await _wait(2)
	_check(not _main.menu.get_role_button(R.FREE_GLADIATOR).disabled and not _main.menu.get_role_button(R.LANISTA).disabled,
		"New Career: unlocked roles become enabled in role selector")
	_check(_main.menu.get_legacy_label().visible and _main.menu.get_legacy_label().text.contains("Legacy:"),
		"Main Menu: 1-line Legacy summary displays when history exists")

	_main.menu.show_new_career()
	await _wait(2)
	var title_col: Control = _main.menu._new_career_screen.get_child(0).get_child(0)
	var title_size := title_col.get_combined_minimum_size()
	_check(title_size.x <= 1280.0 and title_size.y <= 720.0,
		"New Career setup with Role selector fits within 1280 x 720 (%.0f x %.0f)" % [title_size.x, title_size.y])

	# UI flow: Slave Bout 6 win -> Continue as Free Gladiator -> select contract -> Free Champ -> Become Lanista -> Enter Arena.
	_main.menu.select_role(R.SLAVE)
	_main.start_career_mode(true)
	await _wait(2)
	var slave_ludus_size: Vector2 = _main.menu.get_ludus_screen().get_ludus_root().get_combined_minimum_size()
	_check(slave_ludus_size.x <= 1280.0 and slave_ludus_size.y <= 720.0,
		"Slave Ludus fits within 1280 x 720 (%.0f x %.0f)" % [slave_ludus_size.x, slave_ludus_size.y])

	# Simulate winning Slave Bout 6 via UI result screen.
	_main.career.bout_number = CareerState.TOTAL_BOUTS
	var ui_freed: Dictionary = _main.career.record_bout_result(true, 70.0)
	_main.menu.show_career_result(_main.career, ui_freed)
	await _wait(2)
	var prim_btn: Button = _main.menu.get_ludus_screen().get_result_primary_button()
	_check(prim_btn.text == "Continue as Free Gladiator", "Rudis result screen primary CTA is 'Continue as Free Gladiator'")
	var freed_res_size: Vector2 = _main.menu.get_ludus_screen().get_result_root().get_combined_minimum_size()
	_check(freed_res_size.x <= 1280.0 and freed_res_size.y <= 720.0,
		"Rudis Result screen fits within 1280 x 720 (%.0f x %.0f)" % [freed_res_size.x, freed_res_size.y])

	# Click Continue as Free Gladiator!
	prim_btn.pressed.emit()
	await _wait(2)
	_check(_main.menu.is_ludus_visible() and _main.career.role == R.FREE_GLADIATOR,
		"clicking 'Continue as Free Gladiator' opens Free Gladiator Ludus")
	var free_ludus_size: Vector2 = _main.menu.get_ludus_screen().get_ludus_root().get_combined_minimum_size()
	_check(free_ludus_size.x <= 1280.0 and free_ludus_size.y <= 720.0,
		"Free Gladiator Ludus (with 2 contracts) fits within 1280 x 720 (%.0f x %.0f)" % [free_ludus_size.x, free_ludus_size.y])

	# Click High-Stakes contract button.
	_main.menu.get_ludus_screen().get_contract_button(1).pressed.emit()
	await _wait(2)
	_check(_main.career.selected_contract_index == 1, "UI High-Stakes contract button selects contract 1")

	# Simulate winning Free Gladiator Bout 6 -> Found Your Ludus (Become Lanista).
	_main.career.bout_number = CareerState.FREE_TOTAL_BOUTS
	var ui_champ: Dictionary = _main.career.record_bout_result(true, 76.0)
	_main.menu.show_career_result(_main.career, ui_champ)
	await _wait(2)
	_check(prim_btn.text == "Found Your Ludus (Become Lanista)",
		"Free Gladiator championship result CTA is 'Found Your Ludus (Become Lanista)'")
	prim_btn.pressed.emit()
	await _wait(2)
	_check(_main.menu.is_ludus_visible() and _main.career.role == R.LANISTA and _main.career.living_roster_count() == 2,
		"clicking 'Found Your Ludus' opens Lanista Ludus with 2 fighters")
	var lan_ludus_size: Vector2 = _main.menu.get_ludus_screen().get_ludus_root().get_combined_minimum_size()
	_check(lan_ludus_size.x <= 1280.0 and lan_ludus_size.y <= 720.0,
		"Lanista Ludus (with roster & recruit bar) fits within 1280 x 720 (%.0f x %.0f)" % [lan_ludus_size.x, lan_ludus_size.y])

	# Select fighter #1 and recruit fighter #2 through UI buttons, then Enter Arena.
	_main.menu.get_ludus_screen().get_roster_button(1).pressed.emit()
	await _wait(2)
	_check(_main.career.selected_fighter_index == 1, "UI roster button switches active Lanista fighter to slot 1")
	_main.career.denarii = 100
	_main.menu.refresh_ludus(_main.career)
	_main.menu.get_ludus_screen().get_recruit_button().pressed.emit()
	await _wait(2)
	_check(_main.career.living_roster_count() == 3, "UI Recruit button adds 3rd fighter to Lanista roster")

	var expected_kind: int = _main.career.player_kind
	_main.menu.get_ludus_screen().get_enter_arena_button().pressed.emit()
	await _wait(2)
	_check(_main.round_active and _main.player.gladiator_class == expected_kind,
		"Enter Arena as Lanista launches live 2D duel as the selected roster fighter")

	# Clean up all test & default save files.
	_remove_if_exists(CareerState.SAVE_PATH)
	_remove_if_exists(LegacyState.SAVE_PATH)
	_remove_if_exists(TEST_CAREER_SAVE)
	_remove_if_exists(TEST_LEGACY_SAVE)

	print("RESULT: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

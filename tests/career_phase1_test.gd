extends SceneTree
## Targeted check for Phase 1 Capua slave career (Job 9) & gear durability/upgrades (Job 18).
##   godot --headless --path . --fixed-fps 60 --script res://tests/career_phase1_test.gd

const TEST_SAVE := "user://career_phase1_test.cfg"

var _main: Node2D
var _passes := 0
var _failures := 0


func _initialize() -> void:
	# Start clean so no prior save interferes.
	if FileAccess.file_exists(CareerState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CareerState.SAVE_PATH))
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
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

	# 1. Title screen layout & Quick Duel preserved.
	_check(_main.menu.is_title_visible(), "title screen is showing")
	_check(_main.menu.get_career_button() != null and _main.menu.get_career_button().text == "Start New Career",
		"Main Menu has the Start New Career button")
	var title_col: VBoxContainer = _main.menu._title_screen.get_child(0).get_child(0)
	var title_size := title_col.get_combined_minimum_size()
	_check(title_size.x <= 1280.0 and title_size.y <= 720.0,
		"title screen fits within 1280 x 720 (%.0f x %.0f)" % [title_size.x, title_size.y])

	# 2. Starting a Capua career sets realistic rookie state & realistic opponents for all 6 types.
	var c := CareerState.new()
	c.start_new(G.MURMILLO, 12345)
	_check(c.active and c.status == "active", "new career is active")
	_check(c.week == 1 and c.bout_number == 1, "starts at Week 1, Bout 1")
	_check(c.fame == 0 and c.denarii == 15, "starts with 0 Fame and 15 Denarii peculium")
	_check(is_equal_approx(c.health, 100.0), "starts with 100 human HP")
	_check(c.gear_tier == CareerState.GearTier.WORN and is_equal_approx(c.gear_condition, 100.0),
		"starts with Worn gear at 100% condition")
	_check(c.actions_left == 2, "starts with 2 ludus actions")
	_check(c.strength_bonus < 0.0 and c.endurance_bonus < 0.0 and c.skill_bonus < 0.0,
		"rookie starts slightly below veteran baseline in Layer 1")

	var all_realistic := true
	for kind in Fighter.CLASS_ORDER:
		var tmp := CareerState.new()
		tmp.start_new(kind, 77 + int(kind))
		if not Fighter.is_realistic_pairing(kind, tmp.opponent_kind):
			all_realistic = false
	_check(all_realistic, "scheduled opponents obey realistic Roman pairings for all 6 classes")

	# 3. Ludus actions: training, rest/medicus, repair, upgrade.
	var str0 := c.strength_bonus
	var r_str := c.train("strength")
	_check(bool(r_str["ok"]) and is_equal_approx(c.strength_bonus, str0 + CareerState.TRAIN_STEP) and c.actions_left == 1,
		"Train Strength increments Layer 1 strength and consumes 1 action")

	var end0 := c.endurance_bonus
	var r_end := c.train("endurance")
	_check(bool(r_end["ok"]) and is_equal_approx(c.endurance_bonus, end0 + CareerState.TRAIN_STEP) and c.actions_left == 0,
		"Train Endurance increments Layer 1 endurance and consumes 1 action")
	_check(not c.can_train("skill"), "cannot train when 0 actions remain")

	c.actions_left = 2
	var skl0 := c.skill_bonus
	var r_skl := c.train("skill")
	_check(bool(r_skl["ok"]) and is_equal_approx(c.skill_bonus, skl0 + CareerState.TRAIN_STEP),
		"Train Skill increments Layer 1 skill")

	# Medicus (paid) vs free Rest.
	c.health = 40.0
	c.denarii = 15
	c.actions_left = 2
	var r_med := c.rest_or_heal()
	_check(bool(r_med["ok"]) and is_equal_approx(c.health, 90.0) and c.denarii == 7,
		"Medicus heals +50 HP for 8 denarii (HP %.0f, denarii %d)" % [c.health, c.denarii])

	c.health = 40.0
	c.denarii = 3
	c.actions_left = 1
	var r_rest := c.rest_or_heal()
	_check(bool(r_rest["ok"]) and is_equal_approx(c.health, 65.0) and c.denarii == 3,
		"Free Rest heals +25 HP when poor (HP %.0f, denarii %d)" % [c.health, c.denarii])

	# Repair gear.
	c.gear_condition = 55.0
	c.denarii = 10
	c.actions_left = 1
	var r_rep := c.repair_gear()
	_check(bool(r_rep["ok"]) and is_equal_approx(c.gear_condition, 100.0) and c.denarii == 5,
		"Repair Gear restores condition to 100% for 5 denarii")

	# Upgrade gear: Worn -> Standard (20d) -> Fine Forged (45d).
	c.denarii = 70
	c.actions_left = 2
	c.gear_condition = 60.0
	var r_u1 := c.upgrade_gear()
	_check(bool(r_u1["ok"]) and c.gear_tier == CareerState.GearTier.STANDARD and c.denarii == 50 and is_equal_approx(c.gear_condition, 100.0),
		"Upgrade 1 advances Worn -> Standard for 20 denarii and restores condition")
	var r_u2 := c.upgrade_gear()
	_check(bool(r_u2["ok"]) and c.gear_tier == CareerState.GearTier.FINE_FORGED and c.denarii == 5,
		"Upgrade 2 advances Standard -> Fine Forged for 45 denarii")
	c.actions_left = 1
	c.denarii = 100
	_check(not c.can_upgrade_gear(), "cannot upgrade past Fine Forged")

	# 4. Fighter integration: Layer 1 + Layer 2 modifiers without affecting Quick Duel.
	var f: Fighter = _main.player
	f.apply_class(G.MURMILLO)
	var base_str := f.strength
	var base_end := f.endurance
	var base_skl := f.skill
	var base_dmg := f.damage_multiplier
	var base_blk := f.block_strength
	var base_taken := f.taken_scale

	f.apply_career_modifiers({
		"strength_delta": -0.06,
		"endurance_delta": -0.05,
		"skill_delta": -0.08,
		"gear_tier": CareerState.GearTier.WORN,
		"gear_condition": 50.0,
		"start_health": 72.0,
	})
	_check(is_equal_approx(f.strength, base_str - 0.06) and is_equal_approx(f.endurance, base_end - 0.05) and is_equal_approx(f.skill, base_skl - 0.08),
		"apply_career_modifiers adjusts Layer 1 strength, endurance and skill")
	_check(f.damage_multiplier < base_dmg and f.block_strength < base_blk and f.taken_scale > base_taken,
		"Worn + low-condition gear weakens weapon, block and armour protection")
	_check(is_equal_approx(f.health, 72.0), "carried-over start_health is applied to Fighter")

	# Fine Forged at 100% improves weapon & protection.
	f.apply_class(G.MURMILLO)
	f.apply_career_modifiers({
		"gear_tier": CareerState.GearTier.FINE_FORGED,
		"gear_condition": 100.0,
	})
	_check(f.damage_multiplier > 1.05 and f.taken_scale < 0.96 and f.block_strength > base_blk,
		"Fine Forged gear boosts weapon damage, armour protection and block")

	# Re-applying class for Quick Duel resets damage_multiplier & stats cleanly.
	f.apply_class(G.MURMILLO)
	_check(is_equal_approx(f.damage_multiplier, 1.0) and is_equal_approx(f.strength, base_str) and is_equal_approx(f.block_strength, base_blk),
		"Quick Duel apply_class resets all career modifiers cleanly")

	# 5. Persistence round-trip.
	var cs := CareerState.new()
	cs.start_new(G.THRAEX, 42)
	cs.denarii = 33
	cs.fame = 19
	cs.health = 77.0
	cs.gear_tier = CareerState.GearTier.STANDARD
	cs.gear_condition = 82.0
	_check(cs.save_to_disk(TEST_SAVE), "career saves to disk")
	var loaded := CareerState.new()
	_check(loaded.load_from_disk(TEST_SAVE), "career loads from disk")
	_check(loaded.player_kind == G.THRAEX and loaded.denarii == 33 and loaded.fame == 19 and loaded.gear_tier == CareerState.GearTier.STANDARD,
		"loaded career preserves class, denarii, fame and gear tier")
	loaded.clear_save(TEST_SAVE)
	_check(not CareerState.has_saved_career(TEST_SAVE), "clear_save removes saved career")

	# 6. Bout outcomes: win, missio, permadeath, and Rudis freedom.
	var run_c := CareerState.new()
	run_c.start_new(G.SECUTOR, 101)
	var d0 := run_c.denarii
	var win1 := run_c.record_bout_result(true, 78.0)
	_check(str(win1["outcome"]) == "win", "Bout 1 win returns outcome 'win'")
	_check(run_c.denarii == d0 + 14 and run_c.fame == 17, "Bout 1 clean win awards purse (12d + 20% slave share = 14d) + fame (12 + 5 clean)")
	_check(run_c.week == 2 and run_c.bout_number == 2 and run_c.actions_left == 2, "win advances to Week 2, Bout 2 with 2 actions")
	_check(is_equal_approx(run_c.health, 78.0) and run_c.gear_condition < 100.0, "win carries over HP and applies gear wear")
	_check(Fighter.is_realistic_pairing(run_c.player_kind, run_c.opponent_kind), "Bout 2 opponent is still realistic")

	# Missio on defeat.
	run_c.forced_missio_roll = 0.01
	var m_out := run_c.record_bout_result(false, 0.0)
	_check(str(m_out["outcome"]) == "missio" and run_c.active and run_c.missio_count == 1,
		"defeat with low roll grants missio and keeps career alive")
	_check(is_equal_approx(run_c.health, CareerState.MISSIO_RECOVERY_HP) and run_c.bout_number == 2,
		"missio recovers to 25 HP and keeps player on Bout 2")

	# Permadeath on defeat.
	var dead_c := CareerState.new()
	dead_c.start_new(G.RETIARIUS, 202)
	dead_c.forced_missio_roll = 0.99
	var d_out := dead_c.record_bout_result(false, 0.0)
	_check(str(d_out["outcome"]) == "dead" and not dead_c.active and dead_c.status == "dead",
		"defeat with high roll causes permadeath")
	_check(dead_c.cause_of_death.length() > 10, "permadeath records historical cause of death")

	# Winning Bout 6 awards the Rudis.
	var champ_c := CareerState.new()
	champ_c.start_new(G.HOPLOMACHUS, 303)
	champ_c.bout_number = CareerState.TOTAL_BOUTS
	champ_c.wins = CareerState.TOTAL_BOUTS - 1
	var f_out := champ_c.record_bout_result(true, 64.0)
	_check(str(f_out["outcome"]) == "freed" and not champ_c.active and champ_c.status == "freed",
		"winning Bout 6 awards the Rudis and completes Phase 1")
	_check(champ_c.wins == CareerState.TOTAL_BOUTS, "freedom summary records all 6 wins")

	# 7. End-to-end UI flow & 1280 x 720 fit for Ludus & Career Result screens.
	_main.menu.get_career_button().pressed.emit()
	await _wait(2)
	_check(_main.menu.is_new_career_visible(), "clicking Start New Career opens the New Career setup")
	_main.menu.get_start_career_button().pressed.emit()
	await _wait(3)
	_check(_main.menu.is_ludus_visible(), "clicking Start Career opens the Capua Ludus screen")
	var ludus_root: Control = _main.menu.get_ludus_screen().get_ludus_root()
	var ludus_min: Vector2 = ludus_root.get_combined_minimum_size()
	_check(ludus_min.x <= 1280.0 and ludus_min.y <= 720.0,
		"Ludus screen fits within 1280 x 720 (%.0f x %.0f)" % [ludus_min.x, ludus_min.y])

	# Perform a Ludus action through the UI button.
	var acts_before: int = _main.career.actions_left
	_main.menu.get_ludus_screen().get_action_button("train_strength").pressed.emit()
	await _wait(2)
	_check(_main.career.actions_left == acts_before - 1, "UI Train Strength button consumes 1 ludus action")

	# Enter Arena from Ludus.
	_main.menu.get_ludus_screen().get_enter_arena_button().pressed.emit()
	await _wait(2)
	_check(_main.round_active and _main.in_career_mode and not _main.menu.is_ludus_visible(),
		"Enter Arena launches live 2D duel in career mode")
	_check(is_equal_approx(_main.ai_controller.reaction_time, 0.36 * 1.07),
		"Bout 1 Novice AI uses realistic slower reaction time (%.2f)" % _main.ai_controller.reaction_time)

	# Finish the bout with player winning and verify Career Result screen appears.
	_main.player.health = 82.0
	_main.opponent.health = 0.0
	_main._on_fighter_died(_main.opponent)
	var frames := 0
	while not _main.menu.is_career_result_visible() and frames < 600:
		await physics_frame
		frames += 1
	_check(_main.menu.is_career_result_visible(), "winning a career bout shows the Career Result screen")
	var res_min: Vector2 = _main.menu.get_ludus_screen().get_result_root().get_combined_minimum_size()
	_check(res_min.x <= 1280.0 and res_min.y <= 720.0,
		"Career Result screen fits within 1280 x 720 (%.0f x %.0f)" % [res_min.x, res_min.y])

	# Return to Ludus, then back to Title, then Quick Duel still works with default AI.
	_main.menu.career_return_ludus_pressed.emit()
	await _wait(2)
	_check(_main.menu.is_ludus_visible() and _main.career.bout_number == 2,
		"Return to Ludus advances cleanly to Bout 2")
	_main.menu.career_title_pressed.emit()
	await _wait(2)
	_check(_main.menu.is_title_visible() and not _main.in_career_mode, "Title button returns cleanly to Title screen")
	_main.start_round()
	await _wait(2)
	_check(not _main.in_career_mode and is_equal_approx(_main.ai_controller.reaction_time, _main.DEFAULT_AI_REACTION),
		"Quick Duel after Career restores default AI reaction time and non-career mode")

	# Clean up save file created during test.
	_main.career.clear_save()

	print("RESULT: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

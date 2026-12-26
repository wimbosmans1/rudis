extends SceneTree
## Sprint 6 (Job 35): Roman gladiator economics & unified money model tests.
## Verifies:
## 1. Cost-bearer matrix across all 6 roles.
## 2. Itemized quarterly upkeep & backward compatibility.
## 3. Municipal / Senatorial / Imperial subsidies on hosted munera.
## 4. Death compensation paid to Lanista & charged to Editor / Senator / Emperor.
## 5. Sponsiones (betting) odds, validation, win/draw/loss settlement, save/load & old saves.
## 6. Lazy Ledger & Sponsio UI overlay fits inside 1280x720 without adding startup ScrollContainers.

const TEST_SAVE := "user://sprint6_test_career.cfg"
const TEST_LEGACY := "user://sprint6_test_legacy.cfg"

var _failures := 0
var _passed := 0
var _main: Node


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("PASS: ", label)
	else:
		_failures += 1
		push_error("FAIL: " + label)
		print("FAIL: ", label)


func _initialize() -> void:
	_run()


func _run() -> void:
	_test_cost_bearer_matrix()
	_test_quarterly_upkeep()
	_test_subsidies()
	_test_death_compensation()
	_test_sponsiones_and_saves()
	await _test_ledger_ui()
	_cleanup()
	print("SPRINT 6 TEST SUMMARY: %d passed, %d failed" % [_passed, _failures])
	quit(0 if _failures == 0 else 1)


func _cleanup() -> void:
	for p in [TEST_SAVE, TEST_LEGACY]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_cost_bearer_matrix() -> void:
	var R := CareerState.Role
	var roles := [R.SLAVE, R.FREE_GLADIATOR, R.LANISTA, R.EDITOR, R.SENATOR, R.EMPEROR]
	for r in roles:
		var mat := EconomyModel.cost_bearer_matrix(r)
		_check(mat.size() == 6, "role %s has 6 cost-bearer rows" % CareerState.role_name_of(r))
		var items: Array[String] = []
		for row in mat:
			items.append(str(row.get("item", "")))
		_check(items.has("Armour & Weapons") and items.has("Death Compensation"),
			"role %s matrix covers armour/weapons and death compensation" % CareerState.role_name_of(r))


func _test_quarterly_upkeep() -> void:
	var R := CareerState.Role
	var G := Fighter.GladiatorClass

	# Slave: 0d base upkeep (borne by lanista).
	var slave := CareerState.new()
	slave.legacy_path = TEST_LEGACY
	slave.start_role(R.SLAVE, G.MURMILLO, 601)
	var d_s0 := slave.denarii
	var rq_s := slave.rest_quarter()
	_check(bool(rq_s["ok"]) and int(rq_s["upkeep_paid"]) == 0 and slave.denarii == d_s0,
		"Slave pays 0d base quarterly upkeep on rest_quarter")

	# Free Gladiator: 4d personal upkeep (2 food + 2 lodgings).
	var fg := CareerState.new()
	fg.legacy_path = TEST_LEGACY
	fg.start_role(R.FREE_GLADIATOR, G.THRAEX, 602)
	var d_f0 := fg.denarii
	var rq_f := fg.rest_quarter()
	var u_f: Dictionary = rq_f["upkeep"]
	_check(int(u_f["food"]) == EconomyModel.FREE_FOOD_UPKEEP and int(u_f["lodgings"]) == EconomyModel.FREE_LODGINGS_UPKEEP
		and int(rq_f["upkeep_paid"]) == 4 and fg.denarii == d_f0 - 4,
		"Free Gladiator pays 4d itemized personal upkeep on rest_quarter")

	# Lanista: 4d per living fighter (2 food + 1 medici + 1 guards).
	var lan := CareerState.new()
	lan.legacy_path = TEST_LEGACY
	lan.start_role(R.LANISTA, G.SECUTOR, 603)
	var living := lan.living_roster_count()
	var d_l0 := lan.denarii
	var rq_l := lan.rest_quarter()
	var u_l: Dictionary = rq_l["upkeep"]
	_check(living == 2 and int(u_l["food"]) == 4 and int(u_l["medici"]) == 2 and int(u_l["guards"]) == 2
		and int(rq_l["upkeep_paid"]) == 8 and lan.denarii == d_l0 - 8,
		"Lanista pays itemized school upkeep (4d/living fighter = 8d for 2 fighters)")
	_check(lan.economy_ledger.size() == 1 and str(lan.economy_ledger[0]["kind"]) == "upkeep",
		"Lanista rest_quarter logs itemized upkeep to economy_ledger")

	# Editor: 0d barracks upkeep (hires per munus).
	var ed := CareerState.new()
	ed.legacy_path = TEST_LEGACY
	ed.start_role(R.EDITOR, G.MURMILLO, 604)
	var d_e0 := ed.denarii
	var rq_e := ed.rest_quarter()
	_check(int(rq_e["upkeep_paid"]) == 0 and ed.denarii == d_e0,
		"Editor pays 0d barracks upkeep on rest_quarter")


func _test_subsidies() -> void:
	var R := CareerState.Role
	var G := Fighter.GladiatorClass
	var cases := [
		[R.EDITOR, EconomyModel.SUBSIDY_EDITOR, "decuriones"],
		[R.SENATOR, EconomyModel.SUBSIDY_SENATOR, "aerarium"],
		[R.EMPEROR, EconomyModel.SUBSIDY_EMPEROR, "fiscus"],
	]
	for row in cases:
		var c := CareerState.new()
		c.legacy_path = TEST_LEGACY
		c.start_role(int(row[0]), G.MURMILLO, 610 + int(row[0]))
		c.denarii = 400
		var prep := c.prepare_munus()
		_check(bool(prep["ok"]), "%s prepares munus card" % c.role_name())
		var before := c.denarii
		var res := c.record_bout_result(true, 80.0)
		var purse := int(res.get("purse", 0))
		var sub := int(res.get("subsidy", 0))
		_check(sub == int(row[1]) and str(res.get("subsidy_source", "")).to_lower().contains(str(row[2])),
			"%s receives +%dd %s subsidy on hosted munus" % [c.role_name(), int(row[1]), str(row[2])])
		_check(c.denarii == before + purse + sub,
			"%s treasury reflects purse (%dd) + subsidy (%dd)" % [c.role_name(), purse, sub])


func _test_death_compensation() -> void:
	var R := CareerState.Role
	var G := Fighter.GladiatorClass

	# Lanista receives death compensation when a roster fighter is killed.
	var lan := CareerState.new()
	lan.legacy_path = TEST_LEGACY
	lan.start_role(R.LANISTA, G.MURMILLO, 620)
	lan.forced_missio_roll = 0.99
	var d0 := lan.denarii
	var out_lan := lan.record_bout_result(false, 0.0)
	var expected_tiro_comp := EconomyModel.death_compensation_for_tier(PoliticsDecree.Tier.GREGARII)
	_check(str(out_lan["outcome"]) == "fighter_dead" and int(out_lan.get("death_compensation", 0)) == expected_tiro_comp
		and lan.denarii == d0 + expected_tiro_comp,
		"Lanista receives +%dd death compensation when a Tiro fighter is killed" % expected_tiro_comp)

	# Higher-rank fighter yields higher death compensation.
	_check(EconomyModel.death_compensation_for_tier(EconomyModel.tier_for_ludus_rank(CareerState.LudusRank.PRIMUS_PALUS)) > expected_tiro_comp,
		"Primus Palus death compensation exceeds Tiro death compensation")

	# Editor pays death compensation to supplying lanista when hired fighter is killed.
	var ed := CareerState.new()
	ed.legacy_path = TEST_LEGACY
	ed.start_role(R.EDITOR, G.MURMILLO, 621)
	ed.denarii = 500
	ed.prepare_munus()
	var d_ed0 := ed.denarii
	ed.forced_missio_roll = 0.99
	var out_ed := ed.record_bout_result(false, 0.0)
	var expected_card_comp := EconomyModel.death_compensation_for_card(ed.last_card_tiers)
	var ed_sub := int(out_ed.get("subsidy", 0))
	_check(int(out_ed.get("death_compensation_paid", 0)) == expected_card_comp
		and ed.denarii == d_ed0 - expected_card_comp + ed_sub,
		"Editor pays -%dd death compensation when hired fighter dies (net of +%dd subsidy)" % [expected_card_comp, ed_sub])


func _test_sponsiones_and_saves() -> void:
	var R := CareerState.Role
	var G := Fighter.GladiatorClass

	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(R.FREE_GLADIATOR, G.THRAEX, 630)
	c.denarii = 100
	var odds := c.current_wager_odds()
	_check(float(odds["win_mult"]) >= EconomyModel.WAGER_MIN_MULT and float(odds["win_mult"]) <= EconomyModel.WAGER_MAX_MULT,
		"Sponsio win odds multiplier is within bounds (%.2fx)" % float(odds["win_mult"]))

	# Validation checks.
	_check(not bool(c.place_wager(1, "win")["ok"]), "Rejects wager below minimum stake")
	_check(not bool(c.place_wager(999, "win")["ok"]), "Rejects wager above maximum stake")
	_check(not bool(c.place_wager(10, "invalid")["ok"]), "Rejects invalid wager pick")

	# Place & save/load round-trip.
	var p := c.place_wager(20, "win")
	_check(bool(p["ok"]) and c.has_active_wager() and c.denarii == 80, "Valid 20d sponsio deducts stake and activates wager")
	_check(not bool(c.place_wager(10, "win")["ok"]), "Rejects second simultaneous wager on same bout")
	_check(c.save_to_disk(TEST_SAVE), "Career with active wager & ledger saves to disk")
	var loaded := CareerState.new()
	_check(loaded.load_from_disk(TEST_SAVE) and loaded.has_active_wager()
		and int(loaded.active_wager["stake"]) == 20 and not loaded.economy_ledger.is_empty(),
		"Loaded career restores active_wager and economy_ledger")

	# Win settlement pays stake * multiplier and clears wager.
	var mult := float(loaded.active_wager["multiplier"])
	var d_before_win := loaded.denarii
	var win_res := loaded.record_bout_result(true, 85.0)
	var expected_payout := int(round(20.0 * mult))
	_check(not loaded.has_active_wager() and int(win_res["wager_result"]["payout"]) == expected_payout
		and loaded.denarii == d_before_win + int(win_res["purse"]) + expected_payout,
		"Winning sponsio pays %dd (%.2fx) and clears active wager" % [expected_payout, mult])

	# Draw settlement refunds stake cleanly.
	loaded.denarii = 100
	loaded.place_wager(15, "win")
	var draw_res := loaded.record_draw(true)
	_check(not loaded.has_active_wager() and str(draw_res["wager_result"]["result"]) == "refunded" and loaded.denarii == 100,
		"Draw (stantes missi) refunds 15d sponsio stake in full")

	# Loss settlement forfeits stake.
	loaded.denarii = 100
	loaded.place_wager(10, "win")
	loaded.forced_missio_roll = 0.0
	var loss_res := loaded.record_bout_result(false, 20.0)
	_check(not loaded.has_active_wager() and str(loss_res["wager_result"]["result"]) == "lost" and loaded.denarii == 90,
		"Lost sponsio forfeits 10d stake and clears active wager")

	# Backward compatibility: old save missing Sprint 6 keys loads cleanly.
	var cfg := ConfigFile.new()
	cfg.load(TEST_SAVE)
	cfg.erase_section_key("career", "active_wager")
	cfg.erase_section_key("career", "economy_ledger")
	cfg.save(TEST_SAVE)
	var old_loaded := CareerState.new()
	_check(old_loaded.load_from_disk(TEST_SAVE) and not old_loaded.has_active_wager() and old_loaded.economy_ledger.is_empty(),
		"Older save without active_wager / economy_ledger loads cleanly with defaults")


func _count_scrolls(node: Node) -> int:
	var total := 1 if node is ScrollContainer else 0
	for ch in node.get_children():
		total += _count_scrolls(ch)
	return total


func _test_ledger_ui() -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	_main = main_scene.instantiate()
	root.add_child(_main)
	await process_frame
	await process_frame

	var ls: LudusScreen = _main.menu.get_ludus_screen()
	var scrolls_before := _count_scrolls(ls)
	_main.career.legacy_path = TEST_LEGACY
	_main.career.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 640)
	ls.show_ludus(_main.career)
	await process_frame

	_check(ls.get_ledger_button() != null and ls.get_ledger_button().visible, "Ledger button is visible on Ludus screen")
	_check(not ls.is_ledger_visible(), "Ledger overlay is closed before first tap")
	_check(_count_scrolls(ls) == scrolls_before, "Ledger UI adds zero ScrollContainers on startup")

	ls.get_ledger_button().pressed.emit()
	await process_frame
	_check(ls.is_ledger_visible(), "Clicking Ledger button opens Ledger overlay lazily")
	_check(_count_scrolls(ls) == scrolls_before, "Ledger overlay itself adds zero ScrollContainers")

	var texts := ls.get_ledger_texts()
	_check(str(texts["title"]).contains("LANISTA") and str(texts["matrix"]).contains("Death Compensation")
		and str(texts["summary"]).contains("HS"),
		"Ledger overlay renders role title, cost-bearer matrix, and sestertii conversion")

	var rect := ls.ledger_overlay_rect()
	_check(rect.position.x >= 0.0 and rect.position.y >= 0.0
		and rect.position.x + rect.size.x <= 1280.5 and rect.position.y + rect.size.y <= 720.5,
		"Ledger overlay fits inside 1280x720 (%.0fx%.0f)" % [rect.size.x, rect.size.y])

	# Place and cancel a 10d wager via the Ledger UI.
	var d_ui0: int = _main.career.denarii
	ls.get_ledger_control("bet10_win").pressed.emit()
	await process_frame
	_check(_main.career.has_active_wager() and _main.career.denarii == d_ui0 - 10,
		"Ledger UI Bet 10d (Win) button places wager and updates treasury")

	ls.get_ledger_control("cancel").pressed.emit()
	await process_frame
	_check(not _main.career.has_active_wager() and _main.career.denarii == d_ui0,
		"Ledger UI Cancel Wager button refunds stake")

	ls.get_ledger_control("close").pressed.emit()
	await process_frame
	_check(not ls.is_ledger_visible(), "Ledger UI Skip / Back button closes overlay")

	_main.queue_free()
	await process_frame

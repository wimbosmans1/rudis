extends SceneTree
## Sprint 5 (Job 33): AD 177 five-tier gladiator price decree and
## Editor / Senator / Emperor politics.
##   godot --headless --path . --fixed-fps 60 --script res://tests/sprint5_test.gd

const TEST_LEGACY := "user://sprint5_legacy_test.cfg"
const TEST_SAVE := "user://sprint5_career_test.cfg"

var _main: Node2D
var _passes := 0
var _failures := 0


func _initialize() -> void:
	_clear_storage()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _clear_storage() -> void:
	for i in range(1, CareerState.SLOT_COUNT + 1):
		CareerState.delete_slot(i)
	for path in [CareerState.SAVE_PATH, LegacyState.SAVE_PATH, TEST_LEGACY, TEST_SAVE]:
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
	_test_roles_unchanged()
	_test_decree_tiers()
	_test_half_gregarii()
	_test_promotion_chain()
	_test_opinion_missilia_saves()
	_test_emperor()
	_test_edictum()
	await _test_ui_fit()
	_clear_storage()
	print("RESULT: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)


func _political(role: int) -> CareerState:
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(role, Fighter.GladiatorClass.MURMILLO, 11)
	return c


func _test_roles_unchanged() -> void:
	var R := CareerState.Role
	_check(R.SLAVE == 0 and R.FREE_GLADIATOR == 1 and R.LANISTA == 2, "existing roles keep enum values 0, 1, 2")
	_check(R.EDITOR == 3 and R.SENATOR == 4 and R.EMPEROR == 5, "EDITOR, SENATOR, EMPEROR are appended as 3, 4, 5")
	_check(CareerState.role_name_of(R.EDITOR) == "Editor" and CareerState.role_name_of(R.SENATOR) == "Senator"
		and CareerState.role_name_of(R.EMPEROR) == "Emperor", "political role names")
	_check(LegacyState.ROLE_EDITOR == 3 and LegacyState.ROLE_SENATOR == 4 and LegacyState.ROLE_EMPEROR == 5,
		"legacy role ids match career role ids")


func _test_decree_tiers() -> void:
	_check(PoliticsDecree.TIER_COUNT == 5 and PoliticsDecree.TIERS.size() == 5, "five AD 177 price tiers")
	var g: Dictionary = PoliticsDecree.tier_data(PoliticsDecree.Tier.GREGARII)
	_check(int(g["hs_min"]) == 1000 and int(g["hs_max"]) == 2000, "gregarii cost 1,000-2,000 sestertii (Meijer)")
	var third: Dictionary = PoliticsDecree.tier_data(PoliticsDecree.Tier.THIRD)
	var second: Dictionary = PoliticsDecree.tier_data(PoliticsDecree.Tier.SECOND)
	var first: Dictionary = PoliticsDecree.tier_data(PoliticsDecree.Tier.FIRST)
	_check(int(third["hs_min"]) == 3000 and int(first["hs_max"]) == 15000, "top classes span 3,000-15,000 sestertii (Meijer)")
	_check(int(second["hs_max"]) == 12000, "second class ceiling 12,000 sestertii (Meijer table)")
	var lower: Dictionary = PoliticsDecree.tier_data(PoliticsDecree.Tier.LOWER)
	_check(int(lower["hs_min"]) == 5000 and int(lower["hs_max"]) == 7000, "fifth/fourth class 5,000-7,000 sestertii (Meijer table)")
	_check(PoliticsDecree.tier_name(PoliticsDecree.Tier.FIRST).contains("Primus Palus"), "top tier is the primus palus")
	_check(PoliticsDecree.PRICE_TABLE.size() == 16, "Meijer's price table has all 16 rows")
	_check(PoliticsDecree.PRICE_TABLE[15] == [15000, "first", 150000, 200000], "table ends with first class 15,000 HS at a 150,000-200,000 HS show")
	var prev := 0
	var rising := true
	for t in PoliticsDecree.TIER_COUNT:
		var d := PoliticsDecree.tier_price_denarii(t)
		if d <= prev:
			rising = false
		prev = d
		_check(d > 0 and PoliticsDecree.tier_tooltip(t).contains("sestertii"), "tier %d has a denarii price and sestertii metadata (%d d)" % [t, d])
	_check(rising, "gameplay denarii prices rise from gregarii to primus palus")
	_check(PoliticsDecree.MUNUS_BUDGETS.size() == 5, "five munus budget categories")
	_check(int(PoliticsDecree.MUNUS_BUDGETS[1]["hs_min"]) == 30000 and int(PoliticsDecree.MUNUS_BUDGETS[4]["hs_max"]) == 200000,
		"budget bands run from 30,000 to 200,000 sestertii (Meijer)")
	_check(PoliticsDecree.SESTERTII_PER_DENARIUS == 4, "1 denarius = 4 sestertii (Magerius mosaic, Meijer)")
	_check(not PoliticsDecree.decree_in_force(-73) and not PoliticsDecree.decree_in_force(176) and PoliticsDecree.decree_in_force(177),
		"decree in force from AD 177")
	_check(PoliticsDecree.decree_status_label(-73).begins_with("Before AD 177") and PoliticsDecree.decree_status_label(177).contains("in force"),
		"decree status label distinguishes before / in force")


func _test_half_gregarii() -> void:
	var G := PoliticsDecree.Tier.GREGARII
	var ok := PoliticsDecree.validate_munus_card([G, G, G, 2, 3, 4])
	_check(bool(ok["ok"]) and int(ok["gregarii_count"]) == 3 and int(ok["total"]) == 6, "valid card: 3 of 6 gregarii accepted")
	var expect := 3 * PoliticsDecree.tier_price_denarii(G) + PoliticsDecree.tier_price_denarii(2) \
		+ PoliticsDecree.tier_price_denarii(3) + PoliticsDecree.tier_price_denarii(4)
	_check(int(ok["cost_denarii"]) == expect, "valid card rental cost sums the tier prices (%d)" % int(ok["cost_denarii"]))
	var exact := PoliticsDecree.validate_munus_card([G, 4])
	_check(bool(exact["ok"]), "exactly half gregarii is accepted")
	var bad := PoliticsDecree.validate_munus_card([G, 2, 3, 4])
	_check(not bool(bad["ok"]) and int(bad["gregarii_count"]) == 1 and int(bad["total"]) == 4, "invalid card: 1 of 4 gregarii rejected")
	_check(str(bad["reason"]).contains("at least half") and str(bad["reason"]).contains("gregarii"), "rejection gives a clear half-gregarii reason: %s" % str(bad["reason"]))
	var none := PoliticsDecree.validate_munus_card([4, 4])
	_check(not bool(none["ok"]), "card with no gregarii rejected")
	var empty := PoliticsDecree.validate_munus_card([])
	_check(not bool(empty["ok"]) and str(empty["reason"]).contains("empty"), "empty card rejected")
	var c := _political(CareerState.Role.EDITOR)
	_check(c.year == 80, "fresh Editor career starts in AD 80 (Job 49 period lock)")
	_check(bool(c.validate_munus_card(c.last_card_tiers)["ok"]), "default political card obeys the half-gregarii rule")
	var rej := c.set_munus_card([G, 3, 4, 4])
	_check(not bool(rej["ok"]) and c.last_card_tiers != [G, 3, 4, 4], "Editor card setter rejects an invalid card")
	c.last_card_tiers = [G, 3, 4, 4]
	var prep := c.prepare_munus()
	_check(not bool(prep["ok"]) and not c.munus_card_ready, "cannot hire a card that breaks the half-gregarii rule")
	_check(not c.can_enter_arena(), "headline bout blocked until a valid card is hired")
	c.last_card_tiers = [G, G, G, 2, 3, 4]
	var before := c.denarii
	prep = c.prepare_munus()
	_check(bool(prep["ok"]) and c.munus_card_ready and c.denarii == before - int(prep["cost_denarii"]), "valid card hired and rental cost paid")
	_check(c.can_enter_arena(), "headline bout available once the card is hired")


func _test_promotion_chain() -> void:
	LegacyState.clear_save(TEST_LEGACY)
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 3)
	_check(not c.can_promote_to_editor() and not c.promote_to_editor(), "ordinary lanista cannot become Editor yet")
	c.lanista_milestone_reached = true
	c.lanista_wins = CareerState.LANISTA_MILESTONE_BOUTS
	c.fame = CareerState.LANISTA_MILESTONE_FAME
	c.denarii = maxi(c.denarii, CareerState.EDITOR_PROMOTION_DENARII)
	_check(c.can_promote_to_editor(), "thriving lanista (Master of Capua) can become Editor")
	_check(c.promote_to_editor() and c.role == CareerState.Role.EDITOR, "Lanista -> Editor")
	var leg := LegacyState.load_or_default(TEST_LEGACY)
	_check(leg.is_role_unlocked(CareerState.Role.EDITOR), "Editor unlocked in Legacy")
	_check(not leg.is_role_unlocked(CareerState.Role.SENATOR), "Senator still locked")
	_check(not c.promote_to_senator(), "Editor cannot become Senator before the thresholds")
	c.editor_munera_hosted = CareerState.SENATOR_PROMOTION_MUNERA
	c.public_opinion = CareerState.SENATOR_PROMOTION_OPINION
	c.fame = CareerState.SENATOR_PROMOTION_FAME
	_check(c.promote_to_senator() and c.role == CareerState.Role.SENATOR, "Editor -> Senator")
	leg = LegacyState.load_or_default(TEST_LEGACY)
	_check(leg.is_role_unlocked(CareerState.Role.SENATOR), "Senator unlocked in Legacy")
	c.editor_munera_hosted = CareerState.EMPEROR_PROMOTION_MUNERA
	c.public_opinion = CareerState.EMPEROR_PROMOTION_OPINION
	c.fame = CareerState.EMPEROR_PROMOTION_FAME
	_check(c.promote_to_emperor() and c.role == CareerState.Role.EMPEROR, "Senator -> Emperor")
	leg = LegacyState.load_or_default(TEST_LEGACY)
	_check(leg.is_role_unlocked(CareerState.Role.EMPEROR) and leg.highest_role == LegacyState.ROLE_EMPEROR,
		"Emperor unlocked in Legacy and recorded as highest role")
	var leg2 := LegacyState.new()
	_check(leg2.load_from_disk(TEST_LEGACY) and leg2.is_role_unlocked(LegacyState.ROLE_EMPEROR), "political unlocks survive legacy save / load")

	var menu = _main.menu
	menu.set_legacy(LegacyState.new())
	menu.show_new_career()
	for r in [CareerState.Role.EDITOR, CareerState.Role.SENATOR, CareerState.Role.EMPEROR]:
		var b: Button = menu.get_role_button(r)
		_check(b != null and b.disabled and b.text.contains("(Locked)"), "New Career: %s shown as (Locked) initially" % CareerState.role_name_of(r))
	menu.set_legacy(leg2)
	for r in [CareerState.Role.EDITOR, CareerState.Role.SENATOR, CareerState.Role.EMPEROR]:
		var b2: Button = menu.get_role_button(r)
		_check(b2 != null and not b2.disabled and not b2.text.contains("Locked"), "New Career: unlocked %s can be picked" % CareerState.role_name_of(r))
	_check(menu.select_role(CareerState.Role.SENATOR) and menu.get_selected_role() == CareerState.Role.SENATOR, "New Career: Senator selectable")
	var fresh := CareerState.new()
	fresh.start_role(menu.get_selected_role(), Fighter.GladiatorClass.THRAEX, 4)
	_check(fresh.role == CareerState.Role.SENATOR and fresh.is_political_role() and not fresh.roster.is_empty(),
		"starting a Senator career keeps the Senator role and a hired roster")
	menu.set_legacy(LegacyState.new())


func _test_opinion_missilia_saves() -> void:
	var c := _political(CareerState.Role.EDITOR)
	_check(c.public_opinion == 50, "public opinion starts at 50")
	var G := PoliticsDecree.Tier.GREGARII
	c.last_card_tiers = [G, G, G, 1, 2, 3]
	c.prepare_munus()
	var op0 := c.public_opinion
	var res := c.record_bout_result(true, 80.0)
	_check(c.public_opinion > op0, "public opinion rises after a headline win (%d -> %d)" % [op0, c.public_opinion])
	_check(c.editor_munera_hosted == 1, "hosted munus counted")
	_check(str(res.get("politics_note", "")).contains("Public opinion"), "post-bout result carries the public opinion note")
	_check(not c.munus_card_ready, "card must be hired again for the next munus")
	c.prepare_munus()
	op0 = c.public_opinion
	c.forced_missio_roll = 0.0
	c.record_bout_result(false, 20.0)
	_check(c.public_opinion < op0, "public opinion falls after a headline defeat (%d -> %d)" % [op0, c.public_opinion])
	_check(c.active, "political career continues after a champion's defeat")

	var d0 := c.denarii
	op0 = c.public_opinion
	var m := c.throw_missilia()
	_check(bool(m["ok"]) and c.denarii == d0 - CareerState.MISSILIA_COST, "missilia cost denarii")
	_check(c.public_opinion == mini(100, op0 + CareerState.MISSILIA_OPINION) and c.missilia_pending, "missilia boost public opinion for the bout")
	_check(not bool(c.throw_missilia()["ok"]), "missilia can be thrown only once per bout")
	c.prepare_munus()
	c.record_bout_result(true, 80.0)
	_check(not c.missilia_pending, "missilia effect is bout-scoped and cleared after the bout")

	c.public_opinion = 63
	c.editor_munera_hosted = 4
	c.emperor_bouts_fought = 2
	c.last_card_tiers = [G, G, 1, 4, G, 2]
	_check(c.save_to_disk(TEST_SAVE), "political career saves")
	var d := CareerState.new()
	_check(d.load_from_disk(TEST_SAVE) and d.role == CareerState.Role.EDITOR, "political role survives save / load")
	_check(d.public_opinion == 63 and d.editor_munera_hosted == 4 and d.emperor_bouts_fought == 2, "public opinion, munera and imperial bouts survive save / load")
	_check(d.last_card_tiers == [G, G, 1, 4, G, 2], "last card tiers survive save / load")

	var old := CareerState.new()
	old.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.SECUTOR, 8)
	_check(old.save_to_disk(TEST_SAVE), "older-style lanista save written")
	var cfg := ConfigFile.new()
	cfg.load(TEST_SAVE)
	for key in ["public_opinion", "editor_munera_hosted", "emperor_bouts_fought", "last_card_tiers", "missilia_pending", "emperor_steps_in", "munus_card_ready"]:
		if cfg.has_section_key("career", key):
			cfg.erase_section_key("career", key)
	cfg.save(TEST_SAVE)
	var loaded := CareerState.new()
	_check(loaded.load_from_disk(TEST_SAVE) and loaded.role == CareerState.Role.LANISTA, "older save without politics fields loads as Lanista")
	_check(loaded.public_opinion == 50 and loaded.editor_munera_hosted == 0 and loaded.emperor_bouts_fought == 0 and loaded.last_card_tiers.is_empty(),
		"older save gets backward-compatible politics defaults")


func _test_emperor() -> void:
	var ed := _political(CareerState.Role.EDITOR)
	_check(not ed.set_emperor_steps_in(true) and not ed.emperor_steps_in, "Editor cannot step into the sand")
	var se := _political(CareerState.Role.SENATOR)
	_check(not se.set_emperor_steps_in(true), "Senator cannot step into the sand")
	var em := _political(CareerState.Role.EMPEROR)
	_check(em.set_emperor_steps_in(true) and em.emperor_fights_personally(), "Emperor can choose to fight personally")
	_check(em.active_fighter_display_name().contains("Emperor"), "imperial bout names the Emperor as the fighter")
	var G := PoliticsDecree.Tier.GREGARII
	em.last_card_tiers = [G, G, G, 2, 3, 4]
	em.prepare_munus()
	var fame0 := em.fame
	var op0 := em.public_opinion
	var res := em.record_bout_result(true, 90.0)
	_check(em.emperor_bouts_fought == 1, "imperial bout counted")
	_check(em.fame >= fame0 + CareerState.EMPEROR_BOUT_FAME, "imperial appearance brings massive fame (+%d)" % (em.fame - fame0))
	var note := str(res.get("politics_note", ""))
	_check(note.contains("plebeian cheers") and note.contains("senatorial scandal"), "result shows plebeian cheers vs senatorial scandal")
	_check(em.public_opinion == clampi(op0 + CareerState.OPINION_HEADLINE_WIN + CareerState.OPINION_TOP_TIER_BONUS
		+ CareerState.EMPEROR_PLEBEIAN_CHEERS + CareerState.EMPEROR_SENATE_SCANDAL, 0, 100),
		"imperial bout applies cheers and scandal to public opinion (%d -> %d)" % [op0, em.public_opinion])
	_check(not em.emperor_steps_in, "emperor toggle resets after the bout")

	em.set_emperor_steps_in(true)
	em.prepare_munus()
	em.forced_missio_roll = 0.999
	var lost := em.record_bout_result(false, 10.0)
	_check(em.active and str(lost.get("outcome", "")) == "missio", "a defeated Emperor is spared (no gladiator wounds an emperor) and the career continues")


func _test_edictum() -> void:
	var c := _political(CareerState.Role.EDITOR)
	var poster := c.editor_poster_name()
	_check(poster.begins_with("Editor "), "Editor poster name is an editor title (%s)" % poster)
	var txt := FactionsRituals.edictum_text("Capua", c.current_date_label(), "Marcus", c.player_kind, c.opponent_rank, c.opponent_kind, 0.5, poster)
	_check(txt.contains("Editor: " + poster), "edictum poster names the editor")
	var plain := FactionsRituals.edictum_text("Capua", "73 BC", "Marcus", 0, "Novice", 1, 0.5)
	_check(plain.contains("Editor: the sponsor of the munus"), "non-political poster keeps the Sprint 3 editor line")
	var emp := _political(CareerState.Role.EMPEROR)
	_check(emp.editor_poster_name() == "the Emperor", "Emperor poster names the Emperor")
	var sen := _political(CareerState.Role.SENATOR)
	_check(sen.editor_poster_name().begins_with("Senator "), "Senator poster names the Senator")


func _inside(r: Rect2) -> bool:
	return r.position.x >= -0.5 and r.position.y >= -0.5 and r.end.x <= 1280.5 and r.end.y <= 720.5


func _test_ui_fit() -> void:
	var ludus: LudusScreen = _main.menu.get_ludus_screen()
	for role in [CareerState.Role.EDITOR, CareerState.Role.SENATOR, CareerState.Role.EMPEROR]:
		var c := _political(role)
		_main.career = c
		_main.menu.show_ludus(c)
		await _wait(3)
		var bar := ludus.get_status_bar()
		_check(bar.visible and _inside(bar.get_global_rect()), "%s: status bar visible and inside 1280x720" % c.role_name())
		_check(str(ludus.get_status_bar_texts()["popularity"]) == "Opinion 50", "%s: status bar shows Public Opinion" % c.role_name())
		_check(ludus.get_edictum_text().contains("Editor: " + c.editor_poster_name()), "%s: ludus edictum names the editor" % c.role_name())
		var pb := ludus.get_politics_button()
		_check(pb != null and pb.visible and _inside(pb.get_global_rect()), "%s: Curia button visible and inside 1280x720" % c.role_name())
		ludus.open_politics(c)
		await _wait(3)
		_check(ludus.is_politics_visible(), "%s: Curia overlay opens" % c.role_name())
		var rect := ludus.politics_overlay_rect()
		_check(_inside(rect), "%s: Curia overlay fits 1280x720 (%s)" % [c.role_name(), str(rect)])
		var texts := ludus.get_politics_texts()
		_check(str(texts["decree"]).contains("half") and str(texts["decree"]).contains("AD 177"), "%s: decree rule shown in the card UI" % c.role_name())
		_check(str(texts["opinion"]).contains("Public Opinion"), "%s: opinion barometer shown" % c.role_name())
		var fits := true
		for i in 6:
			var b := ludus.get_politics_card_button(i)
			if b == null or not _inside(b.get_global_rect()):
				fits = false
		for id in ["missilia", "prepare", "play", "watch", "close"]:
			var b2 := ludus.get_politics_control(id)
			if b2 == null or not b2.visible or not _inside(b2.get_global_rect()):
				fits = false
		var eb := ludus.get_politics_control("emperor")
		if role == CareerState.Role.EMPEROR:
			fits = fits and eb.visible and _inside(eb.get_global_rect())
		else:
			fits = fits and not eb.visible
		_check(fits, "%s: card slots and action buttons fit 1280x720; emperor toggle only for Emperor" % c.role_name())
		# Break the rule and see the rejection in the UI.
		c.last_card_tiers = [4, 4, 4, 4, 4, 4]
		ludus.open_politics(c)
		await _wait(2)
		_check(str(ludus.get_politics_texts()["card"]).contains("at least half"), "%s: invalid card shows the half-gregarii reason" % c.role_name())
		_check(ludus.get_politics_control("prepare").disabled, "%s: invalid card cannot be hired" % c.role_name())
		ludus.close_politics()
	# Slave status bar unchanged.
	var s := CareerState.new()
	s.start_new(Fighter.GladiatorClass.MURMILLO, 2)
	_main.menu.show_ludus(s)
	await _wait(2)
	_check(str(ludus.get_status_bar_texts()["popularity"]).begins_with("Pop "), "Slave status bar still shows Pop")
	_check(not ludus.get_politics_button().visible, "Slave ludus hides the Curia button")

	var menu = _main.menu
	menu.set_legacy(LegacyState.new())
	menu.show_new_career()
	await _wait(3)
	var ok := true
	for r in [CareerState.Role.SLAVE, CareerState.Role.FREE_GLADIATOR, CareerState.Role.LANISTA,
			CareerState.Role.EDITOR, CareerState.Role.SENATOR, CareerState.Role.EMPEROR]:
		var b: Button = menu.get_role_button(r)
		if b == null or not _inside(b.get_global_rect()):
			ok = false
	_check(ok, "New Career: all six role buttons fit inside 1280x720")

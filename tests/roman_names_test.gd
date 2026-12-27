extends SceneTree
## Job 47: authentic Roman names for gladiators, lanistae and ludi.
##   godot --headless --path . --fixed-fps 60 --script res://tests/roman_names_test.gd

const RN = preload("res://scripts/roman_names.gd")
const TEST_SAVE := "user://career_roman_names_test.cfg"
const TEST_LEGACY := "user://legacy_roman_names_test.cfg"

var _main: Node2D
var _passes := 0
var _failures := 0
var _bad := RegEx.new()


func _initialize() -> void:
	_bad.compile("(?i)\\b(?:(?:AI[ -]?)?(?:Gladiator|Fighter|Lanista|School|Ludus|Opponent|Rival|Recruit)\\s*#?\\s*[0-9]+|AI School|Opponent|Free Agent|Nero-Bato|Marcus-Vero)\\b")
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _career(r: int, seed_value: int = 47, era: String = "") -> CareerState:
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(r, Fighter.GladiatorClass.MURMILLO, seed_value, era)
	return c


func _fighters(c: CareerState) -> Array:
	var out: Array = [c.player_name]
	for f in c.roster:
		out.append(str(f.get("name", "")))
	for f in c.market_gladiators():
		out.append(str(f.get("name", "")))
	if c.role == CareerState.Role.FREE_GLADIATOR and not c.contracts.is_empty():
		for k in c.contracts:
			out.append(str(k.get("opponent_name", "")))
	else:
		out.append(c.opponent_name)
	return out


func _unique(a: Array) -> bool:
	var seen := {}
	for x in a:
		var s := str(x)
		if s.is_empty() or seen.has(s.to_lower()):
			return false
		seen[s.to_lower()] = true
	return true


func _all_gladiators(a: Array) -> bool:
	for x in a:
		if not RN.GLADIATORS.has(str(x)):
			return false
	return true


func _is_tria(n: String) -> bool:
	return not RN.lanista_entry(n).is_empty() and n.split(" ").size() == 3


func _snapshot(c: CareerState) -> Dictionary:
	return {
		"player": c.player_name,
		"lanista": c.lanista_name,
		"school": c.school_name,
		"opponent": c.opponent_name,
		"opponent_school": c.opponent_school,
		"opponent_lanista": c.opponent_lanista,
		"fighters": _fighters(c),
		"rivals": c.rival_ludi().duplicate(true),
	}


func _no_generic(text: String) -> bool:
	return _bad.search(text) == null


func _check_career(c: CareerState, label: String) -> void:
	var fs := _fighters(c)
	_check(_all_gladiators(fs), "%s: all fighters have Roman stage names %s" % [label, str(fs)])
	_check(_unique(fs), "%s: active fighter names are unique" % label)
	var schools: Array = [c.school_name]
	var owners: Array = [c.lanista_name]
	var schools_ok := c.school_name.begins_with("Ludus ")
	var owners_ok := _is_tria(c.lanista_name)
	for r in c.rival_ludi():
		schools.append(str(r.get("name", "")))
		owners.append(str(r.get("lanista", "")))
		schools_ok = schools_ok and str(r.get("name", "")).begins_with("Ludus ")
		owners_ok = owners_ok and _is_tria(str(r.get("lanista", "")))
	_check(schools_ok and _unique(schools), "%s: schools are unique Roman ludi %s" % [label, str(schools)])
	_check(owners_ok and _unique(owners), "%s: lanistae are unique Roman tria nomina %s" % [label, str(owners)])
	var affiliated := schools.has(c.opponent_school) and owners.has(c.opponent_lanista)
	for f in c.market_gladiators():
		affiliated = affiliated and schools.has(str(f.get("ludus", ""))) and owners.has(str(f.get("lanista", "")))
	_check(affiliated, "%s: opponents and market fighters belong to named schools and lanistae" % label)


func _run() -> void:
	await process_frame
	await process_frame
	var st := root.get_node_or_null("Settings")
	var previous_latin := Terminology.use_latin()

	_check(RN.GLADIATORS.size() >= 100 and _unique(Array(RN.GLADIATORS)), "gladiator pool has at least 100 unique names")
	var exhausted: Array = Array(RN.GLADIATORS).duplicate()
	var overflow: String = RN.gladiator("overflow", exhausted)
	_check(not overflow.is_empty() and not exhausted.has(overflow) and _no_generic(overflow) and not overflow.contains("1"),
		"exhausted pool still yields a unique Roman name (%s)" % overflow)

	var eras := ["", "spartacus_73bc", "pompeii_55ad", "colosseum_80ad", "decree_177ad", "twilight_395ad"]
	var seen_schools: Array = []
	for r in range(CareerState.Role.SLAVE, CareerState.Role.EMPEROR + 1):
		for era in eras:
			var c := _career(r, 47, era)
			var label := "%s / %s" % [c.role_name(), "default" if era == "" else era]
			_check_career(c, label)
			seen_schools.append(c.school_name)
			for rival in c.rival_ludi():
				seen_schools.append(str(rival["name"]))
			var twin := _career(r, 47, era)
			_check(_snapshot(c) == _snapshot(twin), "%s: same seed generates identical names" % label)

	for historic in ["Ludus Magnus", "Ludus Dacicus", "Ludus Matutinus", "Ludus Gallicus",
			"Ludus Lentuli Batiati — Capua", "Ludus Iulianus — Capua", "Ludus Pompeiensis — Pompeii"]:
		_check(seen_schools.has(historic), "historical school appears in the world: %s" % historic)

	# UI, posters, HUD, verdict and logs for every role.
	var ludus: LudusScreen = _main.menu.get_ludus_screen()
	for r in range(CareerState.Role.SLAVE, CareerState.Role.EMPEROR + 1):
		var c := _career(r, 101, "colosseum_80ad")
		var label := c.role_name()
		_main.career = c
		_main.menu.show_ludus(c)
		await process_frame
		var poster := ludus.get_edictum_text()
		_check(poster.contains(c.opponent_name) and poster.contains(c.active_fighter_display_name())
			and poster.contains(c.school_name) and poster.contains(c.opponent_school)
			and poster.contains(c.lanista_name) and poster.contains(c.opponent_lanista),
			"%s: edictum names both fighters, schools and lanistae" % label)
		_check(_no_generic(poster), "%s: edictum has no placeholder names" % label)
		var header := Terminology.source_of(ludus._header_label)
		_check(header.contains(c.school_name) and header.contains(c.lanista_name),
			"%s: hub header shows school and lanista" % label)

		ludus.open_world(c)
		await process_frame
		var wt := ludus.get_world_texts()
		var world_text := str(wt["rivals"]) + "\n" + str(wt["munera"]) + "\n" + str(wt["chronicle"])
		var world_ok := true
		for rival in c.rival_ludi():
			world_ok = world_ok and str(wt["rivals"]).contains(str(rival["name"])) and str(wt["rivals"]).contains(str(rival["lanista"]))
		_check(world_ok and _no_generic(world_text), "%s: world directory names rival schools and lanistae" % label)
		var market_ok := true
		var market := c.market_gladiators()
		for i in mini(market.size(), ludus._wld_market_rows.size()):
			var mt := Terminology.source_of(ludus._wld_market_rows[i]["label"])
			market_ok = market_ok and mt.contains(str(market[i]["name"])) and mt.contains(str(market[i]["ludus"])) and _no_generic(mt)
		_check(market_ok, "%s: market rows show fighter and school names" % label)
		var rect := ludus.world_overlay_rect()
		_check(Rect2(Vector2(-1, -1), Vector2(1282, 722)).encloses(rect), "%s: world overlay fits 1280x720 (%s)" % [label, str(rect)])
		ludus.close_world()

		if c.is_political_role():
			var card := c.munus_card_fighter_names()
			_check(card.size() == c.last_card_tiers.size() and _unique(_fighters(c) + card) and _all_gladiators(card),
				"%s: political munus card fighters have unique Roman names" % label)
			c.munus_card_ready = true
		_main.start_career_bout()
		var hp := (_main.hud._player_bars["name"] as Label).text
		var ho := (_main.hud._opponent_bars["name"] as Label).text
		_check(hp.contains(c.active_fighter_display_name()) and ho.contains(c.opponent_name),
			"%s: arena HUD shows named fighters (%s | %s)" % [label, hp, ho])
		_check(_no_generic(hp) and _no_generic(ho), "%s: arena HUD has no placeholder names" % label)

		var vs: VerdictScene = _main.verdict_scene
		vs.start("mitte", _main.opponent, _main.player, 0, "", true)
		_check(vs._subtitle().contains(c.opponent_name), "%s: verdict names the defeated fighter (%s)" % [label, vs._subtitle()])
		vs.stop()
		_main.round_active = false

		var before_opp := c.opponent_name
		var before_fighter := c.active_fighter_display_name()
		var res := c.record_bout_result(true, 80.0)
		_check(str(res.get("opponent_name", "")).contains(before_opp) and str(res.get("fighter_name", "")) == before_fighter
			and c.last_log.contains(before_opp), "%s: result and career log record the fighters who fought" % label)
		_check(_unique(_fighters(c)), "%s: names remain unique after a bout" % label)

	# Free Play.
	_main.start_round()
	var fp: Array = _main.menu.free_play_names()
	_check(RN.GLADIATORS.has(str(fp[0])) and RN.GLADIATORS.has(str(fp[1])) and fp[0] != fp[1],
		"Free Play fighters have distinct Roman names")
	_check(_main.player.display_name.contains(str(fp[0])) and _main.opponent.display_name.contains(str(fp[1]))
		and _no_generic(_main.player.display_name + " " + _main.opponent.display_name),
		"Free Play HUD uses those names")
	_main.round_active = false

	# Free gladiator contract selection.
	var free := _career(CareerState.Role.FREE_GLADIATOR, 55)
	var second := str(free.contracts[1]["opponent_name"])
	free.select_contract(1)
	_check(free.opponent_name == second and free.last_log.contains(second), "selecting a Free Gladiator contract selects its named opponent")

	# Recruitment, promotion and long-running world.
	var lan := _career(CareerState.Role.LANISTA, 77)
	lan.denarii = 1000
	var m0: Dictionary = lan.market_gladiators()[0]
	var hired := lan.recruit_market_gladiator(int(m0["id"]))
	_check(bool(hired.get("ok", false)) and str(hired.get("name", "")) == str(m0["name"]), "market recruit keeps his Roman name")
	var stable := true
	for i in 24:
		lan.advance_quarter()
		stable = stable and _unique(_fighters(lan)) and _all_gladiators(_fighters(lan))
	_check(stable, "24 quarters keep all active fighter names Roman and unique")

	var slave := _career(CareerState.Role.SLAVE, 88)
	var original_player := slave.player_name
	slave.status = "freed"
	slave.promote_to_lanista()
	_check(slave.player_name == original_player, "promotion preserves the player's own name")
	_check_career(slave, "Slave promoted to Lanista")

	# Save round trip and legacy migration for every role.
	for r in range(CareerState.Role.SLAVE, CareerState.Role.EMPEROR + 1):
		var c := _career(r, 202)
		var label := c.role_name()
		_check(c.save_to_disk(TEST_SAVE), "%s: career saves" % label)
		var loaded := CareerState.new()
		loaded.legacy_path = TEST_LEGACY
		_check(loaded.load_from_disk(TEST_SAVE) and _snapshot(loaded) == _snapshot(c), "%s: saved names reload unchanged" % label)

		var cfg := ConfigFile.new()
		cfg.load(TEST_SAVE)
		for key in ["names_version", "name_seed", "player_name", "lanista_name", "school_name",
				"opponent_name", "opponent_school", "opponent_lanista"]:
			if cfg.has_section_key("career", key):
				cfg.erase_section_key("career", key)
		var old_roster: Array = cfg.get_value("career", "roster", [])
		for i in old_roster.size():
			if i == 0:
				old_roster[i].erase("name")
			else:
				old_roster[i]["name"] = "Gladiator %d" % (i + 1)
		cfg.set_value("career", "roster", old_roster)
		var old_contracts: Array = cfg.get_value("career", "contracts", [])
		for k in old_contracts:
			k.erase("opponent_name")
			k.erase("opponent_school")
			k.erase("opponent_lanista")
		cfg.set_value("career", "contracts", old_contracts)
		var old_world: Dictionary = cfg.get_value("career", "world_state", {})
		var legacy_names := ["Ludus Capuanus", "Familia Pompeiana", "Schola Arelatensis", "Ludus Baeticus"]
		for i in old_world["rival_ludi"].size():
			old_world["rival_ludi"][i]["name"] = legacy_names[i]
			old_world["rival_ludi"][i]["lanista"] = ""
		for i in old_world["ai_gladiators"].size():
			old_world["ai_gladiators"][i]["ludus"] = legacy_names[i % 4]
			if i == 0:
				old_world["ai_gladiators"][i]["name"] = ""
		cfg.set_value("career", "world_state", old_world)
		cfg.set_value("career", "last_log", "Visited Ludus Capuanus.")
		cfg.save(TEST_SAVE)

		var a := CareerState.new()
		a.legacy_path = TEST_LEGACY
		var b := CareerState.new()
		b.legacy_path = TEST_LEGACY
		var ok_a := a.load_from_disk(TEST_SAVE)
		var ok_b := b.load_from_disk(TEST_SAVE)
		_check(ok_a and ok_b, "%s: older save without names still loads" % label)
		_check_career(a, "%s migrated" % label)
		_check(_snapshot(a) == _snapshot(b), "%s: legacy name backfill is deterministic" % label)
		_check(a.denarii == c.denarii and a.wins == c.wins and a.roster.size() == c.roster.size(),
			"%s: migration preserves career progress" % label)
		_check(not a.last_log.contains("Ludus Capuanus"), "%s: migration updates old school names in the career log" % label)
		a.save_to_disk(TEST_SAVE)
		var again := CareerState.new()
		again.legacy_path = TEST_LEGACY
		_check(again.load_from_disk(TEST_SAVE) and _snapshot(again) == _snapshot(a), "%s: migrated names persist after saving" % label)

	# Generic top-level values and a preserved custom name.
	var custom := _career(CareerState.Role.LANISTA, 303)
	custom.roster[0]["name"] = "Atticus"
	custom.save_to_disk(TEST_SAVE)
	var cfg2 := ConfigFile.new()
	cfg2.load(TEST_SAVE)
	cfg2.set_value("career", "player_name", "")
	cfg2.set_value("career", "lanista_name", "Lanista 1")
	cfg2.set_value("career", "school_name", "School 1")
	cfg2.set_value("career", "opponent_name", "Opponent")
	cfg2.save(TEST_SAVE)
	var fixed := CareerState.new()
	fixed.legacy_path = TEST_LEGACY
	_check(fixed.load_from_disk(TEST_SAVE), "save with generic names loads")
	_check(str(fixed.roster[0]["name"]) == "Atticus", "existing non-generic fighter name is preserved")
	_check(RN.GLADIATORS.has(fixed.player_name) and RN.GLADIATORS.has(fixed.opponent_name)
		and _is_tria(fixed.lanista_name) and fixed.school_name.begins_with("Ludus "),
		"empty and generic top-level names are backfilled")

	# Minimal very old save.
	var minimal := ConfigFile.new()
	minimal.set_value("career", "active", true)
	minimal.set_value("career", "role", CareerState.Role.SLAVE)
	minimal.save(TEST_SAVE)
	var mini_c := CareerState.new()
	mini_c.legacy_path = TEST_LEGACY
	_check(mini_c.load_from_disk(TEST_SAVE), "minimal older save loads")
	_check_career(mini_c, "minimal older save")

	# English / Latin terminology.
	var protected_ok := true
	for n in RN.protected_names():
		if Terminology.to_english(str(n)) != str(n):
			protected_ok = false
			print("  changed proper name: ", n, " -> ", Terminology.to_english(str(n)))
	_check(protected_ok, "English mode preserves every Roman proper name")
	var sentence := "Your lanista runs Ludus Magnus; train at Ludus Courtyard before visiting Ludus Corvi — Puteoli."
	var translated := Terminology.to_english(sentence)
	_check(translated == "Your trainer runs Ludus Magnus; train at Gladiator School Courtyard before visiting Ludus Corvi — Puteoli.",
		"English mode translates generic terms around proper school names (%s)" % translated)
	_check(Terminology.to_english("LUDUS MAGNUS · LUDUS COURTYARD") == "LUDUS MAGNUS · GLADIATOR SCHOOL COURTYARD",
		"uppercase proper school names are preserved")
	_check(Terminology.to_english("Ludus Batiati") == "Ludus Batiati", "Ludus Batiati stays intact")
	if st != null:
		Terminology.set_use_latin(true)
		_check(Terminology.display(sentence) == sentence, "Latin mode leaves names and terms unchanged")
		Terminology.set_use_latin(false)
		_check(Terminology.display(sentence) == "Your trainer runs Ludus Magnus; train at Gladiator School Courtyard before visiting Ludus Corvi — Puteoli.", "English mode displays the translated sentence")
		Terminology.set_use_latin(previous_latin)

	for path in [TEST_SAVE, TEST_LEGACY]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Roman names tests: %d passed, %d failed." % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

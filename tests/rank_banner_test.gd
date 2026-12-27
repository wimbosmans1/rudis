extends SceneTree
## Palus rank from bout record and real stats, no fighter Lv/XP, full top status banner.

const SAVE := "user://rank_banner_test.cfg"
const LEGACY := "user://rank_banner_test_legacy.cfg"
const LR := CareerState.LudusRank
const KEYS := ["strength", "endurance", "skill", "speed", "toughness", "bravery"]

var _main: Node2D
var _checks := 0
var _failures := 0
var _rpg := RegEx.new()


func _init() -> void:
	_rpg.compile("\\b(Lv|LVL|XP|LEVEL UP)\\b")
	call_deferred("_run")


func _check(ok: bool, msg: String) -> void:
	_checks += 1
	if ok:
		print("PASS: " + msg)
	else:
		_failures += 1
		printerr("FAIL: " + msg)


func _wait(n: int = 3) -> void:
	for i in n:
		await process_frame


func _has_rpg(text: String) -> bool:
	return _rpg.search(text) != null


func _texts(node: Node, out: Array, visible_only: bool = true) -> void:
	if visible_only and node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is Label or node is Button:
		out.append(str(node.get("text")))
	for ch in node.get_children():
		_texts(ch, out, visible_only)


func _any_rpg(node: Node) -> bool:
	var out: Array = []
	_texts(node, out)
	for t in out:
		if _has_rpg(str(t)):
			printerr("Unexpected RPG text: " + str(t))
			return true
	return false


func _set_stats(c: CareerState, value: int) -> void:
	var d := float(value - 100) / 100.0
	c.strength_bonus = d
	c.endurance_bonus = d
	c.skill_bonus = d
	c.speed_bonus = d
	c.toughness_bonus = d
	c.bravery_bonus = d


func _new(role: int = CareerState.Role.SLAVE) -> CareerState:
	var c := CareerState.new()
	c.legacy_path = LEGACY
	c.start_role(role, Fighter.GladiatorClass.MURMILLO, 777)
	return c


func _labels(node: Node, out: Array) -> void:
	if node is Label:
		out.append(node)
	for ch in node.get_children():
		_labels(ch, out)


func _check_banner(ls: LudusScreen, c: CareerState, what: String) -> void:
	var bar := ls.get_status_bar()
	var st := c.effective_stats_100()
	var stats := ls._bar_stats_label.text
	var expected := "STR %d · END %d · SKL %d · SPD %d · TGH %d · BRV %d" % [
		int(st["strength"]), int(st["endurance"]), int(st["skill"]),
		int(st["speed"]), int(st["toughness"]), int(st["bravery"])]
	var physical := "%dcm · %dkg" % [int(st["height_cm"]), int(round(float(st["weight_kg"])))]
	_check(stats.contains(expected) and stats.contains(physical), "%s: banner shows six stats and physique (%s)" % [what, stats])
	var left := bool(st["is_left_handed"])
	_check(stats.contains("Scaeva") == left, "%s: Scaeva badge only for left-handed fighter" % what)
	_check(not _any_rpg(bar), "%s: banner has no Lv or XP" % what)

	var labels: Array = []
	_labels(bar, labels)
	var fits := true
	var bar_rect := bar.get_global_rect()
	for i in labels.size():
		var l := labels[i] as Label
		var r := l.get_global_rect()
		var width := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
		if width > r.size.x + 1.0 or not bar_rect.grow(1.0).encloses(r) or l.text.contains("\n"):
			fits = false
			printerr("Label does not fit: %s width %.1f rect %s bar %s" % [l.text, width, str(r), str(bar_rect)])
		for j in range(i + 1, labels.size()):
			var other := (labels[j] as Label).get_global_rect()
			if r.grow(-0.5).intersects(other.grow(-0.5)):
				fits = false
				printerr("Labels overlap: %s / %s" % [l.text, (labels[j] as Label).text])
	_check(fits, "%s: banner labels fit without clipping or overlap" % what)


func _run() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _wait(4)
	var ls: LudusScreen = _main.menu.get_ludus_screen()
	Terminology.set_use_latin(false)

	_check(_has_rpg("Tiro · Lv 1 · Slave") and _has_rpg("+20 XP") and not _has_rpg("STR 100 · Slave"),
		"RPG text detector recognizes Lv and XP")

	# Rank progression.
	var c := _new()
	c.fighter_age = 24
	_set_stats(c, 100)
	_check(c.ludus_rank_name() == "Tiro", "new fighter is Tiro")
	_check(CareerState.compute_ludus_rank(0, 0, 150.0) == LR.TIRO, "high stats without bouts remain Tiro")
	var ranks: Array = []
	var outcomes: Array = []
	for i in 5:
		outcomes.append(c.record_bout_result(true, 80.0))
		ranks.append(c.ludus_rank_name())
	_check(ranks == ["Tiro", "Veteranus", "Veteranus", "Secundus Palus", "Secundus Palus"],
		"actual wins promote through ranks (%s)" % str(ranks))
	c.wins = 6
	_check(c.ludus_rank_name() == "Primus Palus", "6 wins and average 100 -> Primus Palus")
	_set_stats(c, 99)
	_check(c.ludus_rank_name() == "Secundus Palus", "6 wins and average 99 -> Secundus Palus")
	_set_stats(c, 93)
	_check(c.ludus_rank_name() == "Veteranus", "6 wins and average 93 -> Veteranus")
	_set_stats(c, 87)
	_check(c.ludus_rank_name() == "Tiro", "average 87 -> Tiro")
	_check(CareerState.compute_ludus_rank(0, 3, 88.0) == LR.VETERANUS, "3 missios and average 88 -> Veteranus")
	_check(CareerState.compute_ludus_rank(0, 2, 100.0) == LR.TIRO, "2 missios -> Tiro")
	_check(CareerState.compute_ludus_rank(4, 0, 94.0) == LR.SECUNDUS_PALUS, "4 wins and average 94 -> Secundus Palus")
	_check(CareerState.compute_ludus_rank(6, 6, 110.0, 12) == LR.PRIMUS_PALUS, "50% win rate allows Primus Palus")
	_check(CareerState.compute_ludus_rank(6, 7, 110.0, 13) == LR.VETERANUS, "win rate below 50% limits fighter to Veteranus")
	_set_stats(c, 100)
	c.losses = 7
	c.missio_count = 7
	_check(c.ludus_rank_name() == "Veteranus", "career rank counts recorded losses")
	c.losses = 0
	c.missio_count = 0

	# No RPG progression.
	var clean := true
	for o in outcomes:
		for k in ["xp", "xp_gain", "level", "leveled_up", "new_level"]:
			if (o as Dictionary).has(k):
				clean = false
	_check(clean and not c.has_method("add_xp") and not ("xp" in c) and not ("level" in c),
		"career and bout results have no XP or level progression")
	var t := _new()
	_set_stats(t, 85)
	var tr := t.train("strength")
	var pa := t.palus_train()
	var dr := t.record_draw(false)
	t.forced_missio_roll = 0.0
	t.forced_periit_roll = 1.0
	var mi := t.record_bout_result(false, 0.0)
	var re := t.rest_quarter()
	var progression_clean := true
	for o in [tr, pa, dr, mi, re]:
		if (o as Dictionary).has("xp_gain") or (o as Dictionary).has("level") or _has_rpg(str((o as Dictionary).get("message", ""))):
			progression_clean = false
	_check(bool(tr.get("ok", false)) and bool(pa.get("ok", false)) and str(mi.get("outcome", "")) == "missio" and progression_clean,
		"training, draws, missio and rest award no XP")

	# Legacy saves.
	var old := _new()
	old.wins = 4
	_set_stats(old, 101)
	_check(old.save_to_disk(SAVE), "career saves")
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	cfg.set_value("career", "level", 7)
	cfg.set_value("career", "xp", 42)
	cfg.set_value("career", "last_log", "Palus drill (double-weight wooden weapons): +35 XP, END +1%, SKL +1%. Level up -> Lv 7 (Secundus Palus)!")
	cfg.save(SAVE)
	var loaded := CareerState.new()
	loaded.legacy_path = LEGACY
	var ok := loaded.load_from_disk(SAVE)
	_check(ok and loaded.wins == 4 and loaded.effective_stats_100() == old.effective_stats_100(),
		"legacy save with level and XP loads and keeps real stats and record")
	_check(loaded.ludus_rank_name() == "Secundus Palus", "legacy save rank is recomputed from record and stats")
	_check(loaded.last_log == "Palus drill (double-weight wooden weapons): END +1%, SKL +1%.",
		"legacy log no longer shows XP or level (%s)" % loaded.last_log)
	_check(CareerState._clean_legacy_progression_log("Rested a full quarter (AD 80 · Q2 (Spring)): +40 HP, +25 XP. Ready with 2 actions.") ==
		"Rested a full quarter (AD 80 · Q2 (Spring)): +40 HP. Ready with 2 actions.", "legacy rest log is cleaned")
	_check(CareerState._clean_legacy_progression_log("Trained skill. Reached Lv 2 (Tiro)!") == "Trained skill.",
		"legacy training log is cleaned")
	loaded.save_to_disk(SAVE)
	cfg = ConfigFile.new()
	cfg.load(SAVE)
	_check(not cfg.has_section_key("career", "level") and not cfg.has_section_key("career", "xp"),
		"resaving legacy career drops level and XP")

	var lan := _new(CareerState.Role.LANISTA)
	lan.save_to_disk(SAVE)
	cfg = ConfigFile.new()
	cfg.load(SAVE)
	var roster: Array = cfg.get_value("career", "roster", [])
	for rf in roster:
		rf["level"] = 5
		rf["xp"] = 30
	cfg.set_value("career", "roster", roster)
	cfg.set_value("career", "level", "obsolete")
	cfg.set_value("career", "xp", null)
	cfg.save(SAVE)
	var lan2 := CareerState.new()
	lan2.legacy_path = LEGACY
	ok = lan2.load_from_disk(SAVE)
	var roster_clean := ok and lan2.roster.size() == roster.size()
	for rf in lan2.roster:
		if rf.has("level") or rf.has("xp"):
			roster_clean = false
	_check(roster_clean, "legacy Lanista roster loads and ignores level and XP")
	lan2.save_to_disk(SAVE)
	cfg = ConfigFile.new()
	cfg.load(SAVE)
	var saved_clean := not cfg.has_section_key("career", "level") and not cfg.has_section_key("career", "xp")
	for rf in cfg.get_value("career", "roster", []):
		if rf.has("level") or rf.has("xp"):
			saved_clean = false
	_check(saved_clean, "resaving Lanista drops roster level and XP")

	# Banner in both languages and roles.
	var b := _new()
	b.fighter_age = 24
	b.strength_bonus = 0.11
	b.endurance_bonus = 0.02
	b.skill_bonus = -0.03
	b.speed_bonus = 0.04
	b.toughness_bonus = 0.05
	b.bravery_bonus = 0.06
	b.height_cm = 172
	b.weight_kg = 78.0
	b.is_left_handed = true
	_main.career = b
	_main.menu.show_ludus(b)
	await _wait()

	for latin in [false, true]:
		Terminology.set_use_latin(latin)
		_main.menu.show_ludus(b)
		await _wait()
		var mode := "Latin" if latin else "English"
		_check_banner(ls, b, mode)
		var rank_expected := ("Tiro" if latin else "Beginner") + " · Slave · Age 24"
		_check(ls._bar_rank_label.text == rank_expected, "%s rank banner: %s" % [mode, ls._bar_rank_label.text])
		var badge := "[Scaeva]" if latin else "[Left-Handed (Scaeva)]"
		_check(ls._bar_stats_label.text.ends_with(badge), "%s Scaeva badge: %s" % [mode, ls._bar_stats_label.text])
		_check(not _any_rpg(ls), "%s Ludus screen has no Lv or XP" % mode)

		for outcome in ["win", "missio", "draw", "dead", "freed", "free_champion", "retired"]:
			ls.show_career_result(b, {"outcome": outcome, "purse": 10, "fame_gain": 2, "remaining_hp": 80})
			await _wait(1)
			_check(not _any_rpg(ls), "%s result %s has no Lv or XP" % [mode, outcome])
		_main.menu.show_ludus(b)
		await _wait()

	Terminology.set_use_latin(false)
	b.is_left_handed = false
	_main.menu.show_ludus(b)
	await _wait()
	_check_banner(ls, b, "English right-handed")

	# Long values and roles at desktop and wider iPhone landscape proportions.
	var sub := SubViewport.new()
	sub.size = Vector2i(1280, 720)
	root.add_child(sub)
	var screen := LudusScreen.new()
	sub.add_child(screen)
	for role in [CareerState.Role.SLAVE, CareerState.Role.FREE_GLADIATOR, CareerState.Role.LANISTA, CareerState.Role.EMPEROR]:
		var rc := _new(role)
		if rc.manages_roster():
			for rf in rc.roster:
				rf["wins"] = 6
				rf["losses"] = 0
				rf["missio_count"] = 0
				for k in KEYS:
					rf[str(k) + "_bonus"] = 0.5
				rf["is_left_handed"] = true
			rc.select_fighter(0)
		else:
			rc.wins = 6
			_set_stats(rc, 150)
			rc.is_left_handed = true
		rc.denarii = 123456
		rc.year = -264
		_main.career = rc
		for latin in [false, true]:
			Terminology.set_use_latin(latin)
			for vp in [Vector2i(1280, 720), Vector2i(1566, 720)]:
				sub.size = vp
				screen.show_ludus(rc)
				await _wait()
				var what := "%s %s %dx%d" % [rc.role_name(), "Latin" if latin else "English", vp.x, vp.y]
				_check_banner(screen, rc, what)
				var minimum := screen.get_ludus_root().get_combined_minimum_size()
				_check(minimum.x <= vp.x and minimum.y <= vp.y,
					"%s: whole screen fits (%.0fx%.0f)" % [what, minimum.x, minimum.y])


	Terminology.set_use_latin(false)
	sub.queue_free()
	await _wait(2)
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	LegacyState.clear_save(LEGACY)
	print("RANK BANNER TEST SUMMARY: %d / %d checks passed." % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)

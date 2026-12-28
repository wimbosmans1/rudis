extends SceneTree
## Sprint 3 (Job 31): parmularii vs. scutarii crowd factions and arena rituals.
##   godot --headless --path . --fixed-fps 60 --script res://tests/sprint3_test.gd

var _main: Node2D
var _passes := 0
var _failures := 0


func _initialize() -> void:
	CareerState.summons_test_default = 0  # Regression suite: random summons are tested in sprint11_polish_test.
	_clear_storage()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _clear_storage() -> void:
	for i in range(1, CareerState.SLOT_COUNT + 1):
		CareerState.delete_slot(i)
	for path in [CareerState.SAVE_PATH, LegacyState.SAVE_PATH]:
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


func _wait_result(frames: int = 900) -> void:
	for i in frames:
		if _main.menu.is_career_result_visible():
			return
		await physics_frame


func _run() -> void:
	await _wait(3)
	_test_factions()
	_test_persistence()
	_test_edictum()
	_test_cena()
	_test_sentiment()
	_test_reactions()
	_test_gates()
	await _test_ritual_sequence()
	await _test_ludus_and_career_flow()
	print("RESULT: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)


func _test_factions() -> void:
	var M := Fighter.GladiatorClass.MURMILLO
	var R := Fighter.GladiatorClass.RETIARIUS
	var S := Fighter.GladiatorClass.SECUTOR
	var T := Fighter.GladiatorClass.THRAEX
	var H := Fighter.GladiatorClass.HOPLOMACHUS
	var P := Fighter.GladiatorClass.PROVOCATOR
	_check(FactionsRituals.faction_of(M) == "scutarii" and FactionsRituals.faction_of(S) == "scutarii",
		"Murmillo and Secutor are scutarii (big shield)")
	_check(FactionsRituals.faction_of(T) == "parmularii" and FactionsRituals.faction_of(H) == "parmularii",
		"Thraex and Hoplomachus are parmularii (small shield)")
	_check(FactionsRituals.faction_of(R) == "unaligned" and FactionsRituals.faction_of(P) == "unaligned",
		"Retiarius and Provocator are unaligned crowd wildcards")
	_check(FactionsRituals.is_rivalry(M, T) and FactionsRituals.is_rivalry(H, S) and FactionsRituals.is_rivalry(T, M),
		"small shield vs big shield is a faction rivalry")
	_check(not FactionsRituals.is_rivalry(M, S) and not FactionsRituals.is_rivalry(S, R) and not FactionsRituals.is_rivalry(P, P),
		"same faction, retiarius vs secutor and provocator mirror are not parmularii/scutarii rivalries")
	_check(FactionsRituals.matchup_banner(M, T) == "SCUTARII vs PARMULARII", "rivalry banner reads SCUTARII vs PARMULARII")
	_check(FactionsRituals.is_retiarius_underdog(R, S) and FactionsRituals.matchup_banner(R, S).contains("UNDERDOG"),
		"retiarius vs secutor banner marks the underdog")
	_check(FactionsRituals.matchup_banner(P, P).contains("JUDGED ON FORM"), "provocator mirror banner: judged on form")
	_check(FactionsRituals.rival_faction("scutarii") == "parmularii" and FactionsRituals.rival_faction("parmularii") == "scutarii",
		"rival factions are symmetric")
	var a := FactionsRituals.crowd_scutarii_share("pompeii", -73, 1, 1)
	var b := FactionsRituals.crowd_scutarii_share("pompeii", -73, 1, 1)
	_check(is_equal_approx(a, b) and a >= 0.35 and a <= 0.65, "crowd split of the day is deterministic and within 35-65%% (%.2f)" % a)


func _test_persistence() -> void:
	var c := CareerState.new()
	c.start_new(Fighter.GladiatorClass.THRAEX, 5)
	_check(c.scutarii_rep == 0 and c.parmularii_rep == 0 and c.cena_choice == "", "new career starts with neutral faction reputation")
	c.scutarii_rep = 7
	c.parmularii_rep = 12
	c.cena_choice = "light"
	var path := "user://sprint3_faction_test.cfg"
	_check(c.save_to_disk(path), "career with faction reputation saves")
	var d := CareerState.new()
	_check(d.load_from_disk(path) and d.scutarii_rep == 7 and d.parmularii_rep == 12 and d.cena_choice == "light",
		"faction reputation and cena choice survive save / load (%d / %d / %s)" % [d.scutarii_rep, d.parmularii_rep, d.cena_choice])
	# Older save without the Sprint 3 fields.
	var cfg := ConfigFile.new()
	cfg.load(path)
	for key in ["scutarii_rep", "parmularii_rep", "cena_choice"]:
		if cfg.has_section_key("career", key):
			cfg.erase_section_key("career", key)
	cfg.save(path)
	var old := CareerState.new()
	_check(old.load_from_disk(path) and old.scutarii_rep == 0 and old.parmularii_rep == 0 and old.cena_choice == "",
		"older save without faction fields loads with backward-compatible defaults")
	_check(old.player_kind == Fighter.GladiatorClass.THRAEX, "older save keeps its other career data")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _test_edictum() -> void:
	var c := CareerState.new()
	c.start_new(Fighter.GladiatorClass.MURMILLO, 9)
	c.opponent_kind = Fighter.GladiatorClass.THRAEX
	c.opponent_rank = "Veteran"
	var venue := str(c.current_arena_data().get("name", ""))
	var txt := FactionsRituals.edictum_text(venue, c.current_date_label(), c.active_fighter_display_name(),
		c.player_kind, c.opponent_rank, c.opponent_kind, c.crowd_scutarii_share())
	_check(txt.begins_with("EDICTUM MUNERIS"), "poster is headed EDICTUM MUNERIS")
	_check(txt.contains(venue) and not venue.is_empty(), "poster names the venue (%s)" % venue)
	_check(txt.contains("73 BC") and txt.contains("Q1"), "poster gives year and quarter")
	_check(txt.to_lower().contains("editor"), "poster names the editor")
	_check(txt.contains("Murmillo") and txt.contains("Veteran Thraex"), "poster shows the main pairing")
	_check(txt.contains("parmularii vs. scutarii"), "poster carries the faction buzz")
	_check(txt.contains("Crowd: scutarii"), "poster shows the crowd split of the day")
	_main.start_career_mode(true)
	var ludus: LudusScreen = _main.menu.get_ludus_screen()
	_check(ludus.get_edictum_text().begins_with("Opponent:") and ludus.get_edictum_text().contains(_main.career.current_venue_label()),
		"Ludus screen shows the concise edictum poster card")


func _test_cena() -> void:
	var c := CareerState.new()
	c.start_new(Fighter.GladiatorClass.MURMILLO, 3)
	var base_end := float(c.player_modifiers()["endurance_delta"])
	_check(is_equal_approx(float(c.player_bout_modifiers()["endurance_delta"]), base_end), "no cena choice: bout modifiers unchanged")
	_check(not c.choose_cena("feast"), "unknown cena choice is rejected")
	_check(c.choose_cena("light") and is_equal_approx(float(c.player_bout_modifiers()["endurance_delta"]), base_end + FactionsRituals.CENA_LIGHT_ENDURANCE),
		"eat light: +%d%% endurance for this bout" % int(round(FactionsRituals.CENA_LIGHT_ENDURANCE * 100.0)))
	c.record_bout_result(true, 80.0)
	_check(c.cena_choice == "", "cena choice is cleared after the bout (eat light)")

	c.choose_cena("calm")
	var fame0 := c.fame
	c.record_bout_result(true, 80.0)
	_check(c.fame >= fame0 + FactionsRituals.CENA_CALM_FAME and c.cena_choice == "", "dine calmly adds fame and is cleared after the bout")

	c.player_kind = Fighter.GladiatorClass.MURMILLO
	c.choose_cena("crowd")
	var rep0 := c.scutarii_rep
	fame0 = c.fame
	c.record_bout_result(true, 80.0)
	_check(c.scutarii_rep >= rep0 + FactionsRituals.CENA_CROWD_REP and c.fame >= fame0 + FactionsRituals.CENA_CROWD_FAME and c.cena_choice == "",
		"work the crowd boosts faction reputation and fame, then clears (rep %d -> %d)" % [rep0, c.scutarii_rep])

	# Reputation for beating a rival faction's fighter.
	var r := CareerState.new()
	r.start_new(Fighter.GladiatorClass.THRAEX, 4)
	r.player_kind = Fighter.GladiatorClass.THRAEX
	r.opponent_kind = Fighter.GladiatorClass.MURMILLO
	var pr := r.parmularii_rep
	var f0 := r.fame
	var spec_fame := int(r.current_bout_spec()["fame"])
	r.record_bout_result(true, 50.0)
	_check(r.parmularii_rep == pr + FactionsRituals.REP_WIN_RIVAL, "beating a rival faction's fighter boosts own faction reputation")
	_check(r.fame >= f0 + spec_fame + FactionsRituals.FAME_WIN_RIVAL, "beating a rival faction's fighter boosts fame")

	# Draw clears cena too.
	r.choose_cena("light")
	r.record_draw(true)
	_check(r.cena_choice == "", "cena choice is cleared after a draw")


func _test_sentiment() -> void:
	var M := Fighter.GladiatorClass.MURMILLO
	var T := Fighter.GladiatorClass.THRAEX
	var c := CareerState.new()
	c.start_new(T, 8)
	c.player_kind = T
	c.opponent_kind = M
	var plain := c.missio_survival_chance(0.5)
	# Force a parmularii-heavy crowd by searching a bout index.
	var heavy_parm := -1
	var heavy_scut := -1
	for b in range(1, 400):
		var share := FactionsRituals.crowd_scutarii_share(c.current_arena_id, c.year, c.quarter, b)
		if share <= 0.40 and heavy_parm < 0:
			heavy_parm = b
		if share >= 0.60 and heavy_scut < 0:
			heavy_scut = b
	_check(heavy_parm > 0 and heavy_scut > 0, "found parmularii-heavy and scutarii-heavy crowd days")
	c.bout_number = heavy_parm
	var friendly := c.missio_survival_chance(0.5)
	c.bout_number = heavy_scut
	var hostile := c.missio_survival_chance(0.5)
	_check(friendly > plain and hostile < plain, "parmularius before a parmularii-heavy crowd gets a missio edge (%.3f > %.3f > %.3f)" % [friendly, plain, hostile])
	_check(friendly - hostile <= 2.0 * FactionsRituals.MISSIO_CROWD_EDGE + 0.001, "crowd sentiment edge stays modest")
	c.bout_number = heavy_scut
	c.parmularii_rep = 40
	_check(c.missio_survival_chance(0.5) > hostile, "career faction reputation adds sympathy")
	c.parmularii_rep = 0
	var p := CareerState.new()
	p.start_new(Fighter.GladiatorClass.PROVOCATOR, 2)
	p.player_kind = Fighter.GladiatorClass.PROVOCATOR
	p.opponent_kind = Fighter.GladiatorClass.PROVOCATOR
	_check(is_zero_approx(p.faction_missio_sentiment()), "provocator mirror is judged on form: no faction sentiment")


func _test_reactions() -> void:
	var M := Fighter.GladiatorClass.MURMILLO
	var T := Fighter.GladiatorClass.THRAEX
	var hit := FactionsRituals.crowd_reaction("hit", true, T, M, 0.38)
	_check(str(hit["tone"]) == "cheer" and str(hit["text"]).contains("PARMULARII"), "parmularii cheer their thraex's hit before a parmularii-leaning crowd")
	var hit2 := FactionsRituals.crowd_reaction("hit", true, T, M, 0.62)
	_check(str(hit2["text"]).contains("jeer"), "rival fans jeer when the thraex hits before a scutarii-leaning crowd")
	var blk := FactionsRituals.crowd_reaction("blocked", true, M, T, 0.6)
	_check(str(blk["tone"]) == "cheer" and str(blk["text"]).contains("parry"), "crowd applauds the player's parry")
	var ko := FactionsRituals.crowd_reaction("ko", false, T, M, 0.38)
	_check(str(ko["tone"]) == "boo", "favoured crowd cries out when their man is knocked down")
	var sig := FactionsRituals.crowd_reaction("signature", true, M, T, 0.6)
	_check(str(sig["tone"]) == "cheer" and str(sig["text"]).contains("SIGNATURE"), "signature move draws a crowd roar")
	var opp := FactionsRituals.crowd_reaction("hit", false, M, T, 0.62)
	_check(str(opp["tone"]) == "boo", "crowd groans when their favoured player is hit")


func _test_gates() -> void:
	for oc in ["win", "freed", "free_champion", "lanista_milestone", "mitte", "missio", "stantes_missi", "draw", "missus_periit"]:
		var g := FactionsRituals.exit_gate(oc)
		_check(str(g.get("id", "")) == "sanavivaria" and str(g.get("line", "")).contains("Porta Sanavivaria"),
			"%s exits through the Porta Sanavivaria (Gate of Life)" % oc)
	for oc in ["iugula", "dead", "fighter_dead"]:
		var g := FactionsRituals.exit_gate(oc)
		_check(str(g.get("id", "")) == "libitinensis" and str(g.get("line", "")).contains("Porta Libitinensis"),
			"%s exits through the Porta Libitinensis (Gate of Libitina)" % oc)
	_check(FactionsRituals.verdict_gate_line("iugula", true).contains("Libitinensis")
		and FactionsRituals.verdict_gate_line("iugula", false).contains("Libitinensis"),
		"verdict scene names the Gate of Libitina in both violence modes")
	var vs := VerdictScene.new()
	root.add_child(vs)
	vs.start("iugula", null, null, 0, "", false)
	_check(vs.gate_line().contains("Porta Libitinensis"), "verdict scene: defeated player -> Porta Libitinensis")
	vs.stop()
	vs.start("iugula", null, null, 0, "", true)
	_check(vs.gate_line().contains("Porta Sanavivaria"), "verdict scene: victorious player (opponent condemned) -> Porta Sanavivaria")
	vs.stop()
	vs.start("mitte", null, null, 0, "", false)
	_check(vs.gate_line().contains("Porta Sanavivaria"), "verdict scene: spared player (Mitte) -> Porta Sanavivaria")
	vs.stop()
	vs.start("stantes_missi", null, null, 0)
	_check(vs.gate_line().contains("Porta Sanavivaria"), "verdict scene: stantes missi -> Porta Sanavivaria")
	vs.stop()
	vs.queue_free()


func _test_ritual_sequence() -> void:
	var ritual: ArenaRitual = _main.arena_ritual
	_check(ritual != null and ArenaRitual.is_headless(), "arena ritual node exists; headless run detected")
	_main.start_round()
	await _wait(2)
	_check(not ritual.is_active() and ritual.skipped and _main.round_active and _main.player_controller.enabled,
		"headless: ritual is skipped instantly and combat is live at once")
	_check(_main.faction_hud.shown and _main.faction_hud.banner != "", "faction banner is shown in the arena HUD (%s)" % _main.faction_hud.banner)

	ritual.force_in_headless = true
	_main.start_round()
	await _wait(1)
	_check(ritual.is_active() and ritual.current_step_id() == "pompa", "ritual starts with the pompa")
	_check(_main.player_controller.enabled and _main.round_active, "controls and combat stay live during the ritual beat")
	var seen: Array[String] = []
	for i in 200:
		if not ritual.is_active():
			break
		var id := ritual.current_step_id()
		if seen.is_empty() or seen[-1] != id:
			seen.append(id)
		await physics_frame
	_check(seen == ["pompa", "prolusio", "probatio"], "ritual order pompa -> prolusio -> probatio armorum (%s)" % str(seen))
	_check(not ritual.is_active() and ritual.history[-1] == "fight" and not ritual.skipped, "ritual ends and live combat (FIGHT!) follows")
	var total := FactionsRituals.ritual_total_time()
	_check(total >= 1.8 and total <= 2.4, "ritual beat lasts about 1.8-2.4 s (%.1f s)" % total)

	# Tap to skip.
	_main.start_round()
	await _wait(2)
	_check(ritual.is_active(), "ritual running again before tap")
	var tap := InputEventScreenTouch.new()
	tap.index = 0
	tap.position = Vector2(640, 400)
	tap.pressed = true
	root.push_input(tap, true)
	await _wait(1)
	_check(not ritual.is_active() and ritual.skipped, "a tap skips the ritual at once")
	_main.start_round()
	await _wait(2)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_J
	key.pressed = true
	root.push_input(key, true)
	await _wait(1)
	_check(not ritual.is_active() and ritual.skipped, "an attack key skips the ritual at once")
	ritual.force_in_headless = false


func _test_ludus_and_career_flow() -> void:
	_clear_storage()
	_main.menu.show_title()
	_main.menu.show_new_career()
	_main.menu.get_start_career_button().pressed.emit()
	await _wait(3)
	var ludus: LudusScreen = _main.menu.get_ludus_screen()
	_check(ludus.get_cena_button() == null and not ludus.is_cena_visible(), "Job 80: Ludus no longer offers the cena libera button")
	ludus.open_cena()
	await _wait(1)
	_check(ludus.is_cena_visible(), "cena libera card opens")
	ludus.get_cena_choice_button("light").pressed.emit()
	await _wait(1)
	_check(not ludus.is_cena_visible() and _main.career.cena_choice == "light", "choosing eat light stores the bout choice")
	var reload := CareerState.new()
	_check(reload.load_from_disk() and reload.cena_choice == "light", "cena choice is autosaved")
	ludus.open_cena()
	await _wait(1)
	ludus.get_cena_choice_button("").pressed.emit()
	await _wait(1)
	_check(_main.career.cena_choice == "", "skip clears the cena choice")
	ludus.open_cena()
	await _wait(1)
	ludus.get_cena_choice_button("crowd").pressed.emit()
	await _wait(1)

	# Job 81: the Slave enters through the lanista's summons; other roles use Enter Arena.
	if _main.career.role == CareerState.Role.SLAVE:
		_main.career.take_sacramentum()
		ludus.get_sacramentum_overlay().visible = false
		_main.career.summons_forced = 1
		ludus.open_hub_panel("edictum")
		_main.career.summons_forced = 0
		ludus.get_summons_go_button().pressed.emit()
	else:
		ludus.get_enter_arena_button().pressed.emit()
	await _wait(2)
	_check(_main.round_active and _main.in_career_mode, "ENTER ARENA still starts the career bout directly")
	_check(_main.faction_hud.shown, "career bout shows the faction banner (%s)" % _main.faction_hud.banner)
	var shouts_before: int = _main.faction_hud.shout_log.size()
	_main.opponent.got_hit.emit("hit")
	_main.player.got_hit.emit("blocked")
	_check(_main.faction_hud.shout_log.size() >= shouts_before + 2 and _main.faction_hud.shout != "",
		"hits and parries raise on-screen crowd shouts (%s)" % _main.faction_hud.shout)
	_main.opponent.health = 0.0
	_main._on_fighter_died(_main.opponent)
	await _wait_result()
	_check(_main.menu.is_career_result_visible(), "career result screen appears after the verdict")
	_check(ludus.get_result_gate_text().contains("Porta Sanavivaria"), "victory result names the Porta Sanavivaria (%s)" % ludus.get_result_gate_text())
	_check(_main.career.cena_choice == "", "cena choice cleaned up after the career bout")
	_check(_main.career.scutarii_rep + _main.career.parmularii_rep > 0 or FactionsRituals.faction_of(_main.career.player_kind) == "unaligned",
		"faction reputation recorded after the bout")
	_check(not _main.faction_hud.shown, "faction HUD hidden after the bout")

	# Defeat with missio.
	ludus.get_result_primary_button().pressed.emit()
	await _wait(2)
	_main.career.forced_missio_roll = 0.0
	_main.start_career_bout()
	await _wait(2)
	_main.player.health = 0.0
	_main._on_fighter_died(_main.player)
	await _wait_result()
	_check(_main.last_verdict == "mitte" and ludus.get_result_gate_text().contains("Porta Sanavivaria"),
		"missio (Mitte) result names the Porta Sanavivaria")

	# Defeat with iugula.
	ludus.get_result_primary_button().pressed.emit()
	await _wait(2)
	if _main.career.active:
		_main.career.forced_missio_roll = 0.999
		_main.start_career_bout()
		await _wait(2)
		_main.player.health = 0.0
		_main._on_fighter_died(_main.player)
		await _wait_result()
		_check(_main.last_verdict == "iugula" and ludus.get_result_gate_text().contains("Porta Libitinensis"),
			"iugula result names the Porta Libitinensis (%s)" % ludus.get_result_gate_text())
	else:
		_check(false, "career still active for the iugula check")
	_clear_storage()

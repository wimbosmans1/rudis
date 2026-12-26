extends SceneTree
## Job 52: Career mode gives a defeated AI opponent a real MITTE / IUGULA verdict.
##   godot --headless --path . --fixed-fps 60 --script res://tests/verdict_opponent_test.gd

var _passes := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _run() -> void:
	await process_frame
	# 1. Spare chance curve: clampf(0.30 + 0.45 * bravery + sentiment, 0.15, 0.85)
	_check(is_equal_approx(FactionsRituals.opponent_spare_chance(0.0), 0.30), "bravery 0.0 -> spare chance 0.30")
	_check(is_equal_approx(FactionsRituals.opponent_spare_chance(0.5), 0.525), "bravery 0.5 -> spare chance 0.525")
	_check(is_equal_approx(FactionsRituals.opponent_spare_chance(1.0), 0.75), "bravery 1.0 -> spare chance 0.75")
	_check(is_equal_approx(FactionsRituals.opponent_spare_chance(1.0, 0.30), 0.85), "spare chance capped at 0.85")
	_check(is_equal_approx(FactionsRituals.opponent_spare_chance(0.0, -0.30), 0.15), "spare chance floored at 0.15")

	# 2. Deterministic rolls: low bravery + high roll -> iugula; high bravery + low roll -> mitte.
	var timid := FactionsRituals.roll_opponent_verdict(0.05, 0.0, 0.80)
	var brave := FactionsRituals.roll_opponent_verdict(0.95, 0.0, 0.20)
	_check(timid == "iugula", "timid opponent (bravery 0.05, roll 0.80) is condemned: %s" % timid)
	_check(brave == "mitte", "brave opponent (bravery 0.95, roll 0.20) is spared: %s" % brave)
	_check(str(FactionsRituals.fallen_exit_gate(timid).get("id", "")) == "libitinensis"
		and str(FactionsRituals.fallen_exit_gate(timid).get("line", "")).contains("Porta Libitinensis"),
		"condemned opponent leaves through the Porta Libitinensis (Gate of Death)")
	_check(str(FactionsRituals.fallen_exit_gate(brave).get("id", "")) == "sanavivaria"
		and str(FactionsRituals.fallen_exit_gate(brave).get("line", "")).contains("Porta Sanavivaria"),
		"spared opponent leaves through the Porta Sanavivaria (Gate of Life)")

	# 3. Crowd sentiment matters: an unpopular faction lowers the spare chance.
	var hostile := FactionsRituals.roll_opponent_verdict(0.4, -0.06, 0.46)
	var favoured := FactionsRituals.roll_opponent_verdict(0.4, 0.06, 0.46)
	_check(hostile == "iugula" and favoured == "mitte",
		"same bravery/roll: hostile crowd condemns (%s), friendly crowd spares (%s)" % [hostile, favoured])
	var s_mur := FactionsRituals.opponent_missio_sentiment(Fighter.GladiatorClass.THRAEX, Fighter.GladiatorClass.MURMILLO, 0.8)
	var s_thr := FactionsRituals.opponent_missio_sentiment(Fighter.GladiatorClass.THRAEX, Fighter.GladiatorClass.MURMILLO, 0.2)
	_check(s_mur > 0.0 and s_thr < 0.0, "opponent sentiment follows the crowd lean (Murmillo %+.3f / Thraex %+.3f)" % [s_mur, s_thr])

	# 4. Random rolls produce BOTH outcomes across bravery levels (not hardcoded mitte).
	seed(52)
	var counts := {"mitte": 0, "iugula": 0}
	for i in 400:
		var b := float(i % 11) / 10.0
		var k := FactionsRituals.roll_opponent_verdict(b)
		counts[k] = int(counts[k]) + 1
	_check(int(counts["mitte"]) > 40 and int(counts["iugula"]) > 40,
		"400 random opponent verdicts include both outcomes (mitte %d, iugula %d)" % [counts["mitte"], counts["iugula"]])
	var timid_dead := 0
	var brave_dead := 0
	for i in 400:
		if FactionsRituals.roll_opponent_verdict(0.0) == "iugula":
			timid_dead += 1
		if FactionsRituals.roll_opponent_verdict(1.0) == "iugula":
			brave_dead += 1
	_check(timid_dead > brave_dead, "timid opponents are condemned more often (%d/400) than brave ones (%d/400)" % [timid_dead, brave_dead])

	# 5. main.gd wiring: Career win branch rolls the opponent verdict; loss branch unchanged.
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var start := src.find("func _on_fighter_died")
	var body := src.substr(start, src.find("round_finished.emit(player_won)", start) - start)
	_check(body.contains("FactionsRituals.roll_opponent_verdict(bravery, opp_sentiment)"),
		"Career win path rolls the defeated opponent's verdict")
	_check(body.contains('kind = "mitte" if (oc == "missio" or oc == "missus_periit") else "iugula"'),
		"Career player-loss missio / iugula logic is unchanged")
	_check(body.contains("await _play_verdict(kind, loser, winner, note, player_won)"),
		"the rolled verdict is passed to the in-arena verdict")

	# 6. Career bookkeeping still works for wins and losses.
	var c := CareerState.new()
	c.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 52)
	var wins_before := c.wins
	var res := c.record_bout_result(true, 70.0)
	_check(str(res.get("outcome", "")) != "" and c.wins == wins_before + 1, "record_bout_result(win) still records the win")

	print("VERDICT OPPONENT TEST SUMMARY: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

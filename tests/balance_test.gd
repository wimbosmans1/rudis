extends SceneTree
## Fast check for job 7 (balance the duel), light version.
##
##   godot --headless --fixed-fps 60 --script res://tests/balance_test.gd
##
## Checks that the job 17 type identities and job 15 stats are unchanged,
## that the computer opponent rolls past an opponent when backed to the wall,
## and that a few AI-vs-AI bouts end in a sensible time.

var _main: Node2D
var _left_ai: Node
var _failures := 0


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	await physics_frame
	await physics_frame
	var f: Fighter = _main.player
	var G := Fighter.GladiatorClass

	# Job 17 identities kept (Wim, 25 Dec: "Don't change too much").
	f.apply_class(G.RETIARIUS)
	_check(is_equal_approx(f.damage_scale, 0.75) and is_equal_approx(f.high_taken_scale, 1.18),
		"retiarius keeps weak hits (x0.75) and takes more unarmoured damage (x1.18)")
	_check(is_equal_approx(f.max_health, 100.0) and is_equal_approx(f.block_strength, 0.40),
		"retiarius keeps 100 human health and the weakest bare-arm block (0.40)")
	_check(is_equal_approx(Fighter.NET_DAMAGE, 2.0) and is_equal_approx(Fighter.TANGLE_TIME, 1.3),
		"net stays a small-damage tangle (2 damage, 1.3 s)")
	f.apply_class(G.MURMILLO)
	_check(is_equal_approx(f.max_health, 100.0) and is_equal_approx(f.block_strength, 0.92) and is_equal_approx(f.endurance, 1.15),
		"murmillo keeps 100 health, strongest block 0.92 and realistic endurance 1.15")
	f.apply_class(G.SECUTOR)
	_check(is_equal_approx(f.endurance, 1.00) and is_equal_approx(f.stamina_regen_scale, 0.80), "secutor keeps normal human endurance 1.00 with closed-helmet regen drag x0.80")
	f.apply_class(G.THRAEX)
	_check(is_equal_approx(f.max_health, 100.0) and is_equal_approx(Fighter.AROUND_SHIELD_PART, 0.35),
		"thraex keeps 100 human health and 35 % around a high block")
	f.apply_class(G.HOPLOMACHUS)
	_check(is_equal_approx(Fighter.SPEAR_CLOSE_SCALE, 0.5), "hoplomachus spear stays weak up close (x0.5)")
	f.apply_class(G.PROVOCATOR)
	_check(is_equal_approx(f.high_taken_scale, 0.6), "provocator breastplate keeps high hits at 60 %")

	# Wall escape: a fighter backed to the left wall rolls past the opponent.
	var ai: Node = _main.ai_controller
	_main.player_controller.set_physics_process(false)
	ai.set_physics_process(false)
	f.apply_class(G.HOPLOMACHUS)
	_main.opponent.apply_class(G.MURMILLO)
	f.reset(60.0, 1)
	_main.opponent.reset(150.0, -1)
	ai.fighter = f
	ai.target = _main.opponent
	await physics_frame
	var toward := signf(_main.opponent.position.x - f.position.x)
	_check(ai._backed_to_wall(toward), "hoplomachus at the left edge is backed to the wall")
	_check(not ai._backed_to_wall(-toward), "the open side is not a wall")

	# Short AI-vs-AI bouts: they should end, and not in a few seconds.
	_left_ai = load("res://scripts/ai_controller.gd").new()
	_main.add_child(_left_ai)
	_left_ai.fighter = _main.player
	_left_ai.target = _main.opponent
	var pairs := [[G.MURMILLO, G.THRAEX], [G.MURMILLO, G.HOPLOMACHUS], [G.SECUTOR, G.RETIARIUS], [G.PROVOCATOR, G.PROVOCATOR]]
	var seed_value := 7000
	for pair in pairs:
		var t := await _bout(pair[0], pair[1], seed_value)
		seed_value += 1
		var label := "%s vs %s" % [Fighter.class_name_of(pair[0]), Fighter.class_name_of(pair[1])]
		_check(t > 8.0 and t < 120.0, "%s AI bout lasts a readable time (%.1f s)" % [label, t])

	print("ALL PASSED" if _failures == 0 else "FAILED: %d" % _failures)
	quit(0 if _failures == 0 else 1)


func _bout(left: int, right: int, seed_value: int) -> float:
	_main.player.apply_class(left)
	_main.opponent.apply_class(right)
	_main.player.reset(400.0, 1)
	_main.opponent.reset(880.0, -1)
	_left_ai._rng.seed = seed_value
	_main.ai_controller._rng.seed = seed_value * 7919 + 13
	_left_ai.enabled = true
	_main.ai_controller.enabled = true
	var frames := 0
	while frames < 120 * 60:
		await physics_frame
		frames += 1
		if _main.player.is_dead() or _main.opponent.is_dead():
			break
	_left_ai.enabled = false
	_main.ai_controller.enabled = false
	return frames / 60.0

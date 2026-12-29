extends SceneTree
## Headless AI-vs-AI balance simulation over realistic Roman pairings.
##
##   godot --headless --path . --fixed-fps 60 --script res://tests/balance_sim.gd
##
## Runs all 5 realistic pairings (4 classic + Thraex vs Hoplomachus), 20 bouts
## each with sides swapped and fixed seeds. Fixes mirror bout left/right counts.

const BOUTS_PER_PAIRING := 20
const TIMEOUT_S := 120.0
const BASE_SEED := 7000

var _main: Node2D
var _left_ai: Node
var _right_ai: Node
var _names: Array = []


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _run() -> void:
	await physics_frame
	await physics_frame
	_main.player_controller.set_physics_process(false)
	# Job 93 harness fix: Main ends the round when a fighter dies and, 1.2 s later,
	# plays the verdict, which switched the scene's AI (right fighter) off during
	# later bouts, so the left fighter won almost every bout after the first.
	for f in [_main.player, _main.opponent]:
		if f.died.is_connected(_main._on_fighter_died):
			f.died.disconnect(_main._on_fighter_died)
	_main.set_physics_process(false)
	_left_ai = load("res://scripts/ai_controller.gd").new()
	_main.add_child(_left_ai)
	_left_ai.fighter = _main.player
	_left_ai.target = _main.opponent
	_right_ai = _main.ai_controller
	for k in Fighter.CLASS_ORDER:
		_names.append(Fighter.class_name_of(k))
	var pairings: Array = Fighter.realistic_pairing_list()

	var total_time := 0.0
	var timeouts := 0
	var draws := 0
	var bouts := 0
	var all_left := 0
	var durations: Array = []
	var lines: Array = []

	for idx in pairings.size():
		var pair: Array = pairings[idx]
		var a: int = pair[0]
		var b: int = pair[1]
		var a_wins := 0
		var b_wins := 0
		var left_wins := 0
		var right_wins := 0
		var pair_timeouts := 0
		var pair_time := 0.0
		for n in BOUTS_PER_PAIRING:
			var left: int = a if n % 2 == 0 else b
			var right: int = b if n % 2 == 0 else a
			var seed_value := BASE_SEED + idx * 1000 + n
			var result: Dictionary = await _bout(left, right, seed_value)
			var t: float = result["time"]
			pair_time += t
			durations.append(t)
			total_time += t
			bouts += 1
			var side: String = result["winner_side"]
			if result["timeout"]:
				pair_timeouts += 1
				timeouts += 1
			if side == "draw":
				if not result["timeout"]:
					draws += 1
				continue
			if side == "left":
				left_wins += 1
				all_left += 1
				if left == a:
					a_wins += 1
				else:
					b_wins += 1
			else:
				right_wins += 1
				if right == a:
					a_wins += 1
				else:
					b_wins += 1
		var label := "%s vs %s" % [_names[a], _names[b]]
		if a == b:
			lines.append("%-28s left wins %2d, right wins %2d, timeouts %d, avg %.1f s" % [
				label, left_wins, right_wins, pair_timeouts, pair_time / BOUTS_PER_PAIRING])
		else:
			lines.append("%-28s %s %2d - %2d %s  (%s %.0f%%)  timeouts %d, avg %.1f s" % [
				label, _names[a], a_wins, b_wins, _names[b], _names[a],
				100.0 * a_wins / maxf(1.0, a_wins + b_wins), pair_timeouts, pair_time / BOUTS_PER_PAIRING])

	print("=== Realistic Pairings (%d bouts each, sides swapped) ===" % BOUTS_PER_PAIRING)
	for l in lines:
		print(l)
	durations.sort()
	print("left-side wins: %d / %d" % [all_left, bouts])
	print("=== Pacing ===")
	print("bouts %d, avg %.1f s, median %.1f s, min %.1f s, max %.1f s, timeouts %d (%.1f%%), draws %d" % [
		bouts, total_time / bouts, durations[durations.size() / 2], durations[0], durations[-1],
		timeouts, 100.0 * timeouts / bouts, draws])
	quit(0)


func _bout(left: int, right: int, seed_value: int) -> Dictionary:
	_main.player.apply_class(left)
	_main.opponent.apply_class(right)
	# Job 93 harness fix: 400/880 was fine before Job 85, but the arena bounds now
	# start at x=640, so the left fighter was clamped onto the left wall. Spawn
	# around the world centre instead, same 480 px gap, both inside the bounds.
	var centre_x: float = _main.arena.world_center_x()
	_main.player.reset(centre_x - 240.0, 1)
	_main.opponent.reset(centre_x + 240.0, -1)
	_main.round_active = true
	_left_ai._rng.seed = seed_value
	_right_ai._rng.seed = seed_value * 7919 + 13
	_left_ai._think_timer = 0.0
	_right_ai._think_timer = 0.0
	_left_ai._block_timer = 0.0
	_right_ai._block_timer = 0.0
	_left_ai.enabled = true
	_right_ai.enabled = true
	var frames := 0
	var max_frames := int(TIMEOUT_S * 60.0)
	while frames < max_frames:
		await physics_frame
		frames += 1
		if _main.player.is_dead() or _main.opponent.is_dead():
			break
	_left_ai.enabled = false
	_right_ai.enabled = false
	var t := frames / 60.0
	var pd: bool = _main.player.is_dead()
	var od: bool = _main.opponent.is_dead()
	if pd and od:
		return {"winner_side": "draw", "time": t, "timeout": false}
	if pd:
		return {"winner_side": "right", "time": t, "timeout": false}
	if od:
		return {"winner_side": "left", "time": t, "timeout": false}
	var lp: float = _main.player.health / _main.player.max_health
	var rp: float = _main.opponent.health / _main.opponent.max_health
	if absf(lp - rp) < 0.001:
		return {"winner_side": "draw", "time": t, "timeout": true}
	return {"winner_side": "left" if lp > rp else "right", "time": t, "timeout": true}

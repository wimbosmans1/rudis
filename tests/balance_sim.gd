extends SceneTree
## Headless AI-vs-AI balance simulation (job 7).
##
##   godot --headless --path . --fixed-fps 60 --script res://tests/balance_sim.gd
##
## Pits the same computer opponent (AIController) against itself for every
## pairing of the six types, both sides of the arena, with fixed seeds.
## Prints win rates per pairing, overall win rate per type, fight duration
## and timeout/draw rate.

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
	# Both sides are steered by the same AI.
	_main.player_controller.set_physics_process(false)
	_left_ai = load("res://scripts/ai_controller.gd").new()
	_main.add_child(_left_ai)
	_left_ai.fighter = _main.player
	_left_ai.target = _main.opponent
	_right_ai = _main.ai_controller
	for k in Fighter.CLASS_ORDER:
		_names.append(Fighter.class_name_of(k))
	var types: Array = Fighter.CLASS_ORDER

	var wins := {}      # type -> wins
	var played := {}    # type -> bouts
	var total_time := 0.0
	var timeouts := 0
	var draws := 0
	var bouts := 0
	var all_left := 0
	var durations: Array = []
	var lines: Array = []

	for i in types.size():
		for j in range(i, types.size()):
			var a: int = types[i]
			var b: int = types[j]
			var a_wins := 0
			var b_wins := 0
			var pair_timeouts := 0
			var left_wins := 0
			var pair_time := 0.0
			for n in BOUTS_PER_PAIRING:
				# Swap sides every other bout, so a side advantage cancels out.
				var left: int = a if n % 2 == 0 else b
				var right: int = b if n % 2 == 0 else a
				var seed_value := BASE_SEED + i * 1000 + j * 100 + n
				var result: Dictionary = await _bout(left, right, seed_value)
				var t: float = result["time"]
				pair_time += t
				durations.append(t)
				total_time += t
				bouts += 1
				var winner: int = result["winner"]
				if result["timeout"]:
					pair_timeouts += 1
					timeouts += 1
				if winner == -1:
					if not result["timeout"]:
						draws += 1
					continue
				if a != b:
					played[a] = played.get(a, 0) + 1
					played[b] = played.get(b, 0) + 1
				if winner == left:
					left_wins += 1
					all_left += 1
				if winner == a:
					a_wins += 1
					if a != b:
						wins[a] = wins.get(a, 0) + 1
				else:
					b_wins += 1
					if a != b:
						wins[b] = wins.get(b, 0) + 1
			var label := "%s vs %s" % [_names[a], _names[b]]
			if a == b:
				lines.append("%-28s left wins %2d, right wins %2d, timeouts %d, avg %.1f s" % [label, a_wins, b_wins, pair_timeouts, pair_time / BOUTS_PER_PAIRING])
			else:
				lines.append("%-28s %s %2d - %2d %s  (%s %.0f%%)  timeouts %d, avg %.1f s" % [label, _names[a], a_wins, b_wins, _names[b], _names[a], 100.0 * a_wins / maxf(1.0, a_wins + b_wins), pair_timeouts, pair_time / BOUTS_PER_PAIRING])

	print("=== Pairings (%d bouts each, sides swapped) ===" % BOUTS_PER_PAIRING)
	for l in lines:
		print(l)
	print("=== Overall win rate per type (mirror bouts excluded) ===")
	for k in types:
		var p: int = played.get(k, 0)
		var w: int = wins.get(k, 0)
		print("%-14s %3d / %3d  %.1f%%" % [_names[k], w, p, 100.0 * w / maxf(1.0, p)])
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
	_main.player.reset(400.0, 1)
	_main.opponent.reset(880.0, -1)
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
		return {"winner": -1, "time": t, "timeout": false}
	if pd:
		return {"winner": right, "time": t, "timeout": false}
	if od:
		return {"winner": left, "time": t, "timeout": false}
	# Timeout: the fighter with more health left (share of max) wins; equal = draw.
	var lp: float = _main.player.health / _main.player.max_health
	var rp: float = _main.opponent.health / _main.opponent.max_health
	if absf(lp - rp) < 0.001:
		return {"winner": -1, "time": t, "timeout": true}
	return {"winner": left if lp > rp else right, "time": t, "timeout": true}

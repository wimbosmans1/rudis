extends SceneTree
## Job 93 pairing simulation harness (AI vs AI), based on tests/balance_sim.gd, with spawn positions moved inside the arena bounds.
## Same pairings, bout count, side swapping and seeds as tests/balance_sim.gd.
## Adds: the game's 90 s umpire stop (stantes missi draw), and what decided each bout.
##
##   godot --headless --path <project> --fixed-fps 60 --script res://tests/pairing_sim.gd -- <pairing_index> <out.json>

const BOUTS_PER_PAIRING := 20
const TIMEOUT_S := 120.0
const BASE_SEED := 7000
const UMPIRE_S := 90.0   # Main.BOUT_TIME_LIMIT

var _main: Node2D
var _left_ai: Node
var _right_ai: Node
var _names: Array = []


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _cause(loser: Fighter, winner: Fighter) -> String:
	if winner.last_killing_blow_was_special:
		match winner.signature_kind():
			Fighter.Signature.NET:
				return "net/dagger finish"
			Fighter.Signature.CHARGE:
				return "pursuit" if winner.gladiator_class == Fighter.GladiatorClass.SECUTOR else "shield press/charge"
			Fighter.Signature.CURVED_CUT:
				return "curved cut"
			Fighter.Signature.SPEAR_THRUST:
				return "spear thrust"
			Fighter.Signature.SHIELD_BASH:
				return "shield bash"
	if loser.stat_high_hits + loser.stat_low_hits == 0 and winner.stat_special_hits == 0:
		return "unknown"
	return "low attacks" if loser.stat_low_hits > loser.stat_high_hits else "high attacks"


func _run() -> void:
	await physics_frame
	await physics_frame
	var args := OS.get_cmdline_user_args()
	var only := int(args[0]) if args.size() > 0 else -1
	var out_path := args[1] if args.size() > 1 else "/tmp/pairing_sim.json"
	_main.player_controller.set_physics_process(false)
	# Main ends the round when a fighter dies and, 1.2 s later, plays the verdict.
	# Left running, that switched the scene's AI (right fighter) off during later bouts,
	# so the left fighter won almost every bout after the first. Disconnect it.
	for f in [_main.player, _main.opponent]:
		if f.died.is_connected(_main._on_fighter_died):
			f.died.disconnect(_main._on_fighter_died)
	_main.set_physics_process(false)
	# Disable rendering, Live-3D backdrop, audio, FX, and modular compositing in the
	# headless simulation harness only so bouts run at full CPU speed.
	_main.visible = false
	_main.arena.unload_live_3d()
	_main.arena.set_process(false)
	_main.hud.visible = false
	_main.hud.set_process(false)
	_main.touch_controls.visible = false
	_main.touch_controls.set_process(false)
	_main.menu.visible = false
	_main.menu.set_process(false)
	_main.sfx.set_process(false)
	var music_node := _main.get_node_or_null("Music")
	if music_node != null:
		music_node.set_process(false)
	_main.blood_fx.set_physics_process(false)
	_main.sand_fx.set_physics_process(false)
	if _main.faction_hud != null:
		_main.faction_hud.visible = false
		_main.faction_hud.set_process(false)
	if _main.arena_ritual != null:
		_main.arena_ritual.set_process(false)
	if _main.verdict_scene != null:
		_main.verdict_scene.set_process(false)
	_main.player.use_modular_murmillo = false
	_main.opponent.use_modular_murmillo = false
	_main.player.set_physics_process(false)
	_main.opponent.set_physics_process(false)
	_main.ai_controller.set_physics_process(false)
	_left_ai = load("res://scripts/ai_controller.gd").new()
	_main.add_child(_left_ai)
	_left_ai.fighter = _main.player
	_left_ai.target = _main.opponent
	_left_ai.set_physics_process(false)
	_right_ai = _main.ai_controller
	for k in Fighter.CLASS_ORDER:
		_names.append(Fighter.class_name_of(k))
	var pairings: Array = Fighter.realistic_pairing_list()
	var results: Array = []
	for idx in pairings.size():
		if only >= 0 and idx != only:
			continue
		var pair: Array = pairings[idx]
		for n in BOUTS_PER_PAIRING:
			var left: int = pair[0] if n % 2 == 0 else pair[1]
			var right: int = pair[1] if n % 2 == 0 else pair[0]
			var seed_value := BASE_SEED + idx * 1000 + n
			var res: Dictionary = await _bout(left, right, seed_value)
			res["pairing"] = idx
			res["n"] = n
			res["seed"] = seed_value
			res["left"] = _names[left]
			res["right"] = _names[right]
			res["a"] = _names[pair[0]]
			res["b"] = _names[pair[1]]
			results.append(res)
			print(JSON.stringify(res))
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(results, "\t"))
	f.close()
	quit(0)


func _bout(left: int, right: int, seed_value: int) -> Dictionary:
	seed(seed_value * 31 + 7)  # global RNG (parry disarm rolls) reproducible per bout
	_main.player.apply_class(left)
	_main.opponent.apply_class(right)
	# tests/balance_sim.gd spawns at 400/880, but since Job 85 the arena bounds start at
	# x=640, so the left fighter is clamped onto the left wall. Spawn around the world
	# centre instead, same 480 px gap, both fighters well inside the bounds.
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
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	var steps := {"left": 0, "right": 0}
	var prev := {"left": p.state, "right": o.state}
	var min_stam := {"left": p.stamina, "right": o.stamina}
	const DT := 1.0 / 60.0
	while frames < max_frames:
		p._physics_process(DT)
		o._physics_process(DT)
		_right_ai._physics_process(DT)
		_left_ai._physics_process(DT)
		frames += 1
		for side in ["left", "right"]:
			var f: Fighter = p if side == "left" else o
			if f.state == Fighter.State.DODGE and prev[side] != Fighter.State.DODGE:
				steps[side] += 1
			prev[side] = f.state
			min_stam[side] = minf(min_stam[side], f.stamina)
		if p.is_dead() or o.is_dead():
			break
	_left_ai.enabled = false
	_right_ai.enabled = false
	var t := frames / 60.0
	var out := {"time": t, "back_steps_left": steps["left"], "back_steps_right": steps["right"],
		"disarms_left": p.stat_disarms if "stat_disarms" in p else 0,
		"disarms_right": o.stat_disarms if "stat_disarms" in o else 0,
		"hp_left": snappedf(p.health, 0.1), "hp_right": snappedf(o.health, 0.1),
		"stam_left": snappedf(p.stamina, 0.1), "stam_right": snappedf(o.stamina, 0.1)}
	var pd := p.is_dead()
	var od := o.is_dead()
	# Original balance_sim rule (timeout at 120 s decided on health).
	if pd and od:
		out["sim_winner_side"] = "draw"
	elif pd:
		out["sim_winner_side"] = "right"
	elif od:
		out["sim_winner_side"] = "left"
	else:
		var lp0 := p.health / p.max_health
		var rp0 := o.health / o.max_health
		out["sim_winner_side"] = "draw" if absf(lp0 - rp0) < 0.001 else ("left" if lp0 > rp0 else "right")
	out["sim_timeout"] = not (pd or od)
	# Game rule: a fighter at 0 health loses; otherwise the umpire stops the bout at 90 s = draw.
	if pd and od:
		out["winner_side"] = "draw"
		out["ending"] = "double knockout"
		out["cause"] = "both fell"
	elif pd or od:
		out["winner_side"] = "right" if pd else "left"
		var loser: Fighter = p if pd else o
		var winner: Fighter = o if pd else p
		out["ending"] = "knockout"
		var c := "low attacks" if winner.stat_low_hits > winner.stat_high_hits else "high attacks"
		if winner.last_killing_blow_was_special:
			match winner.signature_kind():
				Fighter.Signature.NET: c = "net"
				Fighter.Signature.CHARGE: c = "pursuit" if winner.gladiator_class == Fighter.GladiatorClass.SECUTOR else "shield press / charge"
				Fighter.Signature.CURVED_CUT: c = "curved cut"
				Fighter.Signature.SPEAR_THRUST: c = "spear thrust"
				Fighter.Signature.SHIELD_BASH: c = "shield bash"
		out["cause"] = "killing blow: " + c
		out["winner_high_hits"] = winner.stat_high_hits
		out["winner_low_hits"] = winner.stat_low_hits
		out["winner_special_hits"] = winner.stat_special_hits
		out["loser_blocks"] = loser.stat_blocks
	else:
		out["winner_side"] = "draw"
		out["ending"] = "umpire stop (time)" if t >= UMPIRE_S - 0.05 else "unfinished"
		var lp := p.health / p.max_health
		var rp := o.health / o.max_health
		out["health_leader"] = "draw" if absf(lp - rp) < 0.001 else ("left" if lp > rp else "right")
		out["cause"] = "no knockout within %.0f s" % UMPIRE_S
	return out

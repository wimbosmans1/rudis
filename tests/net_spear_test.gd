extends SceneTree
## Targeted check for net retraction, a blocked net, and spear pushback (job 22).
##   godot --headless --path . --fixed-fps 60 --script res://tests/net_spear_test.gd

var _main: Node2D
var _passes := 0
var _failures := 0


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _setup(player_kind: int, opponent_kind: int, gap: float) -> void:
	_main.start_round()
	_main.player_controller.set_physics_process(false)
	_main.player_controller.enabled = false
	_main.ai_controller.set_physics_process(false)
	_main.ai_controller.enabled = false
	_main.player.apply_class(player_kind)
	_main.opponent.apply_class(opponent_kind)
	_main.player.reset(_main.arena.world_center_x() - gap / 2.0, 1)
	_main.opponent.reset(_main.arena.world_center_x() + gap / 2.0, -1)
	await _wait(3)


func _hold_block(f: Fighter, height: int) -> void:
	f.wants_block = true
	f.block_height = height


func _run() -> void:
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	var RET := Fighter.GladiatorClass.RETIARIUS
	var SEC := Fighter.GladiatorClass.SECUTOR
	var HOP := Fighter.GladiatorClass.HOPLOMACHUS
	var MUR := Fighter.GladiatorClass.MURMILLO

	# ---------------- Blocking stops the net ----------------
	await _setup(SEC, RET, 200.0)
	_hold_block(p, Fighter.AttackKind.HIGH)
	await _wait(2)
	_check(p.is_blocking(), "secutor is holding a high block")
	var hp_before := p.health
	var stam_before := p.stamina
	_check(o.try_signature(), "retiarius throws the net at a blocking secutor")
	var saw_block_retract := false
	var tangled := false
	for i in 80:
		await _wait(1)
		if p.is_tangled():
			tangled = true
		if o.net_is_retracting():
			saw_block_retract = true
			break
	_check(not tangled and not p.is_tangled(), "blocking stops the net from catching")
	_check(absf(p.health - hp_before) < 0.01, "blocked net does no damage (lost %.2f)" % (hp_before - p.health))
	_check(p.stamina < stam_before - 0.5, "blocked net spends block stamina (%.1f -> %.1f)" % [stam_before, p.stamina])
	_check(saw_block_retract, "blocked net starts the retraction animation")
	var retract_started_away := absf(o.net_world_x() - o.position.x) > 40.0
	_check(retract_started_away, "retraction starts from the blocked net, away from the retiarius")
	var finished := false
	for i in 40:
		await _wait(1)
		if not o.net_is_retracting():
			finished = true
			break
	_check(finished and absf(o.net_world_x() - (o.position.x - float(o.facing) * 22.0)) < 8.0,
		"blocked-net retraction finishes back at the retiarius (net x %.1f, body x %.1f)" % [o.net_world_x(), o.position.x])

	# Low block also turns the net aside.
	await _setup(SEC, RET, 200.0)
	_hold_block(p, Fighter.AttackKind.LOW)
	await _wait(2)
	o.try_signature()
	tangled = false
	for i in 80:
		await _wait(1)
		if p.is_tangled():
			tangled = true
			break
		if o.net_is_retracting():
			break
	_check(not tangled and not p.is_tangled(), "a low block also stops the net from catching")

	# Unblocked net still catches.
	await _setup(SEC, RET, 200.0)
	o.try_signature()
	tangled = false
	for i in 80:
		await _wait(1)
		if p.is_tangled():
			tangled = true
			break
	_check(tangled, "an unblocked net still catches")
	_check(o.net_is_caught() and not o.net_is_retracting(), "caught net stays on the opponent while tangled")

	# ---------------- Retraction when the tangle ends ----------------
	# Sprint 1: the tangle ends when the caught fighter cuts the net 3 times.
	for i in 3:
		p.try_cut_net()
		await _wait(24 if i < 2 else 1)
	var ended := not p.is_tangled()
	_check(ended, "tangle effect ends after 3 cuts of the net")
	await _wait(1)
	_check(o.net_is_retracting(), "net retraction starts when the tangle effect ends")
	var mid_away := false
	for i in 8:
		await _wait(1)
		if o.net_is_retracting() and absf(o.net_world_x() - o.position.x) > 30.0:
			mid_away = true
	finished = false
	for i in 40:
		await _wait(1)
		if not o.net_is_retracting():
			finished = true
			break
	_check(mid_away, "during retraction the net is still out toward the opponent")
	_check(finished and absf(o.net_world_x() - (o.position.x - float(o.facing) * 22.0)) < 8.0,
		"after the tangle, retraction finishes back at the retiarius")
	_check(o.state == Fighter.State.IDLE or o.state == Fighter.State.WALK or o.state == Fighter.State.BLOCK,
		"retiarius is free to act while the net is pulled back (state %d)" % o.state)

	# ---------------- Retraction on a miss ----------------
	await _setup(SEC, RET, 520.0)
	o.try_signature()
	var miss_retract := false
	for i in 120:
		await _wait(1)
		if o.net_is_retracting():
			miss_retract = true
			break
	_check(miss_retract and not p.is_tangled(), "missed net starts the retraction animation")
	finished = false
	for i in 40:
		await _wait(1)
		if not o.net_is_retracting():
			finished = true
			break
	_check(finished and absf(o.net_world_x() - (o.position.x - float(o.facing) * 22.0)) < 8.0,
		"missed-net retraction finishes back at the retiarius")

	# ---------------- Spear pushback ----------------
	var spear_hit := await _push_distance(HOP, MUR, Fighter.AttackKind.HIGH, false, 150.0)
	var sword_hit := await _push_distance(MUR, HOP, Fighter.AttackKind.HIGH, false, 90.0)
	var spear_block := await _push_distance(HOP, MUR, Fighter.AttackKind.HIGH, true, 150.0)
	var sword_block := await _push_distance(MUR, HOP, Fighter.AttackKind.HIGH, true, 90.0)
	_check(spear_hit > sword_hit + 12.0 and spear_hit < sword_hit + 45.0,
		"spear hit pushes further than a sword hit, modestly (spear %.1f px, sword %.1f px)" % [spear_hit, sword_hit])
	_check(spear_block > sword_block + 8.0 and spear_block < sword_block + 36.0,
		"spear block pushes the blocking opponent modestly (spear %.1f px, sword %.1f px)" % [spear_block, sword_block])
	_check(spear_block < spear_hit, "blocked spear pushes less than a clean spear hit (%.1f vs %.1f)" % [spear_block, spear_hit])

	var hasta: Dictionary = Fighter.WEAPONS["hasta"]
	_check(is_equal_approx(float(hasta["pushback_bonus_px"]), 28.0) and is_equal_approx(float(hasta["block_pushback_px"]), 18.0),
		"hasta carries Layer 2 pushback 28 px on hit and 18 px on block (ASSUMED)")
	var gladius: Dictionary = Fighter.WEAPONS["gladius"]
	_check(not gladius.has("pushback_bonus_px"), "gladius has no spear pushback bonus")

	print("net_spear_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


## Defender displacement caused by one attack, after knockback settles.
func _push_distance(attacker_kind: int, defender_kind: int, attack: int, defender_blocks: bool, gap: float) -> float:
	await _setup(defender_kind, attacker_kind, gap)
	var defender: Fighter = _main.player
	var attacker: Fighter = _main.opponent
	if defender_blocks:
		_hold_block(defender, attack)
		await _wait(2)
	var x0 := defender.position.x
	attacker.try_attack(attack)
	var moved := false
	for i in 90:
		await _wait(1)
		if absf(defender.position.x - x0) > 0.4:
			moved = true
		if moved and absf(defender._knockback) < 1.0 and i > 8:
			break
	return absf(defender.position.x - x0)

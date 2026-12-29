extends SceneTree
## Job 93: shared moveset rules R1-R7 and the decision NOT to add a knockdown kick.
##
##   godot --headless --path . --fixed-fps 60 --script res://tests/job93_movesets_test.gd

var _main: Node2D
var _passes := 0
var _failures := 0
const G := Fighter.GladiatorClass
const H := Fighter.AttackKind.HIGH
const L := Fighter.AttackKind.LOW


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if ok:
		_passes += 1
		print("PASS  ", what)
	else:
		_failures += 1
		print("FAIL  ", what)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _setup(pk: int, ok: int, gap: float) -> void:
	_main.menu.show_title()
	_main.start_round()
	_main.player_controller.set_physics_process(false)
	_main.player_controller.enabled = false
	_main.ai_controller.set_physics_process(false)
	_main.ai_controller.enabled = false
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	p.apply_class(pk)
	o.apply_class(ok)
	var c: float = _main.arena.world_center_x()
	p.reset(c - gap / 2.0, 1)
	o.reset(c + gap / 2.0, -1)
	await _wait(3)


func _run() -> void:
	await _wait(2)
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	var touch: CanvasLayer = _main.touch_controls

	# ---- R1: straight-sword low attacks are thrusts; thraex keeps curved swings ----
	for k in [G.MURMILLO, G.SECUTOR, G.PROVOCATOR]:
		p.apply_class(k)
		_check(p.attack_label(L) == "LOW THRUST" and p.attack_style(L) == Fighter.AttackStyle.THRUST,
			"%s low attack is LOW THRUST" % Fighter.class_name_of(k))
	p.apply_class(G.HOPLOMACHUS)
	_check(p.attack_style(L) == Fighter.AttackStyle.THRUST, "hoplomachus SWORD is a thrust")
	p.apply_class(G.THRAEX)
	_check(p.attack_style(L) == Fighter.AttackStyle.SWING and p.attack_style(H) == Fighter.AttackStyle.SWING,
		"thraex keeps curved swings")

	# ---- R2: curved cut bonus only against a tall scutum ----
	var blocked := {}
	for def in [G.MURMILLO, G.THRAEX, G.HOPLOMACHUS]:
		await _setup(G.THRAEX, def, 190.0)
		o.wants_block = true
		o.block_height = H
		await _wait(20)  # past the parry window
		var hp0 := o.health
		p.try_signature()
		await _wait(80)
		blocked[def] = hp0 - o.health
	_check(blocked[G.MURMILLO] >= 12.0 * 0.35 - 0.2,
		"curved cut gets at least 35 %% through a tall scutum block (%.2f)" % blocked[G.MURMILLO])
	_check(blocked[G.THRAEX] < blocked[G.MURMILLO] - 0.5 and blocked[G.HOPLOMACHUS] < blocked[G.MURMILLO] - 0.5,
		"curved cut is a normal blocked hit on small shields (thraex %.2f, hoplomachus %.2f)" % [blocked[G.THRAEX], blocked[G.HOPLOMACHUS]])

	# ---- R3: shield strikes drain guard and push by shield mass ----
	var drain := {}
	var push := {}
	for att in [G.MURMILLO, G.PROVOCATOR]:
		await _setup(att, G.PROVOCATOR, 190.0)
		o.wants_block = true
		o.block_height = H
		await _wait(20)
		var st0 := o.stamina
		var x0 := o.position.x
		p.try_signature()
		await _wait(70)
		drain[att] = st0 - o.stamina
		push[att] = absf(o.position.x - x0)
	_check(drain[G.MURMILLO] > Fighter.BLOCK_STAMINA_COST + 2.0,
		"blocked shield press drains extra guard stamina (%.1f)" % drain[G.MURMILLO])
	_check(drain[G.MURMILLO] > drain[G.PROVOCATOR] + 0.3,
		"heavier murmillo scutum drains more guard than the provocator shield (%.1f vs %.1f)" % [drain[G.MURMILLO], drain[G.PROVOCATOR]])
	p.apply_class(G.MURMILLO)
	_check(p.signature_label() == "SHIELD PRESS", "murmillo signature is SHIELD PRESS")

	# no shield: longer stagger
	await _setup(G.PROVOCATOR, G.RETIARIUS, 190.0)
	p.try_signature()
	var stag_none := 0.0
	for i in 90:
		await physics_frame
		if o.state == Fighter.State.HURT:
			stag_none = o._hurt_duration
			break
	await _setup(G.PROVOCATOR, G.THRAEX, 190.0)
	p.try_signature()
	var stag_shield := 0.0
	for i in 90:
		await physics_frame
		if o.state == Fighter.State.HURT:
			stag_shield = o._hurt_duration
			break
	_check(stag_none > stag_shield + 0.05,
		"shield bash staggers a defender with no shield longer (%.2f vs %.2f s)" % [stag_none, stag_shield])

	# ---- R4: net on a striking arm needs 4 cuts ----
	await _setup(G.SECUTOR, G.RETIARIUS, 230.0)
	p.try_attack(H)
	var guard := 0
	while not p.is_in_strike_or_recovery() and guard < 60:
		await physics_frame
		guard += 1
	var arm := p.is_in_strike_or_recovery()
	var res := p.receive_net(o, 2.0)
	_check(arm and res == "tangled" and p.net_hits_left() == 4 and p.state != Fighter.State.ATTACK,
		"net landing during a strike stops the attack and needs 4 cuts (%d)" % p.net_hits_left())
	await _setup(G.SECUTOR, G.RETIARIUS, 230.0)
	res = p.receive_net(o, 2.0)
	_check(res == "tangled" and p.net_hits_left() == 3, "net on a standing fighter still needs 3 cuts (%d)" % p.net_hits_left())

	# ---- R5: trident close penalty ----
	p.apply_class(G.RETIARIUS)
	_check(is_equal_approx(p.close_gap, 204.0) and is_equal_approx(p.close_scale, 0.75),
		"trident close penalty x0.75 inside 204 px")

	# ---- R6: BACK STEP ----
	for k in [G.RETIARIUS, G.THRAEX, G.HOPLOMACHUS]:
		await _setup(k, G.MURMILLO, 300.0)
		var s0 := p.stamina
		var x0 := p.position.x
		var ok := p.try_dodge(1.0)  # even holding forward, the step goes back
		var early := p.is_evading()
		await _wait(16)  # 0.27 s
		var late := p.is_evading()
		var still := p.state == Fighter.State.DODGE
		await _wait(8)
		var moved := x0 - p.position.x
		_check(ok and early and not late and moved > 40.0 and moved < 172.0,
			"%s back step: invulnerable early %s, not at 0.27 s %s, moved back %.0f px" % [Fighter.class_name_of(k), early, late, moved])
		_check(s0 - p.stamina < 12.0, "%s back step costs about 8 stamina (%.1f)" % [Fighter.class_name_of(k), s0 - p.stamina])
	_check(InputMap.has_action("dodge") and InputMap.action_get_events("dodge").size() > 0,
		"back step stays on the dodge key (Space)")

	# ---- R7: parry disarm ----
	var disarms := 0
	var tries := 40
	for i in tries:
		await _setup(G.HOPLOMACHUS, G.MURMILLO, 230.0)
		o.wants_block = false
		p.try_attack(H)
		await _wait(12)  # raise the guard just before the spear lands: timed parry
		o.wants_block = true
		o.block_height = H
		for j in 60:
			await physics_frame
			if p.is_disarmed():
				break
		if p.is_disarmed():
			disarms += 1
			if i == tries - 1 or disarms == 1:
				for w in 40:
					await physics_frame
					if p.state == Fighter.State.IDLE or p.state == Fighter.State.WALK:
						break
				var spear_ok := p.try_attack(H)
				var sword_ok := p.try_attack(L)
				_check(not spear_ok and p._disarmed_weapon == "hasta", "disarmed hoplomachus cannot use SPEAR")
				_check(sword_ok, "disarmed hoplomachus can still use SWORD")
	_check(disarms > 0 and disarms < tries,
		"timed murmillo parry sometimes disarms the spear (%d of %d)" % [disarms, tries])
	p.apply_class(G.RETIARIUS)
	_check(not p.can_disarm_by_parry(), "retiarius has no shield and cannot disarm by parry")

	# ---- No knockdown kick / stomp button (no historical attestation) ----
	_check(not InputMap.has_action("stomp") and not InputMap.has_action("kick"), "no stomp/kick input action")
	_check(not touch.buttons.has("stomp") and not touch.buttons.has("kick"), "no stomp/kick touch button")
	_check(not p.has_method("try_stomp") and not p.has_method("try_kick"), "no kick action on the fighter")

	# ---- Five right-hand buttons kept ----
	_check(touch.buttons.size() == 7, "touch controls keep 2 move buttons + 5 right-hand buttons (%d)" % touch.buttons.size())

	print("%d passed, %d failed" % [_passes, _failures])
	print("ALL PASSED" if _failures == 0 else "FAILED: %d" % _failures)
	quit(0 if _failures == 0 else 1)

extends SceneTree
## Targeted check for the per-type 5-button combat layout.
##   godot --headless --path . --fixed-fps 60 --script res://tests/type_controls_test.gd

var _main: Node2D
var _passes := 0
var _failures := 0

const G := Fighter.GladiatorClass
const H := Fighter.AttackKind.HIGH
const L := Fighter.AttackKind.LOW

## slot -> [action, label] per type. Slots: block_high (top-left), attack_high
## (top-right), block_low (bottom-left), attack_low (bottom-right), dodge (wide bottom).
const EXPECTED := {
	G.MURMILLO: [["block_high", "BLOCK\nHIGH"], ["attack_high", "STAB"], ["block_low", "BLOCK\nLOW"], ["attack_low", "LOW\nTHRUST"], ["signature", "SHIELD\nPRESS"]],
	G.SECUTOR: [["block_high", "BLOCK\nHIGH"], ["attack_high", "THRUST"], ["block_low", "BLOCK\nLOW"], ["attack_low", "LOW\nTHRUST"], ["signature", "PURSUIT"]],
	G.PROVOCATOR: [["block_high", "BLOCK\nHIGH"], ["attack_high", "THRUST"], ["block_low", "BLOCK\nLOW"], ["attack_low", "LOW\nTHRUST"], ["signature", "SHIELD\nBASH"]],
	G.RETIARIUS: [["block_high", "PARRY"], ["attack_high", "JAB"], ["signature", "NET"], ["attack_low", "DAGGER"], ["dodge", "BACK\nSTEP"]],
	G.THRAEX: [["block_high", "BLOCK"], ["attack_high", "HOOK"], ["signature", "CURVED\nCUT"], ["attack_low", "LEG\nCUT"], ["dodge", "BACK\nSTEP"]],
	G.HOPLOMACHUS: [["block_high", "BLOCK"], ["attack_high", "SPEAR"], ["signature", "SPEAR\nTHRUST"], ["attack_low", "SWORD"], ["dodge", "BACK\nSTEP"]],
}
const SLOTS := ["block_high", "attack_high", "block_low", "attack_low", "dodge"]
const HEAVY := [G.MURMILLO, G.SECUTOR, G.PROVOCATOR]
const LIGHT := [G.RETIARIUS, G.THRAEX, G.HOPLOMACHUS]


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


func _setup(player_kind: int, opponent_kind: int, gap: float, keys := true) -> void:
	_main.start_round()
	_main.player_controller.set_physics_process(keys)
	_main.player_controller.enabled = keys
	_main.ai_controller.set_physics_process(false)
	_main.ai_controller.enabled = false
	_release_all()
	_main.player.apply_class(player_kind)
	_main.opponent.apply_class(opponent_kind)
	# Job 85 moved the arena bounds: x=640 is now the left edge, so spawning around 640
	# clamped fighters onto the left wall. Spawn around the world centre instead.
	var centre_x: float = _main.arena.world_center_x()
	_main.player.reset(centre_x - gap / 2.0, 1)
	_main.opponent.reset(centre_x + gap / 2.0, -1)
	_main.touch_controls.configure_for_fighter(_main.player)
	await _wait(3)


func _release_all() -> void:
	for a in ["block", "block_high", "block_low", "attack_high", "attack_low", "dodge", "signature", "move_left", "move_right"]:
		Input.action_release(a)


func _touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _name(kind: int) -> String:
	return Fighter.class_name_of(kind)


func _run() -> void:
	await _wait(2)
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	var touch: CanvasLayer = _main.touch_controls
	touch.force_touch = true
	_main.apply_layout()
	touch.visible = true

	_check(InputMap.has_action("signature"), "input action 'signature' exists")
	var has_u := false
	for e in InputMap.action_get_events("signature"):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_U:
			has_u = true
	_check(has_u, "signature is on key U")
	for a in ["move_left", "move_right", "attack_high", "attack_low", "block", "block_high", "block_low", "dodge"]:
		_check(InputMap.has_action(a), "existing action %s still exists" % a)

	# ---- Layout per type: same 5 slots, same geometry, type labels/actions ----
	_check(touch.buttons.size() == 7, "still 7 touch buttons (2 move + 5 right-hand)")
	for kind in EXPECTED:
		await _setup(kind, G.MURMILLO if kind != G.MURMILLO else G.THRAEX, 300.0)
		touch.visible = true
		var exp: Array = EXPECTED[kind]
		var all_ok := true
		var desc := ""
		for i in SLOTS.size():
			var act: String = touch.slot_action(SLOTS[i])
			var txt: String = touch.slot_text(SLOTS[i])
			desc += "[%s=%s]" % [act, txt.replace("\n", " ")]
			if act != exp[i][0] or txt != exp[i][1]:
				all_ok = false
		_check(all_ok, "%s buttons: %s" % [_name(kind), desc])

	# set_attack_labels stays backwards compatible
	touch.set_attack_labels("HIGH", "LOW")
	_check(touch.slot_text("attack_high") == "HIGH" and touch.slot_text("attack_low") == "LOW",
		"set_attack_labels still works")

	# ---- Metadata ----
	for kind in HEAVY:
		p.apply_class(kind)
		_check(not p.can_roll() and p.uses_split_block(), "%s: heavy scutum, no roll, split block" % _name(kind))
	for kind in LIGHT:
		p.apply_class(kind)
		_check(p.can_roll() and not p.uses_split_block(), "%s: light, can roll, single defense" % _name(kind))

	# ---- Heavy types cannot roll (player or AI) ----
	for kind in HEAVY:
		await _setup(kind, G.THRAEX if kind != G.MURMILLO else G.THRAEX, 300.0, false)
		var s0 := p.stamina
		_check(not p.try_dodge(-1.0) and p.state != Fighter.State.DODGE and is_equal_approx(p.stamina, s0),
			"%s player cannot roll" % _name(kind))
		o.apply_class(kind)
		o.reset(700.0, -1)
		await _wait(2)
		_check(not o.try_dodge(-1.0) and o.state != Fighter.State.DODGE, "%s opponent/AI cannot roll" % _name(kind))
	for kind in LIGHT:
		await _setup(kind, G.MURMILLO, 300.0, false)
		_check(p.try_dodge(-1.0) and p.state == Fighter.State.DODGE, "%s can roll" % _name(kind))

	# ---- Signature touch button fires each type's signature ----
	for kind in EXPECTED:
		await _setup(kind, G.THRAEX if kind == G.MURMILLO else G.MURMILLO, 220.0, true)
		touch.visible = true
		var slot := "dodge" if kind in HEAVY else "block_low"
		var b: TouchScreenButton = touch.buttons[slot]
		_touch(0, b.position, true)
		await _wait(3)
		_touch(0, b.position, false)
		await _wait(2)
		_check(p.is_using_signature(), "%s: tapping the %s touch button starts the signature" % [_name(kind), p.signature_label()])
		await _wait(2)
		touch._process(0.0)
		var face = b.get_child(0)
		_check(p.signature_cooldown_left() > 0.0 and face.cooling, "%s: signature button shows cooldown" % _name(kind))

	# ---- Keyboard U fires the signature; HIGH + LOW chord still works ----
	await _setup(G.RETIARIUS, G.SECUTOR, 220.0, true)
	Input.action_press("signature")
	await _wait(2)
	Input.action_release("signature")
	await _wait(2)
	_check(p.is_using_signature(), "key U fires the retiarius NET")
	await _setup(G.RETIARIUS, G.SECUTOR, 220.0, true)
	Input.action_press("attack_high")
	await _wait(1)
	Input.action_press("attack_low")
	await _wait(2)
	_check(p.is_using_signature(), "HIGH + LOW chord still fires the signature")
	_release_all()

	# ---- Light types: single defense meets both heights with real stats ----
	for kind in LIGHT:
		for height in [H, L]:
			await _setup(G.MURMILLO, kind, 90.0, false)
			o.wants_block = true
			o.block_height = H if height == L else L  # stored height deliberately "wrong"
			await _wait(14)  # past the 0.16 s timed-parry window, so a held guard reads "blocked"
			_check(o.is_blocking(), "%s is blocking" % _name(kind))
			var before := o.health
			var res: String = o.receive_hit(p, 10.0, height)
			var taken := before - o.health
			var eff: float = o.block_strength_for(height)
			_check(res == "blocked", "%s single %s blocks a %s hit (result %s)" % [_name(kind), p_def(kind), "high" if height == H else "low", res])
			_check(taken < 10.0 and eff > 0.0, "%s %s block uses block_strength %.2f (took %.2f of 10)" % [_name(kind), "high" if height == H else "low", eff, taken])
		# signature strike (high) is met too
		await _setup(G.MURMILLO, kind, 90.0, false)
		o.wants_block = true
		o.block_height = L
		await _wait(2)
		var r2: String = o.receive_signature_strike(p, 10.0, false, false)
		_check(r2 == "blocked", "%s single defense blocks a signature strike" % _name(kind))
		# net is stopped by any block (already height-independent)
		await _setup(G.RETIARIUS, kind, 200.0, false)
		o.wants_block = true
		await _wait(2)
		var r3: String = o.receive_net(p, 2.0)
		_check(r3 == "blocked", "%s defense stops the net" % _name(kind))

	# Expected Layer 2 stats
	# Layer 2 shield/parry stats (block_strength_for then applies the skill adjustment).
	var raw := {G.RETIARIUS: [0.40, 0.40], G.THRAEX: [0.55, 0.85], G.HOPLOMACHUS: [0.65, 0.80]}
	for kind in raw:
		var sh: Dictionary = Fighter.SHIELDS[Fighter.LOADOUTS[kind]["shield"]]
		_check(is_equal_approx(float(sh["block_high"]), raw[kind][0]) and is_equal_approx(float(sh["block_low"]), raw[kind][1]),
			"%s Layer 2 defense %.2f/%.2f" % [_name(kind), float(sh["block_high"]), float(sh["block_low"])])

	# ---- Heavy types keep high vs low ----
	for kind in HEAVY:
		await _setup(G.THRAEX, kind, 90.0, false)
		o.wants_block = true
		o.block_height = H
		await _wait(2)
		var r_wrong: String = o.receive_hit(p, 10.0, L)
		_check(r_wrong == "hit", "%s BLOCK HIGH does not stop a low hit" % _name(kind))
		await _setup(G.THRAEX, kind, 90.0, false)
		o.wants_block = true
		o.block_height = H
		await _wait(14)  # past the 0.16 s timed-parry window, so a held guard reads "blocked"
		var r_right: String = o.receive_hit(p, 10.0, H)
		_check(r_right == "blocked", "%s BLOCK HIGH stops a high hit" % _name(kind))

	# ---- Light type touch: top-left PARRY/BLOCK engages the guard ----
	for kind in LIGHT:
		await _setup(kind, G.MURMILLO, 300.0, true)
		touch.visible = true
		var b: TouchScreenButton = touch.buttons["block_high"]
		_touch(0, b.position, true)
		await _wait(3)
		_check(p.is_blocking(), "%s touch %s engages the guard" % [_name(kind), p.defense_label()])
		_touch(0, b.position, false)
		await _wait(3)

	# ---- change_attack_to_signature uses attack_timing stamina ----
	for kind in [G.MURMILLO, G.RETIARIUS, G.THRAEX]:
		await _setup(kind, G.MURMILLO if kind != G.MURMILLO else G.THRAEX, 90.0, false)
		p.try_attack(H)
		await _wait(1)
		var paid: float = float(p.attack_timing(H)["stamina"])
		var sig: float = p.action_cost(Fighter.SIGNATURE_COST)
		var before := p.stamina
		var ok: bool = p.change_attack_to_signature()
		var extra := before - p.stamina
		_check(ok and absf(extra - maxf(sig - paid, 0.0)) < 0.001,
			"%s chord conversion tops up attack_timing cost %.2f -> %.2f (extra %.2f)" % [_name(kind), paid, sig, extra])

	print("type_controls_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func p_def(kind: int) -> String:
	var f: Fighter = _main.player
	var save := f.gladiator_class
	f.gladiator_class = kind
	var d := f.defense_label()
	f.gladiator_class = save
	return d

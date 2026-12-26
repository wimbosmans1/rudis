extends SceneTree
## Targeted check for the 3-layer Rudis model (Fighter / Equipment / Style)
## and realistic Roman pairings enforcement.
##   godot --headless --path . --fixed-fps 60 --script res://tests/layered_model_test.gd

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
	_main.menu.show_title()
	_main.start_round()
	_main.player_controller.set_physics_process(false)
	_main.player_controller.enabled = false
	_main.ai_controller.set_physics_process(false)
	_main.ai_controller.enabled = false
	_main.player.apply_class(player_kind)
	_main.opponent.apply_class(opponent_kind)
	_main.player.reset(640.0 - gap / 2.0, 1)
	_main.opponent.reset(640.0 + gap / 2.0, -1)
	await _wait(3)


func _button(who: String, kind: int, on_result: bool) -> Button:
	var screen: Control = _main.menu._result_screen if on_result else _main.menu._free_play_screen
	for button in _main.menu._type_buttons:
		if button.get_meta("who") == who and int(button.get_meta("kind")) == kind and screen.is_ancestor_of(button):
			return button
	return null


func _run() -> void:
	await _wait(2)
	var G := Fighter.GladiatorClass
	var H := Fighter.AttackKind.HIGH
	var L := Fighter.AttackKind.LOW
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent

	# ---- Layer 1: Human physiology (no fake stamina pools or 0.70 endurance cliffs) ----
	for k in Fighter.CLASS_ORDER:
		p.apply_class(k)
		var cname := Fighter.class_name_of(k)
		_check(is_equal_approx(p.max_health, 100.0) and is_equal_approx(p.max_stamina, 100.0),
			"Layer 1 %s: equal human HP (%.0f) and stamina pool (%.0f)" % [cname, p.max_health, p.max_stamina])
		_check(p.endurance >= 0.95 and p.endurance <= 1.15,
			"Layer 1 %s: realistic human endurance (%.2f, no fake cliff)" % [cname, p.endurance])

	# ---- Layer 2: Computed gear mass = exact sum of equipped pieces ----
	for k in Fighter.CLASS_ORDER:
		p.apply_class(k)
		var cname := Fighter.class_name_of(k)
		var expected_gear := Fighter.computed_gear_mass_kg(k)
		var expected_total := p.body_mass_kg + Fighter.computed_equipment_mass_kg(k)
		_check(is_equal_approx(p.gear_mass_kg, expected_gear) and is_equal_approx(p.total_mass_kg(), expected_total),
			"Layer 2 %s: gear_mass %.1f kg == computed sum, total %.1f kg" % [cname, p.gear_mass_kg, p.total_mass_kg()])

	# ---- Layer 2: Armour & helmet protection zones + secutor breathing drag ----
	p.apply_class(G.SECUTOR)
	_check(is_equal_approx(p.endurance, 1.0) and p.helmet_stamina_regen_mult < 0.9 and is_equal_approx(p.stamina_regen_scale, p.endurance * p.helmet_stamina_regen_mult),
		"Layer 2 Secutor: normal endurance (%.2f) with closed-helmet regen drag (x%.2f)" % [p.endurance, p.helmet_stamina_regen_mult])

	# Secutor smooth helmet reduces trident high-thrust damage compared with murmillo galea
	await _setup(G.RETIARIUS, G.SECUTOR, 120.0)
	p.try_attack(H)
	await _wait(60)
	var jab_on_sec := o.max_health - o.health
	await _setup(G.RETIARIUS, G.MURMILLO, 120.0)
	p.try_attack(H)
	await _wait(60)
	var jab_on_mur := o.max_health - o.health
	_check(jab_on_sec < jab_on_mur * 0.80,
		"Layer 2 Secutor helmet protects against high trident thrusts (%.2f vs %.2f on murmillo)" % [jab_on_sec, jab_on_mur])

	# Provocator breastplate reduces unblocked high hits to 60%
	await _setup(G.PROVOCATOR, G.PROVOCATOR, 90.0)
	p.try_attack(H)
	await _wait(60)
	var high_on_prov := o.max_health - o.health
	await _setup(G.PROVOCATOR, G.MURMILLO, 90.0)
	p.try_attack(H)
	await _wait(60)
	var high_on_mur := o.max_health - o.health
	_check(is_equal_approx(high_on_prov, high_on_mur * 0.6),
		"Layer 2 Provocator cardiophylax reduces high hits to 60%% (%.2f vs %.2f)" % [high_on_prov, high_on_mur])

	# Thraex & Hoplomachus tall greaves reduce unblocked low hits to 60%
	await _setup(G.MURMILLO, G.THRAEX, 90.0)
	p.try_attack(L)
	await _wait(60)
	var low_on_thr := o.max_health - o.health
	await _setup(G.MURMILLO, G.HOPLOMACHUS, 90.0)
	p.try_attack(L)
	await _wait(60)
	var low_on_hop := o.max_health - o.health
	_check(is_equal_approx(low_on_thr, 9.0 * 0.6) and is_equal_approx(low_on_hop, 9.0 * 0.6),
		"Layer 2 tall greaves reduce low hits to 60%% (thraex %.2f, hoplomachus %.2f)" % [low_on_thr, low_on_hop])

	# Retiarius unarmoured body takes >100% on clean hits while staying ultra-light
	p.apply_class(G.RETIARIUS)
	_check(p.gear_mass_kg < 5.0 and p.high_taken_scale > 1.0 and p.low_taken_scale > 1.0,
		"Layer 2 Retiarius: ultra-light gear (%.1f kg) and unarmoured damage multipliers (x%.2f / x%.2f)" % [p.gear_mass_kg, p.high_taken_scale, p.low_taken_scale])

	# Weighted net tangle reduces opponent's effective block strength
	await _setup(G.RETIARIUS, G.SECUTOR, 90.0)
	o.wants_block = true
	o.block_height = L
	await _wait(2)
	p.try_attack(L)
	await _wait(60)
	var blocked_free := o.max_health - o.health

	await _setup(G.RETIARIUS, G.SECUTOR, 90.0)
	o.receive_net(p, 0.0)
	o.wants_block = true
	o.block_height = L
	await _wait(2)
	p.try_attack(L)
	await _wait(60)
	var blocked_tangled := o.max_health - o.health
	_check(blocked_tangled > blocked_free * 2.5,
		"Layer 2 weighted net tangle severely reduces opponent block (%.2f tangled vs %.2f free)" % [blocked_tangled, blocked_free])

	# ---- Layer 3: Fighting style doctrines ----
	var ret_doc: Dictionary = Fighter.style_doctrine(G.RETIARIUS)
	var sec_doc: Dictionary = Fighter.style_doctrine(G.SECUTOR)
	_check(float(ret_doc["dodge_chance"]) > float(ret_doc["block_chance"]) * 3.0 and bool(ret_doc["tangle_rush"]),
		"Layer 3 Retiarius doctrine: strongly prefers dodge (%.2f) over block (%.2f) and rushes tangled foes" % [ret_doc["dodge_chance"], ret_doc["block_chance"]])
	_check(bool(sec_doc["pursue_when_fresh"]) and float(sec_doc["aggression"]) > 0.65,
		"Layer 3 Secutor doctrine: pursues aggressively while fresh (aggression %.2f)" % sec_doc["aggression"])

	# ---- Realistic pairings: helper + menu UI enforcement ----
	_check(Fighter.is_realistic_pairing(G.MURMILLO, G.THRAEX) and Fighter.is_realistic_pairing(G.MURMILLO, G.HOPLOMACHUS),
		"Pairings: Murmillo allows Thraex and Hoplomachus")
	_check(not Fighter.is_realistic_pairing(G.MURMILLO, G.RETIARIUS) and not Fighter.is_realistic_pairing(G.MURMILLO, G.SECUTOR),
		"Pairings: Murmillo rejects Retiarius and Secutor")
	_check(Fighter.allowed_opponents(G.SECUTOR) == [G.RETIARIUS] and Fighter.allowed_opponents(G.RETIARIUS) == [G.SECUTOR],
		"Pairings: Secutor <-> Retiarius are paired exclusively")
	_check(Fighter.allowed_opponents(G.PROVOCATOR) == [G.PROVOCATOR],
		"Pairings: Provocator is mirror-only")

	_main.menu.show_title()
	for pk in Fighter.CLASS_ORDER:
		_button("player", pk, false).pressed.emit()
		await _wait(1)
		var opp_kind: int = _main.menu.get_opponent_kind()
		_check(Fighter.is_realistic_pairing(pk, opp_kind),
			"Menu: selecting %s auto-ensures realistic opponent (%s)" % [Fighter.class_name_of(pk), Fighter.class_name_of(opp_kind)])
		var buttons_ok := true
		for ok in Fighter.CLASS_ORDER:
			var btn := _button("opponent", ok, false)
			var want_disabled := not Fighter.is_realistic_pairing(pk, ok)
			if btn.disabled != want_disabled:
				buttons_ok = false
		_check(buttons_ok, "Menu: for %s, only realistic opponent buttons are enabled" % Fighter.class_name_of(pk))

	print("%d passed, %d failed" % [_passes, _failures])
	print("ALL PASSED" if _failures == 0 else "FAILED: %d" % _failures)
	quit(0 if _failures == 0 else 1)

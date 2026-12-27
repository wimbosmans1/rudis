extends SceneTree
## Targeted check: the four added gladiator types (secutor, thraex,
## hoplomachus, provocator): selection, stats, drawing, signature moves,
## and that a new type never throws the net.
##   godot --headless --path . --fixed-fps 60 --script res://tests/new_types_test.gd

var _main: Node2D
var _failures := 0
var _ai_signatures := {}

func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1

func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func _button(who: String, kind: int, on_result: bool) -> Button:
	var screen: Control = _main.menu._result_screen if on_result else _main.menu._free_play_screen
	for button in _main.menu._type_buttons:
		if button.get_meta("who") == who and int(button.get_meta("kind")) == kind and screen.is_ancestor_of(button):
			return button
	return null

## Sets both types through the title buttons and starts a round at a given gap.
func _setup(player_kind: int, opponent_kind: int, gap: float) -> void:
	_main.menu.show_title()
	_main.start_round()
	_main.player.apply_class(player_kind)
	_main.opponent.apply_class(opponent_kind)
	_main.player_controller.set_physics_process(false)
	_main.player_controller.enabled = false
	_main.ai_controller.set_physics_process(false)
	_main.ai_controller.enabled = false
	_main.player.reset(640.0 - gap / 2.0, 1)
	_main.opponent.reset(640.0 + gap / 2.0, -1)
	await _wait(3)

func _net_seen(f: Fighter, frames: int) -> bool:
	var seen := false
	for i in frames:
		await _wait(1)
		if f.net_is_flying():
			seen = true
	return seen

func _run() -> void:
	await _wait(2)
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	var G := Fighter.GladiatorClass
	var S := Fighter.Signature
	var new_types := [G.SECUTOR, G.THRAEX, G.HOPLOMACHUS, G.PROVOCATOR]
	var names := {G.SECUTOR: "Secutor", G.THRAEX: "Thraex", G.HOPLOMACHUS: "Hoplomachus", G.PROVOCATOR: "Provocator"}

	# ---- Selection on the title screen ----
	for kind in new_types:
		for who in ["player", "opponent"]:
			_check(_button(who, kind, false) != null, "title has a %s choice for %s" % [names[kind], who])
	for kind in new_types:
		_button("player", kind, false).pressed.emit()
		await _wait(2)
		_check(p.gladiator_class == kind, "choosing %s makes you the %s" % [names[kind], names[kind].to_lower()])
		_check(p.display_name == ("You - " + str(_main.menu.free_play_names()[0]) + " (" + str(names[kind]) + ")"), "your name says %s (%s)" % [names[kind].to_lower(), p.display_name])
		_check((_main.hud._player_bars["name"] as Label).text == ("You - " + str(_main.menu.free_play_names()[0]) + " (" + str(names[kind]) + ")"), "health bar shows %s" % names[kind])
		var opp_allowed: int = int(Fighter.allowed_opponents(kind)[0])
		_button("opponent", opp_allowed, false).pressed.emit()
		await _wait(2)
		_check(o.gladiator_class == opp_allowed and o.display_name == (str(_main.menu.free_play_names()[1]) + " (" + Fighter.class_name_of(opp_allowed) + ")"), "realistic opponent for %s can be %s (%s)" % [names[kind].to_lower(), Fighter.class_name_of(opp_allowed), o.display_name])

	# ---- Stats ----
	var expect := {
		# Job 17 changed speed, reach and block of some types (type-strengths.md).
		G.MURMILLO: [1.4, 0.725, 100.0, 205.0, 115.0, 0.92],
		G.RETIARIUS: [1.9, 1.31, 100.0, 275.0, 150.0, 0.40],
		G.SECUTOR: [1.4, 0.725, 100.0, 210.0, 115.0, 0.86],
		G.THRAEX: [0.9, 0.34, 100.0, 235.0, 100.0, 0.55],
		G.HOPLOMACHUS: [1.6, 2.0, 100.0, 190.0, 185.0, 0.65],
		G.PROVOCATOR: [1.4, 0.725, 100.0, 225.0, 115.0, 0.80],
	}
	for kind in expect:
		p.apply_class(kind)
		var e: Array = expect[kind]
		var ok: bool = is_equal_approx(p.weapon_mass_kg, e[0]) and is_equal_approx(p.weapon_length_m, e[1]) \
			and is_equal_approx(p.max_health, e[2]) and is_equal_approx(p.move_speed, e[3]) \
			and is_equal_approx(p.reach, e[4]) and is_equal_approx(p.block_strength, e[5])
		_check(ok, "%s stats: weapon %.2f kg %.3f m, health %.0f, speed %.0f, reach %.0f, block %.2f" % [Fighter.class_name_of(kind), p.weapon_mass_kg, p.weapon_length_m, p.max_health, p.move_speed, p.reach, p.block_strength])
	p.apply_class(G.SECUTOR)
	_check(is_equal_approx(p.max_stamina, 100.0) and p.stamina_regen_scale < 1.0, "secutor keeps full human stamina (%.0f) with slower closed-helmet refill (x%.2f)" % [p.max_stamina, p.stamina_regen_scale])
	p.apply_class(G.MURMILLO)
	_check(is_equal_approx(p.max_stamina, 100.0) and is_equal_approx(p.stamina_regen_scale, 1.15), "switching back to murmillo restores its stamina refill (x1.15)")
	p.apply_class(G.THRAEX)
	var thraex_windup: float = p.attack_timing(Fighter.AttackKind.HIGH)["windup"]
	p.apply_class(G.MURMILLO)
	# Job 20: the murmillo high attack is the gladius stab. Compare with the low cut, which is still the swing.
	var murmillo_windup: float = p.attack_timing(Fighter.AttackKind.LOW)["windup"]
	p.apply_class(G.HOPLOMACHUS)
	var spear_windup: float = p.attack_timing(Fighter.AttackKind.HIGH)["windup"]
	_check(thraex_windup < murmillo_windup, "short sica swings quicker than the gladius (%.2f s vs %.2f s)" % [thraex_windup, murmillo_windup])
	# Job 19: the spear is thrust, so its length no longer makes it slower than the gladius swing.
	_check(spear_windup < murmillo_windup and spear_windup >= 0.25,
		"long spear thrusts, and is no longer slower than the gladius swing (%.2f s vs %.2f s)" % [spear_windup, murmillo_windup])
	_check(p.reach > 150.0, "hoplomachus reaches beyond the retiarius (%.0f vs 150)" % p.reach)

	# ---- Signatures and no net for new types ----
	var want_sig := {G.SECUTOR: S.CHARGE, G.THRAEX: S.CURVED_CUT, G.HOPLOMACHUS: S.SPEAR_THRUST, G.PROVOCATOR: S.SHIELD_BASH}
	for kind in new_types:
		await _setup(kind, G.MURMILLO, 90.0)
		_check(p.signature_kind() == want_sig[kind], "%s has its own signature move" % names[kind])
		var stam := p.stamina
		_check(p.try_signature(), "%s can start its signature move" % names[kind])
		# Job 15: skill and gear change the cost; base cost is still 16.
		_check(absf((stam - p.stamina) - p.action_cost(16.0)) < 0.01 and is_equal_approx(Fighter.SIGNATURE_COST, 16.0), "%s signature costs the skill/gear-adjusted 16 stamina (%.1f)" % [names[kind], stam - p.stamina])
		var flew := await _net_seen(p, 70)
		_check(not flew and not o.is_tangled(), "%s signature does not throw a net" % names[kind])
		_check(p.signature_cooldown_left() > 2.5, "%s signature has the 4 s cooldown (%.1f s left)" % [names[kind], p.signature_cooldown_left()])

	# Secutor shield rush works like the murmillo charge
	await _setup(G.SECUTOR, G.MURMILLO, 90.0)
	var start_x := p.position.x
	p.try_signature()
	await _wait(40)
	_check(absf((o.max_health - o.health) - 10.0) < 0.01, "secutor shield rush does 10 damage (%.1f)" % (o.max_health - o.health))
	_check(p.position.x - start_x > 5.0, "secutor rushed forward")

	# Thraex curved cut: some damage through a matching high block
	await _setup(G.THRAEX, G.MURMILLO, 90.0)
	p.try_signature()
	await _wait(45)
	var open_dmg := o.max_health - o.health
	_check(absf(open_dmg - 12.0) < 0.01, "thraex curved cut does 12 damage unblocked (%.1f)" % open_dmg)
	await _setup(G.THRAEX, G.MURMILLO, 90.0)
	o.wants_block = true
	o.block_height = Fighter.AttackKind.HIGH
	await _wait(2)
	p.try_signature()
	await _wait(45)
	var blocked_dmg := o.max_health - o.health
	_check(blocked_dmg >= 5.9 and blocked_dmg < open_dmg, "high block still lets part of the curved cut through (%.1f of %.1f)" % [blocked_dmg, open_dmg])
	# Compare: a normal high attack of the thraex against the same block
	await _setup(G.THRAEX, G.MURMILLO, 90.0)
	o.wants_block = true
	o.block_height = Fighter.AttackKind.HIGH
	await _wait(2)
	p.try_attack(Fighter.AttackKind.HIGH)
	await _wait(60)
	var normal_blocked := o.max_health - o.health
	_check(blocked_dmg > normal_blocked + 1.0, "curved cut through the block hurts more than a blocked normal high attack (%.1f vs %.1f)" % [blocked_dmg, normal_blocked])

	# Hoplomachus spear thrust reaches further than the murmillo's reach
	await _setup(G.HOPLOMACHUS, G.MURMILLO, 200.0)
	p.try_signature()
	await _wait(50)
	_check(absf((o.max_health - o.health) - 13.0) < 0.01, "hoplomachus spear thrust hits at 200 px (damage %.1f)" % (o.max_health - o.health))
	await _setup(G.HOPLOMACHUS, G.MURMILLO, 200.0)
	o.wants_block = true
	o.block_height = Fighter.AttackKind.HIGH
	await _wait(2)
	p.try_signature()
	await _wait(50)
	_check(o.max_health - o.health < 3.0, "high block stops the spear thrust (damage %.1f)" % (o.max_health - o.health))

	# Provocator shield bash: short, hurts and pushes back
	await _setup(G.PROVOCATOR, G.MURMILLO, 85.0)
	start_x = p.position.x
	var o_start := o.position.x
	p.try_signature()
	await _wait(40)
	_check(absf((o.max_health - o.health) - 7.0) < 0.01, "provocator shield bash does 7 damage (%.1f)" % (o.max_health - o.health))
	_check(o.position.x - o_start > 20.0, "shield bash pushes the opponent back (%.0f px)" % (o.position.x - o_start))
	_check(p.position.x - start_x < 80.0, "shield bash is a short step, not a long rush (%.0f px)" % (p.position.x - start_x))

	# Retiarius still throws the net
	await _setup(G.RETIARIUS, G.MURMILLO, 200.0)
	p.try_signature()
	_check(await _net_seen(p, 60), "retiarius still throws the net")

	# ---- Computer opponent uses the new signatures ----
	for kind in new_types:
		await _setup(G.MURMILLO, kind, 110.0 if kind != G.HOPLOMACHUS else 170.0)
		var ai = _main.ai_controller
		ai.set_physics_process(true)
		ai.enabled = true
		var used := 0
		var was := false
		for i in 60 * 40:
			await _wait(1)
			# Keep both fighters healthy and in place so the count is about choices.
			p.health = p.max_health
			o.health = o.max_health
			var now: bool = o.is_using_signature()
			if now and not was:
				used += 1
			was = now
			if o.net_is_flying():
				used = -1000
		_check(used > 0, "computer %s sometimes uses its signature (%d times in 40 s)" % [names[kind].to_lower(), used])

	# ---- Result screen offers the new types ----
	await _setup(G.MURMILLO, G.THRAEX, 120.0)
	o.health = 0.0
	_main.round_active = true
	_main._on_fighter_died(o)
	var frames := 0
	while not _main.menu.is_result_visible() and frames < 600:
		await physics_frame
		frames += 1
	_check(_main.menu.is_result_visible(), "result screen is showing")
	for kind in new_types:
		_check(_button("player", kind, true) != null and _button("opponent", kind, true) != null, "result screen offers %s for both" % names[kind])
	var hb := _button("player", G.HOPLOMACHUS, true)
	if hb != null:
		hb.pressed.emit()
	var sb := _button("opponent", G.THRAEX, true)
	if sb != null:
		sb.pressed.emit()
	await _wait(2)
	_main.start_round()
	await _wait(2)
	_check(p.gladiator_class == G.HOPLOMACHUS and o.gladiator_class == G.THRAEX, "restart uses realistic hoplomachus against thraex from the result screen")

	# ---- Screens fit, buttons are big enough to tap ----
	_main.menu.show_free_play()
	await _wait(2)
	var title_col: Control = _main.menu._free_play_screen.get_child(0).get_child(0)
	var needed := title_col.get_combined_minimum_size()
	_check(needed.y <= 720.0 and needed.x <= 1280.0, "Free Play choices fit the 1280x720 screen (%.0f x %.0f)" % [needed.x, needed.y])
	var result_col: Control = _main.menu._result_screen.get_child(0).get_child(0)
	var result_needed := result_col.get_combined_minimum_size()
	_check(result_needed.y <= 720.0 and result_needed.x <= 1280.0, "result choices fit the 1280x720 screen (%.0f x %.0f)" % [result_needed.x, result_needed.y])
	var smallest := Vector2(9999, 9999)
	var inside := true
	for button in _main.menu._type_buttons:
		smallest.x = minf(smallest.x, button.size.x)
		smallest.y = minf(smallest.y, button.size.y)
		var r: Rect2 = button.get_global_rect()
		if r.position.x < 0 or r.position.y < 0 or r.end.x > 1280 or r.end.y > 720:
			inside = false
	_check(smallest.x >= 96.0 and smallest.y >= 44.0, "type buttons are at least 96 x 44 (smallest %.0f x %.0f)" % [smallest.x, smallest.y])
	_check(inside, "every type button is inside the 1280x720 screen")
	_check(_main.menu._type_buttons.size() == 24, "six types x two sides x two screens = 24 type buttons (%d)" % _main.menu._type_buttons.size())

	print("ALL PASSED" if _failures == 0 else "FAILED: %d" % _failures)
	quit(0 if _failures == 0 else 1)

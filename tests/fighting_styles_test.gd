extends SceneTree
## Fast check for job 19 (weapon fighting styles: thrust vs swing).
##
##   godot --headless --path . --script res://tests/fighting_styles_test.gd
##
## Long weapons (retiarius trident, hoplomachus spear) thrust in a straight line,
## so their length does not slow them. Swords and the curved sica still swing,
## with rotational inertia. Wind-ups stay inside a readable reaction window.

var _main: Node2D
var _failures := 0
var _passes := 0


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


func _run() -> void:
	await physics_frame
	await physics_frame
	var p: Fighter = _main.player
	var G := Fighter.GladiatorClass
	var H := Fighter.AttackKind.HIGH
	var L := Fighter.AttackKind.LOW

	# Job 20: each type has two attacks. Retiarius JAB and DAGGER are both thrusts.
	# Hoplomachus SPEAR is a thrust; the backup SWORD is a thrust (Job 93 R1).
	p.apply_class(G.RETIARIUS)
	_check(p.attack_style(H) == Fighter.AttackStyle.THRUST and p.attack_style(L) == Fighter.AttackStyle.THRUST,
		"Retiarius jab and dagger are thrusts")
	p.apply_class(G.HOPLOMACHUS)
	_check(p.attack_style(H) == Fighter.AttackStyle.THRUST and p.attack_style(L) == Fighter.AttackStyle.THRUST,
		"Hoplomachus spear is a thrust and the backup sword is a cut")
	# Gladius types stab on the top button and cut on the bottom button.
	for k in [G.MURMILLO, G.SECUTOR, G.PROVOCATOR]:
		p.apply_class(k)
		_check(p.attack_style(H) == Fighter.AttackStyle.THRUST and p.attack_style(L) == Fighter.AttackStyle.THRUST,
			"%s top attack is a thrust and bottom attack is a low thrust (Job 93 R1)" % Fighter.class_name_of(k))
	p.apply_class(G.THRAEX)
	_check(p.attack_style(H) == Fighter.AttackStyle.SWING and p.attack_style(L) == Fighter.AttackStyle.SWING,
		"Thraex hook and leg cut stay swings")

	# Length must not slow a thrust. Same mass and strength, much longer weapon.
	p.apply_class(G.RETIARIUS)
	var short_len := p.weapon_length_m
	var w_short: float = p.attack_timing(H)["windup"]
	p.weapon_length_m = short_len * 2.0
	var w_long: float = p.attack_timing(H)["windup"]
	_check(is_equal_approx(w_short, w_long),
		"doubling trident length does not change the thrust wind-up (%.3f s vs %.3f s)" % [w_short, w_long])
	p.weapon_length_m = short_len

	# Length still slows a swing, through L^2. Job 93 R1: the straight-sword low attacks
	# are thrusts now, so the remaining swing checked here is the thraex leg cut.
	p.apply_class(G.THRAEX)
	var mur_len := p.weapon_length_m
	var s_short: float = p.attack_timing(L)["windup"]
	p.weapon_length_m = mur_len * 2.0
	var s_long: float = p.attack_timing(L)["windup"]
	_check(s_long > s_short + 0.02,
		"doubling sica length still slows the thraex swing (%.3f s vs %.3f s)" % [s_long, s_short])
	p.weapon_length_m = mur_len

	# Heavier weapon still slows a thrust, because the moving mass is larger.
	p.apply_class(G.HOPLOMACHUS)
	var spear_mass := p.weapon_mass_kg
	var h_light: float = p.attack_timing(H)["windup"]
	p.weapon_mass_kg = spear_mass + 2.0
	var h_heavy: float = p.attack_timing(H)["windup"]
	_check(h_heavy > h_light, "a heavier spear is slower to thrust (%.3f s vs %.3f s)" % [h_heavy, h_light])
	p.weapon_mass_kg = spear_mass

	# Strength still speeds a thrust.
	var st := p.strength
	var h0: float = p.attack_timing(H)["windup"]
	p.strength = st * 1.4
	var h1: float = p.attack_timing(H)["windup"]
	_check(h1 < h0, "a stronger hoplomachus thrusts quicker (%.3f s vs %.3f s)" % [h1, h0])
	p.strength = st

	# Readable window: not a slow swing, not an instant hit.
	for k in Fighter.CLASS_ORDER:
		p.apply_class(k)
		for kind in [H, L]:
			var w: float = p.attack_timing(kind)["windup"]
			var label := "%s %s" % [Fighter.class_name_of(k), "high" if kind == H else "low"]
			_check(w >= 0.25 and w <= 0.55,
				"%s wind-up stays readable (%.3f s)" % [label, w])

	p.apply_class(G.RETIARIUS)
	var ret_high: float = p.attack_timing(H)["windup"]
	p.apply_class(G.HOPLOMACHUS)
	var hop_high: float = p.attack_timing(H)["windup"]
	p.apply_class(G.MURMILLO)
	var mur_high: float = p.attack_timing(H)["windup"]
	var mur_low: float = p.attack_timing(L)["windup"]
	_check(ret_high < 0.45 and hop_high < 0.45,
		"long thrusts are no longer slow swings (retiarius %.3f s, hoplomachus %.3f s)" % [ret_high, hop_high])
	# Job 20: the murmillo high attack is now the gladius stab. The approved swing pace stays on the low cut.
	_check(mur_high >= 0.28 and mur_high <= 0.35,
		"murmillo high stab stays readable (%.3f s)" % mur_high)
	_check(mur_low >= 0.28 and mur_low < 0.478 - 0.02,
		"murmillo low thrust uses thrust timing, quicker than the old swing (%.3f s)" % mur_low)

	# Job 17 identities still there.
	p.apply_class(G.RETIARIUS)
	_check(is_equal_approx(p.damage_scale, 0.75) and is_equal_approx(p.max_health, 100.0),
		"retiarius keeps weak hits and 100 human health")
	p.apply_class(G.THRAEX)
	_check(is_equal_approx(Fighter.AROUND_SHIELD_PART, 0.35), "thraex still cuts around a high block")

	print("%d passed, %d failed" % [_passes, _failures])
	print("ALL PASSED" if _failures == 0 else "FAILED: %d" % _failures)
	quit(0 if _failures == 0 else 1)

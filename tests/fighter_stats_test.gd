extends SceneTree
## Targeted check for job 15: body stats (body weight, gear weight, strength,
## speed, acceleration) and the step build-up.
##   godot --headless --path . --fixed-fps 60 --script res://tests/fighter_stats_test.gd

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
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	p.apply_class(player_kind)
	o.apply_class(opponent_kind)
	p.reset(640.0 - gap / 2.0, 1)
	o.reset(640.0 + gap / 2.0, -1)
	await _wait(3)

## Holds dir and records the distance of each finished step and the pace after it.
func _steps(kind: int, dir: float, count: int) -> Array:
	await _setup(kind, Fighter.GladiatorClass.PROVOCATOR, 600.0)
	var p: Fighter = _main.player
	var out := []
	var was := false
	var x0 := p.position.x
	p.move_input = dir
	for i in 400:
		await physics_frame
		if p._stepping and not was:
			x0 = p._step_start_x
		if was and not p._stepping:
			out.append([absf(p.position.x - x0), p.step_pace()])
			if out.size() >= count:
				break
		was = p._stepping
	p.move_input = 0.0
	return out

## Knockback distance of the opponent after one unblocked high hit by the player.
func _knock(attacker: int, defender: int) -> float:
	await _setup(attacker, defender, 90.0)
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	var x0 := o.position.x
	p.try_attack(Fighter.AttackKind.HIGH)
	await _wait(90)
	return o.position.x - x0

## Thraex high attack against a murmillo holding a high block: damage taken.
func _swing_thr() -> float:
	await _setup(Fighter.GladiatorClass.THRAEX, Fighter.GladiatorClass.MURMILLO, 90.0)
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	o.wants_block = true
	o.block_height = Fighter.AttackKind.HIGH
	await _wait(2)
	p.try_attack(Fighter.AttackKind.HIGH)
	await _wait(90)
	return o.max_health - o.health

func _run() -> void:
	var H := Fighter.AttackKind.HIGH
	await _wait(2)
	var G := Fighter.GladiatorClass

	# ---- stats exist and are sensible for all six types ----
	await _setup(G.MURMILLO, G.MURMILLO, 400.0)
	var p: Fighter = _main.player
	var masses := {}
	for k in Fighter.CLASS_ORDER:
		p.apply_class(k)
		var ok: bool = p.body_mass_kg > 40.0 and p.body_mass_kg < 130.0 \
			and p.gear_mass_kg > 2.0 and p.gear_mass_kg < 25.0 \
			and p.strength >= 0.5 and p.strength <= 1.5 \
			and p.speed >= 150.0 and p.speed <= 320.0 and is_equal_approx(p.move_speed, p.speed) \
			and p.acceleration >= 0.5 and p.acceleration <= 1.6 \
			and is_equal_approx(p.total_mass_kg(), p.body_mass_kg + p.gear_mass_kg + p.weapon_mass_kg)
		masses[k] = p.total_mass_kg()
		_check(ok, "%s: body %.0f kg, gear %.1f kg, weapon %.1f kg, total %.1f kg, strength %.2f, speed %.0f, acceleration %.2f" % [
			Fighter.class_name_of(k), p.body_mass_kg, p.gear_mass_kg, p.weapon_mass_kg, p.total_mass_kg(), p.strength, p.speed, p.acceleration])
	p.apply_class(G.RETIARIUS)
	var ret_acc := p.acceleration
	var ret_str := p.strength
	p.apply_class(G.HOPLOMACHUS)
	_check(masses[G.RETIARIUS] < masses[G.MURMILLO] and masses[G.HOPLOMACHUS] > masses[G.MURMILLO]
		and masses[G.HOPLOMACHUS] >= masses[G.THRAEX], "retiarius lightest, hoplomachus heaviest (%.1f / %.1f / %.1f kg)" % [masses[G.RETIARIUS], masses[G.MURMILLO], masses[G.HOPLOMACHUS]])
	p.apply_class(G.MURMILLO)
	_check(p.strength > ret_str and ret_acc > p.acceleration, "murmillo strongest, retiarius quickest to accelerate")

	# ---- a step starts from standstill ----
	await _setup(G.MURMILLO, G.PROVOCATOR, 600.0)
	p = _main.player
	var xs := []
	p.move_input = 1.0
	for i in 8:
		var before := p.position.x
		await physics_frame
		xs.append(p.position.x - before)
	p.move_input = 0.0
	var peak: float = xs.max()
	_check(xs[0] < peak * 0.5, "a step starts slowly from standstill (first frame %.2f px, fastest frame %.2f px)" % [xs[0], peak])

	# ---- build-up over consecutive steps ----
	var st: Array = await _steps(G.MURMILLO, 1.0, 6)
	var d := st.map(func(e): return e[0])
	print("murmillo forward steps: ", d)
	_check(d[1] > d[0] * 1.1 and d[2] > d[1] and d[3] > d[2], "holding forward: steps gain pace (%.1f, %.1f, %.1f, %.1f px)" % [d[0], d[1], d[2], d[3]])
	_check(absf(d[5] - d[4]) < d[5] * 0.03 and d[5] <= d[3] * 1.2, "pace levels off at a top speed (%.1f then %.1f px)" % [d[4], d[5]])
	_check(d[0] < d[5] * 0.75, "first step from standstill is clearly slower than top pace (%.1f vs %.1f px)" % [d[0], d[5]])
	var sb: Array = await _steps(G.MURMILLO, -1.0, 5)
	var db := sb.map(func(e): return e[0])
	_check(db[1] > db[0] * 1.1 and db[3] > db[2], "holding back: steps gain pace too (%.1f, %.1f, %.1f, %.1f px)" % [db[0], db[1], db[2], db[3]])

	# steps to reach 90 % of top pace
	var reach := {}
	for k in [G.RETIARIUS, G.MURMILLO, G.HOPLOMACHUS]:
		var s: Array = await _steps(k, 1.0, 8)
		var top: float = s[7][0]
		var n := 8
		for i in s.size():
			if s[i][0] >= top * 0.9:
				n = i + 1
				break
		reach[k] = n
	_check(reach[G.RETIARIUS] <= reach[G.MURMILLO] and reach[G.MURMILLO] < reach[G.HOPLOMACHUS],
		"light retiarius reaches top pace in %d steps, murmillo %d, heavy hoplomachus %d" % [reach[G.RETIARIUS], reach[G.MURMILLO], reach[G.HOPLOMACHUS]])

	# ---- resets ----
	await _setup(G.MURMILLO, G.PROVOCATOR, 600.0)
	p = _main.player
	p.move_input = 1.0
	await _wait(60)
	var built := p.step_pace()
	p.move_input = 0.0
	await _wait(20)
	_check(built > 0.5 and p.step_pace() == 0.0, "stopping resets the build-up (%.2f -> %.2f)" % [built, p.step_pace()])
	p.move_input = 1.0
	await _wait(60)
	built = p.step_pace()
	p.move_input = -1.0
	await _wait(2)
	var after_turn := p.step_pace()
	p.move_input = 0.0
	_check(built > 0.5 and after_turn < 0.5, "changing direction resets the build-up (%.2f -> %.2f)" % [built, after_turn])
	await _wait(20)

	p.move_input = 1.0
	await _wait(60)
	built = p.step_pace()
	p.move_input = 0.0
	p.try_attack(Fighter.AttackKind.HIGH)
	await _wait(1)
	_check(built > 0.5 and p.step_pace() == 0.0, "attacking resets the build-up (%.2f -> %.2f)" % [built, p.step_pace()])
	await _wait(80)

	p.move_input = 1.0
	await _wait(60)
	built = p.step_pace()
	p.wants_block = true
	await _wait(2)
	var after_block := p.step_pace()
	p.wants_block = false
	p.move_input = 0.0
	_check(built > 0.5 and after_block == 0.0, "blocking resets the build-up (%.2f -> %.2f)" % [built, after_block])
	await _wait(20)

	p.move_input = 1.0
	await _wait(60)
	built = p.step_pace()
	p.move_input = 0.0
	p.apply_class(G.RETIARIUS)  # heavy scutum types can no longer roll; check the roll on a light type
	p.try_dodge(-1.0)
	await _wait(1)
	_check(built > 0.5 and p.step_pace() == 0.0, "rolling resets the build-up (%.2f -> %.2f)" % [built, p.step_pace()])
	await _wait(40)

	p.move_input = 1.0
	await _wait(60)
	built = p.step_pace()
	p.receive_hit(_main.opponent, 5.0, Fighter.AttackKind.LOW)
	await _wait(1)
	var after_hurt := p.step_pace()
	p.move_input = 0.0
	_check(built > 0.5 and after_hurt == 0.0, "taking a hit resets the build-up (%.2f -> %.2f)" % [built, after_hurt])

	# ---- mass: acceleration and knockback ----
	await _setup(G.MURMILLO, G.MURMILLO, 400.0)
	p = _main.player
	var rate_light := p._build_rate()
	p.gear_mass_kg += 10.0
	var rate_heavy := p._build_rate()
	p.gear_mass_kg -= 10.0
	_check(rate_heavy < rate_light, "same fighter with 10 kg more gear builds pace slower (%.3f vs %.3f per step)" % [rate_heavy, rate_light])

	var kb_mur := await _knock(G.MURMILLO, G.MURMILLO)
	var kb_ret := await _knock(G.MURMILLO, G.RETIARIUS)
	var kb_hop := await _knock(G.MURMILLO, G.HOPLOMACHUS)
	_check(kb_ret > kb_mur and kb_hop < kb_mur, "light retiarius is pushed back further, heavy hoplomachus less (%.1f / %.1f / %.1f px)" % [kb_ret, kb_mur, kb_hop])
	var kb_str := await _knock(G.RETIARIUS, G.MURMILLO)
	# retiarius hits x0.75 damage but knockback is not damage; compare push by strength via provocator
	var kb_prov := await _knock(G.PROVOCATOR, G.MURMILLO)
	_check(kb_str < kb_mur and kb_prov < kb_mur, "weaker attackers push less (retiarius %.1f, provocator %.1f, murmillo %.1f px)" % [kb_str, kb_prov, kb_mur])

	# ---- strength and swing speed ----
	await _setup(G.MURMILLO, G.MURMILLO, 400.0)
	p = _main.player
	var w_normal: float = p.attack_timing(Fighter.AttackKind.HIGH)["windup"]
	p.strength *= 1.5
	var w_strong: float = p.attack_timing(Fighter.AttackKind.HIGH)["windup"]
	p.strength /= 1.5
	_check(w_strong < w_normal, "stronger fighter swings the same weapon quicker (%.3f s vs %.3f s)" % [w_strong, w_normal])
	p.apply_class(G.PROVOCATOR)
	var w_prov: float = p.attack_timing(Fighter.AttackKind.HIGH)["windup"]
	p.apply_class(G.MURMILLO)
	_check(w_normal < w_prov, "murmillo (gladius, stronger) swings quicker than provocator (same gladius) (%.3f s vs %.3f s)" % [w_normal, w_prov])

	# ---- AI uses the same model ----
	await _setup(G.MURMILLO, G.MURMILLO, 500.0)
	var o: Fighter = _main.opponent
	_main.ai_controller.set_physics_process(true)
	_main.ai_controller.enabled = true
	var ai_peak := 0.0
	for i in 150:
		await physics_frame
		ai_peak = maxf(ai_peak, o.step_pace())
	_main.ai_controller.enabled = false
	_check(ai_peak > 0.5, "computer opponent builds up step pace while closing in (peak %.2f)" % ai_peak)

	# ---- Endurance: stamina pool and refill ----
	var pools := {}
	var refills := {}
	var all_set := true
	for k in Fighter.CLASS_ORDER:
		p.apply_class(k)
		pools[k] = p.max_stamina
		refills[k] = p.stamina_regen_scale
		if p.endurance < 0.5 or p.endurance > 1.5 or p.skill < 0.5 or p.skill > 1.5:
			all_set = false
		print("   %s: endurance %.2f, skill %.2f, stamina pool %.1f, refill x%.2f, gear fatigue x%.3f, high attack cost %.2f" % [
			Fighter.class_name_of(k), p.endurance, p.skill, p.max_stamina, p.stamina_regen_scale, p.gear_fatigue(), p.attack_timing(H)["stamina"]])
	_check(all_set, "endurance and skill are set for all six types")
	_check(is_equal_approx(pools[G.SECUTOR], 100.0) and is_equal_approx(refills[G.SECUTOR], 0.80),
		"secutor closed helmet: full human pool %.0f, breathing drag refill x%.2f" % [pools[G.SECUTOR], refills[G.SECUTOR]])
	_check(is_equal_approx(pools[G.MURMILLO], 100.0) and is_equal_approx(refills[G.MURMILLO], 1.15),
		"murmillo high endurance: pool %.0f, refill x%.2f" % [pools[G.MURMILLO], refills[G.MURMILLO]])
	_check(is_equal_approx(pools[G.HOPLOMACHUS], 100.0) and refills[G.HOPLOMACHUS] > refills[G.SECUTOR],
		"hoplomachus keeps full human pool (%.1f) and refills faster than closed-helmet secutor" % pools[G.HOPLOMACHUS])
	await _setup(G.MURMILLO, G.SECUTOR, 400.0)
	p = _main.player
	var o2: Fighter = _main.opponent
	p.stamina = 30.0
	o2.stamina = 30.0
	await _wait(60)
	_check(p.stamina > o2.stamina + 5.0, "high endurance refills faster (murmillo %.1f vs secutor %.1f after 1 s)" % [p.stamina, o2.stamina])

	# ---- Endurance: heavy-gear fatigue ----
	await _setup(G.MURMILLO, G.MURMILLO, 400.0)
	p = _main.player
	var fat0 := p.gear_fatigue()
	p.gear_mass_kg += 6.0
	var fat_heavy := p.gear_fatigue()
	p.endurance = 1.6
	var fat_heavy_fit := p.gear_fatigue()
	p.apply_class(G.MURMILLO)
	p.gear_mass_kg -= 6.0
	var fat_light := p.gear_fatigue()
	p.apply_class(G.MURMILLO)
	_check(is_equal_approx(fat0, 1.0) and fat_heavy > fat0 and fat_light < fat0,
		"gear fatigue: murmillo x%.3f, +6 kg gear x%.3f, -6 kg gear x%.3f" % [fat0, fat_heavy, fat_light])
	_check(fat_heavy_fit < fat_heavy and fat_heavy_fit > fat0,
		"higher endurance offsets heavy gear (x%.3f vs x%.3f)" % [fat_heavy_fit, fat_heavy])
	p.apply_class(G.HOPLOMACHUS)
	var hop_step := p.gear_fatigue()
	p.apply_class(G.RETIARIUS)
	_check(hop_step > 1.0 and p.gear_fatigue() < 1.0, "heavy hoplomachus steps cost more (x%.3f), light retiarius less (x%.3f)" % [hop_step, p.gear_fatigue()])

	# ---- Skill: action stamina cost ----
	await _setup(G.PROVOCATOR, G.MURMILLO, 400.0)
	p = _main.player
	var c0 := p.action_cost(Fighter.SIGNATURE_COST)
	p.skill = 1.25
	var c1 := p.action_cost(Fighter.SIGNATURE_COST)
	_check(c1 < c0, "higher skill lowers action stamina cost (%.2f vs %.2f)" % [c1, c0])
	p.apply_class(G.RETIARIUS)
	var ret_sig := p.action_cost(Fighter.SIGNATURE_COST)
	p.apply_class(G.MURMILLO)
	var mur_sig := p.action_cost(Fighter.SIGNATURE_COST)
	_check(ret_sig < mur_sig and is_equal_approx(mur_sig, 16.0), "skilled, light retiarius pays less for the signature (%.1f vs murmillo %.1f)" % [ret_sig, mur_sig])
	await _setup(G.RETIARIUS, G.MURMILLO, 400.0)
	p = _main.player
	var s0 := p.stamina
	p.try_dodge(-1.0)
	_check(absf((s0 - p.stamina) - p.action_cost(Fighter.DODGE_COST)) < 0.01 and s0 - p.stamina < Fighter.DODGE_COST,
		"roll uses the skill/gear cost (%.2f, base %.0f)" % [s0 - p.stamina, Fighter.DODGE_COST])

	# ---- Skill: recovery and block precision ----
	await _setup(G.PROVOCATOR, G.MURMILLO, 400.0)
	p = _main.player
	var r0: float = p.attack_timing(H)["recovery"]
	var w0: float = p.attack_timing(H)["windup"]
	p.skill = 1.25
	var r1: float = p.attack_timing(H)["recovery"]
	var w1: float = p.attack_timing(H)["windup"]
	_check(r1 < r0 and is_equal_approx(w0, w1), "higher skill shortens recovery (%.3f s vs %.3f s), wind-up unchanged" % [r1, r0])
	p.apply_class(G.PROVOCATOR)
	var b0 := p.block_strength_for(H)
	p.skill = 1.25
	var b1 := p.block_strength_for(H)
	_check(b1 > b0 and b1 < 1.0, "higher skill blocks a bit better (%.3f vs %.3f)" % [b1, b0])
	p.apply_class(G.RETIARIUS)
	_check(p.block_strength_for(H) < 0.55, "retiarius block stays weak with skill (%.2f)" % p.block_strength_for(H))
	var thr_blocked := await _swing_thr()
	_check(thr_blocked >= 14.0 * 0.35 - 0.01, "thraex high attack still gets 35 %% through a high block (%.1f)" % thr_blocked)

	print("%d passed, %d failed" % [_passes, _failures])
	print("ALL PASSED" if _failures == 0 else "FAILED: %d" % _failures)
	quit(0 if _failures == 0 else 1)

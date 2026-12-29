extends SceneTree
## Job 96 regression test:
## 1. Punishable mistakes (body-balance whiff recovery, shield-scaled block rebound,
##    post-block counter-strike pull-back skip, clean hit keeps short recovery).
## 2. Clearer attack tells (SWING_PACE 0.85 kept, heavier/signature pull-back 0.25-0.35 s,
##    distinguishable HIGH vs LOW lean & glint across modular Murmillo, other classes, FF).
## 3. Opponents with habits (stable stat+name style, AI punishes whiff & block,
##    habit memory adapts to repeated height, novice < champion mastery, EN+Latin banner).

var _passed := 0
var _failed := 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS  " + msg)
	else:
		_failed += 1
		push_error("FAIL: " + msg)
		print("FAIL  " + msg)


func _step(fighters: Array, frames: int, controllers: Array = []) -> void:
	var dt := 1.0 / 60.0
	for _i in frames:
		for c in controllers:
			c._physics_process(dt)
		for f in fighters:
			f._physics_process(dt)


func _make_pair(cls_a: Fighter.GladiatorClass, cls_b: Fighter.GladiatorClass, gap: float) -> Array:
	var a := Fighter.new()
	var b := Fighter.new()
	a.apply_class(cls_a)
	b.apply_class(cls_b)
	a.opponent = b
	b.opponent = a
	root.add_child(a)
	root.add_child(b)
	a.reset(640.0 - gap * 0.5, 1)
	b.reset(640.0 + gap * 0.5, -1)
	return [a, b]


func _run() -> void:
	# ---- 1. Clean hit keeps short recovery; whiff extends to ~0.40-0.60 s ----
	var pair := _make_pair(Fighter.GladiatorClass.MURMILLO, Fighter.GladiatorClass.THRAEX, 220.0)
	var a: Fighter = pair[0]
	var b: Fighter = pair[1]
	var base_rec := float(a.attack_timing(Fighter.AttackKind.HIGH)["recovery"])
	_check(base_rec >= 0.10 and base_rec <= 0.18, "Base clean-hit recovery stays short (%.3f s)" % base_rec)

	# Clean hit
	a.try_attack(Fighter.AttackKind.HIGH)
	var hit_frames := 0
	for _i in 80:
		_step([a, b], 1)
		hit_frames += 1
		if a.state == Fighter.State.IDLE:
			break
	_check(a.attack_outcome() == "hit", "Clean hit records outcome 'hit'")
	var hit_time := float(hit_frames) / 60.0
	var base_total := float(a.attack_timing(Fighter.AttackKind.HIGH)["windup"]) + float(a.attack_timing(Fighter.AttackKind.HIGH)["active"]) + base_rec
	_check(hit_time <= base_total + 0.12, "Clean hit keeps short total duration (%.3f s vs base %.3f s)" % [hit_time, base_total])

	# Whiff (far apart)
	a.reset(400.0, 1)
	b.reset(880.0, -1)
	a.try_attack(Fighter.AttackKind.HIGH)
	var whiff_rec_seen := 0.0
	for _i in 90:
		_step([a, b], 1)
		if a.is_in_punish_recovery():
			whiff_rec_seen = maxf(whiff_rec_seen, float(a.current_attack_timing()["recovery"]))
		if a.state == Fighter.State.IDLE:
			break
	_check(a.attack_outcome() == "whiff", "Missed attack records outcome 'whiff'")
	_check(whiff_rec_seen >= 0.40 and whiff_rec_seen <= 0.62, "Whiff recovery lands in 0.40-0.62 s window (%.3f s)" % whiff_rec_seen)

	# Whiff punish lands!
	a.reset(500.0, 1)
	b.reset(750.0, -1)  # 250 px: just outside Murmillo HIGH reach (~210 px)
	a.try_attack(Fighter.AttackKind.HIGH)
	var punished_whiff := false
	var b_hp_start := a.health
	var reacted := false
	var react_delay := 0
	for _i in 110:
		_step([a, b], 1)
		if a.is_in_punish_recovery() and not reacted:
			react_delay += 1
			if react_delay >= 5:  # ~83 ms reaction after whiff becomes visible
				b.position.x = a.position.x + 205.0  # step into punish range
				b.try_attack(Fighter.AttackKind.HIGH)
				reacted = true
		if a.health < b_hp_start and a.state == Fighter.State.HURT:
			punished_whiff = true
			break
	_check(punished_whiff, "Defender lands a clean whiff punish during attacker's miss recovery")

	# ---- 2. Block rebound + counter-strike after block ----
	# Heavy scutum block (Murmillo blocks Thraex)
	a.reset(535.0, 1)
	b.reset(745.0, -1)  # 210 px
	a.wants_block = true
	a.block_height = Fighter.AttackKind.HIGH
	_step([a, b], 14)  # past timed parry window -> regular block
	b.try_attack(Fighter.AttackKind.HIGH)
	var scutum_rebound_rec := 0.0
	var counter_launched := false
	var b_hp_before := b.health
	var counter_landed := false
	for _i in 110:
		_step([a, b], 1)
		if b.attack_outcome() == "blocked" and scutum_rebound_rec == 0.0:
			scutum_rebound_rec = float(b.current_attack_timing()["recovery"])
		if a.has_counter_window() and not counter_launched:
			a.wants_block = false
			counter_launched = a.try_attack(Fighter.AttackKind.HIGH)
			_check(float(a.current_attack_timing()["pullback"]) < float(a.attack_timing(Fighter.AttackKind.HIGH)["pullback"]) * 0.4,
				"Counter-strike after block skips most of its pull-back")
		if b.health < b_hp_before and b.state == Fighter.State.HURT:
			counter_landed = true
			break
	_check(scutum_rebound_rec >= 0.36 and scutum_rebound_rec <= 0.62, "Scutum block rebound extends attacker recovery (%.3f s)" % scutum_rebound_rec)
	_check(counter_launched and counter_landed, "Counter-strike lands cleanly after blocking a blow")

	# Shield-scaled rebound check: heavy scutum > light parmula > no-shield Retiarius
	var ret := Fighter.new()
	ret.apply_class(Fighter.GladiatorClass.RETIARIUS)
	ret.opponent = a
	root.add_child(ret)
	a.opponent = b
	# Compare rebound against Murmillo scutum vs Thraex parmula vs Retiarius no-shield
	var atk := Fighter.new()
	atk.apply_class(Fighter.GladiatorClass.MURMILLO)
	root.add_child(atk)
	atk._apply_block_rebound_recovery(a, a.block_strength_for(Fighter.AttackKind.HIGH), atk.weapon_mass_kg)
	var reb_scutum := atk._attack_extra_recovery
	atk._apply_block_rebound_recovery(b, b.block_strength_for(Fighter.AttackKind.HIGH), atk.weapon_mass_kg)
	var reb_parmula := atk._attack_extra_recovery
	atk._apply_block_rebound_recovery(ret, ret.block_strength_for(Fighter.AttackKind.HIGH), atk.weapon_mass_kg)
	var reb_noshield := atk._attack_extra_recovery
	_check(reb_scutum > reb_parmula * 1.4 and reb_parmula > reb_noshield * 1.3,
		"Block rebound scales by shield stop & mass (scutum %.3fs > parmula %.3fs > no-shield %.3fs)" % [reb_scutum, reb_parmula, reb_noshield])

	# ---- 3. Clearer attack tells ----
	_check(is_equal_approx(Fighter.SWING_PACE, 0.85), "SWING_PACE remains 0.85")
	var low_pb := float(a.attack_timing(Fighter.AttackKind.LOW)["pullback"])
	_check(low_pb >= 0.22 and low_pb <= 0.36, "Heavier LOW attack pull-back sits in ~0.25-0.35 s band (%.3f s)" % low_pb)
	_check(Fighter.CHARGE_WINDUP >= 0.25 and Fighter.CHARGE_WINDUP <= 0.35 and Fighter.BASH_WINDUP >= 0.25,
		"Signature wind-ups sit in 0.25-0.35 s band")

	a.reset(500.0, 1)
	b.reset(860.0, -1)
	a.try_attack(Fighter.AttackKind.HIGH)
	_step([a, b], 8)
	var m_hi := a.swing_motion_state()
	a.reset(500.0, 1)
	a.try_attack(Fighter.AttackKind.LOW)
	_step([a, b], 10)
	var m_lo := a.swing_motion_state()
	_check(String(m_hi["glint_kind"]) == "high" and float(m_hi["glint_alpha"]) > 0.2,
		"HIGH wind-up emits 'high' weapon glint (alpha=%.2f)" % float(m_hi["glint_alpha"]))
	_check(String(m_lo["glint_kind"]) == "low" and float(m_lo["glint_alpha"]) > 0.2,
		"LOW wind-up emits 'low' weapon glint (alpha=%.2f)" % float(m_lo["glint_alpha"]))
	_check(float(m_hi["glint_pos"].y) < float(m_lo["glint_pos"].y) - 60.0,
		"HIGH and LOW glints sit at clearly distinct heights (hi=%.0f vs lo=%.0f)" % [float(m_hi["glint_pos"].y), float(m_lo["glint_pos"].y)])
	_check(float(m_hi["lean_rad"]) < -0.05 and float(m_lo["lean_rad"]) > 0.02,
		"HIGH leans back (%.3f) while LOW crouches forward (%.3f)" % [float(m_hi["lean_rad"]), float(m_lo["lean_rad"])])

	# ---- 4. Opponents with habits + AI punish + habit memory + pre-fight banner ----
	var ai := preload("res://scripts/ai_controller.gd").new()
	ai.fighter = b
	ai.target = a
	ai.enabled = true
	ai.reaction_time = 0.22
	root.add_child(ai)

	var s1 := ai.configure_style("Flamma")
	var s2 := ai.configure_style("Flamma")
	_check(s1 == s2 and ai.style_announcement_label().find("(") > 0,
		"Opponent style is stable for named fighter (%s -> %s)" % [s1, ai.style_announcement_label()])

	# Novice vs Champion mastery
	ai.reaction_time = 0.36
	var nov_m := ai._mastery_factor()
	ai.reaction_time = 0.22
	var chp_m := ai._mastery_factor()
	_check(chp_m > nov_m + 0.25, "Champion mastery (%.2f) clearly exceeds novice (%.2f)" % [chp_m, nov_m])

	# AI punishes a whiffed player
	ai.reaction_time = 0.20
	ai.reset_memory()
	a.reset(500.0, 1)
	b.reset(740.0, -1)
	b.opponent = a
	a.opponent = b
	var ai_punished := false
	for attempt in 6:
		a.reset(500.0, 1)
		b.reset(740.0, -1)  # outside Murmillo HIGH reach (~210), inside Thraex step/reach
		a.try_attack(Fighter.AttackKind.HIGH)
		var a_hp0 := a.health
		for _f in 95:
			_step([a, b], 1, [ai])
			if a.health < a_hp0:
				ai_punished = true
				break
		if ai_punished:
			break
	_check(ai_punished, "AI punishes the player's missed attack")

	# Habit memory: repeating HIGH increases AI's block accuracy for HIGH
	ai.reset_memory()
	ai.reaction_time = 0.22
	ai.correct_block_chance = 0.72
	var acc_before := ai._effective_block_accuracy(Fighter.AttackKind.HIGH)
	for _r in 4:
		a.reset(500.0, 1)
		b.reset(880.0, -1)
		a.try_attack(Fighter.AttackKind.HIGH)
		_step([a, b], 3, [ai])
		a.state = Fighter.State.IDLE
		_step([a, b], 2, [ai])
	var acc_after := ai._effective_block_accuracy(Fighter.AttackKind.HIGH)
	_check(acc_after > acc_before + 0.08 and acc_after <= 0.94,
		"AI remembers repeated HIGH attacks and boosts block accuracy fairly (%.2f -> %.2f)" % [acc_before, acc_after])

	# Pre-fight announcement includes English + Latin style label
	var steps := FactionsRituals.ritual_steps("Titus", "Colosseum", "Marcus", Fighter.GladiatorClass.MURMILLO,
		"Veteranus", Fighter.GladiatorClass.THRAEX, "Flamma", ai.style_announcement_label())
	_check(str(steps[0]["text"]).find(ai.style_announcement_label()) >= 0,
		"Pre-fight POMPA announcement shows opponent style in English and Latin")

	a.queue_free()
	b.queue_free()
	ret.queue_free()
	atk.queue_free()
	ai.queue_free()
	print("JOB96_FUN_COMBAT_TEST: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

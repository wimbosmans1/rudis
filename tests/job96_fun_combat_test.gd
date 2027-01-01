extends SceneTree
## Job 96 regression test:
## 1. Punishable mistakes (body-balance whiff recovery, shield-scaled block rebound,
##    post-block counter-strike pull-back skip, clean hit keeps short recovery).
## 2. Clearer attack tells (SWING_PACE 0.85 kept, heavier/signature pull-back 0.25-0.35 s,
##    distinguishable HIGH vs LOW drawn poses, pull-back across modular Murmillo, other classes, FF).
## 3. Opponents with habits (stable stat+name style, AI punishes whiff & block,
##    habit memory adapts to repeated height, novice < champion mastery, EN+Latin banner).

var _passed := 0
var _failed := 0


const CombatSpeed = preload("res://scripts/combat_speed.gd")
const AI_SCRIPT = preload("res://scripts/ai_controller.gd")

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
	_check(whiff_rec_seen >= 0.40 / CombatSpeed.GAME_SPEED and whiff_rec_seen <= 0.62 / CombatSpeed.GAME_SPEED, "Whiff recovery lands in the Job 103 scaled window (%.3f s)" % whiff_rec_seen)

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
	_check(scutum_rebound_rec > float(b.attack_timing(Fighter.AttackKind.HIGH)["recovery"]) and scutum_rebound_rec >= 0.36 / CombatSpeed.GAME_SPEED and scutum_rebound_rec <= 0.62 / CombatSpeed.GAME_SPEED, "Scutum block rebound extends attacker recovery (%.3f s)" % scutum_rebound_rec)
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
	var high_pb := float(a.attack_timing(Fighter.AttackKind.HIGH)["pullback"])
	_check(low_pb > high_pb and low_pb < 0.22,
		"LOW pull-back follows its larger swing arc, no 'heavier LOW' multiplier (LOW %.3f s vs HIGH %.3f s; LOW damage 9 < HIGH 14)" % [low_pb, high_pb])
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
	a.reset(500.0, 1)
	a.try_attack(Fighter.AttackKind.HIGH)
	_step([a, b], 8)
	var frame_hi: int = a.option3_frame_index()
	a.reset(500.0, 1)
	a.try_attack(Fighter.AttackKind.LOW)
	_step([a, b], 10)
	var frame_lo: int = a.option3_frame_index()
	_check(frame_hi != frame_lo,
		"HIGH and LOW wind-ups use distinct drawn poses (%d vs %d)" % [frame_hi, frame_lo])
	_check(not m_hi.has("glint_alpha") and not m_lo.has("glint_alpha"),
		"HIGH and LOW wind-ups no longer create weapon glints")
	_check(is_equal_approx(float(m_lo["scale_y"]), 1.0), "LOW wind-up keeps natural sprite height (Job 87); crouch is in the drawn frames (scale_y=%.2f)" % float(m_lo["scale_y"]))
	_check(float(m_hi["offset_x"]) < -18.0, "HIGH wind-up draws back clearly (offset_x=%.1f)" % float(m_hi["offset_x"]))
	_check(is_zero_approx(float(m_hi["lean_rad"])) and is_zero_approx(float(m_lo["lean_rad"]))
		and String(m_hi["attack_profile"]) != String(m_lo["attack_profile"])
		and float(m_lo["offset_x"]) < 0.0 and float(m_hi["offset_x"]) < float(m_lo["offset_x"]),
		"HIGH and LOW tells differ by drawn poses and pull-back, without shear (%.1f / %.1f)" % [float(m_hi["offset_x"]), float(m_lo["offset_x"])])

	await _test_windups_without_glints()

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

	# Free Play style variety: names across rounds spread over all four styles.
	var rn = preload("res://scripts/roman_names.gd")
	var seen := {}
	for k in Fighter.CLASS_ORDER:
		var f := Fighter.new()
		f.apply_class(k)
		var per_class := {}
		for rnd in 40:
			var nm: String = rn.gladiator("freeplay:%d:opponent:%d" % [rnd, k])
			var st := AI_SCRIPT.derive_style_id(f, nm)
			per_class[st] = true
			seen[st] = true
		_check(per_class.size() >= 3, "%s Free Play opponents vary across styles (%d of 4)" % [Fighter.class_name_of(k), per_class.size()])
		f.free()
	var latin_ok := true
	for st in AI_SCRIPT.HABIT_STYLES:
		var lat := str(AI_SCRIPT.HABIT_STYLES[st]["latin"])
		if lat == "Spatiosus" or lat == "Ferox" or rn.GLADIATORS.has(lat):
			latin_ok = false
	_check(latin_ok and seen.size() == 4, "Style Latin names are fitting and not gladiator names; all 4 styles appear")

	# Habit defence: repeated height raises chance to defend / evade.
	ai.reset_memory()
	ai.style_id = ""
	a.reset(500.0, 1)
	b.reset(700.0, -1)
	a.try_attack(Fighter.AttackKind.HIGH)
	_step([a, b], 2, [ai])
	var d0 := ai._habit_defence_bonus()
	for _r in 3:
		a.state = Fighter.State.IDLE
		_step([a, b], 2, [ai])
		a.try_attack(Fighter.AttackKind.HIGH)
		_step([a, b], 2, [ai])
	var d1 := ai._habit_defence_bonus()
	_check(d0 == 0.0 and d1 >= 0.15, "Repeated HIGH raises AI defend/evade chance by %.2f (mastery-scaled)" % d1)

	a.queue_free()
	b.queue_free()
	ret.queue_free()
	atk.queue_free()
	ai.queue_free()
	print("JOB96_FUN_COMBAT_TEST: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


# Job 98: wind-up poses remain, but no weapon-tip glints, in every Violence mode.
func _test_windups_without_glints() -> void:
	var blood := BloodFx.new()
	blood.persist = false
	root.add_child(blood)
	var fighter_script := load("res://scripts/fighter.gd") as GDScript
	var modular_script := load("res://scripts/murmillo_modular.gd") as GDScript
	var removed := true
	for script in [fighter_script, modular_script]:
		for method in script.get_script_method_list():
			if String(method["name"]) in ["_draw_windup_glint", "_tell_glint_alpha", "_tell_flash_color", "get_weapon_tell_texture"]:
				removed = false
	_check(removed, "Weapon-tip glint and modular fallback glint drawing are removed")

	var fx_fighter := Fighter.new()
	root.add_child(fx_fighter)
	fx_fighter.set_physics_process(false)
	fx_fighter.set_process(false)
	var modes: Array = []
	for cls in Fighter.GladiatorClass.values():
		modes.append([cls, false])
	modes.append([Fighter.GladiatorClass.MURMILLO, true])
	var g := fx_fighter
	for lvl in [BloodFx.Level.FAMILY_FRIENDLY, BloodFx.Level.MEDIUM, BloodFx.Level.FULL]:
		blood.set_level(lvl)
		for mode in modes:
			var cls: int = mode[0]
			var modular: bool = mode[1]
			g.reset(500.0, 1)
			g.apply_class(cls)
			g.use_option3_sprites = true
			g.set_modular_murmillo(modular, MurmilloModular.default_config() if modular else {})
			g.set_family_friendly_sprites(lvl == BloodFx.Level.FAMILY_FRIENDLY)
			var sig_windup := Fighter.CHARGE_WINDUP
			var sig_back := Fighter.TELL_SIG_BACK_PX
			match g.signature_kind():
				Fighter.Signature.NET:
					sig_windup = Fighter.NET_WINDUP
					sig_back = 44.0
				Fighter.Signature.CURVED_CUT:
					sig_windup = Fighter.CUT_WINDUP
				Fighter.Signature.SPEAR_THRUST:
					sig_windup = Fighter.THRUST_WINDUP
				Fighter.Signature.SHIELD_BASH:
					sig_windup = Fighter.BASH_WINDUP
					sig_back = 44.0
			var high_w := float(g.attack_timing(Fighter.AttackKind.HIGH)["windup"])
			var low_w := float(g.attack_timing(Fighter.AttackKind.LOW)["windup"])
			var cases := [
				[Fighter.State.ATTACK, Fighter.AttackKind.HIGH, high_w, Fighter.TELL_HIGH_BACK_PX],
				[Fighter.State.ATTACK, Fighter.AttackKind.LOW, low_w, Fighter.TELL_LOW_BACK_PX],
				[Fighter.State.SPECIAL, Fighter.AttackKind.HIGH, sig_windup, sig_back],
			]
			var ok := true
			var held_ok := true
			for c in cases:
				g.state = c[0]
				g._current_attack = c[1]
				for u in [0.22, 0.30, 0.65, 0.85, 0.87]:  ## Job 100: modular lead-in lasts ~3 frames, cocked by ~18%
					g._state_time = float(c[2]) * float(u)
					var held := g.swing_motion_state()
					var xf := g._fighter_motion_transform(held, modular and lvl != BloodFx.Level.FAMILY_FRIENDLY)
					if String(held["phase"]) != "windup" or not is_equal_approx(float(held["offset_x"]), -float(c[3])):
						held_ok = false
					if not is_zero_approx(float(held["offset_y"])) or not is_equal_approx(xf.x.x, 1.0) or not is_equal_approx(xf.y.y, 1.0) \
							or not is_zero_approx(xf.x.y) or not is_zero_approx(xf.y.x) or not is_zero_approx(xf.origin.y):
						held_ok = false
					if not (modular and lvl != BloodFx.Level.FAMILY_FRIENDLY):
						var expected_frame := 31
						if c[0] == Fighter.State.ATTACK:
							expected_frame = 5 if c[1] == Fighter.AttackKind.LOW else 3
						if g.option3_frame_index() != expected_frame:
							held_ok = false
					else:
						var mv := "shield_press"
						if c[0] == Fighter.State.ATTACK:
							mv = "low_thrust" if c[1] == Fighter.AttackKind.LOW else "high_stab"
						var cocked: Array = MurmilloModular.WINDUP_COCKED[mv]
						var idx := MurmilloModular.frame_index_for(g)
						var start := int(MurmilloModular._meta["moves"][mv]["start"])
						# Job 100: the cocked pose is held until ATTACK_EXTEND_START of the
						# wind-up; after that the strike frames lead to full extension.
						# Job 101: modular Murmillo plays smoothly through its clip wind-up frames at the fixed clip playback rate
						var wu_f: int = int(MurmilloModular._meta.get("clip_timings", {}).get(mv, {}).get("windup_frames", 9))
						if idx < start or idx >= start + wu_f:
							held_ok = false
				if modular and lvl != BloodFx.Level.FAMILY_FRIENDLY:
					var early_mv := "shield_press"
					if c[0] == Fighter.State.ATTACK:
						early_mv = "low_thrust" if c[1] == Fighter.AttackKind.LOW else "high_stab"
					var early_start := int(MurmilloModular._meta["moves"][early_mv]["start"])
					var early_wu: int = int(MurmilloModular._meta.get("clip_timings", {}).get(early_mv, {}).get("windup_frames", 9))
					g._state_time = float(c[2]) * 0.05
					var early_idx := MurmilloModular.frame_index_for(g)
					if early_idx < early_start or early_idx >= early_start + early_wu:
						held_ok = false
					g._state_time = float(c[2]) * 0.50
					var mid_idx := MurmilloModular.frame_index_for(g)
					if mid_idx <= early_start or mid_idx >= early_start + early_wu:
						held_ok = false
				g._state_time = float(c[2]) * 0.5
				g._flash = 0.0
				var motion := g.swing_motion_state()
				if String(motion["phase"]) != "windup" or not is_equal_approx(float(motion["offset_x"]), -float(c[3])):
					ok = false
				for key in motion:
					if "glint" in String(key):
						ok = false
				g.captured_sprite_draws.clear()
				g.capture_sprite_draws = true
				g.queue_redraw()
				await process_frame
				await process_frame
				g.capture_sprite_draws = false
				if g.captured_sprite_draws.size() != 1:
					ok = false
			_check(held_ok, "%s %s%s: wind-up poses reach full hold early, stay held and keep feet grounded" % [
				BloodFx.LEVEL_NAMES[lvl], "modular " if modular else "", Fighter.class_name_of(cls)])
			_check(ok, "%s %s%s: HIGH, LOW and signature wind-ups keep draw-back and draw only the fighter" % [
				BloodFx.LEVEL_NAMES[lvl], "modular " if modular else "", Fighter.class_name_of(cls)])
	_check(is_equal_approx(Fighter.TELL_RISE_FRAC, 0.12) and is_equal_approx(Fighter.TELL_HOLD_END_FRAC, 0.88)
			and is_equal_approx(Fighter.TELL_HIGH_BACK_PX, 38.0) and is_equal_approx(Fighter.TELL_LOW_BACK_PX, 18.0)
			and is_equal_approx(Fighter.TELL_SIG_BACK_PX, 44.0),
		"Job 98 follow-up: bigger wind-ups reach full pose at 12% and hold until 88%")
	g.free()
	blood.free()

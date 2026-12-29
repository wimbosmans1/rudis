extends SceneTree
## Job 87 regression test: Visually differentiate High, Low, Thrust & Signature
## attacks, enforce planted boot-to-shadow grounding (zero upward hover), and
## verify calm martial walk cadence (~2.3 Hz).

const FighterScript := preload("res://scripts/fighter.gd")
const ArenaScript := preload("res://scripts/arena.gd")

var _passed := 0
var _failed := 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)


func _make_pair(cls_a: int, cls_b: int) -> Array:
	var a: Fighter = FighterScript.new()
	var b: Fighter = FighterScript.new()
	a.apply_class(cls_a)
	b.apply_class(cls_b)
	a.opponent = b
	b.opponent = a
	a.position = Vector2(300.0, ArenaScript.FLOOR_Y)
	b.position = Vector2(920.0, ArenaScript.FLOOR_Y)
	get_root().add_child(a)
	get_root().add_child(b)
	a.reset(300.0, 1)
	b.reset(920.0, -1)
	return [a, b]


func _run() -> void:
	await process_frame
	_test_low_vs_high_vs_thrust_attacks()
	_test_signature_attack_definitions()
	_test_high_vs_low_guard_posture()
	_test_planted_grounding_and_contact_shadow()
	_test_calm_martial_walk_cadence()
	_test_all_classes_scaeva_and_family_friendly()
	print("Job 87 tests: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_low_vs_high_vs_thrust_attacks() -> void:
	# 1. LOW ATTACK across all 6 classes: deep crouch + low shin/knee smear + sand scuff
	var low_band_y := -999.0
	for cls in Fighter.CLASS_ORDER:
		var pair := _make_pair(cls, Fighter.GladiatorClass.MURMILLO)
		var a: Fighter = pair[0]
		var b: Fighter = pair[1]
		a.try_attack(Fighter.AttackKind.LOW)
		var min_sy := 2.0
		var max_sx := 0.0
		var max_lean := -1.0
		var max_scuff := 0.0
		var saw_low_windup_frame := false
		var saw_low_strike_frame := false
		var saw_low_profile := false
		var band_y := -999.0
		var min_oy := 999.0
		var natural_scale := true
		for _i in 75:
			a._physics_process(1.0 / 60.0)
			var m := a.swing_motion_state()
			min_oy = minf(min_oy, float(m["offset_y"]))
			if a.state == Fighter.State.ATTACK:
				if not is_equal_approx(float(m["scale_x"]), 1.0) or not is_equal_approx(float(m["scale_y"]), 1.0):
					natural_scale = false
			if String(m["phase"]) == "windup" and a.option3_frame_index() == 5:
				saw_low_windup_frame = true
			if String(m["phase"]) == "active":
				if a.option3_frame_index() == 6:
					saw_low_strike_frame = true
				min_sy = minf(min_sy, float(m["scale_y"]))
				max_sx = maxf(max_sx, float(m["scale_x"]))
				max_lean = maxf(max_lean, float(m["lean_rad"]))
				max_scuff = maxf(max_scuff, float(m["sand_scuff_alpha"]))
				band_y = float(m["smear_band_y"])
				var prof := String(m["attack_profile"])
				if prof == "low_sweep" or prof == "low_thrust":
					saw_low_profile = true
		var cname := Fighter.class_name_of(cls)
		_check(saw_low_profile, "%s LOW attack uses low_sweep/low_thrust profile" % cname)
		_check(saw_low_windup_frame and saw_low_strike_frame, "%s LOW attack uses crouching frames 5 -> 6" % cname)
		_check(natural_scale and is_equal_approx(min_sy, 1.0), "%s LOW attack keeps natural sprite height throughout (scale_y=%.2f)" % [cname, min_sy])
		_check(is_equal_approx(max_sx, 1.0), "%s LOW attack keeps natural sprite width (scale_x=%.2f)" % [cname, max_sx])
		_check(is_zero_approx(max_lean), "%s LOW attack follows through with drawn frames and no shear (lean=%.3f)" % [cname, max_lean])
		_check(band_y >= -85.0 and band_y < -40.0, "%s LOW smear sits in lower leg/knee band (y=%.1f)" % [cname, band_y])
		_check(max_scuff >= 0.9, "%s LOW attack kicks up boot sand scuff (%.2f)" % [cname, max_scuff])
		_check(min_oy >= 0.0 and is_equal_approx(a.position.y, ArenaScript.FLOOR_Y), "%s LOW attack stays planted on FLOOR_Y" % cname)
		low_band_y = maxf(low_band_y, band_y)
		a.queue_free()
		b.queue_free()

	# 2. HIGH CLEAVE (Thraex sica high swing): tall upright wind-up + high overhead smear
	var pair_hc := _make_pair(Fighter.GladiatorClass.THRAEX, Fighter.GladiatorClass.MURMILLO)
	var th: Fighter = pair_hc[0]
	var opp_hc: Fighter = pair_hc[1]
	th.try_attack(Fighter.AttackKind.HIGH)
	var max_windup_sy := 0.0
	var min_windup_lean := 1.0
	var high_cleave_band := 0.0
	var saw_high_cleave := false
	for _i in 75:
		th._physics_process(1.0 / 60.0)
		var m := th.swing_motion_state()
		if String(m["phase"]) == "windup":
			max_windup_sy = maxf(max_windup_sy, float(m["scale_y"]))
			min_windup_lean = minf(min_windup_lean, float(m["lean_rad"]))
		if String(m["phase"]) == "active":
			saw_high_cleave = String(m["attack_profile"]) == "high_cleave"
			high_cleave_band = float(m["smear_band_y"])
	_check(saw_high_cleave, "Thraex HIGH attack uses high_cleave profile")
	_check(is_equal_approx(max_windup_sy, 1.0), "HIGH cleave wind-up uses drawn poses at natural scale (scale_y=%.2f)" % max_windup_sy)
	_check(is_zero_approx(min_windup_lean), "HIGH cleave wind-up uses drawn frames and no shear (lean=%.3f)" % min_windup_lean)
	_check(high_cleave_band <= -190.0, "HIGH cleave smear sits in overhead/helmet zone (y=%.1f <= -190)" % high_cleave_band)
	_check(low_band_y - high_cleave_band >= 120.0, "HIGH cleave and LOW smear bands separated by >= 120 px (%.1f px)" % (low_band_y - high_cleave_band))
	th.queue_free()
	opp_hc.queue_free()

	# 3. HIGH THRUST (Hoplomachus / Murmillo): long horizontal forward lunge + mid-torso band
	var pair_ht := _make_pair(Fighter.GladiatorClass.HOPLOMACHUS, Fighter.GladiatorClass.MURMILLO)
	var hop: Fighter = pair_ht[0]
	var opp_ht: Fighter = pair_ht[1]
	hop.try_attack(Fighter.AttackKind.HIGH)
	var max_thrust_ox := 0.0
	var thrust_band := 0.0
	var saw_high_thrust := false
	for _i in 75:
		hop._physics_process(1.0 / 60.0)
		var m := hop.swing_motion_state()
		if String(m["phase"]) == "active":
			saw_high_thrust = String(m["attack_profile"]) == "high_thrust"
			max_thrust_ox = maxf(max_thrust_ox, float(m["offset_x"]))
			thrust_band = float(m["smear_band_y"])
	_check(saw_high_thrust, "Hoplomachus HIGH uses high_thrust profile")
	_check(max_thrust_ox >= 30.0, "HIGH thrust has long horizontal lunge (offset_x=%.1f >= 30)" % max_thrust_ox)
	_check(thrust_band <= -130.0 and thrust_band >= -165.0, "HIGH thrust smear sits at mid-torso (y=%.1f)" % thrust_band)
	_check(thrust_band < low_band_y - 50.0 and thrust_band > high_cleave_band + 35.0,
		"Thrust band (%.1f) sits cleanly between Low (%.1f) and High Cleave (%.1f)" % [thrust_band, low_band_y, high_cleave_band])
	hop.queue_free()
	opp_ht.queue_free()


func _test_signature_attack_definitions() -> void:
	# SHIELD BASH (Provocator): shield-first guard frame 7 + blunt shockwave + sand scuff
	var p1 := _make_pair(Fighter.GladiatorClass.PROVOCATOR, Fighter.GladiatorClass.MURMILLO)
	var prov: Fighter = p1[0]
	prov.try_signature()
	var bash_frame_ok := false
	var bash_profile_ok := false
	var bash_lunge := 0.0
	var bash_smear := 0.0
	for _i in 60:
		prov._physics_process(1.0 / 60.0)
		var m := prov.swing_motion_state()
		if String(m["phase"]) == "active":
			if prov.option3_frame_index() == 7:
				bash_frame_ok = true
			if String(m["attack_profile"]) == "shield_bash":
				bash_profile_ok = true
			bash_lunge = maxf(bash_lunge, float(m["offset_x"]))
			bash_smear = maxf(bash_smear, float(m["smear_alpha"]))
	_check(bash_frame_ok and bash_profile_ok, "Shield Bash uses guard frame 7 & shield_bash shockwave profile")
	_check(bash_lunge >= 22.0 and bash_smear >= 0.9, "Shield Bash drives forward with blunt shockwave (lunge=%.1f, smear=%.2f)" % [bash_lunge, bash_smear])
	p1[0].queue_free()
	p1[1].queue_free()

	# THRAEX HOOK (CURVED_CUT)
	var p2 := _make_pair(Fighter.GladiatorClass.THRAEX, Fighter.GladiatorClass.MURMILLO)
	var thx: Fighter = p2[0]
	thx.try_signature()
	var hook_ok := false
	var hook_frame := false
	for _i in 70:
		thx._physics_process(1.0 / 60.0)
		var m := thx.swing_motion_state()
		if String(m["phase"]) == "active":
			if String(m["attack_profile"]) == "hook" and float(m["smear_band_y"]) <= -165.0:
				hook_ok = true
			if thx.option3_frame_index() == 13:
				hook_frame = true
	_check(hook_ok and hook_frame, "Thraex Hook uses high-inward hook profile & signature frame 13")
	p2[0].queue_free()
	p2[1].queue_free()

	# HOPLOMACHUS SPEAR THRUST
	var p3 := _make_pair(Fighter.GladiatorClass.HOPLOMACHUS, Fighter.GladiatorClass.MURMILLO)
	var hp: Fighter = p3[0]
	hp.try_signature()
	var sp_ok := false
	var sp_lunge := 0.0
	for _i in 75:
		hp._physics_process(1.0 / 60.0)
		var m := hp.swing_motion_state()
		if String(m["phase"]) == "active":
			if String(m["attack_profile"]) == "spear_thrust":
				sp_ok = true
			sp_lunge = maxf(sp_lunge, float(m["offset_x"]))
	_check(sp_ok and sp_lunge >= 32.0, "Hoplomachus Spear Thrust uses spear_thrust profile with extra-long lunge (%.1f)" % sp_lunge)
	p3[0].queue_free()
	p3[1].queue_free()

	# RETIARIUS NET CAST
	var p4 := _make_pair(Fighter.GladiatorClass.RETIARIUS, Fighter.GladiatorClass.SECUTOR)
	var ret: Fighter = p4[0]
	ret.try_signature()
	var net_backswing := false
	var net_cast_ok := false
	for _i in 70:
		ret._physics_process(1.0 / 60.0)
		var m := ret.swing_motion_state()
		if String(m["phase"]) == "windup" and float(m["offset_x"]) <= -12.0 and is_zero_approx(float(m["lean_rad"])):
			net_backswing = true
		if String(m["attack_profile"]) == "net_cast" and float(m["smear_alpha"]) > 0.5:
			net_cast_ok = true
	_check(net_backswing and net_cast_ok, "Retiarius Net Cast has wide back-swing & sweeping rope cast arc")
	p4[0].queue_free()
	p4[1].queue_free()

	# MURMILLO CHARGE
	var p5 := _make_pair(Fighter.GladiatorClass.MURMILLO, Fighter.GladiatorClass.THRAEX)
	var mur: Fighter = p5[0]
	mur.try_signature()
	var ch_ok := false
	var ch_lean := 0.0
	var ch_scuff := 0.0
	for _i in 65:
		mur._physics_process(1.0 / 60.0)
		var m := mur.swing_motion_state()
		if String(m["phase"]) == "active":
			if String(m["attack_profile"]) == "charge" and mur.option3_frame_index() == 9:
				ch_ok = true
			ch_lean = maxf(ch_lean, float(m["lean_rad"]))
			ch_scuff = maxf(ch_scuff, float(m["sand_scuff_alpha"]))
	_check(ch_ok and is_zero_approx(ch_lean) and ch_scuff >= 0.9, "Murmillo Charge uses drawn frames without shear (%.2f) & boot sand kick-up" % ch_lean)
	p5[0].queue_free()
	p5[1].queue_free()


func _test_high_vs_low_guard_posture() -> void:
	var pair := _make_pair(Fighter.GladiatorClass.MURMILLO, Fighter.GladiatorClass.THRAEX)
	var a: Fighter = pair[0]
	a.wants_block = true
	a.block_height = Fighter.AttackKind.HIGH
	for _i in 10:
		a._physics_process(1.0 / 60.0)
	var m_hi := a.swing_motion_state()
	var f_hi := a.option3_frame_index()
	a.block_height = Fighter.AttackKind.LOW
	for _i in 10:
		a._physics_process(1.0 / 60.0)
	var m_lo := a.swing_motion_state()
	var f_lo := a.option3_frame_index()
	_check(f_hi == 7 and f_lo == 8, "High Guard uses frame 7 and Low Guard uses frame 8")
	_check(is_equal_approx(float(m_hi["scale_y"]), 1.0) and is_equal_approx(float(m_lo["scale_y"]), 1.0)
		and is_equal_approx(float(m_hi["scale_x"]), 1.0) and is_equal_approx(float(m_lo["scale_x"]), 1.0),
		"High and Low Guards use their drawn poses without squash or stretch")
	var guard_tex: Texture2D = load(a.option3_sheet_path())
	var guard_img := guard_tex.get_image()
	var hi_bounds := guard_img.get_region(Rect2i(Fighter.option3_frame_rect(7))).get_used_rect()
	var lo_bounds := guard_img.get_region(Rect2i(Fighter.option3_frame_rect(8))).get_used_rect()
	_check(hi_bounds.size.y > lo_bounds.size.y + 10, "High Guard sprite stands taller than the crouched Low Guard sprite")
	_check(float(m_hi["offset_y"]) >= 0.0 and float(m_lo["offset_y"]) >= 0.0, "Both guards stay planted with zero hover")
	pair[0].queue_free()
	pair[1].queue_free()


func _test_planted_grounding_and_contact_shadow() -> void:
	var pair := _make_pair(Fighter.GladiatorClass.MURMILLO, Fighter.GladiatorClass.THRAEX)
	var a: Fighter = pair[0]
	var min_idle_oy := 999.0
	for _i in 90:
		a._physics_process(1.0 / 60.0)
		min_idle_oy = minf(min_idle_oy, float(a.swing_motion_state()["offset_y"]))
	_check(min_idle_oy >= 0.0 and is_equal_approx(a.position.y, ArenaScript.FLOOR_Y),
		"Idle breathing never lifts boots off FLOOR_Y (min offset_y=%.2f)" % min_idle_oy)

	var sh_idle := a.ground_shadow_spec()
	_check(bool(sh_idle["two_layer"]), "Contact shadow is two-layer sunlit Roman arena shadow")
	_check(float(sh_idle["outer_half_w"]) >= 84.0, "Option 3 outer shadow matches full boot span (half_w=%.1f >= 84)" % float(sh_idle["outer_half_w"]))
	_check(float(sh_idle["inner_alpha"]) > float(sh_idle["outer_alpha"]),
		"Inner sole contact occlusion is darker than outer umber shadow (%.2f > %.2f)" % [float(sh_idle["inner_alpha"]), float(sh_idle["outer_alpha"])])
	_check((sh_idle["centre"] as Vector2).y >= 0.0, "Shadow sits around/under sole line so boots press INTO shadow")

	a.try_attack(Fighter.AttackKind.LOW)
	var max_low_hw := 0.0
	for _i in 45:
		a._physics_process(1.0 / 60.0)
		max_low_hw = maxf(max_low_hw, float(a.ground_shadow_spec()["outer_half_w"]))
	_check(max_low_hw > float(sh_idle["outer_half_w"]) + 6.0,
		"Contact shadow widens under crouched LOW attack footprint (%.1f > %.1f)" % [max_low_hw, float(sh_idle["outer_half_w"])])
	pair[0].queue_free()
	pair[1].queue_free()


func _test_calm_martial_walk_cadence() -> void:
	var pair := _make_pair(Fighter.GladiatorClass.MURMILLO, Fighter.GladiatorClass.THRAEX)
	var a: Fighter = pair[0]
	a.move_input = 1.0
	var prev_idx := -1
	var transitions := 0
	var min_walk_oy := 999.0
	var min_walk_sy := 2.0
	for _i in 60:  # 1.0 second of continuous advance
		a._physics_process(1.0 / 60.0)
		var m := a.swing_motion_state()
		min_walk_oy = minf(min_walk_oy, float(m["offset_y"]))
		min_walk_sy = minf(min_walk_sy, float(m["scale_y"]))
		var idx := a.option3_frame_index()
		if prev_idx >= 0 and idx != prev_idx:
			transitions += 1
		prev_idx = idx
	_check(transitions >= 2 and transitions <= 8,
		"Calm martial walk cadence has 2..8 frame transitions/sec (got %d — no rapid 24 Hz flicker)" % transitions)
	_check(min_walk_oy >= 0.0 and is_equal_approx(a.position.y, ArenaScript.FLOOR_Y),
		"Walking never lifts boots off FLOOR_Y (min offset_y=%.2f)" % min_walk_oy)
	_check(is_equal_approx(min_walk_sy, 1.0),
		"Walking keeps natural sprite height without compression (min scale_y=%.3f)" % min_walk_sy)
	pair[0].queue_free()
	pair[1].queue_free()


func _test_all_classes_scaeva_and_family_friendly() -> void:
	for ff in [false, true]:
		for lefty in [false, true]:
			var pair := _make_pair(Fighter.GladiatorClass.THRAEX, Fighter.GladiatorClass.PROVOCATOR)
			var a: Fighter = pair[0]
			a.set_family_friendly_sprites(ff)
			a.is_left_handed = lefty
			a.try_attack(Fighter.AttackKind.LOW)
			var ok := false
			for _i in 45:
				a._physics_process(1.0 / 60.0)
				var m := a.swing_motion_state()
				if String(m["phase"]) == "active" and a.option3_frame_index() == 6 and is_equal_approx(float(m["scale_x"]), 1.0) and is_equal_approx(float(m["scale_y"]), 1.0) and float(m["offset_y"]) >= 0.0:
					ok = true
			_check(ok, "LOW attack sprite & grounding valid for ff=%s scaeva=%s" % [str(ff), str(lefty)])
			pair[0].queue_free()
			pair[1].queue_free()

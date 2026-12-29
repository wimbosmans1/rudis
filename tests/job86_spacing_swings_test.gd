extends SceneTree
## Targeted regression tests for Job 86 (Sprint 12 Polish):
## Option 3 fighter spacing (zero torso/shield overlap) & smooth weapon swings.

const FighterScript = preload("res://scripts/fighter.gd")
const ArenaScript = preload("res://scripts/arena.gd")

var _passed := 0
var _failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: ", msg)
		print("FAIL: ", msg)


func _initialize() -> void:
	_run.call_deferred()


func _make_pair(cls_a: int, cls_b: int) -> Array:
	var a: Fighter = FighterScript.new()
	var b: Fighter = FighterScript.new()
	a.apply_class(cls_a)
	b.apply_class(cls_b)
	a.opponent = b
	b.opponent = a
	a.position = Vector2(400.0, ArenaScript.FLOOR_Y)
	b.position = Vector2(880.0, ArenaScript.FLOOR_Y)
	get_root().add_child(a)
	get_root().add_child(b)
	a.reset(400.0, 1)
	b.reset(880.0, -1)
	return [a, b]


func _step_pair(a: Fighter, b: Fighter, frames: int, dt: float = 1.0 / 60.0) -> void:
	for _i in frames:
		a._physics_process(dt)
		b._physics_process(dt)


func _run() -> void:
	await process_frame
	_test_non_overlapping_separation()
	_test_corner_wall_separation()
	_test_melee_reach_and_polearm_hierarchy()
	_test_smooth_swing_phases_and_smear()
	_test_hitstop_on_clean_hit_and_block()
	_test_family_friendly_and_scaeva_compatibility()
	print("Job 86 tests: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_non_overlapping_separation() -> void:
	_check(Fighter.MIN_GAP >= 170.0, "MIN_GAP widened for Option 3 fighters (>= 170 px): %.1f" % Fighter.MIN_GAP)
	for cls in Fighter.CLASS_ORDER:
		var pair := _make_pair(cls, Fighter.GladiatorClass.MURMILLO)
		var a: Fighter = pair[0]
		var b: Fighter = pair[1]
		a.move_input = 1.0
		b.move_input = -1.0
		_step_pair(a, b, 180)
		var dist := a.distance_to_fighter(b)
		_check(dist >= Fighter.MIN_GAP - 1.5,
			"%s vs Murmillo stops at >= MIN_GAP (got %.1f)" % [Fighter.class_name_of(cls), dist])
		_check(is_equal_approx(a.position.y, ArenaScript.FLOOR_Y) and is_equal_approx(b.position.y, ArenaScript.FLOOR_Y),
			"%s stays grounded on FLOOR_Y = 661" % Fighter.class_name_of(cls))
		a.queue_free()
		b.queue_free()


func _test_corner_wall_separation() -> void:
	var pair := _make_pair(Fighter.GladiatorClass.MURMILLO, Fighter.GladiatorClass.THRAEX)
	var a: Fighter = pair[0]
	var b: Fighter = pair[1]
	a.position.x = a.arena_left
	b.position.x = a.arena_left + 120.0
	a.move_input = -1.0
	b.move_input = -1.0
	_step_pair(a, b, 40)
	var dist := a.distance_to_fighter(b)
	_check(dist >= Fighter.MIN_GAP - 1.0,
		"Corner-pinned fighters still keep >= MIN_GAP (got %.1f)" % dist)
	a.queue_free()
	b.queue_free()


func _test_melee_reach_and_polearm_hierarchy() -> void:
	var reaches := {}
	for cls in Fighter.CLASS_ORDER:
		var pair := _make_pair(cls, Fighter.GladiatorClass.MURMILLO)
		var a: Fighter = pair[0]
		var b: Fighter = pair[1]
		# Stand right at melee engagement distance (MIN_GAP + 6 px)
		a.position.x = 500.0
		b.position.x = 500.0 + Fighter.MIN_GAP + 6.0
		a.facing = 1
		b.facing = -1
		var r_hi := a.attack_reach(Fighter.AttackKind.HIGH)
		var r_lo := a.attack_reach(Fighter.AttackKind.LOW)
		reaches[cls] = r_hi
		_check(r_hi > Fighter.MIN_GAP + 15.0, "%s HIGH reach (%.1f) clears MIN_GAP" % [Fighter.class_name_of(cls), r_hi])
		_check(r_lo > Fighter.MIN_GAP + 15.0, "%s LOW reach (%.1f) clears MIN_GAP" % [Fighter.class_name_of(cls), r_lo])

		# Verify an actual HIGH strike lands reliably at non-overlapping melee range!
		var hp_before := b.health
		_check(a.try_attack(Fighter.AttackKind.HIGH), "%s starts HIGH attack" % Fighter.class_name_of(cls))
		_step_pair(a, b, 60)
		_check(b.health < hp_before, "%s HIGH attack connects at non-overlapping melee distance (hp %.1f -> %.1f)" % [Fighter.class_name_of(cls), hp_before, b.health])

		# Reset and verify LOW strike also connects cleanly
		a.reset(500.0, 1)
		b.reset(500.0 + Fighter.MIN_GAP + 6.0, -1)
		hp_before = b.health
		_check(a.try_attack(Fighter.AttackKind.LOW), "%s starts LOW attack" % Fighter.class_name_of(cls))
		_step_pair(a, b, 60)
		_check(b.health < hp_before, "%s LOW attack connects at non-overlapping melee distance" % Fighter.class_name_of(cls))
		a.queue_free()
		b.queue_free()

	# Polearm reach advantage over short-blade classes
	_check(reaches[Fighter.GladiatorClass.RETIARIUS] > reaches[Fighter.GladiatorClass.MURMILLO],
		"Retiarius trident reach (%.1f) > Murmillo gladius (%.1f)" % [reaches[Fighter.GladiatorClass.RETIARIUS], reaches[Fighter.GladiatorClass.MURMILLO]])
	_check(reaches[Fighter.GladiatorClass.HOPLOMACHUS] > reaches[Fighter.GladiatorClass.RETIARIUS],
		"Hoplomachus hasta reach (%.1f) > Retiarius trident (%.1f)" % [reaches[Fighter.GladiatorClass.HOPLOMACHUS], reaches[Fighter.GladiatorClass.RETIARIUS]])
	_check(reaches[Fighter.GladiatorClass.MURMILLO] > reaches[Fighter.GladiatorClass.THRAEX],
		"Murmillo gladius reach (%.1f) > Thraex sica (%.1f)" % [reaches[Fighter.GladiatorClass.MURMILLO], reaches[Fighter.GladiatorClass.THRAEX]])


func _test_smooth_swing_phases_and_smear() -> void:
	var pair := _make_pair(Fighter.GladiatorClass.THRAEX, Fighter.GladiatorClass.MURMILLO)
	var a: Fighter = pair[0]
	var b: Fighter = pair[1]
	# Far apart so we trace clean swing lifecycle without hitstop interruption
	a.reset(260.0, 1)
	b.reset(900.0, -1)
	_check(a.try_attack(Fighter.AttackKind.HIGH), "Thraex starts swing")

	var saw_windup_coil := false
	var saw_active_lunge_and_smear := false
	var saw_follow_through := false
	var saw_recovery := false
	var max_lunge := 0.0
	var min_coil := 0.0
	var max_lean := 0.0
	var min_lean := 0.0

	for _i in 90:
		a._physics_process(1.0 / 60.0)
		var m := a.swing_motion_state()
		var ph := String(m["phase"])
		var ox := float(m["offset_x"])
		var lr := float(m["lean_rad"])
		var sa := float(m["smear_alpha"])
		max_lunge = maxf(max_lunge, ox)
		min_coil = minf(min_coil, ox)
		max_lean = maxf(max_lean, lr)
		min_lean = minf(min_lean, lr)
		if ph == "windup" and ox < -4.0 and is_zero_approx(lr):
			saw_windup_coil = true
		if ph == "active" and ox > 8.0 and sa >= 0.95:
			saw_active_lunge_and_smear = true
		if ph == "follow_through" and sa > 0.0 and sa < 1.0:
			saw_follow_through = true
		if ph == "recovery" and sa == 0.0:
			saw_recovery = true

	_check(saw_windup_coil, "Swing has smooth wind-up coil-back (min_coil=%.1f, min_lean=%.3f)" % [min_coil, min_lean])
	_check(saw_active_lunge_and_smear, "Swing has forward lunge + full smear in active phase (max_lunge=%.1f, max_lean=%.3f)" % [max_lunge, max_lean])
	_check(saw_follow_through, "Swing has distinct follow-through phase with fading smear")
	_check(saw_recovery, "Swing has smooth recovery phase with zero smear")

	# After returning to IDLE, offset_x, lean_rad, smear_alpha decay cleanly to zero
	_check(a.state == Fighter.State.IDLE, "Fighter returns to IDLE after swing")
	var idle_m := a.swing_motion_state()
	_check(is_zero_approx(float(idle_m["offset_x"])) and is_zero_approx(float(idle_m["lean_rad"])) and is_zero_approx(float(idle_m["smear_alpha"])),
		"Swing lunge, lean, and smear decay cleanly to zero in IDLE")
	a.queue_free()
	b.queue_free()


func _test_hitstop_on_clean_hit_and_block() -> void:
	var pair := _make_pair(Fighter.GladiatorClass.MURMILLO, Fighter.GladiatorClass.THRAEX)
	var a: Fighter = pair[0]
	var b: Fighter = pair[1]
	a.reset(500.0, 1)
	b.reset(500.0 + Fighter.MIN_GAP + 4.0, -1)
	a.try_attack(Fighter.AttackKind.HIGH)
	var saw_hitstop := false
	for _i in 45:
		a._physics_process(1.0 / 60.0)
		b._physics_process(1.0 / 60.0)
		if a.hitstop_remaining() > 0.0 and b.hitstop_remaining() > 0.0:
			saw_hitstop = true
			break
	_check(saw_hitstop, "Clean hit triggers brief hitstop on both attacker and defender")
	# Decay hitstop cleanly back to 0 within 6 frames (~100 ms)
	_step_pair(a, b, 6)
	_check(a.hitstop_remaining() == 0.0 and b.hitstop_remaining() == 0.0, "Hitstop decays cleanly to 0")

	# Shield block also triggers brief hitstop
	a.reset(500.0, 1)
	b.reset(500.0 + Fighter.MIN_GAP + 4.0, -1)
	b.wants_block = true
	b.block_height = Fighter.AttackKind.HIGH
	_step_pair(a, b, 15) # let block age past parry window so it's a solid block
	a.try_attack(Fighter.AttackKind.HIGH)
	var saw_block_hitstop := false
	for _i in 45:
		a._physics_process(1.0 / 60.0)
		b._physics_process(1.0 / 60.0)
		if a.hitstop_remaining() > 0.0 and b.hitstop_remaining() > 0.0:
			saw_block_hitstop = true
			break
	_check(saw_block_hitstop, "Shield block triggers brief hitstop on both fighters")
	a.queue_free()
	b.queue_free()


func _test_family_friendly_and_scaeva_compatibility() -> void:
	for ff in [false, true]:
		for lefty in [false, true]:
			var pair := _make_pair(Fighter.GladiatorClass.HOPLOMACHUS, Fighter.GladiatorClass.MURMILLO)
			var a: Fighter = pair[0]
			var b: Fighter = pair[1]
			a.set_family_friendly_sprites(ff)
			b.set_family_friendly_sprites(ff)
			a.is_left_handed = lefty
			a.reset(500.0, 1)
			b.reset(500.0 + Fighter.MIN_GAP + 10.0, -1)
			a.try_attack(Fighter.AttackKind.HIGH)
			_step_pair(a, b, 24)
			var m := a.swing_motion_state()
			_check(m.has("smear_alpha") and m.has("offset_x"),
				"swing_motion_state valid for ff=%s scaeva=%s" % [str(ff), str(lefty)])
			a.queue_free()
			b.queue_free()

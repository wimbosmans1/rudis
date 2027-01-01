extends SceneTree
## Job 102 targeted test:
## - Free Play "Murmillo: 3D (test)" option defaults to OFF (2D unchanged) and toggles cleanly
## - Murmillo3DView loads assets/3d/murmillo_3d.glb with all 13 required animations
## - Fighter state transitions (idle, advance, retreat, high_stab, low_thrust, shield_press,
##   block_high, block_low, hurt, fall, get_up, victory, appeal) drive the 3D animations cleanly.

var passed := 0
var failed := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", msg)

func _init() -> void:
	# 1. Default config keeps 3D test OFF so 2D fighters are unchanged
	var def_cfg := MurmilloModular.default_config()
	_check(def_cfg.has("render_3d"), "default_config has render_3d key")
	_check(bool(def_cfg.get("render_3d", true)) == false, "render_3d defaults to false")

	# 2. Fighter toggle works cleanly for Murmillo and refuses non-Murmillo classes
	var f := Fighter.new()
	root.add_child(f)
	f.apply_class(Fighter.GladiatorClass.MURMILLO)
	_check(f.use_3d_murmillo == false, "Fighter starts with use_3d_murmillo = false")
	f.set_3d_murmillo(true)
	_check(f.use_3d_murmillo == true, "Fighter toggles use_3d_murmillo = true for Murmillo")
	f.set_3d_murmillo(false)
	_check(f.use_3d_murmillo == false, "Fighter toggles use_3d_murmillo = false cleanly")

	f.apply_class(Fighter.GladiatorClass.THRAEX)
	f.set_3d_murmillo(true)
	_check(f.use_3d_murmillo == false, "Non-Murmillo stays 2D even if set_3d_murmillo(true)")

	# 3. Murmillo3DView loads GLB and has all 13 required animations
	var view := Murmillo3DView.new()
	root.add_child(view)
	view._ensure_loaded()
	_check(view.is_loaded(), "Murmillo3DView loaded res://assets/3d/murmillo_3d.glb")
	_check(view.anim_player != null, "Murmillo3DView has AnimationPlayer")

	var required_anims := [
		"idle", "advance", "retreat", "high_stab", "low_thrust",
		"shield_press", "block_high", "block_low", "hurt",
		"fall", "get_up", "victory", "appeal"
	]
	for aname in required_anims:
		_check(view.anim_player != null and view.anim_player.has_animation(aname), "Animation present: " + aname)

	# 4. State-driven transitions
	f.apply_class(Fighter.GladiatorClass.MURMILLO)
	f.set_3d_murmillo(true)
	f.position = Vector2(1800.0, Arena.FLOOR_Y)
	f.facing = 1

	f.state = Fighter.State.IDLE
	view.sync_from_fighter(f, 1800.0, 0.016)
	_check(view.current_animation_name() == "idle", "IDLE -> idle")

	f.state = Fighter.State.WALK
	f.move_input = 1.0
	view.sync_from_fighter(f, 1800.0, 0.016)
	_check(view.current_animation_name() == "advance", "WALK forward -> advance")

	f.move_input = -1.0
	view.sync_from_fighter(f, 1800.0, 0.016)
	_check(view.current_animation_name() == "retreat", "WALK backward -> retreat")

	f.move_input = 0.0
	f.state = Fighter.State.ATTACK
	f._current_attack = Fighter.AttackKind.HIGH
	view.sync_from_fighter(f, 1800.0, 0.016)
	_check(view.current_animation_name() == "high_stab", "ATTACK HIGH -> high_stab")

	f._current_attack = Fighter.AttackKind.LOW
	view.sync_from_fighter(f, 1800.0, 0.016)
	_check(view.current_animation_name() == "low_thrust", "ATTACK LOW -> low_thrust")

	f.state = Fighter.State.SPECIAL
	view.sync_from_fighter(f, 1800.0, 0.016)
	_check(view.current_animation_name() == "shield_press", "SPECIAL -> shield_press")

	f.state = Fighter.State.BLOCK
	f.block_height = Fighter.AttackKind.HIGH
	view.sync_from_fighter(f, 1800.0, 0.016)
	_check(view.current_animation_name() == "block_high", "BLOCK HIGH -> block_high")

	f.block_height = Fighter.AttackKind.LOW
	view.sync_from_fighter(f, 1800.0, 0.016)
	_check(view.current_animation_name() == "block_low", "BLOCK LOW -> block_low")

	f.state = Fighter.State.HURT
	view.sync_from_fighter(f, 1800.0, 0.016)
	_check(view.current_animation_name() == "hurt", "HURT -> hurt")

	f.state = Fighter.State.DEAD
	view.sync_from_fighter(f, 1800.0, 0.016)
	_check(view.current_animation_name() == "fall", "DEAD -> fall")

	f.appeal_pose = true
	view.sync_from_fighter(f, 1800.0, 0.016)
	_check(view.current_animation_name() == "appeal", "appeal_pose -> appeal")

	f.appeal_pose = false
	f.state = Fighter.State.IDLE
	f._get_up_timer = 0.5
	view.sync_from_fighter(f, 1800.0, 0.016)
	_check(view.current_animation_name() == "get_up", "_get_up_timer -> get_up")

	f._get_up_timer = 0.0
	f.victory_pose = true
	view.sync_from_fighter(f, 1800.0, 0.016)
	_check(view.current_animation_name() == "victory", "victory_pose -> victory")

	view.queue_free()
	f.queue_free()
	print("JOB102 MURMILLO 3D: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

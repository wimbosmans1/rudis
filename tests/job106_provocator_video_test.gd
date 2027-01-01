extends SceneTree
## Job 106: video-to-pixel Provocator wired like the Thraex, Murmillo, Secutor, Retiarius and Hoplomachus.
##   godot --headless --path . --fixed-fps 60 --script res://tests/job106_provocator_video_test.gd

var _passed := 0
var _failed := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)

func _in(idx: int, mv: String) -> bool:
	var r := ProvocatorModular.move_range(mv)
	return idx >= r.x and idx < r.x + r.y

func _initialize() -> void:
	_check(ProvocatorModular.ensure_loaded(), "Provocator atlas + meta load")
	_check(bool(ProvocatorModular._meta.get("finished_colour", false)), "finished-colour atlas")
	var moves := ["idle", "advance", "retreat", "thrust", "low_thrust", "shield_bash", "block_high", "block_low", "hurt", "fall", "appeal"]
	for mv in moves:
		_check(ProvocatorModular.move_range(mv).y > 0, "clip present: " + mv)
	_check(not ProvocatorModular._meta["moves"].has("get_up"), "no get-up clip")
	_check(ProvocatorModular.move_range("idle").y >= 8, "idle is a breathing loop")
	_check(ProvocatorModular.anchor() == MurmilloModular.anchor(), "same anchor as the Murmillo")
	_check(is_equal_approx(ProvocatorModular.resolution_scale(), MurmilloModular.resolution_scale()), "same resolution scale as the Murmillo")
	_check(ProvocatorModular.frame_size() == Vector2(240.0, 216.0), "cell 240x216")

	var settings := root.get_node("Settings")
	settings.persist = false
	var m: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame

	m.menu.show_free_play()
	m.start_round()
	m.player.apply_class(Fighter.GladiatorClass.PROVOCATOR)
	m.opponent.apply_class(Fighter.GladiatorClass.PROVOCATOR)
	m._apply_video_thraex()
	_check(m.player._uses_video_provocator(), "Free Play Provocator uses video route")
	_check(m.opponent._uses_video_provocator(), "opponent Provocator uses video route (mirror match)")
	_check(not m.opponent._uses_video_hoplomachus(), "Provocator does not use Hoplomachus route")

	m.start_career_mode(true)
	await process_frame
	m.player.apply_class(Fighter.GladiatorClass.PROVOCATOR)
	m.opponent.apply_class(Fighter.GladiatorClass.PROVOCATOR)
	m._apply_video_thraex()
	_check(m.player._uses_video_provocator() and m.opponent._uses_video_provocator(), "Career preview Provocator vs Provocator on video route")

	var f: Fighter = m.player
	f.apply_class(Fighter.GladiatorClass.PROVOCATOR)
	f.set_video_provocator(true)
	f.family_friendly_sprites = true
	_check(not f._uses_video_provocator(), "family-friendly keeps old sprites")
	f.family_friendly_sprites = false
	_check(f._uses_video_provocator(), "Provocator back on video route")

	var atlas := ProvocatorModular.get_atlas_texture({"team_color": Color(0.78, 0.16, 0.14), "armor_tier": 1, "weapon_tier": 1}).get_image()
	var bad := 0
	var n := ProvocatorModular.frame_count()
	for i in n:
		var r := ProvocatorModular.frame_rect(i)
		var low := -1
		var top := 999
		for y in int(r.size.y):
			for x in int(r.size.x):
				if atlas.get_pixel(int(r.position.x) + x, int(r.position.y) + y).a > 0.5:
					low = y
					if top == 999:
						top = y
		var stepping := false
		for mv in ["advance", "retreat", "back_step", "net"]:
			if _in(i, mv):
				stepping = true
		if low > 204 or (low < 201 and not stepping) or low < 194:
			bad += 1
			print("ground ", i, " low ", low)
		if top < 2:
			bad += 1
			print("cropped top ", i)
	_check(bad == 0, "all %d Provocator frames grounded and uncropped (bad %d)" % [n, bad])

	var base := ProvocatorModular.get_atlas_texture({"team_color": Color(0.78, 0.16, 0.14), "armor_tier": 1})
	var blue := ProvocatorModular.get_atlas_texture({"team_color": Color(0.18, 0.32, 0.72), "armor_tier": 1})
	var master := ProvocatorModular.get_atlas_texture({"team_color": Color(0.78, 0.16, 0.14), "armor_tier": 3})
	_check(blue != base, "opponent team colour recolours the cloth")
	_check(master != base, "gear tier recolours the bronze")

	# Moves map to their clips.
	f.state = Fighter.State.BLOCK
	f._block_age = 0.2
	f.block_height = Fighter.AttackKind.HIGH
	_check(_in(ProvocatorModular.frame_index_for(f), "block_high"), "block high plays the block-high clip")
	f.block_height = Fighter.AttackKind.LOW
	_check(_in(ProvocatorModular.frame_index_for(f), "block_low"), "block low plays the block-low clip")
	f.block_height = Fighter.AttackKind.HIGH
	f.state = Fighter.State.SPECIAL
	f._state_time = 0.3
	_check(_in(ProvocatorModular.frame_index_for(f), "shield_bash"), "signature plays the shield bash")
	f.state = Fighter.State.ATTACK
	f._current_attack = Fighter.AttackKind.LOW
	f._state_time = 0.1
	_check(_in(ProvocatorModular.frame_index_for(f), "low_thrust"), "low attack plays the low thrust")
	f._current_attack = Fighter.AttackKind.HIGH
	_check(_in(ProvocatorModular.frame_index_for(f), "thrust"), "high attack plays the thrust")
	f.state = Fighter.State.IDLE
	await physics_frame
	_check(_in(ProvocatorModular.frame_index_for(f), "idle"), "idle plays the breathing idle")
	f.state = Fighter.State.DEAD
	f._state_time = 0.0
	_check(_in(ProvocatorModular.frame_index_for(f), "fall"), "death plays the fall")
	f.state = Fighter.State.IDLE
	f.appeal_pose = true
	_check(_in(ProvocatorModular.frame_index_for(f), "appeal"), "appeal plays the kneeling appeal")
	f.appeal_pose = false

	print("job106_provocator_video_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)

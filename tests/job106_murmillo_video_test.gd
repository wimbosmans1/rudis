extends SceneTree
## Job 106: video-to-pixel Murmillo, finished-colour atlas on the existing playback.
##   godot --headless --path . --fixed-fps 60 --script res://tests/job106_murmillo_video_test.gd

var _passed := 0
var _failed := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)

func _initialize() -> void:
	_check(MurmilloModular.ensure_loaded(), "Murmillo atlas + meta load")
	_check(bool(MurmilloModular._meta.get("finished_colour", false)), "loaded atlas is the finished-colour video-to-pixel Murmillo")
	var moves := ["idle", "advance", "retreat", "high_stab", "low_thrust", "block_high", "block_low", "shield_press", "back_step", "hurt", "fall", "appeal"]
	for mv in moves:
		var a := MurmilloModular.move_frame(mv, 0.0)
		var b := MurmilloModular.move_frame(mv, 1.0)
		_check(b >= a, "clip present: " + mv)
	_check(MurmilloModular.move_frame("idle", 0.5) != MurmilloModular.move_frame("idle", 0.0) or MurmilloModular._meta["moves"]["idle"]["count"] >= 8, "idle is a breathing loop")
	_check(int(MurmilloModular._meta["moves"]["idle"]["count"]) >= 8, "idle has a breathing loop")
	_check(MurmilloModular.anchor() == Vector2(120.0, 201.0), "anchor stays (120, 201)")
	_check(is_equal_approx(MurmilloModular.resolution_scale(), 1.5), "resolution scale stays 1.5")
	_check(MurmilloModular.frame_size() == Vector2(240.0, 216.0), "cell stays 240x216")

	var settings := root.get_node("Settings")
	settings.persist = false
	var m: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.menu.show_free_play()
	m.start_round()
	m.player.apply_class(Fighter.GladiatorClass.MURMILLO)
	m.player.set_modular_murmillo(true, MurmilloModular.default_config())
	m.opponent.apply_class(Fighter.GladiatorClass.THRAEX)
	m._apply_video_thraex()
	_check(m.player._uses_modular_clip_timing(), "Free Play Murmillo uses the modular route")
	_check(m.opponent._uses_video_thraex(), "Free Play opponent Thraex stays on the video route")

	m.start_career_mode(true)
	await process_frame
	m.player.apply_class(Fighter.GladiatorClass.MURMILLO)
	m.player.set_modular_murmillo(true, MurmilloModular.default_config())
	_check(m.player._uses_modular_clip_timing(), "Career Murmillo uses the modular route")

	var f: Fighter = m.player
	f.family_friendly_sprites = true
	_check(not f._uses_modular_clip_timing(), "family-friendly keeps old sprites")
	f.family_friendly_sprites = false

	# Grounding: standing soles sit on rows 201..202, never below row 202.
	var cfg := MurmilloModular.default_config()
	var bad := 0
	var moves_d: Dictionary = MurmilloModular._meta["moves"]
	for mv in moves:
		var md: Dictionary = moves_d[mv]
		for i in range(int(md["start"]), int(md["start"]) + int(md["count"])):
			var img := MurmilloModular.get_frame_texture(cfg, i).get_image()
			var low := -1
			var top := 999
			for y in img.get_height():
				for x in img.get_width():
					if img.get_pixel(x, y).a > 0.5:
						low = y
						if top == 999:
							top = y
			if low > 202 or low < 196:
				bad += 1
				print("ground ", mv, " ", i, " low ", low)
			if top < 2:
				bad += 1
				print("cropped top ", mv, " ", i)
	_check(bad == 0, "Murmillo frames grounded and uncropped (bad %d)" % bad)

	var base := MurmilloModular.get_frame_texture(cfg, 0).get_image().get_data()
	var blue_cfg := cfg.duplicate(true)
	blue_cfg["team_color"] = Color(0.18, 0.32, 0.72)
	var blue := MurmilloModular.get_frame_texture(blue_cfg, 0).get_image().get_data()
	_check(blue != base, "opponent team colour recolours the cloth")
	var tier_cfg := cfg.duplicate(true)
	tier_cfg["tier"] = 3
	var master := MurmilloModular.get_frame_texture(tier_cfg, 0).get_image().get_data()
	_check(master != base, "gear tier recolours the bronze")
	var tall_cfg := cfg.duplicate(true)
	tall_cfg["height"] = "tall"
	var tall := MurmilloModular.get_frame_texture(tall_cfg, 0).get_image().get_data()
	_check(tall != base, "height option still changes the drawn sprite")

	print("job106_murmillo_video_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)

extends SceneTree
## Job 106: video-to-pixel Secutor wired like the Thraex and Murmillo.
##   godot --headless --path . --fixed-fps 60 --script res://tests/job106_secutor_video_test.gd

var _passed := 0
var _failed := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)

func _initialize() -> void:
	_check(SecutorModular.ensure_loaded(), "Secutor atlas + meta load")
	_check(bool(SecutorModular._meta.get("finished_colour", false)), "finished-colour atlas")
	var moves := ["idle", "advance", "retreat", "thrust", "low_thrust", "pursuit", "block_high", "block_low", "hurt", "fall", "net_caught", "net_escape", "appeal"]
	for mv in moves:
		_check(SecutorModular.move_range(mv).y > 0, "clip present: " + mv)
	_check(not SecutorModular._meta["moves"].has("get_up"), "no get-up clip")
	_check(SecutorModular.move_range("idle").y >= 8, "idle is a breathing loop")
	_check(SecutorModular.anchor() == MurmilloModular.anchor(), "same anchor as the Murmillo")
	_check(is_equal_approx(SecutorModular.resolution_scale(), MurmilloModular.resolution_scale()), "same resolution scale as the Murmillo")
	_check(SecutorModular.frame_size() == Vector2(240.0, 216.0), "cell 240x216")

	var settings := root.get_node("Settings")
	settings.persist = false
	var m: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame

	m.menu.show_free_play()
	m.start_round()
	m.player.apply_class(Fighter.GladiatorClass.SECUTOR)
	m.opponent.apply_class(Fighter.GladiatorClass.RETIARIUS)
	m._apply_video_thraex()
	_check(m.player._uses_video_secutor(), "Free Play Secutor uses video route")
	_check(not m.opponent._uses_video_secutor(), "Retiarius does not use Secutor route")

	m.start_career_mode(true)
	await process_frame
	m.player.apply_class(Fighter.GladiatorClass.SECUTOR)
	m.opponent.apply_class(Fighter.GladiatorClass.SECUTOR)
	m._apply_video_thraex()
	_check(m.player._uses_video_secutor() and m.opponent._uses_video_secutor(), "Career preview Secutor uses video route")
	m.start_career_bout() if m.career.can_enter_arena() else null
	await process_frame

	var f: Fighter = m.player
	f.apply_class(Fighter.GladiatorClass.SECUTOR)
	f.set_video_secutor(true)
	f.family_friendly_sprites = true
	_check(not f._uses_video_secutor(), "family-friendly keeps old sprites")
	f.family_friendly_sprites = false
	_check(f._uses_video_secutor(), "Secutor back on video route")

	# Grounding: lowest pixel on rows 201..204, never below; nothing cropped at top.
	var atlas := SecutorModular.get_atlas_texture({"team_color": Color(0.78, 0.16, 0.14), "armor_tier": 1, "weapon_tier": 1, "shield_tier": 1}).get_image()
	var bad := 0
	var n := SecutorModular.frame_count()
	for i in n:
		var r := SecutorModular.frame_rect(i)
		var low := -1
		var top := 999
		for y in int(r.size.y):
			for x in int(r.size.x):
				if atlas.get_pixel(int(r.position.x) + x, int(r.position.y) + y).a > 0.5:
					low = y
					if top == 999:
						top = y
		var adv := SecutorModular.move_range("advance")
		var ret := SecutorModular.move_range("retreat")
		var stepping := (i >= adv.x and i < adv.x + adv.y) or (i >= ret.x and i < ret.x + ret.y)
		if low > 204 or (low < 201 and not stepping) or low < 196:
			bad += 1
			print("ground ", i, " low ", low)
		if top < 2:
			bad += 1
			print("cropped top ", i)
	_check(bad == 0, "all %d Secutor frames grounded and uncropped (bad %d)" % [n, bad])

	var base := SecutorModular.get_atlas_texture({"team_color": Color(0.78, 0.16, 0.14), "armor_tier": 1})
	var blue := SecutorModular.get_atlas_texture({"team_color": Color(0.18, 0.32, 0.72), "armor_tier": 1})
	var master := SecutorModular.get_atlas_texture({"team_color": Color(0.78, 0.16, 0.14), "armor_tier": 3})
	_check(blue != base, "opponent team colour recolours the cloth")
	_check(master != base, "gear tier recolours the bronze")

	# Net states: tangled shows net_caught, the break shows net_escape.
	f.state = Fighter.State.IDLE
	f._tangle = 1.0
	f._net_hits_left = 3
	var nc := SecutorModular.move_range("net_caught")
	var seen_caught := false
	for k in 40:
		await physics_frame
		var idx := SecutorModular.frame_index_for(f)
		if idx >= nc.x and idx < nc.x + nc.y:
			seen_caught = true
	_check(seen_caught, "tangled Secutor plays the net-caught clip")
	var last := SecutorModular.frame_index_for(f)
	_check(last >= nc.x + nc.y - 6, "tangled Secutor holds the struggling tail (frame %d)" % last)
	f._net_hits_left = 0
	f._tangle = 0.0
	f._net_break_fx = 0.45
	await physics_frame
	var ne := SecutorModular.move_range("net_escape")
	var e1 := SecutorModular.frame_index_for(f)
	_check(e1 >= ne.x and e1 < ne.x + ne.y, "net break plays the net-escape clip (frame %d)" % e1)
	for k in 40:
		await physics_frame
	var e2 := SecutorModular.frame_index_for(f)
	_check(not (e2 >= ne.x and e2 < ne.x + ne.y) or e2 == ne.x + ne.y - 1, "net escape ends back in guard (frame %d)" % e2)

	print("job106_secutor_video_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)

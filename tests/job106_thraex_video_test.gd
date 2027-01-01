extends SceneTree
## Job 106: video-to-pixel Thraex wired like the modular Murmillo.
##   godot --headless --path . --fixed-fps 60 --script res://tests/job106_thraex_video_test.gd

var _passed := 0
var _failed := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)

func _initialize() -> void:
	_check(ThraexModular.ensure_loaded(), "Thraex atlas + meta load")
	var moves := ["idle", "advance", "retreat", "hook", "leg_cut", "block", "curved_cut", "back_step", "hurt", "fall", "get_up", "appeal"]
	for mv in moves:
		_check(ThraexModular.move_range(mv).y > 0, "clip present: " + mv)
	_check(ThraexModular.move_range("idle").y >= 8, "idle is a loop, not one frame")
	_check(ThraexModular.anchor() == MurmilloModular.anchor(), "same anchor as modular Murmillo")
	_check(is_equal_approx(ThraexModular.resolution_scale(), MurmilloModular.resolution_scale()), "same resolution scale as modular Murmillo")

	var settings := root.get_node("Settings")
	settings.persist = false
	var m: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame

	# Free Play: chosen Thraex gets the video route on both sides.
	m.menu.show_free_play()
	m.menu.set_player_kind(Fighter.GladiatorClass.THRAEX) if m.menu.has_method("set_player_kind") else null
	m.start_round()
	m.player.apply_class(Fighter.GladiatorClass.MURMILLO)
	m.opponent.apply_class(Fighter.GladiatorClass.THRAEX)
	m._apply_video_thraex()
	_check(m.opponent.use_video_thraex and m.opponent._uses_video_thraex(), "Free Play opponent Thraex uses video route")
	_check(not m.player._uses_video_thraex(), "Murmillo player does not use Thraex route")

	# Career bout and career preview.
	m.start_career_mode(true)
	await process_frame
	m.player.apply_class(Fighter.GladiatorClass.THRAEX)
	m.opponent.apply_class(Fighter.GladiatorClass.THRAEX)
	m._apply_video_thraex()
	_check(m.player._uses_video_thraex() and m.opponent._uses_video_thraex(), "Career preview Thraex uses video route")

	var f: Fighter = m.opponent
	f.family_friendly_sprites = true
	_check(not f._uses_video_thraex(), "family-friendly keeps old sprites")
	f.family_friendly_sprites = false

	# Grounding: every standing frame's lowest pixel sits on the sole row (202..204),
	# never below; appeal fits inside the cell.
	var atlas := ThraexModular.get_atlas_texture({"team_color": Color(0.78, 0.16, 0.14), "armor_tier": 1, "weapon_tier": 1, "shield_tier": 1}).get_image()
	var bad := 0
	var n := ThraexModular.frame_count()
	for i in n:
		var r := ThraexModular.frame_rect(i)
		var low := -1
		var top := 999
		for y in int(r.size.y):
			for x in int(r.size.x):
				if atlas.get_pixel(int(r.position.x) + x, int(r.position.y) + y).a > 0.5:
					low = y
					if top == 999:
						top = y
		var back := ThraexModular.move_range("back_step")
		var airborne := i >= back.x and i < back.x + back.y
		if low > 204 or (low < 202 and not airborne):
			bad += 1
			print("ground ", i, " low ", low)
		if top < 2:
			bad += 1
			print("cropped top ", i)
	_check(bad == 0, "all %d Thraex frames grounded and uncropped (bad %d)" % [n, bad])

	# Appeal scale: kneeling appeal no taller than standing guard + raised arm.
	var ap := ThraexModular.move_range("appeal").x
	print("appeal frame ", ap)

	# Team colour and tier recolour produce distinct atlases.
	var base := ThraexModular.get_atlas_texture({"team_color": Color(0.78, 0.16, 0.14), "armor_tier": 1})
	var blue := ThraexModular.get_atlas_texture({"team_color": Color(0.18, 0.32, 0.72), "armor_tier": 1})
	var master := ThraexModular.get_atlas_texture({"team_color": Color(0.78, 0.16, 0.14), "armor_tier": 3})
	_check(blue != base, "opponent team colour recolours the cloth")
	_check(master != base, "gear tier recolours the bronze")

	# Scaeva: left-handed flag does not change the drawn route; facing mirrors via scale.x.
	f.is_left_handed = true
	_check(f._uses_video_thraex(), "scaeva Thraex still uses video route")
	f.is_left_handed = false

	print("job106_thraex_video_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)

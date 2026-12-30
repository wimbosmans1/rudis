extends SceneTree
## Job 99: defeated fighters stay lying or kneeling through the verdict.
##   godot --headless --path . --fixed-fps 60 --script res://tests/job99_defeat_grounded_test.gd

var _passed := 0
var _failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + what)

func _modular(f: Fighter) -> bool:
	return f.use_modular_murmillo and f.gladiator_class == Fighter.GladiatorClass.MURMILLO and not f.family_friendly_sprites

func _frame(f: Fighter) -> int:
	if _modular(f):
		return MurmilloModular.frame_index_for(f)
	return f.option3_frame_index()

func _down(f: Fighter, label: String) -> void:
	_check(f.state == Fighter.State.DEAD and not f.victory_pose, label + ": still defeated, no victory pose")
	var idx := _frame(f)
	var img: Image
	if _modular(f):
		var fall: Dictionary = MurmilloModular._meta["moves"]["fall"]
		var last := int(fall["start"]) + int(fall["count"]) - 1
		_check(idx == last, label + ": modular frame %d is last fall frame %d" % [idx, last])
		img = MurmilloModular.get_frame_texture(f._effective_modular_murmillo_config(), idx).get_image()
	else:
		var expected := 12 if f.family_friendly_sprites or not f.appeal_pose else 19
		_check(idx == expected, label + ": frame %d, expected %d" % [idx, expected])
		var path := f.option3_sheet_path()
		var sheet: Image = (load(path) as Texture2D).get_image()
		if sheet.is_compressed():
			sheet.decompress()
		img = sheet.get_region(Rect2i(Fighter.option3_frame_rect(idx)))
	var used := img.get_used_rect()
	var limit := int(img.get_height() * 0.72)
	_check(used.size.y > 0 and used.size.y <= limit, label + ": sprite is low on the ground (height %d of %d)" % [used.size.y, img.get_height()])

func _run() -> void:
	await process_frame
	var loser := Fighter.new()
	var winner := Fighter.new()
	var vs := VerdictScene.new()
	root.add_child(loser)
	root.add_child(winner)
	root.add_child(vs)
	loser.set_physics_process(false)
	winner.set_physics_process(false)
	vs.set_process(false)

	for level in [BloodFx.Level.FAMILY_FRIENDLY, BloodFx.Level.MEDIUM, BloodFx.Level.FULL]:
		for cls in Fighter.GladiatorClass.values():
			for modular in ([false, true] if cls == Fighter.GladiatorClass.MURMILLO else [false]):
				for kind in ["mitte", "iugula"]:
					loser.reset(400, 1)
					winner.reset(700, -1)
					loser.apply_class(cls)
					loser.set_modular_murmillo(modular, MurmilloModular.default_config() if modular else {})
					loser.set_family_friendly_sprites(level == BloodFx.Level.FAMILY_FRIENDLY)
					var label := "class %d level %d modular %s %s" % [cls, level, modular, kind]
					loser._take_damage(loser.health + 1.0)
					if _modular(loser):
						_check(_frame(loser) == MurmilloModular.move_frame("fall", 0.0), label + ": fall starts")
						loser._state_time = 0.25
						var mid := _frame(loser)
						loser.appeal_pose = true
						_check(_frame(loser) == mid, label + ": appeal does not interrupt the fall")
						loser.appeal_pose = false
					loser._state_time = 1.2
					_down(loser, label + " after fall")
					vs.start(kind, loser, winner, level)
					vs.set_process(false)
					loser.play_get_up()
					_down(loser, label + " appeal")
					vs._process(VerdictScene.T_VERDICT + 0.01)
					_down(loser, label + " verdict")
					_check(winner.victory_pose, label + ": winner celebrates")
					if _modular(loser):
						loser.victory_pose = true
						_check(_frame(loser) == MurmilloModular.move_frame("fall", 1.0), label + ": victory cannot lift the loser")
						loser.victory_pose = false
					else:
						loser.victory_pose = true
						_check(_frame(loser) != 17, label + ": victory cannot lift the loser")
						loser.victory_pose = false
					vs._process(VerdictScene.T_END)
					vs.stop()
					_down(loser, label + " after verdict")
					loser.reset(400, 1)
					if _modular(loser):
						_check(loser.state != Fighter.State.DEAD, label + ": new round revives fighter")
					_check(not loser.is_dead() and _frame(loser) != 12 or (_modular(loser) and not loser.is_dead()), label + ": new round is not defeated")

	vs.free()
	loser.free()
	winner.free()

	# Actual Free Play death -> verdict -> result flow.
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.menu.show_free_play()
	await process_frame
	for level in [BloodFx.Level.FAMILY_FRIENDLY, BloodFx.Level.MEDIUM, BloodFx.Level.FULL]:
		main._apply_violence_level(level, false)
		main.menu.hide_all()
		main.start_round()
		await process_frame
		var p: Fighter = main.player
		p.apply_class(Fighter.GladiatorClass.MURMILLO)
		p.set_modular_murmillo(true, MurmilloModular.default_config())
		p.set_family_friendly_sprites(level == BloodFx.Level.FAMILY_FRIENDLY)
		main.ai_controller.enabled = false
		p._take_damage(p.health + 1.0)
		var verdict: VerdictScene = main.verdict_scene
		for i in 180:
			await physics_frame
			if verdict.is_active():
				break
		await process_frame
		_check(verdict.is_active() and p.appeal_pose, "Free Play level %d starts appeal" % level)
		_down(p, "Free Play level %d appeal" % level)
		for i in 180:
			await physics_frame
			if verdict.verdict_revealed:
				break
		_check(verdict.verdict_revealed, "Free Play level %d reveals verdict" % level)
		verdict.request_skip()
		for i in 120:
			await physics_frame
			if not verdict.is_active():
				break
		await process_frame
		await process_frame
		_check(not verdict.is_active(), "Free Play level %d finishes verdict" % level)
		_down(p, "Free Play level %d result" % level)
	main.free()
	print("JOB99 DEFEAT GROUNDED: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

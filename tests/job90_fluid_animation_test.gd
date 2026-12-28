extends SceneTree
## Job 90: 32-frame fighter sheets and fluid in-between animation sequences.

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

func _run() -> void:
	await process_frame
	_check(Fighter.OPT3_COLS == 8 and Fighter.OPT3_ROWS == 5 and Fighter.OPT3_FRAME_COUNT == 40, "Fighter grid is 8x5 = 40 frames")
	_check(is_equal_approx(Fighter.WALK_CYCLE_HZ, 1.15), "Walk cadence remains 1.15 Hz")
	_check(is_equal_approx(ArenaScript.FLOOR_Y, 661.0), "Arena floor remains 661")
	_test_sheets("res://assets/art/fighters")
	_check(_sheet_count == 60, "All 60 fighter sheets found (got %d)" % _sheet_count)
	for family in [false, true]:
		for lefty in [false, true]:
			for cls in Fighter.CLASS_ORDER:
				_test_fighter(cls, family, lefty)
	print("Job 90 tests: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

var _sheet_count := 0

func _image(path: String) -> Image:
	var tex := load(path) as Texture2D
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img

func _test_sheets(dir: String) -> void:
	var d := DirAccess.open(dir)
	_check(d != null, "Can open " + dir)
	if d == null:
		return
	for subdir in d.get_directories():
		_test_sheets(dir.path_join(subdir))
	for file in d.get_files():
		if not file.ends_with(".png"):
			continue
		_sheet_count += 1
		var path := dir.path_join(file)
		var img := _image(path)
		var ok := img != null and img.get_size() == Vector2i(1024, 640)
		_check(ok, "%s loads as a 1024x640 sheet" % path)
		if not ok:
			continue
		var aligned := true
		var seen := {}
		for idx in 32:
			var r := Fighter.option3_frame_rect(idx)
			if r != Rect2((idx % 8) * 128, int(idx / 8) * 128, 128, 128) or not Rect2(0, 0, 1024, 640).encloses(r):
				aligned = false
			var fr := img.get_region(Rect2i(r))
			var used := fr.get_used_rect()
			if used.size.x == 0 or used.size.y == 0:
				aligned = false
			if idx >= 24:
				if used.end.y != 120 or used.position.x <= 0 or used.end.x >= 128 or used.position.y <= 0:
					aligned = false
				var h := hash(fr.get_data())
				if seen.has(h):
					aligned = false
				seen[h] = true
		_check(aligned, "%s: 32 distinct-grid frames, new frames grounded and uncut" % path)
		if dir.ends_with("/scaeva"):
			var base_path := dir.get_base_dir().path_join("sheets").path_join(file.replace("_scaeva_sheet", "_sheet"))
			var base := _image(base_path)
			var mirrored := base != null
			if mirrored:
				for idx in range(24, 32):
					var r := Rect2i(Fighter.option3_frame_rect(idx))
					var fr := img.get_region(r)
					fr.flip_x()
					var other := base.get_region(r)
					for y in 128:
						for x in 128:
							var p1 := fr.get_pixel(x, y)
							var p2 := other.get_pixel(x, y)
							# Imported textures may fill transparent pixels to fix alpha borders.
							if p1.a != p2.a or (p1.a > 0.0 and p1.to_rgba32() != p2.to_rgba32()):
								mirrored = false
			_check(mirrored, "%s new frames mirror the base sheet" % path)

func _record(a: Fighter, seq: Array, flags: Dictionary) -> void:
	var idx := a.option3_frame_index()
	if idx < 0 or idx >= 40:
		flags["bad"] = true
	if seq.is_empty() or int(seq[seq.size() - 1]) != idx:
		seq.append(idx)
	if not is_equal_approx(a.position.y, ArenaScript.FLOOR_Y):
		flags["bad"] = true
	var m := a.swing_motion_state()
	if float(m["offset_y"]) != 0.0:
		flags["bad"] = true
	if a.state == Fighter.State.ATTACK or a.state == Fighter.State.SPECIAL or a.state == Fighter.State.BLOCK:
		if not is_equal_approx(float(m["scale_x"]), 1.0) or not is_equal_approx(float(m["scale_y"]), 1.0):
			flags["bad"] = true

func _reset(a: Fighter, b: Fighter, lefty: bool) -> void:
	a.wants_block = false
	a.move_input = 0.0
	a.reset(300.0, 1)
	b.reset(1000.0, -1)
	a.position = Vector2(300.0, ArenaScript.FLOOR_Y)
	b.position = Vector2(1000.0, ArenaScript.FLOOR_Y)
	a.is_left_handed = lefty
	a.stamina = a.max_stamina
	a._face_opponent()

func _simulate(a: Fighter, st: int) -> Array:
	var seq: Array = []
	var flags := {"bad": false}
	_record(a, seq, flags)
	for i in 240:
		a._physics_process(1.0 / 120.0)
		if a.state != st:
			break
		_record(a, seq, flags)
	return [seq, not bool(flags["bad"]), a.state != st]

func _test_fighter(cls: int, family: bool, lefty: bool) -> void:
	var a: Fighter = FighterScript.new()
	var b: Fighter = FighterScript.new()
	a.apply_class(cls)
	b.apply_class(Fighter.GladiatorClass.MURMILLO)
	a.opponent = b
	b.opponent = a
	get_root().add_child(a)
	get_root().add_child(b)
	a.set_family_friendly_sprites(family)
	_reset(a, b, lefty)
	var label := "%s family=%s left=%s" % [a.option3_class_slug(), str(family), str(lefty)]

	for direction in [1, -1]:
		_reset(a, b, lefty)
		a.move_input = float(direction)
		var seq: Array = []
		var flags := {"bad": false}
		var walked := true
		for i in 108:
			a._physics_process(1.0 / 120.0)
			if a.state != Fighter.State.WALK:
				walked = false
			_record(a, seq, flags)
		var expected: Array = [1, 24, 22, 25, 1] if direction == 1 else [2, 25, 23, 24, 2]
		var entered := not seq.is_empty() and int(seq[0]) == 35
		if entered:
			seq = seq.slice(1)
		var matches := entered and seq.size() >= 5
		if matches:
			for i in seq.size():
				if int(seq[i]) != int(expected[i % 4]):
					matches = false
		_check(walked and matches and not bool(flags["bad"]), "%s walk direction %d cycles %s (got %s)" % [label, direction, str(expected), str(seq)])

	for kind in [Fighter.AttackKind.HIGH, Fighter.AttackKind.LOW]:
		_reset(a, b, lefty)
		var started := a.try_attack(kind)
		var result := _simulate(a, Fighter.State.ATTACK)
		var expected: Array = [38, 3, 26, 4, 27, 38, 30, 0] if kind == Fighter.AttackKind.HIGH else [38, 5, 28, 6, 29, 38, 30, 0]
		_check(started and bool(result[1]) and bool(result[2]) and result[0] == expected,
			"%s attack %d plays %s (got %s)" % [label, kind, str(expected), str(result)])

	for kind in [Fighter.AttackKind.HIGH, Fighter.AttackKind.LOW]:
		_reset(a, b, lefty)
		a.wants_block = true
		a.block_height = kind
		var seq: Array = []
		var flags := {"bad": false}
		for i in 30:
			a._physics_process(1.0 / 120.0)
			if a.state == Fighter.State.BLOCK:
				_record(a, seq, flags)
		var expected: Array = [30, 7] if kind == Fighter.AttackKind.HIGH else [30, 8]
		_check(seq == expected and not bool(flags["bad"]), "%s guard %d plays %s (got %s)" % [label, kind, str(expected), str(seq)])

	_reset(a, b, lefty)
	var sig_started := a.try_signature()
	var sig_result := _simulate(a, Fighter.State.SPECIAL)
	var sig_expected: Array = [3, 31, 13, 39, 38, 0]
	match a.signature_kind():
		Fighter.Signature.SHIELD_BASH:
			sig_expected = [7, 31, 7, 39, 38, 0]
		Fighter.Signature.CHARGE:
			sig_expected = [7, 31, 9, 39, 38, 0]
	_check(sig_started and bool(sig_result[1]) and bool(sig_result[2]) and sig_result[0] == sig_expected,
		"%s signature plays %s (got %s)" % [label, str(sig_expected), str(sig_result)])

	for dir in [1, -1]:
		b.position.x = a.position.x + float(dir) * 300.0
		a._face_opponent()
		_check(a.facing == dir and signf(a.scale.x) == float(dir) and a.option3_sheet_path().find("/scaeva/") < 0,
			"%s faces opponent in direction %d" % [label, dir])
	_check(is_equal_approx(a.position.y, ArenaScript.FLOOR_Y) and bool(a.ground_shadow_spec()["two_layer"]),
		"%s remains grounded with contact shadow" % label)
	a.free()
	b.free()

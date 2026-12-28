extends SceneTree
## Job 88: redrawn low attack and high/low defense sprites across every fighter sheet.

const FighterScript := preload("res://scripts/fighter.gd")
const ArenaScript := preload("res://scripts/arena.gd")
const SLUGS := ["murmillo", "thraex", "retiarius", "secutor", "hoplomachus", "provocator"]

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
	_test_sheets()
	_test_runtime()
	print("Job 88 tests: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _load_sheet(rel: String) -> Image:
	var tex := load("res://assets/art/fighters/" + rel) as Texture2D
	if tex == null:
		return null
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img

func _frame(img: Image, idx: int, mirrored: bool = false) -> Image:
	var fr := img.get_region(Rect2i((idx % 8) * 128, int(idx / 8) * 128, 128, 128))
	if mirrored:
		fr.flip_x()
	return fr

func _diff(a: Image, b: Image) -> int:
	var n := 0
	for y in 128:
		for x in 128:
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if p.a < 0.5 and q.a < 0.5:
				continue
			if p.to_rgba32() != q.to_rgba32():
				n += 1
	return n

func _weapon_pixels(fr: Image, slug: String, family: bool) -> int:
	var n := 0
	for y in 128:
		for x in 128:
			if slug != "retiarius":
				if y < 55 or y > 100:
					continue
				if not (not family and slug == "hoplomachus") and x >= 50:
					continue
			var p := fr.get_pixel(x, y)
			if p.a < 0.5:
				continue
			var r := int(round(p.r * 255.0))
			var g := int(round(p.g * 255.0))
			var b := int(round(p.b * 255.0))
			var hit := false
			if not family:
				hit = b >= r - 5 and b >= g - 12 and mini(r, mini(g, b)) >= 110
			elif slug == "thraex":
				hit = r > 180 and g > 140 and b < 110
			elif slug == "secutor":
				hit = g > r + 20 and g > b + 10
			else:
				hit = b > r + 25 and b > g + 5
			if hit:
				n += 1
	return n

func _test_sheets() -> void:
	var count := 0
	for slug in SLUGS:
		var entries: Array = [
			["sheets/%s_sheet.png" % slug, false, false],
			["scaeva/%s_scaeva_sheet.png" % slug, false, true],
			["builds/lean/%s_sheet.png" % slug, false, false],
			["builds/athletic/%s_sheet.png" % slug, false, false],
			["builds/heavy/%s_sheet.png" % slug, false, false],
			["heights/short/%s_sheet.png" % slug, false, false],
			["heights/average/%s_sheet.png" % slug, false, false],
			["heights/tall/%s_sheet.png" % slug, false, false],
			["family_friendly/sheets/%s_sheet.png" % slug, true, false],
			["family_friendly/scaeva/%s_scaeva_sheet.png" % slug, true, true],
		]
		for e in entries:
			var rel: String = e[0]
			var family: bool = e[1]
			var mirrored: bool = e[2]
			var img := _load_sheet(rel)
			_check(img != null and img.get_size() == Vector2i(1024, 512), "%s is a 1024x512 sheet" % rel)
			if img == null:
				continue
			count += 1
			var frames := {}
			var grounded := true
			for idx in [0, 5, 6, 7, 8]:
				var fr := _frame(img, idx, mirrored)
				frames[idx] = fr
				if idx != 0 and fr.get_used_rect().end.y != 120:
					grounded = false
			_check(grounded, "%s frames 5-8 stand on ground line 120" % rel)

			var distinct := true
			var ids := [0, 5, 6, 7, 8]
			for i in ids.size():
				for j in range(i + 1, ids.size()):
					if _diff(frames[ids[i]], frames[ids[j]]) < 1000:
						distinct = false
			_check(distinct, "%s idle, low attack and both guards are distinct drawings" % rel)

			var idle: Rect2i = (frames[0] as Image).get_used_rect()
			var strike: Rect2i = (frames[6] as Image).get_used_rect()
			var high: Rect2i = (frames[7] as Image).get_used_rect()
			var low: Rect2i = (frames[8] as Image).get_used_rect()
			_check(strike.size.x > strike.size.y and strike.size.y < idle.size.y,
				"%s low strike is a wide, low lunge" % rel)
			_check(high.size.y > low.size.y + 10 and low.size.y < idle.size.y,
				"%s high guard is taller than the crouched low guard" % rel)

			var weapon := _weapon_pixels(frames[7], slug, family)
			var minimum := 25 if family else 10
			_check(weapon >= minimum, "%s high guard shows its weapon (%d weapon pixels)" % [rel, weapon])

			if mirrored:
				var base_rel := ("family_friendly/sheets/%s_sheet.png" if family else "sheets/%s_sheet.png") % slug
				var base := _load_sheet(base_rel)
				var exact := base != null
				if exact:
					for idx in [5, 6, 7, 8]:
						if _diff(frames[idx], _frame(base, idx)) != 0:
							exact = false
				_check(exact, "%s new frames exactly mirror the right-handed sheet" % rel)
	_check(count == 60, "All 60 fighter sheets checked (got %d)" % count)

func _alpha_diff(a: Image, b: Image) -> int:
	var n := 0
	for y in range(0, 128, 2):
		for x in range(0, 128, 2):
			if (a.get_pixel(x, y).a >= 0.5) != (b.get_pixel(x, y).a >= 0.5):
				n += 1
	return n

func _natural(m: Dictionary) -> bool:
	return is_equal_approx(float(m["scale_x"]), 1.0) and is_equal_approx(float(m["scale_y"]), 1.0)

func _test_runtime() -> void:
	_check(is_equal_approx(ArenaScript.FLOOR_Y, 661.0), "Arena floor remains at 661")
	_check(is_equal_approx(Fighter.WALK_CYCLE_HZ, 1.15), "Calm walk cadence remains 1.15 Hz")
	for family in [false, true]:
		for lefty in [false, true]:
			for cls in Fighter.CLASS_ORDER:
				var a: Fighter = FighterScript.new()
				var b: Fighter = FighterScript.new()
				a.apply_class(cls)
				b.apply_class(Fighter.GladiatorClass.MURMILLO)
				a.opponent = b
				b.opponent = a
				get_root().add_child(a)
				get_root().add_child(b)
				a.reset(300.0, -1 if lefty else 1)
				b.reset(920.0, 1 if lefty else -1)
				a.position = Vector2(300.0, ArenaScript.FLOOR_Y)
				b.position = Vector2(920.0, ArenaScript.FLOOR_Y)
				a.set_family_friendly_sprites(family)
				a.is_left_handed = lefty
				var label := "%s family=%s left=%s" % [a.option3_class_slug(), str(family), str(lefty)]
				var selected := a.option3_sheet_path()
				var selected_img := (load(selected) as Texture2D).get_image()
				if selected_img.is_compressed():
					selected_img.decompress()
				selected_img.convert(Image.FORMAT_RGBA8)
				var reference_rel := ("family_friendly/sheets/%s_sheet.png" if family else "sheets/%s_sheet.png") % [a.option3_class_slug()]
				var reference := _frame(_load_sheet(reference_rel), 0)
				var actual := _frame(selected_img, 0)
				var actual_mirror := _frame(selected_img, 0, true)
				_check(selected.find("/scaeva/") < 0 and _alpha_diff(actual, reference) < _alpha_diff(actual_mirror, reference),
					"%s selects a right-facing sprite sheet" % label)
				for dir in [1, -1]:
					b.position.x = a.position.x + float(dir) * 300.0
					a._face_opponent()
					_check(a.facing == dir and signf(a.scale.x) == float(dir), "%s faces opponent in direction %d" % [label, dir])
				b.position.x = 920.0
				a.reset(300.0, -1 if lefty else 1)

				var data: Dictionary = a.attack_timing(Fighter.AttackKind.LOW)
				var total: float = float(data["windup"]) + float(data["active"]) + float(data["recovery"])
				a.state = Fighter.State.ATTACK
				a._current_attack = Fighter.AttackKind.LOW
				var low_ok := true
				var seen := {}
				var smear := false
				var scuff := false
				for i in 21:
					a._state_time = total * float(i) / 21.0
					var m := a.swing_motion_state()
					seen[a.option3_frame_index()] = true
					if not _natural(m) or absf(float(m["lean_rad"])) > 0.05 or float(m["offset_y"]) != 0.0:
						low_ok = false
					if float(m["smear_alpha"]) > 0.0 and float(m["smear_band_y"]) >= -85.0:
						smear = true
					if float(m["sand_scuff_alpha"]) > 0.0:
						scuff = true
				_check(low_ok and seen.has(5) and seen.has(6), "%s low attack uses frames 5 and 6 at natural scale and subtle lean" % label)
				_check(smear and scuff, "%s low attack retains low weapon smear and sand scuff" % label)

				a.state = Fighter.State.BLOCK
				var guard_ok := true
				for kind in [Fighter.AttackKind.HIGH, Fighter.AttackKind.LOW]:
					a.block_height = kind
					for age in [0.0, 0.02, 0.08, 0.5]:
						a._block_age = age
						var m := a.swing_motion_state()
						var expected := 8 if kind == Fighter.AttackKind.LOW else 7
						if age < Fighter.OPT3_GUARD_BRACE_TIME:
							expected = 30
						if a.option3_frame_index() != expected or not _natural(m) or float(m["offset_y"]) != 0.0:
							guard_ok = false
				_check(guard_ok, "%s high and low guards use frames 7 and 8 at natural scale" % label)
				_check(is_equal_approx(a.position.y, ArenaScript.FLOOR_Y) and bool(a.ground_shadow_spec()["two_layer"]),
					"%s remains grounded with the two-layer contact shadow" % label)
				a.queue_free()
				b.queue_free()

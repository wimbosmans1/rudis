extends SceneTree
## Job 40/42: approved Missio verdict art wired into scripts/verdict_scene.gd.
## Job 42: 64x64 flat-palette pixel-art umpire drawn at 4x, 384x216 pixel-art editor plates.
##   godot --headless --path . --fixed-fps 60 --script res://tests/verdict_art_test.gd

var _main: Node2D
var _passes := 0
var _failures := 0


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


## Unique non-transparent RGB colours and whether every alpha is 0 or 255.
func _pixel_stats(img: Image) -> Dictionary:
	var cols := {}
	var hard := img != null
	if img != null:
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				var a := int(round(c.a * 255.0))
				if a != 0 and a != 255:
					hard = false
				if a > 0:
					cols[c.to_rgba32() >> 8] = true
	return {"colors": cols.size(), "hard_alpha": hard}


func _run() -> void:
	var vs: VerdictScene = _main.verdict_scene
	_check(vs.has_approved_art(), "approved verdict art (mitte, iugula, summa rudis) loads")
	_check(vs.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "verdict scene uses nearest-neighbour filtering")
	for path in [VerdictScene.EDITOR_MITTE_TEX, VerdictScene.EDITOR_IUGULA_TEX, VerdictScene.SUMMA_RUDIS_TEX]:
		var tex := load(path) as Texture2D
		var want := Vector2(64, 64) if path == VerdictScene.SUMMA_RUDIS_TEX else Vector2(384, 216)
		_check(tex != null and tex.get_size() == want, "%s is %dx%d" % [path, int(want.x), int(want.y)])
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null and tex != null:
			img = tex.get_image()
		if img != null and img.is_compressed():
			img.decompress()
		var st := _pixel_stats(img)
		_check(img != null and Vector2(img.get_size()) == want, "%s source image is %dx%d" % [path, int(want.x), int(want.y)])
		if path == VerdictScene.SUMMA_RUDIS_TEX:
			_check(st.hard_alpha, "%s has hard 0/255 alpha" % path)
		_check(st.colors <= 24, "%s is flat-palette: %d unique non-transparent colors (<= 24)" % [path, st.colors])

	# Plate placement inside the 1280x720 viewport, clear of banner, subtitle and sand.
	var frame: Rect2 = VerdictScene.PLATE_RECT.grow(VerdictScene.PLATE_FRAME + 3.0)
	_check(frame.position.x >= 0.0 and frame.end.x <= 1280.0 and frame.position.y >= 0.0 and frame.end.y <= 720.0,
		"pulvinar plate frame stays inside 1280x720 (%s)" % str(frame))
	_check(frame.position.y >= 276.0 + 4.0, "pulvinar plate starts below the verdict subtitle line")
	_check(VerdictScene.PLATE_RECT.end.y < Arena.FLOOR_Y - 60.0, "pulvinar plate stays above the fighters on the sand")
	_check(not VerdictScene.PLATE_RECT.intersects(Rect2(340, 150, 600, 96)), "pulvinar plate does not overlap the verdict banner")

	_main.start_round()
	for i in 10:
		await physics_frame
	var expect := {
		"mitte": VerdictScene.EDITOR_MITTE_TEX,
		"iugula": VerdictScene.EDITOR_IUGULA_TEX,
		"stantes_missi": VerdictScene.EDITOR_MITTE_TEX,
		"draw": VerdictScene.EDITOR_MITTE_TEX,
	}
	for kind in expect.keys():
		if kind == "stantes_missi" or kind == "draw":
			vs.start(kind, null, null, 0)
		else:
			vs.start(kind, _main.player, _main.opponent, 0)
		var plate := vs.editor_plate()
		_check(plate != null and plate.resource_path == expect[kind], "%s shows %s" % [kind, str(expect[kind]).get_file()])
		vs.verdict_revealed = true
		await process_frame
		vs.stop()
	# missus periit is shown as MITTE with a note.
	vs.start("mitte", _main.player, _main.opponent, 0, "Spared in the arena, but he later died of his wounds in the infirmary")
	_check(vs.editor_plate().resource_path == VerdictScene.EDITOR_MITTE_TEX and vs.verdict_banner_text() == "MITTE",
		"missus periit shows the MITTE pulvinar plate")
	vs.stop()
	_check(vs.umpire_texture() != null and vs.umpire_texture().resource_path == VerdictScene.SUMMA_RUDIS_TEX,
		"summa rudis uses the approved sprite")

	# Job 42: 64x64 umpire drawn at 4x (256x256) with nearest-neighbour filtering,
	# standing on the same ground line as the 64x64 fighters.
	_check(VerdictScene.UMPIRE_SCALE == 4.0 and VerdictScene.UMPIRE_SCALE == Fighter.MURMILLO_SCALE,
		"umpire is drawn at 4x, the same scale as the 64x64 fighters")
	var ur: Rect2 = vs.umpire_draw_rect(640.0)
	_check(ur.size == Vector2(256, 256), "umpire drawn size is 256x256 (%s)" % str(ur.size))
	_check(is_equal_approx(ur.position.y + VerdictScene.UMPIRE_GROUND_ROW * VerdictScene.UMPIRE_SCALE, Arena.FLOOR_Y),
		"umpire ground-anchor row sits on the arena floor line (top %.1f, floor %.1f)" % [ur.position.y, Arena.FLOOR_Y])
	_check(VerdictScene.UMPIRE_GROUND_ROW == Fighter.MURMILLO_ANCHOR.y,
		"umpire uses the fighters' ground anchor row (%.0f)" % Fighter.MURMILLO_ANCHOR.y)
	var uimg := Image.load_from_file(ProjectSettings.globalize_path(VerdictScene.SUMMA_RUDIS_TEX))
	if uimg != null:
		var sole := -1
		for y in uimg.get_height():
			for x in uimg.get_width():
				if uimg.get_pixel(x, y).a > 0.0:
					sole = y
		_check(sole == 61, "umpire soles are on source row 61, like the Murmillo (row %d)" % sole)
		var sole_bottom := ur.position.y + float(sole + 1) * VerdictScene.UMPIRE_SCALE
		_check(sole_bottom >= Arena.FLOOR_Y and sole_bottom <= Arena.FLOOR_Y + 8.0,
			"umpire soles stand on the arena ground line (sole bottom %.1f, floor %.1f)" % [sole_bottom, Arena.FLOOR_Y])
	_check(is_equal_approx(ur.get_center().x, 640.0) or absf(ur.position.x + VerdictScene.UMPIRE_CENTER_X * VerdictScene.UMPIRE_SCALE - 640.0) < 0.01,
		"umpire sprite is centred on its standing x")
	_check(vs.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "umpire and editor plates render with nearest-neighbour filtering")

	print("RESULT: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

extends SceneTree
## Job 40: approved Missio verdict art wired into scripts/verdict_scene.gd.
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


func _run() -> void:
	var vs: VerdictScene = _main.verdict_scene
	_check(vs.has_approved_art(), "approved verdict art (mitte, iugula, summa rudis) loads")
	_check(vs.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "verdict scene uses nearest-neighbour filtering")
	for path in [VerdictScene.EDITOR_MITTE_TEX, VerdictScene.EDITOR_IUGULA_TEX, VerdictScene.SUMMA_RUDIS_TEX]:
		var tex := load(path) as Texture2D
		var want := Vector2(192, 192) if path == VerdictScene.SUMMA_RUDIS_TEX else Vector2(384, 216)
		_check(tex != null and tex.get_size() == want, "%s is %dx%d" % [path, int(want.x), int(want.y)])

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

	print("RESULT: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

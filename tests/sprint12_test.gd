extends SceneTree
## Sprint 12 targeted regression tests (Jobs 72 v2, 73, 83, 84).

const ArenaScript = preload("res://scripts/arena.gd")
const FighterScript = preload("res://scripts/fighter.gd")
const VerdictScript = preload("res://scripts/verdict_scene.gd")
const TouchScript = preload("res://scripts/touch_controls.gd")
const TrainOverlayScript = preload("res://scripts/training_minigame_overlay.gd")
const CareerScript = preload("res://scripts/career.gd")

var _passed := 0
var _failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: ", msg)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_test_job72_fighters()
	_test_job73_arena_verdict_positioning()
	await _test_job83_training_animations()
	_test_job84_rudis_freedom()
	print("Sprint 12 tests: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_job72_fighters() -> void:
	var classes := [
		Fighter.GladiatorClass.MURMILLO,
		Fighter.GladiatorClass.THRAEX,
		Fighter.GladiatorClass.RETIARIUS,
		Fighter.GladiatorClass.SECUTOR,
		Fighter.GladiatorClass.HOPLOMACHUS,
		Fighter.GladiatorClass.PROVOCATOR,
	]
	_check(Fighter.OPT3_FRAME_W == 128 and Fighter.OPT3_FRAME_H == 128, "Option 3 frame size is 128x128")
	_check(Fighter.OPT3_COLS == 8 and Fighter.OPT3_ROWS == 4 and Fighter.OPT3_FRAME_COUNT == 32, "Option 3 grid is 8x4 = 32 frames")
	_check(Fighter.OPT3_ANCHOR == Vector2(64.0, 120.0), "Option 3 ground anchor is (64, 120)")

	for cls in classes:
		var f: Fighter = FighterScript.new()
		f.gladiator_class = cls
		# Base sheet
		f.is_left_handed = false
		f.height_cm = 172.0
		f.body_mass_kg = 78.0
		f.strength = f._base_class_strength
		var base_path := f.option3_sheet_path()
		_check(ResourceLoader.exists(base_path), "Base sheet exists: " + base_path)
		var base_tex := load(base_path) as Texture2D
		_check(base_tex != null and base_tex.get_width() == 1024 and base_tex.get_height() == 512, "Base sheet 1024x512: " + base_path)

		# Height variants
		f.height_cm = 160.0
		_check(f.option3_height_variant() == "short", "Short height variant selected")
		_check(ResourceLoader.exists(f.option3_sheet_path()), "Short height sheet exists: " + f.option3_sheet_path())
		f.height_cm = 185.0
		_check(f.option3_height_variant() == "tall", "Tall height variant selected")
		_check(ResourceLoader.exists(f.option3_sheet_path()), "Tall height sheet exists: " + f.option3_sheet_path())
		f.height_cm = 172.0

		# Build variants
		f.strength = f._base_class_strength - 0.12
		_check(f.option3_build_variant() == "lean", "Lean build variant selected")
		_check(ResourceLoader.exists(f.option3_sheet_path()), "Lean build sheet exists: " + f.option3_sheet_path())
		f.strength = f._base_class_strength + 0.14
		_check(f.option3_build_variant() == "heavy", "Heavy build variant selected")
		_check(ResourceLoader.exists(f.option3_sheet_path()), "Heavy build sheet exists: " + f.option3_sheet_path())
		f.strength = f._base_class_strength

		# Scaeva left-handed fighters use the right-facing sheet and turn toward the opponent.
		f.is_left_handed = true
		var sc_path := f.option3_sheet_path()
		_check(sc_path == base_path and ResourceLoader.exists(sc_path), "Scaeva uses the right-facing base sheet: " + sc_path)
		var sc_other: Fighter = FighterScript.new()
		f.opponent = sc_other
		for dir in [1, -1]:
			f.position.x = 1080.0
			sc_other.position.x = 1080.0 + float(dir) * 300.0
			f._face_opponent()
			_check(f.facing == dir and signf(f.scale.x) == float(dir) and f.option3_sheet_path() == base_path,
				"Scaeva faces its opponent when direction is %d" % dir)
		_check(f.is_left_handed and f.has_scaeva_edge_against(sc_other), "Scaeva retains its left-handed combat edge")
		f.opponent = null
		sc_other.free()

		# Fatigue posture frames & victory/appeal frames
		f.state = Fighter.State.IDLE
		f.stamina = 10.0
		f.max_stamina = 100.0
		var fat_idx := f.option3_frame_index()
		_check(fat_idx == 15 or fat_idx == 16, "Low stamina triggers fatigued idle frame (got %d)" % fat_idx)
		f.victory_pose = true
		_check(f.option3_frame_index() == 17, "Victory pose uses frame 17")
		f.victory_pose = false
		f.appeal_pose = true
		_check(f.option3_frame_index() == 19, "Appeal pose uses frame 19")
		f.appeal_pose = false
		var r23 := Fighter.option3_frame_rect(23)
		_check(r23 == Rect2(7 * 128, 2 * 128, 128, 128), "Frame 23 maps to col 7, row 2")
		f.free()


func _test_job73_arena_verdict_positioning() -> void:
	# Verify all 12 552x270 arena parallax layers
	var layer_names := [
		"sky.png", "upper.png", "stands.png", "podium.png",
		"velarium_0.png", "velarium_1.png", "velarium_2.png", "velarium_3.png",
		"crowd_0.png", "crowd_1.png", "crowd_2.png", "crowd_3.png",
	]
	for n: String in layer_names:
		var p := "res://assets/art/arena/" + n
		var tex := load(p) as Texture2D
		_check(tex != null and tex.get_width() == 552 and tex.get_height() == 270, "Arena layer 552x270: " + n)

	# Verify verdict figures
	for vn: String in ["editor_mitte.png", "editor_iugula.png"]:
		var vt := load("res://assets/art/verdict/" + vn) as Texture2D
		_check(vt != null and vt.get_width() == 160 and vt.get_height() == 90, "Verdict plate 160x90: " + vn)
	var ut := load("res://assets/art/verdict/summa_rudis_sprite.png") as Texture2D
	_check(ut != null and ut.get_width() == 128 and ut.get_height() == 128, "Summa rudis 128x128")

	# Verify foreground positioning constants
	_check(is_equal_approx(Arena.ART_SCALE, 720.0 / 270.0), "Arena.ART_SCALE is 720/270 (8/3)")
	_check(Arena.ART_MARGIN == 36.0, "Arena.ART_MARGIN is 36 native px")
	_check(Arena.FLOOR_NATIVE_Y == 248.0, "Arena.FLOOR_NATIVE_Y is 248 (forward sand)")
	_check(Arena.FLOOR_Y == 661.0, "Arena.FLOOR_Y is 661.0 (61px ahead of podium wall y=600, 59px above 720 bottom)")
	_check(Arena.FLOOR_Y > Arena.PODIUM_WALL_Y + 40.0 and Arena.FLOOR_Y < Arena.HEIGHT - 40.0, "Fighter feet sit well ahead of podium wall and clear of bottom edge")

	# Verify umpire soles align on Arena.FLOOR_Y
	var v: VerdictScene = VerdictScript.new()
	root.add_child(v)
	var urect := v.umpire_draw_rect(640.0)
	var soles_y := urect.position.y + VerdictScene.UMPIRE_GROUND_ROW * VerdictScene.UMPIRE_SCALE
	_check(is_equal_approx(soles_y, Arena.FLOOR_Y), "Summa rudis soles align on Arena.FLOOR_Y (got %.2f)" % soles_y)
	_check(v.pulvinar_box_rect() == Rect2(533, 352, 214, 248), "Pulvinar rect matches Option 3 central pulvinar")
	v.queue_free()

	# Verify viewport + touch control clearance at 1280x720 AND 1566x720
	for vp: Vector2 in [Vector2(1280, 720), Vector2(1566, 720)]:
		var px_per_pt := vp.y / 390.0
		var layout := TouchScript.compute_layout(vp, px_per_pt)
		var arena_r: Rect2 = layout["arena"]
		var scale_y := arena_r.size.y / Arena.HEIGHT
		var mapped_floor_y := arena_r.position.y + Arena.FLOOR_Y * scale_y
		var mapped_wall_y := arena_r.position.y + Arena.PODIUM_WALL_Y * scale_y
		_check(mapped_floor_y > mapped_wall_y + 20.0 and mapped_floor_y < arena_r.end.y - 20.0,
			"Mapped FLOOR_Y=%.1f well forward of wall=%.1f and inside arena_rect on %s" % [mapped_floor_y, mapped_wall_y, str(vp)])
		var btns: Dictionary = layout["buttons"]
		var any_overlap := false
		for bname in btns:
			var br: Rect2 = btns[bname]
			if arena_r.intersects(br):
				any_overlap = true
		if str(layout.get("mode", "")) == "side":
			# Job 104: landscape buttons sit in the thumb corners inside the safe area.
			var safe: Vector4 = layout["safe"]
			var safe_rect := Rect2(safe.x * px_per_pt, safe.y * px_per_pt,
				vp.x - (safe.x + safe.z) * px_per_pt, vp.y - (safe.y + safe.w) * px_per_pt)
			var all_inside := true
			for bname in btns:
				all_inside = all_inside and safe_rect.grow(0.5).encloses(btns[bname])
			_check(all_inside, "Touch controls stay inside the safe area on %s" % str(vp))
		else:
			_check(not any_overlap, "Touch controls do not overlap arena_rect on %s" % str(vp))


func _test_job83_training_animations() -> void:
	var expected := {
		"palus": Vector2i(3840, 270),
		"conditioning": Vector2i(3840, 270),
		"sparring": Vector2i(2880, 270),
	}
	var host := Control.new()
	host.size = Vector2(1280, 720)
	root.add_child(host)
	var overlay: TrainingMinigameOverlay = TrainOverlayScript.new()
	host.add_child(overlay)

	for drill_id in expected:
		var sp := TrainingMinigameOverlay.get_animation_strip_path(drill_id)
		var tex := load(sp) as Texture2D
		var exp_sz: Vector2i = expected[drill_id]
		_check(tex != null and tex.get_width() == exp_sz.x and tex.get_height() == exp_sz.y,
			"Training strip %s has size %dx%d" % [drill_id, exp_sz.x, exp_sz.y])
		overlay.start_drill(drill_id, 42)
		var stage := overlay.get_animation_stage()
		_check(stage != null and stage.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,
			"Training stage uses NEAREST filter for " + drill_id)
		_check(overlay.get_animation_frame() == 0, "Starts at frame 0 for " + drill_id)
		overlay._process(0.25)
		_check(overlay.get_animation_frame() >= 1, "Animation advances frames for " + drill_id)
		# Verify Job 78/68 card clamping at 1280x720 and 1566x720
		for vp: Vector2 in [Vector2(1280, 720), Vector2(1566, 720)]:
			host.size = vp
			overlay._clamp_card_to_viewport()
			await process_frame
			var card := overlay.get_card()
			_check(card.size.x <= vp.x and card.size.y <= vp.y, "Training card fits inside %s for %s (got %s)" % [str(vp), drill_id, str(card.size)])
			_check(overlay.get_cancel_button().custom_minimum_size.y >= 96.0, "Cancel button keeps >=96px touch height")
	host.queue_free()


func _test_job84_rudis_freedom() -> void:
	_check(CareerState.MAX_SLAVE_BOUTS == 12, "MAX_SLAVE_BOUTS is 12 (ASSUMED)")
	_check(CareerState.MIN_BOUTS_FOR_CROWD_RUDIS == 4, "MIN_BOUTS_FOR_CROWD_RUDIS is 4 (ASSUMED)")

	# 1. Crowd Popularity / Editor Grant path
	var c1: CareerState = CareerScript.new()
	c1.legacy_path = "user://test_s12_leg1.cfg"
	c1.start_new(Fighter.GladiatorClass.MURMILLO, CareerState.Role.SLAVE)
	c1.bout_number = 3
	c1.fame = 80
	_check(c1.crowd_rudis_chance(true, false) == 0.0, "No crowd rudis grant before bout threshold")
	c1.bout_number = 5
	c1.fame = 20
	_check(c1.crowd_rudis_chance(true, false) == 0.0, "No crowd rudis grant below fame threshold")
	c1.fame = 70
	c1.slave_win_streak = 4
	var ch_local := c1.crowd_rudis_chance(true, false)
	_check(ch_local > 0.25 and ch_local <= CareerState.CROWD_RUDIS_MAX_CHANCE, "Crowd rudis chance scales properly (%.2f)" % ch_local)
	c1.current_arena_id = "colosseum"
	var ch_imp := c1.crowd_rudis_chance(true, false)
	_check(ch_imp > ch_local, "Colosseum imperial prestige boosts crowd rudis chance (%.2f > %.2f)" % [ch_imp, ch_local])
	c1.forced_crowd_rudis_roll = 0.01
	var win_res := c1.record_bout_result(true, 95.0)
	_check(str(win_res.get("outcome", "")) == "freed" and str(win_res.get("rudis_path", "")) == "crowd_grant",
		"Decisive high-fame win triggers crowd_grant rudis")

	# 1b. Epic stans missus draw can also trigger crowd grant
	var c1b: CareerState = CareerScript.new()
	c1b.legacy_path = "user://test_s12_leg1b.cfg"
	c1b.start_new(Fighter.GladiatorClass.THRAEX, CareerState.Role.SLAVE)
	c1b.bout_number = 5
	c1b.fame = 65
	c1b.forced_crowd_rudis_roll = 0.01
	var draw_res := c1b.record_draw(true)
	_check(str(draw_res.get("outcome", "")) == "freed" and str(draw_res.get("rudis_path", "")) == "crowd_grant",
		"Epic stans missus draw triggers crowd_grant rudis")

	# 2. Peculium Buyout path
	var c2: CareerState = CareerScript.new()
	c2.legacy_path = "user://test_s12_leg2.cfg"
	c2.start_new(Fighter.GladiatorClass.RETIARIUS, CareerState.Role.SLAVE)
	var cost := c2.peculium_buyout_cost()
	_check(cost >= CareerState.PECULIUM_BUYOUT_BASE_COST and cost <= CareerState.PECULIUM_BUYOUT_MAX_COST,
		"Peculium buyout cost in expected range (%dd)" % cost)
	c2.denarii = cost - 10
	_check(not c2.can_buy_freedom(), "Cannot buy freedom when short of peculium")
	var fail_buy := c2.buy_freedom_with_peculium()
	_check(not bool(fail_buy.get("ok", true)), "Buyout fails cleanly when short of denarii")
	c2.denarii = cost + 25
	_check(c2.can_buy_freedom(), "Can buy freedom when peculium >= cost")
	var ok_buy := c2.buy_freedom_with_peculium()
	_check(bool(ok_buy.get("ok", false)) and str(ok_buy.get("outcome", "")) == "freed" and str(ok_buy.get("rudis_path", "")) == "peculium_buyout",
		"Peculium buyout succeeds with rudis_path=peculium_buyout")
	_check(c2.denarii == 25, "Peculium buyout deducts exact cost (left=%d)" % c2.denarii)

	# 3. Veteran 12-bout cap path
	var c3: CareerState = CareerScript.new()
	c3.legacy_path = "user://test_s12_leg3.cfg"
	c3.start_new(Fighter.GladiatorClass.SECUTOR, CareerState.Role.SLAVE)
	c3.bout_number = 6
	c3.fame = 20
	c3.forced_crowd_rudis_roll = 0.99
	var mid_res := c3.record_bout_result(true, 80.0)
	_check(str(mid_res.get("outcome", "")) == "win" and c3.bout_number == 7, "Bout 6 no longer ends Slave career (advances to 7)")
	c3.bout_number = 12
	var vet_res := c3.record_bout_result(true, 75.0)
	_check(str(vet_res.get("outcome", "")) == "freed" and str(vet_res.get("rudis_path", "")) == "veteran_cap",
		"Surviving 12th bout earns veteran_cap rudis")

	# 4. Backward-compatible save/load
	var c4: CareerState = CareerScript.new()
	c4.legacy_path = "user://test_s12_leg4.cfg"
	c4.start_new(Fighter.GladiatorClass.PROVOCATOR, CareerState.Role.SLAVE)
	c4.bout_number = 8
	c4.slave_win_streak = 3
	var spath := "user://test_s12_save.cfg"
	_check(c4.save_to_disk(spath), "Save career at bout 8 succeeds")
	var c4_loaded: CareerState = CareerScript.new()
	c4_loaded.legacy_path = "user://test_s12_leg4.cfg"
	_check(c4_loaded.load_from_disk(spath), "Load career succeeds")
	_check(c4_loaded.bout_number == 8 and c4_loaded.slave_win_streak == 3, "bout_number=8 & slave_win_streak=3 restored")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(spath))

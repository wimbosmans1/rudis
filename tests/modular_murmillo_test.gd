extends SceneTree

var _passed := 0
var _failed := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)

func _initialize() -> void:
	# 1. Asset load & metadata check
	_check(MurmilloModular.ensure_loaded(), "MurmilloModular loads atlas + metadata")
	var t0 := Time.get_ticks_msec()
	var cfg_a := MurmilloModular.default_config()
	var tex_a := MurmilloModular.get_texture(cfg_a)
	var dt_ms := Time.get_ticks_msec() - t0
	print("First modular composite time: %d ms" % dt_ms)
	_check(tex_a != null, "Default modular texture composited")
	_check(MurmilloModular.get_texture(cfg_a) == tex_a, "Second call returns cached texture")

	# 2. Variant compositing (Chieti + Mainz + Tall + Heavy + Masterwork + Opponent Blue + Plume Off)
	var cfg_b := {
		"height": "tall", "weight": "heavy", "helmet": "chieti", "weapon": "mainz",
		"tier": 3, "plume": false, "team_color": Color(0.18, 0.42, 0.72),
	}
	var tex_b := MurmilloModular.get_texture(cfg_b)
	_check(tex_b != null and tex_b != tex_a, "Distinct variant produces distinct cached texture")
	var img_a := tex_a.get_image()
	var img_b := tex_b.get_image()
	_check(img_a.get_data() != img_b.get_data(), "Variant pixel data differs from default")

	# 3. All 14 moves exist in metadata
	var expected_moves := [
		"idle", "advance", "retreat", "high_stab", "low_thrust",
		"block_high", "block_low", "shield_press", "back_step",
		"hurt", "fall", "get_up", "victory", "appeal"
	]
	for mv in expected_moves:
		var idx0 := MurmilloModular.move_frame(mv, 0.0)
		var idx1 := MurmilloModular.move_frame(mv, 1.0)
		_check(idx1 > idx0, "Move %s has >1 frame (%d..%d)" % [mv, idx0, idx1])

	# 4. Full Main scene Free Play integration & >=96x96 touch targets
	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var main := main_scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var menu: Node = main.menu
	var player: Fighter = main.player
	menu.show_free_play()
	await process_frame

	_check(player.use_modular_murmillo, "Player Murmillo uses modular rig in Free Play")
	var btns: Dictionary = menu.get_murmillo_option_buttons()
	_check(btns.size() >= 6, "Free Play shows at least 6 Murmillo option buttons")
	for k in btns.keys():
		var b: Button = btns[k]
		_check(b.custom_minimum_size.x >= 96.0 and b.custom_minimum_size.y >= 96.0, "Button %s >= 96x96 (%s)" % [k, str(b.custom_minimum_size)])

	# Cycle options and verify player stats/config update
	btns["height"].emit_signal("pressed")
	btns["weight"].emit_signal("pressed")
	btns["weapon"].emit_signal("pressed")
	btns["helmet"].emit_signal("pressed")
	btns["tier"].emit_signal("pressed")
	btns["plume"].emit_signal("pressed")
	await process_frame

	var cur: Dictionary = menu.get_murmillo_options()
	_check(cur["height"] == "tall", "Height cycled to tall")
	_check(cur["weight"] == "heavy", "Weight cycled to heavy")
	_check(cur["weapon"] == "mainz", "Weapon cycled to mainz")
	_check(cur["helmet"] == "chieti", "Helmet cycled to chieti")
	_check(cur["tier"] == 2, "Tier cycled to Fine Forged (2)")
	_check(cur["plume"] == false, "Plume toggled off")
	_check(player.height_cm > 180.0, "Player height_cm updated for tall")
	_check(player.body_mass_kg > 90.0, "Player body_mass_kg updated for heavy")

	# Family-Friendly mode stays on Family-Friendly sprites
	player.set_family_friendly_sprites(true)
	_check(player.family_friendly_sprites, "Family-Friendly toggle still works")

	print("MODULAR_MURMILLO_TEST: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

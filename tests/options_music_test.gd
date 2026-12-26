extends SceneTree
## Job 27: Options screen (Music, Sound Effects, Violence / Gore) and the
## original Roman theme music.
##   godot --headless --path . --fixed-fps 60 --script res://tests/options_music_test.gd

const SETTINGS := "user://settings.cfg"

var _passes := 0
var _failures := 0


func _initialize() -> void:
	_delete_settings()
	_run.call_deferred()


func _delete_settings() -> void:
	if FileAccess.file_exists(SETTINGS):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _spawn() -> Node2D:
	var main: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _wait(3)
	return main


func _fits(node: Control, label: String) -> void:
	var bounds := Rect2()
	var first := true
	for c in node.find_children("*", "Control", true, false):
		var ctl: Control = c
		if not ctl.is_visible_in_tree() or ctl is ColorRect:
			continue
		if not (ctl is Button or ctl is Label or ctl is TextureRect or ctl is PanelContainer):
			continue
		var cr := ctl.get_global_rect()
		if cr.size.x <= 0.0 or cr.size.y <= 0.0:
			continue
		bounds = cr if first else bounds.merge(cr)
		first = false
	var ok := bounds.size.x <= 1280.0 and bounds.size.y <= 720.0 \
		and bounds.position.x >= -1.0 and bounds.position.y >= -1.0 \
		and bounds.end.x <= 1281.0 and bounds.end.y <= 721.0
	_check(ok, "%s fits within 1280 x 720 (rect %.0f,%.0f-%.0f,%.0f)" % [
		label, bounds.position.x, bounds.position.y, bounds.end.x, bounds.end.y])


func _buttons(node: Control) -> Array:
	var out: Array = []
	for b in node.find_children("*", "Button", true, false):
		out.append(b)
	return out


func _read_cfg() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	return cfg


func _run() -> void:
	var settings: Node = root.get_node_or_null("Settings")
	_check(settings != null, "Settings autoload exists")

	# ------------------------------------------------------------------
	# 1. Defaults
	# ------------------------------------------------------------------
	_check(settings.music_enabled == true, "default: music on")
	_check(settings.sfx_enabled == true, "default: sound effects on")
	_check(settings.violence_level == BloodFx.Level.FAMILY_FRIENDLY, "default: violence Family-Friendly")
	var main := await _spawn()
	var menu = main.menu
	var music: Node = main.get_node_or_null("Music")
	var sfx: Node = main.sfx
	_check(music != null, "the game has a Music node")
	_check(music.is_playing(), "Roman theme music plays by default")
	var stream: AudioStream = music.get_player().stream
	_check(stream is AudioStreamOggVorbis and (stream as AudioStreamOggVorbis).loop, "music stream is a looping Ogg Vorbis")
	_check(stream.get_length() >= 45.0 and stream.get_length() <= 60.0, "music is 45-60 s long (%.1f s)" % stream.get_length())
	_check(sfx.sfx_enabled == true, "sound effects on by default")

	# ------------------------------------------------------------------
	# 2. Main Menu -> Options -> Back, layout
	# ------------------------------------------------------------------
	_check(menu.is_title_visible(), "Main Menu showing at start")
	var ob: Button = menu.get_options_button()
	_check(ob != null and ob.text == "Options" and ob.is_visible_in_tree(), "Main Menu has an Options button")
	_check(ob.icon != null and ob.icon.resource_path.ends_with("icon_options.png"), "Options button has the pixel-art icon")
	var obr := ob.get_global_rect()
	_check(obr.size.y >= 64.0 and obr.size.x >= 96.0, "Options button is touch-sized (%.0f x %.0f)" % [obr.size.x, obr.size.y])
	var primary_ok := true
	for b in [menu.get_free_play_button(), menu.get_career_button(), menu.get_load_career_button()]:
		if (b as Button).get_global_rect().size.y < obr.size.y:
			primary_ok = false
	_check(primary_ok, "Free Play, Start New Career and Load Career stay at least as large as Options")
	_fits(menu.get_main_menu_screen(), "Main Menu with Options")
	ob.pressed.emit()
	await _wait(3)
	_check(menu.is_options_visible() and not menu.is_title_visible(), "Options opens from the Main Menu")
	_check(menu.get_page() == menu.Page.OPTIONS, "page is OPTIONS")
	var opts: Control = menu.get_options_screen()
	_fits(opts, "Options screen")
	var obtns := _buttons(opts)
	_check(obtns.size() == 8, "Options has Music On/Off, Sound Effects On/Off, 3 Violence levels, Back (%d)" % obtns.size())
	var inside := true
	var touch := true
	var rects: Array[Rect2] = []
	for b in obtns:
		var r: Rect2 = (b as Button).get_global_rect()
		rects.append(r)
		if r.position.x < -1 or r.position.y < -1 or r.end.x > 1281 or r.end.y > 721:
			inside = false
		if r.size.y < 60.0 or r.size.x < 96.0:
			touch = false
	_check(inside, "Options: every button is inside 1280 x 720")
	_check(touch, "Options: buttons are touch-sized")
	var overlap := false
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if rects[i].grow(-1).intersects(rects[j].grow(-1)):
				overlap = true
	_check(not overlap, "Options: buttons do not overlap")
	var framed := false
	for p in opts.find_children("*", "PanelContainer", true, false):
		var sb: StyleBox = (p as PanelContainer).get_theme_stylebox("panel")
		if sb is StyleBoxTexture:
			framed = true
	_check(framed, "Options uses the Roman 9-slice panel frame")
	var labels: Array[String] = []
	for l in opts.find_children("*", "Label", true, false):
		labels.append((l as Label).text)
	_check(labels.has("Music") and labels.has("Sound Effects") and labels.has("Violence / Gore"),
		"Options shows Music, Sound Effects and Violence / Gore")
	menu.get_options_back_button().pressed.emit()
	await _wait(2)
	_check(menu.is_title_visible() and not menu.is_options_visible(), "Back returns to the Main Menu")

	# ------------------------------------------------------------------
	# 3. Music On/Off
	# ------------------------------------------------------------------
	menu.show_options()
	await _wait(2)
	_check(music.target_db() == music.MENU_DB and not music.ducked, "music at full menu level outside a fight")
	menu.get_music_button(false).pressed.emit()
	await _wait(2)
	_check(not settings.music_enabled and not music.music_enabled, "Music Off switches music off")
	_check(not music.is_playing(), "Music Off stops the player immediately")
	_check(_read_cfg().get_value("rudis", "music_enabled", true) == false, "Music Off is saved to user://settings.cfg")
	_check(menu.get_music_button(false).modulate.r > menu.get_music_button(true).modulate.r, "Music Off button is highlighted")
	menu.get_music_button(true).pressed.emit()
	await _wait(2)
	_check(settings.music_enabled and music.is_playing(), "Music On starts the player again")
	_check(_read_cfg().get_value("rudis", "music_enabled", false) == true, "Music On is saved to user://settings.cfg")

	# Ducking during arena combat.
	menu.show_title()
	main.start_round()
	await _wait(60)
	_check(main.round_active and music.ducked, "music ducks while a fight is running")
	_check(music.is_playing(), "music keeps playing during the fight")
	_check(absf(music.current_db() - (music.MENU_DB - music.DUCK_DB)) < 0.5, "fight volume is ~5 dB lower (%.1f dB)" % music.current_db())
	_check(music.DUCK_DB >= 4.0 and music.DUCK_DB <= 6.0, "duck amount is 4-6 dB")
	main.round_active = false
	sfx.set_fight_active(false)
	menu.show_title()
	await _wait(60)
	_check(not music.ducked and absf(music.current_db() - music.MENU_DB) < 0.5, "music returns to menu level after the fight (%.1f dB)" % music.current_db())

	# ------------------------------------------------------------------
	# 4. Sound Effects On/Off
	# ------------------------------------------------------------------
	menu.show_options()
	await _wait(2)
	menu.get_sfx_button(false).pressed.emit()
	await _wait(2)
	_check(not settings.sfx_enabled and not sfx.sfx_enabled, "Sound Effects Off switches sfx.sfx_enabled off")
	_check(_read_cfg().get_value("rudis", "sfx_enabled", true) == false, "Sound Effects Off is saved")
	_check(music.is_playing(), "Sound Effects Off leaves the music playing")
	var before: int = sfx.played.size() + sfx.crowd_played.size() + sfx.grunts_played.size()
	sfx.play("swing")
	sfx.play("hit")
	sfx.play_crowd("hit")
	sfx.play_effort_grunt(main.player)
	sfx.play_pain_grunt(main.opponent, false)
	var after: int = sfx.played.size() + sfx.crowd_played.size() + sfx.grunts_played.size()
	_check(after == before, "with Sound Effects Off no swing, hit, crowd or grunt sound plays")
	main.start_round()
	await _wait(40)
	_check(not sfx.ambient_playing(), "crowd_ambient stays silent with Sound Effects Off")
	menu.get_sfx_button(true)  # exists
	main.round_active = false
	sfx.set_fight_active(false)
	menu.show_options()
	await _wait(2)
	menu.get_sfx_button(true).pressed.emit()
	await _wait(2)
	_check(settings.sfx_enabled and sfx.sfx_enabled, "Sound Effects On switches effects back on")
	before = sfx.played.size()
	sfx.play("swing")
	_check(sfx.played.size() == before + 1, "sounds play again after Sound Effects On")
	main.start_round()
	await _wait(40)
	_check(sfx.ambient_playing(), "crowd_ambient plays during a fight with Sound Effects On")
	menu.get_sfx_button(false).pressed.emit()
	await _wait(2)
	_check(not sfx.ambient_playing(), "turning Sound Effects Off stops crowd_ambient immediately")
	menu.get_sfx_button(true).pressed.emit()
	main.round_active = false
	sfx.set_fight_active(false)
	menu.show_title()
	await _wait(2)

	# ------------------------------------------------------------------
	# 5. Violence / Gore in Options
	# ------------------------------------------------------------------
	menu.show_options()
	await _wait(2)
	var L := BloodFx.Level
	menu.get_violence_button(L.REALISTIC).pressed.emit()
	_check(main.blood_fx.level == L.REALISTIC and settings.violence_level == L.REALISTIC, "Options Realistic sets BloodFx and Settings to Realistic")
	_check(int(_read_cfg().get_value("rudis", "violence", -1)) == L.REALISTIC, "Realistic is saved to user://settings.cfg")
	menu.get_violence_button(L.LIGHT).pressed.emit()
	_check(main.blood_fx.level == L.LIGHT and menu.get_violence_level() == L.LIGHT, "Options Light sets Light")
	menu.get_violence_button(L.FAMILY_FRIENDLY).pressed.emit()
	_check(main.blood_fx.level == L.FAMILY_FRIENDLY, "Options Family-Friendly sets Family-Friendly")
	menu.get_violence_button(L.LIGHT).pressed.emit()

	# Music off + sfx off + Light, then reload ("restart").
	menu.get_music_button(false).pressed.emit()
	menu.get_sfx_button(false).pressed.emit()
	await _wait(2)
	main.queue_free()
	await _wait(2)
	settings.load_settings()
	_check(settings.music_enabled == false and settings.sfx_enabled == false and settings.violence_level == L.LIGHT,
		"saved settings reload from user://settings.cfg (music off, sfx off, Light)")
	var main2 := await _spawn()
	var music2: Node = main2.get_node("Music")
	_check(not music2.is_playing() and not music2.music_enabled, "after reload the music stays off")
	_check(not main2.sfx.sfx_enabled, "after reload sound effects stay off")
	_check(main2.blood_fx.level == L.LIGHT, "after reload violence stays Light")
	_check(not main2.menu.get_music_choice() and not main2.menu.get_sfx_choice(), "Options shows the saved Off choices")
	main2.menu.show_options()
	await _wait(2)
	main2.menu.get_music_button(true).pressed.emit()
	await _wait(2)
	_check(music2.is_playing(), "Music can be turned back on after reload")

	# Other keys survive: saving music keeps the violence key.
	_check(int(_read_cfg().get_value("rudis", "violence", -1)) == L.LIGHT, "saving music/sfx keeps the saved violence level")

	# Invalid values fall back to defaults.
	var cfg := ConfigFile.new()
	cfg.set_value("rudis", "music_enabled", "yes")
	cfg.set_value("rudis", "sfx_enabled", 3)
	cfg.set_value("rudis", "violence", 42)
	cfg.save(SETTINGS)
	settings.load_settings()
	_check(settings.music_enabled and settings.sfx_enabled and settings.violence_level == L.FAMILY_FRIENDLY,
		"invalid saved values fall back to the defaults")

	main2.queue_free()
	_delete_settings()
	settings.load_settings()
	print("options_music_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)

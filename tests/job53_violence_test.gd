extends SceneTree
## Targeted test suite for Job 53: Three-tier Violence / Family-Friendly Mode.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS := "user://job53_violence_test_settings.cfg"

var _main: Node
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
		print("FAIL: " + what)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _cleanup_cfg() -> void:
	var abs_path := ProjectSettings.globalize_path(TEST_SETTINGS)
	if FileAccess.file_exists(TEST_SETTINGS):
		DirAccess.remove_absolute(abs_path)


func _run() -> void:
	var L := BloodFx.Level
	_cleanup_cfg()

	# 1. Persistence & migration of all 3 violence_mode tiers in user://settings.cfg
	_check(BloodFx.load_saved_level(TEST_SETTINGS) == L.FULL, "missing settings file defaults to Full (Historical)")
	_check(BloodFx.mode_of(L.FAMILY_FRIENDLY) == "family_friendly", "mode_of(FAMILY_FRIENDLY) == family_friendly")
	_check(BloodFx.mode_of(L.MEDIUM) == "medium", "mode_of(MEDIUM) == medium")
	_check(BloodFx.mode_of(L.FULL) == "full", "mode_of(FULL) == full")

	var settings := get_root().get_node_or_null("/root/Settings")
	_check(settings != null, "Settings autoload exists")
	var orig_path: String = settings.path
	var orig_persist: bool = settings.persist
	settings.persist = true
	settings.path = TEST_SETTINGS

	for mode in ["family_friendly", "medium", "full"]:
		settings.set_violence_mode(mode)
		_check(settings.violence_mode == mode, "Settings.set_violence_mode(%s) sets violence_mode" % mode)
		var cfg := ConfigFile.new()
		_check(cfg.load(TEST_SETTINGS) == OK, "settings.cfg saved for %s" % mode)
		_check(String(cfg.get_value("rudis", "violence_mode", "")) == mode, "violence_mode=%s persisted in settings.cfg" % mode)
		settings.load_settings(TEST_SETTINGS)
		_check(settings.violence_mode == mode, "violence_mode=%s reloads cleanly" % mode)
		_check(settings.violence_level == BloodFx.level_from_mode(mode), "violence_level matches %s after reload" % mode)

	# Legacy int-only violence key migration
	for pair in [[0, "family_friendly"], [1, "medium"], [2, "full"]]:
		var cfg := ConfigFile.new()
		cfg.set_value("rudis", "violence", int(pair[0]))
		cfg.save(TEST_SETTINGS)
		settings.load_settings(TEST_SETTINGS)
		_check(settings.violence_mode == String(pair[1]), "legacy int violence=%d migrates to %s" % [int(pair[0]), String(pair[1])])

	# Invalid saved values fall back to default Full
	var bad_cfg := ConfigFile.new()
	bad_cfg.set_value("rudis", "violence_mode", "bogus_mode")
	bad_cfg.save(TEST_SETTINGS)
	_check(BloodFx.load_saved_level(TEST_SETTINGS) == L.FULL, "invalid violence_mode falls back to Full")

	# Restore Settings to non-persisting test mode before instantiating main
	settings.persist = false
	settings.path = orig_path
	settings.violence_level = L.FULL
	settings.violence_mode = "full"

	# 2. Boot Main scene & check Options UI (3 tiers, >= 96px touch height, helper text)
	_main = MAIN_SCENE.instantiate()
	get_root().add_child(_main)
	await _wait(3)
	_main.blood_fx.persist = false

	_main.menu.show_options()
	await _wait(2)
	_check(_main.menu.is_options_visible(), "Options screen opens")
	var help_lbl: Label = _main.menu.get_violence_help_label()
	_check(help_lbl != null, "Options screen has violence helper description label")

	for lvl in [L.FAMILY_FRIENDLY, L.MEDIUM, L.FULL]:
		var btn: Button = _main.menu.get_violence_button(lvl)
		_check(btn != null, "Options has button for tier %d (%s)" % [lvl, BloodFx.LEVEL_NAMES[lvl]])
		if btn != null:
			_check(btn.custom_minimum_size.y >= 96.0, "tier %d button touch height >= 96px (got %.1f)" % [lvl, btn.custom_minimum_size.y])
			btn.pressed.emit()
			await _wait(1)
			_check(_main.blood_fx.level == lvl, "clicking tier %d updates blood_fx.level" % lvl)
			_check(help_lbl.text.find(BloodFx.LEVEL_NAMES[lvl]) >= 0, "helper text mentions %s" % BloodFx.LEVEL_NAMES[lvl])

	# 3. FAMILY-FRIENDLY MODE: 12 sheets (6 classes x normal + scaeva), grid, positioning, SFX, comic VFX, zero blood
	_main.menu.get_violence_button(L.FAMILY_FRIENDLY).pressed.emit()
	await _wait(2)
	_check(_main.player.family_friendly_sprites and _main.opponent.family_friendly_sprites, "Family Friendly enables toy sprites on both fighters")
	_check(_main.sfx.family_friendly, "Family Friendly enables squeaky SFX mode")
	_check(is_equal_approx(Fighter.OPT3_SCALE, Arena.ART_SCALE), "OPT3_SCALE stays equal to Arena.ART_SCALE")
	_check(Fighter.OPT3_ANCHOR == Vector2(64.0, 120.0), "OPT3_ANCHOR stays (64, 120)")
	_check(is_equal_approx(Arena.FLOOR_Y, 661.0), "Arena.FLOOR_Y stays 661.0")
	_check(is_equal_approx(_main.player.position.y, 661.0) and is_equal_approx(_main.opponent.position.y, 661.0), "both fighters stay anchored at FLOOR_Y=661.0")

	for kind in Fighter.CLASS_ORDER:
		_main.player.gladiator_class = (kind)
		_main.player.is_left_handed = false
		var p_norm: String = _main.player.option3_sheet_path()
		_check(p_norm.find("/family_friendly/sheets/") >= 0, "%s FF normal sheet path: %s" % [Fighter.class_name_of(kind), p_norm])
		_check(ResourceLoader.exists(p_norm), "FF normal sheet exists: %s" % p_norm)
		var tex_n := load(p_norm) as Texture2D
		_check(tex_n != null and tex_n.get_width() == 1024 and tex_n.get_height() == 512, "FF normal sheet %s is 1024x512 (8x4 of 128x128)" % p_norm)

		_main.player.is_left_handed = true
		var p_sc: String = _main.player.option3_sheet_path()
		_check(p_sc == p_norm and p_sc.find("/family_friendly/sheets/") >= 0, "%s FF scaeva uses right-facing sheet: %s" % [Fighter.class_name_of(kind), p_sc])
		_check(ResourceLoader.exists(p_sc), "FF scaeva sheet exists: %s" % p_sc)
		var saved_p: Vector2 = _main.player.position
		var saved_o: Vector2 = _main.opponent.position
		for dir in [1, -1]:
			_main.player.position.x = Arena.WORLD_CENTER_X
			_main.opponent.position.x = Arena.WORLD_CENTER_X + float(dir) * 300.0
			_main.player._face_opponent()
			_check(_main.player.facing == dir and signf(_main.player.scale.x) == float(dir) and _main.player.option3_sheet_path() == p_norm,
				"%s FF scaeva faces opponent when direction is %d" % [Fighter.class_name_of(kind), dir])
		_main.player.position = saved_p
		_main.opponent.position = saved_o
		_main.player._face_opponent()
		var tex_s := load(p_sc) as Texture2D
		_check(tex_s != null and tex_s.get_width() == 1024 and tex_s.get_height() == 512, "FF scaeva sheet %s is 1024x512" % p_sc)

	_main.player.is_left_handed = false
	_main.player.gladiator_class = (Fighter.GladiatorClass.MURMILLO)

	# Verify all 4 comic VFX textures exist
	for vfx_key in ["bonk_stars", "air_puff", "squeak_badge", "bonk_badge"]:
		var vtex: Texture2D = BloodFx.COMIC_TEXTURES.get(vfx_key, null)
		_check(vtex != null and vtex.get_width() > 0, "comic VFX texture loaded: %s" % vfx_key)

	# Verify all 5 Family-Friendly SFX play & comic VFX spawn with ZERO blood
	_main.sfx.sfx_enabled = true
	_main.sfx.ff_played.clear()
	_main.blood_fx.clear_all()
	_main.blood_fx.comic_fx_spawned.clear()

	_main.sfx.play("swing")
	_main.sfx.play("hit")
	_main.sfx.play("hit")
	_main.sfx.play("clang")
	_main.sfx.play_pain_grunt(_main.opponent, true)
	_check(_main.sfx.ff_played.has("balloon_swing"), "FF swing plays balloon_swing.wav")
	_check(_main.sfx.ff_played.has("squeak_hit_1") and _main.sfx.ff_played.has("squeak_hit_2"), "FF hits alternate squeak_hit_1.wav and squeak_hit_2.wav")
	_check(_main.sfx.ff_played.has("cardboard_block"), "FF block plays cardboard_block.wav")
	_check(_main.sfx.ff_played.has("comic_ko_boing"), "FF KO plays comic_ko_boing.wav")

	# Trigger weapon hit, block, and KO in Family-Friendly mode
	_main.blood_fx.on_weapon_hit(Vector2(640, 560), 1.0, 10.0, false)
	_main.blood_fx.on_weapon_hit(Vector2(640, 560), 1.0, 18.0, true)
	_main.blood_fx.on_block_hit(Vector2(640, 560), -1.0)
	_main.blood_fx.on_knockout(Vector2(640, 560))
	_check(_main.blood_fx.drop_count() == 0, "FF: 0 blood drops after hits & KO")
	_check(_main.blood_fx.stain_count() == 0, "FF: 0 sand stains after hits & KO")
	_check(_main.blood_fx.comic_fx_count() > 0, "FF: comic VFX active after hits/blocks/KO")
	for k in ["bonk_stars", "air_puff", "squeak_badge", "bonk_badge"]:
		_check(_main.blood_fx.comic_fx_spawned.has(k), "FF: spawned comic VFX %s" % k)

	# Verdict scene tone check in Family-Friendly mode
	_main.verdict_scene.start("iugula", _main.opponent, _main.player, L.FAMILY_FRIENDLY, "", true)
	_check(_main.verdict_scene.family_friendly, "VerdictScene sets family_friendly=true in Family Friendly mode")
	_main.verdict_scene.stop()

	# 4. MEDIUM (NO BLOOD) MODE: historical sheets, normal SFX, ZERO blood, ZERO comic VFX
	_main.menu.get_violence_button(L.MEDIUM).pressed.emit()
	await _wait(2)
	_check(not _main.player.family_friendly_sprites and not _main.opponent.family_friendly_sprites, "Medium uses historical Option 3 fighter sheets")
	_check(_main.player.option3_sheet_path().find("/family_friendly/") < 0, "Medium sheet path is historical (not family_friendly)")
	_check(not _main.sfx.family_friendly, "Medium uses normal historical SFX")
	_main.sfx.ff_played.clear()
	_main.sfx.play("swing")
	_main.sfx.play("hit")
	_main.sfx.play("clang")
	_check(_main.sfx.ff_played.is_empty(), "Medium never plays Family-Friendly squeaky SFX")

	_main.blood_fx.clear_all()
	_main.blood_fx.comic_fx_spawned.clear()
	_main.blood_fx.on_weapon_hit(Vector2(640, 560), 1.0, 20.0, true)
	_main.blood_fx.on_block_hit(Vector2(640, 560), -1.0)
	_main.blood_fx.on_knockout(Vector2(640, 560))
	_check(_main.blood_fx.drop_count() == 0 and _main.blood_fx.stain_count() == 0, "Medium: 0 blood drops and 0 sand stains")
	_check(_main.blood_fx.comic_fx_count() == 0 and _main.blood_fx.comic_fx_spawned.is_empty(), "Medium: 0 comic VFX")

	# 5. FULL (HISTORICAL) MODE: historical sheets, normal SFX, full blood drops + stains, ZERO comic VFX
	_main.menu.get_violence_button(L.FULL).pressed.emit()
	await _wait(2)
	_check(not _main.player.family_friendly_sprites and not _main.sfx.family_friendly, "Full uses historical sheets and normal SFX")
	_main.blood_fx.clear_all()
	_main.blood_fx.comic_fx_spawned.clear()
	_main.blood_fx.on_weapon_hit(Vector2(640, 580), 1.0, 20.0, true)
	_check(_main.blood_fx.drop_count() >= 13, "Full: heavy finishing hit spawns full blood spray (got %d)" % _main.blood_fx.drop_count())
	_check(_main.blood_fx.comic_fx_count() == 0, "Full: 0 comic VFX")
	await _wait(90)
	_check(_main.blood_fx.stain_count() > 0, "Full: landing blood drops leave sand stains (got %d)" % _main.blood_fx.stain_count())

	# Switching down from Full to Medium or Family Friendly immediately clears blood drops & stains
	_main.menu.get_violence_button(L.MEDIUM).pressed.emit()
	await _wait(1)
	_check(_main.blood_fx.drop_count() == 0 and _main.blood_fx.stain_count() == 0, "switching Full -> Medium clears all drops and stains")

	_cleanup_cfg()
	settings.persist = orig_persist
	settings.path = orig_path

	print("Job 53 violence test: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

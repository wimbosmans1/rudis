extends SceneTree
## Targeted check for the three-level violence setting (job 6).
##   godot --headless --path . --fixed-fps 60 --script res://tests/violence_setting_test.gd

const TEST_SETTINGS := "user://violence_setting_test.cfg"

var _main: Node2D
var _passes := 0
var _failures := 0


func _initialize() -> void:
	# Start from a clean slate so a saved choice cannot change the default.
	var real := ProjectSettings.globalize_path(BloodFx.SETTINGS_PATH)
	if FileAccess.file_exists(BloodFx.SETTINGS_PATH):
		DirAccess.remove_absolute(real)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _button(level: int, _on_result: bool = false) -> Button:
	# Job 27: the Violence / Gore choice lives on the Options screen.
	var screen: Control = _main.menu.get_options_screen()
	for button in _main.menu._violence_buttons:
		if int(button.get_meta("violence")) == level and screen.is_ancestor_of(button):
			return button
	return null


func _setup(gap: float) -> void:
	_main.start_round()
	_main.player_controller.set_physics_process(false)
	_main.player_controller.enabled = false
	_main.ai_controller.set_physics_process(false)
	_main.ai_controller.enabled = false
	_main.player.apply_class(Fighter.GladiatorClass.MURMILLO)
	_main.opponent.apply_class(Fighter.GladiatorClass.THRAEX)
	_main.player.reset(640.0 - gap / 2.0, 1)
	_main.opponent.reset(640.0 + gap / 2.0, -1)
	await _wait(3)


## Opponent hits the player with a normal attack. Returns the drops seen right after.
func _hit(attack: int, defender_blocks: bool) -> int:
	await _setup(90.0)
	var defender: Fighter = _main.player
	if defender_blocks:
		defender.wants_block = true
		defender.block_height = attack
		await _wait(2)
	var hp := defender.health
	_main.opponent.try_attack(attack)
	var result := ""
	for i in 90:
		await _wait(1)
		if defender.health < hp - 0.001 or defender._spark_time > 0.0:
			break
	await _wait(1)
	return _main.blood_fx.drop_count()


func _run() -> void:
	await _wait(2)
	var fx: BloodFx = _main.blood_fx
	var L := BloodFx.Level

	_check(fx != null, "the game has a blood effects node")
	_check(fx.level == L.FAMILY_FRIENDLY, "default violence mode is Family-Friendly")
	_check(_main.menu.get_violence_level() == L.FAMILY_FRIENDLY, "menu shows Family-Friendly by default")
	for lvl in [L.FAMILY_FRIENDLY, L.LIGHT, L.REALISTIC]:
		_check(_button(lvl) != null, "Options screen has a %s button" % BloodFx.LEVEL_NAMES[lvl])

	# UI switching on the Options screen (opened from the Main Menu).
	_main.menu.show_options()
	await _wait(1)
	_button(L.LIGHT, false).pressed.emit()
	_check(fx.level == L.LIGHT and _main.menu.get_violence_level() == L.LIGHT, "Options Light button switches to Light")
	_button(L.REALISTIC, false).pressed.emit()
	_check(fx.level == L.REALISTIC and _main.menu.get_violence_level() == L.REALISTIC, "Options Realistic button switches to Realistic")
	_button(L.FAMILY_FRIENDLY, false).pressed.emit()
	_check(fx.level == L.FAMILY_FRIENDLY, "Options Family-Friendly button switches back")

	# Family-Friendly: no blood.
	var drops := await _hit(Fighter.AttackKind.HIGH, false)
	_check(drops == 0 and fx.stain_count() == 0, "Family-Friendly: unblocked hit spawns 0 blood drops and 0 stains (drops %d)" % drops)

	# Light.
	fx.set_level(L.LIGHT)
	var light_drops := await _hit(Fighter.AttackKind.HIGH, false)
	_check(light_drops > 0, "Light: unblocked hit spawns blood drops (%d)" % light_drops)
	_check(light_drops >= 4 and light_drops <= 6, "Light: small burst of 4-6 drops (%d)" % light_drops)
	var light_stains := 0
	for i in 80:
		await _wait(1)
		light_stains = maxi(light_stains, fx.stain_count())
	_check(light_stains == 0, "Light: no sand stains")
	_check(fx.drop_count() == 0, "Light: drops are brief and gone after ~0.35 s")
	var blocked := await _hit(Fighter.AttackKind.HIGH, true)
	_check(blocked == 0, "Light: blocked hit spawns 0 blood drops (%d)" % blocked)
	var low_drops := await _hit(Fighter.AttackKind.LOW, false)
	_check(low_drops > 0, "Light: unblocked low hit spawns blood drops (%d)" % low_drops)

	# Realistic.
	fx.set_level(L.REALISTIC)
	var real_drops := await _hit(Fighter.AttackKind.HIGH, false)
	_check(real_drops > light_drops, "Realistic: unblocked hit spawns more drops than Light (%d vs %d)" % [real_drops, light_drops])
	_check(real_drops >= 10 and real_drops <= 16, "Realistic: fuller spray of 10-16 drops (%d)" % real_drops)
	for i in 100:
		await _wait(1)
		if fx.stain_count() > 0 and fx.drop_count() == 0:
			break
	_check(fx.stain_count() > 0, "Realistic: drops landing on the sand leave stains (%d)" % fx.stain_count())
	var blocked_real := await _hit(Fighter.AttackKind.LOW, true)
	_check(blocked_real == 0, "Realistic: blocked hit spawns 0 blood drops (%d)" % blocked_real)

	# Switching down clears.
	await _hit(Fighter.AttackKind.HIGH, false)
	for i in 100:
		await _wait(1)
	fx.set_level(L.LIGHT)
	_check(fx.stain_count() == 0, "switching to Light clears sand stains")
	fx.set_level(L.REALISTIC)
	await _hit(Fighter.AttackKind.HIGH, false)
	await _wait(2)
	_check(fx.drop_count() > 0, "Realistic: drops are in the air before switching down")
	fx.set_level(L.FAMILY_FRIENDLY)
	_check(fx.drop_count() == 0 and fx.stain_count() == 0, "switching to Family-Friendly clears all drops and stains")

	# Round reset clears.
	fx.set_level(L.REALISTIC)
	await _hit(Fighter.AttackKind.HIGH, false)
	for i in 100:
		await _wait(1)
	_check(fx.stain_count() > 0, "Realistic: stains present before the round resets (%d)" % fx.stain_count())
	_main.start_round()
	_check(fx.drop_count() == 0 and fx.stain_count() == 0, "starting a new round clears all drops and stains")
	_check(fx.level == L.REALISTIC, "the chosen mode persists across rounds")

	# Net tangle never bleeds.
	_main.start_round()
	_main.player_controller.enabled = false
	_main.ai_controller.enabled = false
	_main.player.apply_class(Fighter.GladiatorClass.SECUTOR)
	_main.opponent.apply_class(Fighter.GladiatorClass.RETIARIUS)
	_main.player.reset(540.0, 1)
	_main.opponent.reset(740.0, -1)
	await _wait(3)
	_main.opponent.try_signature()
	var tangled := false
	for i in 90:
		await _wait(1)
		if _main.player.is_tangled():
			tangled = true
			break
	_check(tangled, "retiarius net catches the secutor")
	_check(fx.drop_count() == 0 and fx.stain_count() == 0, "Realistic: a net tangle spawns no blood")

	# Options buttons again, reached with Back from the result screen.
	_main.menu.show_result(true)
	_main.menu.show_title()
	_main.menu.show_options()
	await _wait(1)
	_check(_main.menu.is_options_visible(), "Options can be reopened after a fight")
	_button(L.LIGHT).pressed.emit()
	_check(fx.level == L.LIGHT and _main.menu.get_violence_level() == L.LIGHT, "Options Light button switches to Light")
	_button(L.FAMILY_FRIENDLY).pressed.emit()
	_check(fx.level == L.FAMILY_FRIENDLY, "Options Family-Friendly button switches back")
	_button(L.REALISTIC).pressed.emit()
	_check(fx.level == L.REALISTIC, "Options Realistic button switches to Realistic")
	_main.menu.get_options_back_button().pressed.emit()
	await _wait(1)
	_check(_main.menu.is_title_visible() and not _main.menu.is_options_visible(), "Back from Options returns to the Main Menu")

	# Persistence through ConfigFile, and graceful fallback.
	var path := ProjectSettings.globalize_path(TEST_SETTINGS)
	if FileAccess.file_exists(TEST_SETTINGS):
		DirAccess.remove_absolute(path)
	_check(BloodFx.load_saved_level(TEST_SETTINGS) == L.FAMILY_FRIENDLY, "missing settings file falls back to Family-Friendly")
	var cfg := ConfigFile.new()
	cfg.set_value(BloodFx.SETTINGS_SECTION, BloodFx.SETTINGS_KEY, L.REALISTIC)
	cfg.save(TEST_SETTINGS)
	_check(BloodFx.load_saved_level(TEST_SETTINGS) == L.REALISTIC, "saved Realistic setting is read back")
	cfg.set_value(BloodFx.SETTINGS_SECTION, BloodFx.SETTINGS_KEY, 99)
	cfg.save(TEST_SETTINGS)
	_check(BloodFx.load_saved_level(TEST_SETTINGS) == L.FAMILY_FRIENDLY, "invalid saved value falls back to Family-Friendly")
	DirAccess.remove_absolute(path)
	if FileAccess.file_exists(BloodFx.SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BloodFx.SETTINGS_PATH))

	print("violence_setting_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)

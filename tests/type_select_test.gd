extends SceneTree
## Targeted check: choose the gladiator type of you and of the opponent.
##   godot --headless --path . --fixed-fps 60 --script res://tests/type_select_test.gd

var _main: Node2D
var _failures := 0

func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1

func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func _button(who: String, kind: int, on_result: bool) -> Button:
	var screen: Control = _main.menu._result_screen if on_result else _main.menu._title_screen
	for button in _main.menu._type_buttons:
		if button.get_meta("who") == who and int(button.get_meta("kind")) == kind and screen.is_ancestor_of(button):
			return button
	return null

func _run() -> void:
	await _wait(2)
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	_check(_main.menu.is_title_visible(), "title screen is showing")
	_check(p.gladiator_class == Fighter.GladiatorClass.MURMILLO, "you start as the murmillo")
	_check(o.gladiator_class == Fighter.GladiatorClass.RETIARIUS, "opponent starts as the retiarius")
	_check(_button("player", Fighter.GladiatorClass.MURMILLO, false) != null, "title has a Murmillo choice for you")
	_check(_button("player", Fighter.GladiatorClass.RETIARIUS, false) != null, "title has a Retiarius choice for you")
	_check(_button("opponent", Fighter.GladiatorClass.MURMILLO, false) != null, "title has a Murmillo choice for the opponent")
	_check(_button("opponent", Fighter.GladiatorClass.RETIARIUS, false) != null, "title has a Retiarius choice for the opponent")

	_button("player", Fighter.GladiatorClass.RETIARIUS, false).pressed.emit()
	await _wait(2)
	_check(p.gladiator_class == Fighter.GladiatorClass.RETIARIUS, "choosing Retiarius makes you the retiarius")
	_check(p.display_name == "You - Retiarius", "your name says retiarius (%s)" % p.display_name)
	_check(is_equal_approx(p.weapon_mass_kg, 1.9) and is_equal_approx(p.reach, 150.0), "your retiarius keeps the trident weight and reach")
	_check(is_equal_approx(p.move_speed, 280.0) and is_equal_approx(p.max_health, 85.0), "your retiarius keeps the faster, lighter body")
	_check(o.gladiator_class == Fighter.GladiatorClass.RETIARIUS, "opponent stays the retiarius")

	_button("opponent", Fighter.GladiatorClass.MURMILLO, false).pressed.emit()
	await _wait(2)
	_check(o.gladiator_class == Fighter.GladiatorClass.MURMILLO, "choosing Murmillo makes the opponent a murmillo")
	_check(o.display_name == "Murmillo", "opponent name says murmillo (%s)" % o.display_name)
	_check(is_equal_approx(o.weapon_mass_kg, 1.4) and is_equal_approx(o.block_strength, 0.92), "opponent murmillo keeps the sword and shield")
	_check((_main.hud._player_bars["name"] as Label).text == "You - Retiarius", "health bar shows your chosen type")
	_check((_main.hud._opponent_bars["name"] as Label).text == "Murmillo", "health bar shows the opponent's chosen type")

	_main.start_round()
	await _wait(2)
	_check(p.gladiator_class == Fighter.GladiatorClass.RETIARIUS and o.gladiator_class == Fighter.GladiatorClass.MURMILLO, "the fight starts with the chosen types")
	_check(p.try_signature(), "as the retiarius you can throw the net")
	_check(p.state == Fighter.State.SPECIAL, "your signature move is running")

	# End the round and change types on the result screen.
	p.reset(400.0, 1)
	o.health = 0.0
	_main.round_active = true
	_main._on_fighter_died(o)
	var frames := 0
	while not _main.menu.is_result_visible() and frames < 180:
		await physics_frame
		frames += 1
	_check(_main.menu.is_result_visible(), "result screen is showing")
	var again := _button("player", Fighter.GladiatorClass.MURMILLO, true)
	_check(again != null, "result screen lets you choose your type again")
	if again != null:
		again.pressed.emit()
		await _wait(2)
	_button("opponent", Fighter.GladiatorClass.RETIARIUS, true).pressed.emit()
	await _wait(2)
	_main.start_round()
	await _wait(2)
	_check(p.gladiator_class == Fighter.GladiatorClass.MURMILLO, "restart uses the type chosen on the result screen")
	_check(o.gladiator_class == Fighter.GladiatorClass.RETIARIUS, "restart uses the opponent type chosen on the result screen")
	_check(p.display_name == "You - Murmillo" and o.display_name == "Retiarius", "names match the restarted types")

	# Mirror match.
	_main.menu.show_title()
	_button("opponent", Fighter.GladiatorClass.MURMILLO, false).pressed.emit()
	_main.start_round()
	await _wait(2)
	_check(p.gladiator_class == Fighter.GladiatorClass.MURMILLO and o.gladiator_class == Fighter.GladiatorClass.MURMILLO, "both can be the murmillo")

	var title_col: Control = _main.menu._title_screen.get_child(0).get_child(0)
	var needed := title_col.get_combined_minimum_size()
	_check(needed.y <= 720.0 and needed.x <= 1280.0, "title choices fit the screen (%.0f x %.0f)" % [needed.x, needed.y])
	var result_col: Control = _main.menu._result_screen.get_child(0).get_child(0)
	var result_needed := result_col.get_combined_minimum_size()
	_check(result_needed.y <= 720.0 and result_needed.x <= 1280.0, "result choices fit the screen (%.0f x %.0f)" % [result_needed.x, result_needed.y])

	print("ALL PASSED" if _failures == 0 else "FAILED: %d" % _failures)
	quit(0 if _failures == 0 else 1)

extends SceneTree
## Job 55: every Free Play outcome offers a working way back to the Entry Scene.
##   godot --headless --path . --fixed-fps 60 --script res://tests/free_play_return_title_test.gd

var _main: Node2D
var _passes := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _tap(button: Button, touch: bool) -> void:
	var pos := button.get_global_transform_with_canvas() * (button.size * 0.5)
	if touch:
		var down := InputEventScreenTouch.new()
		down.index = 0
		down.position = pos
		down.pressed = true
		root.push_input(down, true)
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	if touch:
		motion.device = InputEvent.DEVICE_ID_EMULATION
	root.push_input(motion, true)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.position = pos
	press.global_position = pos
	press.pressed = true
	if touch:
		press.device = InputEvent.DEVICE_ID_EMULATION
	root.push_input(press, true)
	await _wait(2)
	if touch:
		var up := InputEventScreenTouch.new()
		up.index = 0
		up.position = pos
		up.pressed = false
		root.push_input(up, true)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = pos
	release.global_position = pos
	release.pressed = false
	if touch:
		release.device = InputEvent.DEVICE_ID_EMULATION
	root.push_input(release, true)
	await _wait(3)


func _seed_verdict(verdict: String) -> void:
	for s in range(1, 1000):
		seed(s)
		var roll := randf()
		if (verdict == "mitte" and roll < 0.15) or (verdict == "iugula" and roll >= 0.90):
			seed(s)
			return


func _finish_bout(kind: String, verdict: String, skip: bool) -> void:
	var menu = _main.menu
	if kind == "draw":
		if verdict == "stantes_missi":
			for f in [_main.player, _main.opponent]:
				f.stat_damage_dealt = 60.0
				f.stat_blocks = 6
				f.stat_attacks = 12
		_main.bout_time = _main.BOUT_TIME_LIMIT - 0.001
	else:
		var loser: Fighter = _main.opponent if kind == "win" else _main.player
		loser._take_damage(10000.0)
		# Seed the verdict roll after the knockout effects have used their randomness.
		var frames := 0
		while not _main.verdict_scene.is_active() and frames < 200:
			_seed_verdict(verdict)
			await physics_frame
			frames += 1
	var waited := 0
	while not menu.is_result_visible() and waited < 900:
		if skip and _main.verdict_scene.is_active() and _main.verdict_scene.verdict_revealed:
			_main.verdict_scene.request_skip()
		await physics_frame
		waited += 1
	await _wait(3)


func _run() -> void:
	var st := root.get_node("Settings")
	st.persist = false
	st.set_use_latin_terms(false)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _wait(4)
	var menu = _main.menu

	# A saved career must survive Free Play and the return to the title.
	_main.career.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.MURMILLO, 55)
	_main.career.save_to_disk()
	var saved := FileAccess.get_file_as_bytes(CareerState.SAVE_PATH)

	var cases := [
		["win", "mitte"],
		["win", "iugula"],
		["loss", "mitte"],
		["loss", "iugula"],
		["draw", "stantes_missi"],
		["draw", "draw"],
	]
	var index := 0
	for c in cases:
		for latin in [false, true]:
			index += 1
			var kind: String = c[0]
			var verdict: String = c[1]
			var label := "%s / %s / %s" % [kind, verdict, "Latin" if latin else "English"]
			st.set_use_latin_terms(latin)
			var phone := index % 2 == 0
			_main.touch_controls.force_touch = phone
			_main.apply_layout()

			# Enter Free Play from the Entry Scene.
			if not menu.is_title_visible():
				menu.show_title()
			await _tap(menu._free_play_button, phone)
			_check(menu._free_play_screen.is_visible_in_tree(), label + ": Entry Scene opens Free Play")
			menu._start_fight_button.pressed.emit()
			await _wait(2)
			_check(_main.round_active and not _main.in_career_mode, label + ": Free Play bout starts")
			_main.player_controller.enabled = false
			_main.ai_controller.enabled = false
			await _finish_bout(kind, verdict, index % 3 != 0)
			_check(menu.is_result_visible(), label + ": result screen appears")
			_check(_main.last_verdict == verdict, label + ": expected verdict (%s)" % _main.last_verdict)

			var back: Button = menu._free_play_title_button
			var again: Button = menu._restart_button
			var view := root.get_visible_rect()
			_check(back != null and back.is_visible_in_tree() and not back.disabled, label + ": Return to Title is visible")
			_check(back.text == ("Redi ad Initium" if latin else "Return to Title"), label + ": button label is '%s'" % back.text)
			_check(again.is_visible_in_tree() and not again.disabled, label + ": Restart is visible")

			var inside := true
			var buttons: Array[Button] = []
			for n in menu._result_screen.find_children("*", "Button", true, false):
				var b := n as Button
				buttons.append(b)
				if not view.encloses(b.get_global_rect()):
					inside = false
			for l in [menu._result_label, menu._result_detail_label]:
				if (l as Label).is_visible_in_tree() and not view.encloses((l as Label).get_global_rect()):
					inside = false
			_check(inside, label + ": result text and all buttons fit on screen")
			_check(back.size.x >= 96.0 and back.size.y >= 96.0 and again.size.x >= 96.0 and again.size.y >= 96.0,
				label + ": both actions are large touch targets")
			var overlap := false
			for b in buttons:
				if b != back and b.get_global_rect().intersects(back.get_global_rect()):
					overlap = true
			_check(not overlap, label + ": Return to Title overlaps no other button")

			if kind != "draw":
				_check(menu._result_detail_label.is_visible_in_tree() and not menu._result_detail_label.text.is_empty(),
					label + ": exit gate is shown")
			else:
				_check(not menu._result_detail_label.visible, label + ": no leftover detail from a previous bout")

			# Toggling terminology while the result is open updates the button.
			st.set_use_latin_terms(not latin)
			await _wait(2)
			_check(back.text == ("Return to Title" if latin else "Redi ad Initium"), label + ": live terminology toggle updates button")
			st.set_use_latin_terms(latin)
			await _wait(2)

			# Every other case tests a rematch first, then returns from the next bout.
			if not latin:
				await _tap(again, phone)
				_check(_main.round_active and not menu.is_result_visible() and not menu.is_title_visible(),
					label + ": Restart begins a new bout")
				_check(_main.player.health == _main.player.max_health and _main.opponent.health == _main.opponent.max_health,
					label + ": Restart restores both fighters")
				_main.player_controller.enabled = false
				_main.ai_controller.enabled = false
				await _finish_bout(kind, verdict, true)
				_check(menu.is_result_visible(), label + ": rematch reaches its result screen")

			await _tap(back, phone)
			_check(menu.is_title_visible() and menu.get_entry_scene().is_visible_in_tree(), label + ": tapping returns to the Entry Scene")
			_check(not menu.is_result_visible() and not menu.is_ludus_visible() and not menu.is_career_result_visible(),
				label + ": result and career screens are hidden")
			var extra: Array[String] = []
			for child in menu.get_children():
				if child is CanvasItem and (child as CanvasItem).visible and child != menu._title_screen:
					extra.append(str(child.name))
			_check(extra.is_empty(), label + ": no other menu overlay remains %s" % str(extra))
			_check(not _main.verdict_scene.is_active() and not _main.verdict_scene.visible
				and _main.verdict_scene.loser == null and _main.verdict_scene.victor == null,
				label + ": verdict scene is cleared")
			_check(not _main.arena_ritual.is_active() and not _main.arena_ritual.visible and not _main.faction_hud.visible,
				label + ": arena presentation is cleared")
			_check(not _main.round_active and not _main.in_career_mode and is_zero_approx(_main.bout_time)
				and _main.last_verdict == "" and not _main.sfx.fight_active,
				label + ": bout state and fight audio are reset")
			_check(not _main.player_controller.enabled and not _main.ai_controller.enabled and not _main.touch_controls.visible,
				label + ": fight controls are disabled")
			var reset_ok := true
			for f in [_main.player, _main.opponent]:
				if f.is_dead() or f.health != f.max_health or f.victory_pose or f.appeal_pose:
					reset_ok = false
			_check(reset_ok and is_equal_approx(_main.player.position.x, _main.PLAYER_START_X)
				and is_equal_approx(_main.opponent.position.x, _main.OPPONENT_START_X),
				label + ": fighters are restored behind the title")

			# A stale press must not disturb the title, and nothing reappears later.
			menu.free_play_title_pressed.emit()
			await _wait(5)
			_check(menu.is_title_visible() and not menu.is_result_visible() and not _main.round_active,
				label + ": title remains stable")
			_check(FileAccess.get_file_as_bytes(CareerState.SAVE_PATH) == saved, label + ": saved career is unchanged")

	# Career results keep their own navigation.
	_main.touch_controls.force_touch = false
	_main.apply_layout()
	_main.start_career_mode(true)
	await _wait(2)
	_main.start_career_bout()
	await _wait(2)
	_main.opponent._take_damage(10000.0)
	var frames := 0
	while not menu.is_career_result_visible() and frames < 900:
		if _main.verdict_scene.is_active() and _main.verdict_scene.verdict_revealed:
			_main.verdict_scene.request_skip()
		await physics_frame
		frames += 1
	_check(menu.is_career_result_visible() and not menu.is_result_visible(), "Career bout still shows the Career result")
	menu.free_play_title_pressed.emit()
	_check(_main.in_career_mode and menu.is_career_result_visible(), "Free Play return action does not affect Career")

	print("FREE PLAY RETURN TITLE TEST SUMMARY: %d passed, %d failed" % [_passes, _failures])
	_main.queue_free()
	await _wait(2)
	quit(0 if _failures == 0 else 1)

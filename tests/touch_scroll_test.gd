extends SceneTree
## Touch menu scrolling fix (26 Dec 2026): iPhone drag scrolling in every
## scrolling menu, no accidental selection after a scroll, clean taps still select.
##   godot --headless --path . --fixed-fps 60 --script res://tests/touch_scroll_test.gd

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


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = pos
	e.pressed = pressed
	root.push_input(e, true)


func _drag(pos: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = pos
	e.relative = rel
	root.push_input(e, true)


func _mouse_button(pos: Vector2, pressed: bool, emulated: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	if emulated:
		e.device = InputEvent.DEVICE_ID_EMULATION
	root.push_input(e, true)


func _mouse_motion(pos: Vector2, rel: Vector2, emulated: bool) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.relative = rel
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	if emulated:
		e.device = InputEvent.DEVICE_ID_EMULATION
	root.push_input(e, true)


## Finger swipe: touch down, `steps` vertical moves of `dy`, touch up. Holds
## still before release when `hold` is true so no inertia flick follows.
func _swipe(start: Vector2, steps: int, dy: float, hold: bool = true, with_emulated_mouse: bool = false) -> void:
	_touch(start, true)
	if with_emulated_mouse:
		_mouse_button(start, true, true)
	await _wait(1)
	var p := start
	for i in steps:
		p += Vector2(0, dy)
		_drag(p, Vector2(0, dy))
		if with_emulated_mouse:
			_mouse_motion(p, Vector2(0, dy), true)
		await _wait(1)
	if hold:
		await _wait(12)
	_touch(p, false)
	if with_emulated_mouse:
		_mouse_button(p, false, true)
	await _wait(30)


func _mouse_swipe(start: Vector2, steps: int, dy: float) -> void:
	_mouse_button(start, true, false)
	await _wait(1)
	var p := start
	for i in steps:
		p += Vector2(0, dy)
		_mouse_motion(p, Vector2(0, dy), false)
		await _wait(1)
	await _wait(12)
	_mouse_button(p, false, false)
	await _wait(30)


func _tap(pos: Vector2) -> void:
	_touch(pos, true)
	await _wait(2)
	_touch(pos, false)
	await _wait(3)


func _helpers(n: Node, out: Array) -> void:
	if n is ScrollContainer:
		out.append(n)
	for c in n.get_children():
		_helpers(c, out)


func _bad_filters(n: Node, out: Array) -> void:
	if n is ScrollBar or n is TouchScroll:
		return
	if n is Control and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
		out.append(n)
	for c in n.get_children():
		_bad_filters(c, out)


func _run() -> void:
	var main: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _wait(3)
	var menu = main.menu

	# 1. Audit: every ScrollContainer in the game has the helper.
	var scrolls: Array = []
	_helpers(main, scrolls)
	_check(scrolls.size() == 6, "Rudis has exactly the 6 known ScrollContainers (Training hub, Armoury, Training mini-game, Atlas list, Timeline, Empire Map filters), found %d" % scrolls.size())
	for sc_node in scrolls:
		var sc := sc_node as ScrollContainer
		var has := false
		for c in sc.get_children():
			if c is TouchScroll:
				has = true
		_check(has, "ScrollContainer has the TouchScroll helper: %s" % sc.get_path())
		_check(not sc.follow_focus, "follow_focus is off: %s" % sc.get_path())
		_check(sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "horizontal scrolling disabled: %s" % sc.get_path())
		var bad: Array = []
		for c in sc.get_children():
			_bad_filters(c, bad)
		_check(bad.is_empty(), "children/buttons/labels inside use MOUSE_FILTER_PASS (%d STOP left): %s" % [bad.size(), sc.get_path()])

	menu.show_amphitheatres()
	await _wait(5)
	var atlas = menu.get_amphitheatres_screen()
	var lst: ScrollContainer = atlas.get_list_scroll()

	# 2. Swipe starting directly on a row button scrolls and does not select.
	lst.scroll_vertical = 0
	atlas.select_amphitheatre("pompeii")
	await _wait(3)
	lst.scroll_vertical = 0
	await _wait(2)
	var capua: Button = atlas.get_list_button("capua")
	var start := capua.get_global_rect().get_center()
	var sel0: String = atlas.get_selected_id()
	await _swipe(start, 6, -15.0)
	var moved := lst.scroll_vertical
	_check(moved >= 60, "Swipe starting on the Capua row button scrolls the Atlas list (scroll=%d)" % moved)
	_check(atlas.get_selected_id() == sel0, "Release after a scroll drag does not select the row (selected %s)" % atlas.get_selected_id())

	# Expected 1:1 distance: 6*15 - threshold(12) = 78.
	_check(absi(moved - 78) <= 3, "Scroll follows the finger 1:1 (expected ~78, got %d)" % moved)

	# 3. Swipe back down.
	var before := lst.scroll_vertical
	var row_now: Button = atlas.get_list_button("nimes")
	var s2 := Vector2(start.x, lst.get_global_rect().get_center().y)
	await _swipe(s2, 5, 15.0)
	_check(lst.scroll_vertical < before, "Downward swipe scrolls back up (before=%d after=%d)" % [before, lst.scroll_vertical])

	# 4. Clean tap selects on the first tap.
	var target_id := ""
	var target_btn: Button = null
	for id in HistoricalData.AMPHITHEATRE_ORDER:
		var b: Button = atlas.get_list_button(id)
		if b != null and b.visible and id != atlas.get_selected_id() and lst.get_global_rect().encloses(b.get_global_rect()):
			target_id = id
			target_btn = b
			break
	_check(target_btn != null, "Found a visible row to tap (%s)" % target_id)
	if target_btn != null:
		await _tap(target_btn.get_global_rect().get_center())
		_check(atlas.get_selected_id() == target_id, "Clean tap on a row selects it on the first tap (%s, got %s)" % [target_id, atlas.get_selected_id()])

	# 5. Small finger jitter under the threshold still counts as a tap.
	var jitter_id := ""
	var jitter_btn: Button = null
	for id in HistoricalData.AMPHITHEATRE_ORDER:
		var b: Button = atlas.get_list_button(id)
		if b != null and b.visible and id != atlas.get_selected_id() and lst.get_global_rect().encloses(b.get_global_rect()):
			jitter_id = id
			jitter_btn = b
			break
	if jitter_btn != null:
		var jp := jitter_btn.get_global_rect().get_center()
		var sb := lst.scroll_vertical
		_touch(jp, true)
		await _wait(1)
		_drag(jp + Vector2(1, -4), Vector2(1, -4))
		await _wait(1)
		_touch(jp + Vector2(1, -4), false)
		await _wait(3)
		_check(atlas.get_selected_id() == jitter_id and lst.scroll_vertical == sb, "Tap with 4 px jitter still selects on the first tap and does not scroll (%s)" % jitter_id)

	# 6. Gap between rows.
	var gap_btn: Button = atlas.get_list_button("capua")
	lst.scroll_vertical = 200
	await _wait(2)
	var gap := Vector2(start.x, gap_btn.get_global_rect().end.y + 4.0)
	if not lst.get_global_rect().has_point(gap):
		gap = lst.get_global_rect().get_center()
	before = lst.scroll_vertical
	await _swipe(gap, 5, -15.0)
	_check(lst.scroll_vertical > before, "Swipe starting between rows scrolls (before=%d after=%d)" % [before, lst.scroll_vertical])

	# 7. Touch + emulated mouse together must not double-scroll.
	lst.scroll_vertical = 0
	await _wait(2)
	await _swipe(start, 6, -15.0, true, false)
	var touch_only := lst.scroll_vertical
	lst.scroll_vertical = 0
	await _wait(2)
	await _swipe(start, 6, -15.0, true, true)
	var both := lst.scroll_vertical
	_check(touch_only > 0 and both == touch_only, "No double-scrolling when touch and emulated mouse events arrive together (touch=%d both=%d)" % [touch_only, both])

	# 8. Desktop mouse drag on a row scrolls and does not select.
	lst.scroll_vertical = 0
	atlas.select_amphitheatre("pompeii")
	await _wait(3)
	lst.scroll_vertical = 0
	await _wait(2)
	sel0 = atlas.get_selected_id()
	await _mouse_swipe(start, 6, -15.0)
	_check(lst.scroll_vertical >= 60, "Desktop mouse drag on a row scrolls the list (scroll=%d)" % lst.scroll_vertical)
	_check(atlas.get_selected_id() == sel0, "Mouse drag release does not select the row (selected %s)" % atlas.get_selected_id())

	# 9. Flick inertia: release while moving keeps scrolling a bit, then stops.
	lst.scroll_vertical = 0
	await _wait(2)
	await _swipe(start, 6, -20.0, false)
	var after_flick := lst.scroll_vertical
	_check(after_flick > 6 * 20 - 12, "Flick release adds inertia scrolling (scroll=%d)" % after_flick)
	await _wait(120)
	_check(lst.scroll_vertical == after_flick or lst.scroll_vertical >= after_flick, "Inertia settles")
	var settled := lst.scroll_vertical
	await _wait(30)
	_check(lst.scroll_vertical == settled, "Inertia comes to a stop (scroll=%d)" % settled)

	# 10. Timeline scroll: swipe starting on a text label / card.
	atlas.show_tab(2) # Timeline; Sprint 10 inserted Empire Map at 1
	await _wait(5)
	var tl: ScrollContainer = null
	tl = atlas._timeline_list.get_parent() as ScrollContainer
	lst_check_timeline(atlas, tl)
	await _wait(1)
	tl.scroll_vertical = 0
	await _wait(2)
	var label_pos := tl.get_global_rect().position + Vector2(300, 60)
	var hov := root.gui_get_hovered_control()
	await _swipe(label_pos, 6, -15.0)
	_check(tl.scroll_vertical >= 60, "Timeline swipe starting on card text scrolls (scroll=%d)" % tl.scroll_vertical)
	_check(atlas.get_active_tab() == 2, "Timeline scroll drag does not switch tabs")

	# Timeline swipe starting on a jump button must not jump to the Atlas.
	tl.scroll_vertical = 0
	await _wait(2)
	var jb: Button = atlas._timeline_jump_buttons[0]
	await _swipe(jb.get_global_rect().get_center(), 6, -15.0)
	_check(tl.scroll_vertical >= 60, "Timeline swipe starting on a venue button scrolls (scroll=%d)" % tl.scroll_vertical)
	_check(atlas.get_active_tab() == 2, "Release after scrolling on a Timeline venue button does not jump to the Atlas")
	# Clean tap on that button still jumps.
	tl.scroll_vertical = 0
	await _wait(3)
	jb = atlas._timeline_jump_buttons[0]
	await _tap(jb.get_global_rect().get_center())
	_check(atlas.get_active_tab() == 0, "Clean tap on a Timeline venue button still opens that venue in the Atlas")

	# 11. Other menus: none overflow, so none needs scrolling (audited).
	print("\n%s: %d passed, %d failed" % ["FAILED" if _failures > 0 else "ALL PASSED", _passes, _failures])
	quit(1 if _failures > 0 else 0)


func lst_check_timeline(atlas, tl: ScrollContainer) -> void:
	_check(tl != null and tl.is_visible_in_tree(), "Timeline ScrollContainer is visible on the Timeline tab")

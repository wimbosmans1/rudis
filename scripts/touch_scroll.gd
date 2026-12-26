class_name TouchScroll
extends Node
## Touch-menu scrolling fix (26 Dec 2026).
##
## Why: Godot 4.7's ScrollContainer never handles InputEventScreenDrag. It only
## drag-scrolls from (emulated) mouse motion, and only while a touchscreen is
## reported. On iPhone Safari those emulated mouse press/drag events land on the
## row Button under the finger, and a Button (mouse_filter STOP) does not pass
## them on to the ScrollContainer, so a swipe that starts on a row does nothing,
## while a swipe that starts in a gap or on the scrollbar works: "sometimes it
## doesn't take it".
##
## This helper is a child of a ScrollContainer and watches raw input (_input),
## so it sees every finger/mouse drag no matter which child is under it. It
## scrolls 1:1 after a small vertical threshold, flicks with inertia, and when a
## gesture becomes a scroll it sends NOTIFICATION_SCROLL_BEGIN so any pressed
## Button cancels its press (lifting the finger after a scroll never selects a
## row). A clean tap stays under the threshold and selects on the first tap.
## While the helper drives a gesture it re-applies its own scroll value at the
## end of the frame, so Godot's own drag scrolling (touchscreen devices, PASS
## children) can never add a second scroll on top.

const DRAG_THRESHOLD := 12.0      ## viewport px of vertical travel before a touch becomes a scroll
const FLICK_MIN_SPEED := 60.0     ## px/s below which release does not start inertia
const FLICK_STOP_SPEED := 24.0    ## px/s at which inertia ends
const DECELERATION := 4.2         ## exponential decay per second
const STALE_FLICK_S := 0.09       ## finger held still this long before release: no flick
const NOTIF_SCROLL_BEGIN := 47    ## Control.NOTIFICATION_SCROLL_BEGIN
const NOTIF_SCROLL_END := 48      ## Control.NOTIFICATION_SCROLL_END

var _scroll: ScrollContainer
var _active := false
var _is_touch := false
var _touch_index := -1
var _dragging := false
var _start_pos := Vector2.ZERO
var _last_pos := Vector2.ZERO
var _start_scroll := 0.0
var _target := 0.0
var _velocity := 0.0          ## scroll px per second (positive = scrolling down)
var _clock := 0.0          ## seconds of engine time (stable under --fixed-fps)
var _last_move_ms := 0.0
var _last_move_pos := Vector2.ZERO
var _inertia := false
var _enforce := false
var _enforce_value := 0.0


static func attach(scroll: ScrollContainer) -> TouchScroll:
	if scroll == null:
		return null
	for c in scroll.get_children():
		if c is TouchScroll:
			return c as TouchScroll
	var helper := TouchScroll.new()
	helper.name = "TouchScroll"
	helper._scroll = scroll
	scroll.add_child(helper)
	return helper


## Attaches the helper to every ScrollContainer under the given node.
static func attach_all(node: Node) -> int:
	var n := 0
	if node is ScrollContainer:
		attach(node as ScrollContainer)
		n += 1
	for c in node.get_children():
		n += attach_all(c)
	return n


func _ready() -> void:
	if _scroll == null:
		_scroll = get_parent() as ScrollContainer
	if _scroll == null:
		return
	_scroll.follow_focus = false
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_make_children_pass(_scroll)
	_scroll.child_entered_tree.connect(_on_child_entered)
	process_priority = 100  ## run after ScrollContainer's own internal drag processing
	set_process(true)


func _on_child_entered(node: Node) -> void:
	_make_pass_recursive(node)
	if not node.child_entered_tree.is_connected(_on_child_entered):
		node.child_entered_tree.connect(_on_child_entered)


## Lets emulated mouse drags pass through children to the ScrollContainer too.
## Scrollbars keep STOP so they can still be grabbed directly.
func _make_children_pass(node: Node) -> void:
	for c in node.get_children():
		_make_pass_recursive(c)
		if not c.child_entered_tree.is_connected(_on_child_entered):
			c.child_entered_tree.connect(_on_child_entered)


func _make_pass_recursive(node: Node) -> void:
	if node is TouchScroll or node is ScrollBar:
		return
	if node is Control:
		var c := node as Control
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
	for ch in node.get_children():
		_make_pass_recursive(ch)


func get_scroll_container() -> ScrollContainer:
	return _scroll


func is_drag_scrolling() -> bool:
	return _dragging


func _to_local(viewport_pos: Vector2) -> Vector2:
	return _scroll.get_global_transform_with_canvas().affine_inverse() * viewport_pos


func _inside(viewport_pos: Vector2) -> bool:
	if _scroll == null or not _scroll.is_visible_in_tree():
		return false
	var lp := _to_local(viewport_pos)
	if not Rect2(Vector2.ZERO, _scroll.size).has_point(lp):
		return false
	var bar := _scroll.get_v_scroll_bar()
	if bar != null and bar.is_visible_in_tree():
		var bl := bar.get_global_transform_with_canvas().affine_inverse() * viewport_pos
		if Rect2(Vector2.ZERO, bar.size).has_point(bl):
			return false
	return true


func _max_scroll() -> float:
	var bar := _scroll.get_v_scroll_bar()
	return maxf(0.0, bar.max_value - bar.page)


func _can_scroll() -> bool:
	return _max_scroll() > 0.5


func _begin(pos: Vector2, touch: bool, index: int) -> void:
	_active = true
	_is_touch = touch
	_touch_index = index
	_dragging = false
	_inertia = false
	_enforce = false
	_start_pos = pos
	_last_pos = pos
	_last_move_pos = pos
	_start_scroll = float(_scroll.scroll_vertical)
	_target = _start_scroll
	_velocity = 0.0
	_last_move_ms = _clock


func _move(pos: Vector2) -> void:
	var now := _clock
	var dy := pos.y - _last_pos.y
	_last_pos = pos
	if not _dragging:
		var total := pos - _start_pos
		if absf(total.y) < DRAG_THRESHOLD or absf(total.y) < absf(total.x):
			return
		_dragging = true
		_start_scroll = float(_scroll.scroll_vertical)
		# Cancel any pressed child button so the release will not activate it.
		_scroll.propagate_notification(NOTIF_SCROLL_BEGIN)
		_last_move_ms = now
		_last_move_pos = pos
		# 1:1 from the threshold point on (no jump by the deadzone amount).
		_target = _start_scroll - (pos.y - _start_pos.y - signf(total.y) * DRAG_THRESHOLD)
	else:
		_target -= dy
		var dt := now - _last_move_ms
		if absf(pos.y - _last_move_pos.y) > 0.01:
			if dt > 0.0:
				var inst := -(pos.y - _last_move_pos.y) / maxf(dt, 1.0 / 240.0)
				_velocity = lerpf(_velocity, inst, 0.6)
			_last_move_ms = now
			_last_move_pos = pos
	_target = clampf(_target, 0.0, _max_scroll())
	_scroll.scroll_vertical = int(round(_target))
	_enforce = true
	_enforce_value = float(_scroll.scroll_vertical)


func _end() -> void:
	var was_dragging := _dragging
	_active = false
	_dragging = false
	if not was_dragging:
		return
	_scroll.propagate_notification(NOTIF_SCROLL_END)
	var still := _clock - _last_move_ms > STALE_FLICK_S
	if still or absf(_velocity) < FLICK_MIN_SPEED:
		_velocity = 0.0
		_inertia = false
	else:
		_inertia = true
		_target = float(_scroll.scroll_vertical)


func _input(event: InputEvent) -> void:
	if _scroll == null or not is_inside_tree():
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if _inside(t.position) and _can_scroll():
				_begin(t.position, true, t.index)
			elif _inertia and _inside(t.position):
				_inertia = false  ## tap stops a flick
				_enforce = true
				_enforce_value = float(_scroll.scroll_vertical)
		elif _active and _is_touch and t.index == _touch_index:
			_end()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if _active and _is_touch and d.index == _touch_index:
			_move(d.position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return  ## emulated from a touch already handled above
		if mb.pressed:
			if _inside(mb.position) and _can_scroll():
				_begin(mb.position, false, -1)
			elif _inertia and _inside(mb.position):
				_inertia = false
		elif _active and not _is_touch:
			_end()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if _active and not _is_touch:
			if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
				_end()
			else:
				_move(mm.position)


func _process(delta: float) -> void:
	_clock += delta
	if _scroll == null:
		return
	if _active and not _scroll.is_visible_in_tree():
		_active = false
		_dragging = false
	if _inertia and not _active:
		_velocity *= exp(-DECELERATION * delta)
		_target = clampf(_target + _velocity * delta, 0.0, _max_scroll())
		_scroll.scroll_vertical = int(round(_target))
		_enforce = true
		_enforce_value = float(_scroll.scroll_vertical)
		if absf(_velocity) < FLICK_STOP_SPEED or _target <= 0.0 or _target >= _max_scroll():
			_inertia = false
	elif _enforce and _active and _dragging:
		# Authoritative position while the finger is down and scrolling.
		if float(_scroll.scroll_vertical) != _enforce_value:
			_scroll.scroll_vertical = int(round(_enforce_value))

class_name ArenaRitual
extends Node2D
## Sprint 3 (Job 31): brisk pre-fight ritual beat drawn over the arena:
## pompa -> prolusio -> probatio armorum -> FIGHT!
## Decoration only: it never blocks controls or combat, and any tap, click,
## key or touch skips it at once. In headless runs (automated tests) it is
## skipped instantly unless a test sets force_in_headless.

signal finished

var active := false
var skipped := false
var force_in_headless := false
var steps: Array[Dictionary] = []
var time := 0.0
var step_index := 0
var history: Array[String] = []
var fight_flash := 0.0


func _ready() -> void:
	z_index = 15
	visible = false
	set_process(false)


static func is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func start(ritual_steps: Array[Dictionary]) -> void:
	steps = ritual_steps
	time = 0.0
	step_index = 0
	skipped = false
	history.clear()
	if steps.is_empty() or (is_headless() and not force_in_headless):
		active = false
		visible = false
		set_process(false)
		skipped = true
		history.append("fight")
		finished.emit()
		return
	active = true
	visible = true
	set_process(true)
	history.append(str(steps[0]["id"]))
	queue_redraw()


func is_active() -> bool:
	return active


func current_step_id() -> String:
	if not active:
		return "fight"
	return str(steps[step_index]["id"])


func skip() -> void:
	if not active:
		return
	skipped = true
	_finish()


func _finish() -> void:
	active = false
	visible = false
	set_process(false)
	history.append("fight")
	finished.emit()


func _input(event: InputEvent) -> void:
	if not active:
		return
	# Skip on any press, without consuming the event, so the same tap / key
	# still reaches the controls.
	if (event is InputEventScreenTouch and event.pressed) \
			or (event is InputEventMouseButton and event.pressed) \
			or (event is InputEventKey and event.pressed and not event.echo):
		skip()


func _process(delta: float) -> void:
	if not active:
		return
	time += delta
	var acc := 0.0
	var idx := steps.size()
	for i in steps.size():
		acc += float(steps[i]["duration"])
		if time < acc:
			idx = i
			break
	if idx >= steps.size():
		fight_flash = 0.6
		_finish()
		return
	if idx != step_index:
		step_index = idx
		history.append(str(steps[idx]["id"]))
	queue_redraw()


func _draw() -> void:
	if not active:
		return
	var font := ThemeDB.fallback_font
	var step: Dictionary = steps[step_index]
	var font0 := ThemeDB.fallback_font
	var lines := PackedStringArray()
	for raw in str(step["text"]).split("\n"):
		lines.append_array(_wrap_line(font0, raw, 19, 740.0))
	var extra_h := maxi(0, lines.size() - 2) * 24 + 8
	# Banner across the upper sand, below the health bars, above the fighters' heads.
	var rect := Rect2(250, 114, 780, 118 + extra_h)
	draw_rect(rect, Color(0.10, 0.05, 0.03, 0.82))
	draw_rect(rect, Color(0.86, 0.66, 0.30), false, 3.0)
	draw_string(font, Vector2(250, 150), str(step["title"]), HORIZONTAL_ALIGNMENT_CENTER, 780, 30, Color(0.98, 0.84, 0.42))
	var y := 180.0
	for line in lines:
		var col := Color(0.98, 0.86, 0.56) if line.begins_with("Opponent style:") else Color(0.98, 0.94, 0.84)
		draw_string(font, Vector2(262, y), line, HORIZONTAL_ALIGNMENT_CENTER, 756, 19, col)
		y += 24.0
	draw_string(font, Vector2(250, rect.end.y - 10.0), "Tap to skip", HORIZONTAL_ALIGNMENT_CENTER, 780, 15, Color(1, 1, 1, 0.6))


## Job 96 review: long editor names pushed the pompa line past the banner edge.
static func _wrap_line(font: Font, text: String, size: int, max_w: float) -> PackedStringArray:
	var out := PackedStringArray()
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_w:
		out.append(text)
		return out
	var cur := ""
	for word in text.split(" "):
		var cand := word if cur.is_empty() else cur + " " + word
		if font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w and not cur.is_empty():
			out.append(cur)
			cur = word
		else:
			cur = cand
	if not cur.is_empty():
		out.append(cur)
	return out

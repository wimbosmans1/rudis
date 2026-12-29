class_name CrowdFactionHud
extends Node2D
## Sprint 3 (Job 31) + Job 95 P4: subtle faction banner, live crowd favour bar,
## and crowd shout strip in the arena HUD. Sits in the free centre column
## between the health bars (x 490..790), just under the arena title, so it
## never covers fighters or touch controls.

const FAVOUR_MIN := 0.12  ## ASSUMED (Job 95 P4): keep both sides visible on the bar
const FAVOUR_MAX := 0.88  ## ASSUMED (Job 95 P4)
const FAVOUR_LERP_SPEED := 5.5  ## ASSUMED (Job 95 P4): smooth tug-of-war bar motion

var banner := ""
var lean := ""
var shout := ""
var shout_tone := "neutral"
var shout_left := 0.0
var shout_log: Array[String] = []
var shown := false

## Live crowd favour toward the player (0.0 = opponent, 0.5 = even, 1.0 = player).
var crowd_favour := 0.5
var crowd_favour_target := 0.5
var player_colour := Color(0.82, 0.22, 0.18)
var opponent_colour := Color(0.20, 0.42, 0.82)
var _favour_pulse := 0.0
var _base_lean := ""


func _ready() -> void:
	z_index = 5
	visible = false


func show_matchup(banner_text: String, lean_text: String) -> void:
	banner = banner_text
	_base_lean = lean_text
	lean = lean_text
	shout = ""
	shout_left = 0.0
	shout_log.clear()
	crowd_favour = 0.5
	crowd_favour_target = 0.5
	_favour_pulse = 0.0
	shown = true
	visible = true
	set_process(true)
	queue_redraw()


func set_favour_colors(p_col: Color, o_col: Color) -> void:
	player_colour = p_col
	opponent_colour = o_col
	queue_redraw()


func set_favour(share: float, immediate: bool = false) -> void:
	crowd_favour_target = clampf(share, FAVOUR_MIN, FAVOUR_MAX)
	if immediate:
		crowd_favour = crowd_favour_target
	_update_lean_text()
	queue_redraw()


func shift_favour(delta: float) -> void:
	crowd_favour_target = clampf(crowd_favour_target + delta, FAVOUR_MIN, FAVOUR_MAX)
	_favour_pulse = 1.0
	_update_lean_text()
	queue_redraw()


func _update_lean_text() -> void:
	var pct := int(round(crowd_favour_target * 100.0))
	if pct >= 56:
		lean = "Crowd favours you (%d%%)" % pct
	elif pct <= 44:
		lean = "Crowd favours foe (%d%%)" % (100 - pct)
	else:
		lean = _base_lean if not _base_lean.is_empty() else "Crowd split (%d%%)" % pct


func hide_hud() -> void:
	shown = false
	visible = false
	shout = ""
	set_process(false)


func shout_crowd(text: String, tone: String) -> void:
	if text.is_empty():
		return
	shout = text
	shout_tone = tone
	shout_left = FactionsRituals.SHOUT_TIME
	shout_log.append(text)
	queue_redraw()


func _process(delta: float) -> void:
	var dirty := false
	if shout_left > 0.0:
		shout_left = maxf(shout_left - delta, 0.0)
		if shout_left <= 0.0:
			shout = ""
		dirty = true
	if absf(crowd_favour - crowd_favour_target) > 0.002:
		crowd_favour = move_toward(crowd_favour, crowd_favour_target, delta * FAVOUR_LERP_SPEED * 0.25)
		dirty = true
	if _favour_pulse > 0.0:
		_favour_pulse = maxf(_favour_pulse - delta * 2.2, 0.0)
		dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	if not shown:
		return
	var font := ThemeDB.fallback_font
	var rect := Rect2(492, 56, 296, 46)
	draw_rect(rect, Color(0.06, 0.03, 0.02, 0.74))
	var border_col := Color(0.80, 0.60, 0.28, 0.88).lerp(Color(1.0, 0.90, 0.52, 1.0), _favour_pulse * 0.65)
	draw_rect(rect, border_col, false, 2.0)
	draw_string(font, Vector2(492, 72), banner, HORIZONTAL_ALIGNMENT_CENTER, 296, 14, Color(0.98, 0.86, 0.46))
	draw_string(font, Vector2(492, 87), lean, HORIZONTAL_ALIGNMENT_CENTER, 296, 11, Color(0.94, 0.90, 0.80))

	# Job 95 P4: live crowd favour tug-of-war bar embedded in the faction banner.
	var bar := Rect2(502, 92, 276, 6)
	draw_rect(bar, Color(0.04, 0.02, 0.02, 0.90))
	var split_w := roundf(bar.size.x * clampf(crowd_favour, 0.05, 0.95))
	draw_rect(Rect2(bar.position.x, bar.position.y, split_w, bar.size.y), player_colour.lightened(_favour_pulse * 0.18))
	draw_rect(Rect2(bar.position.x + split_w, bar.position.y, bar.size.x - split_w, bar.size.y), opponent_colour.lightened(_favour_pulse * 0.18))
	# Gold centre tick + moving favour pip.
	var mid_x := bar.position.x + bar.size.x * 0.5
	draw_rect(Rect2(mid_x - 1.0, bar.position.y - 1.0, 2.0, bar.size.y + 2.0), Color(0.96, 0.86, 0.48, 0.92))
	draw_rect(Rect2(bar.position.x + split_w - 1.5, bar.position.y - 1.5, 3.0, bar.size.y + 3.0), Color(1.0, 0.98, 0.90, 0.95))

	if not shout.is_empty():
		var col := Color(0.98, 0.92, 0.70)
		if shout_tone == "boo":
			col = Color(0.95, 0.55, 0.45)
		elif shout_tone == "cheer":
			col = Color(1.0, 0.90, 0.50)
		var srect := Rect2(440, 106, 400, 26)
		draw_rect(srect, Color(0.06, 0.03, 0.02, 0.70))
		draw_string(font, Vector2(440, 125), shout, HORIZONTAL_ALIGNMENT_CENTER, 400, 16, col)

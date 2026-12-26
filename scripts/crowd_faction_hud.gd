class_name CrowdFactionHud
extends Node2D
## Sprint 3 (Job 31): subtle faction banner and crowd shout strip in the arena
## HUD. Sits in the free centre column between the health bars (x 490..790),
## just under the arena title, so it never covers fighters or touch controls.

var banner := ""
var lean := ""
var shout := ""
var shout_tone := "neutral"
var shout_left := 0.0
var shout_log: Array[String] = []
var shown := false


func _ready() -> void:
	z_index = 5
	visible = false


func show_matchup(banner_text: String, lean_text: String) -> void:
	banner = banner_text
	lean = lean_text
	shout = ""
	shout_left = 0.0
	shout_log.clear()
	shown = true
	visible = true
	set_process(true)
	queue_redraw()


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
	if shout_left > 0.0:
		shout_left = maxf(shout_left - delta, 0.0)
		if shout_left <= 0.0:
			shout = ""
		queue_redraw()


func _draw() -> void:
	if not shown:
		return
	var font := ThemeDB.fallback_font
	var rect := Rect2(492, 58, 296, 40)
	draw_rect(rect, Color(0.08, 0.04, 0.03, 0.62))
	draw_rect(rect, Color(0.80, 0.60, 0.28, 0.85), false, 2.0)
	draw_string(font, Vector2(492, 76), banner, HORIZONTAL_ALIGNMENT_CENTER, 296, 15, Color(0.98, 0.86, 0.46))
	draw_string(font, Vector2(492, 93), lean, HORIZONTAL_ALIGNMENT_CENTER, 296, 12, Color(0.92, 0.88, 0.78))
	if not shout.is_empty():
		var col := Color(0.98, 0.92, 0.70)
		if shout_tone == "boo":
			col = Color(0.95, 0.55, 0.45)
		elif shout_tone == "cheer":
			col = Color(1.0, 0.90, 0.50)
		var srect := Rect2(440, 102, 400, 26)
		draw_rect(srect, Color(0.06, 0.03, 0.02, 0.55))
		draw_string(font, Vector2(440, 121), shout, HORIZONTAL_ALIGNMENT_CENTER, 400, 16, col)

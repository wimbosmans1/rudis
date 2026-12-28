class_name VerdictScene
extends Node2D
## Sprint 1 (Job 29): visible missio verdict in the arena, drawn over the fight.
##
## Sequence (seconds, ASSUMED pacing):
##   0.0  the defeated fighter lies on the sand and raises a finger (ad digitum);
##   0.9  the summa rudis (umpire with his long wooden staff) steps in between;
##   1.8  the crowd and the editor in the pulvinar signal the verdict:
##        MITTE (spared: waving cloths, thumbs tucked, cheering) or
##        IUGULA (death: hostile crowd and verdict signal);
##   draws: STANTES MISSI with a standing ovation when both fought bravely.
## A tap after the verdict is revealed skips / fast-forwards to the result.
## Family-Friendly violence never shows blood: an Iugula verdict is shown as
## the condemned fighter being led / carried out of the arena.

signal finished

const T_UMPIRE := 0.9
const T_VERDICT := 1.8
const T_END := 4.6
const T_END_AFTER_SKIP := 0.35

var active := false
var verdict := ""            # "mitte", "iugula", "stantes_missi", "draw"
var verdict_revealed := false
var skipped := false
var violence_level := 0
var family_friendly := true
var loser: Fighter = null
var victor: Fighter = null
var time := 0.0
var caption := ""
var sub_caption := ""
var draw_names := ""
var _umpire_x := 0.0
var _cloth_phase := 0.0
## Sprint 3 (Job 31): player won the bout (the verdict is then about the opponent).
var player_won := true

## Job 42: approved 64x64 flat-palette pixel-art verdict assets (nearest-neighbour).
const EDITOR_MITTE_TEX := "res://assets/art/verdict/editor_mitte.png"
const EDITOR_IUGULA_TEX := "res://assets/art/verdict/editor_iugula.png"
const SUMMA_RUDIS_TEX := "res://assets/art/verdict/summa_rudis_sprite.png"
## Job 73: Option 3 160x90 editor plates drawn at Arena.ART_SCALE (8/3 -> ~427x240)
## on the right side of the stands, below the verdict banner and above the sand line.
const PLATE_RECT := Rect2(832, 292, 427, 240)
const PLATE_FRAME := 6.0
## Job 44 & Job 73: Verdict happens directly in the live arena where the editor's
## central pulvinar box sits in the Option 3 podium layer (native visible 200,132,80,93 -> screen 533,352,214,248).
const PULVINAR_STANDS_RECT := Rect2(533, 352, 214, 248)
## Job 73: Option 3 summa_rudis_sprite.png is 128x128 (soles on row 122, center x 60),
## drawn at Arena.ART_SCALE (8/3) to match Job 72 v2 Option 3 fighter native pixel scale.
const UMPIRE_SCALE := Arena.ART_SCALE
const UMPIRE_GROUND_ROW := 122.0
const UMPIRE_CENTER_X := 60.0
var _tex_mitte: Texture2D = null
var _tex_iugula: Texture2D = null
var _tex_umpire: Texture2D = null
## Job 89: the tracking arena camera. Null when the verdict is used standalone.
var arena: Arena = null


func _ready() -> void:
	z_index = 20
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tex_mitte = _load_tex(EDITOR_MITTE_TEX)
	_tex_iugula = _load_tex(EDITOR_IUGULA_TEX)
	_tex_umpire = _load_tex(SUMMA_RUDIS_TEX)
	var terms_settings := get_node_or_null("/root/Settings")
	if terms_settings != null and terms_settings.has_signal("terms_changed"):
		terms_settings.terms_changed.connect(func(_l: bool) -> void: queue_redraw())
	visible = false
	set_process(false)


static func _load_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


## True when the approved verdict art is available (otherwise the old
## code-drawn placeholder figures are used as a fallback).
func has_approved_art() -> bool:
	return _tex_mitte != null and _tex_iugula != null and _tex_umpire != null


## Job 44: Verdict renders directly inside the live arena (no separate scene/curtain).
func is_in_arena_verdict() -> bool:
	return true


func has_opaque_curtain() -> bool:
	return false


func pulvinar_box_rect() -> Rect2:
	if arena != null and is_instance_valid(arena):
		return arena.pulvinar_screen_rect(PULVINAR_STANDS_RECT)
	return PULVINAR_STANDS_RECT


## The pulvinar plate shown for the current verdict: IUGULA plate only for an
## Iugula verdict; MITTE plate for Mitte, missus periit (shown as MITTE),
## stantes missi and draws.
func editor_plate() -> Texture2D:
	return _tex_iugula if verdict == "iugula" else _tex_mitte


func umpire_texture() -> Texture2D:
	return _tex_umpire


## Screen rect the 64x64 umpire sprite is drawn into when standing at x
## (facing right, not mirrored): 4x scale, ground anchor on Arena.FLOOR_Y.
func umpire_draw_rect(x: float) -> Rect2:
	var size := Vector2(64.0, 64.0) * UMPIRE_SCALE
	if _tex_umpire != null:
		size = _tex_umpire.get_size() * UMPIRE_SCALE
	var rect := Rect2(Vector2(x - UMPIRE_CENTER_X * UMPIRE_SCALE, Arena.FLOOR_Y - UMPIRE_GROUND_ROW * UMPIRE_SCALE), size)
	if arena != null and is_instance_valid(arena):
		return Rect2(arena.world_to_screen(rect.position), rect.size * arena.arena_camera_zoom)
	return rect


## verdict_kind: mitte / iugula / stantes_missi / draw.
func start(verdict_kind: String, defeated: Fighter, winner: Fighter, level: int, note: String = "", player_is_victor: bool = true) -> void:
	verdict = verdict_kind
	player_won = player_is_victor
	loser = defeated
	victor = winner
	violence_level = level
	family_friendly = level == BloodFx.Level.FAMILY_FRIENDLY
	time = 0.0
	_cloth_phase = 0.0
	verdict_revealed = false
	skipped = false
	active = true
	visible = true
	set_process(true)
	sub_caption = note
	if loser != null and victor != null:
		_umpire_x = (loser.position.x + victor.position.x) * 0.5
	elif loser != null:
		_umpire_x = loser.position.x + 90.0
	else:
		_umpire_x = arena.arena_camera_x if _has_arena() else 640.0
	if loser != null and verdict != "stantes_missi" and verdict != "draw":
		loser.appeal_pose = true
		loser.victory_pose = false
	queue_redraw()


func is_active() -> bool:
	return active


func stop() -> void:
	active = false
	visible = false
	set_process(false)
	if loser != null:
		loser.appeal_pose = false


## Tap / key after the verdict is revealed: fast-forward to the result.
func request_skip() -> bool:
	if not active or not verdict_revealed:
		return false
	if not skipped:
		skipped = true
		time = maxf(time, T_END - T_END_AFTER_SKIP)
	return true


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if (event is InputEventScreenTouch and event.pressed) \
			or (event is InputEventMouseButton and event.pressed) \
			or (event is InputEventKey and event.pressed):
		if request_skip():
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not active:
		return
	time += delta
	_cloth_phase += delta
	if time >= T_VERDICT:
		verdict_revealed = true
	if victor != null and verdict != "iugula" and time >= T_UMPIRE:
		victor.victory_pose = true
	if victor != null and verdict == "iugula" and time >= T_UMPIRE:
		# The victor stands ready until the verdict; raises his helmet after it only if spared.
		victor.victory_pose = time >= T_VERDICT
	queue_redraw()
	if time >= T_END:
		active = false
		visible = false
		set_process(false)
		finished.emit()


func verdict_banner_text() -> String:
	match verdict:
		"mitte":
			return "MITTE"
		"iugula":
			return "IUGULA"
		"stantes_missi":
			return "STANTES MISSI"
		_:
			return "DRAW"


func _draw() -> void:
	if not active:
		return
	var font := ThemeDB.fallback_font
	# Umpire steps in from the right gate.
	if time >= T_UMPIRE * 0.4:
		var u := clampf((time - T_UMPIRE * 0.4) / T_UMPIRE, 0.0, 1.0)
		var entry := 1240.0
		if _has_arena():
			entry = arena.screen_to_world(Vector2(1240.0, Arena.FLOOR_Y)).x
		var x := lerpf(entry, _umpire_x, u)
		_draw_umpire(x)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	# Job 44: Highlight the editor's pulvinar box right inside the live arena stands.
	if time >= T_UMPIRE:
		_draw_pulvinar_stands_highlight()
	# Crowd and editor reaction once the verdict is revealed.
	if verdict_revealed:
		_draw_crowd_reaction()
		_draw_pulvinar_signal()
		var text := verdict_banner_text()
		var col := Color(0.95, 0.85, 0.45)
		if verdict == "iugula":
			col = Color(0.92, 0.36, 0.30)
		elif verdict == "stantes_missi":
			col = Color(0.98, 0.92, 0.62)
		draw_rect(Rect2(340, 150, 600, 96), Color(0.08, 0.04, 0.03, 0.78))
		draw_rect(Rect2(340, 150, 600, 96), col, false, 4.0)
		draw_string(font, Vector2(340, 216), Terminology.display(text), HORIZONTAL_ALIGNMENT_CENTER, 600, 58, col)
		var sub := _subtitle()
		if not sub.is_empty():
			var sub_shown := Terminology.display(sub)
			var sub_fs := 24
			while sub_fs > 14 and font.get_string_size(sub_shown, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_fs).x > 1000.0:
				sub_fs -= 1
			draw_string(font, Vector2(140, 276), sub_shown, HORIZONTAL_ALIGNMENT_CENTER, 1000, sub_fs, Color(0.98, 0.94, 0.84))
		draw_string(font, Vector2(340, 690), "Tap to continue", HORIZONTAL_ALIGNMENT_CENTER, 600, 20, Color(1, 1, 1, 0.7))
		_draw_exit_gate()
	elif loser != null and verdict != "stantes_missi" and verdict != "draw":
		draw_string(font, Vector2(240, 150), Terminology.display("AD DIGITUM - %s appeals for mercy" % preload("res://scripts/roman_names.gd").short_name(loser.display_name)), HORIZONTAL_ALIGNMENT_CENTER, 800, 26, Color(0.98, 0.92, 0.75))
	if time >= T_UMPIRE and not verdict_revealed:
		draw_string(font, Vector2(240, 186), Terminology.display("The summa rudis steps in"), HORIZONTAL_ALIGNMENT_CENTER, 800, 24, Color(0.95, 0.9, 0.8))


## Sprint 3: the exit gate of the player's fighter, named and drawn as a small
## pixel-crisp stone arch in the lower-left corner of the sand.
func player_exit_gate() -> Dictionary:
	if verdict == "iugula" and not player_won:
		return FactionsRituals.exit_gate("iugula")
	if verdict == "stantes_missi" or verdict == "draw":
		return FactionsRituals.exit_gate("stantes_missi")
	if verdict == "mitte" and not player_won:
		return FactionsRituals.exit_gate("mitte")
	return FactionsRituals.exit_gate("win")


func gate_line() -> String:
	var g := player_exit_gate()
	return str(g.get("line", ""))


func _draw_exit_gate() -> void:
	var g := player_exit_gate()
	if g.is_empty():
		return
	var font := ThemeDB.fallback_font
	var life := str(g["id"]) == "sanavivaria"
	var stone := Color(0.62, 0.56, 0.46) if life else Color(0.30, 0.27, 0.28)
	var dark := Color(0.95, 0.86, 0.55) if life else Color(0.08, 0.06, 0.07)
	var x := 64.0
	var base := 676.0
	# pillars and lintel
	draw_rect(Rect2(x, base - 70, 14, 70), stone)
	draw_rect(Rect2(x + 58, base - 70, 14, 70), stone)
	draw_rect(Rect2(x - 4, base - 84, 80, 14), stone)
	# arch opening
	draw_rect(Rect2(x + 14, base - 56, 44, 56), dark)
	draw_circle(Vector2(x + 36, base - 56), 22, dark)
	draw_rect(Rect2(x - 4, base - 98, 80, 12), Color(0.08, 0.04, 0.03, 0.8))
	draw_rect(Rect2(x - 44, base - 118, 160, 18), Color(0.06, 0.03, 0.02, 0.7))
	draw_string(font, Vector2(x - 44, base - 104), Terminology.display(str(g["name"]).to_upper()), HORIZONTAL_ALIGNMENT_CENTER, 160, 14,
		Color(0.98, 0.86, 0.46) if life else Color(0.85, 0.62, 0.58))
	var line := str(g["line"])
	draw_rect(Rect2(150, 640, 700, 30), Color(0.06, 0.03, 0.02, 0.7))
	draw_string(font, Vector2(150, 662), Terminology.display(line), HORIZONTAL_ALIGNMENT_LEFT, 700, 18,
		Color(0.80, 0.95, 0.72) if life else Color(0.95, 0.55, 0.48))


func _subtitle() -> String:
	var base := _subtitle_base()
	var rn = preload("res://scripts/roman_names.gd")
	if loser != null:
		return "%s: %s" % [rn.short_name(loser.display_name), base]
	if not draw_names.is_empty():
		return "%s: %s" % [draw_names, base]
	return base


func _subtitle_base() -> String:
	if not sub_caption.is_empty():
		return sub_caption
	match verdict:
		"mitte":
			return "MISSUM - spared by the editor and the crowd"
		"iugula":
			if family_friendly:
				return "The condemned fighter is carried out of the arena"
			return "The crowd turns against the fallen fighter"
		"stantes_missi":
			return "Both fought bravely and leave standing, to a standing ovation"
		_:
			return "The bout ends without a winner"


## Summa rudis: tunic, long wooden staff (rudis).
func _has_arena() -> bool:
	return arena != null and is_instance_valid(arena)


func _world_transform() -> Transform2D:
	return arena.world_to_screen_transform() if _has_arena() else Transform2D.IDENTITY


func _draw_umpire(x: float) -> void:
	var world := _world_transform()
	draw_set_transform_matrix(world)
	var floor_y := Arena.FLOOR_Y
	# Job 87: two-layer sunlit Roman arena contact shadow so the summa rudis sits planted on the sand.
	var px := 4.0
	for layer in [
		{"hw": 64.0, "hh": 9.0, "cy": floor_y + 2.0, "col": Color(0.24, 0.17, 0.10, 0.42)},  # ASSUMED
		{"hw": 44.0, "hh": 4.5, "cy": floor_y + 1.0, "col": Color(0.14, 0.09, 0.05, 0.62)},  # ASSUMED
	]:
		var hh: float = float(layer["hh"])
		var hw: float = float(layer["hw"])
		var cy: float = float(layer["cy"])
		var rows := maxi(1, int(round(hh * 2.0 / px)))
		for r in rows:
			var yy := cy - hh + float(r) * px
			var mid := (yy - cy + px * 0.5) / maxf(hh, 0.001)
			var ww := floorf((hw * sqrt(maxf(0.0, 1.0 - mid * mid))) / px) * px
			if ww > 0.0:
				draw_rect(Rect2(floorf((x - ww) / px) * px, floorf(yy / px) * px, ww * 2.0, px), layer["col"])
	if _tex_umpire != null:
		# Face the fallen fighter when there is one, else face the arena centre.
		var face_left := true
		if loser != null:
			face_left = loser.position.x <= x
		elif x < (arena.world_center_x() if _has_arena() else 640.0):
			face_left = false
		var top := floor_y - UMPIRE_GROUND_ROW * UMPIRE_SCALE
		if face_left:
			# Sprite faces right; mirror it around x.
			draw_set_transform_matrix(world * Transform2D(Vector2(-UMPIRE_SCALE, 0.0), Vector2(0.0, UMPIRE_SCALE), Vector2(x, top)))
			draw_texture(_tex_umpire, Vector2(-UMPIRE_CENTER_X, 0.0))
			draw_set_transform_matrix(Transform2D.IDENTITY)
		else:
			draw_set_transform_matrix(world * Transform2D(Vector2(UMPIRE_SCALE, 0.0), Vector2(0.0, UMPIRE_SCALE), Vector2(x, top)))
			draw_texture(_tex_umpire, Vector2(-UMPIRE_CENTER_X, 0.0))
			draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	# legs
	draw_rect(Rect2(x - 12, floor_y - 70, 9, 70), Color(0.80, 0.62, 0.46))
	draw_rect(Rect2(x + 3, floor_y - 70, 9, 70), Color(0.72, 0.54, 0.40))
	# white tunic
	draw_rect(Rect2(x - 20, floor_y - 150, 40, 84), Color(0.92, 0.90, 0.84))
	draw_rect(Rect2(x - 20, floor_y - 80, 40, 6), Color(0.55, 0.25, 0.18))
	# head
	draw_circle(Vector2(x, floor_y - 166), 15, Color(0.86, 0.66, 0.50))
	draw_rect(Rect2(x - 15, floor_y - 182, 30, 8), Color(0.25, 0.16, 0.10))
	# arm holding the staff
	draw_line(Vector2(x + 14, floor_y - 136), Vector2(x + 30, floor_y - 120), Color(0.86, 0.66, 0.50), 8.0)
	# long wooden staff planted on the sand, held out toward the victor
	draw_line(Vector2(x + 32, floor_y - 250), Vector2(x + 32, floor_y - 2), Color(0.62, 0.42, 0.22), 6.0)
	draw_line(Vector2(x + 30, floor_y - 250), Vector2(x + 30, floor_y - 2), Color(0.80, 0.60, 0.34), 2.0)


## Crowd: waving white cloths (mappae) for MITTE / ovation, hostile raised
## arms and turned thumbs for IUGULA. Drawn along the stands.
func _draw_crowd_reaction() -> void:
	var spared := verdict != "iugula"
	var t := arena.layer_transform(Arena.PARALLAX_STANDS) if _has_arena() else Transform2D.IDENTITY
	draw_set_transform_matrix(t)
	var first := -30 if _has_arena() else 0
	var last := 52 if _has_arena() else 22
	if _has_arena() and arena.is_single_oval():
		first = 0
		last = int(ceilf(arena.world_width() / 54.0))
	for i in range(first, last):
		var x := 70.0 + float(i) * 54.0
		var sx := (t * Vector2(x, 0.0)).x
		if _has_arena() and (sx < -80.0 or sx > Arena.WIDTH + 80.0):
			continue
		if editor_plate() != null and sx > PLATE_RECT.position.x - 24.0:
			continue  # the approved pulvinar plate already shows the crowd there
		var y := 318.0 + float(posmod(i * 7, 3)) * 10.0
		var wave := sin(_cloth_phase * 7.0 + float(i)) * 8.0
		if spared:
			# waving cloth
			draw_line(Vector2(x, y + 16), Vector2(x + wave * 0.3, y - 6), Color(0.80, 0.62, 0.46), 4.0)
			draw_rect(Rect2(x + wave * 0.3 - 9, y - 26 + wave * 0.4, 20, 20), Color(0.96, 0.95, 0.90))
		else:
			# hostile: arm thrust out, thumb turned
			draw_line(Vector2(x, y + 16), Vector2(x + 14, y - 4), Color(0.80, 0.62, 0.46), 5.0)
			draw_line(Vector2(x + 14, y - 4), Vector2(x + 26, y + 2 + wave * 0.2), Color(0.86, 0.66, 0.50), 4.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## The editor / emperor in the pulvinar gives the verdict signal: the approved
## pulvinar plate (Job 40) as a framed inset, or the old placeholder figure.
## Highlights the editor's pulvinar box directly in the live arena stands.
func _draw_pulvinar_stands_highlight() -> void:
	var font := ThemeDB.fallback_font
	var pulse := 0.72 + 0.24 * sin(_cloth_phase * 5.0)
	var col := Color(0.92, 0.36, 0.30, pulse) if (verdict_revealed and verdict == "iugula") else Color(0.96, 0.84, 0.44, pulse)
	var box := pulvinar_box_rect()
	draw_rect(box, Color(col.r, col.g, col.b, 0.14))
	draw_rect(box, col, false, 4.0)
	var tag := Rect2(box.position.x + 8.0, box.position.y - 24.0, box.size.x - 16.0, 22.0)
	draw_rect(tag, Color(0.08, 0.04, 0.03, 0.84))
	draw_rect(tag, col, false, 2.0)
	draw_string(font, Vector2(tag.position.x, tag.position.y + 16.0), pulvinar_callout_text(),
		HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 13, col)
	if verdict_revealed and editor_plate() != null:
		var from_pt := Vector2(box.end.x, box.position.y + box.size.y * 0.45)
		var to_pt := Vector2(PLATE_RECT.position.x - PLATE_FRAME, PLATE_RECT.position.y + PLATE_RECT.size.y * 0.45)
		draw_line(from_pt, to_pt, col, 3.0)
		draw_circle(from_pt, 5.0, col)


func _draw_pulvinar_signal() -> void:
	var plate := editor_plate()
	if plate != null:
		var col := Color(0.92, 0.36, 0.30) if verdict == "iugula" else Color(0.95, 0.85, 0.45)
		var frame := PLATE_RECT.grow(PLATE_FRAME)
		draw_rect(frame.grow(3.0), Color(0.05, 0.03, 0.02, 0.85))
		draw_texture_rect(plate, PLATE_RECT, false)
		draw_rect(frame, col, false, 4.0)
		return
	var px := 640.0
	var py := 372.0
	var spared := verdict != "iugula"
	draw_rect(Rect2(px - 70, py - 10, 140, 62), Color(0.45, 0.12, 0.12, 0.0))
	# editor figure
	draw_rect(Rect2(px - 12, py + 6, 24, 40), Color(0.70, 0.18, 0.20) if not spared else Color(0.85, 0.80, 0.70))
	draw_circle(Vector2(px, py), 11, Color(0.86, 0.66, 0.50))
	if spared:
		# thumb tucked into the fist / cloth raised: mercy
		draw_circle(Vector2(px + 22, py + 8), 7, Color(0.86, 0.66, 0.50))
		draw_rect(Rect2(px - 40, py - 26, 22, 18), Color(0.96, 0.95, 0.90))
	else:
		# turned thumb / verdict signal
		draw_line(Vector2(px + 16, py + 10), Vector2(px + 34, py + 22), Color(0.86, 0.66, 0.50), 6.0)


## Job 45: the pulvinar callout as the player currently reads it.
func pulvinar_callout_text() -> String:
	return Terminology.display("PULVINAR · EDITOR")


## Job 45: the verdict banner as the player currently reads it
## (verdict_banner_text() keeps returning the Latin banner).
func displayed_banner_text() -> String:
	return Terminology.display(verdict_banner_text())

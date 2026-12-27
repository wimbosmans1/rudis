class_name TrainingMinigameOverlay
extends Control
## Sprint 9 (Job 61): Touch-friendly interactive Ludus courtyard training mini-games.
## Supports:
##   1. "palus"        — Palus Post Strike Drill (5 timing strikes on sweeping bar)
##   2. "conditioning" — Conditioning & Heavy Load Drill (5 target-zone pace reps)
##   3. "sparring"     — Doctor-Led Tactical Sparring (5 counter-read exchanges)
## Uses clean Godot UI controls only (no generated art). Zero tap-through.

signal drill_completed(drill_id: String, score: float)
signal drill_cancelled()

const LT = preload("res://scripts/ludus_training.gd")
const TOTAL_ROUNDS := 5

var _drill_id := "palus"
var _active := false
var _round := 0
var _round_scores: Array[float] = []
var _rng := RandomNumberGenerator.new()

# Palus timing bar state
var _cursor := 0.0
var _cursor_dir := 1.0
var _cursor_speed := 1.15
var _sweet_center := 0.5
var _sweet_half := 0.12

# Conditioning pace gauge state
var _pace := 0.0
var _holding := false
var _zone_min := 0.62
var _zone_max := 0.84

# Sparring tactical exchange state
var _expected_counter := 0  # 0=High, 1=Low, 2=Guard
var _exchange_timer := 0.0
var _exchange_limit := 2.4

# UI nodes
var _title_lbl: Label
var _subtitle_lbl: Label
var _round_lbl: Label
var _prompt_lbl: Label
var _feedback_lbl: Label
var _bar_bg: Control
var _bar_sweet: ColorRect
var _bar_cursor: ColorRect
var _single_btn: Button
var _sparring_row: HBoxContainer
var _sparring_btns: Array[Button] = []
var _cancel_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 40
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.01, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(860, 480)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.08, 0.06, 0.97)
	style.border_color = Color(0.76, 0.60, 0.28, 1.0)
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	col.add_child(hdr)

	_title_lbl = _make_label("PALUS POST STRIKE DRILL", 26, Color(0.98, 0.84, 0.42))
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hdr.add_child(_title_lbl)

	_cancel_btn = _make_button("Cancel", Vector2(140, 56), 18)
	_cancel_btn.pressed.connect(_on_cancel)
	hdr.add_child(_cancel_btn)

	_subtitle_lbl = _make_label("", 17, Color(0.88, 0.82, 0.72))
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_subtitle_lbl)

	_round_lbl = _make_label("Strike 1 / 5", 20, Color(0.94, 0.86, 0.62))
	col.add_child(_round_lbl)

	_prompt_lbl = _make_label("", 22, Color(1.0, 0.96, 0.86))
	_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_prompt_lbl)

	# Interactive timing / pace bar
	_bar_bg = Panel.new()
	_bar_bg.custom_minimum_size = Vector2(780, 62)
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color(0.18, 0.14, 0.11, 1.0)
	bar_style.border_color = Color(0.60, 0.48, 0.28, 1.0)
	bar_style.set_border_width_all(2)
	bar_style.set_corner_radius_all(6)
	_bar_bg.add_theme_stylebox_override("panel", bar_style)
	col.add_child(_bar_bg)

	_bar_sweet = ColorRect.new()
	_bar_sweet.color = Color(0.24, 0.68, 0.34, 0.75)
	_bar_sweet.position = Vector2(300, 4)
	_bar_sweet.size = Vector2(160, 54)
	_bar_bg.add_child(_bar_sweet)

	_bar_cursor = ColorRect.new()
	_bar_cursor.color = Color(1.0, 0.88, 0.32, 1.0)
	_bar_cursor.position = Vector2(10, 2)
	_bar_cursor.size = Vector2(16, 58)
	_bar_bg.add_child(_bar_cursor)

	_feedback_lbl = _make_label("", 19, Color(0.86, 0.92, 0.68))
	col.add_child(_feedback_lbl)

	# Large single action button for Palus & Conditioning (>= 96px tall for touch)
	_single_btn = _make_button("STRIKE POST!", Vector2(440, 104), 26)
	_single_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_single_btn.button_down.connect(_on_single_down)
	_single_btn.button_up.connect(_on_single_up)
	col.add_child(_single_btn)

	# 3 large counter buttons for Doctor-Led Tactical Sparring (>= 96px tall)
	_sparring_row = HBoxContainer.new()
	_sparring_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_sparring_row.add_theme_constant_override("separation", 14)
	_sparring_row.visible = false
	col.add_child(_sparring_row)
	var sp_labels := ["PARRY HIGH", "STEP & THRUST", "BREAK GUARD"]
	for i in 3:
		var b := _make_button(sp_labels[i], Vector2(246, 104), 20)
		var idx := i
		b.pressed.connect(func() -> void: _on_sparring_pick(idx))
		_sparring_btns.append(b)
		_sparring_row.add_child(b)


func start_drill(drill_id: String, seed_val: int = 0) -> void:
	if seed_val != 0:
		_rng.seed = seed_val
	else:
		_rng.randomize()
	_drill_id = drill_id if LT.DRILL_SPECS.has(drill_id) else "palus"
	_active = true
	_round = 0
	_round_scores.clear()
	_holding = false
	_feedback_lbl.text = ""
	var latin := Terminology.use_latin()
	var spec: Dictionary = LT.DRILL_SPECS[_drill_id]
	_title_lbl.text = str(spec["name_la"] if latin else spec["name_en"]).to_upper()
	_subtitle_lbl.text = str(spec["desc_la"] if latin else spec["desc_en"])
	_cancel_btn.text = "Abscede" if latin else "Cancel"

	if _drill_id == "sparring":
		_single_btn.visible = false
		_sparring_row.visible = true
		var labels_la := ["PARARE ALTE", "ICTUS INFERIOR", "FRANGE SCUTUM"]
		var labels_en := ["PARRY HIGH", "STEP & THRUST", "BREAK GUARD"]
		for i in 3:
			_sparring_btns[i].text = labels_la[i] if latin else labels_en[i]
	elif _drill_id == "conditioning":
		_single_btn.visible = true
		_sparring_row.visible = false
		_single_btn.text = "TENE ET REMITTE" if latin else "HOLD & RELEASE IN GREEN"
	else:
		_single_btn.visible = true
		_sparring_row.visible = false
		_single_btn.text = "FERI PALUM!" if latin else "STRIKE POST!"

	visible = true
	_setup_round()


func _setup_round() -> void:
	var latin := Terminology.use_latin()
	_round_lbl.text = ("%s %d / %d" % ["Ordo" if latin else "Rep", _round + 1, TOTAL_ROUNDS])
	if _drill_id == "palus":
		_cursor = 0.05
		_cursor_dir = 1.0
		_cursor_speed = 1.05 + 0.16 * float(_round)
		_sweet_center = _rng.randf_range(0.32, 0.72)
		_sweet_half = 0.11
		var targets_en := ["HIGH HEAD STRIKE", "MID SHIELD FEINT", "LOW LEG CUT"]
		var targets_la := ["ICTUS AD CAPUT", "FICTIO AD SCUTUM", "ICTUS AD CRUS"]
		var t_idx := _rng.randi_range(0, 2)
		_prompt_lbl.text = ("Signum: %s — Feri in zona viridi!" if latin else "Target: %s — Tap STRIKE in the green zone!") % [
			targets_la[t_idx] if latin else targets_en[t_idx]
		]
	elif _drill_id == "conditioning":
		_pace = 0.0
		_holding = false
		_zone_min = _rng.randf_range(0.55, 0.68)
		_zone_max = minf(0.92, _zone_min + 0.20)
		_prompt_lbl.text = "Tene puga ut onus tollas, remitte in zona viridi." if latin else "Hold the button to lift the halteres, release inside the green endurance band!"
	else:
		_expected_counter = _rng.randi_range(0, 2)
		_exchange_limit = maxf(1.5, 2.5 - 0.18 * float(_round))
		_exchange_timer = _exchange_limit
		var tells_en := [
			"Doctor calls: Partner raises blade HIGH — Parry High!",
			"Doctor calls: Partner lunges LOW — Step & Thrust!",
			"Doctor calls: Partner locks SHIELD wall — Break Guard!",
		]
		var tells_la := [
			"Doctor clamat: Socius gladium ALTE tollit — Parare Alte!",
			"Doctor clamat: Socius INFERIUS petit — Ictus Inferior!",
			"Doctor clamat: Socius SCUTUM claudit — Frange Scutum!",
		]
		_prompt_lbl.text = tells_la[_expected_counter] if latin else tells_en[_expected_counter]
	_update_bar_visuals()


func _process(delta: float) -> void:
	if not _active or not visible:
		return
	if _drill_id == "palus":
		_cursor += _cursor_dir * _cursor_speed * delta
		if _cursor >= 0.98:
			_cursor = 0.98
			_cursor_dir = -1.0
		elif _cursor <= 0.02:
			_cursor = 0.02
			_cursor_dir = 1.0
		_update_bar_visuals()
	elif _drill_id == "conditioning":
		if _holding:
			_pace = minf(1.0, _pace + (0.72 + 0.08 * float(_round)) * delta)
		else:
			_pace = maxf(0.0, _pace - 0.45 * delta)
		_update_bar_visuals()
	elif _drill_id == "sparring":
		_exchange_timer -= delta
		if _exchange_timer <= 0.0:
			_record_round_score(0.15, "Too slow! Guard opened." if not Terminology.use_latin() else "Nimis tarde!")
		else:
			_update_bar_visuals()


func _update_bar_visuals() -> void:
	var w := maxf(200.0, _bar_bg.size.x if _bar_bg.size.x > 10.0 else _bar_bg.custom_minimum_size.x)
	var h := maxf(40.0, _bar_bg.size.y if _bar_bg.size.y > 10.0 else _bar_bg.custom_minimum_size.y)
	if _drill_id == "palus":
		var sx := clampf(_sweet_center - _sweet_half, 0.0, 1.0) * w
		var sw := clampf(_sweet_half * 2.0, 0.05, 1.0) * w
		_bar_sweet.position = Vector2(sx, 4)
		_bar_sweet.size = Vector2(sw, h - 8)
		_bar_sweet.color = Color(0.24, 0.68, 0.34, 0.78)
		_bar_cursor.position = Vector2(clampf(_cursor, 0.0, 0.98) * (w - 16.0), 2)
		_bar_cursor.size = Vector2(16, h - 4)
	elif _drill_id == "conditioning":
		var sx := _zone_min * w
		var sw := (_zone_max - _zone_min) * w
		_bar_sweet.position = Vector2(sx, 4)
		_bar_sweet.size = Vector2(sw, h - 8)
		_bar_sweet.color = Color(0.24, 0.68, 0.34, 0.78)
		_bar_cursor.position = Vector2(4, 6)
		_bar_cursor.size = Vector2(maxf(8.0, _pace * (w - 8.0)), h - 12)
	else:
		var ratio := clampf(_exchange_timer / maxf(0.1, _exchange_limit), 0.0, 1.0)
		_bar_sweet.position = Vector2(4, 4)
		_bar_sweet.size = Vector2((w - 8.0) * ratio, h - 8)
		_bar_sweet.color = Color(0.84, 0.54, 0.20, 0.85) if ratio > 0.35 else Color(0.85, 0.24, 0.20, 0.90)
		_bar_cursor.size = Vector2(0, 0)


func _on_single_down() -> void:
	if not _active:
		return
	if _drill_id == "palus":
		var dist := absf(_cursor - _sweet_center)
		var sc := 0.25
		var msg := "Glancing blow"
		if dist <= _sweet_half * 0.65:
			sc = 1.0
			msg = "Dead-center strike!"
		elif dist <= _sweet_half * 1.35:
			sc = 0.72
			msg = "Solid wood impact"
		_record_round_score(sc, msg)
	elif _drill_id == "conditioning":
		_holding = true


func _on_single_up() -> void:
	if not _active or _drill_id != "conditioning" or not _holding:
		return
	_holding = false
	var sc := 0.30
	var msg := "Off pace"
	if _pace >= _zone_min and _pace <= _zone_max:
		sc = 1.0
		msg = "Perfect steady pace!"
	elif _pace >= _zone_min - 0.14 and _pace <= _zone_max + 0.10:
		sc = 0.68
		msg = "Solid rep"
	elif _pace > _zone_max + 0.10:
		sc = 0.40
		msg = "Over-pushed!"
	_record_round_score(sc, msg)


func _on_sparring_pick(choice: int) -> void:
	if not _active or _drill_id != "sparring":
		return
	if choice == _expected_counter:
		var speed_bonus := clampf(_exchange_timer / maxf(0.1, _exchange_limit), 0.0, 1.0)
		var sc := clampf(0.65 + 0.35 * speed_bonus, 0.65, 1.0)
		_record_round_score(sc, "Clean counter! Doctor nods.")
	else:
		_record_round_score(0.20, "Wrong read — took a wooden blow.")


func _record_round_score(sc: float, feedback: String) -> void:
	_round_scores.append(clampf(sc, 0.0, 1.0))
	_feedback_lbl.text = feedback
	_round += 1
	if _round >= TOTAL_ROUNDS:
		var total := 0.0
		for v in _round_scores:
			total += v
		var final_score := snappedf(total / float(_round_scores.size()), 0.01)
		_active = false
		visible = false
		drill_completed.emit(_drill_id, final_score)
	else:
		_setup_round()


func _on_cancel() -> void:
	_active = false
	visible = false
	drill_cancelled.emit()


func _make_label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _make_button(text: String, min_size: Vector2, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.24, 0.16, 0.10, 0.96)
	normal.border_color = Color(0.80, 0.64, 0.30, 1.0)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.32, 0.22, 0.12, 0.98)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_color_override("font_color", Color(0.98, 0.92, 0.78))
	return b

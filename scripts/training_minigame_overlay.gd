class_name TrainingMinigameOverlay
extends Control
## Sprint 9 (Job 61) & Sprint 10 (Job 68): Touch-friendly interactive Ludus
## courtyard training mini-games.
## Supports:
##   1. "palus"        — Palus Post Strike Drill (5 timing strikes on sweeping bar)
##   2. "conditioning" — Conditioning & Heavy Load Drill (5 target-zone pace reps)
##   3. "sparring"     — Doctor-Led Tactical Sparring (5 counter-read exchanges)
## Job 68 guarantees:
##   - Anchored PRESET_FULL_RECT with clip_contents = true and custom_minimum_size = Vector2.ZERO
##     so opening/running a drill NEVER mutates or stretches the parent LudusScreen container.
##   - Card is dynamically clamped inside 1280x720 and 1566x720 (and any smaller viewport),
##     with a pinned header keeping Cancel / Back (>= 96px touch target) always reachable.
##   - Body sits inside a ScrollContainer fallback so short viewports never clip action buttons.
##   - Finishing or cancelling cleanly releases input/focus and emits drill_completed / drill_cancelled.

signal drill_completed(drill_id: String, score: float)
signal drill_cancelled()

const LT = preload("res://scripts/ludus_training.gd")
const TOTAL_ROUNDS := 5
## Job 83: Approved animated Option 3 pixel-art training strips (480x270 per frame).
const ANIM_FRAME_W := 480
const ANIM_FRAME_H := 270
const ANIM_SPECS := {
	"palus": {
		"path": "res://assets/art/training/training_palus_strip.png",
		"frames": 8,
		"frame_time": 0.125,
	},
	"conditioning": {
		"path": "res://assets/art/training/training_conditioning_strip.png",
		"frames": 8,
		"frame_time": 0.20,
	},
	"sparring": {
		"path": "res://assets/art/training/training_sparring_strip.png",
		"frames": 6,
		"frame_time": 0.20,
	},
}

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

# Job 83 animated scene state
var _anim_stage: TextureRect
var _anim_atlas: AtlasTexture
var _anim_time := 0.0
var _anim_frame := 0
var _anim_frame_count := 8
var _anim_frame_time := 0.125
static var _anim_tex_cache: Dictionary = {}

# UI nodes
var _card: PanelContainer
var _body_scroll: ScrollContainer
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
	# Job 78: _ready() runs after entering the tree. Changing anchors alone keeps
	# the initial zero size, so clip_contents hides the drill and blocks its input.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	custom_minimum_size = Vector2.ZERO
	clip_contents = true
	z_index = 60
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	_build_ui()
	resized.connect(_clamp_card_to_viewport)
	_clamp_card_to_viewport()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.01, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var safe_margin := MarginContainer.new()
	safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe_margin.add_theme_constant_override("margin_left", 24)
	safe_margin.add_theme_constant_override("margin_right", 24)
	safe_margin.add_theme_constant_override("margin_top", 18)
	safe_margin.add_theme_constant_override("margin_bottom", 18)
	safe_margin.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(safe_margin)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_STOP
	safe_margin.add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(760, 440)
	_card.clip_contents = true
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.08, 0.06, 0.98)
	style.border_color = Color(0.76, 0.60, 0.28, 1.0)
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	_card.add_theme_stylebox_override("panel", style)
	center.add_child(_card)

	var outer_col := VBoxContainer.new()
	outer_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_col.add_theme_constant_override("separation", 10)
	_card.add_child(outer_col)

	# Pinned top header: Cancel / Back button (>= 96x96 touch target) is ALWAYS visible
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	outer_col.add_child(hdr)

	_title_lbl = _make_label("PALUS POST STRIKE DRILL", 24, Color(0.98, 0.84, 0.42))
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.add_child(_title_lbl)

	_cancel_btn = _make_button("Cancel / Back", Vector2(168, 96), 18)
	_cancel_btn.pressed.connect(_on_cancel)
	hdr.add_child(_cancel_btn)

	# Scrollable body so short phone viewports never push action controls off-screen
	_body_scroll = ScrollContainer.new()
	_body_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer_col.add_child(_body_scroll)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	_body_scroll.add_child(col)

	# Job 83: Crisp nearest-neighbour animated Option 3 training scene stage (480x270)
	var stage_frame := PanelContainer.new()
	stage_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_frame.custom_minimum_size = Vector2(0, 176)
	stage_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stage_style := StyleBoxFlat.new()
	stage_style.bg_color = Color(0.06, 0.05, 0.04, 1.0)
	stage_style.border_color = Color(0.66, 0.52, 0.28, 0.9)
	stage_style.set_border_width_all(2)
	stage_style.set_corner_radius_all(4)
	stage_style.set_content_margin_all(2)
	stage_frame.add_theme_stylebox_override("panel", stage_style)
	col.add_child(stage_frame)

	_anim_atlas = AtlasTexture.new()
	_anim_atlas.region = Rect2(0, 0, ANIM_FRAME_W, ANIM_FRAME_H)
	_anim_stage = TextureRect.new()
	_anim_stage.texture = _anim_atlas
	_anim_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim_stage.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_anim_stage.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_anim_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_anim_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_anim_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_frame.add_child(_anim_stage)

	_subtitle_lbl = _make_label("", 16, Color(0.88, 0.82, 0.72))
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_subtitle_lbl)

	_round_lbl = _make_label("Strike 1 / 5", 19, Color(0.94, 0.86, 0.62))
	col.add_child(_round_lbl)

	_prompt_lbl = _make_label("", 20, Color(1.0, 0.96, 0.86))
	_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_prompt_lbl)

	# Interactive timing / pace bar
	_bar_bg = Panel.new()
	_bar_bg.custom_minimum_size = Vector2(0, 58)
	_bar_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color(0.18, 0.14, 0.11, 1.0)
	bar_style.border_color = Color(0.60, 0.48, 0.28, 1.0)
	bar_style.set_border_width_all(2)
	bar_style.set_corner_radius_all(6)
	_bar_bg.add_theme_stylebox_override("panel", bar_style)
	col.add_child(_bar_bg)

	_bar_sweet = ColorRect.new()
	_bar_sweet.color = Color(0.24, 0.68, 0.34, 0.75)
	_bar_sweet.position = Vector2(260, 4)
	_bar_sweet.size = Vector2(150, 50)
	_bar_bg.add_child(_bar_sweet)

	_bar_cursor = ColorRect.new()
	_bar_cursor.color = Color(1.0, 0.88, 0.32, 1.0)
	_bar_cursor.position = Vector2(10, 2)
	_bar_cursor.size = Vector2(16, 54)
	_bar_bg.add_child(_bar_cursor)

	_feedback_lbl = _make_label("", 18, Color(0.86, 0.92, 0.68))
	col.add_child(_feedback_lbl)

	# Large single action button for Palus & Conditioning (>= 96px tall for touch)
	_single_btn = _make_button("STRIKE POST!", Vector2(420, 100), 24)
	_single_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_single_btn.button_down.connect(_on_single_down)
	_single_btn.button_up.connect(_on_single_up)
	col.add_child(_single_btn)

	# 3 large counter buttons for Doctor-Led Tactical Sparring (>= 96px tall)
	_sparring_row = HBoxContainer.new()
	_sparring_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_sparring_row.add_theme_constant_override("separation", 12)
	_sparring_row.visible = false
	col.add_child(_sparring_row)
	var sp_labels := ["PARRY HIGH", "STEP & THRUST", "BREAK GUARD"]
	for i in 3:
		var b := _make_button(sp_labels[i], Vector2(220, 100), 19)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		b.pressed.connect(func() -> void: _on_sparring_pick(idx))
		_sparring_btns.append(b)
		_sparring_row.add_child(b)


func _clamp_card_to_viewport() -> void:
	if _card == null:
		return
	var parent_ctl := get_parent() as Control
	if parent_ctl != null and parent_ctl.size.x > 1.0 and parent_ctl.size.y > 1.0:
		if not position.is_equal_approx(Vector2.ZERO) or not size.is_equal_approx(parent_ctl.size):
			set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vp := size
	if vp.x <= 1.0 or vp.y <= 1.0:
		var r := get_viewport_rect().size
		vp = r if (r.x > 1.0 and r.y > 1.0) else Vector2(1280.0, 720.0)
	var max_w := clampf(vp.x - 48.0, 320.0, 860.0)
	var max_h := clampf(vp.y - 36.0, 320.0, 620.0)
	_card.custom_minimum_size = Vector2(max_w, max_h)
	_card.size = Vector2(max_w, max_h)


func get_card() -> PanelContainer:
	return _card


func get_cancel_button() -> Button:
	return _cancel_btn


func get_action_button() -> Button:
	return _single_btn


func get_sparring_buttons() -> Array[Button]:
	return _sparring_btns


func get_animation_stage() -> TextureRect:
	return _anim_stage


func get_animation_frame() -> int:
	return _anim_frame


static func get_animation_strip_path(drill_id: String) -> String:
	var key := drill_id if ANIM_SPECS.has(drill_id) else "palus"
	return str(ANIM_SPECS[key]["path"])


func _load_drill_animation(drill_id: String) -> void:
	var key := drill_id if ANIM_SPECS.has(drill_id) else "palus"
	var spec: Dictionary = ANIM_SPECS[key]
	var strip_path := str(spec["path"])
	_anim_frame_count = maxi(1, int(spec["frames"]))
	_anim_frame_time = maxf(0.05, float(spec["frame_time"]))
	_anim_time = 0.0
	_anim_frame = 0
	var tex: Texture2D = _anim_tex_cache.get(strip_path, null)
	if tex == null and ResourceLoader.exists(strip_path):
		tex = load(strip_path) as Texture2D
		_anim_tex_cache[strip_path] = tex
	if _anim_atlas != null:
		_anim_atlas.atlas = tex
		_anim_atlas.region = Rect2(0, 0, ANIM_FRAME_W, ANIM_FRAME_H)


func is_drill_active() -> bool:
	return _active and visible


func _unhandled_input(event: InputEvent) -> void:
	if not _active or not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_on_cancel()
		get_viewport().set_input_as_handled()


func start_drill(drill_id: String, seed_val: int = 0) -> void:
	if seed_val != 0:
		_rng.seed = seed_val
	else:
		_rng.randomize()
	_drill_id = drill_id if LT.DRILL_SPECS.has(drill_id) else "palus"
	_load_drill_animation(_drill_id)
	_active = true
	_round = 0
	_round_scores.clear()
	_holding = false
	_feedback_lbl.text = ""
	var latin := Terminology.use_latin()
	var spec: Dictionary = LT.DRILL_SPECS[_drill_id]
	_title_lbl.text = str(spec["name_la"] if latin else spec["name_en"]).to_upper()
	_subtitle_lbl.text = str(spec["desc_la"] if latin else spec["desc_en"])
	_cancel_btn.text = "Abire / Back" if latin else "Cancel / Back"
	if _body_scroll != null:
		_body_scroll.scroll_vertical = 0
	_setup_round()
	_clamp_card_to_viewport()
	visible = true
	move_to_front()
	_update_bar_visuals()


func _setup_round() -> void:
	var latin := Terminology.use_latin()
	_round_lbl.text = ("Round %d / %d" if not latin else "Orbis %d / %d") % [_round + 1, TOTAL_ROUNDS]
	if _drill_id == "palus":
		_bar_bg.visible = true
		_single_btn.visible = true
		_sparring_row.visible = false
		_single_btn.text = "FERI PALUM!" if latin else "STRIKE POST!"
		_cursor = 0.05
		_cursor_dir = 1.0
		_cursor_speed = 1.05 + 0.14 * float(_round)
		_sweet_center = _rng.randf_range(0.32, 0.72)
		_sweet_half = maxf(0.08, 0.13 - 0.01 * float(_round))
		_prompt_lbl.text = "Tap STRIKE POST when the gold marker enters the green target zone."
	elif _drill_id == "conditioning":
		_bar_bg.visible = true
		_single_btn.visible = true
		_sparring_row.visible = false
		_single_btn.text = "HOLD & RELEASE IN GREEN"
		_pace = 0.05
		_holding = false
		_zone_min = _rng.randf_range(0.52, 0.66)
		_zone_max = minf(0.92, _zone_min + 0.20)
		_prompt_lbl.text = "Press and HOLD to lift halteres into the green zone, then RELEASE."
	else:
		_bar_bg.visible = true
		_single_btn.visible = false
		_sparring_row.visible = true
		_expected_counter = _rng.randi_range(0, 2)
		_exchange_limit = maxf(1.6, 2.5 - 0.15 * float(_round))
		_exchange_timer = _exchange_limit
		var cues := [
			"Partner swings HIGH with wooden rudis — PARRY HIGH!",
			"Partner over-commits wide — STEP & THRUST!",
			"Partner hides behind wicker cratis — BREAK GUARD!",
		]
		_prompt_lbl.text = cues[_expected_counter]
	_update_bar_visuals()


func _process(delta: float) -> void:
	if not _active or not visible:
		return
	if _anim_atlas != null and _anim_atlas.atlas != null:
		_anim_time += delta
		var next_frame := int(_anim_time / _anim_frame_time) % _anim_frame_count
		if next_frame != _anim_frame:
			_anim_frame = next_frame
			_anim_atlas.region = Rect2(_anim_frame * ANIM_FRAME_W, 0, ANIM_FRAME_W, ANIM_FRAME_H)
	if _drill_id == "palus":
		_cursor += _cursor_dir * _cursor_speed * delta
		if _cursor >= 1.0:
			_cursor = 1.0
			_cursor_dir = -1.0
		elif _cursor <= 0.0:
			_cursor = 0.0
			_cursor_dir = 1.0
		_update_bar_visuals()
	elif _drill_id == "conditioning":
		if _holding:
			_pace = clampf(_pace + 0.72 * delta, 0.0, 1.0)
		else:
			_pace = clampf(_pace - 0.45 * delta, 0.0, 1.0)
		_update_bar_visuals()
	elif _drill_id == "sparring":
		_exchange_timer -= delta
		if _exchange_timer <= 0.0:
			_record_round_score(0.15, "Too slow — doctor shouts 'Guard up!'")
		else:
			_update_bar_visuals()


func _update_bar_visuals() -> void:
	var w := _bar_bg.size.x if _bar_bg.size.x > 40.0 else 700.0
	if _drill_id == "palus":
		var left := clampf(_sweet_center - _sweet_half, 0.0, 1.0) * w
		var width := clampf(_sweet_half * 2.0, 0.05, 1.0) * w
		_bar_sweet.position = Vector2(left, 4)
		_bar_sweet.size = Vector2(width, 50)
		_bar_cursor.position = Vector2(clampf(_cursor * w - 8.0, 2.0, w - 18.0), 2)
		_bar_cursor.size = Vector2(16, 54)
	elif _drill_id == "conditioning":
		_bar_sweet.position = Vector2(_zone_min * w, 4)
		_bar_sweet.size = Vector2((_zone_max - _zone_min) * w, 50)
		_bar_cursor.position = Vector2(2, 6)
		_bar_cursor.size = Vector2(maxf(8.0, _pace * (w - 4.0)), 46)
	else:
		_bar_sweet.position = Vector2(0, 4)
		_bar_sweet.size = Vector2(0, 50)
		var frac := clampf(_exchange_timer / maxf(0.1, _exchange_limit), 0.0, 1.0)
		_bar_cursor.position = Vector2(2, 6)
		_bar_cursor.size = Vector2(maxf(4.0, frac * (w - 4.0)), 46)


func _on_single_down() -> void:
	if not _active:
		return
	if _drill_id == "palus":
		var dist := absf(_cursor - _sweet_center)
		var sc := 0.25
		var msg := "Glancing blow."
		if dist <= _sweet_half * 0.45:
			sc = 1.0
			msg = "Masterwork strike! Clean timber crack."
		elif dist <= _sweet_half:
			sc = 0.78
			msg = "Solid strike on the palus."
		elif dist <= _sweet_half * 1.8:
			sc = 0.48
			msg = "Off-center hit."
		_record_round_score(sc, msg)
	elif _drill_id == "conditioning":
		_holding = true


func _on_single_up() -> void:
	if not _active or _drill_id != "conditioning" or not _holding:
		return
	_holding = false
	var sc := 0.25
	var msg := "Under-paced rep."
	if _pace >= _zone_min and _pace <= _zone_max:
		var mid := (_zone_min + _zone_max) * 0.5
		var d := absf(_pace - mid) / maxf(0.01, (_zone_max - _zone_min) * 0.5)
		sc = clampf(1.0 - 0.22 * d, 0.75, 1.0)
		msg = "Strong hordearii rep!"
	elif _pace >= _zone_min - 0.12 and _pace <= _zone_max + 0.10:
		sc = 0.55
		msg = "Decent effort."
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


func _close_cleanly() -> void:
	_active = false
	_holding = false
	visible = false
	var focus_owner := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
	if focus_owner != null and is_ancestor_of(focus_owner):
		focus_owner.release_focus()


func _record_round_score(sc: float, feedback: String) -> void:
	_round_scores.append(clampf(sc, 0.0, 1.0))
	_feedback_lbl.text = feedback
	_round += 1
	if _round >= TOTAL_ROUNDS:
		var total := 0.0
		for v in _round_scores:
			total += v
		var final_score := snappedf(total / float(_round_scores.size()), 0.01)
		_close_cleanly()
		drill_completed.emit(_drill_id, final_score)
	else:
		_setup_round()


func _on_cancel() -> void:
	_close_cleanly()
	drill_cancelled.emit()


func _make_label(text: String, size_px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size_px)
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

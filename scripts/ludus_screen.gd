class_name LudusScreen
extends Control
## Phase 1 (Job 9): Capua Ludus management screen & post-bout career result
## screen. Fits cleanly within 1280 x 720 with large, touch-friendly buttons.

signal action_requested(action_id: String)
signal enter_arena_pressed
signal return_to_ludus_pressed
signal new_career_pressed
signal back_to_title_pressed

var _ludus_view: Control
var _result_view: Control

# Ludus view widgets.
var _header_label: Label
var _status_label: Label
var _stats_label: Label
var _bout_label: Label
var _actions_label: Label
var _log_label: Label
var _action_buttons: Dictionary = {}
var _enter_arena_button: Button
var _title_button: Button

# Career result view widgets.
var _res_title_label: Label
var _res_body_label: Label
var _res_primary_button: Button
var _res_secondary_button: Button
var _last_outcome := "win"


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func _ready() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.05, 0.03, 0.02, 0.86)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_ludus_view = _build_ludus_view()
	_result_view = _build_result_view()
	add_child(_ludus_view)
	add_child(_result_view)
	_ludus_view.visible = false
	_result_view.visible = false


func show_ludus(career: CareerState) -> void:
	visible = true
	_ludus_view.visible = true
	_result_view.visible = false
	refresh(career)
	_enter_arena_button.grab_focus()


func show_career_result(career: CareerState, outcome: Dictionary) -> void:
	visible = true
	_ludus_view.visible = false
	_result_view.visible = true
	_last_outcome = str(outcome.get("outcome", "win"))
	var opp_name := str(outcome.get("opponent_name", "Opponent"))

	match _last_outcome:
		"win":
			_res_title_label.text = "VICTORY IN CAPUA"
			_res_title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
			var clean_note := " (Clean victory +5 Fame)" if bool(outcome.get("clean_win", false)) else ""
			_res_body_label.text = (
				"You defeated %s!

" +
				"Purse: +%d Denarii   |   Fame: +%d%s
" +
				"Remaining Health: %d / 100   |   Gear Wear: -%d%% (now %d%%)

" +
				"Next up: Week %d · Bout %d / %d"
			) % [
				opp_name,
				int(outcome.get("purse", 0)),
				int(outcome.get("fame_gain", 0)),
				clean_note,
				int(outcome.get("remaining_hp", 0)),
				int(outcome.get("gear_wear", 0)),
				int(round(career.gear_condition)),
				career.week,
				career.bout_number,
				CareerState.TOTAL_BOUTS,
			]
			_res_primary_button.text = "Return to Ludus"
			_res_secondary_button.visible = false
		"missio":
			_res_title_label.text = "MISSIO — SPARED BY THE CROWD"
			_res_title_label.add_theme_color_override("font_color", Color(0.95, 0.72, 0.42))
			_res_body_label.text = (
				"You fell to %s, yet the crowd waved for mercy.

" +
				"Spared with heavy wounds: %d / 100 HP   |   +%d Fame
" +
				"Gear Wear: -%d%% (now %d%%)

" +
				"Return to the Capua ludus to heal and face Bout %d again."
			) % [
				opp_name,
				int(outcome.get("remaining_hp", 25)),
				int(outcome.get("fame_gain", 2)),
				int(outcome.get("gear_wear", 0)),
				int(round(career.gear_condition)),
				career.bout_number,
			]
			_res_primary_button.text = "Return to Ludus"
			_res_secondary_button.visible = false
		"dead":
			_res_title_label.text = "FALLEN IN THE SAND"
			_res_title_label.add_theme_color_override("font_color", Color(0.90, 0.35, 0.32))
			_res_body_label.text = (
				"%s

" +
				"Gladiator: %s   |   Weeks Survived: %d
" +
				"Record: %d Wins, %d Losses (%d Missio)
" +
				"Fame Earned: %d   |   Peculium: %d Denarii

" +
				"The sand drinks another name in Capua."
			) % [
				str(outcome.get("cause_of_death", "Slain in the arena.")),
				Fighter.class_name_of(career.player_kind),
				career.week,
				career.wins,
				career.losses,
				career.missio_count,
				career.fame,
				career.denarii,
			]
			_res_primary_button.text = "New Career"
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
		"freed":
			_res_title_label.text = "RUDIS AWARDED — FREE GLADIATOR"
			_res_title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
			_res_body_label.text = (
				"You conquered %s and the editor placed the wooden Rudis in your hand!

" +
				"Class: %s   |   Weeks in Capua: %d
" +
				"Record: %d Wins, %d Losses (%d Missio)
" +
				"Total Fame: %d   |   Peculium Saved: %d Denarii
" +
				"Final Gear: %s (%d%%)

" +
				"You leave the Capua ludus a free fighter."
			) % [
				opp_name,
				Fighter.class_name_of(career.player_kind),
				career.week,
				career.wins,
				career.losses,
				career.missio_count,
				career.fame,
				career.denarii,
				career.gear_tier_name(),
				int(round(career.gear_condition)),
			]
			_res_primary_button.text = "New Career"
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
	_res_primary_button.grab_focus()


func hide_screen() -> void:
	visible = false
	_ludus_view.visible = false
	_result_view.visible = false


func is_ludus_visible() -> bool:
	return visible and _ludus_view.visible


func is_career_result_visible() -> bool:
	return visible and _result_view.visible


func get_ludus_root() -> Control:
	return _ludus_view


func get_result_root() -> Control:
	return _result_view


func get_action_button(action_id: String) -> Button:
	return _action_buttons.get(action_id, null)


func get_enter_arena_button() -> Button:
	return _enter_arena_button


func refresh(career: CareerState) -> void:
	var spec := career.current_bout_spec()
	_header_label.text = "CAPUA LUDUS · 73 BC · WEEK %d · BOUT %d / %d" % [
		career.week, career.bout_number, CareerState.TOTAL_BOUTS]
	_status_label.text = (
		"%s
" +
		"HP: %d / 100   |   Fame: %d   |   Denarii: %d
" +
		"Gear: %s (%d%%)%s"
	) % [
		Fighter.class_name_of(career.player_kind),
		int(round(career.health)),
		career.fame,
		career.denarii,
		career.gear_tier_name(),
		int(round(career.gear_condition)),
		"  [WORN!]" if career.gear_condition < CareerState.WEAR_THRESHOLD else "",
	]
	_stats_label.text = "Training (Layer 1):  STR %+d%%   |   END %+d%%   |   SKL %+d%%" % [
		int(round(career.strength_bonus * 100.0)),
		int(round(career.endurance_bonus * 100.0)),
		int(round(career.skill_bonus * 100.0)),
	]
	_bout_label.text = (
		"NEXT BOUT: %s %s
" +
		"Purse: %d Denarii   |   Fame: +%d   |   Missio if defeated: %d%%"
	) % [
		career.opponent_rank,
		Fighter.class_name_of(career.opponent_kind),
		int(spec["purse"]),
		int(spec["fame"]),
		int(round(career.missio_survival_chance() * 100.0)),
	]
	_actions_label.text = "Ludus Actions Left: %d / %d" % [career.actions_left, CareerState.ACTIONS_PER_WEEK]
	_log_label.text = career.last_log

	var btn_str: Button = _action_buttons["train_strength"]
	btn_str.text = "Train Strength
+4% STR (Free)"
	btn_str.disabled = not career.can_train("strength")

	var btn_end: Button = _action_buttons["train_endurance"]
	btn_end.text = "Train Endurance
+4% END (Free)"
	btn_end.disabled = not career.can_train("endurance")

	var btn_skl: Button = _action_buttons["train_skill"]
	btn_skl.text = "Train Skill
+4% SKL (Free)"
	btn_skl.disabled = not career.can_train("skill")

	var btn_rest: Button = _action_buttons["rest"]
	if career.will_use_medicus():
		btn_rest.text = "Medicus
+50 HP (%dd)" % CareerState.MEDICUS_COST
	else:
		btn_rest.text = "Rest
+25 HP (Free)"
	btn_rest.disabled = not career.can_rest_or_heal()

	var btn_rep: Button = _action_buttons["repair"]
	btn_rep.text = "Repair Gear
To 100%% (%dd)" % CareerState.REPAIR_COST
	btn_rep.disabled = not career.can_repair_gear()

	var btn_upg: Button = _action_buttons["upgrade"]
	var upg_cost := career.next_upgrade_cost()
	if upg_cost > 0:
		btn_upg.text = "Upgrade Gear
-> %s (%dd)" % [career.next_upgrade_name(), upg_cost]
	else:
		btn_upg.text = "Upgrade Gear
Fine Forged (Max)"
	btn_upg.disabled = not career.can_upgrade_gear()


func _build_ludus_view() -> Control:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)

	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 14)
	margin.add_child(root_col)

	# Header bar.
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	root_col.add_child(top_bar)

	_header_label = _make_label("CAPUA LUDUS · 73 BC", 32, Color(0.96, 0.82, 0.42))
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(_header_label)

	_title_button = _make_styled_button("Title", Vector2(140, 48), 22)
	_title_button.pressed.connect(func() -> void: back_to_title_pressed.emit())
	top_bar.add_child(_title_button)

	# Two-column content.
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(columns)

	# Left column: fighter status + upcoming bout.
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.0
	left_col.add_theme_constant_override("separation", 14)
	columns.add_child(left_col)

	var status_panel := _make_card()
	left_col.add_child(status_panel)
	var status_box := VBoxContainer.new()
	status_box.add_theme_constant_override("separation", 10)
	status_panel.add_child(status_box)
	status_box.add_child(_make_left_label("YOUR GLADIATOR", 20, Color(0.88, 0.72, 0.40)))
	_status_label = _make_left_label("", 22, Color.WHITE)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_box.add_child(_status_label)
	_stats_label = _make_left_label("", 19, Color(0.86, 0.90, 0.94))
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_box.add_child(_stats_label)

	var bout_panel := _make_card()
	left_col.add_child(bout_panel)
	var bout_box := VBoxContainer.new()
	bout_box.add_theme_constant_override("separation", 8)
	bout_panel.add_child(bout_box)
	bout_box.add_child(_make_left_label("SCHEDULED BOUT (REALISTIC PAIRING)", 20, Color(0.95, 0.62, 0.45)))
	_bout_label = _make_left_label("", 21, Color.WHITE)
	_bout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bout_box.add_child(_bout_label)

	var log_panel := _make_card()
	log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_child(log_panel)
	_log_label = _make_left_label("", 20, Color(0.95, 0.88, 0.68))
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_panel.add_child(_log_label)

	# Right column: 2x3 Ludus actions + Enter Arena CTA.
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.15
	right_col.add_theme_constant_override("separation", 14)
	columns.add_child(right_col)

	_actions_label = _make_left_label("Ludus Actions Left: 2 / 2", 26, Color(0.96, 0.84, 0.46))
	right_col.add_child(_actions_label)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_child(grid)

	for id in ["train_strength", "train_endurance", "train_skill", "rest", "repair", "upgrade"]:
		var btn := _make_styled_button(id, Vector2(240, 96), 20)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void: action_requested.emit(id))
		_action_buttons[id] = btn
		grid.add_child(btn)

	_enter_arena_button = _make_styled_button("ENTER ARENA", Vector2(420, 74), 32,
		Color(0.55, 0.16, 0.10, 0.96), Color(0.96, 0.78, 0.36, 1.0))
	_enter_arena_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enter_arena_button.pressed.connect(func() -> void: enter_arena_pressed.emit())
	right_col.add_child(_enter_arena_button)

	return margin


func _build_result_view() -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)

	var card := _make_card()
	card.custom_minimum_size = Vector2(860, 440)
	center.add_child(card)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 22)
	card.add_child(col)

	_res_title_label = _make_label("VICTORY IN CAPUA", 48, Color(1.0, 0.85, 0.35))
	col.add_child(_res_title_label)

	_res_body_label = _make_label("", 24, Color.WHITE)
	_res_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_res_body_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 20)
	col.add_child(btn_row)

	_res_primary_button = _make_styled_button("Return to Ludus", Vector2(300, 68), 28,
		Color(0.55, 0.16, 0.10, 0.96), Color(0.96, 0.78, 0.36, 1.0))
	_res_primary_button.pressed.connect(_on_result_primary)
	btn_row.add_child(_res_primary_button)

	_res_secondary_button = _make_styled_button("Title", Vector2(200, 68), 28)
	_res_secondary_button.pressed.connect(func() -> void: back_to_title_pressed.emit())
	btn_row.add_child(_res_secondary_button)

	return center


func _on_result_primary() -> void:
	if _last_outcome == "dead" or _last_outcome == "freed":
		new_career_pressed.emit()
	else:
		return_to_ludus_pressed.emit()


func _make_card() -> PanelContainer:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.12, 0.08, 0.06, 0.94)
	box.border_color = Color(0.58, 0.44, 0.25, 0.95)
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", box)
	return panel


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.18, 0.06, 0.04))
	label.add_theme_constant_override("outline_size", int(maxf(2.0, font_size / 10.0)))
	return label


func _make_left_label(text: String, font_size: int, color: Color) -> Label:
	var label := _make_label(text, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _make_styled_button(
	text: String,
	min_size: Vector2,
	font_size: int,
	bg := Color(0.15, 0.10, 0.08, 0.94),
	border := Color(0.62, 0.48, 0.28, 0.95)
) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size
	btn.add_theme_font_size_override("font_size", font_size)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		if state == "disabled":
			box.bg_color = Color(0.09, 0.07, 0.06, 0.65)
			box.border_color = Color(0.32, 0.28, 0.24, 0.65)
		elif state == "hover" or state == "focus":
			box.bg_color = bg.lightened(0.12)
			box.border_color = Color(1.0, 0.86, 0.45, 1.0)
		elif state == "pressed":
			box.bg_color = bg.darkened(0.12)
			box.border_color = Color(1.0, 0.86, 0.45, 1.0)
		else:
			box.bg_color = bg
			box.border_color = border
		box.set_border_width_all(2)
		box.set_corner_radius_all(6)
		btn.add_theme_stylebox_override(state, box)
	return btn

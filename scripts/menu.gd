extends CanvasLayer
## The title screen ("RUDIS" + Start / Career + Starting Role & Legacy),
## end-of-round screen ("Victory" / "Defeat" + Restart), and the Capua Ludus screen.
## Only realistic Roman pairings are allowed.

signal start_pressed
signal restart_pressed
signal career_pressed
signal ludus_action_pressed(action_id: String)
signal career_enter_arena_pressed
signal career_return_ludus_pressed
signal career_new_pressed
signal career_title_pressed
signal career_contract_selected(index: int)
signal career_fighter_selected(index: int)
signal career_recruit_pressed
signal career_promote_pressed
signal role_chosen(role: int)
## who is "player" or "opponent". kind is Fighter.GladiatorClass.
signal type_chosen(who: String, kind: int)
## Violence setting (job 6). level is BloodFx.Level.
signal violence_chosen(level: int)

var _title_screen: Control
var _result_screen: Control
var _ludus_screen: LudusScreen
var _result_label: Label
var _start_button: Button
var _career_button: Button
var _restart_button: Button
var _player_kind := Fighter.GladiatorClass.MURMILLO
var _opponent_kind := Fighter.GladiatorClass.THRAEX
var _type_buttons: Array[Button] = []
var _violence_level := BloodFx.Level.FAMILY_FRIENDLY
var _violence_buttons: Array[Button] = []
var _selected_role: int = CareerState.Role.SLAVE
var _role_buttons: Array[Button] = []
var _legacy_label: Label
var _legacy_state: LegacyState = LegacyState.new()
var _has_saved_career := false


func _ready() -> void:
	layer = 10
	_title_screen = _build_title_screen()
	_result_screen = _build_result_screen()
	_ludus_screen = LudusScreen.new()
	add_child(_ludus_screen)
	_ludus_screen.action_requested.connect(func(id: String) -> void: ludus_action_pressed.emit(id))
	_ludus_screen.enter_arena_pressed.connect(func() -> void: career_enter_arena_pressed.emit())
	_ludus_screen.return_to_ludus_pressed.connect(func() -> void: career_return_ludus_pressed.emit())
	_ludus_screen.new_career_pressed.connect(func() -> void: career_new_pressed.emit())
	_ludus_screen.back_to_title_pressed.connect(func() -> void: career_title_pressed.emit())
	_ludus_screen.contract_selected.connect(func(idx: int) -> void: career_contract_selected.emit(idx))
	_ludus_screen.fighter_selected.connect(func(idx: int) -> void: career_fighter_selected.emit(idx))
	_ludus_screen.recruit_requested.connect(func() -> void: career_recruit_pressed.emit())
	_ludus_screen.promote_career_pressed.connect(func() -> void: career_promote_pressed.emit())
	show_title()


func show_title() -> void:
	_title_screen.visible = true
	_result_screen.visible = false
	_ludus_screen.hide_screen()
	_start_button.grab_focus()


func show_result(won: bool) -> void:
	_result_label.text = "Victory" if won else "Defeat"
	_result_label.add_theme_color_override("font_color",
		Color(1.0, 0.85, 0.35) if won else Color(0.85, 0.85, 0.9))
	_title_screen.visible = false
	_result_screen.visible = true
	_ludus_screen.hide_screen()
	_restart_button.grab_focus()


func show_ludus(career: CareerState) -> void:
	_title_screen.visible = false
	_result_screen.visible = false
	_ludus_screen.show_ludus(career)


func refresh_ludus(career: CareerState) -> void:
	_ludus_screen.refresh(career)


func show_career_result(career: CareerState, outcome: Dictionary) -> void:
	_title_screen.visible = false
	_result_screen.visible = false
	_ludus_screen.show_career_result(career, outcome)


func hide_all() -> void:
	_title_screen.visible = false
	_result_screen.visible = false
	_ludus_screen.hide_screen()


func is_title_visible() -> bool:
	return _title_screen.visible


func is_result_visible() -> bool:
	return _result_screen.visible


func is_ludus_visible() -> bool:
	return _ludus_screen.is_ludus_visible()


func is_career_result_visible() -> bool:
	return _ludus_screen.is_career_result_visible()


func get_ludus_screen() -> LudusScreen:
	return _ludus_screen


func get_career_button() -> Button:
	return _career_button


func get_role_button(role: int) -> Button:
	for btn in _role_buttons:
		if int(btn.get_meta("role")) == role:
			return btn
	return null


func get_legacy_label() -> Label:
	return _legacy_label


func get_selected_role() -> int:
	return _selected_role


func select_role(role: int) -> bool:
	if not _legacy_state.is_role_unlocked(role):
		return false
	_selected_role = role
	_refresh_role_buttons()
	_refresh_career_button_text()
	role_chosen.emit(role)
	return true


func set_legacy(legacy: LegacyState) -> void:
	_legacy_state = legacy if legacy != null else LegacyState.new()
	if not _legacy_state.is_role_unlocked(_selected_role):
		_selected_role = CareerState.Role.SLAVE
	_refresh_role_buttons()
	_refresh_career_button_text()
	if _legacy_label != null:
		var txt := _legacy_state.summary_text()
		_legacy_label.text = txt
		_legacy_label.visible = not txt.is_empty()


func set_has_saved_career(has_save: bool) -> void:
	_has_saved_career = has_save
	_refresh_career_button_text()


func _refresh_career_button_text() -> void:
	if _career_button == null:
		return
	if _has_saved_career:
		_career_button.text = "Continue Career (Capua)"
	elif _selected_role == CareerState.Role.SLAVE:
		_career_button.text = "Career (Capua 73 BC)"
	else:
		_career_button.text = "Career (%s)" % CareerState.role_name_of(_selected_role)


func get_result_text() -> String:
	return _result_label.text


func get_player_kind() -> int:
	return _player_kind


func get_opponent_kind() -> int:
	return _opponent_kind


## Called by main so the buttons show the active (saved) setting.
func set_violence_level(level: int) -> void:
	_violence_level = level
	_refresh_violence_buttons()


func get_violence_level() -> int:
	return _violence_level


func _make_role_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var label := _make_label("Role", 22, Color.WHITE)
	label.custom_minimum_size = Vector2(120, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	for r in [CareerState.Role.SLAVE, CareerState.Role.FREE_GLADIATOR, CareerState.Role.LANISTA]:
		var button := _make_button(CareerState.role_name_of(r))
		button.custom_minimum_size = Vector2(215, 40)
		button.add_theme_font_size_override("font_size", 18)
		button.set_meta("role", r)
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0.08, 0.06, 0.05, 0.65) if state == "disabled" else Color(0.11, 0.08, 0.06, 0.90)
			box.border_color = Color(0.32, 0.28, 0.24, 0.65) if state == "disabled" else Color(0.62, 0.48, 0.28, 0.92)
			box.set_border_width_all(2)
			box.set_corner_radius_all(4)
			button.add_theme_stylebox_override(state, box)
		button.pressed.connect(_on_role_button.bind(r))
		_role_buttons.append(button)
		row.add_child(button)
	_refresh_role_buttons()
	return row


func _on_role_button(role: int) -> void:
	select_role(role)


func _refresh_role_buttons() -> void:
	for button in _role_buttons:
		var r := int(button.get_meta("role"))
		var unlocked := _legacy_state.is_role_unlocked(r)
		var base_name := CareerState.role_name_of(r)
		button.disabled = not unlocked
		button.text = base_name if unlocked else ("%s (Locked)" % base_name)
		var selected := unlocked and r == _selected_role
		if selected:
			button.modulate = Color(1.0, 0.86, 0.4)
		elif unlocked:
			button.modulate = Color(0.78, 0.78, 0.82)
		else:
			button.modulate = Color(0.45, 0.45, 0.48, 0.65)


func _make_violence_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var label := _make_label("Violence", 22, Color.WHITE)
	label.custom_minimum_size = Vector2(120, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	for level in [BloodFx.Level.FAMILY_FRIENDLY, BloodFx.Level.LIGHT, BloodFx.Level.REALISTIC]:
		var button := _make_button(BloodFx.LEVEL_NAMES[level])
		button.custom_minimum_size = Vector2(215, 40)
		button.add_theme_font_size_override("font_size", 20)
		button.set_meta("violence", level)
		# Solid dark backing so the choices read clearly over the fighters.
		for state in ["normal", "hover", "pressed", "focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0.10, 0.07, 0.06, 0.88)
			box.border_color = Color(0.55, 0.42, 0.25, 0.9)
			box.set_border_width_all(2)
			box.set_corner_radius_all(4)
			button.add_theme_stylebox_override(state, box)
		button.pressed.connect(_on_violence_button.bind(level))
		_violence_buttons.append(button)
		row.add_child(button)
	_refresh_violence_buttons()
	return row


func _on_violence_button(level: int) -> void:
	_violence_level = level
	_refresh_violence_buttons()
	violence_chosen.emit(level)


func _refresh_violence_buttons() -> void:
	for button in _violence_buttons:
		var selected := int(button.get_meta("violence")) == _violence_level
		button.modulate = Color(1.0, 0.86, 0.4) if selected else Color(0.75, 0.75, 0.78)


func _make_type_row(caption: String, who: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var label := _make_label(caption, 24, Color.WHITE)
	label.custom_minimum_size = Vector2(140, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 5)
	row.add_child(grid)
	for kind in Fighter.CLASS_ORDER:
		var button := _make_button(Fighter.class_name_of(kind))
		button.custom_minimum_size = Vector2(190, 44)
		button.add_theme_font_size_override("font_size", 22)
		button.set_meta("who", who)
		button.set_meta("kind", kind)
		button.pressed.connect(_on_type_button.bind(who, kind))
		_type_buttons.append(button)
		grid.add_child(button)
	_refresh_type_buttons()
	return row


func _on_type_button(who: String, kind: int) -> void:
	if who == "player":
		_player_kind = kind
		if not Fighter.is_realistic_pairing(_player_kind, _opponent_kind):
			_opponent_kind = int(Fighter.allowed_opponents(_player_kind)[0])
	else:
		if not Fighter.is_realistic_pairing(_player_kind, kind):
			return
		_opponent_kind = kind
	_refresh_type_buttons()
	type_chosen.emit(who, kind)


func _refresh_type_buttons() -> void:
	for button in _type_buttons:
		var who: String = button.get_meta("who")
		var kind: int = button.get_meta("kind")
		if who == "player":
			button.disabled = false
			var selected := kind == _player_kind
			button.modulate = Color(1.0, 0.86, 0.4) if selected else Color(0.75, 0.75, 0.78)
		else:
			var allowed := Fighter.is_realistic_pairing(_player_kind, kind)
			button.disabled = not allowed
			var selected := kind == _opponent_kind
			if selected:
				button.modulate = Color(1.0, 0.86, 0.4)
			elif allowed:
				button.modulate = Color(0.75, 0.75, 0.78)
			else:
				button.modulate = Color(0.35, 0.35, 0.38, 0.55)


func _build_title_screen() -> Control:
	var screen := _make_screen()
	var column := _make_column(screen)
	# Compact vertical spacing so Title + Role selector + Legacy line fit cleanly in 1280 x 720.
	column.add_theme_constant_override("separation", 6)
	column.add_child(_make_label("RUDIS", 104, Color(0.95, 0.8, 0.4)))
	var logo := RudisLogo.new()
	logo.custom_minimum_size = Vector2(340, 28)
	column.add_child(logo)
	column.add_child(_make_label("From Slave to Legend", 24, Color.WHITE))
	_legacy_label = _make_label("", 18, Color(0.98, 0.86, 0.48))
	_legacy_label.visible = false
	column.add_child(_legacy_label)
	column.add_child(_make_type_row("You", "player"))
	column.add_child(_make_type_row("Opponent", "opponent"))
	column.add_child(_make_role_row())
	column.add_child(_make_violence_row())
	var cta_row := HBoxContainer.new()
	cta_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cta_row.add_theme_constant_override("separation", 18)
	_start_button = _make_button("Start")
	_start_button.custom_minimum_size = Vector2(260, 62)
	_start_button.add_theme_font_size_override("font_size", 32)
	_start_button.pressed.connect(func() -> void: start_pressed.emit())
	cta_row.add_child(_start_button)
	_career_button = _make_button("Career (Capua 73 BC)")
	_career_button.custom_minimum_size = Vector2(400, 62)
	_career_button.add_theme_font_size_override("font_size", 28)
	for state in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.45, 0.14, 0.09, 0.94) if state == "normal" else Color(0.56, 0.19, 0.11, 0.98)
		box.border_color = Color(0.95, 0.78, 0.38, 0.98)
		box.set_border_width_all(2)
		box.set_corner_radius_all(6)
		_career_button.add_theme_stylebox_override(state, box)
	_career_button.pressed.connect(func() -> void: career_pressed.emit())
	cta_row.add_child(_career_button)
	column.add_child(cta_row)
	column.add_child(_make_label(
		"Move: A / D or arrows    Attacks: J / K    Signature: U    Block: L or Shift    Roll: Space", 18, Color(0.9, 0.9, 0.9)))
	return screen


func _build_result_screen() -> Control:
	var screen := _make_screen()
	var column := _make_column(screen)
	_result_label = _make_label("Victory", 110, Color.WHITE)
	column.add_child(_result_label)
	column.add_child(_make_type_row("You", "player"))
	column.add_child(_make_type_row("Opponent", "opponent"))
	column.add_child(_make_violence_row())
	_restart_button = _make_button("Restart")
	_restart_button.pressed.connect(func() -> void: restart_pressed.emit())
	column.add_child(_restart_button)
	return screen


func _make_screen() -> Control:
	var screen := ColorRect.new()
	screen.color = Color(0, 0, 0, 0.55)
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	return screen


func _make_column(screen: Control) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(center)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	return column


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.25, 0.08, 0.05))
	label.add_theme_constant_override("outline_size", int(font_size / 8.0))
	return label


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(280, 72)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 36)
	return button


class RudisLogo extends Control:
	func _draw() -> void:
		var mid := size.y / 2.0
		var wood := Color(0.78, 0.59, 0.31)
		var dark_wood := Color(0.36, 0.23, 0.09)
		var blade := Rect2(size.x * 0.32, mid - 6, size.x * 0.62, 12)
		draw_rect(blade, dark_wood)
		draw_rect(blade.grow(-2), wood)
		draw_colored_polygon(PackedVector2Array([
			Vector2(size.x * 0.94, mid - 6), Vector2(size.x, mid), Vector2(size.x * 0.94, mid + 6)]), wood)
		draw_rect(Rect2(size.x * 0.29, mid - 14, 12, 28), dark_wood)
		draw_rect(Rect2(size.x * 0.12, mid - 4, size.x * 0.17, 8), Color(0.55, 0.36, 0.17))
		draw_circle(Vector2(size.x * 0.1, mid), 7, dark_wood)

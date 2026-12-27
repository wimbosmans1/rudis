class_name SaveSlotsScreen
extends Control
## Job 24: the 10-slot career save/load screen.
## Load mode (from Main Menu > Load Career): occupied slots load on tap; each
## occupied slot has a small Clear button with 2-tap confirmation.
## Save mode (from Ludus > Save Career): tapping a slot saves the active career;
## overwriting a different career needs a second tap on the same slot.

enum Mode { LOAD, SAVE, PICK }  ## PICK: Sprint 1 new-career slot choice.

signal slot_load_requested(slot_index: int)
signal slot_save_requested(slot_index: int)
signal slot_delete_requested(slot_index: int)
signal back_pressed
signal slot_pick_requested(slot_index: int)

var mode: int = Mode.LOAD
var current_slot := 0
var _career: CareerState = null
var _title: Label
var _status: Label
var _back_button: Button
var _slot_buttons: Array[Button] = []
var _clear_buttons: Array[Button] = []
var _pending_overwrite := 0
var _pending_delete := 0
var _entries: Array[Dictionary] = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.04, 0.02, 0.02, 0.72)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var panel := UiArt.make_panel(18)
	margin.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	col.add_child(top)
	_back_button = UiArt.make_button("Back", Vector2(190, 80), 26, UiArt.ICON_BACK)
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	top.add_child(_back_button)
	_title = Label.new()
	_title.text = "LOAD CAREER"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 40)
	_title.add_theme_color_override("font_color", Color(0.96, 0.82, 0.42))
	_title.add_theme_color_override("font_outline_color", Color(0.2, 0.08, 0.05))
	_title.add_theme_constant_override("outline_size", 6)
	top.add_child(_title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(270, 80)
	top.add_child(spacer)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 22)
	_status.add_theme_color_override("font_color", Color(0.98, 0.88, 0.55))
	_status.custom_minimum_size = Vector2(0, 30)
	col.add_child(_status)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(grid)

	for i in CareerState.SLOT_COUNT:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 6)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cell)
		var btn := UiArt.make_button("", Vector2(440, 92), 21)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_OFF
		btn.clip_text = true
		btn.pressed.connect(_on_slot_pressed.bind(i + 1))
		cell.add_child(btn)
		_slot_buttons.append(btn)
		var clear := UiArt.make_button("X", Vector2(96, 92), 26)
		clear.pressed.connect(_on_clear_pressed.bind(i + 1))
		cell.add_child(clear)
		_clear_buttons.append(clear)


func open(new_mode: int, career: CareerState = null) -> void:
	mode = new_mode
	_career = career
	current_slot = career.current_slot if career != null else 0
	_pending_overwrite = 0
	_pending_delete = 0
	visible = true
	_title.text = "SAVE CAREER" if mode == Mode.SAVE else ("CHOOSE A SAVE SLOT" if mode == Mode.PICK else "LOAD CAREER")
	_back_button.text = "Back to Ludus" if mode == Mode.SAVE else "Back"
	_back_button.custom_minimum_size = Vector2(270 if mode == Mode.SAVE else 190, 80)
	if mode == Mode.SAVE:
		_status.text = "Tap a slot to save your career."
	elif mode == Mode.PICK:
		_status.text = "Tap the slot your new career will autosave into."
	else:
		_status.text = "Tap a saved slot to continue that career."
	refresh()


func close() -> void:
	visible = false
	_pending_overwrite = 0
	_pending_delete = 0


func refresh() -> void:
	_entries = CareerState.list_slots()
	for i in CareerState.SLOT_COUNT:
		var e: Dictionary = _entries[i]
		var btn := _slot_buttons[i]
		var clear := _clear_buttons[i]
		var occupied := bool(e["occupied"])
		var slot := i + 1
		var linked := occupied and slot == current_slot and mode == Mode.SAVE
		if mode == Mode.PICK and slot == current_slot:
			linked = occupied
		if occupied:
			# Two compact lines keep every row the same height, so all 10 slots stay on screen.
			var identity := str(e.get("identity_name", ""))
			var summary_text := str(e["fighter_summary"])
			if not identity.is_empty():
				summary_text = "%s · %s" % [identity, summary_text]
			btn.text = "Slot %d%s · %s · %s\nWk %d / Bout %d · %d Denarii · Fame %d" % [
				slot,
				" (current)" if linked else "",
				str(e["role_name"]),
				summary_text,
				int(e["week"]),
				int(e["bout"]),
				int(e["denarii"]),
				int(e["fame"]),
			]
		else:
			btn.text = "Slot %d\nEmpty Slot" % slot
		if mode == Mode.LOAD:
			btn.disabled = not occupied
		else:
			btn.disabled = false
		if _pending_overwrite == slot:
			btn.text = "Slot %d\nTap again to overwrite Slot %d" % [slot, slot]
			btn.modulate = Color(1.0, 0.62, 0.45)
		elif linked:
			btn.modulate = Color(1.0, 0.88, 0.42)
		elif occupied:
			btn.modulate = Color(0.95, 0.95, 0.97)
		else:
			btn.modulate = Color(0.7, 0.7, 0.72)
		clear.visible = mode == Mode.LOAD
		if mode == Mode.PICK and not occupied and slot == current_slot:
			btn.text = "Slot %d (selected)
Empty Slot" % slot
			btn.modulate = Color(1.0, 0.88, 0.42)
		clear.disabled = not occupied
		if _pending_delete == slot:
			clear.text = "Sure?"
			clear.add_theme_font_size_override("font_size", 18)
			clear.modulate = Color(1.0, 0.55, 0.45)
		else:
			clear.text = "X"
			clear.add_theme_font_size_override("font_size", 26)
			clear.modulate = Color(0.9, 0.9, 0.92) if occupied else Color(0.5, 0.5, 0.5, 0.5)


func set_status(text: String) -> void:
	_status.text = text


func get_status_text() -> String:
	return _status.text


func get_slot_button(slot_index: int) -> Button:
	if slot_index < 1 or slot_index > _slot_buttons.size():
		return null
	return _slot_buttons[slot_index - 1]


func get_clear_button(slot_index: int) -> Button:
	if slot_index < 1 or slot_index > _clear_buttons.size():
		return null
	return _clear_buttons[slot_index - 1]


func get_back_button() -> Button:
	return _back_button


func get_title_text() -> String:
	return _title.text


func _on_slot_pressed(slot_index: int) -> void:
	if slot_index < 1 or slot_index > _entries.size():
		return
	var occupied := bool(_entries[slot_index - 1]["occupied"])
	_pending_delete = 0
	if mode == Mode.LOAD:
		if occupied:
			slot_load_requested.emit(slot_index)
		return
	if mode == Mode.PICK:
		if occupied and _pending_overwrite != slot_index:
			_pending_overwrite = slot_index
			_status.text = "Slot %d holds another career. Tap again to use Slot %d for the new career." % [slot_index, slot_index]
			refresh()
			return
		_pending_overwrite = 0
		slot_pick_requested.emit(slot_index)
		return
	if occupied and slot_index != current_slot and _pending_overwrite != slot_index:
		_pending_overwrite = slot_index
		_status.text = "Slot %d holds another career. Tap again to overwrite Slot %d." % [slot_index, slot_index]
		refresh()
		return
	_pending_overwrite = 0
	slot_save_requested.emit(slot_index)


func _on_clear_pressed(slot_index: int) -> void:
	if mode != Mode.LOAD or slot_index < 1 or slot_index > _entries.size():
		return
	if not bool(_entries[slot_index - 1]["occupied"]):
		return
	if _pending_delete != slot_index:
		_pending_delete = slot_index
		_status.text = "Tap X again to clear Slot %d." % slot_index
		refresh()
		return
	_pending_delete = 0
	slot_delete_requested.emit(slot_index)

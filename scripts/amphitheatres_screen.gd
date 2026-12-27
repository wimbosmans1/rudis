class_name AmphitheatresScreen
extends Control
## Sprint 4 (Job 32): Illustrated Amphitheatres Atlas & Historical Timeline
## (264 BC - AD 404) screen. Styled with Rudis's Roman 9-slice UI (UiArt),
## fits cleanly in 1280x720 with touch-friendly controls.

signal back_pressed

const EmpireMapScript = preload("res://scripts/empire_map_view.gd")

enum Tab { ATLAS, MAP, TIMELINE }

var _tab: int = Tab.ATLAS
var _selected_id: String = HistoricalData.DEFAULT_ARENA_ID
var _career_active_id: String = ""
var _career_unlocked: Array[String] = []
var _career_timeline_idx: int = -1

var _atlas_tab_button: Button
var _map_tab_button: Button
var _timeline_tab_button: Button
var _back_button: Button
var _atlas_body: Control
var _map_body: Control
var _timeline_body: Control

var _list_buttons: Dictionary = {} # id -> Button
var _list_scroll: ScrollContainer
var _region_button: Button
var _list_header: Label
var _region_filter: String = "All"
var _picture_rect: TextureRect
var _name_label: Label
var _latin_label: Label
var _location_label: Label
var _dimensions_label: Label
var _capacity_label: Label
var _games_label: Label
var _summary_label: Label
var _career_badge_label: Label

var _timeline_list: VBoxContainer
var _timeline_jump_buttons: Array[Button] = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.05, 0.03, 0.02, 0.88)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 12)
	margin.add_child(root_col)

	# Top bar: Title + Atlas/Timeline tab toggles + Back button
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	root_col.add_child(top_bar)

	var title := _make_label("AMPHITHEATRES ATLAS", 30, Color(0.96, 0.82, 0.42))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title)

	_atlas_tab_button = UiArt.make_button("Amphitheatres (%d)" % HistoricalData.AMPHITHEATRE_ORDER.size(), Vector2(205, 56), 18)
	_atlas_tab_button.pressed.connect(func() -> void: show_tab(Tab.ATLAS))
	top_bar.add_child(_atlas_tab_button)

	_map_tab_button = UiArt.make_button("Empire Map (45)", Vector2(195, 56), 18)
	_map_tab_button.pressed.connect(func() -> void: show_tab(Tab.MAP))
	top_bar.add_child(_map_tab_button)

	_timeline_tab_button = UiArt.make_button("Timeline (264 BC - AD 404)", Vector2(290, 56), 20)
	_timeline_tab_button.pressed.connect(func() -> void: show_tab(Tab.TIMELINE))
	top_bar.add_child(_timeline_tab_button)

	_back_button = UiArt.make_button("Back", Vector2(150, 56), 22, UiArt.ICON_BACK)
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	top_bar.add_child(_back_button)

	# Content stack
	_atlas_body = _build_atlas_body()
	_atlas_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(_atlas_body)

	_map_body = EmpireMapScript.new()
	_map_body.visible = false
	_map_body.inspect_venue_requested.connect(func(aid: String) -> void:
		select_amphitheatre(aid)
		show_tab(Tab.ATLAS))
	root_col.add_child(_map_body)

	_timeline_body = _build_timeline_body()
	_timeline_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_timeline_body.visible = false
	root_col.add_child(_timeline_body)

	select_amphitheatre(HistoricalData.AMPHITHEATRE_ORDER[0])
	show_tab(Tab.ATLAS)


func open(career: CareerState = null) -> void:
	if career != null and career.active:
		_career_active_id = career.current_arena_id
		_career_unlocked = HistoricalData.unlocked_arena_ids_for_career(
			career.role, career.bout_number, career.lanista_wins)
		_career_timeline_idx = career.timeline_index
		select_amphitheatre(_career_active_id)
	else:
		_career_active_id = ""
		_career_unlocked.clear()
		_career_timeline_idx = -1
		select_amphitheatre(_selected_id)
	if _map_body != null:
		var yr: int = career.current_year() if (career != null and career.active) else 80
		_map_body.set_career_context(yr, _career_active_id)
	_refresh_list_buttons()
	_rebuild_timeline_rows()
	show_tab(Tab.ATLAS)
	visible = true
	_back_button.grab_focus()


func close() -> void:
	visible = false


func show_tab(tab: int) -> void:
	_tab = tab
	_atlas_body.visible = (tab == Tab.ATLAS)
	_map_body.visible = (tab == Tab.MAP)
	_timeline_body.visible = (tab == Tab.TIMELINE)
	_atlas_tab_button.modulate = Color(1.0, 0.88, 0.42) if tab == Tab.ATLAS else Color(0.76, 0.76, 0.80)
	_map_tab_button.modulate = Color(1.0, 0.88, 0.42) if tab == Tab.MAP else Color(0.76, 0.76, 0.80)
	_timeline_tab_button.modulate = Color(1.0, 0.88, 0.42) if tab == Tab.TIMELINE else Color(0.76, 0.76, 0.80)


func get_map_view() -> Control:
	return _map_body


func get_selected_amphitheatre_id() -> String:
	return _selected_id


func get_active_tab() -> int:
	return _tab


func select_amphitheatre(id: String) -> void:
	var data := HistoricalData.get_amphitheatre(id)
	_selected_id = str(data["id"])
	_picture_rect.texture = UiArt.tex(str(data["picture_path"]))
	_name_label.text = str(data["name"]).to_upper()
	_latin_label.text = str(data["latin_name"])
	_location_label.text = "Location: %s" % str(data["location"])
	_dimensions_label.text = "Dimensions: %s" % str(data["dimensions"])
	_capacity_label.text = "Crowd Capacity: %s" % str(data["capacity"])
	_games_label.text = "Games Held: %s" % str(data["games_period"])
	_summary_label.text = str(data["summary"])

	if not _career_active_id.is_empty():
		if _selected_id == _career_active_id:
			_career_badge_label.text = "CURRENT CAREER ARENA"
			_career_badge_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40))
			_career_badge_label.visible = true
		elif _career_unlocked.has(_selected_id):
			_career_badge_label.text = "UNLOCKED IN CAREER"
			_career_badge_label.add_theme_color_override("font_color", Color(0.65, 0.90, 0.58))
			_career_badge_label.visible = true
		else:
			_career_badge_label.text = "FUTURE CAREER VENUE"
			_career_badge_label.add_theme_color_override("font_color", Color(0.76, 0.74, 0.72))
			_career_badge_label.visible = true
	else:
		_career_badge_label.visible = false
	_refresh_list_buttons()
	var sel_btn: Button = _list_buttons.get(_selected_id)
	if sel_btn != null and sel_btn.visible and _list_scroll != null and is_inside_tree():
		_list_scroll.ensure_control_visible.call_deferred(sel_btn)


func get_selected_id() -> String:
	return _selected_id


func get_list_button(id: String) -> Button:
	return _list_buttons.get(id, null)


func get_atlas_tab_button() -> Button:
	return _atlas_tab_button


func get_timeline_tab_button() -> Button:
	return _timeline_tab_button


func get_back_button() -> Button:
	return _back_button


func get_picture_rect() -> TextureRect:
	return _picture_rect


func get_detail_texts() -> Dictionary:
	return {
		"name": _name_label.text,
		"latin": _latin_label.text,
		"location": _location_label.text,
		"dimensions": _dimensions_label.text,
		"capacity": _capacity_label.text,
		"games": _games_label.text,
		"summary": _summary_label.text,
	}


func get_timeline_row_count() -> int:
	return _timeline_list.get_child_count()


func _refresh_list_buttons() -> void:
	var shown := 0
	for id in HistoricalData.AMPHITHEATRE_ORDER:
		var btn: Button = _list_buttons.get(id)
		if btn == null:
			continue
		var in_region := _region_filter == "All" or HistoricalData.region_of(id) == _region_filter
		btn.visible = in_region
		if in_region:
			shown += 1
		var data := HistoricalData.get_amphitheatre(id)
		var suffix := ""
		if not _career_active_id.is_empty():
			if id == _career_active_id:
				suffix = " *"
			elif _career_unlocked.has(id):
				suffix = " +"
		btn.text = "%s%s" % [str(data["name"]), suffix]
		btn.modulate = Color(1.0, 0.88, 0.42) if id == _selected_id else Color(0.80, 0.80, 0.84)
	if _list_header != null:
		_list_header.text = "AMPHITHEATRES (%d)" % shown
	if _region_button != null:
		_region_button.text = "Region: %s" % _region_filter


## Cycles the Atlas list filter: All -> Italy -> ... -> Istria & Dalmatia -> All.
func cycle_region_filter(step: int = 1) -> void:
	var regions: Array[String] = ["All"]
	regions.append_array(HistoricalData.REGIONS)
	var idx := regions.find(_region_filter)
	if idx < 0:
		idx = 0
	idx = (idx + step + regions.size()) % regions.size()
	set_region_filter(regions[idx])


func set_region_filter(region: String) -> void:
	_region_filter = region
	_refresh_list_buttons()
	if _list_scroll != null:
		_list_scroll.scroll_vertical = 0


func get_region_filter() -> String:
	return _region_filter


func get_region_button() -> Button:
	return _region_button


func get_list_scroll() -> ScrollContainer:
	return _list_scroll


func visible_list_count() -> int:
	var n := 0
	for id in _list_buttons:
		if (_list_buttons[id] as Button).visible:
			n += 1
	return n


func _build_atlas_body() -> Control:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)

	# Left column: scrollable list of all 8 amphitheatres
	var list_panel := UiArt.make_panel(12)
	list_panel.custom_minimum_size = Vector2(300, 0)
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_child(list_panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list_outer := VBoxContainer.new()
	list_outer.add_theme_constant_override("separation", 6)
	list_panel.add_child(list_outer)

	_list_header = _make_label("AMPHITHEATRES (%d)" % HistoricalData.AMPHITHEATRE_ORDER.size(), 19, Color(0.96, 0.82, 0.42))
	list_outer.add_child(_list_header)

	_region_button = UiArt.make_button("Region: All", Vector2(246, 52), 18)
	_region_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_region_button.pressed.connect(func() -> void: cycle_region_filter(1))
	list_outer.add_child(_region_button)

	list_outer.add_child(scroll)
	scroll.scroll_deadzone = 12
	_list_scroll = scroll
	TouchScroll.attach(scroll)

	var list_col := VBoxContainer.new()
	list_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_col.add_theme_constant_override("separation", 8)
	scroll.add_child(list_col)

	for id in HistoricalData.AMPHITHEATRE_ORDER:
		var data := HistoricalData.get_amphitheatre(id)
		var btn := UiArt.make_button(str(data["name"]), Vector2(246, 58), 21)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(select_amphitheatre.bind(id))
		_list_buttons[id] = btn
		list_col.add_child(btn)

	# Right column: detail card (picture + structured specs + historical note)
	var detail_panel := UiArt.make_panel(18)
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_child(detail_panel)

	var detail_col := VBoxContainer.new()
	detail_col.add_theme_constant_override("separation", 14)
	detail_panel.add_child(detail_col)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 14)
	detail_col.add_child(header_row)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	header_row.add_child(title_box)

	_name_label = _make_left_label("", 36, Color(0.98, 0.84, 0.42))
	title_box.add_child(_name_label)
	_latin_label = _make_left_label("", 19, Color(0.82, 0.76, 0.64))
	title_box.add_child(_latin_label)

	_career_badge_label = _make_label("", 17, Color(1.0, 0.88, 0.40))
	_career_badge_label.visible = false
	header_row.add_child(_career_badge_label)

	# Middle row: illustrated 384x216 plate + specs
	var mid_row := HBoxContainer.new()
	mid_row.add_theme_constant_override("separation", 18)
	detail_col.add_child(mid_row)

	_picture_rect = TextureRect.new()
	_picture_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_picture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture_rect.custom_minimum_size = Vector2(384, 216)
	var pic_col := VBoxContainer.new()
	pic_col.add_theme_constant_override("separation", 2)
	mid_row.add_child(pic_col)
	pic_col.add_child(_picture_rect)

	var specs_col := VBoxContainer.new()
	specs_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	specs_col.add_theme_constant_override("separation", 10)
	mid_row.add_child(specs_col)

	_location_label = _make_left_label("", 21, Color(0.96, 0.92, 0.82))
	_location_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	specs_col.add_child(_location_label)

	_dimensions_label = _make_left_label("", 20, Color(0.92, 0.90, 0.84))
	_dimensions_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	specs_col.add_child(_dimensions_label)

	_capacity_label = _make_left_label("", 21, Color(0.98, 0.86, 0.56))
	_capacity_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	specs_col.add_child(_capacity_label)

	_games_label = _make_left_label("", 20, Color(0.86, 0.92, 0.96))
	_games_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	specs_col.add_child(_games_label)

	# Historical summary
	var note_card := UiArt.make_panel(14)
	note_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_col.add_child(note_card)

	var note_col := VBoxContainer.new()
	note_col.add_theme_constant_override("separation", 6)
	note_card.add_child(note_col)
	note_col.add_child(_make_left_label("HISTORICAL NOTE", 17, Color(0.90, 0.74, 0.42)))
	_summary_label = _make_left_label("", 20, Color(0.95, 0.91, 0.82))
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_col.add_child(_summary_label)

	return hbox


func _build_timeline_body() -> Control:
	var panel := UiArt.make_panel(14)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	TouchScroll.attach(scroll)

	_timeline_list = VBoxContainer.new()
	_timeline_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timeline_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_timeline_list)
	_rebuild_timeline_rows()
	return panel


func _rebuild_timeline_rows() -> void:
	for child in _timeline_list.get_children():
		child.queue_free()
	_timeline_jump_buttons.clear()
	var milestones := HistoricalData.all_timeline()
	for i in milestones.size():
		var m: Dictionary = milestones[i]
		var card := UiArt.make_panel(12)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i == _career_timeline_idx:
			card.modulate = Color(1.12, 1.05, 0.88)
		_timeline_list.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)

		var date_lbl := _make_label(str(m["date_label"]), 22, Color(0.98, 0.84, 0.40))
		date_lbl.custom_minimum_size = Vector2(180, 0)
		date_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(date_lbl)

		var text_col := VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.add_theme_constant_override("separation", 3)
		row.add_child(text_col)

		var title_txt := str(m["title"])
		if i == _career_timeline_idx:
			title_txt += "  [CURRENT ERA]"
		text_col.add_child(_make_left_label(title_txt, 21, Color(1.0, 0.94, 0.80)))
		var desc := _make_left_label(str(m["summary"]), 17, Color(0.88, 0.86, 0.80))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_col.add_child(desc)

		var arena_id := str(m["arena_id"])
		var arena_name := str(HistoricalData.get_amphitheatre(arena_id)["name"])
		var jump_btn := UiArt.make_button(arena_name, Vector2(170, 52), 18)
		jump_btn.pressed.connect(func() -> void:
			select_amphitheatre(arena_id)
			show_tab(Tab.ATLAS))
		_timeline_jump_buttons.append(jump_btn)
		row.add_child(jump_btn)


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.14, 0.06, 0.04))
	label.add_theme_constant_override("outline_size", 4)
	return label


func _make_left_label(text: String, font_size: int, color: Color) -> Label:
	var label := _make_label(text, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label

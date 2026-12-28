class_name AboutScreen
extends Control
## Job 43 (Sprint 2B): Main Menu "About" section.
## Two views behind one tab bar:
##   - Amphitheatres: the existing AmphitheatresScreen (Atlas & Timeline),
##     placed by Menu below this screen's tab bar.
##   - Latin Vocabulary: a scrollable, illustrated Latin-to-English glossary
##     (LatinGlossary) with a category filter and iPhone touch scrolling.
## The glossary ScrollContainer is built lazily on first open, so startup
## node counts stay unchanged.

signal back_pressed
signal tab_selected(tab: int)
signal arenas_pressed

enum Tab { AMPHITHEATRES, VOCABULARY }

const TOP_BAR_HEIGHT := 112.0
const ROW_PICTURE := Vector2(104, 84)

var _tab: int = Tab.AMPHITHEATRES
var _top_bar: PanelContainer
var _amph_tab_button: Button
var _vocab_tab_button: Button
var _back_button: Button
var _glossary_view: Control
var _glossary_scroll: ScrollContainer
var _glossary_list: VBoxContainer
var _glossary_touch: TouchScroll
var _count_label: Label
var _category: String = LatinGlossary.CATEGORY_ALL
var _category_buttons: Dictionary = {}
var _rows: Array[Control] = []
var _texture_cache: Dictionary = {}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# The Amphitheatres screen sits underneath; only the tab bar takes input.
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_top_bar = UiArt.make_panel(8)
	_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_bar.offset_left = 24
	_top_bar.offset_right = -24
	_top_bar.offset_top = 10
	_top_bar.offset_bottom = 10 + TOP_BAR_HEIGHT
	add_child(_top_bar)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	_top_bar.add_child(bar)

	var title := _make_label("ABOUT", 30, Color(0.96, 0.82, 0.42))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)

	_amph_tab_button = UiArt.make_button("Arenas / Amphitheatre Atlas", Vector2(420, 96), 22, UiArt.ICON_ARENAS)
	_amph_tab_button.name = "AboutArenas"
	_amph_tab_button.add_theme_constant_override("icon_max_width", 40)
	_amph_tab_button.pressed.connect(func() -> void: arenas_pressed.emit())
	bar.add_child(_amph_tab_button)

	_vocab_tab_button = UiArt.make_button("Latin Vocabulary", Vector2(270, 96), 22)
	_vocab_tab_button.pressed.connect(func() -> void: tab_selected.emit(Tab.VOCABULARY))
	bar.add_child(_vocab_tab_button)

	_back_button = UiArt.make_button("Back", Vector2(150, 96), 22, UiArt.ICON_BACK)
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	bar.add_child(_back_button)
	_refresh_tabs()


func open(tab: int = Tab.AMPHITHEATRES) -> void:
	visible = true
	show_tab(tab)


func close() -> void:
	visible = false
	if _glossary_view != null:
		_glossary_view.visible = false


func show_tab(tab: int) -> void:
	_tab = tab
	if tab == Tab.VOCABULARY:
		_ensure_glossary()
		_glossary_view.visible = true
	elif _glossary_view != null:
		_glossary_view.visible = false
	_refresh_tabs()


func _refresh_tabs() -> void:
	_amph_tab_button.modulate = Color(1.0, 0.88, 0.42) if _tab == Tab.AMPHITHEATRES else Color(0.76, 0.76, 0.80)
	_vocab_tab_button.modulate = Color(1.0, 0.88, 0.42) if _tab == Tab.VOCABULARY else Color(0.76, 0.76, 0.80)


func get_active_tab() -> int:
	return _tab


func get_amphitheatres_tab_button() -> Button:
	return _amph_tab_button


func get_vocabulary_tab_button() -> Button:
	return _vocab_tab_button


func get_back_button() -> Button:
	return _back_button


func get_top_bar() -> Control:
	return _top_bar


# --- Latin Vocabulary -------------------------------------------------------

func _ensure_glossary() -> void:
	if _glossary_view != null:
		return
	_glossary_view = _build_glossary_view()
	add_child(_glossary_view)
	move_child(_glossary_view, 0)  # keep the tab bar drawn on top
	_rebuild_rows()


func is_glossary_built() -> bool:
	return _glossary_view != null


func _build_glossary_view() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.05, 0.03, 0.02, 0.94)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", int(10 + TOP_BAR_HEIGHT + 10))
	margin.add_theme_constant_override("margin_bottom", 16)
	root.add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)

	# Category filter bar
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 8)
	col.add_child(filters)
	for cat in LatinGlossary.CATEGORIES:
		var b := UiArt.make_button(cat, Vector2(150, 52), 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: set_category(cat))
		_category_buttons[cat] = b
		filters.add_child(b)

	_count_label = _make_label("", 18, Color(0.95, 0.88, 0.68))
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(_count_label)

	var panel := UiArt.make_panel(12)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(panel)

	_glossary_scroll = ScrollContainer.new()
	_glossary_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_glossary_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_glossary_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_glossary_scroll)

	_glossary_list = VBoxContainer.new()
	_glossary_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_glossary_list.add_theme_constant_override("separation", 6)
	_glossary_scroll.add_child(_glossary_list)

	_glossary_touch = TouchScroll.attach(_glossary_scroll)
	return root


func set_category(category: String) -> void:
	if not LatinGlossary.CATEGORIES.has(category):
		category = LatinGlossary.CATEGORY_ALL
	_category = category
	if _glossary_view != null:
		_rebuild_rows()
		_glossary_scroll.scroll_vertical = 0


func get_category() -> String:
	return _category


func get_category_button(category: String) -> Button:
	return _category_buttons.get(category)


func _rebuild_rows() -> void:
	for r in _rows:
		_glossary_list.remove_child(r)
		r.queue_free()
	_rows.clear()
	var entries := LatinGlossary.entries_in_category(_category)
	var pictured := 0
	for e in entries:
		var row := _make_row(e)
		_glossary_list.add_child(row)
		_rows.append(row)
		if e.has("art"):
			pictured += 1
	_count_label.text = "Latin Vocabulary - %s: %d terms (%d illustrated). Drag to scroll." % [
		_category, entries.size(), pictured]
	for cat in _category_buttons:
		(_category_buttons[cat] as Button).modulate = Color(1.0, 0.88, 0.42) if cat == _category else Color(0.76, 0.76, 0.80)


func _make_row(entry: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.10, 0.06, 0.92)
	style.border_color = Color(0.55, 0.40, 0.20, 0.9)
	style.set_border_width_all(2)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	row.add_theme_stylebox_override("panel", style)
	row.custom_minimum_size = Vector2(0, 64)
	row.set_meta("latin", str(entry["latin"]))
	row.set_meta("english", str(entry["english"]))
	row.set_meta("category", str(entry["category"]))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	row.add_child(hbox)

	if entry.has("art"):
		var tex := _texture_for(entry)
		if tex != null:
			var pic := TextureRect.new()
			pic.texture = tex
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.custom_minimum_size = ROW_PICTURE
			pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hbox.add_child(pic)

	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", 2)
	hbox.add_child(texts)

	var latin := _make_label(str(entry["latin"]), 26, Color(0.98, 0.84, 0.44))
	latin.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	texts.add_child(latin)

	var english := _make_label(str(entry["english"]), 19, Color(0.96, 0.93, 0.86))
	english.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	english.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(english)
	return row


func _texture_for(entry: Dictionary) -> Texture2D:
	var key := str(entry["latin"])
	if not _texture_cache.has(key):
		_texture_cache[key] = LatinGlossary.make_texture(entry["art"])
	return _texture_cache[key]


func get_glossary_scroll() -> ScrollContainer:
	return _glossary_scroll


func get_glossary_touch_scroll() -> TouchScroll:
	if _glossary_scroll == null:
		return null
	for c in _glossary_scroll.get_children():
		if c is TouchScroll:
			return c as TouchScroll
	return null


func get_glossary_rows() -> Array[Control]:
	return _rows


func glossary_row_count() -> int:
	return _rows.size()


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.2, 0.07, 0.04))
	label.add_theme_constant_override("outline_size", 3)
	return label

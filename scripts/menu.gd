extends CanvasLayer
## Job 24: the Main Menu has three options (Free Play, Start New Career, Load Career).
## Free Play and Start New Career open their own setup screens; Load Career opens
## the 10-slot screen. Also the
## end-of-round screen ("Victory" / "Defeat" + Restart), and the Capua Ludus screen.
## Only realistic Roman pairings are allowed.

signal start_pressed
signal restart_pressed
signal free_play_title_pressed
signal career_pressed
signal ludus_action_pressed(action_id: String)
signal career_enter_arena_pressed
signal career_return_ludus_pressed
signal career_new_pressed
signal career_title_pressed
signal career_contract_selected(index: int)
signal career_auctoramentum_signed(index: int)
signal career_fighter_selected(index: int)
signal career_recruit_pressed
signal career_promote_pressed
signal career_become_lanista_pressed
signal career_continue_free_pressed
signal career_retire_free_pressed
signal role_chosen(role: int)
## who is "player" or "opponent". kind is Fighter.GladiatorClass.
signal type_chosen(who: String, kind: int)
signal murmillo_options_changed
## Violence setting (job 6). level is BloodFx.Level.
signal violence_chosen(level: int)
## Job 24 save slots.
signal slot_load_requested(slot_index: int)
signal slot_save_requested(slot_index: int)
signal slot_delete_requested(slot_index: int)
signal save_career_requested
signal slots_back_to_ludus_pressed
## Sprint 1: slot chosen for a new career (all slots full, or player changed it).
signal slot_pick_requested(slot_index: int)
signal new_career_slot_pressed
signal new_career_shown
## Sprint 4: Amphitheatres Atlas & Free Play arena selector.
signal arena_chosen(arena_id: String)
signal ludus_amphitheatres_requested
## Sprint 3 (Job 31): cena libera choice ("" = skip).
signal cena_choice_requested(choice: String)
## Sprint 5: politics overlay changed the career (autosave + refresh).
signal politics_changed

enum Page { MAIN, FREE_PLAY, NEW_CAREER, LOAD_SLOTS, SAVE_SLOTS, OPTIONS, AMPHITHEATRES, PICK_SLOTS, ABOUT }

var _title_screen: Control
var _entry_scene: SceneHotspotView
var _result_screen: Control
var _ludus_screen: LudusScreen
var _free_play_name_labels: Array[Dictionary] = []
var _result_label: Label
var _start_button: Button
var _career_button: Button
var _restart_button: Button
var _free_play_title_button: Button
var _result_detail_label: Label
var _player_kind := Fighter.GladiatorClass.MURMILLO
var _opponent_kind := Fighter.GladiatorClass.THRAEX
var _type_buttons: Array[Button] = []
var _violence_level := BloodFx.DEFAULT_LEVEL
var _violence_buttons: Array[Button] = []
var _violence_help_label: Label = null
var _selected_role: int = CareerState.Role.SLAVE
var _role_buttons: Array[Button] = []
## Sprint 7 (Job 34): selectable historical starting era on New Career.
var _selected_era_id: String = "colosseum_80ad"
var _era_explicitly_chosen := false
var _new_career_subtitle: Label
var _era_prev_button: Button
var _era_value_button: Button
var _era_next_button: Button
var _legacy_label: Label
var _legacy_state: LegacyState = LegacyState.new()
var _has_saved_career := false

# Job 24 navigation.
var _free_play_screen: Control
var _new_career_screen: Control
var _slots_screen: SaveSlotsScreen
var _free_play_button: Button
var _load_career_button: Button
var _start_fight_button: Button
var _start_career_button: Button
var _free_play_back_button: Button
var _new_career_back_button: Button
var _career_type_buttons: Array[Button] = []
var _career_type_row: Control
var _slave_lanista_assign_label: Label
var _origin_row: HBoxContainer
var _origin_buttons: Dictionary = {}
var _selected_origin_id: String = "pow"
var _page: int = Page.MAIN

# Job 27: Options screen (Music, Sound Effects, Violence / Gore).
var _options_screen: Control
var _options_button: Button
var _options_back_button: Button
var _music_buttons := {}
var _sfx_buttons := {}
var _music_on := true
## Job 45: English / Latin terminology toggle (Entry Scene pill + Options row).
var _terms_button: Button
var _terms_option_buttons := {}
var _sfx_on := true
signal music_toggled(enabled: bool)
signal sfx_toggled(enabled: bool)

# Sprint 4: Amphitheatres Atlas & Free Play arena selector.
var _amphitheatres_screen: AmphitheatresScreen
var _amphitheatres_button: Button
var _amphitheatres_return_to_ludus := false
var _selected_arena_id: String = HistoricalData.DEFAULT_ARENA_ID
var _arena_prev_button: Button
var _arena_next_button: Button
var _arena_value_label: Button
var _arena_value_button: Button

# Job 43: Main Menu About section (Amphitheatres Atlas + Latin Vocabulary).
# Built lazily on first open so startup node counts stay unchanged.
var _about_screen: AboutScreen
var _about_button: Button
var _amphitheatres_in_about := false
var _amphitheatres_return_to_about := false
const ABOUT_CONTENT_TOP := 132.0


func _ready() -> void:
	# Touch scrolling fix: every scrolling menu gets the reliable iPhone drag helper.
	TouchScroll.attach_all.call_deferred(self)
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
	_ludus_screen.auctoramentum_signed.connect(func(idx: int) -> void: career_auctoramentum_signed.emit(idx))
	_ludus_screen.fighter_selected.connect(func(idx: int) -> void: career_fighter_selected.emit(idx))
	_ludus_screen.recruit_requested.connect(func() -> void: career_recruit_pressed.emit())
	_ludus_screen.promote_career_pressed.connect(func() -> void: career_promote_pressed.emit())
	_ludus_screen.become_lanista_pressed.connect(func() -> void: career_become_lanista_pressed.emit())
	_ludus_screen.continue_free_pressed.connect(func() -> void: career_continue_free_pressed.emit())
	_ludus_screen.retire_free_pressed.connect(func() -> void: career_retire_free_pressed.emit())
	_ludus_screen.save_career_pressed.connect(_on_save_career_pressed)
	_ludus_screen.amphitheatres_pressed.connect(func() -> void: ludus_amphitheatres_requested.emit())
	_ludus_screen.empire_map_pressed.connect(func() -> void:
		var c := _ludus_screen._current_hub_career()
		if c != null and c.is_political_role():
			show_amphitheatres(c, true)
			_amphitheatres_screen.show_tab(AmphitheatresScreen.Tab.MAP))
	_ludus_screen.cena_choice_requested.connect(func(c: String) -> void: cena_choice_requested.emit(c))
	_ludus_screen.politics_changed.connect(func() -> void: politics_changed.emit())
	_free_play_screen = _build_free_play_screen()
	_new_career_screen = _build_new_career_screen()
	_slots_screen = SaveSlotsScreen.new()
	add_child(_slots_screen)
	_slots_screen.slot_load_requested.connect(func(i: int) -> void: slot_load_requested.emit(i))
	_slots_screen.slot_save_requested.connect(func(i: int) -> void: slot_save_requested.emit(i))
	_slots_screen.slot_delete_requested.connect(func(i: int) -> void: slot_delete_requested.emit(i))
	_slots_screen.back_pressed.connect(_on_slots_back)
	_slots_screen.slot_pick_requested.connect(func(i: int) -> void: slot_pick_requested.emit(i))
	_options_screen = _build_options_screen()
	_amphitheatres_screen = AmphitheatresScreen.new()
	add_child(_amphitheatres_screen)
	_amphitheatres_screen.back_pressed.connect(_on_amphitheatres_back)
	var settings := get_node_or_null("/root/Settings")
	if settings != null:
		_music_on = settings.music_enabled
		_sfx_on = settings.sfx_enabled
	_refresh_toggle_buttons()
	var terms_settings := get_node_or_null("/root/Settings")
	if terms_settings != null and terms_settings.has_signal("terms_changed"):
		terms_settings.terms_changed.connect(_on_terms_changed)
	_refresh_terms_buttons()
	texture_filter_nearest()
	show_title()
	Terminology.apply_tree(self)


## Job 45: keep every visible label in the chosen terminology, even when a
## screen rewrites its text later (cheap: a few dozen labels).
func _process(_delta: float) -> void:
	if not Terminology.use_latin():
		Terminology.apply_tree(self)


func texture_filter_nearest() -> void:
	# Pixel-art UI must stay crisp (no blurry linear upscaling).
	for screen in [_title_screen, _free_play_screen, _new_career_screen, _result_screen, _slots_screen, _options_screen, _amphitheatres_screen]:
		if screen is CanvasItem:
			(screen as CanvasItem).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _hide_pages() -> void:
	_title_screen.visible = false
	_free_play_screen.visible = false
	_new_career_screen.visible = false
	_slots_screen.close()
	if _options_screen != null:
		_options_screen.visible = false
	if _amphitheatres_screen != null:
		_amphitheatres_screen.close()
		_set_amphitheatres_embedded(false)
	if _about_screen != null:
		_about_screen.close()


## Main Menu (the 3-option hub).
func show_title() -> void:
	_hide_pages()
	_title_screen.visible = true
	_result_screen.visible = false
	_ludus_screen.hide_screen()
	_page = Page.MAIN
	_free_play_button.grab_focus()


func show_free_play() -> void:
	_hide_pages()
	_result_screen.visible = false
	_ludus_screen.hide_screen()
	_free_play_screen.visible = true
	_page = Page.FREE_PLAY
	_start_fight_button.grab_focus()


func show_new_career() -> void:
	_hide_pages()
	_result_screen.visible = false
	_ludus_screen.hide_screen()
	_new_career_screen.visible = true
	_page = Page.NEW_CAREER
	new_career_shown.emit()
	_refresh_role_buttons()
	_start_career_button.grab_focus()


func show_load_slots() -> void:
	_hide_pages()
	_result_screen.visible = false
	_ludus_screen.hide_screen()
	_slots_screen.open(SaveSlotsScreen.Mode.LOAD)
	_page = Page.LOAD_SLOTS


func show_save_slots(career: CareerState) -> void:
	_hide_pages()
	_result_screen.visible = false
	_ludus_screen.hide_screen()
	_slots_screen.open(SaveSlotsScreen.Mode.SAVE, career)
	_page = Page.SAVE_SLOTS


## Sprint 1: pick the slot a new career will autosave into.
func show_pick_slots(selected_slot: int) -> void:
	_hide_pages()
	_result_screen.visible = false
	_ludus_screen.hide_screen()
	_slots_screen.open(SaveSlotsScreen.Mode.PICK)
	_slots_screen.current_slot = selected_slot
	_slots_screen.refresh()
	_page = Page.PICK_SLOTS


func show_options() -> void:
	_hide_pages()
	_result_screen.visible = false
	_ludus_screen.hide_screen()
	_options_screen.visible = true
	_page = Page.OPTIONS
	_refresh_toggle_buttons()
	_refresh_violence_buttons()
	_options_back_button.grab_focus()


func show_amphitheatres(career: CareerState = null, return_to_ludus: bool = false) -> void:
	_hide_pages()
	_amphitheatres_return_to_about = false
	_result_screen.visible = false
	_ludus_screen.hide_screen()
	_amphitheatres_return_to_ludus = return_to_ludus
	_amphitheatres_in_about = false
	_set_amphitheatres_embedded(false)
	_amphitheatres_screen.open(career)
	_page = Page.AMPHITHEATRES


## Job 43: backwards-compatible alias for older callers and tests.
func open_amphitheatres(career: CareerState = null, return_to_ludus: bool = false) -> void:
	show_amphitheatres(career, return_to_ludus)


func _open_amphitheatres_from_about() -> void:
	show_amphitheatres()
	_amphitheatres_return_to_about = true


func _on_amphitheatres_back() -> void:
	if _amphitheatres_return_to_about:
		_amphitheatres_return_to_about = false
		show_about(AboutScreen.Tab.AMPHITHEATRES)
		return
	if _amphitheatres_return_to_ludus:
		_amphitheatres_return_to_ludus = false
		slots_back_to_ludus_pressed.emit()
	elif _amphitheatres_in_about:
		show_title()
	else:
		show_title()


func _ensure_about_screen() -> void:
	if _about_screen != null:
		return
	_about_screen = AboutScreen.new()
	add_child(_about_screen)
	_about_screen.back_pressed.connect(show_title)
	_about_screen.tab_selected.connect(func(tab: int) -> void: show_about(tab))
	_about_screen.arenas_pressed.connect(_open_amphitheatres_from_about)


## Job 43: About section. Amphitheatres view shows the existing atlas below
## the About tab bar; Latin Vocabulary shows the glossary.
func show_about(tab: int = AboutScreen.Tab.AMPHITHEATRES) -> void:
	_ensure_about_screen()
	_amphitheatres_return_to_about = false
	_hide_pages()
	_result_screen.visible = false
	_ludus_screen.hide_screen()
	_amphitheatres_return_to_ludus = false
	_about_screen.open(tab)
	if tab == AboutScreen.Tab.AMPHITHEATRES:
		_amphitheatres_in_about = true
		_set_amphitheatres_embedded(true)
		_amphitheatres_screen.open(null)
		# Draw the About tab bar above the atlas.
		move_child(_about_screen, get_child_count() - 1)
	else:
		_amphitheatres_in_about = false
	_page = Page.ABOUT
	_about_screen.get_back_button().grab_focus()


func open_about(tab: int = AboutScreen.Tab.AMPHITHEATRES) -> void:
	show_about(tab)


## Places the atlas under the About tab bar (embedded) or full screen (Ludus / direct).
func _set_amphitheatres_embedded(embedded: bool) -> void:
	if _amphitheatres_screen == null:
		return
	_amphitheatres_screen.offset_top = ABOUT_CONTENT_TOP if embedded else 0.0
	var back := _amphitheatres_screen.get_back_button()
	if back != null:
		# Inside About the About Back button leaves the section.
		back.visible = not embedded


func is_about_visible() -> bool:
	return _about_screen != null and _about_screen.visible


func get_about_screen() -> AboutScreen:
	return _about_screen


func get_about_button() -> Button:
	return _about_button


func is_amphitheatres_visible() -> bool:
	return _amphitheatres_screen != null and _amphitheatres_screen.visible


func get_amphitheatres_screen() -> AmphitheatresScreen:
	return _amphitheatres_screen


func get_amphitheatres_button() -> Button:
	return _amphitheatres_button


func get_selected_arena_id() -> String:
	return _selected_arena_id


func set_selected_arena_id(id: String) -> void:
	var data := HistoricalData.get_amphitheatre(id)
	_selected_arena_id = str(data["id"])
	_refresh_arena_selector()


func cycle_arena(step: int) -> void:
	var ids := HistoricalData.AMPHITHEATRE_ORDER
	var idx := ids.find(_selected_arena_id)
	if idx < 0:
		idx = 0
	idx = (idx + step + ids.size()) % ids.size()
	_selected_arena_id = ids[idx]
	_refresh_arena_selector()
	arena_chosen.emit(_selected_arena_id)


## Quick pick across the full amphitheatre roster: jumps to the first venue of
## the next (or previous) region, while < and > step venue by venue.
func cycle_arena_region(step: int) -> void:
	var ids := HistoricalData.AMPHITHEATRE_ORDER
	var regions: Array[String] = []
	for id in ids:
		var r := HistoricalData.region_of(id)
		if not regions.has(r):
			regions.append(r)
	if regions.is_empty():
		return
	var cur := regions.find(HistoricalData.region_of(_selected_arena_id))
	if cur < 0:
		cur = 0
	var target := regions[(cur + step + regions.size()) % regions.size()]
	for id in ids:
		if HistoricalData.region_of(id) == target:
			_selected_arena_id = id
			break
	_refresh_arena_selector()
	arena_chosen.emit(_selected_arena_id)


func get_arena_value_button() -> Button:
	return _arena_value_button


func get_arena_prev_button() -> Button:
	return _arena_prev_button


func get_arena_next_button() -> Button:
	return _arena_next_button


func is_options_visible() -> bool:
	return _options_screen != null and _options_screen.visible


func get_options_screen() -> Control:
	return _options_screen


func get_options_button() -> Button:
	return _options_button


func get_options_back_button() -> Button:
	return _options_back_button


func get_music_button(on: bool) -> Button:
	return _music_buttons.get(on)


func get_sfx_button(on: bool) -> Button:
	return _sfx_buttons.get(on)


func get_violence_help_label() -> Label:
	return _violence_help_label


func get_violence_button(level: int) -> Button:
	for button in _violence_buttons:
		if int(button.get_meta("violence")) == level:
			return button
	return null


func _on_save_career_pressed() -> void:
	save_career_requested.emit()


func _on_slots_back() -> void:
	if _page == Page.SAVE_SLOTS:
		slots_back_to_ludus_pressed.emit()
	elif _page == Page.PICK_SLOTS:
		show_new_career()
	else:
		show_title()


func get_page() -> int:
	return _page


func is_free_play_visible() -> bool:
	return _free_play_screen.visible


func is_new_career_visible() -> bool:
	return _new_career_screen.visible


func is_slots_visible() -> bool:
	return _slots_screen.visible


func get_slots_screen() -> SaveSlotsScreen:
	return _slots_screen


func get_free_play_button() -> Button:
	return _free_play_button


func get_load_career_button() -> Button:
	return _load_career_button


func get_start_fight_button() -> Button:
	return _start_fight_button


func get_start_career_button() -> Button:
	return _start_career_button


func get_free_play_back_button() -> Button:
	return _free_play_back_button


func get_new_career_back_button() -> Button:
	return _new_career_back_button


func get_free_play_screen() -> Control:
	return _free_play_screen


func get_new_career_screen() -> Control:
	return _new_career_screen


func get_main_menu_screen() -> Control:
	return _title_screen


func get_entry_scene() -> SceneHotspotView:
	return _entry_scene


func set_result_text_override(text: String) -> void:
	_set_result_text(text)


## Job 55: keep the heading and the exit-gate line inside the screen, so the
## result buttons stay visible and tappable after every Free Play outcome.
func _set_result_text(text: String) -> void:
	var split_at := text.find("\n")
	var head := text if split_at < 0 else text.substr(0, split_at)
	var detail := "" if split_at < 0 else text.substr(split_at + 1)
	_result_label.text = head
	_fit_result_label(_result_label, head, 96 if detail.is_empty() else 80)
	_result_detail_label.text = detail
	_result_detail_label.visible = not detail.is_empty()
	_fit_result_label(_result_detail_label, detail, 30)
	Terminology.apply_tree(_result_screen)


func _fit_result_label(label: Label, source: String, largest: int) -> void:
	var font := label.get_theme_font("font")
	var english := Terminology.to_english(source)
	var font_size := largest
	while font_size > 16:
		var width := maxf(font.get_string_size(source, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x,
			font.get_string_size(english, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		if width <= 1160.0:
			break
		font_size -= 1
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", int(font_size / 8.0))


func show_result(won: bool) -> void:
	_set_result_text("Victory" if won else "Defeat")
	_result_label.add_theme_color_override("font_color",
		Color(1.0, 0.85, 0.35) if won else Color(0.85, 0.85, 0.9))
	_hide_pages()
	_result_screen.visible = true
	_ludus_screen.hide_screen()
	_restart_button.grab_focus()


func show_ludus(career: CareerState) -> void:
	_hide_pages()
	_title_screen.visible = false
	_result_screen.visible = false
	_ludus_screen.show_ludus(career)


func refresh_ludus(career: CareerState) -> void:
	_ludus_screen.refresh(career)


func show_career_result(career: CareerState, outcome: Dictionary) -> void:
	_hide_pages()
	_title_screen.visible = false
	_result_screen.visible = false
	_ludus_screen.show_career_result(career, outcome)


func hide_all() -> void:
	_hide_pages()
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
	# Job 24: the Main Menu always reads "Start New Career".
	if _career_button == null:
		return
	_career_button.text = "Start New Career"
	return
	if _has_saved_career:
		_career_button.text = "Continue Career (Capua)"
	elif _selected_role == CareerState.Role.SLAVE:
		_career_button.text = "Career (Capua 73 BC)"
	else:
		_career_button.text = "Career (%s)" % CareerState.role_name_of(_selected_role)


func get_result_text() -> String:
	if _result_detail_label != null and _result_detail_label.visible:
		return _result_label.text + "\n" + _result_detail_label.text
	return _result_label.text


## Job 47: deterministic Free Play identities for the selected pairing.
var free_play_round := 0

func free_play_names() -> Array:
	var rn = preload("res://scripts/roman_names.gd")
	var a: String = rn.gladiator("freeplay:%d:player:%d" % [free_play_round, _player_kind])
	var b: String = rn.gladiator("freeplay:%d:opponent:%d" % [free_play_round, _opponent_kind], [a])
	return [a, b]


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


func _make_role_row() -> VBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var label := _make_label("Role", 22, Color.WHITE)
	label.custom_minimum_size = Vector2(120, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	# Sprint 5: political roles sit on a second row so the first row is unchanged.
	var politics_row := HBoxContainer.new()
	politics_row.alignment = BoxContainer.ALIGNMENT_CENTER
	politics_row.add_theme_constant_override("separation", 8)
	var politics_label := _make_label("Politics", 22, Color.WHITE)
	politics_label.custom_minimum_size = Vector2(120, 0)
	politics_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	politics_row.add_child(politics_label)
	for r in [CareerState.Role.SLAVE, CareerState.Role.FREE_GLADIATOR, CareerState.Role.LANISTA,
			CareerState.Role.EDITOR, CareerState.Role.SENATOR, CareerState.Role.EMPEROR]:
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
		if r >= CareerState.Role.EDITOR:
			politics_row.add_child(button)
		else:
			row.add_child(button)
	_refresh_role_buttons()
	var both := VBoxContainer.new()
	both.add_theme_constant_override("separation", 6)
	both.add_child(row)
	both.add_child(politics_row)
	row.set_meta("roles_column", both)
	return both


func _on_role_button(role: int) -> void:
	select_role(role)
	if not _era_explicitly_chosen:
		_selected_era_id = "colosseum_80ad"
		_refresh_era_selector()


func _make_era_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var label := _make_label("Era", 22, Color.WHITE)
	label.custom_minimum_size = Vector2(96, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	_era_prev_button = UiArt.make_button("<", Vector2(64, 48), 24)
	_era_prev_button.pressed.connect(cycle_era.bind(-1))
	row.add_child(_era_prev_button)
	_era_value_button = UiArt.make_button("", Vector2(360, 48), 19)
	_era_value_button.pressed.connect(cycle_era.bind(1))
	row.add_child(_era_value_button)
	_era_next_button = UiArt.make_button(">", Vector2(64, 48), 24)
	_era_next_button.pressed.connect(cycle_era.bind(1))
	row.add_child(_era_next_button)
	_refresh_era_selector()
	return row


func select_era(era_id: String) -> void:
	if not RomanUniverse.has_era(era_id):
		return
	_selected_era_id = era_id
	_era_explicitly_chosen = true
	_refresh_era_selector()


func cycle_era(delta: int) -> void:
	var eras := RomanUniverse.STARTING_ERAS
	var idx := 0
	for i in eras.size():
		if str(eras[i]["id"]) == _selected_era_id:
			idx = i
			break
	var next_idx := posmod(idx + delta, eras.size())
	select_era(str(eras[next_idx]["id"]))


func get_selected_era_id() -> String:
	return _selected_era_id


func get_selected_era_id_for_start() -> String:
	return _selected_era_id if _era_explicitly_chosen else ""


func get_era_buttons() -> Dictionary:
	return {
		"prev": _era_prev_button,
		"value": _era_value_button,
		"next": _era_next_button,
	}


func _refresh_era_selector() -> void:
	var era := RomanUniverse.get_era(_selected_era_id)
	if _era_value_button != null:
		_era_value_button.text = str(era["label"])
	if _new_career_subtitle != null:
		_new_career_subtitle.text = str(era["subtitle"])


func _refresh_role_buttons() -> void:
	_refresh_career_type_buttons()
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


func _make_violence_row() -> VBoxContainer:
	var wrap := VBoxContainer.new()
	wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	wrap.add_theme_constant_override("separation", 8)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var label := _make_label("Violence", 24, Color.WHITE)
	label.custom_minimum_size = Vector2(180, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	const SHORT_LABELS := [
		"Family Friendly",
		"Medium\n(No Blood)",
		"Full\n(Historical)",
	]
	for level in [BloodFx.Level.FAMILY_FRIENDLY, BloodFx.Level.MEDIUM, BloodFx.Level.FULL]:
		var button := _make_button(SHORT_LABELS[level])
		button.custom_minimum_size = Vector2(230, 96)
		button.add_theme_font_size_override("font_size", 21)
		button.set_meta("violence", level)
		# Solid dark backing so the choices read clearly on iPhone & desktop.
		for state in ["normal", "hover", "pressed", "focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0.10, 0.07, 0.06, 0.90)
			box.border_color = Color(0.55, 0.42, 0.25, 0.92)
			box.set_border_width_all(2)
			box.set_corner_radius_all(6)
			button.add_theme_stylebox_override(state, box)
		button.pressed.connect(_on_violence_button.bind(level))
		_violence_buttons.append(button)
		row.add_child(button)
	wrap.add_child(row)
	_violence_help_label = _make_label("", 19, Color(0.92, 0.86, 0.72))
	_violence_help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_violence_help_label.custom_minimum_size = Vector2(860, 28)
	wrap.add_child(_violence_help_label)
	_refresh_violence_buttons()
	return wrap


func _on_violence_button(level: int) -> void:
	_violence_level = level
	_refresh_violence_buttons()
	violence_chosen.emit(level)


func _refresh_violence_buttons() -> void:
	for button in _violence_buttons:
		var selected := int(button.get_meta("violence")) == _violence_level
		button.modulate = Color(1.0, 0.86, 0.4) if selected else Color(0.75, 0.75, 0.78)
	if _violence_help_label != null:
		var idx := clampi(_violence_level, BloodFx.Level.FAMILY_FRIENDLY, BloodFx.Level.FULL)
		_violence_help_label.text = "%s: %s" % [BloodFx.LEVEL_NAMES[idx], BloodFx.LEVEL_DESCRIPTIONS[idx]]


func _make_type_row(caption: String, who: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var label := _make_label(caption, 24, Color.WHITE)
	label.custom_minimum_size = Vector2(140, 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_free_play_name_labels.append({"label": label, "who": who, "caption": caption})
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


var _murmillo_options_row: HBoxContainer = null
var _murmillo_option_buttons: Dictionary = {}
var _murmillo_cfg: Dictionary = MurmilloModular.default_config()


func get_murmillo_options() -> Dictionary:
	return _murmillo_cfg.duplicate(true)


func set_murmillo_options(cfg: Dictionary) -> void:
	for k in cfg.keys():
		_murmillo_cfg[k] = cfg[k]
	_refresh_murmillo_options_ui()
	murmillo_options_changed.emit()


func get_murmillo_option_buttons() -> Dictionary:
	return _murmillo_option_buttons


func _make_murmillo_options_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var specs := [
		["height", "Height"],
		["weight", "Weight"],
		["weapon", "Weapon"],
		["helmet", "Helmet"],
		["tier", "Armour"],
		["plume", "Plume"],
		["skeletal", "Murmillo: skeletal (test)"],
	]
	for spec in specs:
		var key: String = spec[0]
		var btn := UiArt.make_button("", Vector2(172, 96), 20)
		btn.pressed.connect(_cycle_murmillo_option.bind(key))
		_murmillo_option_buttons[key] = btn
		row.add_child(btn)
	return row


func _cycle_murmillo_option(key: String) -> void:
	match key:
		"height":
			var idx := MurmilloModular.HEIGHT_OPTIONS.find(str(_murmillo_cfg.get("height", "average")))
			_murmillo_cfg["height"] = MurmilloModular.HEIGHT_OPTIONS[(idx + 1) % MurmilloModular.HEIGHT_OPTIONS.size()]
		"weight":
			var idx := MurmilloModular.WEIGHT_OPTIONS.find(str(_murmillo_cfg.get("weight", "athletic")))
			_murmillo_cfg["weight"] = MurmilloModular.WEIGHT_OPTIONS[(idx + 1) % MurmilloModular.WEIGHT_OPTIONS.size()]
		"weapon":
			var idx := MurmilloModular.WEAPON_OPTIONS.find(str(_murmillo_cfg.get("weapon", "pompeii")))
			_murmillo_cfg["weapon"] = MurmilloModular.WEAPON_OPTIONS[(idx + 1) % MurmilloModular.WEAPON_OPTIONS.size()]
		"helmet":
			var idx := MurmilloModular.HELMET_OPTIONS.find(str(_murmillo_cfg.get("helmet", "pompeii")))
			_murmillo_cfg["helmet"] = MurmilloModular.HELMET_OPTIONS[(idx + 1) % MurmilloModular.HELMET_OPTIONS.size()]
		"tier":
			_murmillo_cfg["tier"] = (int(_murmillo_cfg.get("tier", 1)) + 1) % MurmilloModular.TIER_NAMES.size()
		"plume":
			_murmillo_cfg["plume"] = not bool(_murmillo_cfg.get("plume", true))
		"skeletal":
			_murmillo_cfg["skeletal"] = not bool(_murmillo_cfg.get("skeletal", false))
	_refresh_murmillo_options_ui()
	murmillo_options_changed.emit()


func _refresh_murmillo_options_ui() -> void:
	if _murmillo_options_row == null:
		return
	_murmillo_options_row.visible = (_player_kind == Fighter.GladiatorClass.MURMILLO)
	if _murmillo_option_buttons.has("height"):
		_murmillo_option_buttons["height"].text = "Height\n%s" % str(_murmillo_cfg.get("height", "average")).capitalize()
	if _murmillo_option_buttons.has("weight"):
		_murmillo_option_buttons["weight"].text = "Weight\n%s" % str(_murmillo_cfg.get("weight", "athletic")).capitalize()
	if _murmillo_option_buttons.has("weapon"):
		_murmillo_option_buttons["weapon"].text = "Weapon\n%s" % str(_murmillo_cfg.get("weapon", "pompeii")).capitalize()
	if _murmillo_option_buttons.has("helmet"):
		_murmillo_option_buttons["helmet"].text = "Helmet\n%s" % str(_murmillo_cfg.get("helmet", "pompeii")).capitalize()
	if _murmillo_option_buttons.has("tier"):
		var ti := clampi(int(_murmillo_cfg.get("tier", 1)), 0, MurmilloModular.TIER_NAMES.size() - 1)
		var tshort: String = ["Worn", "Standard", "Fine", "Master"][ti]
		_murmillo_option_buttons["tier"].text = "Armour\n%s" % tshort
	if _murmillo_option_buttons.has("plume"):
		_murmillo_option_buttons["plume"].text = "Plume\n%s" % ("On" if bool(_murmillo_cfg.get("plume", true)) else "Off")
	if _murmillo_option_buttons.has("skeletal"):
		_murmillo_option_buttons["skeletal"].text = "Murmillo: skeletal (test)\n%s" % ("On" if bool(_murmillo_cfg.get("skeletal", false)) else "Off")


func _refresh_type_buttons() -> void:
	_refresh_career_type_buttons()
	_refresh_murmillo_options_ui()
	var fp := free_play_names()
	for entry in _free_play_name_labels:
		var lbl: Label = entry["label"]
		if str(entry["who"]) == "player":
			lbl.text = "%s\n%s" % [str(entry["caption"]), str(fp[0])]
		else:
			lbl.text = str(fp[1])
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
	_entry_scene = SceneHotspotView.new()
	_entry_scene.set_scene(
		"entry",
		"res://assets/art/scenes/entry_forum.png",
		"ROMAN FORUM · ARENA ARCHWAY",
		"Tap a landmark in the Roman square to begin"
	)
	screen.add_child(_entry_scene)

	# Compact top crest: Rudis banner, title, and 1-line Legacy honour plaque.
	var header := VBoxContainer.new()
	header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header.offset_top = 14.0
	header.offset_bottom = 224.0
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 4)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(header)

	var banner := UiArt.make_icon(UiArt.BANNER, Vector2(240, 86))
	banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(banner)

	var title_lbl := _make_label("RUDIS — From Slave to Legend", 42, Color(0.96, 0.82, 0.42))
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(title_lbl)

	_legacy_label = _make_label("", 17, Color(0.98, 0.88, 0.54))
	_legacy_label.visible = false
	_legacy_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_legacy_label)

	# 5 spatially separated clickable hotspots inside 1280x720 (zero overlap).
	_free_play_button = UiArt.make_button("Free Play", Vector2(300, 86), 28, UiArt.ICON_FREE_PLAY, true)
	_free_play_button.pressed.connect(show_free_play)
	_entry_scene.register_hotspot("arena_arch", _free_play_button, Rect2(490, 290, 300, 86),
		"Arena Arch · Quick Bout", "arch", true)

	_career_button = UiArt.make_button("Start New Career", Vector2(310, 84), 24, UiArt.ICON_NEW_CAREER)
	_career_button.pressed.connect(show_new_career)
	_entry_scene.register_hotspot("recruitment_notice", _career_button, Rect2(88, 370, 310, 84),
		"Recruitment Notice · New Life", "notice")

	_load_career_button = UiArt.make_button("Load Career", Vector2(310, 84), 24, UiArt.ICON_LOAD_CAREER)
	_load_career_button.pressed.connect(show_load_slots)
	_entry_scene.register_hotspot("wax_tablets", _load_career_button, Rect2(882, 370, 310, 84),
		"Wax-Tablet Archive · 10 Slots", "tablets")

	# Job 43: Amphitheatres Atlas & Latin Vocabulary live inside About.
	_amphitheatres_button = UiArt.make_button("About", Vector2(270, 74), 24, UiArt.ICON_ARENAS)
	_about_button = _amphitheatres_button
	_amphitheatres_button.pressed.connect(func() -> void: show_about())
	_entry_scene.register_hotspot("scholars_column", _amphitheatres_button, Rect2(170, 540, 270, 74),
		"Scholar's Column · Atlas & Latin", "column")

	_options_button = UiArt.make_button("Options", Vector2(270, 74), 24, UiArt.ICON_OPTIONS)
	_options_button.pressed.connect(show_options)
	_entry_scene.register_hotspot("tuning_lyre", _options_button, Rect2(840, 540, 270, 74),
		"Tuning Lyre · Audio & Violence", "lyre")

	# Sprint 11 (Job 69): approved Option 3 Entry Forum and fitted hotspots.
	_entry_scene.fitted_scene = true
	_entry_scene.set_scene("entry", str(Sprint11Scenes.SCENES["entry_forum"]["path"]),
		"ROMAN FORUM", "Tap a landmark in the Roman square to begin")
	_entry_scene.show_fitted_hotspot("recruitment_notice", "entry_forum", "career", "Start New Career")
	_entry_scene.show_fitted_hotspot("arena_arch", "entry_forum", "free_play", "Quick Bout")
	_entry_scene.show_fitted_hotspot("scholars_column", "entry_forum", "about", "Atlas & Latin")
	_entry_scene.show_fitted_hotspot("tuning_lyre", "entry_forum", "options", "Audio & Violence")
	# Job 79: the Retiarius loads a career; the Colosseum starts Free Play.
	_entry_scene.show_fitted_hotspot("wax_tablets", "entry_forum", "load_career", "Load Career · 10 Slots")

	_start_button = _free_play_button

	# Job 45: one-tap English / Latin terminology pill, top-right corner,
	# clear of the centred crest and of all five hotspots (which start at y 290).
	_terms_button = Terminology.make_toggle_button(Vector2(210, 52), 20)
	_terms_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_terms_button.offset_left = -226.0
	_terms_button.offset_right = -16.0
	_terms_button.offset_top = 14.0
	_terms_button.offset_bottom = 66.0
	screen.add_child(_terms_button)
	return screen

func _panel_column(screen: Control) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(center)
	var panel := UiArt.make_panel(22)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	return column


func _build_free_play_screen() -> Control:
	var screen := _make_screen()
	var column := _panel_column(screen)
	column.add_child(_make_label("FREE PLAY", 52, Color(0.95, 0.8, 0.4)))
	column.add_child(_make_type_row("You", "player"))
	column.add_child(_make_type_row("Opponent", "opponent"))
	column.add_child(_make_arena_row())
	_murmillo_options_row = _make_murmillo_options_row()
	column.add_child(_murmillo_options_row)
	_refresh_murmillo_options_ui()
	var cta := HBoxContainer.new()
	cta.alignment = BoxContainer.ALIGNMENT_CENTER
	cta.add_theme_constant_override("separation", 24)
	column.add_child(cta)
	_free_play_back_button = UiArt.make_button("Back", Vector2(220, 76), 28, UiArt.ICON_BACK)
	_free_play_back_button.pressed.connect(show_title)
	cta.add_child(_free_play_back_button)
	_start_fight_button = UiArt.make_button("Start Fight", Vector2(340, 76), 32, "", true)
	_start_fight_button.pressed.connect(func() -> void: start_pressed.emit())
	cta.add_child(_start_fight_button)
	column.add_child(_make_label(
		"Move: A / D or arrows    Attacks: J / K    Signature: U    Block: L or Shift    Roll: Space", 18, Color(0.9, 0.9, 0.9)))
	screen.visible = false
	return screen


func _make_arena_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var label := _make_label("Arena", 24, Color.WHITE)
	label.custom_minimum_size = Vector2(140, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	_arena_prev_button = UiArt.make_button("<", Vector2(72, 56), 26)
	_arena_prev_button.pressed.connect(cycle_arena.bind(-1))
	row.add_child(_arena_prev_button)
	_arena_value_button = UiArt.make_button("", Vector2(430, 56), 20)
	_arena_value_button.pressed.connect(cycle_arena_region.bind(1))
	row.add_child(_arena_value_button)
	_arena_value_label = _arena_value_button
	_arena_next_button = UiArt.make_button(">", Vector2(72, 56), 26)
	_arena_next_button.pressed.connect(cycle_arena.bind(1))
	row.add_child(_arena_next_button)
	_refresh_arena_selector()
	return row


func _refresh_arena_selector() -> void:
	if _arena_value_label == null:
		return
	var data := HistoricalData.get_amphitheatre(_selected_arena_id)
	var period := str(data["games_period"]).split(" (")[0]
	var ids := HistoricalData.AMPHITHEATRE_ORDER
	var idx := ids.find(_selected_arena_id)
	_arena_value_label.text = "%s  (%s)   %d/%d" % [str(data["name"]), period, idx + 1, ids.size()]


func _build_new_career_screen() -> Control:
	var screen := _make_screen()
	var column := _panel_column(screen)
	column.add_theme_constant_override("separation", 8)
	column.add_child(_make_label("START NEW CAREER", 46, Color(0.95, 0.8, 0.4)))
	_new_career_subtitle = _make_label("Capua, 73 BC", 20, Color.WHITE)
	column.add_child(_new_career_subtitle)
	column.add_child(_make_role_row())
	_career_type_row = _make_career_type_row()
	column.add_child(_career_type_row)
	_slave_lanista_assign_label = _make_label("Lanista assigns your style from your rolled physique & stats", 19, Color(0.95, 0.85, 0.55))
	column.add_child(_slave_lanista_assign_label)
	_origin_row = _make_origin_row()
	column.add_child(_origin_row)
	column.add_child(_make_era_row())
	# Sprint 1: show (and allow changing) the slot the new career autosaves into.
	var slot_row := HBoxContainer.new()
	slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(slot_row)
	_new_career_slot_button = UiArt.make_button("Autosave slot: 1", Vector2(420, 56), 20)
	_new_career_slot_button.pressed.connect(func() -> void: new_career_slot_pressed.emit())
	slot_row.add_child(_new_career_slot_button)
	var cta := HBoxContainer.new()
	cta.alignment = BoxContainer.ALIGNMENT_CENTER
	cta.add_theme_constant_override("separation", 24)
	column.add_child(cta)
	_new_career_back_button = UiArt.make_button("Back", Vector2(220, 76), 28, UiArt.ICON_BACK)
	_new_career_back_button.pressed.connect(show_title)
	cta.add_child(_new_career_back_button)
	_start_career_button = UiArt.make_button("Start Career", Vector2(340, 76), 32, UiArt.ICON_NEW_CAREER, true)
	_start_career_button.pressed.connect(func() -> void: career_pressed.emit())
	cta.add_child(_start_career_button)
	screen.visible = false
	return screen


var _new_career_slot_button: Button


func get_new_career_slot_button() -> Button:
	return _new_career_slot_button


func set_new_career_slot_text(text: String) -> void:
	if _new_career_slot_button != null:
		_new_career_slot_button.text = text


func _make_toggle_row(caption: String, store: Dictionary, is_music: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var label := _make_label(caption, 26, Color.WHITE)
	label.custom_minimum_size = Vector2(230, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	for on in [true, false]:
		var button := UiArt.make_button("On" if on else "Off", Vector2(170, 68), 28)
		button.set_meta("on", on)
		button.pressed.connect(_on_toggle_button.bind(is_music, on))
		store[on] = button
		row.add_child(button)
	return row


func _on_toggle_button(is_music: bool, on: bool) -> void:
	var settings := get_node_or_null("/root/Settings")
	if is_music:
		_music_on = on
		if settings != null:
			settings.set_music_enabled(on)
		music_toggled.emit(on)
	else:
		_sfx_on = on
		if settings != null:
			settings.set_sfx_enabled(on)
		sfx_toggled.emit(on)
	_refresh_toggle_buttons()


func _refresh_toggle_buttons() -> void:
	for is_music in [true, false]:
		var store: Dictionary = _music_buttons if is_music else _sfx_buttons
		var state: bool = _music_on if is_music else _sfx_on
		for on in store:
			var button: Button = store[on]
			button.modulate = Color(1.0, 0.86, 0.4) if bool(on) == state else Color(0.72, 0.72, 0.76)


func get_music_choice() -> bool:
	return _music_on


func get_sfx_choice() -> bool:
	return _sfx_on


## Job 45: Options row "Terms" with English / Latin choices (same setting as the pills).
func _make_terms_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var label := _make_label("Terms", 26, Color.WHITE)
	label.custom_minimum_size = Vector2(230, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	for latin in [false, true]:
		var button := UiArt.make_button("Latin" if latin else "English", Vector2(170, 60), 26)
		button.set_meta("terms_toggle", true)
		button.set_meta("latin", latin)
		button.pressed.connect(func() -> void: Terminology.set_use_latin(latin))
		_terms_option_buttons[latin] = button
		row.add_child(button)
	_refresh_terms_buttons()
	return row


func _refresh_terms_buttons() -> void:
	var latin := Terminology.use_latin()
	for k in _terms_option_buttons:
		var b: Button = _terms_option_buttons[k]
		b.modulate = Color(1.0, 0.86, 0.4) if bool(k) == latin else Color(0.72, 0.72, 0.76)


func get_terms_button() -> Button:
	return _terms_button


func get_terms_option_button(latin: bool) -> Button:
	return _terms_option_buttons.get(latin, null) as Button


func _on_terms_changed(_latin: bool) -> void:
	_refresh_terms_buttons()
	Terminology.apply_tree(self)
	if _entry_scene != null:
		_entry_scene.queue_redraw()


func _build_options_screen() -> Control:
	var screen := _make_screen()
	var column := _panel_column(screen)
	column.add_theme_constant_override("separation", 18)
	column.add_child(_make_label("OPTIONS", 56, Color(0.95, 0.8, 0.4)))
	column.add_child(_make_toggle_row("Music", _music_buttons, true))
	column.add_child(_make_toggle_row("Sound Effects", _sfx_buttons, false))
	column.add_child(_make_violence_row())
	column.add_child(_make_terms_row())
	_options_back_button = UiArt.make_button("Back", Vector2(240, 76), 28, UiArt.ICON_BACK)
	_options_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_options_back_button.pressed.connect(show_title)
	column.add_child(_options_back_button)
	screen.visible = false
	return screen


func _make_career_type_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var label := _make_label("You", 24, Color.WHITE)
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
		button.custom_minimum_size = Vector2(190, 56)
		button.add_theme_font_size_override("font_size", 22)
		button.set_meta("kind", kind)
		UiArt.style_button(button)
		button.pressed.connect(_on_type_button.bind("player", kind))
		_career_type_buttons.append(button)
		grid.add_child(button)
	_refresh_career_type_buttons()
	return row


func _refresh_career_type_buttons() -> void:
	# Job 58: Slaves don't choose their gladiator type; the lanista assigns it by stats.
	var is_slave_role := _selected_role == CareerState.Role.SLAVE
	if _career_type_row != null:
		_career_type_row.visible = not is_slave_role
	if _slave_lanista_assign_label != null:
		_slave_lanista_assign_label.visible = is_slave_role
	if _origin_row != null:
		_origin_row.visible = (_selected_role == CareerState.Role.SLAVE)
		_refresh_origin_buttons()
	for button in _career_type_buttons:
		var selected := int(button.get_meta("kind")) == _player_kind
		button.modulate = Color(1.0, 0.86, 0.4) if selected else Color(0.82, 0.82, 0.86)


func _build_result_screen() -> Control:
	var screen := _make_screen()
	var column := _make_column(screen)
	_result_label = _make_label("Victory", 110, Color.WHITE)
	column.add_child(_result_label)
	_result_detail_label = _make_label("", 30, Color(0.96, 0.92, 0.84))
	_result_detail_label.visible = false
	column.add_child(_result_detail_label)
	column.add_child(_make_type_row("You", "player"))
	column.add_child(_make_type_row("Opponent", "opponent"))
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 32)
	column.add_child(actions)
	_restart_button = _make_button("Restart")
	_restart_button.custom_minimum_size = Vector2(340, 96)
	_restart_button.pressed.connect(func() -> void: restart_pressed.emit())
	actions.add_child(_restart_button)
	_free_play_title_button = _make_button("Return to Title")
	_free_play_title_button.name = "FreePlayReturnToTitle"
	_free_play_title_button.custom_minimum_size = Vector2(340, 96)
	Terminology.set_bilingual(_free_play_title_button, "Redi ad Initium", "Return to Title")
	_free_play_title_button.pressed.connect(func() -> void: free_play_title_pressed.emit())
	actions.add_child(_free_play_title_button)
	_restart_button.focus_neighbor_right = _restart_button.get_path_to(_free_play_title_button)
	_free_play_title_button.focus_neighbor_left = _free_play_title_button.get_path_to(_restart_button)
	return screen


func _make_screen() -> Control:
	var screen := ColorRect.new()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	UiArt.style_button(button)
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


## Sprint 9 (Job 41): Slave origin selector on New Career screen (Fik Meijer).
func _make_origin_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var lbl := _make_label("Origin:", 20, Color(0.95, 0.84, 0.48))
	row.add_child(lbl)
	var opts := [
		["pow", "Prisoner of War"],
		["criminal", "Condemned Criminal"],
		["market", "Slave Market"],
	]
	_origin_buttons.clear()
	for pair in opts:
		var oid := str(pair[0])
		var btn := UiArt.make_button(str(pair[1]), Vector2(210, 54), 17)
		btn.pressed.connect(func() -> void: select_origin(oid))
		_origin_buttons[oid] = btn
		row.add_child(btn)
	_refresh_origin_buttons()
	return row


func select_origin(origin_id: String) -> void:
	if _origin_buttons.has(origin_id):
		_selected_origin_id = origin_id
		_refresh_origin_buttons()


func get_selected_origin_id() -> String:
	return _selected_origin_id


func _refresh_origin_buttons() -> void:
	for oid in _origin_buttons.keys():
		var b: Button = _origin_buttons[oid]
		b.modulate = Color(1.0, 0.88, 0.42) if str(oid) == _selected_origin_id else Color(0.78, 0.78, 0.82)

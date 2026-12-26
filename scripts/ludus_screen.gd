class_name LudusScreen
extends Control
## Phase 1, 2 & Sprint 2 (Jobs 9, 10 & 30): Capua Ludus management screen,
## persistent top status bar, auctoramentum contracts, palus training,
## quarterly calendar, and post-bout 3-way Rudis/contract choice screen.
## Fits cleanly within 1280 x 720 with large, touch-friendly buttons.

signal action_requested(action_id: String)
signal enter_arena_pressed
signal return_to_ludus_pressed
signal new_career_pressed
signal back_to_title_pressed
signal contract_selected(index: int)
signal auctoramentum_signed(index: int)
signal fighter_selected(index: int)
signal recruit_requested
signal promote_career_pressed
signal become_lanista_pressed
signal continue_free_pressed
signal retire_free_pressed
## Job 24: open the 10-slot screen in Save mode.
signal save_career_pressed
## Sprint 4: open the Amphitheatres Atlas from the Ludus.
signal amphitheatres_pressed

var _outer_root: Control
var _ludus_view: Control
var _result_view: Control

# Sprint 2: Persistent top status bar across Ludus & Career Result screens.
var _status_bar: PanelContainer
var _bar_hp_label: Label
var _bar_stats_label: Label
var _bar_money_label: Label
var _bar_rank_label: Label
var _bar_pop_bar: ProgressBar
var _bar_pop_label: Label
var _bar_date_label: Label

# Ludus view widgets.
var _header_label: Label
var _status_header_label: Label
var _status_label: Label
var _stats_label: Label
var _bout_header_label: Label
var _bout_label: Label
var _actions_label: Label
var _log_label: Label
var _action_buttons: Dictionary = {}
var _enter_arena_button: Button
var _title_button: Button
var _save_button: Label  ## Sprint 1: subtle "Autosaved · Slot N" indicator (no manual save).
var _arenas_button: Button

# Phase 2 & Sprint 2: Free Gladiator weekly pairings + auctoramentum offers.
var _auctoramentum_row: HBoxContainer
var _auctoramentum_buttons: Array[Button] = []
var _contract_row: HBoxContainer
var _contract_buttons: Array[Button] = []

# Phase 2: Lanista roster panel.
var _roster_panel: PanelContainer
var _roster_buttons: Array[Button] = []
var _recruit_button: Button

# Career result view widgets (Sprint 2: supports 3-way Rudis / contract choice).
var _res_title_label: Label
var _res_body_label: Label
var _res_primary_button: Button
var _res_alt_button: Button
var _res_retire_button: Button
var _res_secondary_button: Button
var _last_outcome := "win"

# Sprint 3 (Job 31): edictum poster card, cena libera choice and exit gate line.
var _edictum_panel: PanelContainer
var _edictum_label: Label
var _cena_button: Button
var _cena_overlay: Control
var _cena_status_label: Label
var _cena_buttons: Dictionary = {}
var _cena_career: CareerState = null
var _res_gate_label: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.05, 0.03, 0.02, 0.86)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 20)
	outer_margin.add_theme_constant_override("margin_right", 20)
	outer_margin.add_theme_constant_override("margin_top", 10)
	outer_margin.add_theme_constant_override("margin_bottom", 10)
	add_child(outer_margin)
	_outer_root = outer_margin

	var shell_col := VBoxContainer.new()
	shell_col.add_theme_constant_override("separation", 8)
	outer_margin.add_child(shell_col)

	_status_bar = _build_status_bar()
	shell_col.add_child(_status_bar)

	var content_stack := MarginContainer.new()
	content_stack.add_theme_constant_override("margin_left", 0)
	content_stack.add_theme_constant_override("margin_right", 0)
	content_stack.add_theme_constant_override("margin_top", 0)
	content_stack.add_theme_constant_override("margin_bottom", 0)
	content_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell_col.add_child(content_stack)

	_ludus_view = _build_ludus_view()
	_result_view = _build_result_view()
	content_stack.add_child(_ludus_view)
	content_stack.add_child(_result_view)
	_ludus_view.visible = false
	_result_view.visible = false
	_cena_overlay = _build_cena_overlay()
	add_child(_cena_overlay)
	_cena_overlay.visible = false
	# Built on first open, so screens that never open it keep their node tree.


func show_ludus(career: CareerState) -> void:
	visible = true
	_status_bar.visible = true
	_ludus_view.visible = true
	_result_view.visible = false
	refresh(career)
	if not _enter_arena_button.disabled:
		_enter_arena_button.grab_focus()


func show_career_result(career: CareerState, outcome: Dictionary) -> void:
	visible = true
	_status_bar.visible = true
	_ludus_view.visible = false
	_result_view.visible = true
	_refresh_status_bar(career)
	_last_outcome = str(outcome.get("outcome", "win"))
	var opp_name := str(outcome.get("opponent_name", "Opponent"))
	_res_alt_button.visible = false
	_res_retire_button.visible = false

	match _last_outcome:
		"win":
			_res_title_label.text = "VICTORY IN CAPUA"
			_res_title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
			var clean_note := " (Clean +5 Fame)" if bool(outcome.get("clean_win", false)) else ""
			var who := str(outcome.get("fighter_name", "You"))
			var share_pct := int(outcome.get("bonus_share_pct", 0))
			var share_note := (" (incl. +%d%% share)" % share_pct) if share_pct > 0 else ""
			var xp_gain := int(outcome.get("xp_gain", 0))
			var lv_note := " · LEVEL UP -> Lv %d!" % career.level if bool(outcome.get("leveled_up", false)) else ""
			var next_line := "Next: %s · Bout %d / %d" % [career.current_date_label(), career.bout_number, career.stage_total_bouts()]
			if career.role == CareerState.Role.FREE_GLADIATOR:
				if career.has_active_contract():
					next_line = "Auctoramentum: %d / %d bouts left · %s" % [
						int(career.active_contract.get("bouts_remaining", 0)),
						int(career.active_contract.get("bouts_total", 0)),
						career.current_date_label()]
				else:
					next_line = "Next: %s · Bout %d / %d" % [career.current_date_label(), career.bout_number, career.stage_total_bouts()]
			elif career.role == CareerState.Role.LANISTA:
				next_line = "Ludus Record: %d Wins · Fame: %d · %s" % [
					career.lanista_wins, career.fame, career.current_date_label()]
			_res_body_label.text = (
				"%s defeated %s!\n\n" +
				"Purse: +%d Denarii%s   |   Fame: +%d%s\n" +
				"XP: +%d (%s · Lv %d)%s\n" +
				"Remaining HP: %d / 100   |   Gear Wear: -%d%%\n\n" +
				"%s"
			) % [
				who,
				opp_name,
				int(outcome.get("purse", 0)),
				share_note,
				int(outcome.get("fame_gain", 0)),
				clean_note,
				xp_gain,
				career.ludus_rank_name(),
				career.level,
				lv_note,
				int(outcome.get("remaining_hp", 0)),
				int(outcome.get("gear_wear", 0)),
				next_line,
			]
			_res_primary_button.text = "Return to Ludus"
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
		"missio":
			_res_title_label.text = "DEFEATED — MISSIO GRANTED"
			_res_title_label.add_theme_color_override("font_color", Color(0.92, 0.72, 0.35))
			var who_m := str(outcome.get("fighter_name", "You"))
			_res_body_label.text = (
				"%s fell to %s, but the crowd called for mercy.\n\n" +
				"Missio survival chance: %d%%\n" +
				"Recovered to %d / 100 HP   |   Fame: +%d   |   Gear Wear: -%d%%\n\n" +
				"Calendar: %s — heal and train before returning to the sand."
			) % [
				who_m,
				opp_name,
				int(round(float(outcome.get("missio_chance", 0.5)) * 100.0)),
				int(outcome.get("remaining_hp", 25)),
				int(outcome.get("fame_gain", 2)),
				int(outcome.get("gear_wear", 0)),
				career.current_date_label(),
			]
			_res_primary_button.text = "Return to Ludus"
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
		"draw":
			var ovation := bool(outcome.get("ovation", false))
			_res_title_label.text = "STANTES MISSI — DRAW" if ovation else "BOUT DRAWN"
			_res_title_label.add_theme_color_override("font_color", Color(0.94, 0.84, 0.48))
			var who_d := str(outcome.get("fighter_name", "You"))
			var note_d := "The crowd rose in an ovation and both left the sand standing." if ovation else "Time ran out and both fighters left the sand without a verdict."
			_res_body_label.text = (
				"%s fought %s to a standstill.\n\n%s\n\n" +
				"Fame: +%d   |   Remaining HP: %d / 100   |   Gear Wear: -%d%%\n" +
				"Calendar: %s"
			) % [
				who_d,
				opp_name,
				note_d,
				int(outcome.get("fame_gain", 0)),
				int(outcome.get("remaining_hp", 50)),
				int(outcome.get("gear_wear", 0)),
				career.current_date_label(),
			]
			_res_primary_button.text = "Return to Ludus"
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
		"missus_periit":
			_res_title_label.text = "MISSUS PERIIT — DIED OF WOUNDS"
			_res_title_label.add_theme_color_override("font_color", Color(0.90, 0.42, 0.34))
			var lan_ok := career.role == CareerState.Role.LANISTA and career.active
			var note_p := "Your ludus endures with %d living fighter(s)." % career.living_roster_count() if lan_ok else "Your unlocked legacy roles remain saved for future runs."
			_res_body_label.text = (
				"Spared in the arena (MITTE), but later died of his wounds in the infirmary.\n\n" +
				"%s\n\n" +
				"Record: %d Wins / %d Losses   |   Fame: %d\n\n%s"
			) % [
				str(outcome.get("cause_of_death", "Died of wounds after missio.")),
				career.wins,
				career.losses,
				career.fame,
				note_p,
			]
			_res_primary_button.text = "Return to Ludus" if lan_ok else "New Career"
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
		"dead":
			_res_title_label.text = "FALLEN IN THE SAND"
			_res_title_label.add_theme_color_override("font_color", Color(0.92, 0.34, 0.30))
			_res_body_label.text = (
				"%s\n\n" +
				"Role: %s   |   Class: %s   |   %s (Lv %d)\n" +
				"Record: %d Wins / %d Losses (%d Missio)   |   Fame: %d\n\n" +
				"Permadeath ends this career. Your unlocked legacy roles remain saved."
			) % [
				str(outcome.get("cause_of_death", "Slain in the arena.")),
				career.role_name(),
				Fighter.class_name_of(career.player_kind),
				career.ludus_rank_name(),
				career.level,
				career.wins,
				career.losses,
				career.missio_count,
				career.fame,
			]
			_res_primary_button.text = "New Career"
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
		"freed":
			_res_title_label.text = "THE RUDIS IS YOURS — CHOOSE YOUR PATH"
			_res_title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
			_res_body_label.text = (
				"You defeated %s and won the wooden sword of freedom (%s)!\n\n" +
				"%s (%s · Lv %d)   |   Wins: %d   |   Fame: %d   |   Purse: %dd (+%dd bonus)\n\n" +
				"Choose your future as a free man:\n" +
				"1) Sign an auctoramentum contract (keep fighting, 25%% bonus share)\n" +
				"2) Become a lanista (found your own Capua ludus)\n" +
				"3) Retire honorably as a free man (recorded in Legacy)"
			) % [
				opp_name,
				career.current_date_label(),
				Fighter.class_name_of(career.player_kind),
				career.ludus_rank_name(),
				career.level,
				career.wins,
				career.fame,
				career.denarii,
				CareerState.RUDIS_FREEDOM_BONUS,
			]
			_res_primary_button.text = "Sign Auctoramentum"
			_res_alt_button.text = "Become a Lanista"
			_res_alt_button.visible = true
			_res_retire_button.text = "Retire as Free Man"
			_res_retire_button.visible = true
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
		"free_champion":
			_res_title_label.text = "AUCTORAMENTUM FULFILLED — CHOOSE YOUR PATH"
			_res_title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
			_res_body_label.text = (
				"You defeated %s and completed your contract (%s)!\n\n" +
				"%s (%s · Lv %d)   |   Wins: %d   |   Fame: %d   |   Treasury: %dd\n\n" +
				"Choose your next step:\n" +
				"1) Found Your Ludus (Become Lanista, +%dd capital)\n" +
				"2) Sign a New Auctoramentum (keep fighting at 25%% bonus share)\n" +
				"3) Retire Honorably as a Free Man (recorded in Legacy)"
			) % [
				opp_name,
				career.current_date_label(),
				Fighter.class_name_of(career.player_kind),
				career.ludus_rank_name(),
				career.level,
				career.wins,
				career.fame,
				career.denarii,
				CareerState.LANISTA_PROMOTION_BONUS,
			]
			_res_primary_button.text = "Become a Lanista"
			_res_alt_button.text = "Sign New Auctoramentum"
			_res_alt_button.visible = true
			_res_retire_button.text = "Retire Honorably"
			_res_retire_button.visible = true
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
		"retired":
			_res_title_label.text = "HONORABLE RETIREMENT — FREE MAN"
			_res_title_label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.55))
			_res_body_label.text = (
				"You hung up the wooden rudis and walked away a free Roman citizen.\n\n" +
				"Class: %s   |   Rank: %s (Lv %d)\n" +
				"Career Record: %d Wins / %d Losses   |   Fame: %d   |   Savings: %d Denarii\n" +
				"Retired in: %s\n\n" +
				"Your honorable retirement is recorded in Legacy, and Free Gladiator is unlocked."
			) % [
				Fighter.class_name_of(career.player_kind),
				career.ludus_rank_name(),
				career.level,
				career.wins,
				career.losses,
				career.fame,
				career.denarii,
				career.current_date_label(),
			]
			_res_primary_button.text = "New Career"
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
		"fighter_dead":
			_res_title_label.text = "GLADIATOR FALLEN IN THE SAND"
			_res_title_label.add_theme_color_override("font_color", Color(0.92, 0.42, 0.36))
			var living := int(outcome.get("living_count", career.living_roster_count()))
			var next_hint := "Select another fighter from your roster." if living > 0 else "Recruit a new gladiator in your ludus to continue."
			_res_body_label.text = (
				"%s\n\n" +
				"Living Fighters: %d / %d   |   Treasury: %d Denarii   |   Fame: %d\n\n" +
				"%s"
			) % [
				str(outcome.get("cause_of_death", "Your gladiator fell in the arena.")),
				living,
				CareerState.LANISTA_MAX_ROSTER,
				career.denarii,
				career.fame,
				next_hint,
			]
			_res_primary_button.text = "Return to Ludus"
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
		"bankrupt":
			_res_title_label.text = "LUDUS BANKRUPT"
			_res_title_label.add_theme_color_override("font_color", Color(0.90, 0.35, 0.32))
			_res_body_label.text = (
				"%s\n\n" +
				"Calendar: %s   |   Lanista Wins: %d   |   Final Fame: %d\n\n" +
				"Your unlocked legacy roles remain saved for future runs."
			) % [
				str(outcome.get("cause_of_death", "Your Capua ludus closed its doors.")),
				career.current_date_label(),
				career.lanista_wins,
				career.fame,
			]
			_res_primary_button.text = "New Career"
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
		"lanista_milestone":
			_res_title_label.text = "MASTER OF CAPUA"
			_res_title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
			_res_body_label.text = (
				"Your Capua ludus reigns supreme after defeating %s!\n\n" +
				"Lanista Wins: %d   |   Reputation: %d Fame   |   Treasury: %d Denarii\n" +
				"Living Roster: %d / %d Gladiators   |   %s\n\n" +
				"All Campania knows your school's name. Keep managing your ludus or return to Title."
			) % [
				opp_name,
				career.lanista_wins,
				career.fame,
				career.denarii,
				career.living_roster_count(),
				CareerState.LANISTA_MAX_ROSTER,
				career.current_date_label(),
			]
			_res_primary_button.text = "Keep Managing Ludus"
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
	_refresh_gate_label(career, _last_outcome)
	_res_primary_button.grab_focus()


## Sprint 3: edictum poster text and cena libera button state.
func _refresh_sprint3(career: CareerState) -> void:
	if _edictum_label == null:
		return
	var arena_name := str(career.current_arena_data().get("name", "the arena"))
	_edictum_label.text = FactionsRituals.edictum_text(arena_name, career.current_date_label(),
		career.active_fighter_display_name(), career.player_kind, career.opponent_rank,
		career.opponent_kind, career.crowd_scutarii_share())
	if _cena_button != null:
		_cena_button.text = "CENA LIBERA: %s" % FactionsRituals.cena_label(career.cena_choice).to_upper() 			if career.cena_choice != "" else "CENA LIBERA (eve banquet)"
		_cena_button.disabled = not career.can_enter_arena()


func _refresh_gate_label(career: CareerState, outcome: String) -> void:
	if _res_gate_label == null:
		return
	var gate := FactionsRituals.exit_gate(outcome)
	if gate.is_empty():
		_res_gate_label.visible = false
		return
	_res_gate_label.visible = true
	var txt := str(gate["line"])
	if not career.last_faction_note.is_empty() and outcome in ["win", "missio", "draw", "freed", "free_champion", "lanista_milestone", "dead", "fighter_dead", "missus_periit", "bankrupt"]:
		txt += "
" + career.last_faction_note
	_res_gate_label.text = txt
	_res_gate_label.add_theme_color_override("font_color",
		Color(0.92, 0.50, 0.42) if str(gate["id"]) == "libitinensis" else Color(0.70, 0.92, 0.62))


func _build_cena_overlay() -> Control:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.01, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var card := _make_card(18)
	card.custom_minimum_size = Vector2(760, 380)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	col.add_child(_make_label("CENA LIBERA - the eve-of-bout banquet", 28, Color(0.96, 0.82, 0.42)))
	col.add_child(_make_label("The sponsor's free meal on the evening before the munus, watched by some of the crowd.", 16, Color(0.92, 0.88, 0.78)))
	_cena_status_label = _make_label("", 16, Color(0.95, 0.88, 0.68))
	col.add_child(_cena_status_label)
	for choice in FactionsRituals.CENA_CHOICES:
		var b := _make_styled_button("%s  -  %s" % [FactionsRituals.cena_label(choice), FactionsRituals.cena_effect_text(choice)], Vector2(640, 54), 18)
		b.pressed.connect(func() -> void:
			close_cena()
			cena_choice_requested.emit(choice))
		_cena_buttons[choice] = b
		col.add_child(b)
	var skip := _make_styled_button("Skip the cena libera (no effect)", Vector2(640, 50), 17)
	skip.pressed.connect(func() -> void:
		close_cena()
		cena_choice_requested.emit(""))
	_cena_buttons["skip"] = skip
	col.add_child(skip)
	return overlay


func open_cena() -> void:
	if _cena_overlay == null:
		return
	if _cena_career != null:
		_cena_status_label.text = "Current choice: %s" % FactionsRituals.cena_label(_cena_career.cena_choice)
	_cena_overlay.visible = true


func close_cena() -> void:
	if _cena_overlay != null:
		_cena_overlay.visible = false


func is_cena_visible() -> bool:
	return _cena_overlay != null and _cena_overlay.visible


func get_cena_button() -> Button:
	return _cena_button


func get_cena_choice_button(choice: String) -> Button:
	return _cena_buttons.get(choice if choice != "" else "skip", null)


func get_edictum_text() -> String:
	return _edictum_label.text if _edictum_label != null else ""


func get_result_gate_text() -> String:
	return _res_gate_label.text if _res_gate_label != null and _res_gate_label.visible else ""


func hide_screen() -> void:
	close_cena()
	close_gear()
	visible = false
	_ludus_view.visible = false
	_result_view.visible = false


func is_ludus_visible() -> bool:
	return visible and _ludus_view.visible


func is_career_result_visible() -> bool:
	return visible and _result_view.visible


func get_ludus_root() -> Control:
	return _outer_root


func get_result_root() -> Control:
	return _result_view


func get_status_bar() -> PanelContainer:
	return _status_bar


func get_popularity_bar() -> ProgressBar:
	return _bar_pop_bar


func get_status_bar_texts() -> Dictionary:
	return {
		"hp": _bar_hp_label.text,
		"stats": _bar_stats_label.text,
		"money": _bar_money_label.text,
		"rank": _bar_rank_label.text,
		"popularity": _bar_pop_label.text,
		"date": _bar_date_label.text,
	}


func get_action_button(action_id: String) -> Button:
	return _action_buttons.get(action_id, null)


func get_enter_arena_button() -> Button:
	return _enter_arena_button


func get_contract_button(index: int) -> Button:
	if index >= 0 and index < _contract_buttons.size():
		return _contract_buttons[index]
	return null


func get_auctoramentum_button(index: int) -> Button:
	if index >= 0 and index < _auctoramentum_buttons.size():
		return _auctoramentum_buttons[index]
	return null


func get_roster_button(index: int) -> Button:
	if index >= 0 and index < _roster_buttons.size():
		return _roster_buttons[index]
	return null


func get_recruit_button() -> Button:
	return _recruit_button


## Sprint 1: kept for callers that check the header slot; returns the Autosaved label.
func get_save_career_button() -> Control:
	return _save_button


func get_autosave_label() -> Label:
	return _save_button


func get_arenas_button() -> Button:
	return _arenas_button


func get_result_primary_button() -> Button:
	return _res_primary_button


func get_result_alt_button() -> Button:
	return _res_alt_button


func get_result_retire_button() -> Button:
	return _res_retire_button


func get_result_secondary_button() -> Button:
	return _res_secondary_button


func _refresh_status_bar(career: CareerState) -> void:
	if _status_bar == null:
		return
	var hp_int := int(round(career.health))
	_bar_hp_label.text = "HP %d/100" % hp_int
	if hp_int >= 65:
		_bar_hp_label.add_theme_color_override("font_color", Color(0.55, 0.92, 0.55))
	elif hp_int >= 35:
		_bar_hp_label.add_theme_color_override("font_color", Color(0.96, 0.80, 0.36))
	else:
		_bar_hp_label.add_theme_color_override("font_color", Color(0.95, 0.40, 0.36))

	var eff := career.effective_stat_deltas()
	_bar_stats_label.text = "STR %+d%% · END %+d%% · SKL %+d%%" % [
		int(round(float(eff["strength"]) * 100.0)),
		int(round(float(eff["endurance"]) * 100.0)),
		int(round(float(eff["skill"]) * 100.0)),
	]
	_bar_money_label.text = "%d Denarii" % career.denarii
	_bar_rank_label.text = "%s · Lv %d · %s" % [career.ludus_rank_name(), career.level, career.role_name()]
	_bar_pop_bar.value = clampf(float(career.fame), 0.0, 100.0)
	_bar_pop_label.text = "Pop %d" % career.fame
	_bar_date_label.text = career.current_date_label()


func refresh(career: CareerState) -> void:
	_cena_career = career
	_refresh_sprint3(career)
	_gear_career = career
	if is_gear_visible():
		_refresh_gear()
	_refresh_status_bar(career)
	if _save_button != null:
		_save_button.text = "Autosaved · Slot %d" % career.current_slot if career.current_slot >= 1 else "Autosave"
	var spec := career.current_bout_spec()
	var is_free := career.role == CareerState.Role.FREE_GLADIATOR
	var is_lanista := career.role == CareerState.Role.LANISTA

	var arena_info := career.current_arena_data()
	var milestone := career.current_milestone()
	var arena_short := str(arena_info["name"]).to_upper()
	if is_free:
		_header_label.text = "FREE GLADIATOR · %s · BOUT %d/%d" % [
			arena_short, career.bout_number, career.stage_total_bouts()]
	elif is_lanista:
		_header_label.text = "LANISTA · %s · WINS %d" % [
			arena_short, career.lanista_wins]
	else:
		_header_label.text = "CAPUA LUDUS · %s · BOUT %d/%d" % [
			arena_short, career.bout_number, career.stage_total_bouts()]

	# Roster panel (Lanista only).
	_roster_panel.visible = is_lanista
	if is_lanista:
		for i in _roster_buttons.size():
			var rbtn: Button = _roster_buttons[i]
			if i < career.roster.size():
				var rf: Dictionary = career.roster[i]
				var alive := bool(rf.get("alive", false))
				var rname := str(rf.get("name", "Fighter"))
				var rclass := Fighter.class_name_of(int(rf.get("kind", 0)))
				var rlv := maxi(1, int(rf.get("level", 1)))
				if alive:
					rbtn.text = "%s (Lv %d)\n%s · %d HP" % [rname, rlv, rclass, int(round(float(rf.get("health", 0.0))))]
					rbtn.disabled = false
					var is_sel := i == career.selected_fighter_index
					rbtn.modulate = Color(1.0, 0.88, 0.42) if is_sel else Color(0.82, 0.82, 0.85)
				else:
					rbtn.text = "%s\nFALLEN" % rname
					rbtn.disabled = true
					rbtn.modulate = Color(0.55, 0.35, 0.35, 0.75)
				rbtn.visible = true
			else:
				rbtn.text = "Empty Slot"
				rbtn.disabled = true
				rbtn.modulate = Color(0.5, 0.5, 0.52, 0.6)
				rbtn.visible = true
		_recruit_button.text = "Recruit\n(%dd)" % CareerState.RECRUIT_COST
		_recruit_button.disabled = not career.can_recruit()

	_status_header_label.text = "ACTIVE FIGHTER" if is_lanista else "YOUR GLADIATOR"
	if is_lanista and not career.can_enter_arena():
		_status_label.text = "No living fighter selected — recruit a gladiator (%dd)." % CareerState.RECRUIT_COST
		_stats_label.text = "Reputation: %d Fame   |   Treasury: %d Denarii" % [career.fame, career.denarii]
	else:
		var share_text := ""
		if career.role == CareerState.Role.SLAVE:
			share_text = "   |   Bonus Share: 20%"
		elif career.role == CareerState.Role.FREE_GLADIATOR:
			share_text = "   |   Bonus Share: 25%"
		_status_label.text = (
			"%s — %s (Lv %d · XP %d/%d)\n" +
			"Gear: %s (%d%%)%s%s"
		) % [
			career.active_fighter_display_name(),
			career.ludus_rank_name(),
			career.level,
			career.xp,
			CareerState.xp_for_next_level(career.level),
			career.gear_tier_name(),
			int(round(career.gear_condition)),
			"  [WORN!]" if career.gear_condition < CareerState.WEAR_THRESHOLD else "",
			share_text,
		]
		_stats_label.text = "Palus Training: STR %+d%% · END %+d%% · SKL %+d%% (Cap %+d%%)" % [
			int(round(career.strength_bonus * 100.0)),
			int(round(career.endurance_bonus * 100.0)),
			int(round(career.skill_bonus * 100.0)),
			int(round(career.train_cap_for_role() * 100.0)),
		]

	# Sprint 2: Free Gladiator auctoramentum offers vs active contract + weekly bout pairings.
	var show_auct_offers := is_free and not career.has_active_contract() and not career.contract_offers.is_empty()
	_auctoramentum_row.visible = show_auct_offers
	if show_auct_offers:
		for i in _auctoramentum_buttons.size():
			var abtn: Button = _auctoramentum_buttons[i]
			if i < career.contract_offers.size():
				var o: Dictionary = career.contract_offers[i]
				abtn.text = "%d Bouts · %s\n+%dd fee · %dd/bout" % [
					int(o["bouts_total"]),
					Fighter.class_name_of(int(o["locked_class"])),
					int(o["signing_fee"]),
					int(o["purse_per_bout"]),
				]
				abtn.visible = true
			else:
				abtn.visible = false

	_contract_row.visible = is_free and not show_auct_offers and career.contracts.size() >= 2
	if is_free:
		if show_auct_offers:
			_bout_header_label.text = "SIGN AN AUCTORAMENTUM (LOCKED CLASS · 25% BONUS SHARE)"
			_bout_label.text = "Pick a fixed-bout contract above, or fight under standard Capua terms (25%% share)."
		else:
			var ac := career.active_contract
			_bout_header_label.text = "AUCTORAMENTUM: %s (%d/%d BOUTS LEFT · LOCKED %s)" % [
				str(ac.get("label", "Contract")).to_upper(),
				int(ac.get("bouts_remaining", 0)),
				int(ac.get("bouts_total", 0)),
				Fighter.class_name_of(int(ac.get("locked_class", career.player_kind))).to_upper(),
			]
			for i in _contract_buttons.size():
				var cbtn: Button = _contract_buttons[i]
				if i < career.contracts.size():
					var c: Dictionary = career.contracts[i]
					var opp_c := "%s %s" % [str(c["rank"]), Fighter.class_name_of(int(c["opponent_kind"]))]
					cbtn.text = "%s\n%s · %dd (+25%%)" % [
						str(c["label"]), opp_c, int(c["purse"])]
					var sel := i == career.selected_contract_index
					cbtn.modulate = Color(1.0, 0.88, 0.42) if sel else Color(0.80, 0.80, 0.84)
			_bout_label.text = "Opponent: %s %s  |  Missio: %d%%  |  Arena: %s" % [
				career.opponent_rank,
				Fighter.class_name_of(career.opponent_kind),
				int(round(career.missio_survival_chance() * 100.0)),
				str(arena_info["name"]),
			]
	else:
		_bout_header_label.text = "SCHEDULED BOUT (REALISTIC PAIRING)"
		_bout_label.text = (
			"NEXT BOUT: %s %s   |   Arena: %s\n" +
			"Base Purse: %dd   |   Fame: +%d   |   Missio: %d%%   |   Era: %s"
		) % [
			career.opponent_rank,
			Fighter.class_name_of(career.opponent_kind),
			str(arena_info["name"]),
			int(spec["purse"]),
			int(spec["fame"]),
			int(round(career.missio_survival_chance() * 100.0)),
			str(milestone["title"]),
		]

	_actions_label.text = "Quarter Actions Left: %d / %d" % [career.actions_left, CareerState.ACTIONS_PER_WEEK]
	_log_label.text = career.last_log

	var btn_palus: Button = _action_buttons["palus_train"]
	btn_palus.text = "Palus Post Drill\n+35 XP · +2% END/SKL"
	btn_palus.disabled = not career.can_palus_train()

	var btn_str: Button = _action_buttons["train_strength"]
	btn_str.text = "Palus: Strength\n+4% STR · +20 XP"
	btn_str.disabled = not career.can_train("strength")

	var btn_end: Button = _action_buttons["train_endurance"]
	btn_end.text = "Palus: Endurance\n+4% END · +20 XP"
	btn_end.disabled = not career.can_train("endurance")

	var btn_skl: Button = _action_buttons["train_skill"]
	btn_skl.text = "Palus: Skill\n+4% SKL · +20 XP"
	btn_skl.disabled = not career.can_train("skill")

	var btn_rest: Button = _action_buttons["rest"]
	if career.will_use_medicus():
		btn_rest.text = "Infirmary (Medicus)\n+50 HP (%dd)" % CareerState.MEDICUS_COST
	else:
		btn_rest.text = "Rest in Cells\n+25 HP (Free)"
	btn_rest.disabled = not career.can_rest_or_heal()

	var btn_rq: Button = _action_buttons["rest_quarter"]
	btn_rq.text = "Rest a Quarter (Q+1)\n+40 HP · +25 XP"
	btn_rq.disabled = not career.can_rest_quarter()

	var btn_rep: Button = _action_buttons["repair"]
	btn_rep.text = "Repair Gear\nTo 100%% (%dd)" % CareerState.REPAIR_COST
	btn_rep.disabled = not career.can_repair_gear()

	var btn_upg: Button = _action_buttons["upgrade"]
	var upg_cost := career.next_upgrade_cost()
	if upg_cost > 0:
		btn_upg.text = "Upgrade Gear\n-> %s (%dd)" % [career.next_upgrade_name(), upg_cost]
	else:
		btn_upg.text = "Upgrade Gear\n%s (Max)" % career.gear_tier_name()
	btn_upg.disabled = not career.can_upgrade_gear()

	if career.can_enter_arena():
		_enter_arena_button.text = "ENTER ARENA (Q+1)"
		_enter_arena_button.disabled = false
	else:
		_enter_arena_button.text = "RECRUIT A FIGHTER FIRST"
		_enter_arena_button.disabled = true


func _build_status_bar() -> PanelContainer:
	var bar := _make_card(8)
	bar.custom_minimum_size = Vector2(0, 44)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(row)

	_bar_hp_label = _make_left_label("HP 100/100", 16, Color(0.55, 0.92, 0.55))
	row.add_child(_bar_hp_label)

	_bar_stats_label = _make_left_label("STR +0% · END +0% · SKL +0%", 15, Color(0.86, 0.90, 0.95))
	row.add_child(_bar_stats_label)

	_bar_money_label = _make_left_label("15 Denarii", 16, Color(0.98, 0.85, 0.40))
	row.add_child(_bar_money_label)

	_bar_rank_label = _make_left_label("Tiro · Lv 1 · Slave", 16, Color(0.96, 0.78, 0.48))
	_bar_rank_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar_rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar_rank_label.clip_text = true
	row.add_child(_bar_rank_label)

	var pop_box := HBoxContainer.new()
	pop_box.add_theme_constant_override("separation", 6)
	pop_box.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(pop_box)

	_bar_pop_label = _make_left_label("Pop 0", 15, Color(0.96, 0.74, 0.36))
	pop_box.add_child(_bar_pop_label)

	_bar_pop_bar = ProgressBar.new()
	_bar_pop_bar.min_value = 0.0
	_bar_pop_bar.max_value = 100.0
	_bar_pop_bar.value = 0.0
	_bar_pop_bar.show_percentage = false
	_bar_pop_bar.custom_minimum_size = Vector2(88, 16)
	_bar_pop_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.14, 0.10, 0.08, 0.95)
	bg_style.set_border_width_all(1)
	bg_style.border_color = Color(0.55, 0.42, 0.22, 0.9)
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.88, 0.66, 0.20, 0.95)
	_bar_pop_bar.add_theme_stylebox_override("background", bg_style)
	_bar_pop_bar.add_theme_stylebox_override("fill", fill_style)
	pop_box.add_child(_bar_pop_bar)

	_bar_date_label = _make_left_label("73 BC · Q1 (Winter)", 15, Color(0.90, 0.86, 0.74))
	row.add_child(_bar_date_label)

	return bar


func _build_ludus_view() -> Control:
	var root_col := VBoxContainer.new()
	root_col.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_col.add_theme_constant_override("separation", 8)

	# Header bar.
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	root_col.add_child(top_bar)

	_header_label = _make_label("CAPUA LUDUS · 73 BC", 21, Color(0.96, 0.82, 0.42))
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_label.clip_text = true
	top_bar.add_child(_header_label)

	_gear_button = _make_styled_button("Equipment", Vector2(160, 48), 18)
	_gear_button.pressed.connect(func() -> void:
		if _gear_career != null:
			open_gear(_gear_career))
	top_bar.add_child(_gear_button)

	_arenas_button = _make_styled_button("Arenas", Vector2(140, 48), 18)
	_arenas_button.icon = UiArt.tex(UiArt.ICON_ARENAS)
	_arenas_button.add_theme_constant_override("icon_max_width", 28)
	_arenas_button.add_theme_constant_override("h_separation", 8)
	_arenas_button.pressed.connect(func() -> void: amphitheatres_pressed.emit())
	top_bar.add_child(_arenas_button)

	# Sprint 1: careers autosave into their slot; only a subtle indicator remains.
	_save_button = _make_label("Autosaved", 16, Color(0.80, 0.74, 0.58, 0.85))
	_save_button.custom_minimum_size = Vector2(175, 48)
	_save_button.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_save_button.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_save_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(_save_button)

	_title_button = _make_styled_button("Title", Vector2(104, 48), 18)
	_title_button.pressed.connect(func() -> void: back_to_title_pressed.emit())
	top_bar.add_child(_title_button)

	# Two-column content.
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(columns)

	# Left column: optional roster + fighter status + upcoming bout/contracts + log.
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.05
	left_col.add_theme_constant_override("separation", 8)
	columns.add_child(left_col)

	# Lanista Roster Card (shown only in Lanista role).
	_roster_panel = _make_card(8)
	left_col.add_child(_roster_panel)
	var roster_box := VBoxContainer.new()
	roster_box.add_theme_constant_override("separation", 4)
	_roster_panel.add_child(roster_box)
	roster_box.add_child(_make_left_label("LUDUS ROSTER (TAP TO SELECT)", 15, Color(0.95, 0.78, 0.40)))
	var roster_row := HBoxContainer.new()
	roster_row.add_theme_constant_override("separation", 6)
	roster_box.add_child(roster_row)
	for i in CareerState.LANISTA_MAX_ROSTER:
		var rbtn := _make_styled_button("Slot %d" % (i + 1), Vector2(100, 48), 14)
		rbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rbtn.pressed.connect(func() -> void: fighter_selected.emit(i))
		_roster_buttons.append(rbtn)
		roster_row.add_child(rbtn)
	_recruit_button = _make_styled_button("Recruit\n(35d)", Vector2(104, 48), 14,
		Color(0.16, 0.24, 0.14, 0.94), Color(0.58, 0.80, 0.46, 0.95))
	_recruit_button.pressed.connect(func() -> void: recruit_requested.emit())
	roster_row.add_child(_recruit_button)
	_roster_panel.visible = false

	var status_panel := _make_card(10)
	left_col.add_child(status_panel)
	var status_box := VBoxContainer.new()
	status_box.add_theme_constant_override("separation", 4)
	status_panel.add_child(status_box)
	_status_header_label = _make_left_label("YOUR GLADIATOR", 16, Color(0.88, 0.72, 0.40))
	status_box.add_child(_status_header_label)
	_status_label = _make_left_label("", 18, Color.WHITE)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_box.add_child(_status_label)
	_stats_label = _make_left_label("", 15, Color(0.86, 0.90, 0.94))
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_box.add_child(_stats_label)

	var bout_panel := _make_card(10)
	left_col.add_child(bout_panel)
	var bout_box := VBoxContainer.new()
	bout_box.add_theme_constant_override("separation", 6)
	bout_panel.add_child(bout_box)
	_bout_header_label = _make_left_label("SCHEDULED BOUT (REALISTIC PAIRING)", 16, Color(0.95, 0.62, 0.45))
	bout_box.add_child(_bout_header_label)

	# Sprint 2: 3 auctoramentum contract offer buttons (shown when Free Gladiator is unsigned).
	_auctoramentum_row = HBoxContainer.new()
	_auctoramentum_row.add_theme_constant_override("separation", 6)
	bout_box.add_child(_auctoramentum_row)
	for i in 3:
		var abtn := _make_styled_button("Offer %d" % (i + 1), Vector2(140, 62), 14,
			Color(0.22, 0.16, 0.08, 0.96), Color(0.92, 0.76, 0.36, 0.95))
		abtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		abtn.pressed.connect(func() -> void: auctoramentum_signed.emit(i))
		_auctoramentum_buttons.append(abtn)
		_auctoramentum_row.add_child(abtn)
	_auctoramentum_row.visible = false

	_contract_row = HBoxContainer.new()
	_contract_row.add_theme_constant_override("separation", 8)
	bout_box.add_child(_contract_row)
	for i in 2:
		var cbtn := _make_styled_button("Contract %d" % (i + 1), Vector2(180, 62), 14)
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.pressed.connect(func() -> void: contract_selected.emit(i))
		_contract_buttons.append(cbtn)
		_contract_row.add_child(cbtn)
	_contract_row.visible = false

	_bout_label = _make_left_label("", 17, Color.WHITE)
	_bout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bout_box.add_child(_bout_label)

	# Sprint 3: edictum muneris - red-ochre painted wall notice for the upcoming munus.
	_edictum_panel = PanelContainer.new()
	var edict_style := StyleBoxFlat.new()
	edict_style.bg_color = Color(0.80, 0.70, 0.52, 0.96)
	edict_style.border_color = Color(0.55, 0.20, 0.10, 1.0)
	edict_style.set_border_width_all(3)
	edict_style.content_margin_left = 10
	edict_style.content_margin_right = 10
	edict_style.content_margin_top = 6
	edict_style.content_margin_bottom = 6
	_edictum_panel.add_theme_stylebox_override("panel", edict_style)
	bout_box.add_child(_edictum_panel)
	_edictum_label = Label.new()
	_edictum_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_edictum_label.add_theme_font_size_override("font_size", 13)
	_edictum_label.add_theme_color_override("font_color", Color(0.52, 0.12, 0.07))
	_edictum_panel.add_child(_edictum_label)

	var log_panel := _make_card(10)
	log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_child(log_panel)
	_log_label = _make_left_label("", 16, Color(0.95, 0.88, 0.68))
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_panel.add_child(_log_label)

	# Right column: 2x4 Ludus actions (including Palus Post Drill & Rest a Quarter) + Enter Arena CTA.
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.1
	right_col.add_theme_constant_override("separation", 8)
	columns.add_child(right_col)

	_actions_label = _make_left_label("Quarter Actions Left: 2 / 2", 21, Color(0.96, 0.84, 0.46))
	right_col.add_child(_actions_label)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_child(grid)

	for id in ["palus_train", "train_strength", "train_endurance", "train_skill", "rest", "rest_quarter", "repair", "upgrade"]:
		var btn := _make_styled_button(id, Vector2(200, 62), 17)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void: action_requested.emit(id))
		_action_buttons[id] = btn
		grid.add_child(btn)

	_enter_arena_button = _make_styled_button("ENTER ARENA (Q+1)", Vector2(360, 60), 26,
		Color(0.55, 0.16, 0.10, 0.96), Color(0.96, 0.78, 0.36, 1.0))
	_enter_arena_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enter_arena_button.pressed.connect(func() -> void: enter_arena_pressed.emit())
	right_col.add_child(_enter_arena_button)

	# Sprint 3: optional cena libera (never blocks ENTER ARENA).
	_cena_button = _make_styled_button("CENA LIBERA (eve banquet)", Vector2(360, 44), 17)
	_cena_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cena_button.pressed.connect(open_cena)
	right_col.add_child(_cena_button)

	return root_col


func _build_result_view() -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)

	var card := _make_card(18)
	card.custom_minimum_size = Vector2(980, 440)
	center.add_child(card)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	card.add_child(col)

	_res_title_label = _make_label("VICTORY IN CAPUA", 36, Color(1.0, 0.85, 0.35))
	col.add_child(_res_title_label)

	_res_body_label = _make_label("", 20, Color.WHITE)
	_res_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_res_body_label)

	# Sprint 3: exit gate (Porta Sanavivaria / Porta Libitinensis).
	_res_gate_label = _make_label("", 18, Color(0.70, 0.92, 0.62))
	_res_gate_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_res_gate_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	col.add_child(btn_row)

	_res_primary_button = _make_styled_button("Return to Ludus", Vector2(260, 62), 20,
		Color(0.55, 0.16, 0.10, 0.96), Color(0.96, 0.78, 0.36, 1.0))
	_res_primary_button.pressed.connect(_on_result_primary)
	btn_row.add_child(_res_primary_button)

	_res_alt_button = _make_styled_button("Become a Lanista", Vector2(240, 62), 19,
		Color(0.24, 0.18, 0.08, 0.96), Color(0.95, 0.78, 0.38, 1.0))
	_res_alt_button.pressed.connect(_on_result_alt)
	_res_alt_button.visible = false
	btn_row.add_child(_res_alt_button)

	_res_retire_button = _make_styled_button("Retire as Free Man", Vector2(230, 62), 19,
		Color(0.14, 0.24, 0.16, 0.96), Color(0.60, 0.84, 0.54, 1.0))
	_res_retire_button.pressed.connect(func() -> void: retire_free_pressed.emit())
	_res_retire_button.visible = false
	btn_row.add_child(_res_retire_button)

	_res_secondary_button = _make_styled_button("Title", Vector2(130, 62), 20)
	_res_secondary_button.pressed.connect(func() -> void: back_to_title_pressed.emit())
	btn_row.add_child(_res_secondary_button)

	return center


func _on_result_primary() -> void:
	if _last_outcome == "freed" or _last_outcome == "free_champion":
		promote_career_pressed.emit()
	elif _last_outcome == "dead" or _last_outcome == "bankrupt" or _last_outcome == "retired" \
			or (_last_outcome == "missus_periit" and _res_primary_button.text == "New Career"):
		new_career_pressed.emit()
	else:
		return_to_ludus_pressed.emit()


func _on_result_alt() -> void:
	if _last_outcome == "freed":
		become_lanista_pressed.emit()
	elif _last_outcome == "free_champion":
		continue_free_pressed.emit()


func _make_card(pad: int = 14) -> PanelContainer:
	return UiArt.make_panel(float(pad))


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	lbl.add_theme_constant_override("outline_size", 4)
	return lbl


func _make_left_label(text: String, font_size: int, color: Color) -> Label:
	var lbl := _make_label(text, font_size, color)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return lbl


func _make_styled_button(
	text: String,
	min_size: Vector2,
	font_size: int,
	bg: Color = Color(0.18, 0.12, 0.08, 0.94),
	border: Color = Color(0.76, 0.58, 0.28, 0.92)
) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.52, 0.48, 0.75))
	UiArt.style_button(btn, bg.r > 0.4)
	return btn

# ---------------------------------------------------------------------------
# Sprint 2B (Job 37): Equipment screen (5 slots, buy / equip single pieces)
# ---------------------------------------------------------------------------
## Sprint 3 (Job 31): cena libera choice for the upcoming bout ("" = skip).
signal cena_choice_requested(choice: String)

signal gear_buy_requested(item_id: String)
signal gear_equip_requested(item_id: String)

var _gear_button: Button
var _gear_view: Control
var _gear_title: Label
var _gear_money: Label
var _gear_slot_buttons: Dictionary = {}
var _gear_list: VBoxContainer
var _gear_scroll: ScrollContainer
var _gear_touch: TouchScroll
var _gear_totals: Label
var _gear_close: Button
var _gear_slot := "helmet"
var _gear_career: CareerState
var _gear_rows: Array[Control] = []


func get_gear_button() -> Button:
	return _gear_button


func get_gear_close_button() -> Button:
	return _gear_close


func get_gear_slot_button(slot: String) -> Button:
	return _gear_slot_buttons.get(slot)


func get_gear_scroll() -> ScrollContainer:
	return _gear_scroll


func get_gear_touch_scroll() -> TouchScroll:
	return _gear_touch


func is_gear_visible() -> bool:
	return _gear_view != null and _gear_view.visible


func gear_rows() -> Array[Control]:
	return _gear_rows


func current_gear_slot() -> String:
	return _gear_slot


func open_gear(career: CareerState) -> void:
	if _gear_view == null:
		_gear_view = _build_gear_view()
		add_child(_gear_view)
	_gear_career = career
	if not GearItems.slot_available(career.player_kind, _gear_slot):
		_gear_slot = "armour"
	_gear_view.visible = true
	_refresh_gear()


func close_gear() -> void:
	if _gear_view != null:
		_gear_view.visible = false


func select_gear_slot(slot: String) -> void:
	if _gear_career != null and GearItems.slot_available(_gear_career.player_kind, slot):
		_gear_slot = slot
	_refresh_gear()


func _pct(mult: float) -> String:
	var v := int(round((mult - 1.0) * 100.0))
	return "%+d%%" % v


## Beginner-friendly effect lines for one piece, compared with the piece
## currently worn in its slot.
func gear_item_effect_text(career: CareerState, id: String) -> String:
	var kind := career.player_kind
	var p := GearItems.parse_id(id)
	if p.is_empty():
		return ""
	var slot := str(p["slot"])
	var now := career.gear_equipped.duplicate(true)
	var alt := now.duplicate(true)
	var cur_id := str(now.get(slot, ""))
	var mass := GearItems.item_mass(kind, id)
	var lines: Array[String] = []
	lines.append("Weight %.1f kg" % mass)
	if cur_id == id:
		alt = now
	else:
		alt[slot] = id
	var a := Fighter.gear_slot_effects(kind, alt, career.gear_condition)
	var c := Fighter.gear_slot_effects(kind, now, career.gear_condition)
	var bits: Array[String] = []
	if cur_id != id:
		var dm := GearItems.item_mass(kind, id) - GearItems.item_mass(kind, cur_id)
		bits.append("vs worn: %+.1f kg" % dm)
		if not is_equal_approx(float(a["speed_mult"]), float(c["speed_mult"])):
			bits.append("Move speed %s" % _pct(float(a["speed_mult"]) / float(c["speed_mult"])))
		if slot == "weapon":
			bits.append("Damage %s" % _pct(float(a["weapon_mult"]) / float(c["weapon_mult"])))
			if not is_equal_approx(float(a["reach_mult"]), float(c["reach_mult"])):
				bits.append("Reach %s" % _pct(float(a["reach_mult"]) / float(c["reach_mult"])))
			if not is_equal_approx(float(a["weapon_mass_mult"]), float(c["weapon_mass_mult"])):
				bits.append("Swing %s" % ("slower" if float(a["weapon_mass_mult"]) > float(c["weapon_mass_mult"]) else "quicker"))
		elif slot == "shield":
			if kind == Fighter.GladiatorClass.RETIARIUS:
				bits.append("Net hold %s" % _pct(float(a["net_mult"]) / float(c["net_mult"])))
			else:
				bits.append("Block %s" % _pct(float(a["block_mult"]) / float(c["block_mult"])))
		else:
			var key := "low_taken_mult" if slot == "limbs" else "high_taken_mult"
			var where := "Leg/arm hits taken" if slot == "limbs" else "Head/body hits taken"
			bits.append("%s %s" % [where, _pct(float(a[key]) / float(c[key]))])
	else:
		bits.append("Currently worn")
	lines.append("  ·  ".join(bits))
	return "\n".join(lines)


func _refresh_gear() -> void:
	var career := _gear_career
	if career == null or _gear_view == null:
		return
	var kind := career.player_kind
	_gear_title.text = "EQUIPMENT · %s" % career.active_fighter_display_name()
	_gear_money.text = "%d Denarii" % career.denarii
	for slot in GearItems.SLOTS:
		var b: Button = _gear_slot_buttons[slot]
		if not GearItems.slot_available(kind, slot):
			b.text = "Helmet\nN/A · bare head"
			b.disabled = true
			b.modulate = Color(0.6, 0.6, 0.62, 0.8)
			continue
		b.disabled = false
		var label := GearItems.slot_label(slot)
		if slot == "shield" and kind == Fighter.GladiatorClass.RETIARIUS:
			label = "Net"
		b.text = "%s\n%s" % [label, GearItems.item_name(kind, career.equipped_item(slot))]
		b.modulate = Color(1.0, 0.88, 0.42) if slot == _gear_slot else Color(0.84, 0.84, 0.86)

	for row in _gear_rows:
		row.queue_free()
	_gear_rows.clear()
	for id in GearItems.catalog(kind, _gear_slot):
		var row := _make_gear_row(career, id)
		_gear_list.add_child(row)
		_gear_rows.append(row)
	if _gear_touch != null:
		_gear_touch.call_deferred("_make_children_pass", _gear_scroll)

	var fx := Fighter.gear_slot_effects(kind, career.gear_equipped, career.gear_condition)
	_gear_totals.text = "Worn kit: %.1f kg (%+.1f kg vs Standard)  ·  Move speed %s  ·  Acceleration %s  ·  Stamina recovery %s  ·  Damage %s  ·  Block %s  ·  Condition %d%%" % [
		float(fx["mass_kg"]), float(fx["mass_delta_kg"]), _pct(float(fx["speed_mult"])),
		_pct(float(fx["accel_mult"])), _pct(float(fx["regen_mult"])), _pct(float(fx["weapon_mult"])),
		_pct(float(fx["block_mult"])), int(round(career.gear_condition))]


func _make_gear_row(career: CareerState, id: String) -> Control:
	var kind := career.player_kind
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	panel.add_child(hb)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)
	var worn := career.equipped_item(str(GearItems.parse_id(id)["slot"])) == id
	var owned := career.owns_item(id)
	var name_lbl := _make_left_label(GearItems.item_name(kind, id) + ("   [WORN]" if worn else ("   [owned]" if owned else "")), 18,
		Color(1.0, 0.88, 0.42) if worn else Color.WHITE)
	vb.add_child(name_lbl)
	var eff := _make_left_label(gear_item_effect_text(career, id), 14, Color(0.86, 0.90, 0.94))
	vb.add_child(eff)
	var btn: Button
	if worn:
		btn = _make_styled_button("Worn", Vector2(150, 56), 17)
		btn.disabled = true
	elif owned:
		btn = _make_styled_button("Equip", Vector2(150, 56), 18, Color(0.16, 0.24, 0.14, 0.94))
		btn.pressed.connect(func() -> void:
			gear_equip_requested.emit(id)
			_on_gear_equip(id))
	else:
		var tier := GearItems.tier_of(id)
		btn = _make_styled_button("Buy %dd" % GearItems.price(id), Vector2(150, 56), 18)
		btn.disabled = not career.can_buy_item(id)
		if tier > career.max_gear_tier_for_role():
			btn.text = "Locked\n(Slave)"
		btn.pressed.connect(func() -> void:
			gear_buy_requested.emit(id)
			_on_gear_buy(id))
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(btn)
	panel.set_meta("item_id", id)
	panel.set_meta("action_button", btn)
	return panel


func _build_gear_view() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.025, 0.015, 0.97)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	root.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)
	_gear_title = _make_label("EQUIPMENT", 22, Color(0.96, 0.82, 0.42))
	_gear_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_gear_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_gear_title)
	_gear_money = _make_label("", 20, Color(0.96, 0.90, 0.70))
	top.add_child(_gear_money)
	_gear_close = _make_styled_button("Back to Ludus", Vector2(190, 48), 18)
	_gear_close.pressed.connect(func() -> void: close_gear())
	top.add_child(_gear_close)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)

	var slots := VBoxContainer.new()
	slots.add_theme_constant_override("separation", 6)
	slots.custom_minimum_size = Vector2(300, 0)
	body.add_child(slots)
	for slot in GearItems.SLOTS:
		var b := _make_styled_button(slot, Vector2(300, 64), 16)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: select_gear_slot(slot))
		_gear_slot_buttons[slot] = b
		slots.add_child(b)

	_gear_scroll = ScrollContainer.new()
	_gear_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gear_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_gear_scroll)
	_gear_list = VBoxContainer.new()
	_gear_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear_list.add_theme_constant_override("separation", 6)
	_gear_scroll.add_child(_gear_list)
	_gear_touch = TouchScroll.attach(_gear_scroll)

	_gear_totals = _make_left_label("", 15, Color(0.95, 0.88, 0.68))
	_gear_totals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_gear_totals)
	root.visible = false
	return root


## Buy / equip one piece and autosave straight into the active career slot.
func _on_gear_buy(id: String) -> void:
	if _gear_career == null:
		return
	var res := _gear_career.buy_item(id)
	if bool(res.get("ok", false)):
		_gear_career.autosave()
	refresh(_gear_career)


func _on_gear_equip(id: String) -> void:
	if _gear_career == null:
		return
	var res := _gear_career.equip_item(id)
	if bool(res.get("ok", false)):
		_gear_career.autosave()
	refresh(_gear_career)

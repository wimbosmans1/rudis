class_name LudusScreen
extends Control
const SF = preload("res://scripts/style_fit.gd")
const LT = preload("res://scripts/ludus_training.gd")
const MinigameScript = preload("res://scripts/training_minigame_overlay.gd")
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
signal empire_map_pressed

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
var _physique_label: Label
var _hub_fighter_preview: TextureRect
var _hub_preview_fighter: Fighter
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

# Job 44: Role-specific clickable Hub Scene & focused modal panels (zero ScrollContainers).
var _hub_scene: SceneHotspotView
var _palus_hotspot_button: Button
var _hospital_hotspot_button: Button
var _cella_hotspot_button: Button
var _recruiting_hotspot_button: Button
var _edictum_hotspot_button: Button
var _balcony_hotspot_button: Button
var _imperial_stand_button: Button
var _hub_panel_overlay: Control
var _hub_panel_title: Label
var _hub_panel_sections: Dictionary = {}
var _active_hub_panel: String = ""
var _hospital_summary_label: Label
var _balcony_opinion_label: Label
# Jobs 48 & 49: training profile, Lanista facility progression, and 45-amphitheatre world directory.
var _training_profile_label: Label
var _facilities_panel: PanelContainer
var _facility_buttons: Dictionary = {}
var _premises_buyout_button: Button
var _workout_hours_label: Label
var _train_grid: GridContainer
var _drill_buttons: Dictionary = {}
var _empty_roster_label: Label
var _free_progression_row: HBoxContainer
var _free_doctor_button: Button
var _free_rent_button: Button
var _free_buy_button: Button
var _minigame_overlay: Control
var _sacramentum_overlay: Control
var _sacramentum_title: Label
var _sacramentum_body: Label
var _sacramentum_oath: Label
var _hub_panel_card: PanelContainer
var _hub_panel_close_btn: Button
var _hub_panel_scroll: ScrollContainer
var _hub_panel_touch: TouchScroll
var _home_status_label: Label
var _free_housing_row: HBoxContainer
var _rent_insula_button: Button
var _buy_domus_button: Button
var _move_bunk_button: Button
var _lanista_facility_strip: HBoxContainer
var _lanista_strip_buttons: Dictionary = {}
var _gear_bg_rect: TextureRect
var _wld_auctorati_rows: Array[Dictionary] = []
var _wld_economy_label: Label
var _wld_amph_index: int = 0
var _wld_amph_title: Label
var _wld_amph_detail: Label
var _wld_amph_prev: Button
var _wld_amph_next: Button
var _wld_amph_scroll: ScrollContainer
var _wld_amph_touch_scroll: TouchScroll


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
	politics_play_requested.connect(func() -> void: enter_arena_pressed.emit())
	add_child(_cena_overlay)
	_cena_overlay.visible = false
	_infirmary_view = _build_infirmary_view()
	add_child(_infirmary_view)
	_infirmary_view.visible = false
	_hub_panel_overlay = _build_hub_panel_overlay()
	add_child(_hub_panel_overlay)
	_hub_panel_overlay.visible = false
	if _gear_view == null:
		_gear_view = _build_gear_view()
		add_child(_gear_view)
		_gear_view.visible = false
	clip_contents = true
	_minigame_overlay = MinigameScript.new()
	_minigame_overlay.drill_completed.connect(func(did: String, sc: float) -> void:
		action_requested.emit("drill_result:%s:%.3f" % [did, sc])
		_restore_focus_after_drill()
		_check_slave_summons())
	_minigame_overlay.drill_cancelled.connect(_restore_focus_after_drill)
	add_child(_minigame_overlay)
	_sacramentum_overlay = _build_sacramentum_overlay()
	add_child(_sacramentum_overlay)
	_sacramentum_overlay.visible = false
	var terms_settings := get_node_or_null("/root/Settings")
	if terms_settings != null and terms_settings.has_signal("terms_changed"):
		terms_settings.terms_changed.connect(_on_terms_changed)
	# Built on first open, so screens that never open it keep their node tree.


func show_ludus(career: CareerState) -> void:
	visible = true
	# Job 46: the lanista's medicus and armourer look after a Slave between bouts.
	if career != null and career.apply_slave_lanista_care():
		career.save_to_disk()
	_status_bar.visible = true
	_ludus_view.visible = true
	_result_view.visible = false
	refresh(career)
	if _sacramentum_overlay != null:
		var need_oath := career != null and career.role == CareerState.Role.SLAVE and not career.sacramentum_taken
		_sacramentum_overlay.visible = need_oath
		if need_oath:
			_refresh_sacramentum_overlay(career)
	_hide_summons()
	var initial_focus: Button = null
	for id in _hub_scene.get_visible_hotspot_rects().keys():
		var candidate := _hub_scene.get_hotspot_button(str(id))
		if candidate != null and not candidate.disabled:
			initial_focus = candidate
			break
	if initial_focus != null:
		initial_focus.grab_focus()
	# A Slave whose pre-bout time is already used up is summoned immediately.
	if career != null and career.role == CareerState.Role.SLAVE and career.slave_prebout_time_exhausted():
		_check_slave_summons()


static func _format_popularity_breakdown(outcome: Dictionary) -> String:
	var pb = outcome.get("popularity_breakdown", {})
	if not (pb is Dictionary) or (pb as Dictionary).is_empty():
		return ""
	var pbd: Dictionary = pb
	var use_la := Terminology.use_latin()
	var lines: Array = pbd.get("lines_la" if use_la else "lines_en", [])
	if lines.is_empty():
		return ""
	var out := "\n" + "\n".join(lines)
	var cp := int(pbd.get("crowd_purse_bonus", 0))
	if cp > 0:
		out += ("\nPraemium populi: +%d Denarii" if use_la else "\nCrowd bonus purse: +%d Denarii") % cp
	return out


func show_career_result(career: CareerState, outcome: Dictionary) -> void:
	visible = true
	_hide_summons()
	_s11_in_courtyard = false
	close_hub_panel()
	_status_bar.visible = true
	_ludus_view.visible = false
	_result_view.visible = true
	_refresh_status_bar(career)
	_last_outcome = str(outcome.get("outcome", "win"))
	var opp_name := str(outcome.get("opponent_name", career.opponent_display_name()))
	_res_alt_button.visible = false
	_res_retire_button.visible = false

	match _last_outcome:
		"win":
			_res_title_label.text = "VICTORY IN CAPUA"
			_res_title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
			var clean_note := " (Clean +5 Fame)" if bool(outcome.get("clean_win", false)) else ""
			var who := str(outcome.get("fighter_name", career.active_fighter_display_name()))
			var share_pct := int(outcome.get("bonus_share_pct", 0))
			var share_note := (" (incl. +%d%% share)" % share_pct) if share_pct > 0 else ""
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
			var pop_lines := _format_popularity_breakdown(outcome)
			_res_body_label.text = (
				"%s defeated %s!\n\n" +
				"Purse: +%d Denarii%s   |   Fame: +%d%s" + pop_lines + "\n" +
				"Rank: %s\n" +
				"Remaining HP: %d / 100   |   Gear Wear: -%d%%\n\n" +
				"%s"
			) % [
				who,
				opp_name,
				int(outcome.get("purse", 0)),
				share_note,
				int(outcome.get("fame_gain", 0)),
				clean_note,
				career.ludus_rank_name(),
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
			var who_m := str(outcome.get("fighter_name", career.active_fighter_display_name()))
			var pop_lines_m := _format_popularity_breakdown(outcome)
			_res_body_label.text = (
				"%s fell to %s, but the crowd called for mercy.\n\n" +
				"Missio survival chance: %d%%\n" +
				"Recovered to %d / 100 HP   |   Fame: +%d   |   Gear Wear: -%d%%" + pop_lines_m + "\n\n" +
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
			var who_d := str(outcome.get("fighter_name", career.active_fighter_display_name()))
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
				"Role: %s   |   Class: %s   |   %s\n" +
				"Record: %d Wins / %d Losses (%d Missio)   |   Fame: %d\n\n" +
				"Permadeath ends this career. Your unlocked legacy roles remain saved."
			) % [
				str(outcome.get("cause_of_death", "Slain in the arena.")),
				career.role_name(),
				Fighter.class_name_of(career.player_kind),
				career.ludus_rank_name(),
				career.wins,
				career.losses,
				career.missio_count,
				career.fame,
			]
			_res_primary_button.text = "New Career"
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
		"freed":
			var r_path := str(outcome.get("rudis_path", career.last_rudis_path))
			var headline := "THE RUDIS IS YOURS — CHOOSE YOUR PATH"
			var story_line := "You survived %d arena bouts and earned the veteran wooden sword of freedom (%s)!" % [CareerState.MAX_SLAVE_BOUTS, career.current_date_label()]
			if r_path == "crowd_grant":
				headline = "THE CROWD ROARS FOR THE RUDIS!"
				story_line = "After your electrifying bout against %s, the spectators chanted for your release and the editor awarded the wooden rudis on the spot (%s)!" % [opp_name, career.current_date_label()]
			elif r_path == "peculium_buyout":
				headline = "FREEDOM BOUGHT WITH PECULIUM!"
				var paid := int(outcome.get("buyout_cost", career.peculium_buyout_cost()))
				story_line = "You counted out %dd of hard-won peculium before %s and bought your wooden rudis and liberty (%s)!" % [paid, career.lanista_name, career.current_date_label()]
			_res_title_label.text = headline
			_res_title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
			_res_body_label.text = (
				"%s\n\n" +
				"%s (%s)   |   Wins: %d   |   Fame: %d   |   Purse: %dd (+%dd bonus)\n\n" +
				"Choose your future as a free man:\n" +
				"1) Sign an auctoramentum contract (keep fighting, 25%% bonus share)\n" +
				"2) Become a lanista (found your own Capua ludus)\n" +
				"3) Retire honorably as a free man (recorded in Legacy)"
			) % [
				story_line,
				Fighter.class_name_of(career.player_kind),
				career.ludus_rank_name(),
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
				"%s (%s)   |   Wins: %d   |   Fame: %d   |   Treasury: %dd\n\n" +
				"Choose your next step:\n" +
				"1) Found Your Ludus (Become Lanista, +%dd capital)\n" +
				"2) Sign a New Auctoramentum (keep fighting at 25%% bonus share)\n" +
				"3) Retire Honorably as a Free Man (recorded in Legacy)"
			) % [
				opp_name,
				career.current_date_label(),
				Fighter.class_name_of(career.player_kind),
				career.ludus_rank_name(),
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
				"Class: %s   |   Rank: %s\n" +
				"Career Record: %d Wins / %d Losses   |   Fame: %d   |   Savings: %d Denarii\n" +
				"Retired in: %s\n\n" +
				"Your honorable retirement is recorded in Legacy, and Free Gladiator is unlocked."
			) % [
				Fighter.class_name_of(career.player_kind),
				career.ludus_rank_name(),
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
	if career.is_political_role() and not career.last_politics_note.is_empty() and _res_gate_label != null:
		_res_gate_label.visible = true
		_res_gate_label.text = (_res_gate_label.text + "\n" if _res_gate_label.text != "" else "") + career.last_politics_note
	if not career.last_economy_note.is_empty() and _res_gate_label != null:
		_res_gate_label.visible = true
		_res_gate_label.text = (_res_gate_label.text + "\n" if _res_gate_label.text != "" else "") + career.last_economy_note
	_res_primary_button.grab_focus()


	Terminology.apply_tree(self)  # Job 45


## Sprint 3: edictum poster text and cena libera button state.

func _refresh_sprint3(career: CareerState) -> void:
	if _edictum_label == null:
		return
	var spec := career.current_bout_spec()
	var payout := career.compute_bout_payout(int(spec["purse"]))
	var la := Terminology.use_latin()
	var text := ("Adversarius: %s — %s\nLocus: %s\nDies: %s\nPraemium: %d Denarii" if la else
		"Opponent: %s — %s\nVenue: %s\nDate: %s\nWin: %d Denarii") % [
		career.opponent_plain_name(),
		Fighter.class_name_of(career.opponent_kind),
		career.current_venue_label(),
		career.current_date_label(),
		int(payout["total_payout"]),
	]
	_edictum_label.text = text
	if _edict_arena_button != null:
		var slave := career.role == CareerState.Role.SLAVE
		_edict_arena_button.visible = not slave
		_edict_arena_button.disabled = not career.can_enter_arena()
		_edict_arena_button.text = "Host Munus" if career.is_political_role() else "Enter Arena"
		_edict_slave_note.visible = slave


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


	Terminology.apply_tree(self)  # Job 45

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
	return _latin_text(_edictum_label) if _edictum_label != null else ""


func get_result_gate_text() -> String:
	return _latin_text(_res_gate_label) if _res_gate_label != null and _res_gate_label.visible else ""


func hide_screen() -> void:
	_hide_summons()
	close_hub_panel()
	close_world()
	close_ledger()
	close_politics()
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
		"hp": _latin_text(_bar_hp_label),
		"stats": _latin_text(_bar_stats_label),
		"money": _latin_text(_bar_money_label),
		"rank": _latin_text(_bar_rank_label),
		"popularity": _latin_text(_bar_pop_label),
		"date": _latin_text(_bar_date_label),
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


## Job 45: English / Latin terminology pill in the hub header.
var _terms_button: Button


func get_terms_button() -> Button:
	return _terms_button


func _on_terms_changed(_latin: bool) -> void:
	Terminology.apply_tree(self)
	if _current_hub_career() != null:
		_refresh_sprint3(_current_hub_career())
	if is_gear_visible():
		_refresh_armoury_scene()
	_refresh_infirmary_scene()
	if _infirmary_view != null:
		_infirmary_scene.queue_redraw()
	_fit_status_bar()
	if _hub_scene != null:
		_hub_scene.queue_redraw()


## Job 45: getters keep returning the original Latin text so existing checks
## stay valid; the player sees the translated text on screen.
func _latin_text(c: Control) -> String:
	return Terminology.source_of(c)


func get_hub_scene() -> SceneHotspotView:
	return _hub_scene


func get_hub_hotspot(id: String) -> Button:
	if _hub_scene == null:
		return null
	var current := _hub_scene.get_hotspot_button(_s11_scene + "/" + id)
	if current != null:
		return current
	return _hub_scene.get_hotspot_button(id)


func get_active_hub_kind() -> String:
	return _hub_scene.scene_kind if _hub_scene != null else ""


## Job 77: a Slave has no personal agency over the Infirmary, Armoury, World or Ledger;
## the lanista controls those until the rudis (Job 46, Fik Meijer).
func _slave_blocks(career: CareerState) -> bool:
	return career != null and career.role == CareerState.Role.SLAVE


func _current_hub_career() -> CareerState:
	if _cena_career != null:
		return _cena_career
	return _gear_career


func _note_slave_lanista_control() -> void:
	if _hub_scene == null:
		return
	_hub_scene.scene_subtitle = "Your lanista controls the Valetudinarium, Armamentarium, World and Ledger until you earn the rudis."
	_hub_scene.queue_redraw()


func open_hub_panel(panel_id: String) -> void:
	if _hub_panel_overlay == null or not _hub_panel_sections.has(panel_id):
		return
	if is_summons_visible():
		return
	if panel_id == "hospital" and _slave_blocks(_current_hub_career()):
		_note_slave_lanista_control()
		return
	if panel_id == "hospital" and _infirmary_view != null:
		_show_infirmary_scene()
		return
	if _infirmary_view != null:
		_infirmary_view.visible = false
	_show_hub_panel(panel_id)
	_check_slave_summons()


func _show_hub_panel(panel_id: String) -> void:
	_active_hub_panel = panel_id
	for meta in ["terms_custom", "terms_la_custom", "terms_en_custom"]:
		if _hub_panel_title.has_meta(meta):
			_hub_panel_title.remove_meta(meta)
	for k in _hub_panel_sections.keys():
		(_hub_panel_sections[k] as Control).visible = (k == panel_id)
	match panel_id:
		"training":
			_hub_panel_title.text = "PALUS POST — TRAINING GROUND"
		"hospital":
			_hub_panel_title.text = "LUDUS INFIRMARY — REST & RECOVERY"
		"cella":
			_hub_panel_title.text = "YARD ROSTER & BARRACKS" if (_cena_career != null and (_cena_career.role == CareerState.Role.LANISTA or _cena_career.is_political_role())) else "CELLA BARRACKS — FIGHTER & CONTRACTS"
		"edictum":
			Terminology.set_bilingual(_hub_panel_title, "WALL EDICTUM — NEXT BOUT", "ARENA FIGHT POSTER — NEXT BOUT")
		"slave_career":
			_hub_panel_title.text = "ACTA — PAST FIGHTS" if Terminology.use_latin() else "CAREER — PAST FIGHTS"
		"balcony":
			_hub_panel_title.text = "SENATE BALCONY — OPINION & PROMOTIONS"
	if _hub_panel_scroll != null:
		_hub_panel_scroll.scroll_vertical = 0
	_hub_panel_overlay.visible = true
	Terminology.apply_tree(self)  # Job 45

func close_hub_panel() -> void:
	_active_hub_panel = ""
	if _hub_panel_overlay != null:
		_hub_panel_overlay.visible = false
	if _infirmary_view != null:
		var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		if focused != null and _infirmary_view.is_ancestor_of(focused):
			focused.release_focus()
		_infirmary_view.visible = false


func is_hub_panel_visible(panel_id: String = "") -> bool:
	if _infirmary_view != null and _infirmary_view.visible:
		return panel_id.is_empty() or panel_id == "hospital"
	if _hub_panel_overlay == null or not _hub_panel_overlay.visible:
		return false
	return panel_id.is_empty() or _active_hub_panel == panel_id


func _on_hub_panel_back() -> void:
	if is_summons_visible():
		return
	if _hub_panel_overlay != null and _hub_panel_overlay.visible and _active_hub_panel == "hospital" and not _slave_blocks(_current_hub_career()):
		_show_infirmary_scene()
		return
	close_hub_panel()
	_check_slave_summons()


func _restore_focus_after_drill() -> void:
	if _hub_panel_overlay != null and _hub_panel_overlay.visible and _hub_panel_close_btn != null:
		_hub_panel_close_btn.grab_focus()
	elif _enter_arena_button != null and _enter_arena_button.visible:
		_enter_arena_button.grab_focus()


func get_minigame_overlay() -> Control:
	return _minigame_overlay


func get_hub_panel_close_button() -> Button:
	return _hub_panel_close_btn


func get_hub_panel_card() -> Control:
	return _hub_panel_card


func get_cella_section() -> Control:
	return _hub_panel_sections.get("cella") as Control


func get_gear_view() -> Control:
	return _gear_view


func get_lanista_facility_strip() -> HBoxContainer:
	return _lanista_facility_strip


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

	var st100 := career.effective_stats_100()
	var stats_text := "STR %d · END %d · SKL %d · SPD %d · TGH %d · BRV %d   |   %dcm · %dkg" % [
		int(st100["strength"]),
		int(st100["endurance"]),
		int(st100["skill"]),
		int(st100["speed"]),
		int(st100["toughness"]),
		int(st100["bravery"]),
		int(st100["height_cm"]),
		int(round(float(st100["weight_kg"]))),
	]
	if bool(st100.get("is_left_handed", false)):
		stats_text += " · [Scaeva]"
	_bar_stats_label.text = stats_text
	_bar_money_label.text = "%d Denarii" % career.denarii
	_bar_rank_label.text = "%s · %s · Age %d" % [career.ludus_rank_name(), career.role_name(), career.active_fighter_age()]
	if career.is_political_role():
		# Sprint 5: for political roles the barometer shows public opinion.
		_bar_pop_bar.value = clampf(float(career.public_opinion), 0.0, 100.0)
		_bar_pop_label.text = "Opinion %d" % career.public_opinion
	else:
		_bar_pop_bar.value = clampf(float(career.fame), 0.0, 100.0)
		_bar_pop_label.text = "Pop %d" % career.fame
	_bar_date_label.text = career.current_date_label()
	Terminology.apply_tree(_status_bar)
	_fit_status_bar()


## Keeps both status-bar rows on single lines, reducing font size only when needed.
func _fit_status_bar() -> void:
	if _status_bar == null or _bar_stats_label == null or _bar_date_label == null:
		return
	var available := _status_bar.size.x
	if available <= 0.0:
		available = 1240.0
	available -= _status_bar.get_theme_stylebox("panel").get_minimum_size().x
	for row in _bar_stats_label.get_parent().get_parent().get_children():
		if not (row is HBoxContainer):
			continue
		for reduction in range(0, 5):
			_set_status_row_font(row, reduction)
			if _status_row_width(row) <= available:
				break


func _set_status_row_font(node: Node, reduction: int) -> void:
	for ch in node.get_children():
		if ch is Label:
			if not ch.has_meta("bar_font_size"):
				ch.set_meta("bar_font_size", (ch as Label).get_theme_font_size("font_size"))
			var fs := int(ch.get_meta("bar_font_size")) - reduction
			if (ch as Label).get_theme_font_size("font_size") != fs:
				(ch as Label).add_theme_font_size_override("font_size", fs)
		elif ch is Container:
			_set_status_row_font(ch, reduction)


func _status_row_width(node: Node) -> float:
	var total := 0.0
	var visible_count := 0
	for ch in node.get_children():
		if not (ch is Control) or not (ch as Control).visible:
			continue
		visible_count += 1
		if ch is Label:
			var lbl := ch as Label
			var font := lbl.get_theme_font("font")
			var text := Terminology.display(Terminology.source_of(lbl))
			total += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl.get_theme_font_size("font_size")).x + 4.0
		elif ch is HBoxContainer:
			total += _status_row_width(ch)
		else:
			total += (ch as Control).get_combined_minimum_size().x
	if node is HBoxContainer and visible_count > 1:
		total += float((node as Control).get_theme_constant("separation") * (visible_count - 1))
	return total


func refresh(career: CareerState) -> void:
	_cena_career = career
	_politics_career = career
	_ledger_career = career
	_world_career = career
	_refresh_politics_buttons(career)
	if is_ledger_visible():
		_refresh_ledger()
	if is_world_visible():
		_refresh_world()
	_refresh_sprint3(career)
	_gear_career = career
	if is_gear_visible():
		_refresh_gear()
	_refresh_status_bar(career)
	if _save_button != null:
		_save_button.text = "Autosaved · Slot %d" % career.current_slot if career.current_slot >= 1 else "Autosave"
	var spec := career.current_bout_spec()
	var is_free := career.role == CareerState.Role.FREE_GLADIATOR
	var is_lanista := career.role == CareerState.Role.LANISTA or career.is_political_role()

	var arena_info := career.current_arena_data()
	var milestone := career.current_milestone()
	var arena_short := str(arena_info["name"]).to_upper()
	if is_free:
		_header_label.text = "FREE GLADIATOR · %s · BOUT %d/%d" % [
			arena_short, career.bout_number, career.stage_total_bouts()]
	elif career.is_political_role():
		_header_label.text = "%s · %s · MUNERA %d · OPINION %d" % [
			career.role_name().to_upper(), arena_short, career.editor_munera_hosted, career.public_opinion]
	elif is_lanista:
		_header_label.text = "LANISTA · %s · WINS %d" % [
			arena_short, career.lanista_wins]
	else:
		_header_label.text = "CAPUA LUDUS · %s · BOUT %d/%d" % [
			arena_short, career.bout_number, career.stage_total_bouts()]
	if career.role == CareerState.Role.SLAVE:
		_header_label.text = "SLAVE · %s · BOUT %d/%d" % [
			arena_short, career.bout_number, career.stage_total_bouts()]
	var owner_text := "Lanista: %s" % career.lanista_name
	if career.manages_roster():
		owner_text = "%s %s" % [career.role_name(), career.lanista_name]
	var school_text := career.school_name
	# The first header line already names the arena; omit a repeated city only here.
	var school_parts := school_text.split(" — ")
	if school_parts.size() == 2 and school_parts[1].to_upper() == arena_short:
		school_text = school_parts[0]
	var fighter_text := career.active_fighter_display_name()
	var base_text := _header_label.text
	_header_label.tooltip_text = career.identity_summary()
	var header_font := _header_label.get_theme_font("font")
	var header_size := 16
	var header_width := maxf(400.0, _header_label.size.x if _header_label.size.x > 0.0 else 820.0)
	var arrangements: Array[String] = [
		base_text + " · " + fighter_text + "\n" + school_text + " · " + owner_text,
		base_text + " · " + school_text + "\n" + fighter_text + " · " + owner_text,
		base_text + " · " + owner_text + "\n" + fighter_text + " · " + school_text,
	]
	var best_width := INF
	for arrangement in arrangements:
		var width := 0.0
		for line in arrangement.split("\n"):
			width = maxf(width, header_font.get_string_size(Terminology.display(line), HORIZONTAL_ALIGNMENT_LEFT, -1, header_size).x)
		if width < best_width:
			best_width = width
			_header_label.text = arrangement
	while header_size > 11:
		var widest := 0.0
		for line in _header_label.text.split("\n"):
			widest = maxf(widest, header_font.get_string_size(Terminology.display(line), HORIZONTAL_ALIGNMENT_LEFT, -1, header_size).x)
		if widest <= header_width:
			break
		header_size -= 1
	_header_label.add_theme_font_size_override("font_size", header_size)

	# Roster panel (Lanista only).
	_roster_panel.visible = is_lanista
	if is_lanista:
		for i in _roster_buttons.size():
			var rbtn: Button = _roster_buttons[i]
			if i < career.roster.size():
				var rf: Dictionary = career.roster[i]
				var alive := bool(rf.get("alive", false))
				var rname := str(rf.get("name", career.player_name))
				var rclass := Fighter.class_name_of(int(rf.get("kind", 0)))
				if alive:
					var rage := int(rf.get("age", RomanUniverse.DEFAULT_FIGHTER_AGE))
					rbtn.text = "%s (Age %d)\n%s · %d HP" % [rname, rage, rclass, int(round(float(rf.get("health", 0.0))))]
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
			"%s — Age %d · %s · Talent: %s (%.2fx)\n" +
			"Lanista: %s (Age %d)   |   Gear: %s (%d%%)%s%s"
		) % [
			career.active_fighter_display_name(),
			career.active_fighter_age(),
			career.ludus_rank_name(),
			career.active_fighter_talent_label(),
			career.active_fighter_talent(),
			career.lanista_name,
			career.lanista_age,
			career.gear_tier_name(),
			int(round(career.gear_condition)),
			"  [WORN!]" if career.gear_condition < CareerState.WEAR_THRESHOLD else "",
			share_text,
		]
		var s100 := career.effective_stats_100()
		var fit := career.active_fighter_style_fit()
		var scaeva_tag := " · [Scaeva]" if bool(s100.get("is_left_handed", false)) else ""
		var pot_line := SF.potential_summary(career.active_fighter_potentials(), Terminology.use_latin())
		_stats_label.text = "Statura %d cm · Pondus %.1f kg%s   |   STR %d · SPD %d · END %d · Duritia %d · SKL %d · BRV %d   |   Best Fit: %s\n%s" % [
			int(s100["height_cm"]),
			float(s100["weight_kg"]),
			scaeva_tag,
			int(s100["strength"]),
			int(s100["speed"]),
			int(s100["endurance"]),
			int(s100["toughness"]),
			int(s100["skill"]),
			int(s100["bravery"]),
			str(fit["class_name"]),
			pot_line,
		]
		if _physique_label != null:
			var assign_note := career.lanista_assignment_reason_la if Terminology.use_latin() else career.lanista_assignment_reason_en
			_physique_label.text = assign_note
			_physique_label.visible = not assign_note.is_empty()
		_refresh_hub_fighter_preview(career)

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
					var opp_c := career.contract_opponent_display_name(c)
					cbtn.text = "%s\n%s · %dd (+25%%)" % [
						str(c["label"]), opp_c, int(c["purse"])]
					var sel := i == career.selected_contract_index
					cbtn.modulate = Color(1.0, 0.88, 0.42) if sel else Color(0.80, 0.80, 0.84)
			_bout_label.text = "Opponent: %s (Age %d)  |  Missio: %d%%  |  Arena: %s" % [
				career.opponent_display_name(),
				career.opponent_age,
				int(round(career.missio_survival_chance() * 100.0)),
				str(arena_info["name"]),
			]
	else:
		_bout_header_label.text = "SCHEDULED BOUT (REALISTIC PAIRING)"
		_bout_label.text = (
			"NEXT BOUT: %s (Age %d)   |   Arena: %s\n" +
			"Base Purse: %dd   |   Fame: +%d   |   Missio: %d%%   |   Era: %s"
		) % [
			career.opponent_display_name(),
			career.opponent_age,
			str(arena_info["name"]),
			int(spec["purse"]),
			int(spec["fame"]),
			int(round(career.missio_survival_chance() * 100.0)),
			str(milestone["title"]),
		]

	_actions_label.text = "Quarter Actions Left: %d / %d" % [career.actions_left, CareerState.ACTIONS_PER_WEEK]
	_log_label.text = career.last_log

	var btn_palus: Button = _action_buttons["palus_train"]
	btn_palus.text = "Palus Post Drill\n+2% END/SKL"
	btn_palus.disabled = not career.can_palus_train()

	if _training_profile_label != null:
		var st_t := career.effective_stats_100()
		var tal_v := career.active_fighter_talent()
		_training_profile_label.text = (
			"Age %d · Talent: %d (%s) · STR %d/%d · SPD %d/%d · END %d/%d · Duritia %d/%d · SKL %d/%d\n" +
			"Facilities: %s · Tools: %s (%.2fx growth)"
		) % [
			career.active_fighter_age(),
			RomanUniverse.talent_score(tal_v),
			career.active_fighter_talent_label(),
			int(st_t["strength"]), int(round(career.stat_ceiling_100("strength"))),
			int(st_t["speed"]), int(round(career.stat_ceiling_100("speed"))),
			int(st_t["endurance"]), int(round(career.stat_ceiling_100("endurance"))),
			int(st_t["toughness"]), int(round(career.stat_ceiling_100("toughness"))),
			int(st_t["skill"]), int(round(career.stat_ceiling_100("skill"))),
			RomanUniverse.ludus_tier_name(career.ludus_tier),
			RomanUniverse.tools_tier_name(career.training_tools_tier),
			career.training_facility_multiplier(),
		]

	var btn_str: Button = _action_buttons["train_strength"]
	btn_str.text = "Strength: Double-Weight & Halteres\nHeavy weapons/cratis · +STR"
	btn_str.disabled = not career.can_train("strength")

	if _action_buttons.has("train_speed"):
		var btn_spd: Button = _action_buttons["train_speed"]
		btn_spd.text = "Velocitas: Cursus & Sand Sprints\nFootwork & explosive drills · +SPD"
		btn_spd.disabled = not career.can_train("speed")

	var btn_end: Button = _action_buttons["train_endurance"]
	btn_end.text = "Endurance: Laps & Hordearii\nRunning/conditioning · +END"
	btn_end.disabled = not career.can_train("endurance")

	if _action_buttons.has("train_toughness"):
		var btn_tgh: Button = _action_buttons["train_toughness"]
		btn_tgh.text = "Duritia: Hordearii & Sparring\nImpact hardening · +TGH"
		btn_tgh.disabled = not career.can_train("toughness")

	var btn_skl: Button = _action_buttons["train_skill"]
	btn_skl.text = "Skill: Wooden Rudis & Palus\nSparring & post drills · +SKL"
	btn_skl.disabled = not career.can_train("skill")

	var btn_rest: Button = _action_buttons["rest"]
	var m_cost := career.medicus_cost_for_facilities()
	var m_heal := int(round(career.medicus_heal_for_facilities()))
	if career.will_use_medicus():
		var med_src := "Valetudinarium" if career.infirmary_tier >= 1 else "Outside Medicus"
		btn_rest.text = "Infirmary (%s)\n+%d HP (%dd)" % [med_src, m_heal, m_cost]
	else:
		btn_rest.text = "Rest in Cells\n+25 HP (Free)"
	btn_rest.disabled = not career.can_rest_or_heal()
	if _hospital_summary_label != null:
		var care_note := ""
		if career.role == CareerState.Role.FREE_GLADIATOR:
			care_note = "  ·  Contracted Ludus Valetudinarium care included in your auctoramentum."
		elif career.role == CareerState.Role.SLAVE:
			care_note = "  ·  Owner's Valetudinarium care (%s)." % career.lanista_name
		_hospital_summary_label.text = "HP: %d/100  ·  Fatigue: %d%%  ·  Facility: %s (Medicus: +%d HP for %dd).%s" % [
			int(round(career.health)), int(round(career.fatigue)),
			RomanUniverse.infirmary_tier_name(career.infirmary_tier), m_heal, m_cost, care_note]

	# Sprint 9 (Jobs 39 & 61): Refresh workout hours, fatigue, decay note & interactive mini-game drills.
	var use_la := Terminology.use_latin()
	if _workout_hours_label != null:
		var decay_n := career.last_decay_note_la if use_la else career.last_decay_note_en
		var decay_tail := ("  |  " + decay_n) if not decay_n.is_empty() else ""
		var school_tag := "Real Ludus" if career.owned_by_real_ludus else "Small Provincial Yard"
		_workout_hours_label.text = "Workout Hours: %dh / %dh  ·  Fatigue: %d%%  ·  %s%s" % [
			career.quarter_hours_left, career.quarter_hours_max, int(round(career.fatigue)), school_tag, decay_tail]
	# Job 82: show every training action offered by this lanista's school, for every role.
	if _train_grid != null:
		_train_grid.visible = true
	for tid in LT.STAT_TRAINING_FACILITY.keys():
		var tb: Button = _action_buttons.get(tid)
		if tb == null:
			continue
		tb.visible = career.training_available_at_ludus(str(tid))
		var cost := int(LT.DRILL_SPECS["palus"]["hours"]) if tid == "palus_train" else LT.SINGLE_STAT_TRAIN_HOURS
		tb.text = "%s · -%dh" % [tb.text, cost]
	for did in ["palus", "conditioning", "sparring"]:
		var dbtn: Button = _drill_buttons.get(did)
		if dbtn == null:
			continue
		var spec_d: Dictionary = LT.DRILL_SPECS[did]
		var gate := career.can_run_drill(did)
		var title_d := str(spec_d["name_la"] if use_la else spec_d["name_en"])
		dbtn.visible = career.training_available_at_ludus(str(did))
		if bool(gate["ok"]):
			dbtn.text = "%s\n-%dh · +%d%% Fatigue" % [title_d, int(spec_d["hours"]), int(round(float(spec_d["fatigue"])))]
			dbtn.disabled = false
			dbtn.tooltip_text = ""
		else:
			var rsn := str(gate["reason_la"] if use_la else gate["reason_en"])
			dbtn.text = "%s\n%s" % [title_d, rsn]
			dbtn.disabled = true
			dbtn.tooltip_text = Terminology.display(rsn)

	if _empty_roster_label != null:
		_empty_roster_label.visible = (career.manages_roster() and career.living_roster_count() == 0)

	if _home_status_label != null:
		if career.role == CareerState.Role.SLAVE:
			_home_status_label.text = "HOME HUB: SLAVE CELLA  ·  %s  ·  Owner: %s  ·  HP %d/100  ·  Hours %dh/%dh" % [
				career.slave_cell_status_label(use_la), career.lanista_name,
				int(round(career.health)), career.quarter_hours_left, career.quarter_hours_max]
	if _slave_rudis_progress_label != null:
		var is_slave_playing := (career.role == CareerState.Role.SLAVE and career.active)
		_slave_rudis_progress_label.visible = is_slave_playing
		if is_slave_playing:
			var buyout_c := career.peculium_buyout_cost()
			var crowd_pct := int(round(career.crowd_rudis_chance(true, false) * 100.0))
			var crowd_str := ("%d%% on clean win" % crowd_pct) if crowd_pct > 0 else ("needs Bout %d+ & %d+ Fame" % [CareerState.MIN_BOUTS_FOR_CROWD_RUDIS, CareerState.CROWD_RUDIS_FAME_THRESHOLD])
			_slave_rudis_progress_label.text = "RUDIS PATHS · Peculium: %d / %dd  ·  Veteran Service: Bout %d / %d  ·  Crowd Grant: %s" % [
				career.denarii, buyout_c, career.bout_number, CareerState.MAX_SLAVE_BOUTS, crowd_str]
	if _peculium_buyout_button != null:
		var show_buy := (career.role == CareerState.Role.SLAVE and career.active)
		_peculium_buyout_button.visible = show_buy
		if show_buy:
			var buyout_cost := career.peculium_buyout_cost()
			_peculium_buyout_button.text = "Buy Freedom — Peculium: %d / %d denarii" % [career.denarii, buyout_cost]
			_peculium_buyout_button.disabled = not career.can_buy_freedom()
		elif career.role == CareerState.Role.FREE_GLADIATOR:
			var rent_note := ("-%dd/Q rent" % LT.INSULA_RENT_QUARTERLY) if career.free_housing == "insula" else "0 rent"
			_home_status_label.text = "HOME HUB: %s (%s)  ·  Commute to Contracted Ludus for training & Valetudinarium care" % [
				career.free_housing_label(use_la), rent_note]
		elif career.role == CareerState.Role.LANISTA:
			var p_lbl := "Owned Compound (0 rent)" if career.premises_type == "owned" else ("Rented Premises (-%dd/Q)" % LT.PREMISES_RENT_QUARTERLY)
			_home_status_label.text = "HOME HUB: LANISTA COMPOUND  ·  %s  ·  Roster %d / %d" % [
				p_lbl, career.living_roster_count(), career.barracks_roster_capacity()]
		else:
			_home_status_label.text = "HOME HUB: %s  ·  Public Opinion %d/100" % [career.role_name(), career.public_opinion]

	if _free_housing_row != null:
		_free_housing_row.visible = (career.role == CareerState.Role.FREE_GLADIATOR and career.active)
		if _free_housing_row.visible:
			_rent_insula_button.text = "Rent Insula Room (%dd/Q)" % LT.INSULA_RENT_QUARTERLY
			_rent_insula_button.disabled = not career.can_rent_insula()
			_buy_domus_button.text = "Buy Domus House (%dd · 0 Rent)" % LT.DOMUS_BUY_COST
			_buy_domus_button.disabled = not career.can_buy_domus()
			_move_bunk_button.text = "Barracks Bunk (0 Rent)"
			_move_bunk_button.visible = career.can_move_to_bunk()

	if _lanista_facility_strip != null:
		_lanista_facility_strip.visible = (career.role == CareerState.Role.LANISTA)
		if _lanista_facility_strip.visible:
			for fid in ["ludus", "infirmary", "kitchen", "barracks", "armoury"]:
				var sb: Button = _lanista_strip_buttons.get(fid)
				if sb == null:
					continue
				var finfo := career.facility_info(fid, use_la)
				var t_cur := int(finfo["tier"])
				var t_max := int(finfo["max_tier"])
				if t_cur < t_max:
					sb.text = "%s (T%d/%d)
Upgrade %dd" % [str(finfo["label"]), t_cur, t_max, int(finfo["next_cost"])]
					sb.disabled = not career.can_upgrade_facility(fid)
				else:
					sb.text = "%s (T%d/%d)
Max Tier" % [str(finfo["label"]), t_cur, t_max]
					sb.disabled = true

	if _free_progression_row != null:
		_free_progression_row.visible = (career.role == CareerState.Role.FREE_GLADIATOR and career.active)
		if _free_progression_row.visible:
			_free_doctor_button.text = "Work as Hired Doctor (+%dd/Q)" % LT.DOCTOR_QUARTER_WAGE
			_free_rent_button.text = "Rent Yard/House (%dd)" % LT.PREMISES_RENT_DEPOSIT
			_free_rent_button.disabled = not bool(career.can_found_school("rented")["ok"])
			_free_buy_button.text = "Buy Compound (%dd)" % LT.PREMISES_BUY_COST
			_free_buy_button.disabled = not bool(career.can_found_school("owned")["ok"])

	if _facilities_panel != null:
		_facilities_panel.visible = is_lanista
		if is_lanista:
			for fid in ["ludus", "infirmary", "kitchen", "barracks", "armoury"]:
				var fbtn: Button = _facility_buttons.get(fid)
				if fbtn == null:
					continue
				var finfo := career.facility_info(fid, use_la)
				if int(finfo["tier"]) < int(finfo["max_tier"]):
					fbtn.text = "%s\n-> %s (%dd)" % [str(finfo["label"]), str(finfo["next_label"]), int(finfo["next_cost"])]
					fbtn.disabled = not career.can_upgrade_facility(fid)
				else:
					fbtn.text = "%s\n(Max Tier)" % str(finfo["label"])
					fbtn.disabled = true
			if _premises_buyout_button != null:
				var can_buyout := career.role == CareerState.Role.LANISTA and career.premises_type == "rented"
				_premises_buyout_button.visible = can_buyout
				if can_buyout:
					var bo_cost := LT.PREMISES_BUY_COST - LT.PREMISES_RENT_DEPOSIT
					_premises_buyout_button.text = "Buy Out Rented Premises (%dd — 0 rent, unlocks Tier 3)" % bo_cost
					_premises_buyout_button.disabled = (career.denarii < bo_cost)

	var btn_rq: Button = _action_buttons["rest_quarter"]
	btn_rq.text = "Rest a Quarter (Q+1)\n+40 HP"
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

	if career.is_political_role() and not career.munus_card_ready:
		_enter_arena_button.text = "ASSEMBLE MUNUS CARD (CURIA)"
		_enter_arena_button.disabled = true
	elif career.can_enter_arena():
		# Job 46: a Slave marches wherever the lanista sends him.
		_enter_arena_button.text = "IUSSU LANISTAE" if career.role == CareerState.Role.SLAVE else "ENTER ARENA (Q+1)"
		_enter_arena_button.disabled = false
	else:
		_enter_arena_button.text = "RECRUIT A FIGHTER FIRST"
		_enter_arena_button.disabled = true


	# Job 77: Slave Cella & Edictum never offer Armoury, Infirmary or Ledger shortcuts.
	var slave_locked := career.role == CareerState.Role.SLAVE
	if _cella_gear_btn != null:
		_cella_gear_btn.visible = not slave_locked
	if _cella_rest_btn != null:
		_cella_rest_btn.visible = not slave_locked
	if _edict_ledger_btn != null:
		_edict_ledger_btn.visible = not slave_locked
	if slave_locked:
		if is_gear_visible():
			close_gear()
		if is_hub_panel_visible("hospital"):
			close_hub_panel()
		if is_ledger_visible():
			close_ledger()

	if is_hub_panel_visible("slave_career"):
		if career.role == CareerState.Role.SLAVE:
			_refresh_slave_career(career)
		else:
			close_hub_panel()
	if is_summons_visible() and (career.role != CareerState.Role.SLAVE or not career.can_enter_arena()):
		_hide_summons()
	_refresh_hub_scene(career)
	_refresh_infirmary_scene()
	_refresh_era_dispatch(career)
	Terminology.apply_tree(self)  # Job 45

func _build_status_bar() -> PanelContainer:
	var bar := _make_card(8)
	bar.custom_minimum_size = Vector2(0, 56)
	var panel := bar.get_theme_stylebox("panel").duplicate() as StyleBox
	panel.content_margin_top = 4.0
	panel.content_margin_bottom = 4.0
	bar.add_theme_stylebox_override("panel", panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)

	_bar_hp_label = _make_left_label("HP 100/100", 16, Color(0.55, 0.92, 0.55))
	row.add_child(_bar_hp_label)

	_bar_money_label = _make_left_label("15 Denarii", 16, Color(0.98, 0.85, 0.40))
	row.add_child(_bar_money_label)

	_bar_rank_label = _make_left_label("Tiro · Slave", 16, Color(0.96, 0.78, 0.48))
	_bar_rank_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar_rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar_rank_label.clip_text = false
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

	var stats_row := HBoxContainer.new()
	stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(stats_row)
	_bar_stats_label = _make_left_label("STR 100 · END 100 · SKL 100 · SPD 100 · TGH 100 · BRV 100", 16, Color(0.86, 0.90, 0.95))
	_bar_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar_stats_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_row.add_child(_bar_stats_label)
	bar.resized.connect(_fit_status_bar)

	return bar


func _build_ludus_view() -> Control:
	var root_col := VBoxContainer.new()
	root_col.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_col.add_theme_constant_override("separation", 6)

	# Clean, minimal scene header strip (location + autosave badge + Title exit).
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	root_col.add_child(top_bar)

	_header_label = _make_label("CAPUA LUDUS · 73 BC", 20, Color(0.96, 0.82, 0.42))
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_label.clip_text = true
	top_bar.add_child(_header_label)

	_save_button = _make_label("Autosaved", 15, Color(0.80, 0.74, 0.58, 0.85))
	_save_button.custom_minimum_size = Vector2(130, 38)
	_save_button.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_save_button.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_save_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(_save_button)

	# Job 45: one-tap English / Latin terminology pill beside the hub controls.
	_terms_button = Terminology.make_toggle_button(Vector2(190, 48), 18)
	_terms_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_bar.add_child(_terms_button)

	_title_button = _make_styled_button("Title", Vector2(92, 48), 16)
	_title_button.pressed.connect(func() -> void: back_to_title_pressed.emit())
	top_bar.add_child(_title_button)

	# Full-bleed clickable spatial Hub Scene.
	_hub_scene = SceneHotspotView.new()
	_hub_scene.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_scene.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hub_scene.custom_minimum_size = Vector2.ZERO
	root_col.add_child(_hub_scene)

	# Sprint 10 (Job 51): Live 5-facility compound strip for Lanista's rented/owned house.
	_lanista_facility_strip = HBoxContainer.new()
	_lanista_facility_strip.add_theme_constant_override("separation", 6)
	_lanista_facility_strip.visible = false
	root_col.add_child(_lanista_facility_strip)
	for fid in ["ludus", "infirmary", "kitchen", "barracks", "armoury"]:
		var sb := _make_styled_button(fid, Vector2(120, 54), 12,
			Color(0.15, 0.19, 0.13, 0.95), Color(0.74, 0.84, 0.50, 0.95))
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var act_id: String = "upgrade_" + str(fid)
		sb.pressed.connect(func() -> void: action_requested.emit(act_id))
		_lanista_strip_buttons[fid] = sb
		_lanista_facility_strip.add_child(sb)

	# Register all role-specific hotspot Buttons on _hub_scene.
	_palus_hotspot_button = _make_styled_button("Palus Post", Vector2(250, 74), 20)
	_palus_hotspot_button.pressed.connect(func() -> void: open_hub_panel("training"))
	_hub_scene.register_hotspot("palus", _palus_hotspot_button, Rect2(44, 108, 250, 74),
		"Training · Palus Drills", "palus")

	_gear_button = _make_styled_button("Equipment", Vector2(250, 74), 20)
	_gear_button.pressed.connect(func() -> void:
		if _gear_career != null:
			open_gear(_gear_career))
	_hub_scene.register_hotspot("armoury", _gear_button, Rect2(44, 256, 250, 74),
		"Armoury Rack · 5 Gear Slots", "armoury")

	_hospital_hotspot_button = _make_styled_button("Infirmary", Vector2(250, 74), 20)
	_hospital_hotspot_button.pressed.connect(func() -> void: open_hub_panel("hospital"))
	_hub_scene.register_hotspot("hospital", _hospital_hotspot_button, Rect2(44, 404, 250, 74),
		"Hospital Door · Heal & Rest", "hospital")

	_cella_hotspot_button = _make_styled_button("Cella Barracks", Vector2(310, 76), 20)
	_cella_hotspot_button.pressed.connect(func() -> void: open_hub_panel("cella"))
	_hub_scene.register_hotspot("cella", _cella_hotspot_button, Rect2(465, 118, 310, 76),
		"Stats, Contracts & Log", "cella")

	_recruiting_hotspot_button = _make_styled_button("Recruiting Gate", Vector2(290, 78), 20)
	_recruiting_hotspot_button.pressed.connect(func() -> void:
		if _world_career != null:
			open_world(_world_career)
		elif _cena_career != null:
			open_world(_cena_career))
	_hub_scene.register_hotspot("recruiting", _recruiting_hotspot_button, Rect2(56, 336, 290, 78),
		"Living AI Recruiting Market", "gate")

	_edictum_hotspot_button = _make_styled_button("Wall Edictum", Vector2(310, 76), 20)
	_edictum_hotspot_button.pressed.connect(func() -> void: open_hub_panel("edictum"))
	_hub_scene.register_hotspot("edictum", _edictum_hotspot_button, Rect2(465, 310, 310, 76),
		"Next Bout, Cena & Betting", "edictum")

	_ledger_button = _make_styled_button("Ledger", Vector2(290, 78), 20)
	_ledger_button.pressed.connect(func() -> void:
		if _ledger_career != null:
			open_ledger(_ledger_career)
		elif _cena_career != null:
			open_ledger(_cena_career))
	_hub_scene.register_hotspot("desk", _ledger_button, Rect2(475, 118, 290, 78),
		"Lanista's Desk · Upkeep & Bets", "desk")

	_politics_button = _make_styled_button("Curia", Vector2(290, 78), 20)
	_politics_button.visible = false
	_politics_button.pressed.connect(func() -> void:
		if _politics_career != null:
			open_politics(_politics_career)
		elif _cena_career != null:
			open_politics(_cena_career))
	_hub_scene.register_hotspot("munus", _politics_button, Rect2(56, 118, 290, 78),
		"Munus Wax Tablet · AD 177 Card", "munus")

	_balcony_hotspot_button = _make_styled_button("Senate Balcony", Vector2(290, 78), 20)
	_balcony_hotspot_button.pressed.connect(func() -> void: open_hub_panel("balcony"))
	_hub_scene.register_hotspot("balcony", _balcony_hotspot_button, Rect2(475, 118, 290, 78),
		"Public Opinion & Promotions", "balcony")

	_imperial_stand_button = _make_styled_button("Imperial Stand", Vector2(290, 78), 19)
	_imperial_stand_button.pressed.connect(_on_imperial_stand_pressed)
	_hub_scene.register_hotspot("imperial_stand", _imperial_stand_button, Rect2(475, 336, 290, 78),
		"Step Into the Sand (Emperor)", "imperial_stand")

	_world_button = _make_styled_button("World", Vector2(286, 74), 20)
	_world_button.pressed.connect(func() -> void:
		if _world_career != null:
			open_world(_world_career)
		elif _cena_career != null:
			open_world(_cena_career))
	_hub_scene.register_hotspot("milestone", _world_button, Rect2(910, 140, 286, 74),
		"Roman Milestone · Calendar & Atlas", "milestone")

	_enter_arena_button = _make_styled_button("ENTER ARENA (Q+1)", Vector2(286, 84), 19,
		Color(0.55, 0.16, 0.10, 0.96), Color(0.96, 0.78, 0.36, 1.0))
	_enter_arena_button.pressed.connect(_manual_enter_arena)
	_hub_scene.register_hotspot("gate", _enter_arena_button, Rect2(910, 360, 286, 84),
		"Iron Arena Gate · Fight!", "gate", true)

	_hub_scene.fitted_scene = true
	for scene in Sprint11Scenes.SCENES.keys():
		if scene in ["entry_forum", "valetudinarium"]:
			continue
		for hotspot in Sprint11Scenes.SCENES[scene]["hotspots"].keys():
			var key := "%s/%s" % [scene, hotspot]
			var b := _make_styled_button("", Vector2.ZERO, 18)
			b.name = "Sprint11_%s_%s" % [scene, hotspot]
			b.pressed.connect(activate_sprint11_hotspot.bind(str(scene), str(hotspot)))
			_hub_scene.register_hotspot(key, b, Rect2(0, 0, 1, 1))
			_hub_scene.set_hotspot_visible(key, false)

	return root_col


func _on_imperial_stand_pressed() -> void:
	var c := _politics_career if _politics_career != null else _cena_career
	if c == null or c.role != CareerState.Role.EMPEROR:
		return
	c.set_emperor_steps_in(not c.emperor_steps_in)
	refresh(c)
	politics_changed.emit()


func _build_hub_panel_overlay() -> Control:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.custom_minimum_size = Vector2.ZERO
	overlay.clip_contents = true
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 25

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.01, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)

	var safe_margin := MarginContainer.new()
	safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe_margin.add_theme_constant_override("margin_left", 24)
	safe_margin.add_theme_constant_override("margin_right", 24)
	safe_margin.add_theme_constant_override("margin_top", 14)
	safe_margin.add_theme_constant_override("margin_bottom", 14)
	overlay.add_child(safe_margin)

	var card := _make_card(14)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2.ZERO
	card.clip_contents = true
	_hub_panel_card = card
	safe_margin.add_child(card)

	var outer_col := VBoxContainer.new()
	outer_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_col.add_theme_constant_override("separation", 10)
	card.add_child(outer_col)

	# Pinned header: always inside viewport bounds on 1280x720 and 1566x720.
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	outer_col.add_child(hdr)

	_hub_panel_title = _make_left_label("LUDUS PANEL", 22, Color(0.96, 0.82, 0.42))
	_hub_panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(_hub_panel_title)

	_hub_panel_close_btn = _make_styled_button("Back to Scene", Vector2(190, 56), 18)
	_hub_panel_close_btn.pressed.connect(_on_hub_panel_back)
	hdr.add_child(_hub_panel_close_btn)

	_hub_panel_scroll = ScrollContainer.new()
	_hub_panel_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_panel_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hub_panel_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer_col.add_child(_hub_panel_scroll)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	_hub_panel_scroll.add_child(col)
	_hub_panel_touch = TouchScroll.attach(_hub_panel_scroll)

	# --- Section 1: Training (Palus Post) ---
	var training_sec := VBoxContainer.new()
	training_sec.add_theme_constant_override("separation", 10)
	col.add_child(training_sec)
	_hub_panel_sections["training"] = training_sec

	_actions_label = _make_left_label("Quarter Actions Left: 2 / 2", 20, Color(0.96, 0.84, 0.46))
	training_sec.add_child(_actions_label)

	_workout_hours_label = _make_left_label("Workout Hours: 140h / 140h · Fatigue: 0%", 16, Color(0.90, 0.92, 0.72))
	_workout_hours_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	training_sec.add_child(_workout_hours_label)

	_training_profile_label = _make_left_label("", 15, Color(0.90, 0.88, 0.78))
	_training_profile_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	training_sec.add_child(_training_profile_label)

	# Sprint 9 (Jobs 39 & 61): Interactive Courtyard Training Mini-Game Drills (>= 96px tall for touch)
	var drill_row := HBoxContainer.new()
	drill_row.add_theme_constant_override("separation", 10)
	training_sec.add_child(drill_row)
	for did in ["palus", "conditioning", "sparring"]:
		var dbtn := _make_styled_button(did, Vector2(160, 96), 15,
			Color(0.24, 0.16, 0.09, 0.96), Color(0.86, 0.68, 0.30, 1.0))
		dbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dbtn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var drill_key := str(did)
		dbtn.pressed.connect(func() -> void:
			var c := _current_hub_career()
			if c != null and not bool(c.can_run_drill(drill_key)["ok"]):
				return
			if _check_slave_summons():
				return
			if _minigame_overlay != null:
				_minigame_overlay.start_drill(drill_key))
		_drill_buttons[drill_key] = dbtn
		drill_row.add_child(dbtn)
	var train_grid := GridContainer.new()
	_train_grid = train_grid
	train_grid.columns = 2
	train_grid.add_theme_constant_override("h_separation", 10)
	train_grid.add_theme_constant_override("v_separation", 10)
	training_sec.add_child(train_grid)
	for id in ["palus_train", "train_strength", "train_speed", "train_endurance", "train_toughness", "train_skill"]:
		var btn := _make_styled_button(id, Vector2(280, 68), 16)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if is_summons_visible():
				return
			action_requested.emit(id)
			_check_slave_summons())
		_action_buttons[id] = btn
		train_grid.add_child(btn)

	# --- Section 2: Hospital / Infirmary ---
	var hosp_sec := VBoxContainer.new()
	hosp_sec.add_theme_constant_override("separation", 12)
	col.add_child(hosp_sec)
	_hub_panel_sections["hospital"] = hosp_sec

	_hospital_summary_label = _make_left_label("Rest at the infirmary to recover HP, or advance a full quarter.", 18, Color(0.92, 0.88, 0.78))
	_hospital_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hosp_sec.add_child(_hospital_summary_label)

	var hosp_row := HBoxContainer.new()
	hosp_row.add_theme_constant_override("separation", 12)
	hosp_sec.add_child(hosp_row)
	for id in ["rest", "rest_quarter"]:
		var btn := _make_styled_button(id, Vector2(420, 82), 18)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_infirmary_action.bind(str(id)))
		_action_buttons[id] = btn
		hosp_row.add_child(btn)

	_infirmary_recover_button = _make_styled_button("Rest & Recover", Vector2(420, 96), 18)
	_infirmary_recover_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_infirmary_recover_button.pressed.connect(func() -> void: _infirmary_action("recover_ludus"))
	hosp_row.add_child(_infirmary_recover_button)
	hosp_row.move_child(_infirmary_recover_button, 1)

	_infirmary_log_label = _make_left_label("", 17, Color(0.90, 0.88, 0.78))
	_infirmary_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hosp_sec.add_child(_infirmary_log_label)

	# --- Section 3: Cella Barracks / Yard Roster ---
	var cella_sec := VBoxContainer.new()
	cella_sec.add_theme_constant_override("separation", 8)
	col.add_child(cella_sec)
	_hub_panel_sections["cella"] = cella_sec

	_home_status_label = _make_left_label("", 16, Color(0.98, 0.86, 0.46))
	_home_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cella_sec.add_child(_home_status_label)

	_slave_rest_button = _make_styled_button("Rest in Cella", Vector2(260, 96), 18)
	_slave_rest_button.visible = false
	_slave_rest_button.pressed.connect(func() -> void:
		var c := _current_hub_career()
		if c != null and not is_summons_visible() and c.can_recover_in_bed():
			action_requested.emit("recover_ludus")
			_check_slave_summons())
	cella_sec.add_child(_slave_rest_button)
	_slave_rudis_progress_label = _make_left_label("", 15, Color(0.96, 0.84, 0.50))
	_slave_rudis_progress_label.visible = false
	cella_sec.add_child(_slave_rudis_progress_label)
	_peculium_buyout_button = _make_styled_button("Buy Freedom (Peculium)", Vector2(320, 72), 17,
		Color(0.18, 0.24, 0.14, 0.96), Color(0.86, 0.74, 0.36, 1.0))
	_peculium_buyout_button.visible = false
	_peculium_buyout_button.pressed.connect(func() -> void: action_requested.emit("buy_freedom_peculium"))
	cella_sec.add_child(_peculium_buyout_button)

	# Sprint 10 (Job 51): Free Gladiator Residence (Barracks Bunk / Rented Insula / Owned Domus)
	_free_housing_row = HBoxContainer.new()
	_free_housing_row.add_theme_constant_override("separation", 8)
	_free_housing_row.visible = false
	cella_sec.add_child(_free_housing_row)
	_rent_insula_button = _make_styled_button("Rent Insula Room (12d/Q)", Vector2(200, 56), 14,
		Color(0.18, 0.16, 0.10, 0.96), Color(0.86, 0.72, 0.36, 1.0))
	_rent_insula_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rent_insula_button.pressed.connect(func() -> void: action_requested.emit("rent_insula"))
	_free_housing_row.add_child(_rent_insula_button)
	_buy_domus_button = _make_styled_button("Buy Domus House (95d · 0 Rent)", Vector2(220, 56), 14,
		Color(0.14, 0.22, 0.14, 0.96), Color(0.60, 0.84, 0.50, 1.0))
	_buy_domus_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_domus_button.pressed.connect(func() -> void: action_requested.emit("buy_domus"))
	_free_housing_row.add_child(_buy_domus_button)
	_move_bunk_button = _make_styled_button("Barracks Bunk (0 Rent)", Vector2(180, 56), 14)
	_move_bunk_button.pressed.connect(func() -> void: action_requested.emit("move_to_bunk"))
	_move_bunk_button.visible = false
	_free_housing_row.add_child(_move_bunk_button)

	_roster_panel = _make_card(8)
	cella_sec.add_child(_roster_panel)
	var roster_box := VBoxContainer.new()
	roster_box.add_theme_constant_override("separation", 4)
	_roster_panel.add_child(roster_box)
	roster_box.add_child(_make_left_label("LUDUS ROSTER (TAP TO SELECT)", 15, Color(0.95, 0.78, 0.40)))
	var roster_row := HBoxContainer.new()
	roster_row.add_theme_constant_override("separation", 6)
	roster_box.add_child(roster_row)
	for i in CareerState.LANISTA_MAX_ROSTER:
		var rbtn := _make_styled_button("Slot %d" % (i + 1), Vector2(120, 52), 14)
		rbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rbtn.pressed.connect(func() -> void: fighter_selected.emit(i))
		_roster_buttons.append(rbtn)
		roster_row.add_child(rbtn)
	_recruit_button = _make_styled_button("Recruit\n(35d)", Vector2(114, 52), 14,
		Color(0.16, 0.24, 0.14, 0.94), Color(0.58, 0.80, 0.46, 0.95))
	_recruit_button.pressed.connect(func() -> void: recruit_requested.emit())
	roster_row.add_child(_recruit_button)
	_roster_panel.visible = false

	_facilities_panel = _make_card(8)
	cella_sec.add_child(_facilities_panel)
	var fac_box := VBoxContainer.new()
	fac_box.add_theme_constant_override("separation", 4)
	_facilities_panel.add_child(fac_box)
	fac_box.add_child(_make_left_label("LANISTA FACILITIES (UPGRADE WITH TREASURY)", 14, Color(0.95, 0.78, 0.40)))
	var fac_row := HBoxContainer.new()
	fac_row.add_theme_constant_override("separation", 6)
	fac_box.add_child(fac_row)
	for fid in ["ludus", "infirmary", "kitchen", "barracks", "armoury"]:
		var fbtn := _make_styled_button(fid, Vector2(150, 52), 12,
			Color(0.16, 0.20, 0.14, 0.94), Color(0.68, 0.82, 0.50, 0.95))
		fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var act_id: String = "upgrade_" + str(fid)
		fbtn.pressed.connect(func() -> void: action_requested.emit(act_id))
		_facility_buttons[fid] = fbtn
		_action_buttons[act_id] = fbtn
		fac_row.add_child(fbtn)
	_premises_buyout_button = _make_styled_button("Buy Out Rented Premises", Vector2(240, 44), 14,
		Color(0.22, 0.18, 0.10, 0.95), Color(0.86, 0.72, 0.34, 1.0))
	_premises_buyout_button.pressed.connect(func() -> void: action_requested.emit("buy_out_premises"))
	_premises_buyout_button.visible = false
	fac_box.add_child(_premises_buyout_button)
	_facilities_panel.visible = false

	# Job 67: Empty-roster guidance for newly opened Lanista yard
	_empty_roster_label = _make_left_label(
		"Your yard is empty — visit the Slave Market or sign an auctoratus (Recruiting Gate) to recruit your first gladiator.",
		15, Color(1.0, 0.78, 0.38))
	_empty_roster_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty_roster_label.visible = false
	cella_sec.add_child(_empty_roster_label)

	# Job 67: Free Gladiator progression — work as hired doctor or rent/buy premises to become Lanista
	_free_progression_row = HBoxContainer.new()
	_free_progression_row.add_theme_constant_override("separation", 8)
	_free_progression_row.visible = false
	cella_sec.add_child(_free_progression_row)
	_free_doctor_button = _make_styled_button("Work as Hired Doctor (+28d/Q)", Vector2(240, 52), 14)
	_free_doctor_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_free_doctor_button.pressed.connect(func() -> void: action_requested.emit("work_doctor"))
	_free_progression_row.add_child(_free_doctor_button)
	_free_rent_button = _make_styled_button("Rent Yard/House (45d)", Vector2(210, 52), 14)
	_free_rent_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_free_rent_button.pressed.connect(func() -> void: action_requested.emit("found_rented"))
	_free_progression_row.add_child(_free_rent_button)
	_free_buy_button = _make_styled_button("Buy Compound (140d)", Vector2(210, 52), 14)
	_free_buy_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_free_buy_button.pressed.connect(func() -> void: action_requested.emit("found_owned"))
	_free_progression_row.add_child(_free_buy_button)

	_status_header_label = _make_left_label("YOUR GLADIATOR", 16, Color(0.88, 0.72, 0.40))
	cella_sec.add_child(_status_header_label)
	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 12)
	cella_sec.add_child(card_row)
	var preview_holder := Control.new()
	preview_holder.custom_minimum_size = Vector2(116, 116)
	preview_holder.clip_contents = true
	card_row.add_child(preview_holder)
	_hub_fighter_preview = TextureRect.new()
	_hub_fighter_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hub_fighter_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hub_fighter_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hub_fighter_preview.custom_minimum_size = Vector2(116, 116)
	_hub_fighter_preview.size = Vector2(116, 116)
	preview_holder.add_child(_hub_fighter_preview)
	var card_text_col := VBoxContainer.new()
	card_text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_text_col.add_theme_constant_override("separation", 4)
	card_row.add_child(card_text_col)
	_status_label = _make_left_label("", 17, Color.WHITE)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_text_col.add_child(_status_label)
	_stats_label = _make_left_label("", 15, Color(0.86, 0.90, 0.94))
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_text_col.add_child(_stats_label)
	_physique_label = _make_left_label("", 14, Color(0.95, 0.85, 0.58))
	_physique_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_physique_label.visible = false
	card_text_col.add_child(_physique_label)

	_auctoramentum_row = HBoxContainer.new()
	_auctoramentum_row.add_theme_constant_override("separation", 6)
	cella_sec.add_child(_auctoramentum_row)
	for i in 3:
		var abtn := _make_styled_button("Offer %d" % (i + 1), Vector2(140, 62), 14,
			Color(0.22, 0.16, 0.08, 0.96), Color(0.92, 0.76, 0.36, 0.95))
		abtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		abtn.pressed.connect(func() -> void: auctoramentum_signed.emit(i))
		_auctoramentum_buttons.append(abtn)
		_auctoramentum_row.add_child(abtn)
	_auctoramentum_row.visible = false

	_contract_row = HBoxContainer.new()
	_contract_row.add_theme_constant_override("separation", 6)
	cella_sec.add_child(_contract_row)
	for i in 2:
		var cbtn := _make_styled_button("Bout %d" % (i + 1), Vector2(160, 56), 15)
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.pressed.connect(func() -> void: contract_selected.emit(i))
		_contract_buttons.append(cbtn)
		_contract_row.add_child(cbtn)
	_contract_row.visible = false

	# Job 64: Quarters strictly handles living/housing, stats, contracts & room exits
	# — ZERO duplicated equipment repair/upgrade buttons (all gear actions live in Armoury).
	var maint_row := HBoxContainer.new()
	maint_row.add_theme_constant_override("separation", 8)
	cella_sec.add_child(maint_row)
	_cella_gear_btn = _make_styled_button("Armamentarium", Vector2(180, 56), 16)
	_cella_gear_btn.pressed.connect(func() -> void:
		close_hub_panel()
		if _gear_career != null:
			open_gear(_gear_career))
	maint_row.add_child(_cella_gear_btn)
	var cella_train_btn := _make_styled_button("Palus Drills", Vector2(150, 56), 16)
	cella_train_btn.pressed.connect(func() -> void: open_hub_panel("training"))
	maint_row.add_child(cella_train_btn)
	_cella_rest_btn = _make_styled_button("Infirmary", Vector2(140, 56), 16)
	_cella_rest_btn.pressed.connect(func() -> void: open_hub_panel("hospital"))
	maint_row.add_child(_cella_rest_btn)

	_log_label = _make_left_label("", 15, Color(0.95, 0.88, 0.68))
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cella_sec.add_child(_log_label)

	# --- Section 4: Wall Edictum Poster (Next Bout) ---
	var edict_sec := VBoxContainer.new()
	edict_sec.add_theme_constant_override("separation", 18)
	col.add_child(edict_sec)
	_hub_panel_sections["edictum"] = edict_sec

	_bout_header_label = _make_left_label("SCHEDULED BOUT (REALISTIC PAIRING)", 16, Color(0.95, 0.62, 0.45))
	_bout_header_label.visible = false
	edict_sec.add_child(_bout_header_label)
	_bout_label = _make_left_label("", 17, Color(0.96, 0.90, 0.82))
	_bout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bout_label.visible = false
	edict_sec.add_child(_bout_label)

	_edictum_panel = PanelContainer.new()
	var edict_style := StyleBoxFlat.new()
	edict_style.bg_color = Color(0.94, 0.88, 0.72, 0.96)
	edict_style.border_color = Color(0.55, 0.20, 0.10, 1.0)
	edict_style.set_border_width_all(3)
	edict_style.set_content_margin_all(24)
	_edictum_panel.add_theme_stylebox_override("panel", edict_style)
	edict_sec.add_child(_edictum_panel)
	_edictum_label = Label.new()
	_edictum_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_edictum_label.add_theme_font_size_override("font_size", 26)
	_edictum_label.add_theme_constant_override("line_spacing", 12)
	_edictum_label.add_theme_color_override("font_color", Color(0.40, 0.10, 0.06))
	_edictum_panel.add_child(_edictum_label)

	_edict_slave_note = _make_left_label("Your lanista will summon you when it is time to fight.", 20, Color(0.96, 0.90, 0.82))
	_edict_slave_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	edict_sec.add_child(_edict_slave_note)

	var edict_actions := HBoxContainer.new()
	edict_actions.add_theme_constant_override("separation", 12)
	edict_sec.add_child(edict_actions)

	_edict_arena_button = _make_styled_button("Enter Arena", Vector2(280, 96), 22,
		Color(0.55, 0.16, 0.10, 0.96), Color(0.96, 0.78, 0.36, 1.0))
	_edict_arena_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edict_arena_button.pressed.connect(_manual_enter_arena)
	edict_actions.add_child(_edict_arena_button)

	var edict_close := _make_styled_button("Close", Vector2(280, 96), 22)
	edict_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edict_close.pressed.connect(_on_hub_panel_back)
	edict_actions.add_child(edict_close)

	# Job 80: the ledger moves to Quarters so the bout announcement stays concise.
	_edict_ledger_btn = _make_styled_button("Ledger & Sponsio Bets", Vector2(240, 56), 17)
	_edict_ledger_btn.pressed.connect(func() -> void:
		close_hub_panel()
		var c := _current_hub_career()
		if c != null:
			open_ledger(c))
	(_hub_panel_sections["cella"] as Control).add_child(_edict_ledger_btn)

	# --- Section 5: Senate Balcony (Public Opinion & Political Promotions) ---
	var balc_sec := VBoxContainer.new()
	balc_sec.add_theme_constant_override("separation", 12)
	col.add_child(balc_sec)
	_hub_panel_sections["balcony"] = balc_sec

	_balcony_opinion_label = _make_left_label("", 18, Color(0.95, 0.90, 0.78))
	_balcony_opinion_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	balc_sec.add_child(_balcony_opinion_label)

	var balc_row := HBoxContainer.new()
	balc_row.add_theme_constant_override("separation", 10)
	balc_sec.add_child(balc_row)

	_promote_button = _make_styled_button("Promote", Vector2(260, 62), 18)
	_promote_button.visible = false
	_promote_button.pressed.connect(_on_ludus_promote)
	balc_row.add_child(_promote_button)

	var balc_roster := _make_styled_button("Roster & Gear", Vector2(200, 62), 17)
	balc_roster.pressed.connect(func() -> void: open_hub_panel("cella"))
	balc_row.add_child(balc_roster)

	var balc_edict := _make_styled_button("Next Bout", Vector2(200, 62), 17)
	balc_edict.pressed.connect(func() -> void: open_hub_panel("edictum"))
	balc_row.add_child(balc_edict)

	var balc_atlas := _make_styled_button("Amphitheatres", Vector2(180, 62), 17)
	balc_atlas.pressed.connect(func() -> void:
		close_hub_panel()
		amphitheatres_pressed.emit())
	balc_row.add_child(balc_atlas)

	# Sprint 11: preserve access to controls from the previous Curia hub.
	var political_row := HBoxContainer.new()
	political_row.add_theme_constant_override("separation", 10)
	balc_sec.add_child(political_row)
	var political_ledger := _make_styled_button("Treasury Ledger", Vector2(260, 96), 17)
	political_ledger.pressed.connect(func() -> void:
		var c := _current_hub_career()
		if c != null and c.is_political_role():
			close_hub_panel()
			open_ledger(c))
	political_row.add_child(political_ledger)
	var political_world := _make_styled_button("World & Recruiting", Vector2(260, 96), 17)
	political_world.pressed.connect(func() -> void:
		var c := _current_hub_career()
		if c != null and c.is_political_role():
			close_hub_panel()
			open_world(c))
	political_row.add_child(political_world)
	_s11_imperial_button = _make_styled_button("Imperial Stand", Vector2(260, 96), 17)
	_s11_imperial_button.pressed.connect(_on_imperial_stand_pressed)
	political_row.add_child(_s11_imperial_button)

	# --- Job 80: Slave Career — past fights only ---
	_slave_career_sec = VBoxContainer.new()
	_slave_career_sec.add_theme_constant_override("separation", 10)
	col.add_child(_slave_career_sec)
	_hub_panel_sections["slave_career"] = _slave_career_sec

	return overlay


func _refresh_hub_scene(career: CareerState) -> void:
	if _hub_scene == null:
		return
	if _hospital_summary_label != null:
		_hospital_summary_label.text = "Current HP: %d / 100   |   Quarter Actions Left: %d / %d   |   Date: %s" % [
			int(round(career.health)), career.actions_left, CareerState.ACTIONS_PER_WEEK, career.current_date_label()]
	if _balcony_opinion_label != null:
		_balcony_opinion_label.text = (
			"Role: %s   |   Public Opinion: %d / 100   |   Munera Hosted: %d\n\n" +
			"Next Rank Requirement: %s"
		) % [career.role_name(), career.public_opinion, career.editor_munera_hosted, career.promotion_hint()]

	# Hide all hotspots first, then enable & position the active role's spatial hub.
	for id in _hub_scene.get_hotspot_ids():
		_hub_scene.set_hotspot_visible(id, false)

	_refresh_sprint11_hub(career)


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
var _cella_gear_btn: Button
var _cella_rest_btn: Button
var _edict_ledger_btn: Button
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


## Job 63: Armoury v3 hotspots, fitted to the approved 480x270 artwork.
const ARMOURY_ART_SIZE := Vector2(480, 270)
const ARMOURY_HOTSPOTS := {
	"helmets": {"en": "Helmets", "la": "Galeae", "slots": ["helmet"], "rects": [Rect2(239, 48, 90, 103), Rect2(0, 33, 76, 95), Rect2(381, 25, 99, 51)]},
	"armour": {"en": "Armour", "la": "Lorica", "slots": ["armour", "limbs"], "rects": [Rect2(371, 82, 109, 29), Rect2(371, 111, 59, 34), Rect2(365, 159, 68, 39), Rect2(338, 198, 95, 59), Rect2(4, 184, 80, 65), Rect2(84, 212, 7, 37)]},
	"shields": {"en": "Shields", "la": "Scuta", "slots": ["shield"], "rects": [Rect2(3, 132, 81, 52), Rect2(84, 145, 33, 67), Rect2(433, 164, 47, 96)]},
	"weapons": {"en": "Weapons", "la": "Arma", "slots": ["weapon"], "rects": [Rect2(329, 25, 52, 57), Rect2(329, 82, 42, 77), Rect2(77, 39, 18, 93), Rect2(204, 80, 35, 68), Rect2(430, 111, 50, 48)]},
	"maintenance_bench": {"en": "Maintenance", "la": "Refectio", "slots": [], "rects": [Rect2(209, 151, 120, 87), Rect2(329, 169, 36, 29), Rect2(329, 198, 9, 28)]},
	"exit": {"en": "Exit", "la": "Exitus", "slots": [], "rects": [Rect2(117, 68, 68, 125), Rect2(99, 68, 18, 77)]},
}
const ARMOURY_CHARACTER_STAND := Rect2(120, 214, 105, 36)
var _armoury_scene: Control
var _armoury_hud: Control
var _armoury_dim: ColorRect
var _armoury_panel: MarginContainer
var _armoury_hotspots: Dictionary = {}
var _armoury_labels: Dictionary = {}
var _armoury_scene_title: Label
var _armoury_scene_close_slot: Control
var _armoury_panel_close_slot: Control
var _armoury_all_button: Button
var _armoury_back_scene: Button
var _armoury_focus := ""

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
	if _slave_blocks(career) or _slave_blocks(_current_hub_career()):
		_note_slave_lanista_control()
		return
	if _gear_view == null:
		_gear_view = _build_gear_view()
		add_child(_gear_view)
	_gear_career = career
	if not GearItems.slot_available(career.player_kind, _gear_slot):
		_gear_slot = "armour"
	_gear_view.visible = true
	_armoury_focus = ""
	_refresh_gear()
	show_armoury_scene()
	_layout_armoury_hotspots()

	Terminology.apply_tree(self)  # Job 45

func close_gear() -> void:
	if _gear_view != null:
		var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		if focused != null and _gear_view.is_ancestor_of(focused):
			focused.release_focus()
		_gear_view.visible = false


func select_gear_slot(slot: String) -> void:
	_armoury_focus = ""
	if _gear_career != null and GearItems.slot_available(_gear_career.player_kind, slot):
		_gear_slot = slot
		match slot:
			"helmet":
				_armoury_focus = "helmets"
			"armour", "limbs":
				_armoury_focus = "armour"
			"shield":
				_armoury_focus = "shields"
			"weapon":
				_armoury_focus = "weapons"
	_refresh_gear()
	if _gear_scroll != null:
		_gear_scroll.scroll_vertical = 0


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
	# Keep Armoury repair & upgrade buttons live
	if _action_buttons.has("repair"):
		var btn_r: Button = _action_buttons["repair"]
		btn_r.text = "Repair Gear\nTo 100%% (%dd)" % CareerState.REPAIR_COST
		btn_r.disabled = not career.can_repair_gear()
	if _action_buttons.has("upgrade"):
		var btn_u: Button = _action_buttons["upgrade"]
		var u_cost := career.next_upgrade_cost()
		btn_u.text = ("Upgrade Gear\n-> %s (%dd)" % [career.next_upgrade_name(), u_cost]) if u_cost > 0 else ("Upgrade Gear\n%s (Max)" % career.gear_tier_name())
		btn_u.disabled = not career.can_upgrade_gear()

	_gear_totals.text = "Worn kit: %.1f kg (%+.1f kg vs Standard)  ·  Move speed %s  ·  Acceleration %s  ·  Stamina recovery %s  ·  Damage %s  ·  Block %s  ·  Condition %d%%" % [
		float(fx["mass_kg"]), float(fx["mass_delta_kg"]), _pct(float(fx["speed_mult"])),
		_pct(float(fx["accel_mult"])), _pct(float(fx["regen_mult"])), _pct(float(fx["weapon_mult"])),
		_pct(float(fx["block_mult"])), int(round(career.gear_condition))]
	_refresh_armoury_scene()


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
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(name_lbl)
	var eff := _make_left_label(gear_item_effect_text(career, id), 14, Color(0.86, 0.90, 0.94))
	eff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(eff)
	var btn: Button
	if worn:
		btn = _make_styled_button("Worn", Vector2(150, 96), 17)
		btn.disabled = true
	elif owned:
		btn = _make_styled_button("Equip", Vector2(150, 96), 18, Color(0.16, 0.24, 0.14, 0.94))
		btn.pressed.connect(func() -> void:
			gear_equip_requested.emit(id)
			_on_gear_equip(id))
	else:
		var tier := GearItems.tier_of(id)
		btn = _make_styled_button("Buy %dd" % GearItems.price(id), Vector2(150, 96), 18)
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
	root.name = "ArmouryView"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.clip_contents = true
	root.mouse_filter = Control.MOUSE_FILTER_STOP

	var base := ColorRect.new()
	base.color = Color(0.04, 0.025, 0.015, 1.0)
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(base)

	_gear_bg_rect = TextureRect.new()
	_gear_bg_rect.name = "ArmouryBackground"
	_gear_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gear_bg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gear_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# Show the whole approved composition, including objects at its edges.
	_gear_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_gear_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var armoury_tex := UiArt.tex("res://assets/art/scenes/armoury_room.png")
	if armoury_tex == null:
		armoury_tex = UiArt.tex("res://assets/art/scenes/ludus_courtyard.png")
		_gear_bg_rect.modulate = Color(0.36, 0.28, 0.22, 1.0)
	else:
		_gear_bg_rect.modulate = Color.WHITE
	_gear_bg_rect.texture = armoury_tex
	root.add_child(_gear_bg_rect)

	_armoury_scene = Control.new()
	_armoury_scene.name = "ArmouryHotspots"
	_armoury_scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_armoury_scene.clip_contents = true
	_armoury_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_armoury_scene)

	for id in ARMOURY_HOTSPOTS.keys():
		var hid := str(id)
		var spec: Dictionary = ARMOURY_HOTSPOTS[hid]
		var buttons: Array[Button] = []
		for i in range((spec["rects"] as Array).size()):
			var hb := Button.new()
			hb.name = "Armoury_%s_%d" % [hid, i]
			hb.flat = true
			hb.clip_text = true
			hb.focus_mode = Control.FOCUS_ALL if i == 0 else Control.FOCUS_NONE
			hb.mouse_filter = Control.MOUSE_FILTER_STOP
			hb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			hb.set_meta("armoury_hotspot", hid)
			hb.set_meta("native_rect", spec["rects"][i])
			for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
				var box := StyleBoxFlat.new()
				box.bg_color = Color(0, 0, 0, 0)
				box.set_content_margin_all(0)
				if state in ["hover", "pressed", "hover_pressed", "focus"]:
					box.bg_color = Color(1.0, 0.85, 0.45, 0.12)
					box.border_color = Color(1.0, 0.86, 0.48, 0.85)
					box.set_border_width_all(2)
				hb.add_theme_stylebox_override(state, box)
			hb.pressed.connect(activate_armoury_hotspot.bind(hid))
			_armoury_scene.add_child(hb)
			buttons.append(hb)
		_armoury_hotspots[hid] = buttons

	# Captions are separate from hit areas so text never changes the fitted regions.
	for id in ARMOURY_HOTSPOTS.keys():
		var hid := str(id)
		var caption := _make_label("", 17, SceneHotspotView.PLAQUE_TEXT)
		caption.name = "ArmouryCaption_%s" % hid
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.clip_text = true
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var plaque := StyleBoxFlat.new()
		plaque.bg_color = SceneHotspotView.PLAQUE_BG
		plaque.border_color = SceneHotspotView.PLAQUE_BORDER
		plaque.set_border_width_all(1)
		plaque.set_corner_radius_all(3)
		plaque.content_margin_left = 6
		plaque.content_margin_right = 6
		plaque.content_margin_top = 2
		plaque.content_margin_bottom = 2
		caption.add_theme_stylebox_override("normal", plaque)
		_armoury_scene.add_child(caption)
		_armoury_labels[hid] = caption

	# Scene controls sit in the open ceiling and floor areas of the artwork.
	_armoury_hud = Control.new()
	_armoury_hud.name = "ArmourySceneControls"
	_armoury_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_armoury_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_armoury_hud.clip_contents = true
	root.add_child(_armoury_hud)

	_armoury_all_button = _make_styled_button("All Equipment", Vector2(190, 96), 18)
	_armoury_all_button.name = "ArmouryAllEquipment"
	Terminology.set_bilingual(_armoury_all_button, "Omnia Arma", "All Equipment")
	_armoury_all_button.pressed.connect(func() -> void:
		_armoury_focus = ""
		_refresh_gear()
		_show_armoury_panel())
	_armoury_hud.add_child(_armoury_all_button)

	_armoury_scene_close_slot = Control.new()
	_armoury_scene_close_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_armoury_scene_close_slot.custom_minimum_size = Vector2(210, 96)
	_armoury_hud.add_child(_armoury_scene_close_slot)

	_armoury_scene_title = _make_label("", 17, Color(1.0, 0.93, 0.72))
	_armoury_scene_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_armoury_scene_title.clip_text = true
	_armoury_scene_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var title_box := StyleBoxFlat.new()
	title_box.bg_color = Color(0.05, 0.03, 0.02, 0.88)
	title_box.set_corner_radius_all(3)
	title_box.content_margin_left = 8
	title_box.content_margin_right = 8
	_armoury_scene_title.add_theme_stylebox_override("normal", title_box)
	_armoury_hud.add_child(_armoury_scene_title)

	_armoury_dim = ColorRect.new()
	_armoury_dim.color = Color(0.04, 0.025, 0.015, 0.88)
	_armoury_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_armoury_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_armoury_dim)

	var margin := MarginContainer.new()
	margin.name = "ArmouryEquipmentPanel"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.clip_contents = true
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	root.add_child(margin)
	_armoury_panel = margin
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	margin.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)
	_gear_title = _make_label("EQUIPMENT", 22, Color(0.96, 0.82, 0.42))
	_gear_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_gear_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gear_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_gear_title)
	_gear_money = _make_label("", 20, Color(0.96, 0.90, 0.70))
	top.add_child(_gear_money)

	_armoury_back_scene = _make_styled_button("Back to Armoury", Vector2(210, 96), 18)
	_armoury_back_scene.name = "BackToArmouryScene"
	Terminology.set_bilingual(_armoury_back_scene, "Redi ad Armamentarium", "Back to Armoury")
	_armoury_back_scene.pressed.connect(show_armoury_scene)
	top.add_child(_armoury_back_scene)

	_armoury_panel_close_slot = Control.new()
	_armoury_panel_close_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_armoury_panel_close_slot.custom_minimum_size = Vector2(210, 96)
	top.add_child(_armoury_panel_close_slot)

	_gear_close = _make_styled_button("Back to Ludus", Vector2(210, 96), 18)
	_gear_close.pressed.connect(func() -> void: close_gear())

	# Job 64: all five gear slots remain in this single Armoury panel.
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 8)
	col.add_child(slots)
	for slot in GearItems.SLOTS:
		var b := _make_styled_button(slot, Vector2(150, 96), 16)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.clip_text = true
		b.pressed.connect(func() -> void:
			select_gear_slot(slot)
			_show_armoury_panel())
		_gear_slot_buttons[slot] = b
		slots.add_child(b)

	_gear_scroll = ScrollContainer.new()
	_gear_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gear_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_gear_scroll.clip_contents = true
	col.add_child(_gear_scroll)
	_gear_list = VBoxContainer.new()
	_gear_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear_list.add_theme_constant_override("separation", 6)
	_gear_scroll.add_child(_gear_list)
	_gear_touch = TouchScroll.attach(_gear_scroll)

	# Job 64: Single canonical home for Repair Gear & Kit Tier Upgrade (inside Equipment Hub / Armoury).
	var gear_maint := HBoxContainer.new()
	gear_maint.add_theme_constant_override("separation", 10)
	col.add_child(gear_maint)
	for id in ["repair", "upgrade"]:
		var btn := _make_styled_button(id, Vector2(220, 96), 16,
			Color(0.20, 0.14, 0.09, 0.96), Color(0.84, 0.66, 0.30, 1.0))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var act_id := str(id)
		btn.pressed.connect(func() -> void:
			action_requested.emit(act_id)
			_refresh_gear())
		_action_buttons[act_id] = btn
		gear_maint.add_child(btn)

	_gear_totals = _make_left_label("", 15, Color(0.95, 0.88, 0.68))
	_gear_totals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_gear_totals)

	_move_armoury_close(_armoury_scene_close_slot)
	_armoury_dim.visible = false
	_armoury_panel.visible = false
	root.resized.connect(_layout_armoury_hotspots)
	_gear_bg_rect.resized.connect(_layout_armoury_hotspots)
	root.visible = false
	return root


func get_armoury_background() -> TextureRect:
	return _gear_bg_rect


func get_armoury_hotspots(id: String) -> Array:
	return _armoury_hotspots.get(id, [])


func is_armoury_panel_visible() -> bool:
	return _armoury_panel != null and _armoury_panel.visible


## Actual displayed image rectangle, in the Armoury view's local coordinates.
func get_armoury_image_rect() -> Rect2:
	if _gear_bg_rect == null:
		return Rect2()
	var canvas := _gear_bg_rect.size
	if canvas.x <= 0.0 or canvas.y <= 0.0:
		canvas = Vector2(1280, 720)
	var ts := ARMOURY_ART_SIZE
	if _gear_bg_rect.texture != null:
		ts = _gear_bg_rect.texture.get_size()
	var factor := minf(canvas.x / ts.x, canvas.y / ts.y)
	if _gear_bg_rect.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED:
		factor = maxf(canvas.x / ts.x, canvas.y / ts.y)
	var drawn := ts * factor
	return Rect2(_gear_bg_rect.position + (canvas - drawn) * 0.5, drawn)


func _armoury_map_rect(native: Rect2) -> Rect2:
	var img := get_armoury_image_rect()
	return Rect2(img.position + native.position / ARMOURY_ART_SIZE * img.size,
		native.size / ARMOURY_ART_SIZE * img.size)


func _layout_armoury_hotspots() -> void:
	if _armoury_scene == null or _gear_bg_rect == null:
		return
	var img := get_armoury_image_rect()
	for id in _armoury_hotspots.keys():
		for hb in _armoury_hotspots[id]:
			var b := hb as Button
			var r := _armoury_map_rect(b.get_meta("native_rect") as Rect2)
			b.position = r.position
			b.size = r.size

	# Caption centres chosen after the artwork, in native image pixels.
	var centres := {
		"helmets": Vector2(284, 99),
		"armour": Vector2(385, 227),
		"shields": Vector2(43, 158),
		"weapons": Vector2(355, 54),
		"maintenance_bench": Vector2(269, 207),
		"exit": Vector2(151, 104),
	}
	var scale_f := img.size.x / 1280.0
	for id in _armoury_labels.keys():
		var caption: Label = _armoury_labels[id]
		var c: Vector2 = centres[id]
		var width := 190.0
		match str(id):
			"weapons":
				width = 196.0
			"armour":
				width = 244.0
			"shields":
				width = 204.0
			"exit":
				width = 120.0
		var font_size := maxi(10, int(round(17.0 * scale_f)))
		caption.add_theme_font_size_override("font_size", font_size)
		var cs := Vector2(width, 54.0) * scale_f
		var centre := img.position + c / ARMOURY_ART_SIZE * img.size
		var pos := centre - cs * 0.5
		pos.x = clampf(pos.x, img.position.x, maxf(img.position.x, img.end.x - cs.x))
		pos.y = clampf(pos.y, img.position.y, maxf(img.position.y, img.end.y - cs.y))
		caption.position = pos
		caption.size = cs

	if _armoury_hud != null:
		var view := _armoury_hud.size
		if view.x <= 0.0 or view.y <= 0.0:
			view = _gear_bg_rect.size
		if view.x <= 0.0 or view.y <= 0.0:
			view = Vector2(1280, 720)
		# Upper middle: mostly open ceiling between the doorway and central helmets.
		var total_w := 190.0 + 10.0 + 210.0
		var left := img.position.x + img.size.x * (223.0 / 480.0) - total_w * 0.5
		left = clampf(left, 8.0, maxf(8.0, view.x - total_w - 8.0))
		var top_y := clampf(img.position.y + 4.0, 4.0, maxf(4.0, view.y - 100.0))
		_armoury_all_button.position = Vector2(left, top_y)
		_armoury_all_button.size = Vector2(190, 96)
		_armoury_scene_close_slot.position = Vector2(left + 200.0, top_y)
		_armoury_scene_close_slot.size = Vector2(210, 96)
		# Lower middle: open foreground floor.
		var title_r := _armoury_map_rect(Rect2(94, 253, 240, 16))
		_armoury_scene_title.position = title_r.position
		_armoury_scene_title.size = title_r.size


func _move_armoury_close(slot: Control) -> void:
	if _gear_close == null or slot == null:
		return
	if _gear_close.get_parent() != slot:
		if _gear_close.get_parent() != null:
			_gear_close.get_parent().remove_child(_gear_close)
		slot.add_child(_gear_close)
	_gear_close.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func show_armoury_scene() -> void:
	if _armoury_panel == null:
		return
	var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focused != null and _armoury_panel.is_ancestor_of(focused):
		focused.release_focus()
	_armoury_panel.visible = false
	_armoury_dim.visible = false
	_armoury_scene.visible = true
	_armoury_hud.visible = true
	_move_armoury_close(_armoury_scene_close_slot)
	_layout_armoury_hotspots()


func _show_armoury_panel() -> void:
	if _armoury_panel == null:
		return
	var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focused != null and _gear_view != null and _gear_view.is_ancestor_of(focused):
		focused.release_focus()
	_armoury_scene.visible = false
	_armoury_hud.visible = false
	_armoury_dim.visible = true
	_armoury_panel.visible = true
	_move_armoury_close(_armoury_panel_close_slot)
	_layout_armoury_hotspots()


func activate_armoury_hotspot(id: String) -> void:
	if not ARMOURY_HOTSPOTS.has(id):
		return
	if id == "exit":
		close_gear()
		return
	if _gear_career == null:
		return
	var spec: Dictionary = ARMOURY_HOTSPOTS[id]
	var slots: Array = spec["slots"]
	for slot in slots:
		if GearItems.slot_available(_gear_career.player_kind, str(slot)):
			_gear_slot = str(slot)
			break
	_armoury_focus = id
	_refresh_gear()
	_gear_scroll.scroll_vertical = 0
	_show_armoury_panel()
	# Maintenance only focuses the existing repair/upgrade controls; it never
	# spends money or an action until the player presses one of those controls.
	var target: Button = null
	if id == "maintenance_bench":
		for action in ["repair", "upgrade"]:
			var b: Button = _action_buttons.get(action)
			if b != null and not b.disabled:
				target = b
				break
	elif not slots.is_empty() and GearItems.slot_available(_gear_career.player_kind, str(slots[0])):
		target = _gear_slot_buttons.get(_gear_slot)
	if target == null:
		target = _armoury_back_scene
	if target.is_inside_tree():
		target.grab_focus()
	Terminology.apply_tree(_gear_view)


func _refresh_armoury_scene() -> void:
	var career := _gear_career
	if career == null or _armoury_scene == null:
		return
	var kind := career.player_kind
	var latin := Terminology.use_latin()
	for id in ARMOURY_HOTSPOTS.keys():
		var hid := str(id)
		var spec: Dictionary = ARMOURY_HOTSPOTS[hid]
		var en := str(spec["en"])
		var la := str(spec["la"])
		var value := ""
		match hid:
			"helmets":
				value = GearItems.item_name(kind, career.equipped_item("helmet")) if GearItems.slot_available(kind, "helmet") else "N/A"
			"armour":
				value = GearItems.item_name(kind, career.equipped_item("armour"))
			"shields":
				value = GearItems.item_name(kind, career.equipped_item("shield"))
				if kind == Fighter.GladiatorClass.RETIARIUS:
					en = "Nets"
					la = "Retia"
			"weapons":
				value = GearItems.item_name(kind, career.equipped_item("weapon"))
			"maintenance_bench":
				value = "%d%%" % int(round(career.gear_condition))
			"exit":
				value = ""
		var en_text := en if value == "" else "%s\n%s" % [en, Terminology.to_english(value)]
		var la_text := la if value == "" else "%s\n%s" % [la, value]
		var caption: Label = _armoury_labels[hid]
		Terminology.set_bilingual(caption, la_text, en_text)
		var selected := _armoury_focus == hid
		var plaque := caption.get_theme_stylebox("normal") as StyleBoxFlat
		if plaque != null:
			plaque.border_color = Color(1.0, 0.92, 0.45) if selected else SceneHotspotView.PLAQUE_BORDER
			plaque.set_border_width_all(3 if selected else 1)
		for hb in _armoury_hotspots[hid]:
			(hb as Button).tooltip_text = la_text if latin else en_text

	var title_en := "Armoury · %s · %d Coins" % [career.active_fighter_display_name(), career.denarii]
	var title_la := "Armamentarium · %s · %d Denarii" % [career.active_fighter_display_name(), career.denarii]
	Terminology.set_bilingual(_armoury_scene_title, title_la, title_en)

	if _armoury_focus == "maintenance_bench":
		Terminology.set_bilingual(_gear_title, "REFECTIO · %s" % career.active_fighter_display_name(),
			"MAINTENANCE · %s" % career.active_fighter_display_name())
	elif _armoury_focus == "helmets" and not GearItems.slot_available(kind, "helmet"):
		Terminology.set_bilingual(_gear_title, "RETIARIUS · Sine galea",
			"RETIARIUS · Fights without a helmet")
	else:
		var heading := "EQUIPMENT · %s" % career.active_fighter_display_name()
		Terminology.set_bilingual(_gear_title, heading, Terminology.to_english(heading))

	for action in ["repair", "upgrade"]:
		if _action_buttons.has(action):
			var mb: Button = _action_buttons[action]
			mb.modulate = Color(1.0, 0.88, 0.42) if _armoury_focus == "maintenance_bench" else Color.WHITE
	_layout_armoury_hotspots()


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


# ---------------------------------------------------------------------------
# Sprint 5 (Job 33): Curia / munus card overlay for Editor, Senator, Emperor.
# Built on first open so other roles keep their node tree unchanged.
# ---------------------------------------------------------------------------

signal politics_play_requested
signal politics_changed

var _politics_button: Button
var _promote_button: Button
var _politics_overlay: Control
var _politics_career: CareerState = null
var _pol_title: Label
var _pol_opinion_label: Label
var _pol_opinion_bar: ProgressBar
var _pol_decree_label: Label
var _pol_tiers_label: Label
var _pol_card_buttons: Array[Button] = []
var _pol_card_status: Label
var _pol_budget_label: Label
var _pol_missilia_button: Button
var _pol_emperor_button: Button
var _pol_prepare_button: Button
var _pol_play_button: Button
var _pol_watch_button: Button
var _pol_promote_button: Button
var _pol_close_button: Button
var _pol_log_label: Label


func _build_politics_overlay() -> Control:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.01, 0.80)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var card := _make_card(14)
	card.custom_minimum_size = Vector2(1180, 660)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)

	_pol_title = _make_label("CURIA - MUNUS", 30, Color(0.98, 0.84, 0.42))
	col.add_child(_pol_title)

	var op_row := HBoxContainer.new()
	op_row.alignment = BoxContainer.ALIGNMENT_CENTER
	op_row.add_theme_constant_override("separation", 12)
	col.add_child(op_row)
	_pol_opinion_label = _make_label("Public Opinion 50 / 100", 20, Color(0.96, 0.78, 0.40))
	op_row.add_child(_pol_opinion_label)
	_pol_opinion_bar = ProgressBar.new()
	_pol_opinion_bar.min_value = 0
	_pol_opinion_bar.max_value = 100
	_pol_opinion_bar.show_percentage = false
	_pol_opinion_bar.custom_minimum_size = Vector2(320, 22)
	_pol_opinion_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	op_row.add_child(_pol_opinion_bar)

	_pol_decree_label = _make_label("", 16, Color(0.95, 0.88, 0.70))
	_pol_decree_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_pol_decree_label)

	_pol_tiers_label = _make_left_label("", 14, Color(0.88, 0.90, 0.94))
	_pol_tiers_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_pol_tiers_label)

	col.add_child(_make_label("MUNUS CARD - tap a fighter to change its price tier (3 pairs)", 17, Color(0.95, 0.72, 0.48)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	for i in 6:
		var b := _make_styled_button("", Vector2(540, 50), 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		b.pressed.connect(func() -> void: _on_card_slot(idx))
		_pol_card_buttons.append(b)
		grid.add_child(b)

	_pol_card_status = _make_label("", 17, Color(0.80, 0.95, 0.72))
	_pol_card_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_pol_card_status)

	_pol_budget_label = _make_label("", 13, Color(0.82, 0.80, 0.72))
	_pol_budget_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_pol_budget_label)

	var act := HBoxContainer.new()
	act.alignment = BoxContainer.ALIGNMENT_CENTER
	act.add_theme_constant_override("separation", 10)
	col.add_child(act)
	_pol_missilia_button = _make_styled_button("Throw Missilia", Vector2(270, 56), 17)
	_pol_missilia_button.pressed.connect(_on_missilia)
	act.add_child(_pol_missilia_button)
	_pol_emperor_button = _make_styled_button("Step Into the Sand", Vector2(270, 56), 17)
	_pol_emperor_button.pressed.connect(_on_emperor_toggle)
	act.add_child(_pol_emperor_button)
	_pol_prepare_button = _make_styled_button("Hire Card", Vector2(270, 56), 17)
	_pol_prepare_button.pressed.connect(_on_prepare)
	act.add_child(_pol_prepare_button)
	_pol_promote_button = _make_styled_button("Promotion", Vector2(270, 56), 17)
	_pol_promote_button.pressed.connect(_on_politics_promote)
	act.add_child(_pol_promote_button)

	var run := HBoxContainer.new()
	run.alignment = BoxContainer.ALIGNMENT_CENTER
	run.add_theme_constant_override("separation", 10)
	col.add_child(run)
	_pol_play_button = _make_styled_button("Play Headline Bout", Vector2(330, 58), 19,
		Color(0.55, 0.16, 0.10, 0.96), Color(0.96, 0.78, 0.36, 1.0))
	_pol_play_button.pressed.connect(_on_play_headline)
	run.add_child(_pol_play_button)
	_pol_watch_button = _make_styled_button("Watch Headline Bout", Vector2(330, 58), 19)
	_pol_watch_button.pressed.connect(_on_watch_headline)
	run.add_child(_pol_watch_button)
	_pol_close_button = _make_styled_button("Back to Ludus", Vector2(260, 58), 19)
	_pol_close_button.pressed.connect(close_politics)
	run.add_child(_pol_close_button)

	_pol_log_label = _make_label("", 15, Color(0.95, 0.88, 0.68))
	_pol_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_pol_log_label)
	return overlay


func _ensure_politics_overlay() -> void:
	if _politics_overlay == null:
		_politics_overlay = _build_politics_overlay()
		add_child(_politics_overlay)
		_politics_overlay.visible = false


func open_politics(career: CareerState) -> void:
	if career == null or not career.is_political_role():
		return
	_ensure_politics_overlay()
	_politics_career = career
	if career.last_card_tiers.is_empty():
		career.last_card_tiers = PoliticsDecree.DEFAULT_CARD.duplicate()
	_refresh_politics()
	_politics_overlay.visible = true


	Terminology.apply_tree(self)  # Job 45

func close_politics() -> void:
	if _politics_overlay != null:
		_politics_overlay.visible = false


func is_politics_visible() -> bool:
	return _politics_overlay != null and _politics_overlay.visible


func get_politics_button() -> Button:
	return _politics_button


func get_promote_button() -> Button:
	return _promote_button


func get_politics_card_button(index: int) -> Button:
	_ensure_politics_overlay()
	if index >= 0 and index < _pol_card_buttons.size():
		return _pol_card_buttons[index]
	return null


func get_politics_control(id: String) -> Button:
	_ensure_politics_overlay()
	match id:
		"missilia":
			return _pol_missilia_button
		"emperor":
			return _pol_emperor_button
		"prepare":
			return _pol_prepare_button
		"play":
			return _pol_play_button
		"watch":
			return _pol_watch_button
		"promote":
			return _pol_promote_button
		"close":
			return _pol_close_button
	return null


func get_politics_texts() -> Dictionary:
	_ensure_politics_overlay()
	return {
		"title": _latin_text(_pol_title),
		"opinion": _latin_text(_pol_opinion_label),
		"decree": _latin_text(_pol_decree_label),
		"tiers": _latin_text(_pol_tiers_label),
		"card": _latin_text(_pol_card_status),
		"budget": _latin_text(_pol_budget_label),
		"log": _latin_text(_pol_log_label),
	}


func politics_overlay_rect() -> Rect2:
	_ensure_politics_overlay()
	var card := _politics_overlay.get_child(1).get_child(0) as Control
	return card.get_global_rect()


func _refresh_politics() -> void:
	var c := _politics_career
	if c == null or _politics_overlay == null:
		return
	_pol_title.text = "CURIA - %s - %s" % [c.role_name().to_upper(), c.current_date_label()]
	_pol_opinion_label.text = "Public Opinion %d / 100" % c.public_opinion
	_pol_opinion_bar.value = c.public_opinion
	_pol_decree_label.text = "AD 177 price decree (Marcus Aurelius, Senatus Consultum): at least half of any munus card must be cheap gregarii.\n%s" % c.decree_status_label()
	var lines: Array[String] = []
	for t in PoliticsDecree.TIER_COUNT:
		lines.append("%s: %s, rental %dd" % [PoliticsDecree.tier_name(t), PoliticsDecree.tier_sestertii_text(t), PoliticsDecree.tier_price_denarii(t)])
	_pol_tiers_label.text = "Price tiers (historical sestertii ceiling from Fik Meijer; denarii rental ASSUMED): " + "  |  ".join(lines)
	for i in _pol_card_buttons.size():
		if i < c.last_card_tiers.size():
			var t := int(c.last_card_tiers[i])
			var card_names: Array = c.munus_card_fighter_names()
			var card_name := str(card_names[i]) if i < card_names.size() else c.player_name
			_pol_card_buttons[i].text = "Pair %d%s: %s — %s (%dd)" % [i / 2 + 1, "A" if i % 2 == 0 else "B", card_name, PoliticsDecree.tier_name(t), PoliticsDecree.tier_price_denarii(t)]
			_pol_card_buttons[i].tooltip_text = PoliticsDecree.tier_tooltip(t)
			_pol_card_buttons[i].visible = true
		else:
			_pol_card_buttons[i].visible = false
	var v := PoliticsDecree.validate_munus_card(c.last_card_tiers)
	var paid := "  |  Card hired" if c.munus_card_ready else ""
	_pol_card_status.text = "%s  |  Gregarii %d / %d  |  Rental cost %d denarii  |  Treasury %d denarii%s" % [
		str(v["reason"]), int(v["gregarii_count"]), int(v["total"]), int(v["cost_denarii"]), c.denarii, paid]
	_pol_card_status.add_theme_color_override("font_color", Color(0.72, 0.95, 0.66) if bool(v["ok"]) else Color(0.98, 0.52, 0.42))
	var budgets: Array[String] = []
	for b in PoliticsDecree.MUNUS_BUDGETS:
		budgets.append(PoliticsDecree.budget_text(b))
	_pol_budget_label.text = "Munus budget categories: " + "  |  ".join(budgets)
	_pol_missilia_button.text = "Missilia thrown\nfor this bout" if c.missilia_pending else "Throw Missilia\n(%dd, opinion +%d)" % [CareerState.MISSILIA_COST, CareerState.MISSILIA_OPINION]
	_pol_missilia_button.disabled = not c.can_throw_missilia()
	_pol_emperor_button.visible = c.role == CareerState.Role.EMPEROR
	_pol_emperor_button.text = "Emperor in the sand: YES" if c.emperor_steps_in else "Emperor: Step Into the Sand"
	var can_promote := c.can_promote_to_senator() or c.can_promote_to_emperor()
	_pol_promote_button.visible = c.role == CareerState.Role.EDITOR or c.role == CareerState.Role.SENATOR
	_pol_promote_button.disabled = not can_promote
	_pol_promote_button.text = ("Become Senator" if c.role == CareerState.Role.EDITOR else "Become Emperor") + ("" if can_promote else " (Locked)")
	_pol_promote_button.tooltip_text = c.promotion_hint()
	_pol_prepare_button.disabled = not bool(v["ok"]) or c.munus_card_ready
	_pol_prepare_button.text = "Card Hired" if c.munus_card_ready else "Hire Card (%dd)" % int(v["cost_denarii"])
	var ready := c.munus_card_ready and c.can_enter_arena()
	_pol_play_button.disabled = not ready
	_pol_watch_button.disabled = not ready
	_pol_log_label.text = c.last_log


func _on_card_slot(index: int) -> void:
	if _politics_career == null:
		return
	_politics_career.cycle_card_slot(index)
	_refresh_politics()
	politics_changed.emit()


func _on_missilia() -> void:
	if _politics_career == null:
		return
	_politics_career.throw_missilia()
	_refresh_politics()
	_refresh_status_bar(_politics_career)
	politics_changed.emit()


func _on_emperor_toggle() -> void:
	if _politics_career == null:
		return
	_politics_career.set_emperor_steps_in(not _politics_career.emperor_steps_in)
	_refresh_politics()
	politics_changed.emit()


func _on_prepare() -> void:
	if _politics_career == null:
		return
	_politics_career.prepare_munus()
	_refresh_politics()
	_refresh_status_bar(_politics_career)
	politics_changed.emit()


func _on_politics_promote() -> void:
	var c := _politics_career
	if c == null:
		return
	if c.role == CareerState.Role.EDITOR:
		c.promote_to_senator()
	elif c.role == CareerState.Role.SENATOR:
		c.promote_to_emperor()
	_refresh_politics()
	refresh(c)
	politics_changed.emit()


func _on_play_headline() -> void:
	if _politics_career == null or not _politics_career.can_enter_arena():
		return
	close_politics()
	politics_play_requested.emit()


func _on_watch_headline() -> void:
	if _politics_career == null:
		return
	_politics_career.watch_headline_bout()
	_refresh_politics()
	_refresh_status_bar(_politics_career)
	politics_changed.emit()


func _on_ludus_promote() -> void:
	var c := _politics_career if _politics_career != null else _cena_career
	if c == null:
		return
	if c.role == CareerState.Role.LANISTA:
		c.promote_to_editor()
	elif c.role == CareerState.Role.EDITOR:
		c.promote_to_senator()
	elif c.role == CareerState.Role.SENATOR:
		c.promote_to_emperor()
	refresh(c)
	politics_changed.emit()


func _refresh_politics_buttons(career: CareerState) -> void:
	if _politics_button == null:
		return
	_politics_button.visible = career.is_political_role()
	var show_promote := false
	var label := "Promote"
	if career.role == CareerState.Role.LANISTA and career.lanista_milestone_reached:
		show_promote = true
		label = "Become Editor" if career.can_promote_to_editor() else "Editor (Locked)"
		_promote_button.disabled = not career.can_promote_to_editor()
	elif career.role == CareerState.Role.EDITOR:
		show_promote = true
		label = "Become Senator" if career.can_promote_to_senator() else "Senator (Locked)"
		_promote_button.disabled = not career.can_promote_to_senator()
	elif career.role == CareerState.Role.SENATOR:
		show_promote = true
		label = "Become Emperor" if career.can_promote_to_emperor() else "Emperor (Locked)"
		_promote_button.disabled = not career.can_promote_to_emperor()
	_promote_button.visible = show_promote
	_promote_button.text = label
	_promote_button.tooltip_text = career.promotion_hint()
	if is_politics_visible():
		_refresh_politics()


# ---------------------------------------------------------------------------
# Sprint 6 (Job 35): Lazy Economic Ledger & Sponsio (Arena Betting) overlay
# ---------------------------------------------------------------------------

var _ledger_button: Button
var _ledger_overlay: Control
var _ledger_career: CareerState = null
var _led_title: Label
var _led_summary: Label
var _led_matrix_label: Label
var _led_history_label: Label
var _led_wager_status: Label
var _led_bet10_win: Button
var _led_bet25_win: Button
var _led_bet10_opp: Button
var _led_cancel_wager: Button
var _led_close_button: Button


func _build_ledger_overlay() -> Control:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.01, 0.88)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := _make_card(14)
	card.custom_minimum_size = Vector2(1180, 640)
	center.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)

	_led_title = _make_label("ECONOMIC LEDGER", 22, Color(0.98, 0.84, 0.42))
	col.add_child(_led_title)

	_led_summary = _make_label("", 15, Color(0.95, 0.90, 0.78))
	_led_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_led_summary)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(cols)

	var left_card := _make_card(10)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_stretch_ratio = 1.15
	cols.add_child(left_card)
	var left_box := VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 4)
	left_card.add_child(left_box)
	left_box.add_child(_make_left_label("WHO BEARS EACH COST (MEIJER / GAIUS)", 15, Color(0.95, 0.78, 0.40)))
	_led_matrix_label = _make_left_label("", 13, Color(0.93, 0.88, 0.76))
	_led_matrix_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_box.add_child(_led_matrix_label)

	var right_card := _make_card(10)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_stretch_ratio = 0.85
	cols.add_child(right_card)
	var right_box := VBoxContainer.new()
	right_box.add_theme_constant_override("separation", 4)
	right_card.add_child(right_box)
	right_box.add_child(_make_left_label("RECENT MONEY FLOW (LAST 10)", 15, Color(0.95, 0.78, 0.40)))
	_led_history_label = _make_left_label("", 13, Color(0.90, 0.86, 0.75))
	_led_history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_box.add_child(_led_history_label)

	var wager_card := _make_card(10)
	col.add_child(wager_card)
	var wager_box := VBoxContainer.new()
	wager_box.add_theme_constant_override("separation", 6)
	wager_card.add_child(wager_box)
	wager_box.add_child(_make_left_label("SPONSIO — OPTIONAL PRE-BOUT ARENA BETTING (ASSUMED)", 15, Color(0.95, 0.78, 0.40)))
	_led_wager_status = _make_left_label("", 14, Color(0.94, 0.89, 0.76))
	_led_wager_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wager_box.add_child(_led_wager_status)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10)
	wager_box.add_child(btn_row)

	_led_bet10_win = _make_styled_button("Bet 10d (Win)", Vector2(185, 50), 16)
	_led_bet10_win.pressed.connect(func() -> void: _on_ledger_bet(10, "win"))
	btn_row.add_child(_led_bet10_win)

	_led_bet25_win = _make_styled_button("Bet 25d (Win)", Vector2(185, 50), 16)
	_led_bet25_win.pressed.connect(func() -> void: _on_ledger_bet(25, "win"))
	btn_row.add_child(_led_bet25_win)

	_led_bet10_opp = _make_styled_button("Bet 10d (Opponent)", Vector2(210, 50), 16)
	_led_bet10_opp.pressed.connect(func() -> void: _on_ledger_bet(10, "opponent"))
	btn_row.add_child(_led_bet10_opp)

	_led_cancel_wager = _make_styled_button("Cancel Wager", Vector2(170, 50), 16)
	_led_cancel_wager.pressed.connect(_on_ledger_cancel_wager)
	btn_row.add_child(_led_cancel_wager)

	_led_close_button = _make_styled_button("Skip / Back", Vector2(180, 50), 16)
	_led_close_button.pressed.connect(close_ledger)
	btn_row.add_child(_led_close_button)

	return overlay


func _ensure_ledger_overlay() -> void:
	if _ledger_overlay == null:
		_ledger_overlay = _build_ledger_overlay()
		add_child(_ledger_overlay)
		_ledger_overlay.visible = false


func open_ledger(career: CareerState) -> void:
	if career == null:
		return
	if _slave_blocks(career) or _slave_blocks(_current_hub_career()):
		_note_slave_lanista_control()
		return
	_ensure_ledger_overlay()
	_ledger_career = career
	_refresh_ledger()
	_ledger_overlay.visible = true


	Terminology.apply_tree(self)  # Job 45

func close_ledger() -> void:
	if _ledger_overlay != null:
		_ledger_overlay.visible = false


func is_ledger_visible() -> bool:
	return _ledger_overlay != null and _ledger_overlay.visible


func get_ledger_button() -> Button:
	return _ledger_button


func get_ledger_control(id: String) -> Button:
	_ensure_ledger_overlay()
	match id:
		"bet10_win":
			return _led_bet10_win
		"bet25_win":
			return _led_bet25_win
		"bet10_opp":
			return _led_bet10_opp
		"cancel":
			return _led_cancel_wager
		"close":
			return _led_close_button
	return null


func get_ledger_texts() -> Dictionary:
	_ensure_ledger_overlay()
	return {
		"title": _latin_text(_led_title),
		"summary": _latin_text(_led_summary),
		"matrix": _latin_text(_led_matrix_label),
		"history": _latin_text(_led_history_label),
		"wager": _latin_text(_led_wager_status),
	}


func ledger_overlay_rect() -> Rect2:
	_ensure_ledger_overlay()
	var card := _ledger_overlay.get_child(1).get_child(0) as Control
	return card.get_global_rect()


func _refresh_ledger() -> void:
	var c := _ledger_career
	if c == null or _ledger_overlay == null:
		return
	_led_title.text = "ECONOMIC LEDGER - %s - %s" % [c.role_name().to_upper(), c.current_date_label()]
	var upkeep := c.quarterly_upkeep_preview()
	var sub := EconomyModel.munus_subsidy(c.role)
	var sub_txt := ("  |  " + str(sub["label"])) if int(sub["amount"]) > 0 else ""
	_led_summary.text = "Treasury: %d denarii (%d HS)  |  %s%s" % [
		c.denarii, c.denarii * EconomyModel.SESTERTII_PER_DENARIUS, str(upkeep["summary"]), sub_txt]

	var m_lines: Array[String] = []
	for row in c.cost_bearer_matrix():
		m_lines.append("• %s [%s]: %s" % [str(row["item"]), str(row["bearer"]), str(row["detail"])])
	_led_matrix_label.text = "\n".join(m_lines)

	if c.economy_ledger.is_empty():
		_led_history_label.text = "No entries yet. Fight a bout, rest a quarter, host a munus, or place a sponsio."
	else:
		var h_lines: Array[String] = []
		for i in range(c.economy_ledger.size() - 1, -1, -1):
			var e: Dictionary = c.economy_ledger[i]
			var d := int(e.get("delta", 0))
			var sign_s := "+%dd" % d if d > 0 else ("%dd" % d if d < 0 else "0d")
			h_lines.append("[%s] %s — %s" % [str(e.get("date", "")), sign_s, str(e.get("detail", ""))])
		_led_history_label.text = "\n".join(h_lines)

	var odds := c.current_wager_odds()
	if c.has_active_wager():
		var w := c.active_wager
		_led_wager_status.text = "Active Sponsio: %dd on %s at %.2fx (vs %s). Settles automatically after the bout (draw refunds stake)." % [
			int(w.get("stake", 0)), str(w.get("pick", "win")), float(w.get("multiplier", 1.5)), str(w.get("opponent", "opponent"))]
	else:
		_led_wager_status.text = "Current Odds (8%% house margin): Your Victory %.2fx  |  Opponent %.2fx. Optional — skip or bet 10d/25d." % [
			float(odds["win_mult"]), float(odds["opponent_mult"])]
	var can_bet := c.active and not c.has_active_wager()
	_led_bet10_win.disabled = not (can_bet and c.denarii >= 10)
	_led_bet25_win.disabled = not (can_bet and c.denarii >= 25)
	_led_bet10_opp.disabled = not (can_bet and c.denarii >= 10)
	_led_cancel_wager.disabled = not c.has_active_wager()


func _on_ledger_bet(amount: int, pick: String) -> void:
	if _ledger_career == null:
		return
	_ledger_career.place_wager(amount, pick)
	_refresh_ledger()
	_refresh_status_bar(_ledger_career)


func _on_ledger_cancel_wager() -> void:
	if _ledger_career == null:
		return
	_ledger_career.cancel_wager()
	_refresh_ledger()
	_refresh_status_bar(_ledger_career)


# ---------------------------------------------------------------------------
# Sprint 7 (Jobs 36 & 34): Lazy World Chronicle, Regional Munera & AI Market
# ---------------------------------------------------------------------------

var _world_button: Button
var _world_overlay: Control
var _world_career: CareerState = null
var _wld_title: Label
var _wld_munera_label: Label
var _wld_chronicle_label: Label
var _wld_rivals_label: Label
var _wld_market_note: Label
var _wld_market_rows: Array[Dictionary] = []
var _wld_close_button: Button


func _build_world_overlay() -> Control:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.01, 0.88)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := _make_card(14)
	card.custom_minimum_size = Vector2(1180, 640)
	center.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)

	_wld_title = _make_label("ROMAN WORLD", 21, Color(0.98, 0.84, 0.42))
	col.add_child(_wld_title)

	# Job 56: compact era status and Chronicle tab.
	var era_row := HBoxContainer.new()
	era_row.add_theme_constant_override("separation", 10)
	col.add_child(era_row)
	_wld_era_label = _make_left_label("", 13, Color(0.98, 0.90, 0.66))
	_wld_era_label.name = "EraStatus"
	_wld_era_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wld_era_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wld_era_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	era_row.add_child(_wld_era_label)
	_wld_era_button = _make_styled_button("Chronicle (Acta Diurna)", Vector2(230, 44), 15)
	_wld_era_button.name = "ChronicleTab"
	_wld_era_button.pressed.connect(func() -> void: set_world_chronicle_tab(not _wld_era_open))
	era_row.add_child(_wld_era_button)

	_wld_munera_label = _make_left_label("", 13, Color(0.94, 0.89, 0.76))
	_wld_munera_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_wld_munera_label)

	_wld_economy_label = _make_left_label("", 12, Color(0.86, 0.94, 0.76))
	_wld_economy_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_wld_economy_label)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(cols)
	_wld_cols = cols

	_wld_era_scroll = ScrollContainer.new()
	_wld_era_scroll.name = "EraChronicle"
	_wld_era_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wld_era_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_wld_era_scroll.custom_minimum_size = Vector2(0, 300)
	col.add_child(_wld_era_scroll)
	_wld_era_list = VBoxContainer.new()
	_wld_era_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wld_era_list.add_theme_constant_override("separation", 8)
	_wld_era_scroll.add_child(_wld_era_list)
	TouchScroll.attach(_wld_era_scroll)
	_wld_era_scroll.visible = false

	var left_card := _make_card(10)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_stretch_ratio = 1.08
	cols.add_child(left_card)
	var left_box := VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 6)
	left_card.add_child(left_box)
	left_box.add_child(_make_left_label("WORLD CHRONICLE (HISTORY & AI ECOSYSTEM)", 15, Color(0.95, 0.78, 0.40)))
	# Keep the existing local news and rival list scrollable so the directory fits 720p.
	var local_scroll := ScrollContainer.new()
	local_scroll.custom_minimum_size = Vector2(0, 150)
	local_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	local_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_box.add_child(local_scroll)
	var local_box := VBoxContainer.new()
	local_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	local_box.add_theme_constant_override("separation", 6)
	local_scroll.add_child(local_box)
	_wld_chronicle_label = _make_left_label("", 13, Color(0.92, 0.87, 0.75))
	_wld_chronicle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wld_chronicle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	local_box.add_child(_wld_chronicle_label)
	_wld_rivals_label = _make_left_label("", 12, Color(0.84, 0.78, 0.66))
	_wld_rivals_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wld_rivals_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	local_box.add_child(_wld_rivals_label)
	TouchScroll.attach(local_scroll)

	# Job 49: 45-Amphitheatre Directory Inspector (Politicians, Lanistae & Facilities, Slaves/Gladiators)
	var dir_hdr := HBoxContainer.new()
	dir_hdr.add_theme_constant_override("separation", 6)
	left_box.add_child(dir_hdr)
	_wld_amph_prev = _make_styled_button("<", Vector2(40, 32), 15)
	_wld_amph_prev.pressed.connect(cycle_world_amphitheatre.bind(-1))
	dir_hdr.add_child(_wld_amph_prev)
	_wld_amph_title = _make_left_label("AMPHITHEATRE DIRECTORY (1/45)", 14, Color(0.98, 0.84, 0.44))
	_wld_amph_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir_hdr.add_child(_wld_amph_title)
	_wld_amph_next = _make_styled_button(">", Vector2(40, 32), 15)
	_wld_amph_next.pressed.connect(cycle_world_amphitheatre.bind(1))
	dir_hdr.add_child(_wld_amph_next)

	_wld_amph_scroll = ScrollContainer.new()
	_wld_amph_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wld_amph_scroll.custom_minimum_size = Vector2(0, 155)
	left_box.add_child(_wld_amph_scroll)
	_wld_amph_touch_scroll = TouchScroll.attach(_wld_amph_scroll)
	_wld_amph_detail = _make_left_label("", 12, Color(0.92, 0.90, 0.82))
	_wld_amph_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wld_amph_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wld_amph_scroll.add_child(_wld_amph_detail)

	var right_card := _make_card(10)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_stretch_ratio = 0.92
	cols.add_child(right_card)
	var right_box := VBoxContainer.new()
	right_box.add_theme_constant_override("separation", 6)
	right_card.add_child(right_box)
	right_box.add_child(_make_left_label("LIVING AI RECRUITING MARKET (ASSUMED TIER FEES)", 15, Color(0.95, 0.78, 0.40)))
	_wld_market_note = _make_left_label("", 13, Color(0.88, 0.83, 0.70))
	_wld_market_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_box.add_child(_wld_market_note)

	_wld_market_rows.clear()
	for i in 4:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		right_box.add_child(row)
		var lbl := _make_left_label("", 13, Color(0.94, 0.90, 0.78))
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lbl)
		var btn := _make_styled_button("Recruit", Vector2(118, 42), 15)
		btn.pressed.connect(_on_world_recruit_pressed.bind(i))
		row.add_child(btn)
		_wld_market_rows.append({"row": row, "label": lbl, "button": btn, "ai_id": -1})

	# Job 67: Free Auctorati recruiting offers inside the Recruiting Market
	right_box.add_child(_make_left_label("FREE AUCTORATI VOLUNTEERS (SIGNING BONUS + WAGE)", 13, Color(0.95, 0.80, 0.44)))
	_wld_auctorati_rows.clear()
	for i in 3:
		var arow := HBoxContainer.new()
		arow.add_theme_constant_override("separation", 6)
		right_box.add_child(arow)
		var albl := _make_left_label("", 13, Color(0.88, 0.94, 0.82))
		albl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		albl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		arow.add_child(albl)
		var abtn := _make_styled_button("Sign", Vector2(118, 42), 14)
		var aidx := i
		abtn.pressed.connect(func() -> void:
			action_requested.emit("sign_auctoratus:%d" % aidx)
			if _world_career != null:
				_refresh_world())
		arow.add_child(abtn)
		_wld_auctorati_rows.append({"row": arow, "label": albl, "button": abtn})

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(footer)
	_wld_close_button = _make_styled_button("Skip / Back", Vector2(180, 48), 16)
	_wld_close_button.pressed.connect(close_world)
	footer.add_child(_wld_close_button)

	return overlay


func _ensure_world_overlay() -> void:
	if _world_overlay == null:
		_world_overlay = _build_world_overlay()
		add_child(_world_overlay)
		_world_overlay.visible = false


func open_world(career: CareerState) -> void:
	if career == null or is_summons_visible():
		return
	# Job 80: a Slave's Career is only the log of his past fights.
	if _slave_blocks(career) or _slave_blocks(_current_hub_career()):
		if _world_overlay != null:
			_world_overlay.visible = false
		_cena_career = career
		_refresh_slave_career(career)
		_show_hub_panel("slave_career")
		_check_slave_summons()
		return
	_ensure_world_overlay()
	_world_career = career
	# Job 77: a Slave may read the Chronicle, but never the World directory or market.
	_wld_era_open = _slave_blocks(career)
	_refresh_world()
	_world_overlay.visible = true


	Terminology.apply_tree(self)  # Job 45

func close_world() -> void:
	if _world_overlay != null:
		_world_overlay.visible = false


func is_world_visible() -> bool:
	return _world_overlay != null and _world_overlay.visible


func get_world_button() -> Button:
	return _world_button


func get_world_close_button() -> Button:
	_ensure_world_overlay()
	return _wld_close_button


func get_world_recruit_buttons() -> Array[Button]:
	_ensure_world_overlay()
	var out: Array[Button] = []
	for entry in _wld_market_rows:
		out.append(entry["button"] as Button)
	return out


func get_world_texts() -> Dictionary:
	_ensure_world_overlay()
	return {
		"title": _latin_text(_wld_title),
		"munera": _latin_text(_wld_munera_label),
		"chronicle": _latin_text(_wld_chronicle_label),
		"rivals": _latin_text(_wld_rivals_label),
		"market_note": _latin_text(_wld_market_note),
	}


func world_overlay_rect() -> Rect2:
	_ensure_world_overlay()
	var card := _world_overlay.get_child(1).get_child(0) as Control
	return card.get_global_rect()


func _refresh_world() -> void:
	var c := _world_career
	if c == null or _world_overlay == null:
		return
	c.ensure_world_state()
	var era_lbl := RomanUniverse.era_label_for_year(c.year)
	if bool(c.world_state.get("full_era", false)) and c.year < -133:
		era_lbl = "Middle Republic"
	var age := c.active_fighter_age()
	var am := c.active_aging_modifiers()
	if _wld_title.has_meta("terms_custom") and not bool(c.world_state.get("full_era", false)):
		_wld_title.remove_meta("terms_custom")
	_wld_title.text = "ROMAN WORLD — %s · %s · Fighter Age %d (%s)" % [
		era_lbl, c.current_date_label(), age, str(am["stage"])]
	if bool(c.world_state.get("full_era", false)):
		var date_en := "%s · %s" % [RomanUniverse.format_year(c.year, false), c.quarter_name()]
		var date_la := "%s · %s" % [RomanUniverse.format_year(c.year, true), c.quarter_name()]
		Terminology.set_bilingual(_wld_title,
			"ROMAN WORLD — %s · %s · Fighter Age %d (%s)" % [era_lbl, date_la, age, str(am["stage"])],
			"ROMAN WORLD — %s · %s · Fighter Age %d (%s)" % [era_lbl, date_en, age, str(am["stage"])])

	var munera := c.active_regional_munera()
	if munera.is_empty():
		_wld_munera_label.text = "Active Regional Munera this quarter: none scheduled in the surviving stone amphitheatres."
	else:
		var m_parts: Array[String] = []
		var shown := mini(munera.size(), 3)
		for i in shown:
			var m: Dictionary = munera[i]
			var supplier := ""
			if m.has("school_name"):
				supplier = "; fighters from %s, %s" % [str(m["school_name"]), str(m.get("lanista", ""))]
			m_parts.append("%s (%s — %s, %s%s)" % [
				str(m["arena_name"]), str(m["region"]), str(m["festival"]), str(m["organizer"]), supplier])
		_wld_munera_label.text = "Active Regional Munera (%d venues): %s" % [munera.size(), "  |  ".join(m_parts)]

	var chron := c.world_chronicle()
	var c_lines: Array[String] = []
	var start_idx := maxi(0, chron.size() - 7)
	for i in range(chron.size() - 1, start_idx - 1, -1):
		var e: Dictionary = chron[i]
		c_lines.append("[%s] %s" % [str(e.get("date", "")), str(e.get("text", ""))])
	_wld_chronicle_label.text = "
".join(c_lines)

	var r_parts: Array[String] = []
	for r in c.rival_ludi():
		r_parts.append("%s — %s (renown %d)" % [str(r["name"]), str(r.get("lanista", "")), int(r["renown"])])
	_wld_rivals_label.text = "Your Ludus: %s — %s\nRival Ludi: " % [c.school_name, c.lanista_name] + " · ".join(r_parts)

	var can_manage := c.manages_roster()
	if can_manage:
		_wld_market_note.text = "Treasury: %dd  |  Barracks: %d/%d  |  Buy slaves at the market or sign free auctorati." % [
			c.denarii, c.living_roster_count(), c.barracks_roster_capacity()]
	else:
		_wld_market_note.text = "Viewing the regional market (recruiting unlocks as Lanista, Editor, Senator, or Emperor)."

	if _wld_economy_label != null:
		var totals := RomanUniverse.world_population_totals(c.world_state)
		var econ: Dictionary = c.last_quarter_economy()
		if econ.is_empty():
			_wld_economy_label.text = "Empire Population (%d Amphitheatres): %d Politicians · %d Lanistae · %d Fighters (%d Slaves, %d Free) · %dd Held" % [
				int(totals["venues"]), int(totals["politicians"]), int(totals["ludi"]),
				int(totals["fighters"]), int(totals["slaves"]), int(totals["free_gladiators"]), int(totals["total_denarii_held"])]
		else:
			_wld_economy_label.text = "Last Quarter (%d Venues): %d Munera · %d Bouts · %dd Circulated (Pol->Lan %dd, Fighters %dd, Upgrades %dd) · %d Upgrades" % [
				int(totals["venues"]), int(econ.get("munera_held", 0)), int(econ.get("bouts_fought", 0)),
				int(econ.get("total_denarii_circulated", 0)), int(econ.get("denarii_politician_to_lanista", 0)),
				int(econ.get("denarii_to_fighters", 0)), int(econ.get("denarii_facility_upgrades", 0)),
				int(econ.get("facility_upgrades", 0))]
	_refresh_world_amphitheatre()
	_refresh_era_world()

	var market := c.market_gladiators()
	for i in _wld_market_rows.size():
		var slot: Dictionary = _wld_market_rows[i]
		var row_ctl: Control = slot["row"]
		var lbl: Label = slot["label"]
		var btn: Button = slot["button"]
		if i < market.size():
			var af: Dictionary = market[i]
			var ai_id := int(af.get("id", -1))
			slot["ai_id"] = ai_id
			var cost := c.era_market_cost(af)
			var t_lbl := str(af.get("talent_label", RomanUniverse.talent_label(float(af.get("talent", 1.0)))))
			lbl.text = "%s (%s) · Age %d · %s · %dW-%dL · T%d · %dd\n%s" % [
				str(af["name"]), Fighter.class_name_of(int(af["kind"])),
				int(af["age"]), t_lbl, int(af["wins"]), int(af["losses"]),
				int(af["tier"]), cost, str(af.get("ludus", ""))]
			btn.text = "Hire %dd" % cost
			btn.disabled = not c.can_recruit_market_gladiator(ai_id)
			row_ctl.visible = true
		else:
			slot["ai_id"] = -1
			row_ctl.visible = false


func _on_world_recruit_pressed(row_index: int) -> void:
	if _world_career == null or row_index < 0 or row_index >= _wld_market_rows.size():
		return
	var ai_id := int(_wld_market_rows[row_index].get("ai_id", -1))
	if ai_id < 0:
		return
	var res := _world_career.recruit_market_gladiator(ai_id)
	_wld_market_note.text = str(res.get("reason", ""))
	if bool(res.get("ok", false)):
		_refresh_world()
		refresh(_world_career)
		politics_changed.emit()

# ---------------------------------------------------------------------------
# Job 56: Acta Diurna dispatches and era chronicle
# ---------------------------------------------------------------------------

var _era_dispatch: PanelContainer
var _era_dispatch_title: Label
var _era_dispatch_body: Label
var _era_dispatch_effect: Label
var _era_dispatch_next: Button
var _era_dispatch_dismiss: Button
var _era_dispatch_career: CareerState = null
var _era_dispatch_index := 0
var _era_dispatch_key := ""
var _wld_era_label: Label
var _wld_era_button: Button
var _wld_era_scroll: ScrollContainer
var _wld_era_list: VBoxContainer
var _wld_cols: HBoxContainer
var _wld_era_open := false


func _era_important(c: CareerState) -> Array:
	var out: Array = []
	if c == null:
		return out
	for e in c.world_state.get("recent_events", []):
		if e is Dictionary and bool(e.get("important", false)):
			out.append(e)
	return out


func _build_era_dispatch() -> void:
	_era_dispatch = _make_card(6)
	_era_dispatch.name = "EraDispatch"
	_era_dispatch.mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_era_dispatch.add_child(row)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	_era_dispatch_title = _make_left_label("", 16, Color(0.98, 0.84, 0.42))
	_era_dispatch_body = _make_left_label("", 14, Color(0.95, 0.91, 0.80))
	_era_dispatch_effect = _make_left_label("", 14, Color(0.78, 0.92, 0.70))
	for lbl in [_era_dispatch_title, _era_dispatch_body, _era_dispatch_effect]:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.add_child(lbl)
	var read_btn := _make_styled_button("Chronicle", Vector2(130, 60), 15)
	read_btn.name = "EraDispatchChronicle"
	read_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Terminology.set_bilingual(read_btn, "Acta Diurna", "Chronicle")
	read_btn.pressed.connect(func() -> void:
		if _era_dispatch_career != null:
			open_world(_era_dispatch_career)
			set_world_chronicle_tab(true))
	row.add_child(read_btn)
	_era_dispatch_next = _make_styled_button("Next", Vector2(96, 60), 15)
	_era_dispatch_next.name = "EraDispatchNext"
	_era_dispatch_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_era_dispatch_next.pressed.connect(func() -> void:
		var events := _era_important(_era_dispatch_career)
		if not events.is_empty():
			_era_dispatch_index = (_era_dispatch_index + 1) % events.size()
			_refresh_era_dispatch(_era_dispatch_career))
	row.add_child(_era_dispatch_next)
	_era_dispatch_dismiss = _make_styled_button("Dismiss", Vector2(110, 60), 15)
	_era_dispatch_dismiss.name = "EraDispatchDismiss"
	_era_dispatch_dismiss.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_era_dispatch_dismiss.pressed.connect(dismiss_era_dispatch)
	row.add_child(_era_dispatch_dismiss)
	_ludus_view.add_child(_era_dispatch)
	_ludus_view.move_child(_era_dispatch, mini(1, _ludus_view.get_child_count() - 1))
	_era_dispatch.visible = false


func _refresh_era_dispatch(c: CareerState) -> void:
	if c == null or _ludus_view == null:
		return
	_era_dispatch_career = c
	var events := _era_important(c)
	var key := RomanUniverse.ET.dispatch_key(c.world_state)
	var era: Dictionary = c.world_state.get("era_state", {})
	var show := not events.is_empty() and str(era.get("dismissed", "")) != key
	if not show:
		if _era_dispatch != null:
			_era_dispatch.visible = false
		return
	if _era_dispatch == null:
		_build_era_dispatch()
	if key != _era_dispatch_key:
		_era_dispatch_key = key
		_era_dispatch_index = 0
	_era_dispatch_index = clampi(_era_dispatch_index, 0, events.size() - 1)
	var e: Dictionary = events[_era_dispatch_index]
	var date := RomanUniverse.ET.date_label(int(e.get("year", c.year)), int(e.get("quarter", c.quarter)))
	var date_la := RomanUniverse.ET.date_label(int(e.get("year", c.year)), int(e.get("quarter", c.quarter)), bool(c.world_state.get("full_era", false)))
	var counter := " (%d/%d)" % [_era_dispatch_index + 1, events.size()] if events.size() > 1 else ""
	Terminology.set_bilingual(_era_dispatch_title,
		"ACTA DIURNA · %s · %s%s" % [date_la, str(e.get("title_la", "")), counter],
		"%s · %s · %s%s" % ["PUBLIC HERALD" if int(e.get("year", c.year)) < -27 else "IMPERIAL HERALD", date, str(e.get("title_en", "")), counter])
	Terminology.set_bilingual(_era_dispatch_body, str(e.get("body_la", "")), str(e.get("body_en", "")))
	Terminology.set_bilingual(_era_dispatch_effect,
		"Effect: " + str(e.get("effect_la", "")), "Effect: " + str(e.get("effect_en", "")))
	_era_dispatch_next.visible = events.size() > 1
	_era_dispatch.visible = true


func dismiss_era_dispatch() -> void:
	var c := _era_dispatch_career
	if c != null and c.world_state.get("era_state") is Dictionary:
		c.world_state["era_state"]["dismissed"] = RomanUniverse.ET.dispatch_key(c.world_state)
		if c.active:
			c.save_to_disk()
	if _era_dispatch != null:
		_era_dispatch.visible = false


func get_era_dispatch() -> PanelContainer:
	return _era_dispatch


func set_world_chronicle_tab(open: bool) -> void:
	if _slave_blocks(_current_hub_career()):
		return
	_ensure_world_overlay()
	# Job 77: Slaves stay on the read-only Chronicle.
	if _slave_blocks(_world_career):
		open = true
	_wld_era_open = open
	_refresh_era_world()
	Terminology.apply_tree(self)


func _refresh_era_world() -> void:
	var c := _world_career
	if c == null or _wld_era_label == null:
		return
	var la := RomanUniverse.ET.status_line(c.world_state, c.year, c.quarter, true)
	if not bool(c.world_state.get("full_era", false)):
		# Preserve the existing date presentation of default AD 80 careers.
		la = la.replace(RomanUniverse.format_year(c.year, true), RomanUniverse.format_year(c.year, false))
	var en_status := RomanUniverse.ET.english(la)
	en_status = en_status.replace(RomanUniverse.format_year(c.year, true), RomanUniverse.format_year(c.year, false))
	Terminology.set_bilingual(_wld_era_label, la, en_status)
	_wld_cols.visible = not _wld_era_open
	_wld_era_scroll.visible = _wld_era_open
	for i in _wld_auctorati_rows.size():
		var aslot: Dictionary = _wld_auctorati_rows[i]
		var arow_c: Control = aslot["row"]
		var albl_c: Label = aslot["label"]
		var abtn_c: Button = aslot["button"]
		if i < c.lanista_auctorati_offers.size():
			var ao: Dictionary = c.lanista_auctorati_offers[i]
			var sc_tag := " [Scaeva]" if bool(ao.get("is_left_handed", false)) else ""
			albl_c.text = "%s (%s, Age %d, %dcm/%.0fkg%s) · %dd bonus + %dd/Q" % [
				str(ao["name"]), Fighter.class_name_of(int(ao["kind"])), int(ao["age"]),
				int(ao["height_cm"]), float(ao["weight_kg"]), sc_tag,
				int(ao["signing_bonus"]), int(ao["quarterly_wage"])]
			abtn_c.text = "Sign %dd" % int(ao["signing_bonus"])
			abtn_c.disabled = not bool(c.can_sign_auctoratus_recruit(i)["ok"])
			arow_c.visible = true
		else:
			arow_c.visible = false

	if _wld_era_button != null:
		_wld_era_button.visible = not _slave_blocks(c)
	if _wld_era_open:
		Terminology.set_bilingual(_wld_era_button, "Back to Directory", "Back to Directory")
	else:
		Terminology.set_bilingual(_wld_era_button, "Chronicle (Acta Diurna)", "Chronicle (Daily News)")
	if not _wld_era_open:
		return
	for ch in _wld_era_list.get_children():
		_wld_era_list.remove_child(ch)
		ch.queue_free()
	var heading := _make_left_label("", 16, Color(0.95, 0.78, 0.40))
	if bool(c.world_state.get("full_era", false)):
		Terminology.set_bilingual(heading,
			"CHRONICLE — ACTA DIURNA · %s" % RomanUniverse.format_year(c.year, true),
			"CHRONICLE — DAILY NEWS · %s" % RomanUniverse.format_year(c.year, false))
	else:
		Terminology.set_bilingual(heading, "CHRONICLE — ACTA DIURNA", "CHRONICLE — DAILY NEWS")
	_wld_era_list.add_child(heading)
	var note := _make_left_label("", 12, Color(0.84, 0.78, 0.66))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if bool(c.world_state.get("full_era", false)):
		var active_count := int(RomanUniverse.world_population_totals(c.world_state)["venues"])
		Terminology.set_bilingual(note,
			"%d of 45 major hubs are active in %s; smaller towns hire travelling troupes from their ludi." % [active_count, RomanUniverse.format_year(c.year, true)],
			"%d of 45 major hubs are active in %s; smaller towns hire travelling troupes from their gladiator schools." % [active_count, RomanUniverse.format_year(c.year, false)])
	else:
		Terminology.set_bilingual(note,
			"These 45 amphitheatres are the major hubs; smaller towns hire travelling troupes from their ludi.",
			"These 45 amphitheatres are the major hubs; smaller towns hire travelling troupes from their gladiator schools.")
	_wld_era_list.add_child(note)
	var log: Array = c.world_state.get("chronicle_log", [])
	if log.is_empty():
		var empty := _make_left_label("No dispatches yet.", 14, Color(0.92, 0.87, 0.75))
		_wld_era_list.add_child(empty)
	var cats_la := {"imperial": "Imperial", "war": "War", "economy": "Economy", "construction": "Construction", "calamity": "Calamity", "culture": "Culture"}
	for i in range(log.size() - 1, -1, -1):
		var e = log[i]
		if not (e is Dictionary):
			continue
		var card := _make_card(8)
		var lbl := _make_left_label("", 14, Color(0.94, 0.90, 0.80))
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var prefix := "[%s] %s · " % [
			RomanUniverse.ET.date_label(int(e.get("year", 80)), int(e.get("quarter", 1))),
			str(cats_la.get(str(e.get("category", "")), str(e.get("category", "")).capitalize()))]
		var prefix_la := "[%s] %s · " % [
			RomanUniverse.ET.date_label(int(e.get("year", 80)), int(e.get("quarter", 1)), bool(c.world_state.get("full_era", false))),
			str(cats_la.get(str(e.get("category", "")), str(e.get("category", "")).capitalize()))]
		var t_la := prefix_la + str(e.get("title_la", "")) + "\n" + str(e.get("body_la", "")) + "\n" + "Effect: " + str(e.get("effect_la", ""))
		var t_en := prefix + str(e.get("title_en", "")) + "\n" + str(e.get("body_en", "")) + "\n" + "Effect: " + str(e.get("effect_en", ""))
		Terminology.set_bilingual(lbl, t_la, t_en)
		card.add_child(lbl)
		_wld_era_list.add_child(card)
	TouchScroll.attach(_wld_era_scroll)
	for ch in _wld_era_list.get_children():
		if ch is Control:
			(ch as Control).mouse_filter = Control.MOUSE_FILTER_PASS
			for sub in ch.get_children():
				if sub is Control:
					(sub as Control).mouse_filter = Control.MOUSE_FILTER_PASS


func cycle_world_amphitheatre(delta: int) -> void:
	var n := HistoricalData.AMPHITHEATRE_ORDER.size()
	if n <= 0:
		return
	_wld_amph_index = posmod(_wld_amph_index + delta, n)
	_refresh_world_amphitheatre()
	Terminology.apply_tree(self)


func select_world_amphitheatre(arena_id: String) -> void:
	var idx := HistoricalData.AMPHITHEATRE_ORDER.find(arena_id)
	if idx >= 0:
		_wld_amph_index = idx
		_refresh_world_amphitheatre()


func get_world_amphitheatre_text() -> String:
	_ensure_world_overlay()
	return _latin_text(_wld_amph_detail) if _wld_amph_detail != null else ""


func _refresh_world_amphitheatre() -> void:
	if _world_career == null or _wld_amph_title == null or _wld_amph_detail == null:
		return
	var order := HistoricalData.AMPHITHEATRE_ORDER
	if order.is_empty():
		return
	_wld_amph_index = clampi(_wld_amph_index, 0, order.size() - 1)
	var aid := str(order[_wld_amph_index])
	var v: Dictionary = _world_career.world_amphitheatre(aid)
	if v.is_empty():
		_wld_amph_title.text = "AMPHITHEATRE (%d/%d)" % [_wld_amph_index + 1, order.size()]
		_wld_amph_detail.text = "No directory data."
		return
	_wld_amph_title.text = "%s (%s) · %d/%d · Cap %d" % [
		str(v.get("name", aid)), str(v.get("region", "")),
		_wld_amph_index + 1, order.size(), int(v.get("capacity_num", 0))]
	var lines: Array[String] = []
	if bool(_world_career.world_state.get("full_era", false)):
		var wy := _world_career.year
		var status := str(v.get("era_status", "active"))
		var detail := ""
		match status:
			"unbuilt":
				detail = "Not yet active; gladiator games arrive in %s" % RomanUniverse.format_year(int(v.get("opened_year", 80)), Terminology.use_latin())
			"destroyed":
				detail = "Destroyed by Mount Vesuvius in %s" % RomanUniverse.format_year(79, Terminology.use_latin())
			"closed":
				detail = "Closed to gladiator games since %s" % RomanUniverse.format_year(int(v.get("closed_year", wy)), Terminology.use_latin())
			_:
				detail = "Active since %s" % RomanUniverse.format_year(int(v.get("opened_year", wy)), Terminology.use_latin())
		lines.append("%s · %s" % [RomanUniverse.format_year(wy, Terminology.use_latin()), detail])
	if v.has("structure"):
		var structure_line := "Structure: %s · Munera held: %d" % [str(v["structure"]).capitalize(), int(v.get("munera_count", 0))]
		var disruption: Dictionary = (_world_career.world_state.get("era_state", {}) as Dictionary).get("arena_disruption", {})
		if str(disruption.get("amphitheatre_id", "")) == aid:
			var host_id := str(disruption.get("diverted_to", "capua"))
			structure_line += " · Closed for repairs; munera moved to %s" % str(HistoricalData.get_amphitheatre(host_id).get("name", host_id))
		lines.append(structure_line)
	lines.append("POLITICIANS (%d):" % (v.get("politicians", []) as Array).size())
	for p in v.get("politicians", []):
		lines.append("  • %s (%s, Age %d, Acumen %d) · %dd · Pop %d · Games %d · %s" % [
			str(p.get("name", "")), str(p.get("role", "")), int(p.get("age", 40)),
			int(p.get("acumen", RomanUniverse.talent_score(float(p.get("talent", 1.0))))),
			int(p.get("treasury", 0)), int(p.get("popularity", 50)),
			int(p.get("games_hosted", 0)), str(p.get("faction", "neutral")).capitalize()])
	lines.append("LANISTAE & SCHOOLS (%d):" % (v.get("ludi", []) as Array).size())
	for l in v.get("ludi", []):
		var badges := RomanUniverse.facility_summary_badges(l)
		var living_f: Array = []
		var slave_c := 0
		var free_c := 0
		for f in l.get("fighters", []):
			if bool(f.get("alive", true)):
				living_f.append(f)
				if str(f.get("status", "slave")) == "free":
					free_c += 1
				else:
					slave_c += 1
		living_f.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("fame", 0)) > int(b.get("fame", 0)))
		var show_n := mini(8, living_f.size())
		lines.append("  • %s — %s (Age %d, Acumen %d) · %dd · %d fighters (%d slaves, %d free) · [%s]" % [
			str(l.get("name", "")), str(l.get("lanista", "")), int(l.get("lanista_age", 38)),
			int(l.get("acumen", RomanUniverse.talent_score(float(l.get("talent", 1.0))))),
			int(l.get("treasury", 0)), living_f.size(), slave_c, free_c, badges])
		for fi in show_n:
			var f: Dictionary = living_f[fi]
			var st := "Free" if str(f.get("status", "slave")) == "free" else "Slave"
			var left_tag := " [Scaeva]" if bool(f.get("is_left_handed", false)) else ""
			lines.append("     - %s%s (%s %s, Age %d, %dcm/%.0fkg) · SKL %d STR %d SPD %d END %d TGH %d BRV %d · Tal %d (%s) · %dW-%dL · %dd" % [
				str(f.get("name", "")), left_tag, st, Fighter.class_name_of(int(f.get("kind", 0))),
				int(f.get("age", 20)),
				int(f.get("height_cm", 168)),
				float(f.get("weight_kg", 77.0)),
				int(round(float(f.get("skill", 100.0)))),
				int(round(float(f.get("strength", 100.0)))),
				int(round(float(f.get("speed", 100.0)))),
				int(round(float(f.get("endurance", 100.0)))),
				int(round(float(f.get("toughness", 100.0)))),
				int(round(float(f.get("bravery", 100.0)))),
				int(f.get("talent_score", RomanUniverse.talent_score(float(f.get("talent", 1.0))))),
				str(f.get("talent_label", "Solid")),
				int(f.get("wins", 0)), int(f.get("losses", 0)), int(f.get("peculium", 0))])
		if living_f.size() > show_n:
			lines.append("     … +%d more fighters in this familia (showing top %d by fame)" % [living_f.size() - show_n, show_n])
	_wld_amph_detail.text = "\n".join(lines)


## Job 59: Crisp pixel-art hub fighter preview reflecting height, weight, strength & endurance.
func _refresh_hub_fighter_preview(career: CareerState) -> void:
	if _hub_fighter_preview == null or career == null:
		return
	if _hub_preview_fighter == null:
		_hub_preview_fighter = Fighter.new()
	_hub_preview_fighter.apply_class(career.player_kind)
	_hub_preview_fighter.apply_career_modifiers(career.player_modifiers())
	var sheet_img: Image = _hub_preview_fighter.layered_composite_image(career.player_kind, Color(0.78, 0.16, 0.14))
	var fs: Vector2i = _hub_preview_fighter.sprite_frame_size(career.player_kind)
	var frame_img := Image.create(fs.x, fs.y, false, Image.FORMAT_RGBA8)
	frame_img.blit_rect(sheet_img, Rect2i(0, 0, fs.x, fs.y), Vector2i.ZERO)
	_hub_fighter_preview.texture = ImageTexture.create_from_image(frame_img)
	var ps: Vector2 = _hub_preview_fighter.physique_scale()
	_hub_fighter_preview.pivot_offset = Vector2(58.0, 110.0)
	_hub_fighter_preview.scale = ps


func _exit_tree() -> void:
	if _hub_preview_fighter != null:
		_hub_preview_fighter.free()
		_hub_preview_fighter = null


# ---------------------------------------------------------------------------
# Sprint 9 (Job 41): Slave Origin & Sacramentum Gladiatorium Intro Overlay
# ---------------------------------------------------------------------------

func _build_sacramentum_overlay() -> Control:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 45
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.01, 0.88)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := _make_card(20)
	card.custom_minimum_size = Vector2(820, 420)
	center.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	card.add_child(col)

	_sacramentum_title = _make_label("SACRAMENTUM GLADIATORIUM", 28, Color(0.98, 0.84, 0.42))
	col.add_child(_sacramentum_title)

	_sacramentum_body = _make_left_label("", 18, Color(0.94, 0.90, 0.82))
	_sacramentum_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_sacramentum_body)

	_sacramentum_oath = _make_label("", 20, Color(1.0, 0.82, 0.45))
	_sacramentum_oath.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_sacramentum_oath)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	col.add_child(btn_row)

	var swear_btn := _make_styled_button("Swear the Sacramentum", Vector2(300, 76), 20,
		Color(0.32, 0.14, 0.08, 0.96), Color(0.92, 0.72, 0.30, 1.0))
	swear_btn.pressed.connect(func() -> void:
		_sacramentum_overlay.visible = false
		action_requested.emit("take_sacramentum"))
	btn_row.add_child(swear_btn)

	var skip_btn := _make_styled_button("Skip Intro", Vector2(180, 76), 18)
	skip_btn.pressed.connect(func() -> void:
		_sacramentum_overlay.visible = false
		action_requested.emit("take_sacramentum"))
	btn_row.add_child(skip_btn)

	return overlay


func _refresh_sacramentum_overlay(career: CareerState) -> void:
	var use_la := Terminology.use_latin()
	var orig := LT.origin_data(career.slave_origin_id)
	_sacramentum_title.text = "%s — %s" % [
		"SACRAMENTUM GLADIATORIUM" if use_la else "THE GLADIATOR'S OATH",
		str(orig["title_la"] if use_la else orig["title_en"]),
	]
	_sacramentum_body.text = "%s\n\n%s: %s (%s) — %s." % [
		str(orig["intro_la"] if use_la else orig["intro_en"]),
		"Lanista" if use_la else "Owner",
		career.lanista_name,
		career.school_name,
		Fighter.class_name_of(career.player_kind),
	]
	_sacramentum_oath.text = LT.sacramentum_text(use_la)


func get_drill_button(drill_id: String) -> Button:
	return _drill_buttons.get(drill_id)


func get_sacramentum_overlay() -> Control:
	return _sacramentum_overlay


# ---------------------------------------------------------------------------
# Sprint 11 (Jobs 69–71): approved Option 3 home hubs and Valetudinarium
# ---------------------------------------------------------------------------
var _s11_scene := ""
var _s11_in_courtyard := false
var _s11_career: CareerState = null
var _s11_role := -1
var _s11_imperial_button: Button
var _slave_rest_button: Button
var _slave_rudis_progress_label: Label
var _peculium_buyout_button: Button
var _infirmary_view: Control
var _infirmary_scene: SceneHotspotView
var _infirmary_title: Label
var _infirmary_focus := ""
var _infirmary_recover_button: Button
var _infirmary_log_label: Label


func get_active_hub_scene_name() -> String:
	return _s11_scene


func _s11_home_scene(career: CareerState) -> String:
	if career.is_political_role():
		return "curia_pulvinar"
	match career.role:
		CareerState.Role.SLAVE:
			return "slave_cella"
		CareerState.Role.FREE_GLADIATOR:
			return "free_house"
		_:
			return "lanista_yard"


func navigate_hub(to_courtyard: bool) -> void:
	var c := _current_hub_career()
	if c == null or is_summons_visible():
		return
	close_hub_panel()
	var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focused != null and _hub_scene != null and _hub_scene.is_ancestor_of(focused):
		focused.release_focus()
	_s11_in_courtyard = to_courtyard
	_refresh_hub_scene(c)
	Terminology.apply_tree(self)
	_check_slave_summons()


func _s11_show(hotspot: String, subtitle: String, label_en: String = "", label_la: String = "") -> void:
	var key := _s11_scene + "/" + hotspot
	_hub_scene.show_fitted_hotspot(key, _s11_scene, hotspot, subtitle, label_en, label_la)
	var b := _hub_scene.get_hotspot_button(key)
	b.tooltip_text = Terminology.display(subtitle)


func _refresh_sprint11_hub(career: CareerState) -> void:
	if _s11_career != career or _s11_role != career.role:
		_s11_career = career
		_s11_role = career.role
		_s11_in_courtyard = false
	_s11_scene = "ludus_courtyard" if _s11_in_courtyard else _s11_home_scene(career)
	var latin := Terminology.use_latin()
	var kind := "ludus"
	var title := ""
	var hint := ""
	match _s11_scene:
		"slave_cella":
			title = "SLAVE CELLA"
			hint = career.slave_cell_status_label(latin)
		"free_house":
			title = "FREE GLADIATOR HOME"
			hint = "Your %s  ·  Travel to Contracted Ludus for training & Valetudinarium care" % career.free_housing_label(latin)
		"ludus_courtyard":
			title = "LUDUS COURTYARD"
			hint = "Tap a station in the Ludus Courtyard"
			if career.role == CareerState.Role.SLAVE:
				hint = "Train at the Palus or read the Wall Edictum until your lanista summons you"
		"lanista_yard":
			kind = "lanista"
			title = "LANISTA'S YARD & OFFICE"
			hint = "Tap a station in the Lanista's office"
		"curia_pulvinar":
			kind = "curia"
			title = "CURIA & PULVINAR"
			hint = "Tap a station in the Curia"
	_hub_scene.fitted_scene = true
	_hub_scene.set_scene(kind, str(Sprint11Scenes.SCENES[_s11_scene]["path"]), title, hint)

	var is_slave := career.role == CareerState.Role.SLAVE
	match _s11_scene:
		"slave_cella":
			_s11_show("cella_rest", "HP %d · Fatigue %d%%" % [int(round(career.health)), int(round(career.fatigue))])
			_s11_show("palus_training", "Courtyard · %dh Left" % career.quarter_hours_left)
			_s11_show("edictum_bout", "Lanista's Booked Bout")
			_s11_show("career_info", "Past fights")
		"free_house":
			_s11_show("housing_desk", career.free_housing_label(latin))
			_s11_show("ludus_commute", "Contracted Ludus · %dh" % career.quarter_hours_left)
			_s11_show("armoury_gear", "Armamentarium · %d%%" % int(round(career.gear_condition)))
			_s11_show("edictum_bout", "Next Bout & Contracts")
			_s11_show("world_travel", "Calendar & World")
		"ludus_courtyard":
			_s11_show("palus_training", "%dh Left" % career.quarter_hours_left)
			match career.role:
				CareerState.Role.SLAVE:
					_s11_show("cella_door", "Return to Cella")
				CareerState.Role.FREE_GLADIATOR:
					_s11_show("cella_door", "Return Home", "Home", "Domus")
				CareerState.Role.LANISTA:
					_s11_show("cella_door", "Return to Office", "Lanista's Office", "Officium")
				_:
					_s11_show("cella_door", "Return to Curia", "Curia", "Curia")
			# Job 77: Infirmary and Armoury stay hidden for a Slave.
			if not is_slave:
				_s11_show("valetudinarium_door", ("Contracted Ludus · HP %d" if career.role == CareerState.Role.FREE_GLADIATOR else "HP %d / 100") % int(round(career.health)))
				_s11_show("armoury_door", "%d%% condition" % int(round(career.gear_condition)))
			_s11_show("edictum_board", "Read Only" if is_slave else "Next Bout")
			# Job 81: a Slave has no Arena Gate; the lanista summons him.
			if not is_slave:
				var gate_sub := ""
				if career.is_political_role():
					gate_sub = "Host Munus" if not _enter_arena_button.disabled else "Assemble Munus Card first"
				elif _enter_arena_button.disabled:
					gate_sub = "Not available now"
				else:
					gate_sub = "Enter Arena (Q+1)"
				_s11_show("arena_gate", gate_sub)
				var gate := get_hub_hotspot("arena_gate")
				gate.disabled = _enter_arena_button.disabled
		"lanista_yard":
			_s11_show("lanista_desk", "%d Denarii · Ledger" % career.denarii)
			_s11_show("private_quarters", "%d Living · Roster & Facilities" % career.living_roster_count())
			_s11_show("ludus_yard", "Training · %dh Left" % career.quarter_hours_left)
			_s11_show("stair_down", "Recruiting Market & World")
			_s11_show("edictum_scrolls", "Next Bout")
		"curia_pulvinar":
			_s11_show("edicts", "Next Bout")
			_s11_show("games_sponsor", "Munera Hosted: %d" % career.editor_munera_hosted)
			_s11_show("senate_politics", "Opinion %d · Promotions" % career.public_opinion)
			_s11_show("world_map", "Roman Empire")
			_s11_show("exit", "Go to Ludus Courtyard")

	if _slave_rest_button != null:
		_slave_rest_button.visible = true
		_slave_rest_button.disabled = not career.can_recover_in_bed()
		var rest_h := mini(LT.RECOVERY_HOURS, career.quarter_hours_left)
		var en_bed := "Rest in Cella"
		var la_bed := "Quiescere in Cella"
		if career.role == CareerState.Role.FREE_GLADIATOR:
			en_bed = "Rest in Bed (%s)" % career.free_housing_label(false)
			la_bed = "Quiescere in Lecto (%s)" % career.free_housing_label(true)
		elif career.role != CareerState.Role.SLAVE:
			en_bed = "Rest in Barracks Bed"
			la_bed = "Quiescere in Lecto"
		Terminology.set_bilingual(_slave_rest_button,
			"%s\n-%dh · Fatiga %d%%" % [la_bed, rest_h, int(round(career.fatigue))],
			"%s\n-%dh · Fatigue %d%%" % [en_bed, rest_h, int(round(career.fatigue))])
	if _s11_imperial_button != null:
		_s11_imperial_button.visible = career.role == CareerState.Role.EMPEROR
		_s11_imperial_button.text = "Imperial Stand: ON" if career.emperor_steps_in else "Imperial Stand"


func activate_sprint11_hotspot(scene: String, hotspot: String) -> void:
	var c := _current_hub_career()
	if c == null or scene != _s11_scene or is_summons_visible():
		return
	if not Sprint11Scenes.SCENES.has(scene) or not (Sprint11Scenes.SCENES[scene]["hotspots"] as Dictionary).has(hotspot):
		return
	var restricted := hotspot in ["valetudinarium_door", "armoury_door", "armoury_gear", "world_travel", "lanista_desk", "stair_down", "world_map", "private_quarters", "ludus_yard"]
	if restricted and _slave_blocks(c):
		_note_slave_lanista_control()
		return
	match scene + "/" + hotspot:
		"slave_cella/cella_rest", "free_house/housing_desk", "lanista_yard/private_quarters":
			open_hub_panel("cella")
		"slave_cella/palus_training", "free_house/ludus_commute", "lanista_yard/ludus_yard", "curia_pulvinar/exit":
			navigate_hub(true)
		"ludus_courtyard/cella_door":
			navigate_hub(false)
		"ludus_courtyard/palus_training":
			open_hub_panel("training")
		"slave_cella/edictum_bout", "free_house/edictum_bout", "ludus_courtyard/edictum_board", "lanista_yard/edictum_scrolls", "curia_pulvinar/edicts":
			open_hub_panel("edictum")
		"slave_cella/career_info", "free_house/world_travel", "lanista_yard/stair_down":
			open_world(c)
		"free_house/armoury_gear", "ludus_courtyard/armoury_door":
			open_gear(c)
		"ludus_courtyard/valetudinarium_door":
			open_hub_panel("hospital")
		"ludus_courtyard/arena_gate":
			_manual_enter_arena()
		"lanista_yard/lanista_desk":
			open_ledger(c)
		"curia_pulvinar/games_sponsor":
			open_politics(c)
		"curia_pulvinar/senate_politics":
			open_hub_panel("balcony")
		"curia_pulvinar/world_map":
			empire_map_pressed.emit()


func _build_infirmary_view() -> Control:
	var root := Control.new()
	root.name = "ValetudinariumView"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.clip_contents = true
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.z_index = 20

	_infirmary_scene = SceneHotspotView.new()
	_infirmary_scene.name = "ValetudinariumScene"
	_infirmary_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_infirmary_scene.mouse_filter = Control.MOUSE_FILTER_STOP
	_infirmary_scene.fitted_scene = true
	_infirmary_scene.set_scene("valetudinarium", str(Sprint11Scenes.SCENES["valetudinarium"]["path"]), "VALETUDINARIUM", "")
	root.add_child(_infirmary_scene)

	# Only the three approved objects are interactive. Hanging herbs are decorative.
	for id in ["treatment_table", "recovery_cot", "exit_door"]:
		var b := _make_styled_button("", Vector2.ZERO, 18)
		b.name = "Valetudinarium_" + str(id)
		b.pressed.connect(activate_infirmary_hotspot.bind(str(id)))
		_infirmary_scene.register_hotspot(str(id), b, Rect2(0, 0, 1, 1))
		_infirmary_scene.show_fitted_hotspot(str(id), "valetudinarium", str(id))

	_infirmary_title = _make_label("", 18, Color(1.0, 0.93, 0.72))
	_infirmary_title.name = "ValetudinariumTitle"
	_infirmary_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_infirmary_title.clip_text = true
	var title_box := StyleBoxFlat.new()
	title_box.bg_color = Color(0.05, 0.03, 0.02, 0.88)
	title_box.set_corner_radius_all(3)
	title_box.content_margin_left = 8
	title_box.content_margin_right = 8
	_infirmary_title.add_theme_stylebox_override("normal", title_box)
	root.add_child(_infirmary_title)
	root.resized.connect(_layout_infirmary)
	_infirmary_scene.resized.connect(_layout_infirmary)
	return root


func _layout_infirmary() -> void:
	if _infirmary_view == null or _infirmary_title == null:
		return
	var img := _infirmary_scene.get_background_rect()
	# Upper right: open wall above the shelves, clear of the three hotspots.
	var r := Rect2(img.position + Vector2(0.55, 0.015) * img.size, Vector2(0.43, 0.065) * img.size)
	_infirmary_title.position = r.position
	_infirmary_title.size = r.size


func get_infirmary_scene() -> SceneHotspotView:
	return _infirmary_scene


func is_infirmary_scene_visible() -> bool:
	return _infirmary_view != null and _infirmary_view.visible


func _show_infirmary_scene() -> void:
	if _slave_blocks(_current_hub_career()):
		_note_slave_lanista_control()
		return
	_active_hub_panel = "hospital"
	_infirmary_focus = ""
	_hub_panel_overlay.visible = false
	_infirmary_view.visible = true
	_refresh_infirmary_scene()
	Terminology.apply_tree(self)


func activate_infirmary_hotspot(id: String) -> void:
	var c := _current_hub_career()
	if c == null:
		return
	if _slave_blocks(c):
		close_hub_panel()
		_note_slave_lanista_control()
		return
	match id:
		"exit_door":
			close_hub_panel()
		"treatment_table", "recovery_cot":
			_infirmary_focus = id
			_infirmary_view.visible = false
			_show_hub_panel("hospital")
			if id == "treatment_table":
				_hub_panel_title.text = "VALETUDINARIUM — MEDICAL CARE"
			else:
				_hub_panel_title.text = "VALETUDINARIUM — REST & RECOVERY"
			_refresh_infirmary_scene()
			Terminology.apply_tree(self)


func _infirmary_action(action: String) -> void:
	if _slave_blocks(_current_hub_career()):
		_note_slave_lanista_control()
		return
	if action in ["rest", "rest_quarter", "recover_ludus"]:
		action_requested.emit(action)


func _refresh_infirmary_scene() -> void:
	var c := _current_hub_career()
	if c == null or _infirmary_scene == null:
		return
	var heal := _action_buttons.get("rest") as Button
	var heal_sub := "HP %d / 100" % int(round(c.health))
	if heal != null and heal.disabled:
		heal_sub += " · Unavailable"
	_infirmary_scene.set_hotspot_subtitle("treatment_table", heal_sub)
	_infirmary_scene.set_hotspot_subtitle("recovery_cot", "Fatigue %d%%" % int(round(c.fatigue)))
	_infirmary_scene.set_hotspot_subtitle("exit_door", "")
	Terminology.set_bilingual(_infirmary_title,
		"Valetudinarium · %s · %d Denarii" % [c.active_fighter_display_name(), c.denarii],
		"Infirmary · %s · %d Coins" % [c.active_fighter_display_name(), c.denarii])
	if heal != null:
		heal.visible = _infirmary_focus != "recovery_cot"
	var quarter := _action_buttons.get("rest_quarter") as Button
	if quarter != null:
		quarter.visible = _infirmary_focus != "treatment_table"
	if _infirmary_recover_button != null:
		_infirmary_recover_button.visible = _infirmary_focus != "treatment_table"
		_infirmary_recover_button.disabled = not c.can_recover_in_bed()
		Terminology.set_bilingual(_infirmary_recover_button,
			"Recuperatio\n-%dh · Fatiga %d%%" % [LT.RECOVERY_HOURS, int(round(c.fatigue))],
			"Rest & Recover\n-%dh · Fatigue %d%%" % [LT.RECOVERY_HOURS, int(round(c.fatigue))])
	if _infirmary_log_label != null:
		_infirmary_log_label.text = c.last_log
	_layout_infirmary()
	_infirmary_scene.queue_redraw()


# ---------------------------------------------------------------------------
# Sprint 11 Polish (Jobs 80 & 81): Slave fight log and Lanista's Summons
# ---------------------------------------------------------------------------
var _slave_career_sec: VBoxContainer
var _edict_arena_button: Button
var _edict_slave_note: Label
var _summons_overlay: Control
var _summons_title: Label
var _summons_body: Label
var _summons_go: Button
var _summons_previous_focus: Dictionary = {}
var summons_checks := 0


func _refresh_slave_career(career: CareerState) -> void:
	if _slave_career_sec == null:
		return
	for child in _slave_career_sec.get_children():
		_slave_career_sec.remove_child(child)
		child.queue_free()
	if career.fight_history.is_empty() and career.legacy_fights_unrecorded == 0:
		_slave_career_sec.add_child(_make_left_label("No bouts fought yet.", 22, Color(0.96, 0.90, 0.82)))
		return
	if career.legacy_fights_unrecorded > 0:
		var old := _make_left_label("Details of %d earlier bout(s) were not recorded in this older save." % career.legacy_fights_unrecorded, 18, Color(0.86, 0.82, 0.74))
		old.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_slave_career_sec.add_child(old)
	# Most recent fight first.
	for i in range(career.fight_history.size() - 1, -1, -1):
		var f: Dictionary = career.fight_history[i]
		var card := _make_card(12)
		card.name = "Fight%d" % (i + 1)
		_slave_career_sec.add_child(card)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 24)
		grid.add_theme_constant_override("v_separation", 6)
		card.add_child(grid)
		var venue := str(f.get("venue", "Not recorded"))
		var city := str(f.get("city", ""))
		if not city.is_empty():
			venue += ", " + city
		var fields := [
			"Who: %s" % str(f.get("opponent", "Not recorded")),
			"When: %s" % str(f.get("date", "Not recorded")),
			"Where: %s" % venue,
			"Type: %s" % str(f.get("type", "Not recorded")),
			"Result: %s" % str(f.get("result", "Not recorded")),
			"Money won: %d Denarii" % int(f.get("money", 0)),
		]
		for field in fields:
			var lbl := _make_left_label(str(field), 20, Color(0.96, 0.92, 0.84))
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.custom_minimum_size = Vector2(0, 0)
			grid.add_child(lbl)


func get_slave_career_text() -> String:
	var lines: Array[String] = []
	if _slave_career_sec != null:
		for n in _slave_career_sec.find_children("*", "Label", true, false):
			lines.append((n as Label).text)
	return "\n".join(lines)


func _manual_enter_arena() -> void:
	var c := _current_hub_career()
	if c == null or c.role == CareerState.Role.SLAVE:
		return
	if not _enter_arena_button.disabled and c.can_enter_arena():
		enter_arena_pressed.emit()


## Deterministic test hook: -1 = random, 0 = no random summons, 1 = always summon.
func set_slave_summons_mode(mode: int) -> void:
	var c := _current_hub_career()
	if c != null:
		c.summons_forced = mode


func is_summons_visible() -> bool:
	return _summons_overlay != null and _summons_overlay.visible


func get_summons_go_button() -> Button:
	return _summons_go


func _check_slave_summons() -> bool:
	if is_summons_visible():
		return true
	var c := _current_hub_career()
	if c == null or c.role != CareerState.Role.SLAVE:
		return false
	if _sacramentum_overlay != null and _sacramentum_overlay.visible:
		return false
	if _minigame_overlay != null and _minigame_overlay.visible:
		return false
	summons_checks += 1
	if not c.roll_slave_summons():
		return false
	_show_summons(c)
	return true


func _show_summons(c: CareerState) -> void:
	if _summons_overlay == null:
		_summons_overlay = Control.new()
		_summons_overlay.name = "LanistaSummons"
		_summons_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_summons_overlay.z_index = 100
		_summons_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(_summons_overlay)
		var dim := ColorRect.new()
		dim.color = Color(0.02, 0.01, 0.01, 0.86)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		_summons_overlay.add_child(dim)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_summons_overlay.add_child(center)
		var card := _make_card(24)
		card.custom_minimum_size = Vector2(760, 0)
		center.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 18)
		card.add_child(col)
		_summons_title = _make_label("", 30, Color(0.98, 0.84, 0.42))
		col.add_child(_summons_title)
		_summons_body = _make_label("", 22, Color(0.96, 0.92, 0.84))
		_summons_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_summons_body.custom_minimum_size = Vector2(700, 0)
		col.add_child(_summons_body)
		_summons_go = _make_styled_button("Go to Fight", Vector2(320, 96), 24,
			Color(0.55, 0.16, 0.10, 0.96), Color(0.96, 0.78, 0.36, 1.0))
		_summons_go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_summons_go.pressed.connect(_on_summons_go)
		col.add_child(_summons_go)
	var la := Terminology.use_latin()
	_summons_title.text = "IUSSU LANISTAE" if la else "LANISTA'S SUMMONS"
	_summons_body.text = "Your lanista has matched you — march to the arena now.\n\n%s — %s\n%s" % [
		c.opponent_plain_name(), Fighter.class_name_of(c.opponent_kind), c.current_venue_label()]
	Terminology.set_bilingual(_summons_go, "Ad Pugnam", "Go to Fight")

	# Keep keyboard focus inside the modal while it is open.
	_summons_previous_focus.clear()
	for n in find_children("*", "Control", true, false):
		var ctl := n as Control
		if ctl == _summons_overlay or _summons_overlay.is_ancestor_of(ctl):
			continue
		if ctl.focus_mode != Control.FOCUS_NONE:
			_summons_previous_focus[ctl] = ctl.focus_mode
			ctl.focus_mode = Control.FOCUS_NONE
	_summons_overlay.visible = true
	_summons_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	move_child(_summons_overlay, get_child_count() - 1)
	_summons_go.grab_focus()
	Terminology.apply_tree(_summons_overlay)


func _hide_summons() -> void:
	if _summons_overlay != null:
		_summons_overlay.visible = false
	for key in _summons_previous_focus.keys():
		if is_instance_valid(key):
			(key as Control).focus_mode = _summons_previous_focus[key]
	_summons_previous_focus.clear()


func _on_summons_go() -> void:
	if not is_summons_visible():
		return
	var c := _current_hub_career()
	_hide_summons()
	close_hub_panel()
	close_world()
	if c != null and c.can_enter_arena():
		enter_arena_pressed.emit()


func _input(event: InputEvent) -> void:
	if is_summons_visible() and is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()

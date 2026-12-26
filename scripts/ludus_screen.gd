class_name LudusScreen
extends Control
## Phase 1 & 2 (Jobs 9 & 10): Capua Ludus management screen & post-bout career
## result screen for Slave, Free Gladiator (contracts), and Lanista (roster).
## Fits cleanly within 1280 x 720 with large, touch-friendly buttons.

signal action_requested(action_id: String)
signal enter_arena_pressed
signal return_to_ludus_pressed
signal new_career_pressed
signal back_to_title_pressed
signal contract_selected(index: int)
signal fighter_selected(index: int)
signal recruit_requested
signal promote_career_pressed
## Job 24: open the 10-slot screen in Save mode.
signal save_career_pressed
## Sprint 4: open the Amphitheatres Atlas from the Ludus.
signal amphitheatres_pressed

var _ludus_view: Control
var _result_view: Control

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

# Phase 2: Free Gladiator contracts.
var _contract_row: HBoxContainer
var _contract_buttons: Array[Button] = []

# Phase 2: Lanista roster panel.
var _roster_panel: PanelContainer
var _roster_buttons: Array[Button] = []
var _recruit_button: Button

# Career result view widgets.
var _res_title_label: Label
var _res_body_label: Label
var _res_primary_button: Button
var _res_secondary_button: Button
var _last_outcome := "win"


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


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
	if not _enter_arena_button.disabled:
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
			var who := str(outcome.get("fighter_name", "You"))
			var next_line := "Next up: Week %d · Bout %d / %d" % [career.week, career.bout_number, career.stage_total_bouts()]
			if career.role == CareerState.Role.FREE_GLADIATOR:
				next_line = "Next up: Week %d · Contract %d / %d" % [career.week, career.bout_number, career.stage_total_bouts()]
			elif career.role == CareerState.Role.LANISTA:
				next_line = "Ludus Record: %d Wins · Reputation: %d Fame (Master of Capua: %d wins & %d Fame)" % [
					career.lanista_wins, career.fame, CareerState.LANISTA_MILESTONE_BOUTS, CareerState.LANISTA_MILESTONE_FAME]
			_res_body_label.text = (
				"%s defeated %s!\n\n" +
				"Purse: +%d Denarii   |   Fame: +%d%s\n" +
				"Remaining Health: %d / 100   |   Gear Wear: -%d%% (now %d%%)\n\n" +
				"%s"
			) % [
				who,
				opp_name,
				int(outcome.get("purse", 0)),
				int(outcome.get("fame_gain", 0)),
				clean_note,
				int(outcome.get("remaining_hp", 0)),
				int(outcome.get("gear_wear", 0)),
				int(round(career.gear_condition)),
				next_line,
			]
			_res_primary_button.text = "Return to Ludus"
			_res_secondary_button.visible = false
		"draw":
			var ovation := bool(outcome.get("ovation", true))
			_res_title_label.text = "STANTES MISSI — DRAW" if ovation else "DRAW — NO WINNER"
			_res_title_label.add_theme_color_override("font_color", Color(0.98, 0.90, 0.55))
			_res_body_label.text = (
				"Time ran out with both fighters still standing against %s.\n\n" +
				("%s\n" % ("Both fought bravely and left to a standing ovation." if ovation else "Neither side earned the crowd's ovation.")) +
				"Fame: +%d   |   Gear Wear: -%d%% (now %d%%)\n\n" +
				"No win and no loss: return to the ludus and prepare for the next bout."
			) % [opp_name, int(outcome.get("fame_gain", 0)), int(outcome.get("gear_wear", 0)), int(round(career.gear_condition))]
			_res_primary_button.text = "Return to Ludus"
			_res_secondary_button.visible = false
		"missus_periit":
			_res_title_label.text = "MISSUS PERIIT — SPARED, THEN DIED OF WOUNDS"
			_res_title_label.add_theme_color_override("font_color", Color(0.90, 0.45, 0.36))
			var ends := bool(outcome.get("periit_ends_career", true))
			_res_body_label.text = (
				"%s\n\n" +
				"The editor and crowd granted missio, but the wounds were too severe. " +
				"He died later in the infirmary.\n\n" +
				("Your unlocked legacy roles remain saved for future lives." if ends else "Your ludus endures: choose another fighter or recruit.")
			) % [str(outcome.get("cause_of_death", "Died of wounds after being spared."))]
			if ends:
				_res_primary_button.text = "New Career"
				_res_secondary_button.text = "Title"
				_res_secondary_button.visible = true
			else:
				_res_primary_button.text = "Return to Ludus"
				_res_secondary_button.visible = false
		"missio":
			_res_title_label.text = "MISSIO — SPARED BY THE CROWD"
			_res_title_label.add_theme_color_override("font_color", Color(0.95, 0.72, 0.42))
			var who_m := str(outcome.get("fighter_name", "You"))
			_res_body_label.text = (
				"%s fell to %s, yet the crowd waved for mercy.\n\n" +
				"Spared with heavy wounds: %d / 100 HP   |   +%d Fame\n" +
				"Gear Wear: -%d%% (now %d%%)\n\n" +
				"Return to the Capua ludus to heal and prepare for the next bout."
			) % [
				who_m,
				opp_name,
				int(outcome.get("remaining_hp", 25)),
				int(outcome.get("fame_gain", 2)),
				int(outcome.get("gear_wear", 0)),
				int(round(career.gear_condition)),
			]
			_res_primary_button.text = "Return to Ludus"
			_res_secondary_button.visible = false
		"dead":
			_res_title_label.text = "FALLEN IN THE SAND"
			_res_title_label.add_theme_color_override("font_color", Color(0.90, 0.35, 0.32))
			_res_body_label.text = (
				"%s\n\n" +
				"Role: %s   |   Gladiator: %s   |   Weeks Survived: %d\n" +
				"Record: %d Wins, %d Losses (%d Missio)\n" +
				"Fame Earned: %d   |   Purse: %d Denarii\n\n" +
				"Your unlocked legacy roles remain saved for future lives."
			) % [
				str(outcome.get("cause_of_death", "Slain in the arena.")),
				career.role_name(),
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
			_res_title_label.text = "RUDIS AWARDED — FREE GLADIATOR!"
			_res_title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
			_res_body_label.text = (
				"You conquered %s and the editor placed the wooden Rudis in your hand!\n\n" +
				"Class: %s   |   Record: %d Wins, %d Losses (%d Missio)\n" +
				"Fame: %d   |   Savings: %d Denarii (+%dd Freedom Bonus)\n" +
				"Gear: %s (%d%%)\n\n" +
				"LEGACY UNLOCKED: Free Gladiator is now available for future lives!"
			) % [
				opp_name,
				Fighter.class_name_of(career.player_kind),
				career.wins,
				career.losses,
				career.missio_count,
				career.fame,
				career.denarii,
				CareerState.RUDIS_FREEDOM_BONUS,
				career.gear_tier_name(),
				int(round(career.gear_condition)),
			]
			_res_primary_button.text = "Continue as Free Gladiator"
			_res_secondary_button.text = "Title"
			_res_secondary_button.visible = true
		"free_champion":
			_res_title_label.text = "CHAMPION OF CAPUA — LANISTA UNLOCKED!"
			_res_title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
			_res_body_label.text = (
				"You defeated %s and mastered the Capua Free Gladiator circuit!\n\n" +
				"Class: %s   |   Total Wins: %d   |   Fame: %d\n" +
				"Treasury: %d Denarii (+%dd Ludus Founding Bonus)\n" +
				"Gear: %s (%d%%)\n\n" +
				"LEGACY UNLOCKED: Lanista is now available for future lives!"
			) % [
				opp_name,
				Fighter.class_name_of(career.player_kind),
				career.wins,
				career.fame,
				career.denarii,
				CareerState.LANISTA_PROMOTION_BONUS,
				career.gear_tier_name(),
				int(round(career.gear_condition)),
			]
			_res_primary_button.text = "Found Your Ludus (Become Lanista)"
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
				"Weeks Operated: %d   |   Lanista Wins: %d   |   Final Fame: %d\n\n" +
				"Your unlocked legacy roles remain saved for future runs."
			) % [
				str(outcome.get("cause_of_death", "Your Capua ludus closed its doors.")),
				career.week,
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
				"Living Roster: %d / %d Gladiators\n\n" +
				"All Campania knows your school's name. Keep managing your ludus or return to Title."
			) % [
				opp_name,
				career.lanista_wins,
				career.fame,
				career.denarii,
				career.living_roster_count(),
				CareerState.LANISTA_MAX_ROSTER,
			]
			_res_primary_button.text = "Keep Managing Ludus"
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


func get_contract_button(index: int) -> Button:
	if index < 0 or index >= _contract_buttons.size():
		return null
	return _contract_buttons[index]


func get_roster_button(index: int) -> Button:
	if index < 0 or index >= _roster_buttons.size():
		return null
	return _roster_buttons[index]


func get_recruit_button() -> Button:
	return _recruit_button


## Sprint 1: the manual Save Career button is gone; returns the autosave indicator.
func get_save_career_button() -> Control:
	return _save_button


func get_autosave_label() -> Label:
	return _save_button


func get_arenas_button() -> Button:
	return _arenas_button


func get_result_primary_button() -> Button:
	return _res_primary_button


func get_result_secondary_button() -> Button:
	return _res_secondary_button


func refresh(career: CareerState) -> void:
	if _save_button != null:
		_save_button.text = "Autosaved · Slot %d" % career.current_slot if career.current_slot >= 1 else "Autosave"
	var spec := career.current_bout_spec()
	var is_free := career.role == CareerState.Role.FREE_GLADIATOR
	var is_lanista := career.role == CareerState.Role.LANISTA

	var arena_info := career.current_arena_data()
	var milestone := career.current_milestone()
	var arena_short := str(arena_info["name"]).to_upper()
	var era_short := str(milestone["date_label"])
	if is_free:
		_header_label.text = "FREE GLADIATOR · %s · %s · WK %d (%d/%d)" % [
			era_short, arena_short, career.week, career.bout_number, career.stage_total_bouts()]
	elif is_lanista:
		_header_label.text = "LANISTA · %s · %s · WK %d · WINS %d" % [
			era_short, arena_short, career.week, career.lanista_wins]
	else:
		_header_label.text = "CAPUA LUDUS · %s · %s · WK %d (%d/%d)" % [
			era_short, arena_short, career.week, career.bout_number, career.stage_total_bouts()]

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
				if alive:
					rbtn.text = "%s\n%s · %d HP" % [rname, rclass, int(round(float(rf.get("health", 0.0))))]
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
		_status_label.text = (
			"No living fighter selected\n" +
			"Reputation: %d Fame   |   Treasury: %d Denarii"
		) % [career.fame, career.denarii]
		_stats_label.text = "Recruit a new gladiator (%dd) to re-enter the Capua arena." % CareerState.RECRUIT_COST
	else:
		_status_label.text = (
			"%s\n" +
			"HP: %d / 100   |   Fame: %d   |   Denarii: %d\n" +
			"Gear: %s (%d%%)%s"
		) % [
			career.active_fighter_display_name(),
			int(round(career.health)),
			career.fame,
			career.denarii,
			career.gear_tier_name(),
			int(round(career.gear_condition)),
			"  [WORN!]" if career.gear_condition < CareerState.WEAR_THRESHOLD else "",
		]
		_stats_label.text = "Training (Layer 1):  STR %+d%%   |   END %+d%%   |   SKL %+d%%   (Cap %+d%%)" % [
			int(round(career.strength_bonus * 100.0)),
			int(round(career.endurance_bonus * 100.0)),
			int(round(career.skill_bonus * 100.0)),
			int(round(career.train_cap_for_role() * 100.0)),
		]

	# Contract selector (Free Gladiator) vs single scheduled bout (Slave / Lanista).
	_contract_row.visible = is_free and career.contracts.size() >= 2
	if is_free:
		_bout_header_label.text = "CHOOSE BOUT CONTRACT (REALISTIC PAIRINGS)"
		for i in _contract_buttons.size():
			var cbtn: Button = _contract_buttons[i]
			if i < career.contracts.size():
				var c: Dictionary = career.contracts[i]
				var opp_c := "%s %s" % [str(c["rank"]), Fighter.class_name_of(int(c["opponent_kind"]))]
				cbtn.text = "%s\n%s\n%dd · +%d Fame" % [
					str(c["label"]), opp_c, int(c["purse"]), int(c["fame"])]
				var sel := i == career.selected_contract_index
				cbtn.modulate = Color(1.0, 0.88, 0.42) if sel else Color(0.80, 0.80, 0.84)
		_bout_label.text = "Selected: %s %s   |   Missio: %d%%\nArena: %s (%s)   |   Era: %s" % [
			career.opponent_rank,
			Fighter.class_name_of(career.opponent_kind),
			int(round(career.missio_survival_chance() * 100.0)),
			str(arena_info["name"]),
			str(arena_info["capacity"]),
			str(milestone["title"]),
		]
	else:
		_bout_header_label.text = "SCHEDULED BOUT (REALISTIC PAIRING)"
		_bout_label.text = (
			"NEXT BOUT: %s %s   |   Arena: %s\n" +
			"Purse: %d Denarii   |   Fame: +%d   |   Missio: %d%%   |   Era: %s"
		) % [
			career.opponent_rank,
			Fighter.class_name_of(career.opponent_kind),
			str(arena_info["name"]),
			int(spec["purse"]),
			int(spec["fame"]),
			int(round(career.missio_survival_chance() * 100.0)),
			str(milestone["title"]),
		]

	_actions_label.text = "Ludus Actions Left: %d / %d" % [career.actions_left, CareerState.ACTIONS_PER_WEEK]
	_log_label.text = career.last_log

	var btn_str: Button = _action_buttons["train_strength"]
	btn_str.text = "Train Strength\n+4% STR (Free)"
	btn_str.disabled = not career.can_train("strength")

	var btn_end: Button = _action_buttons["train_endurance"]
	btn_end.text = "Train Endurance\n+4% END (Free)"
	btn_end.disabled = not career.can_train("endurance")

	var btn_skl: Button = _action_buttons["train_skill"]
	btn_skl.text = "Train Skill\n+4% SKL (Free)"
	btn_skl.disabled = not career.can_train("skill")

	var btn_rest: Button = _action_buttons["rest"]
	if career.will_use_medicus():
		btn_rest.text = "Medicus\n+50 HP (%dd)" % CareerState.MEDICUS_COST
	else:
		btn_rest.text = "Rest\n+25 HP (Free)"
	btn_rest.disabled = not career.can_rest_or_heal()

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
		_enter_arena_button.text = "ENTER ARENA"
		_enter_arena_button.disabled = false
	else:
		_enter_arena_button.text = "RECRUIT A FIGHTER FIRST"
		_enter_arena_button.disabled = true


func _build_ludus_view() -> Control:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)

	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 10)
	margin.add_child(root_col)

	# Header bar.
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	root_col.add_child(top_bar)

	_header_label = _make_label("CAPUA LUDUS · 73 BC", 22, Color(0.96, 0.82, 0.42))
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_label.clip_text = true
	top_bar.add_child(_header_label)

	_arenas_button = _make_styled_button("Arenas", Vector2(150, 54), 19)
	_arenas_button.icon = UiArt.tex(UiArt.ICON_ARENAS)
	_arenas_button.add_theme_constant_override("icon_max_width", 32)
	_arenas_button.add_theme_constant_override("h_separation", 8)
	_arenas_button.pressed.connect(func() -> void: amphitheatres_pressed.emit())
	top_bar.add_child(_arenas_button)

	# Sprint 1: careers autosave into their slot; only a subtle indicator remains.
	_save_button = _make_label("Autosaved", 17, Color(0.80, 0.74, 0.58, 0.85))
	_save_button.custom_minimum_size = Vector2(190, 54)
	_save_button.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_save_button.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_save_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(_save_button)

	_title_button = _make_styled_button("Title", Vector2(110, 54), 19)
	_title_button.pressed.connect(func() -> void: back_to_title_pressed.emit())
	top_bar.add_child(_title_button)

	# Two-column content.
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(columns)

	# Left column: optional roster + fighter status + upcoming bout/contracts + log.
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.05
	left_col.add_theme_constant_override("separation", 10)
	columns.add_child(left_col)

	# Lanista Roster Card (shown only in Lanista role).
	_roster_panel = _make_card(10)
	left_col.add_child(_roster_panel)
	var roster_box := VBoxContainer.new()
	roster_box.add_theme_constant_override("separation", 6)
	_roster_panel.add_child(roster_box)
	roster_box.add_child(_make_left_label("LUDUS ROSTER (TAP TO SELECT)", 17, Color(0.95, 0.78, 0.40)))
	var roster_row := HBoxContainer.new()
	roster_row.add_theme_constant_override("separation", 8)
	roster_box.add_child(roster_row)
	for i in CareerState.LANISTA_MAX_ROSTER:
		var rbtn := _make_styled_button("Slot %d" % (i + 1), Vector2(110, 52), 15)
		rbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rbtn.pressed.connect(func() -> void: fighter_selected.emit(i))
		_roster_buttons.append(rbtn)
		roster_row.add_child(rbtn)
	_recruit_button = _make_styled_button("Recruit\n(35d)", Vector2(112, 52), 15,
		Color(0.16, 0.24, 0.14, 0.94), Color(0.58, 0.80, 0.46, 0.95))
	_recruit_button.pressed.connect(func() -> void: recruit_requested.emit())
	roster_row.add_child(_recruit_button)
	_roster_panel.visible = false

	var status_panel := _make_card(12)
	left_col.add_child(status_panel)
	var status_box := VBoxContainer.new()
	status_box.add_theme_constant_override("separation", 6)
	status_panel.add_child(status_box)
	_status_header_label = _make_left_label("YOUR GLADIATOR", 18, Color(0.88, 0.72, 0.40))
	status_box.add_child(_status_header_label)
	_status_label = _make_left_label("", 20, Color.WHITE)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_box.add_child(_status_label)
	_stats_label = _make_left_label("", 17, Color(0.86, 0.90, 0.94))
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_box.add_child(_stats_label)

	var bout_panel := _make_card(12)
	left_col.add_child(bout_panel)
	var bout_box := VBoxContainer.new()
	bout_box.add_theme_constant_override("separation", 6)
	bout_panel.add_child(bout_box)
	_bout_header_label = _make_left_label("SCHEDULED BOUT (REALISTIC PAIRING)", 18, Color(0.95, 0.62, 0.45))
	bout_box.add_child(_bout_header_label)

	_contract_row = HBoxContainer.new()
	_contract_row.add_theme_constant_override("separation", 8)
	bout_box.add_child(_contract_row)
	for i in 2:
		var cbtn := _make_styled_button("Contract %d" % (i + 1), Vector2(200, 74), 15)
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.pressed.connect(func() -> void: contract_selected.emit(i))
		_contract_buttons.append(cbtn)
		_contract_row.add_child(cbtn)
	_contract_row.visible = false

	_bout_label = _make_left_label("", 19, Color.WHITE)
	_bout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bout_box.add_child(_bout_label)

	var log_panel := _make_card(12)
	log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_child(log_panel)
	_log_label = _make_left_label("", 18, Color(0.95, 0.88, 0.68))
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_panel.add_child(_log_label)

	# Right column: 2x3 Ludus actions + Enter Arena CTA.
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.1
	right_col.add_theme_constant_override("separation", 10)
	columns.add_child(right_col)

	_actions_label = _make_left_label("Ludus Actions Left: 2 / 2", 24, Color(0.96, 0.84, 0.46))
	right_col.add_child(_actions_label)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_child(grid)

	for id in ["train_strength", "train_endurance", "train_skill", "rest", "repair", "upgrade"]:
		var btn := _make_styled_button(id, Vector2(220, 84), 19)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void: action_requested.emit(id))
		_action_buttons[id] = btn
		grid.add_child(btn)

	_enter_arena_button = _make_styled_button("ENTER ARENA", Vector2(380, 68), 30,
		Color(0.55, 0.16, 0.10, 0.96), Color(0.96, 0.78, 0.36, 1.0))
	_enter_arena_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enter_arena_button.pressed.connect(func() -> void: enter_arena_pressed.emit())
	right_col.add_child(_enter_arena_button)

	return margin


func _build_result_view() -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)

	var card := _make_card(18)
	card.custom_minimum_size = Vector2(900, 440)
	center.add_child(card)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 20)
	card.add_child(col)

	_res_title_label = _make_label("VICTORY IN CAPUA", 42, Color(1.0, 0.85, 0.35))
	col.add_child(_res_title_label)

	_res_body_label = _make_label("", 22, Color.WHITE)
	_res_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_res_body_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 20)
	col.add_child(btn_row)

	_res_primary_button = _make_styled_button("Return to Ludus", Vector2(380, 64), 24,
		Color(0.55, 0.16, 0.10, 0.96), Color(0.96, 0.78, 0.36, 1.0))
	_res_primary_button.pressed.connect(_on_result_primary)
	btn_row.add_child(_res_primary_button)

	_res_secondary_button = _make_styled_button("Title", Vector2(180, 64), 24)
	_res_secondary_button.pressed.connect(func() -> void: back_to_title_pressed.emit())
	btn_row.add_child(_res_secondary_button)

	return center


func _on_result_primary() -> void:
	if _last_outcome == "freed" or _last_outcome == "free_champion":
		promote_career_pressed.emit()
	elif _last_outcome == "dead" or _last_outcome == "bankrupt" \
			or (_last_outcome == "missus_periit" and _res_primary_button.text == "New Career"):
		new_career_pressed.emit()
	else:
		return_to_ludus_pressed.emit()


func _make_card(pad: int = 14) -> PanelContainer:
	var framed := UiArt.make_panel(float(pad))
	return framed
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.12, 0.08, 0.06, 0.94)
	box.border_color = Color(0.58, 0.44, 0.25, 0.95)
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(pad)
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
	# Job 24: pixel-art Roman button frames.
	UiArt.style_button(btn, bg.r > 0.4)
	return btn

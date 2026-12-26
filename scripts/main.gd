extends Node2D
## The "director" of the game. It connects all parts of the scene and runs
## both Quick Duel (title -> fight -> Victory / Defeat -> restart) and
## Phase 1 & 2 Career (Slave -> Free Gladiator -> Lanista + Legacy unlocks).

## Where the fighters start, in pixels from the left of the screen.
const PLAYER_START_X := 400.0
const OPPONENT_START_X := 880.0
## Wait this long after a knock-out before showing the result.
const RESULT_DELAY := 1.2
## Default AI settings for Quick Duel (restored whenever Quick Duel starts).
const DEFAULT_AI_REACTION := 0.28
const DEFAULT_AI_BLOCK := 0.8

## Sent when a round ends. player_won is true for a Victory.
signal round_finished(player_won: bool)

@onready var player: Fighter = $Player
@onready var opponent: Fighter = $Opponent
@onready var player_controller: Node = $PlayerController
@onready var ai_controller: Node = $AIController
@onready var hud: CanvasLayer = $HUD
@onready var touch_controls: CanvasLayer = $TouchControls
@onready var menu: CanvasLayer = $Menu
@onready var blood_fx: BloodFx = $BloodFx
@onready var sfx: Node = $Sfx
@onready var arena: Arena = $Arena
@onready var sand_fx: SandFx = $SandFx

## Colour around the arena on phones (behind the touch buttons).
const STRIP_COLOR := Color(0.13, 0.09, 0.07)

var round_active := false
var in_career_mode := false
var career: CareerState = CareerState.new()
var legacy: LegacyState = LegacyState.new()


func _ready() -> void:
	# Tell every part who it works with.
	player.opponent = opponent
	opponent.opponent = player
	for fighter in [player, opponent]:
		fighter.position.y = Arena.FLOOR_Y
		fighter.died.connect(_on_fighter_died)
		fighter.clean_weapon_hit.connect(_on_clean_weapon_hit)
	player_controller.fighter = player
	ai_controller.fighter = opponent
	ai_controller.target = player
	hud.setup(player, opponent)
	sfx.watch(player)
	sfx.watch(opponent)
	arena.setup([player, opponent])
	sand_fx.setup([player, opponent])

	legacy = LegacyState.load_or_default()

	menu.start_pressed.connect(_on_start_button)
	menu.restart_pressed.connect(_on_start_button)
	menu.career_pressed.connect(_on_career_button)
	menu.ludus_action_pressed.connect(_on_ludus_action)
	menu.career_enter_arena_pressed.connect(_on_career_enter_arena)
	menu.career_return_ludus_pressed.connect(_on_career_return_ludus)
	menu.career_new_pressed.connect(_on_career_new)
	menu.career_title_pressed.connect(_on_career_back_to_title)
	menu.career_contract_selected.connect(_on_career_contract_selected)
	menu.career_fighter_selected.connect(_on_career_fighter_selected)
	menu.career_recruit_pressed.connect(_on_career_recruit)
	menu.career_promote_pressed.connect(_on_career_promote)
	menu.type_chosen.connect(_on_type_chosen)
	menu.violence_chosen.connect(_on_violence_chosen)
	menu.set_violence_level(blood_fx.level)
	# Job 27: saved Sound Effects choice (Music applies itself in music.gd).
	var settings := get_node_or_null("/root/Settings")
	if settings != null:
		sfx.sfx_enabled = settings.sfx_enabled
		settings.sfx_changed.connect(func(on: bool) -> void: sfx.sfx_enabled = on)
	menu.set_legacy(legacy)
	menu.set_has_saved_career(CareerState.has_saved_career())
	menu.slot_load_requested.connect(_on_slot_load)
	menu.slot_save_requested.connect(_on_slot_save)
	menu.slot_delete_requested.connect(_on_slot_delete)
	menu.save_career_requested.connect(_on_save_career)
	menu.slots_back_to_ludus_pressed.connect(_on_slots_back_to_ludus)
	menu.arena_chosen.connect(_on_arena_chosen)
	menu.ludus_amphitheatres_requested.connect(_on_ludus_amphitheatres_requested)
	_apply_chosen_types()

	# On phones the screen is used edge to edge: the arena plus big buttons
	# beside it (phone sideways) or below it (phone upright). On a PC the picture stays exactly as it was.
	if touch_controls.is_wanted():
		use_touch_layout()
	get_tree().root.size_changed.connect(apply_layout)

	# Show the fighters standing in the arena behind the title screen.
	_reset_fighters()
	_set_controls_enabled(false)
	menu.show_title()


## Starts a new Quick Duel from full health (unchanged behaviour).
func start_round() -> void:
	in_career_mode = false
	ai_controller.reaction_time = DEFAULT_AI_REACTION
	ai_controller.correct_block_chance = DEFAULT_AI_BLOCK
	_apply_arena(menu.get_selected_arena_id())
	_apply_chosen_types()
	_reset_fighters()
	menu.hide_all()
	round_active = true
	_set_controls_enabled(true)
	sfx.set_fight_active(true)


## Opens the Capua Ludus career screen (loads active save unless force_new).
func start_career_mode(force_new: bool = false) -> void:
	round_active = false
	sfx.set_fight_active(false)
	if not force_new and CareerState.has_saved_career():
		if not career.load_from_disk():
			_start_fresh_career()
	else:
		_start_fresh_career()
	in_career_mode = true
	_preview_career_fighters()
	_set_controls_enabled(false)
	menu.set_legacy(legacy)
	menu.set_has_saved_career(CareerState.has_saved_career())
	menu.show_ludus(career)


func _start_fresh_career() -> void:
	legacy.load_from_disk(career.legacy_path)
	var chosen_role: int = menu.get_selected_role()
	if not legacy.is_role_unlocked(chosen_role):
		chosen_role = CareerState.Role.SLAVE
	career.start_role(chosen_role, menu.get_player_kind())
	legacy.record_run_started(chosen_role)
	legacy.save_to_disk(career.legacy_path)
	career.save_to_disk()


## Enters the arena for the current scheduled Capua career bout.
func start_career_bout() -> void:
	if not career.can_enter_arena():
		return
	in_career_mode = true
	_apply_arena(career.current_arena_id)
	player.apply_class(career.player_kind)
	opponent.apply_class(career.opponent_kind)
	_reset_fighters()
	player.apply_career_modifiers(career.player_modifiers())
	opponent.apply_career_modifiers(career.opponent_modifiers())
	var ai_prof := career.opponent_ai_profile()
	ai_controller.reaction_time = float(ai_prof["reaction_time"])
	ai_controller.correct_block_chance = float(ai_prof["correct_block_chance"])
	player.display_name = "You - " + career.active_fighter_display_name()
	opponent.display_name = "%s %s" % [career.opponent_rank, _class_name(career.opponent_kind)]
	hud.refresh_names()
	touch_controls.configure_for_fighter(player)
	menu.hide_all()
	round_active = true
	_set_controls_enabled(true)
	sfx.set_fight_active(true)


## Switches to the phone layout (buttons beside or below the arena).
func use_touch_layout() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	RenderingServer.set_default_clear_color(STRIP_COLOR)
	apply_layout()


## Shrinks and moves the arena (and the health bars with it) into the space
## the touch controls leave free. Runs again when the phone is turned.
func apply_layout() -> void:
	var area: Rect2 = touch_controls.update_layout()
	var zoom := area.size.x / Arena.WIDTH
	position = area.position
	scale = Vector2(zoom, zoom)
	hud.offset = area.position
	hud.scale = Vector2(zoom, zoom)


func _on_start_button() -> void:
	sfx.unlock()  # iPhone: sound may only start from inside a tap
	start_round()


func _on_career_button() -> void:
	sfx.unlock()
	# Job 24: "Start Career" on the New Career setup always begins a fresh career.
	# Older careers are reached through Main Menu > Load Career.
	start_career_mode(true)


func _on_save_career() -> void:
	sfx.unlock()
	menu.show_save_slots(career)


func _on_slots_back_to_ludus() -> void:
	menu.show_ludus(career)


func _on_ludus_amphitheatres_requested() -> void:
	sfx.unlock()
	menu.show_amphitheatres(career, true)


func _on_arena_chosen(arena_id: String) -> void:
	if not in_career_mode:
		_apply_arena(arena_id)


func _apply_arena(arena_id: String) -> void:
	arena.set_arena(arena_id)
	hud.set_arena_title(HistoricalData.arena_title_banner(arena_id))


func _on_slot_save(slot_index: int) -> void:
	var slots: SaveSlotsScreen = menu.get_slots_screen()
	if career.save_to_slot(slot_index):
		career.save_to_disk()
		slots.current_slot = slot_index
		slots.refresh()
		slots.set_status("Saved to Slot %d" % slot_index)
	else:
		slots.set_status("Could not save to Slot %d" % slot_index)


func _on_slot_load(slot_index: int) -> void:
	if not career.load_from_slot(slot_index):
		menu.get_slots_screen().set_status("Could not load Slot %d" % slot_index)
		return
	career.save_to_disk()
	in_career_mode = true
	legacy.load_from_disk(career.legacy_path)
	menu.set_legacy(legacy)
	_preview_career_fighters()
	_set_controls_enabled(false)
	menu.show_ludus(career)


func _on_slot_delete(slot_index: int) -> void:
	CareerState.delete_slot(slot_index)
	if career.current_slot == slot_index:
		career.current_slot = 0
		if career.active:
			career.save_to_disk()
	var slots: SaveSlotsScreen = menu.get_slots_screen()
	slots.current_slot = career.current_slot
	slots.refresh()
	slots.set_status("Slot %d cleared" % slot_index)


func _on_career_enter_arena() -> void:
	sfx.unlock()
	start_career_bout()


func _on_career_return_ludus() -> void:
	_preview_career_fighters()
	menu.show_ludus(career)


func _on_career_new() -> void:
	start_career_mode(true)


func _on_career_promote() -> void:
	var promoted := false
	if career.role == CareerState.Role.SLAVE and career.status == "freed":
		promoted = career.promote_to_free_gladiator()
	elif career.role == CareerState.Role.FREE_GLADIATOR and career.status == "free_champion":
		promoted = career.promote_to_lanista()
	if not promoted:
		return
	legacy.load_from_disk(career.legacy_path)
	menu.set_legacy(legacy)
	menu.set_has_saved_career(CareerState.has_saved_career())
	_preview_career_fighters()
	menu.show_ludus(career)


func _on_career_back_to_title() -> void:
	in_career_mode = false
	round_active = false
	sfx.set_fight_active(false)
	legacy.load_from_disk(career.legacy_path)
	_apply_arena(menu.get_selected_arena_id())
	_apply_chosen_types()
	_reset_fighters()
	menu.set_legacy(legacy)
	menu.set_has_saved_career(CareerState.has_saved_career())
	menu.show_title()


func _on_career_contract_selected(index: int) -> void:
	if career.select_contract(index):
		career.save_to_disk()
		_preview_career_fighters()
		menu.refresh_ludus(career)


func _on_career_fighter_selected(index: int) -> void:
	if career.select_fighter(index):
		career.save_to_disk()
		_preview_career_fighters()
		menu.refresh_ludus(career)


func _on_career_recruit() -> void:
	var res := career.recruit_gladiator()
	if bool(res.get("ok", false)):
		career.save_to_disk()
		_preview_career_fighters()
		menu.refresh_ludus(career)


func _on_ludus_action(action_id: String) -> void:
	match action_id:
		"train_strength":
			career.train("strength")
		"train_endurance":
			career.train("endurance")
		"train_skill":
			career.train("skill")
		"rest":
			career.rest_or_heal()
		"repair":
			career.repair_gear()
		"upgrade":
			career.upgrade_gear()
	career.save_to_disk()
	menu.refresh_ludus(career)


func _preview_career_fighters() -> void:
	_apply_arena(career.current_arena_id)
	player.apply_class(career.player_kind)
	opponent.apply_class(career.opponent_kind)
	_reset_fighters()
	player.apply_career_modifiers(career.player_modifiers())
	opponent.apply_career_modifiers(career.opponent_modifiers())
	player.display_name = "You - " + career.active_fighter_display_name()
	opponent.display_name = "%s %s" % [career.opponent_rank, _class_name(career.opponent_kind)]
	hud.refresh_names()


## Puts the chosen types on the two fighters. Six types can be chosen, and
## either side may be any realistic pairing.
func _apply_chosen_types() -> void:
	var player_kind: int = menu.get_player_kind()
	var opponent_kind: int = menu.get_opponent_kind()
	player.apply_class(player_kind)
	opponent.apply_class(opponent_kind)
	player.display_name = "You - " + _class_name(player_kind)
	opponent.display_name = _class_name(opponent_kind)
	hud.refresh_names()
	# Attack buttons follow the player's gladiator type (job 20).
	touch_controls.configure_for_fighter(player)


func _class_name(kind: int) -> String:
	return Fighter.class_name_of(kind)


func _on_type_chosen(_who: String, _kind: int) -> void:
	_apply_chosen_types()
	_reset_fighters()


## Violence setting (job 6): visual only.
func _on_violence_chosen(level: int) -> void:
	blood_fx.set_level(level)
	var settings := get_node_or_null("/root/Settings")
	if settings != null and settings.violence_level != blood_fx.level:
		settings.set_violence_level(blood_fx.level)
	menu.set_violence_level(blood_fx.level)


func _on_clean_weapon_hit(impact: Vector2, away: float, damage: float, finishing: bool) -> void:
	blood_fx.on_weapon_hit(impact, away, damage, finishing)


func _reset_fighters() -> void:
	blood_fx.clear_all()
	sand_fx.clear_all()
	player.reset(PLAYER_START_X, 1)
	opponent.reset(OPPONENT_START_X, -1)


func _set_controls_enabled(on: bool) -> void:
	player_controller.enabled = on
	ai_controller.enabled = on
	touch_controls.visible = on and touch_controls.is_wanted()


func _on_fighter_died(fighter: Fighter) -> void:
	if not round_active:
		return
	round_active = false
	_set_controls_enabled(false)
	sfx.set_fight_active(false)
	var player_won := fighter != player
	# A short pause so you can see the final blow, then the result.
	await get_tree().create_timer(RESULT_DELAY).timeout
	if in_career_mode:
		var outcome := career.record_bout_result(player_won, player.health)
		legacy.load_from_disk(career.legacy_path)
		menu.set_legacy(legacy)
		menu.set_has_saved_career(CareerState.has_saved_career())
		menu.show_career_result(career, outcome)
	else:
		menu.show_result(player_won)
	round_finished.emit(player_won)

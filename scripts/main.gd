extends Node2D
const CombatSpeed = preload("res://scripts/combat_speed.gd")
const RN = preload("res://scripts/roman_names.gd")
## The "director" of the game. It connects all parts of the scene and runs
## both Quick Duel (title -> fight -> Victory / Defeat -> restart) and
## Phase 1 & 2 Career (Slave -> Free Gladiator -> Lanista + Legacy unlocks).

## Where the fighters start, symmetrically around the centre of the wide world.
const PLAYER_START_X := Arena.WORLD_CENTER_X - Arena.SPAWN_OFFSET
const OPPONENT_START_X := Arena.WORLD_CENTER_X + Arena.SPAWN_OFFSET
## Wait this long after a knock-out before showing the result.
const RESULT_DELAY := 1.2
## Default AI settings for Quick Duel (restored whenever Quick Duel starts).
const DEFAULT_AI_REACTION := CombatSpeed.AI_REACTION  ## ASSUMED: see combat_speed.gd
const DEFAULT_AI_BLOCK := 0.8

## Sent when a round ends. player_won is true for a Victory.
signal round_finished(player_won: bool)

@onready var combat_world: Node2D = $CombatWorld
@onready var player: Fighter = $CombatWorld/Player
@onready var opponent: Fighter = $CombatWorld/Opponent
@onready var player_controller: Node = $PlayerController
@onready var ai_controller: Node = $AIController
@onready var hud: CanvasLayer = $HUD
@onready var touch_controls: CanvasLayer = $TouchControls
@onready var menu: CanvasLayer = $Menu
@onready var blood_fx: BloodFx = $CombatWorld/BloodFx
@onready var sfx: Node = $Sfx
@onready var arena: Arena = $Arena
@onready var sand_fx: SandFx = $CombatWorld/SandFx

## Colour around the arena on phones (behind the touch buttons).
const STRIP_COLOR := Color(0.13, 0.09, 0.07)

var round_active := false
var in_career_mode := false
var career: CareerState = CareerState.new()
var legacy: LegacyState = LegacyState.new()

## Sprint 1: visible missio verdict scene.
var verdict_scene: VerdictScene = null
## Sprint 1: bout clock for draws (stantes missi).
const BOUT_TIME_LIMIT := 90.0   ## ASSUMED: seconds before an undecided bout is stopped by the umpire.
var bout_time := 0.0
const DRAW_BRAVERY_MIN := 0.35   ## ASSUMED: bravery both fighters need for a stantes missi ovation.
var last_verdict := ""
## Sprint 1: slot chosen for the next new career (0 = auto: first empty slot).
var new_career_slot := 0
var _pending_new_career := false

## Sprint 3 (Job 31): pre-fight ritual beat and crowd faction HUD.
var arena_ritual: ArenaRitual = null
var faction_hud: CrowdFactionHud = null
## Pairing and crowd of the bout in progress (captured at bout start).
var bout_player_kind: int = Fighter.GladiatorClass.MURMILLO
var bout_opponent_kind: int = Fighter.GladiatorClass.THRAEX
var bout_scutarii_share := 0.5
var _player_signature_seen := false


func _ready() -> void:
	# Tell every part who it works with.
	player.opponent = opponent
	opponent.opponent = player
	arena.combat_world = combat_world
	blood_fx.wide_world = true
	blood_fx.world_right = arena.world_width()
	for fighter in [player, opponent]:
		fighter.arena_left = arena.fighter_bounds().x
		fighter.arena_right = arena.fighter_bounds().y
		fighter.limit_separation = true
		fighter.position.y = Arena.FLOOR_Y
		fighter.died.connect(_on_fighter_died)
		fighter.clean_weapon_hit.connect(_on_clean_weapon_hit)
		fighter.got_hit.connect(_on_fighter_got_hit_fx.bind(fighter))
	player_controller.fighter = player
	ai_controller.fighter = opponent
	player.ai_windup_mult = 1.0
	opponent.ai_windup_mult = ai_controller.AI_ATTACK_WINDUP_MULT
	ai_controller.target = player
	hud.setup(player, opponent)
	sfx.watch(player)
	sfx.watch(opponent)
	arena.setup([player, opponent])
	sand_fx.setup([player, opponent])

	legacy = LegacyState.load_or_default()

	menu.start_pressed.connect(_on_start_button)
	menu.restart_pressed.connect(_on_start_button)
	menu.free_play_title_pressed.connect(_on_free_play_back_to_title)
	menu.career_pressed.connect(_on_career_button)
	menu.ludus_action_pressed.connect(_on_ludus_action)
	menu.career_enter_arena_pressed.connect(_on_career_enter_arena)
	menu.career_return_ludus_pressed.connect(_on_career_return_ludus)
	menu.career_new_pressed.connect(_on_career_new)
	menu.career_title_pressed.connect(_on_career_back_to_title)
	menu.career_contract_selected.connect(_on_career_contract_selected)
	menu.career_auctoramentum_signed.connect(_on_career_auctoramentum_signed)
	menu.career_fighter_selected.connect(_on_career_fighter_selected)
	menu.career_recruit_pressed.connect(_on_career_recruit)
	menu.career_promote_pressed.connect(_on_career_promote)
	menu.career_become_lanista_pressed.connect(_on_career_become_lanista)
	menu.career_continue_free_pressed.connect(_on_career_continue_free)
	menu.career_retire_free_pressed.connect(_on_career_retire_free)
	menu.type_chosen.connect(_on_type_chosen)
	menu.murmillo_options_changed.connect(_on_murmillo_options_changed)
	menu.violence_chosen.connect(_on_violence_chosen)
	# Job 27 + Job 53: saved Sound Effects and 3-tier Violence choice.
	var settings := get_node_or_null("/root/Settings")
	var initial_violence: int = blood_fx.level
	if settings != null:
		sfx.sfx_enabled = settings.sfx_enabled
		settings.sfx_changed.connect(func(on: bool) -> void: sfx.sfx_enabled = on)
		initial_violence = settings.violence_level
	_apply_violence_level(initial_violence, false)
	menu.set_legacy(legacy)
	menu.set_has_saved_career(CareerState.has_saved_career())
	menu.slot_load_requested.connect(_on_slot_load)
	menu.slot_save_requested.connect(_on_slot_save)
	menu.slot_delete_requested.connect(_on_slot_delete)
	menu.save_career_requested.connect(_on_save_career)
	menu.slots_back_to_ludus_pressed.connect(_on_slots_back_to_ludus)
	menu.arena_chosen.connect(_on_arena_chosen)
	menu.ludus_amphitheatres_requested.connect(_on_ludus_amphitheatres_requested)
	menu.cena_choice_requested.connect(_on_cena_choice)
	menu.politics_changed.connect(_on_politics_changed)

	# Sprint 3: ritual beat and faction HUD.
	arena_ritual = ArenaRitual.new()
	add_child(arena_ritual)
	faction_hud = CrowdFactionHud.new()
	add_child(faction_hud)
	for f in [player, opponent]:
		f.got_hit.connect(_on_faction_got_hit.bind(f))
		f.net_landed.connect(_on_faction_net.bind(f))
		f.died.connect(_on_faction_died.bind(f))
	_apply_chosen_types()

	# Sprint 1: verdict scene and new-career slot choice.
	verdict_scene = VerdictScene.new()
	verdict_scene.arena = arena
	add_child(verdict_scene)
	menu.slot_pick_requested.connect(_on_slot_pick)
	menu.new_career_slot_pressed.connect(_on_new_career_slot_pressed)
	menu.new_career_shown.connect(refresh_new_career_slot_text)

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
	bout_time = 0.0
	if verdict_scene != null:
		verdict_scene.stop()
	ai_controller.reaction_time = DEFAULT_AI_REACTION
	ai_controller.correct_block_chance = DEFAULT_AI_BLOCK
	_apply_arena(menu.get_selected_arena_id())
	_apply_chosen_types()
	_reset_fighters()
	menu.hide_all()
	round_active = true
	_set_controls_enabled(true)
	sfx.set_fight_active(true)
	_begin_bout_presentation(menu.get_player_kind(), menu.get_opponent_kind(),
		menu.get_selected_arena_id(), "Quick Duel", player.display_name.trim_prefix("You - "), "", HistoricalData.DEFAULT_ARENA_ID)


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
	career.start_role(chosen_role, menu.get_player_kind(), 0, menu.get_selected_era_id_for_start(), menu.get_selected_origin_id())
	legacy.record_run_started(chosen_role)
	legacy.save_to_disk(career.legacy_path)
	career.save_to_disk()
	# Sprint 1: the new career is linked to its slot once and autosaves there.
	var slot := new_career_slot
	if slot < 1:
		slot = CareerState.first_empty_slot()
	if slot >= 1:
		career.current_slot = slot
		career.autosave()
	new_career_slot = 0


## Slot a new career would use now: the chosen one, else the first empty slot.
func planned_new_career_slot() -> int:
	if new_career_slot >= 1:
		return new_career_slot
	return CareerState.first_empty_slot()


func refresh_new_career_slot_text() -> void:
	var slot := planned_new_career_slot()
	if slot < 1:
		menu.set_new_career_slot_text("All 10 slots full - choose one")
	elif CareerState.slot_occupied(slot):
		menu.set_new_career_slot_text("Autosave slot: %d (replaces old)" % slot)
	else:
		menu.set_new_career_slot_text("Autosave slot: %d (empty)" % slot)


func _on_new_career_slot_pressed() -> void:
	sfx.unlock()
	var sel := planned_new_career_slot()
	menu.show_pick_slots(sel if sel >= 1 else 1)


func _on_slot_pick(slot_index: int) -> void:
	new_career_slot = slot_index
	refresh_new_career_slot_text()
	menu.show_new_career()
	if _pending_new_career:
		_pending_new_career = false
		start_career_mode(true)


## Enters the arena for the current scheduled Capua career bout.
func start_career_bout() -> void:
	if not career.can_enter_arena():
		return
	bout_time = 0.0
	if verdict_scene != null:
		verdict_scene.stop()
	in_career_mode = true
	_apply_arena(career.current_arena_id)
	player.apply_class(career.player_kind)
	opponent.apply_class(career.opponent_kind)
	_apply_video_thraex()
	_reset_fighters()
	player.apply_career_modifiers(career.player_bout_modifiers())
	opponent.apply_career_modifiers(career.opponent_modifiers())
	var ai_prof := career.opponent_ai_profile()
	ai_controller.reaction_time = float(ai_prof["reaction_time"])
	ai_controller.correct_block_chance = float(ai_prof["correct_block_chance"])
	player.display_name = "You - " + career.active_fighter_display_name()
	opponent.display_name = career.opponent_display_name()
	hud.refresh_names()
	touch_controls.configure_for_fighter(player)
	menu.hide_all()
	round_active = true
	_set_controls_enabled(true)
	sfx.set_fight_active(true)
	_begin_bout_presentation(career.player_kind, career.opponent_kind, career.current_arena_id,
		career.current_date_label(), career.active_fighter_display_name(), career.opponent_rank, career.current_arena_id)


## Switches to the phone layout (buttons beside or below the arena).
## Sprint 3: faction banner and the skippable pompa / prolusio / probatio beat.
func _begin_bout_presentation(pk: int, ok: int, arena_id: String, _date: String, player_name: String,
		opp_rank: String, _unused: String) -> void:
	bout_player_kind = pk
	bout_opponent_kind = ok
	_player_signature_seen = false
	if in_career_mode:
		bout_scutarii_share = career.crowd_scutarii_share()
	else:
		bout_scutarii_share = FactionsRituals.crowd_scutarii_share(arena_id, 0, 1, 1)
	var venue := str(HistoricalData.get_amphitheatre(arena_id).get("name", "the arena"))
	if faction_hud != null:
		var share_pct := int(round(bout_scutarii_share * 100.0))
		faction_hud.show_matchup(FactionsRituals.matchup_banner(pk, ok),
			"Scutarii %d%% / Parmularii %d%%" % [share_pct, 100 - share_pct])
		faction_hud.set_favour_colors(player.body_color, opponent.body_color)
		var p_fac := FactionsRituals.faction_of(pk)
		var o_fac := FactionsRituals.faction_of(ok)
		var init_favour := 0.5
		if p_fac == FactionsRituals.SCUTARII and o_fac == FactionsRituals.PARMULARII:
			init_favour = bout_scutarii_share
		elif p_fac == FactionsRituals.PARMULARII and o_fac == FactionsRituals.SCUTARII:
			init_favour = 1.0 - bout_scutarii_share
		faction_hud.set_favour(init_favour, true)
	if arena_ritual != null:
		var opp_n := career.opponent_name if in_career_mode else str(menu.free_play_names()[1])
		ai_controller.configure_style(opp_n)
		# Successive Free Play bouts of the same pairing cycle through all styles.
		if not in_career_mode and _rotate_free_play_style:
			var pair_key := "%d:%d" % [pk, ok]
			var count: int = int(_free_play_bout_counts.get(pair_key, 0))
			var order: Array = load("res://scripts/ai_controller.gd").HABIT_STYLE_ORDER
			var base: int = maxi(0, order.find(ai_controller.style_id))
			ai_controller.style_id = str(order[(base + count) % order.size()])
			_free_play_bout_counts[pair_key] = count + 1
		ai_controller.reset_memory()
		var opp_style := str(ai_controller.style_announcement_label())
		var editor_n := career.editor_poster_name()
		if not in_career_mode:
			editor_n = str(RN.lanista("freeplay:editor:%d:%d" % [pk, ok]))
		arena_ritual.start(FactionsRituals.ritual_steps(editor_n, venue, player_name, pk, opp_rank, ok, opp_n, opp_style))


func _end_bout_presentation() -> void:
	if arena_ritual != null and arena_ritual.is_active():
		arena_ritual.skip()
	if faction_hud != null:
		faction_hud.hide_hud()


func _faction_shout(event: String, actor_is_player: bool) -> void:
	if faction_hud == null or not faction_hud.shown:
		return
	var r := FactionsRituals.crowd_reaction(event, actor_is_player, bout_player_kind, bout_opponent_kind, bout_scutarii_share)
	faction_hud.shout_crowd(str(r["text"]), str(r["tone"]))
	# Job 95 P4: live crowd favour swings on hits, blocks, signatures, and KOs (ASSUMED).
	var swing := 0.0
	match event:
		"hit": swing = 0.055
		"signature": swing = 0.11
		"blocked": swing = 0.04
		"ko": swing = 0.28
	var actor_fighter: Fighter = player if actor_is_player else opponent
	if actor_fighter != null:
		swing *= clampf(0.85 + 0.15 * actor_fighter.bravery, 0.80, 1.25)
	faction_hud.shift_favour(swing if actor_is_player else -swing)
	# Existing crowd recordings and arena excitement respond to big swings.
	var big_swing := event == "signature" or (event == "hit" and absf(faction_hud.crowd_favour_target - 0.5) >= 0.18)
	if sfx != null and str(r["tone"]) == "cheer" and big_swing:
		sfx.play_crowd("heavy")
	if arena != null and big_swing:
		arena.excite("heavy")


func _on_faction_got_hit(result: String, victim: Fighter) -> void:
	if not round_active:
		return
	var victim_is_player := victim == player
	var attacker: Fighter = opponent if victim_is_player else player
	if attacker != null and attacker.is_using_signature() and result != "blocked":
		_faction_shout("signature", not victim_is_player)
		return
	# A block is credited to the defender who parried.
	if result == "blocked":
		_faction_shout("blocked", victim_is_player)
	else:
		_faction_shout("hit", not victim_is_player)


func _on_faction_net(victim: Fighter) -> void:
	if round_active:
		_faction_shout("hit", victim != player)


func _on_faction_died(victim: Fighter, _bound: Fighter) -> void:
	if round_active:
		_faction_shout("ko", victim != player)
	if arena_ritual != null and arena_ritual.is_active():
		arena_ritual.skip()


func _on_cena_choice(choice: String) -> void:
	if not in_career_mode:
		return
	career.choose_cena(choice)
	career.save_to_disk()
	career.autosave()
	menu.refresh_ludus(career)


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
	# Job 95 P2: on landscape phones where side touch buttons shrink the combat
	# area vertically (~90% on iPhone 17 Pro), add matching extra zoom so
	# fighters keep the same share of the phone's screen height.
	var view_h := get_viewport().get_visible_rect().size.y
	var height_share := area.size.y / maxf(view_h, 1.0)
	var boost := 1.0
	if touch_controls.is_wanted() and height_share >= 0.78 and height_share < 0.995:
		boost = clampf(1.0 / height_share, 1.0, Arena.PHONE_ZOOM_BOOST_MAX)
	if arena != null:
		arena.set_phone_zoom_boost(boost)
		for fighter in [player, opponent]:
			if fighter != null:
				fighter.arena_left = arena.fighter_bounds().x
				fighter.arena_right = arena.fighter_bounds().y


var _free_play_bout_counts: Dictionary = {}
var _rotate_free_play_style := false

func _on_start_button() -> void:
	sfx.unlock()  # iPhone: sound may only start from inside a tap
	_rotate_free_play_style = true
	start_round()
	_rotate_free_play_style = false


func _on_career_button() -> void:
	sfx.unlock()
	# Job 24: "Start Career" on the New Career setup always begins a fresh career.
	# Older careers are reached through Main Menu > Load Career.
	# Sprint 1: if every slot is full and none was chosen, pick one first.
	if planned_new_career_slot() < 1:
		_pending_new_career = true
		menu.show_pick_slots(1)
		return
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
		_apply_arena(arena_id, false)


func _apply_arena(arena_id: String, load_live_3d_now: bool = true) -> void:
	var previous_width := arena.world_width()
	arena.set_arena(arena_id, load_live_3d_now)
	blood_fx.world_right = arena.world_width()
	for fighter in [player, opponent]:
		fighter.arena_left = arena.fighter_bounds().x
		fighter.arena_right = arena.fighter_bounds().y
	if not is_equal_approx(previous_width, arena.world_width()):
		player.position.x = arena.world_center_x() - Arena.SPAWN_OFFSET
		opponent.position.x = arena.world_center_x() + Arena.SPAWN_OFFSET
		arena.reset_camera()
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
	# Sprint 1: a career autosaved at retirement (rudis earned / circuit done)
	# returns to its promotion choice.
	if career.status == "freed" or career.status == "free_champion" or career.status == "retired":
		career.active = false
		menu.show_career_result(career, {"outcome": career.status, "opponent_name": career.opponent_display_name()})
		return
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
	refresh_era_dispatch()


## Job 56: show or refresh the hub's Acta Diurna dispatch for the current quarter.
func refresh_era_dispatch() -> void:
	var ludus: LudusScreen = menu.get_ludus_screen()
	if ludus != null and in_career_mode:
		ludus._refresh_era_dispatch(career)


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
	career.autosave()
	legacy.load_from_disk(career.legacy_path)
	menu.set_legacy(legacy)
	menu.set_has_saved_career(CareerState.has_saved_career())
	_preview_career_fighters()
	menu.show_ludus(career)


## Job 55: leave any finished Free Play bout and return to the Entry Scene.
func _on_free_play_back_to_title() -> void:
	if in_career_mode or not menu.is_result_visible():
		return
	sfx.unlock()
	if verdict_scene != null:
		verdict_scene.stop()
		verdict_scene.loser = null
		verdict_scene.victor = null
		verdict_scene.verdict = ""
		verdict_scene.verdict_revealed = false
		verdict_scene.skipped = false
		verdict_scene.time = 0.0
		verdict_scene.sub_caption = ""
		verdict_scene.draw_names = ""
		verdict_scene.queue_redraw()
	_end_bout_presentation()
	bout_time = 0.0
	last_verdict = ""
	_set_controls_enabled(false)
	_on_career_back_to_title()


func _on_career_back_to_title() -> void:
	in_career_mode = false
	round_active = false
	sfx.set_fight_active(false)
	legacy.load_from_disk(career.legacy_path)
	_apply_arena(menu.get_selected_arena_id(), false)
	_apply_chosen_types()
	_reset_fighters()
	menu.set_legacy(legacy)
	menu.set_has_saved_career(CareerState.has_saved_career())
	menu.show_title()


func _on_career_become_lanista() -> void:
	if not career.promote_to_lanista():
		return
	career.autosave()
	legacy.load_from_disk(career.legacy_path)
	menu.set_legacy(legacy)
	menu.set_has_saved_career(CareerState.has_saved_career())
	_preview_career_fighters()
	menu.show_ludus(career)


func _on_career_continue_free() -> void:
	if not career.continue_as_free_gladiator():
		return
	career.autosave()
	legacy.load_from_disk(career.legacy_path)
	menu.set_legacy(legacy)
	menu.set_has_saved_career(CareerState.has_saved_career())
	_preview_career_fighters()
	menu.show_ludus(career)


func _on_career_retire_free() -> void:
	if not career.retire_as_free_man():
		return
	career.autosave()
	legacy.load_from_disk(career.legacy_path)
	menu.set_legacy(legacy)
	menu.set_has_saved_career(CareerState.has_saved_career())
	menu.show_career_result(career, {"outcome": "retired"})


func _on_career_auctoramentum_signed(index: int) -> void:
	var res := career.sign_auctoramentum(index)
	if bool(res.get("ok", false)):
		career.save_to_disk()
		career.autosave()
		_preview_career_fighters()
		menu.refresh_ludus(career)


func _on_career_contract_selected(index: int) -> void:
	if career.select_contract(index):
		career.save_to_disk()
		career.autosave()
		_preview_career_fighters()
		menu.refresh_ludus(career)


func _on_career_fighter_selected(index: int) -> void:
	if career.select_fighter(index):
		career.save_to_disk()
		career.autosave()
		_preview_career_fighters()
		menu.refresh_ludus(career)


func _on_career_recruit() -> void:
	var res := career.recruit_gladiator()
	if bool(res.get("ok", false)):
		career.save_to_disk()
		career.autosave()
		_preview_career_fighters()
		menu.refresh_ludus(career)


func _on_ludus_action(action_id: String) -> void:
	match action_id:
		"palus_train":
			career.palus_train()
		"train_strength":
			career.train("strength")
		"train_speed":
			career.train("speed")
		"train_endurance":
			career.train("endurance")
		"train_toughness":
			career.train("toughness")
		"train_skill":
			career.train("skill")
		"rest":
			career.rest_or_heal()
		"rest_quarter":
			career.rest_quarter()
		"repair":
			career.repair_gear()
		"upgrade":
			career.upgrade_gear()
		"upgrade_ludus":
			career.upgrade_facility("ludus")
		"upgrade_infirmary":
			career.upgrade_facility("infirmary")
		"upgrade_armoury":
			career.upgrade_facility("armoury")
		"upgrade_training_tools":
			career.upgrade_facility("training_tools")
		"upgrade_kitchen":
			career.upgrade_facility("kitchen")
		"upgrade_barracks":
			career.upgrade_facility("barracks")
		"recover_ludus":
			career.recover_in_ludus()
		"work_doctor":
			career.work_as_hired_doctor()
		"buy_out_premises":
			career.buy_out_rented_premises()
		"rent_insula":
			career.rent_insula()
		"buy_domus":
			career.buy_domus()
		"move_to_bunk":
			career.move_to_bunk()
		"take_sacramentum":
			career.take_sacramentum()
		"buy_freedom_peculium":
			var bres := career.buy_freedom_with_peculium()
			if bool(bres.get("ok", false)):
				legacy.load_from_disk(career.legacy_path)
				menu.set_legacy(legacy)
				menu.show_career_result(career, bres)
				return
		"found_rented":
			if career.promote_to_lanista("rented"):
				legacy.load_from_disk(career.legacy_path)
				menu.set_legacy(legacy)
				menu.show_ludus(career)
		"found_owned":
			if career.promote_to_lanista("owned"):
				legacy.load_from_disk(career.legacy_path)
				menu.set_legacy(legacy)
				menu.show_ludus(career)
		_:
			if action_id.begins_with("drill_result:"):
				var parts := action_id.split(":")
				if parts.size() >= 3:
					career.complete_training_drill(parts[1], float(parts[2]))
			elif action_id.begins_with("sign_auctoratus:"):
				var idx_a := int(action_id.substr("sign_auctoratus:".length()))
				var sres := career.sign_auctoratus_recruit(idx_a)
				if bool(sres.get("ok", false)):
					_preview_career_fighters()
	career.save_to_disk()
	career.autosave()
	menu.refresh_ludus(career)
	refresh_era_dispatch()


## Job 106: the video-to-pixel Thraex is used in Free Play and in Career.
func _apply_video_thraex() -> void:
	player.set_video_thraex(player.gladiator_class == Fighter.GladiatorClass.THRAEX)
	opponent.set_video_thraex(opponent.gladiator_class == Fighter.GladiatorClass.THRAEX)
	player.set_video_secutor(player.gladiator_class == Fighter.GladiatorClass.SECUTOR)
	opponent.set_video_secutor(opponent.gladiator_class == Fighter.GladiatorClass.SECUTOR)
	player.set_video_retiarius(player.gladiator_class == Fighter.GladiatorClass.RETIARIUS)
	opponent.set_video_retiarius(opponent.gladiator_class == Fighter.GladiatorClass.RETIARIUS)
	player.set_video_hoplomachus(player.gladiator_class == Fighter.GladiatorClass.HOPLOMACHUS)
	opponent.set_video_hoplomachus(opponent.gladiator_class == Fighter.GladiatorClass.HOPLOMACHUS)
	player.set_video_provocator(player.gladiator_class == Fighter.GladiatorClass.PROVOCATOR)
	opponent.set_video_provocator(opponent.gladiator_class == Fighter.GladiatorClass.PROVOCATOR)


func _preview_career_fighters() -> void:
	_apply_arena(career.current_arena_id, false)
	player.apply_class(career.player_kind)
	opponent.apply_class(career.opponent_kind)
	player.set_modular_murmillo(false)
	opponent.set_modular_murmillo(false)
	_apply_video_thraex()
	_reset_fighters()
	player.apply_career_modifiers(career.player_modifiers())
	opponent.apply_career_modifiers(career.opponent_modifiers())
	player.display_name = "You - " + career.active_fighter_display_name()
	opponent.display_name = career.opponent_display_name()
	hud.refresh_names()


## Puts the chosen types on the two fighters. Six types can be chosen, and
## either side may be any realistic pairing.
func _apply_chosen_types() -> void:
	var player_kind: int = menu.get_player_kind()
	var opponent_kind: int = menu.get_opponent_kind()
	player.apply_class(player_kind)
	opponent.apply_class(opponent_kind)
	if not in_career_mode and player_kind == Fighter.GladiatorClass.MURMILLO:
		var mcfg: Dictionary = menu.get_murmillo_options()
		player.height_cm = MurmilloModular.height_cm_for(str(mcfg.get("height", "average")))
		player.body_mass_kg = MurmilloModular.weight_kg_for(str(mcfg.get("weight", "athletic")))
		var ti := clampi(int(mcfg.get("tier", 1)), 0, 3)
		player.armor_tier = ti
		player.weapon_tier = ti
		player.set_modular_murmillo(true, mcfg)
	else:
		player.set_modular_murmillo(false)
	if not in_career_mode and opponent_kind == Fighter.GladiatorClass.MURMILLO:
		opponent.set_modular_murmillo(true, MurmilloModular.default_config())
	else:
		opponent.set_modular_murmillo(false)
	_apply_video_thraex()
	var fp: Array = menu.free_play_names()
	player.display_name = "You - %s (%s)" % [str(fp[0]), _class_name(player_kind)]
	opponent.display_name = "%s (%s)" % [str(fp[1]), _class_name(opponent_kind)]
	hud.refresh_names()
	# Attack buttons follow the player's gladiator type (job 20).
	touch_controls.configure_for_fighter(player)


func _class_name(kind: int) -> String:
	return Fighter.class_name_of(kind)


func _on_type_chosen(_who: String, _kind: int) -> void:
	_apply_chosen_types()
	_reset_fighters()


func _on_murmillo_options_changed() -> void:
	if not in_career_mode:
		_apply_chosen_types()
		player.queue_redraw()


## Violence setting (Job 6 + Job 53): 3-tier visual & SFX mode (Family Friendly / Medium / Full).
func _apply_violence_level(level: int, save: bool) -> void:
	if save:
		blood_fx.set_level(level)
	else:
		var prev_persist := blood_fx.persist
		blood_fx.persist = false
		blood_fx.set_level(level)
		blood_fx.persist = prev_persist
	var lvl := blood_fx.level
	var ff := lvl == BloodFx.Level.FAMILY_FRIENDLY
	sfx.set_violence_level(lvl)
	player.set_family_friendly_sprites(ff)
	opponent.set_family_friendly_sprites(ff)
	if save:
		var settings := get_node_or_null("/root/Settings")
		if settings != null and settings.violence_level != lvl:
			settings.set_violence_level(lvl)
	menu.set_violence_level(lvl)


func _on_violence_chosen(level: int) -> void:
	_apply_violence_level(level, true)


func _on_clean_weapon_hit(impact: Vector2, away: float, damage: float, finishing: bool) -> void:
	blood_fx.on_weapon_hit(impact, away, damage, finishing)


func _on_fighter_got_hit_fx(result: String, victim: Fighter) -> void:
	if result == "blocked":
		var away := -float(victim.facing)
		if victim.opponent != null:
			away = signf(victim.position.x - victim.opponent.position.x)
			if is_zero_approx(away):
				away = -float(victim.facing)
		blood_fx.on_block_hit(victim.position + Vector2(0.0, -100.0), away)


func _reset_fighters() -> void:
	blood_fx.clear_all()
	sand_fx.clear_all()
	for fighter in [player, opponent]:
		fighter.arena_left = arena.fighter_bounds().x
		fighter.arena_right = arena.fighter_bounds().y
		fighter.limit_separation = true
	blood_fx.world_right = arena.world_width()
	player.reset(arena.world_center_x() - Arena.SPAWN_OFFSET, 1)
	opponent.reset(arena.world_center_x() + Arena.SPAWN_OFFSET, -1)
	arena.reset_camera()


func _set_controls_enabled(on: bool) -> void:
	player_controller.enabled = on
	ai_controller.enabled = on
	touch_controls.visible = on and touch_controls.is_wanted()


func _physics_process(delta: float) -> void:
	player.enforce_max_separation()
	# Sprint 1: undecided bout stopped by the umpire when time expires.
	if not round_active:
		return
	bout_time += delta
	if bout_time >= BOUT_TIME_LIMIT and not player.is_dead() and not opponent.is_dead():
		_on_bout_timeout()


## Bravery 0..1 of one fighter in this bout (damage dealt, blocks, engagement, duration).
func _bravery_of(f: Fighter) -> float:
	var bout_b := CareerState.bravery_score(f.stat_damage_dealt, f.stat_blocks, f.stat_attacks, bout_time)
	# Job 54: Bravery stat (1.0 = 100-mean) directly reinforces crowd favour & missio/stantes missi odds.
	return clampf(bout_b + (f.bravery - 1.0) * 0.25, 0.0, 1.0)


func _violence_level() -> int:
	return blood_fx.level


func _play_verdict(kind: String, defeated: Fighter, winner: Fighter, note: String = "", player_is_victor: bool = true) -> void:
	last_verdict = kind
	_end_bout_presentation()
	verdict_scene.draw_names = "%s and %s" % [RN.short_name(player.display_name), RN.short_name(opponent.display_name)]
	verdict_scene.start(kind, defeated, winner, _violence_level(), note, player_is_victor)
	await verdict_scene.finished
	verdict_scene.stop()


## Sprint 3: name the exit gate on the Quick Duel result screen.
func _show_free_play_gate(player_won: bool, kind: String) -> void:
	var outcome := "win" if player_won else kind
	var gate := FactionsRituals.exit_gate(outcome)
	if gate.is_empty():
		return
	var head := "Victory" if player_won else ("Defeat - MITTE" if kind == "mitte" else "Defeat - IUGULA")
	menu.set_result_text_override(head + "
" + str(gate["line"]))


func _on_bout_timeout() -> void:
	round_active = false
	_set_controls_enabled(false)
	sfx.set_fight_active(false)
	var both_brave := _bravery_of(player) >= DRAW_BRAVERY_MIN and _bravery_of(opponent) >= DRAW_BRAVERY_MIN
	_end_bout_presentation()
	await _play_verdict("stantes_missi" if both_brave else "draw", null, null, "", true)
	if in_career_mode:
		var outcome := career.record_draw(both_brave)
		career.autosave()
		legacy.load_from_disk(career.legacy_path)
		menu.set_legacy(legacy)
		menu.show_career_result(career, outcome)
	else:
		menu.show_result(true)
		menu.set_result_text_override("STANTES MISSI - DRAW" if both_brave else "DRAW")
	round_finished.emit(false)


func _on_fighter_died(fighter: Fighter) -> void:
	if not round_active:
		return
	blood_fx.on_knockout(fighter.position + Vector2(0.0, -90.0))
	round_active = false
	_set_controls_enabled(false)
	sfx.set_fight_active(false)
	var player_won := fighter != player
	var winner: Fighter = player if player_won else opponent
	var loser: Fighter = fighter
	# A short pause so you can see the final blow, then the verdict in the arena.
	await get_tree().create_timer(RESULT_DELAY).timeout
	var bravery := _bravery_of(loser)
	if in_career_mode:
		var variety := player.attack_variety_summary()
		career.last_bout_stats = {
			"loser_damage": loser.stat_damage_dealt,
			"loser_blocks": loser.stat_blocks,
			"loser_attacks": loser.stat_attacks,
			"loser_hp": loser.health,
			"duration": bout_time,
			"distinct_types": int(variety["distinct_types"]),
			"used_types": variety["used_types"],
			"special_finisher": bool(variety["special_finisher"]),
			"is_left_handed": player.is_left_handed,
		}
		var outcome := career.record_bout_result(player_won, player.health)
		career.autosave()
		var kind := "mitte"
		if not player_won:
			var oc := str(outcome.get("outcome", ""))
			kind = "mitte" if (oc == "missio" or oc == "missus_periit") else "iugula"
		else:
			# Job 52: a defeated opponent gets a real verdict from his bravery and
			# the crowd's faction lean (was hardcoded "mitte", so every opponent lived).
			var opp_sentiment := FactionsRituals.opponent_missio_sentiment(
				bout_player_kind, bout_opponent_kind, bout_scutarii_share)
			kind = FactionsRituals.roll_opponent_verdict(bravery, opp_sentiment)
		var note := ""
		if str(outcome.get("outcome", "")) == "missus_periit":
			note = "Spared in the arena, but he later died of his wounds in the infirmary"
		await _play_verdict(kind, loser, winner, note, player_won)
		legacy.load_from_disk(career.legacy_path)
		menu.set_legacy(legacy)
		menu.set_has_saved_career(CareerState.has_saved_career())
		menu.show_career_result(career, outcome)
	else:
		# Free Play: the verdict follows the same bravery rule (no fame), shown only.
		var chance := clampf(0.30 + 0.45 * bravery + 0.20 * 0.0, 0.15, 0.90)
		var kind_fp := "mitte" if randf() < chance else "iugula"
		await _play_verdict(kind_fp, loser, winner, "", player_won)
		winner.victory_pose = true
		menu.show_result(player_won)
		_show_free_play_gate(player_won, kind_fp)
	round_finished.emit(player_won)


## Sprint 5: persist politics changes (card, missilia, promotions, watched bouts) and refresh the Ludus.
func _on_politics_changed() -> void:
	if career.active:
		career.save_to_disk()
		career.autosave()
	legacy.load_from_disk(career.legacy_path)
	menu.set_legacy(legacy)
	if menu.is_ludus_visible():
		menu.show_ludus(career)

extends Node2D
## The "director" of the game. It connects all parts of the scene and runs
## the flow: title screen -> fight -> Victory / Defeat -> restart.

## Where the fighters start, in pixels from the left of the screen.
const PLAYER_START_X := 400.0
const OPPONENT_START_X := 880.0
## Wait this long after a knock-out before showing the result.
const RESULT_DELAY := 1.2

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

## Colour around the arena on phones (behind the touch buttons).
const STRIP_COLOR := Color(0.13, 0.09, 0.07)

var round_active := false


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

	menu.start_pressed.connect(_on_start_button)
	menu.restart_pressed.connect(_on_start_button)
	menu.type_chosen.connect(_on_type_chosen)
	menu.violence_chosen.connect(_on_violence_chosen)
	menu.set_violence_level(blood_fx.level)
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


## Starts a new duel from full health.
func start_round() -> void:
	_apply_chosen_types()
	_reset_fighters()
	menu.hide_all()
	round_active = true
	_set_controls_enabled(true)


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


## Puts the chosen types on the two fighters. Six types can be chosen, and
## either side may be any type, including a mirror match.
func _apply_chosen_types() -> void:
	var player_kind: int = menu.get_player_kind()
	var opponent_kind: int = menu.get_opponent_kind()
	player.apply_class(player_kind)
	opponent.apply_class(opponent_kind)
	player.display_name = "You - " + _class_name(player_kind)
	opponent.display_name = _class_name(opponent_kind)
	hud.refresh_names()
	# Attack buttons follow the player's gladiator type (job 20).
	touch_controls.set_attack_labels(
		player.attack_label(Fighter.AttackKind.HIGH),
		player.attack_label(Fighter.AttackKind.LOW))


func _class_name(kind: int) -> String:
	return Fighter.class_name_of(kind)


func _on_type_chosen(_who: String, _kind: int) -> void:
	_apply_chosen_types()
	_reset_fighters()


## Violence setting (job 6): visual only.
func _on_violence_chosen(level: int) -> void:
	blood_fx.set_level(level)
	menu.set_violence_level(blood_fx.level)


func _on_clean_weapon_hit(impact: Vector2, away: float, damage: float, finishing: bool) -> void:
	blood_fx.on_weapon_hit(impact, away, damage, finishing)


func _reset_fighters() -> void:
	blood_fx.clear_all()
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
	var player_won := fighter != player
	# A short pause so you can see the final blow, then the result.
	await get_tree().create_timer(RESULT_DELAY).timeout
	menu.show_result(player_won)
	round_finished.emit(player_won)

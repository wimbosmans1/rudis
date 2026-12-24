extends Node
## Turns the player's key presses (or touch buttons) into fighter actions.
##
## The actions (move_left, attack_high, ...) are defined in
## Project > Project Settings > Input Map. The touch buttons press the very
## same actions, so this script works for keyboard and touch alike.

## How long a button press is remembered while the fighter is still busy.
## This makes the controls feel less strict: press attack slightly early
## and it still happens when the previous move ends.
const BUFFER_TIME := 0.2

## The fighter this controller steers. Set by main.gd.
var fighter: Fighter
## main.gd turns this off on the title screen and after the round.
var enabled := false

var _buffered_action := ""
var _block_was_held := false
var _touch_block_was_held := false
var _buffer_timer := 0.0


func _physics_process(delta: float) -> void:
	if fighter == null:
		return
	if not enabled:
		fighter.move_input = 0.0
		fighter.wants_block = false
		_block_was_held = false
		_touch_block_was_held = false
		_buffered_action = ""
		return

	fighter.move_input = Input.get_axis("move_left", "move_right")
	var block_held := Input.is_action_pressed("block")
	# Touch only: the separate BLOCK HIGH and BLOCK LOW buttons. They have no
	# key, so the keyboard keeps working exactly as before (BLOCK, or
	# BLOCK + LOW for a low block).
	var block_high_held := Input.is_action_pressed("block_high")
	var block_low_held := Input.is_action_pressed("block_low")
	var touch_block := block_high_held or block_low_held
	fighter.wants_block = block_held or touch_block
	if touch_block:
		if block_low_held and not block_high_held:
			fighter.block_height = Fighter.AttackKind.LOW
		elif block_high_held and not block_low_held:
			fighter.block_height = Fighter.AttackKind.HIGH
		elif Input.is_action_just_pressed("block_low"):
			fighter.block_height = Fighter.AttackKind.LOW
		elif Input.is_action_just_pressed("block_high"):
			fighter.block_height = Fighter.AttackKind.HIGH
		_block_was_held = block_held
		_touch_block_was_held = true
	elif _touch_block_was_held:
		# A touch block just ended: forget any HIGH / LOW press from that time.
		_touch_block_was_held = false
		if _buffered_action != "dodge":
			_buffered_action = ""

	# Block height. While BLOCK is held, HIGH and LOW choose the height of the
	# block instead of attacking: BLOCK + HIGH = high block, BLOCK + LOW = low
	# block. BLOCK held alone is a high block. The chosen height stays until
	# the other one is pressed or BLOCK is let go.
	if block_held and not touch_block:
		if not _block_was_held:
			fighter.block_height = Fighter.AttackKind.HIGH
			# LOW already held down when BLOCK starts: low block straight away.
			if Input.is_action_pressed("attack_low") and not Input.is_action_pressed("attack_high"):
				fighter.block_height = Fighter.AttackKind.LOW
			# An attack pressed a split second before BLOCK becomes the block height.
			if _buffered_action == "attack_low":
				fighter.block_height = Fighter.AttackKind.LOW
			elif _buffered_action == "attack_high":
				fighter.block_height = Fighter.AttackKind.HIGH
			if _buffered_action != "dodge":
				_buffered_action = ""
		if Input.is_action_just_pressed("attack_high"):
			fighter.block_height = Fighter.AttackKind.HIGH
		if Input.is_action_just_pressed("attack_low"):
			fighter.block_height = Fighter.AttackKind.LOW
	_block_was_held = block_held

	# Remember the newest button press for a short moment.
	# While blocking, HIGH and LOW only change the block height (see above).
	for action in ["attack_high", "attack_low", "dodge"]:
		if Input.is_action_just_pressed(action):
			if (block_held or touch_block) and action != "dodge":
				continue
			_buffered_action = action
			_buffer_timer = BUFFER_TIME

	if _buffered_action != "":
		if _perform(_buffered_action):
			_buffered_action = ""
		else:
			_buffer_timer -= delta
			if _buffer_timer <= 0.0:
				_buffered_action = ""


## Tries the action. Returns true if the fighter actually did it.
func _perform(action: String) -> bool:
	match action:
		"attack_high":
			return fighter.try_attack(Fighter.AttackKind.HIGH)
		"attack_low":
			return fighter.try_attack(Fighter.AttackKind.LOW)
		"dodge":
			return fighter.try_dodge(fighter.move_input)
	return false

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

## HIGH and LOW pressed together (the second within this time after the first,
## while the first is still held) start the signature move.
const CHORD_TIME := 0.12

## The fighter this controller steers. Set by main.gd.
var fighter: Fighter
## main.gd turns this off on the title screen and after the round.
var enabled := false

var _buffered_action := ""
var _block_was_held := false
var _touch_block_was_held := false
var _buffer_timer := 0.0
## The attack button pressed on its own, which may still become a signature move.
var _chord_action := ""
var _chord_timer := 0.0
## True if that single attack already started (then it is changed into the move).
var _chord_started := false


func _physics_process(delta: float) -> void:
	if fighter == null:
		return
	if not enabled:
		fighter.move_input = 0.0
		fighter.wants_block = false
		_block_was_held = false
		_touch_block_was_held = false
		_buffered_action = ""
		_chord_action = ""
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
	if Input.is_action_just_pressed("dodge"):
		_buffered_action = "dodge"
		_buffer_timer = BUFFER_TIME
		_chord_action = ""

	# The dedicated signature button (touch) or key U. It cancels any chord.
	if Input.is_action_just_pressed("signature"):
		_buffered_action = "signature"
		_buffer_timer = BUFFER_TIME
		_chord_action = ""

	# HIGH and LOW. While blocking, they only change the block height.
	# A single HIGH or LOW is buffered at once, exactly as before. If the other
	# one is pressed within CHORD_TIME while the first is still held, the two
	# together become the signature move: either instead of the buffered attack,
	# or by changing the attack that just started into the signature move.
	var blocking := block_held or touch_block
	var high_just := Input.is_action_just_pressed("attack_high")
	var low_just := Input.is_action_just_pressed("attack_low")
	var high_held := Input.is_action_pressed("attack_high")
	var low_held := Input.is_action_pressed("attack_low")
	if blocking:
		_chord_action = ""
	else:
		if _chord_action != "" and _buffered_action != _chord_action \
				and fighter.state == Fighter.State.ATTACK:
			_chord_started = true
		var chord := false
		if (high_just and low_held) or (low_just and high_held):
			if _chord_action != "" or (high_just and low_just):
				chord = true
		elif _chord_action != "":
			var first_held := high_held if _chord_action == "attack_high" else low_held
			var other_just := low_just if _chord_action == "attack_high" else high_just
			if other_just and first_held:
				chord = true
		if chord:
			_chord_action = ""
			if _chord_started and fighter.state == Fighter.State.ATTACK:
				fighter.change_attack_to_signature()
				if _buffered_action != "dodge":
					_buffered_action = ""
			else:
				_buffered_action = "signature"
				_buffer_timer = BUFFER_TIME
		elif high_just or low_just:
			_chord_action = "attack_high" if high_just else "attack_low"
			_chord_timer = CHORD_TIME
			_chord_started = false
			_buffered_action = _chord_action
			_buffer_timer = BUFFER_TIME
		if _chord_action != "" and not chord:
			_chord_timer -= delta
			if _chord_timer <= 0.0:
				_chord_action = ""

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
		"signature":
			return fighter.try_signature()
	return false

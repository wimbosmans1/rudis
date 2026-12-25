extends Node
## A simple computer opponent.
##
## A few times per second it looks at the situation and picks one thing:
## defend (block or dodge) when the enemy swings, stand and recover when tired,
## attack when close enough, otherwise walk closer.
## The numbers below make it easier or harder.

## Seconds between decisions. Bigger = slower reactions = easier.
@export var reaction_time := 0.28
## Chance (0 to 1) to block when the enemy attacks.
@export_range(0.0, 1.0) var block_chance := 0.4
## Chance (0 to 1) to dodge instead when the enemy attacks.
@export_range(0.0, 1.0) var dodge_chance := 0.12
## Chance (0 to 1) to attack when in range.
@export_range(0.0, 1.0) var aggression := 0.6
## Chance (0 to 1) that a block is held at the same height as the attack.
## The rest of the time the AI blocks at the wrong height and gets hit.
@export_range(0.0, 1.0) var correct_block_chance := 0.8
## Chance (0 to 1), each decision, to throw the net when the retiarius is at
## net range and the signature move is ready. ASSUMED, chosen so it happens
## sometimes but not all the time.
@export_range(0.0, 1.0) var net_chance := 0.25
## Retiarius uses its net more readily, since the net is its main weapon (job 7, ASSUMED).
@export_range(0.0, 1.0) var retiarius_net_chance := 0.40
## Below this stamina the AI steps back to recover.
@export var tired_stamina := 30.0

## The fighter the AI steers, and the one it fights. Set by main.gd.
var fighter: Fighter
var target: Fighter
## main.gd turns this off on the title screen and after the round.
var enabled := false

var _think_timer := 0.0
var _block_timer := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _physics_process(delta: float) -> void:
	if fighter == null or target == null:
		return
	if not enabled or fighter.is_dead() or target.is_dead():
		fighter.move_input = 0.0
		fighter.wants_block = false
		return

	# Keep holding the block until the timer runs out.
	if _block_timer > 0.0:
		_block_timer -= delta
		fighter.move_input = 0.0
		fighter.wants_block = _block_timer > 0.0
		return

	_think_timer -= delta
	if _think_timer > 0.0:
		return
	_think_timer = reaction_time * _rng.randf_range(0.7, 1.3)
	_decide()


func _decide() -> void:
	var distance := fighter.distance_to_fighter(target)
	var toward := signf(target.position.x - fighter.position.x)
	fighter.wants_block = false

	# 1. Defend when the enemy swings and could reach us.
	if target.is_attacking() and distance <= target.reach + 30.0:
		var roll := _rng.randf()
		if roll < block_chance:
			_block_timer = _rng.randf_range(0.35, 0.6)
			fighter.wants_block = true
			fighter.block_height = _pick_block_height()
			fighter.move_input = 0.0
			return
		if roll < block_chance + dodge_chance and fighter.try_dodge(0.0):
			return

	# 2. Tired: stand in the stance and let stamina refill.
	# (Stepping now costs stamina, so stepping back would not help recovery.)
	if fighter.stamina < tired_stamina:
		fighter.move_input = 0.0
		return

	# 2b. Retiarius: sometimes throw the net from a little distance, when
	# the opponent is not rolling and the signature move is ready.
	if fighter.gladiator_class == Fighter.GladiatorClass.RETIARIUS \
			and fighter.signature_cooldown_left() <= 0.0 \
			and fighter.stamina >= fighter.action_cost(Fighter.SIGNATURE_COST) \
			and distance > fighter.reach * 0.7 and distance <= 300.0 \
			and target.state != Fighter.State.DODGE \
			and _rng.randf() < retiarius_net_chance:
		fighter.move_input = 0.0
		if fighter.try_signature():
			return

	# 2c. Other types: sometimes use their own signature move when close enough
	# to reach with it (murmillo and secutor shield rush, thraex curved cut,
	# hoplomachus spear thrust, provocator shield bash).
	if fighter.gladiator_class != Fighter.GladiatorClass.RETIARIUS \
			and fighter.signature_cooldown_left() <= 0.0 \
			and fighter.stamina >= fighter.action_cost(Fighter.SIGNATURE_COST) \
			and distance <= _signature_range() \
			and target.state != Fighter.State.DODGE \
			and _rng.randf() < net_chance:
		fighter.move_input = 0.0
		if fighter.try_signature():
			return

	# 2d. Backed against the arena wall: stepping further back goes nowhere,
	# so roll past the opponent to get room again (job 7, ASSUMED).
	if _backed_to_wall(toward) and distance <= fighter.reach + 40.0:
		if fighter.try_dodge(toward):
			return

	# 3. Close enough: maybe attack, otherwise wait or step back a little.
	if distance <= fighter.reach * 0.95:
		fighter.move_input = 0.0
		# Hoplomachus: up close his spear is clumsy, so he steps back to spear
		# distance more often (job 17). With the backup sword (job 20) he only
		# backs off when the sword cannot reach yet.
		var keep_chance := 0.3
		var sword_reach := fighter.attack_reach(Fighter.AttackKind.LOW)
		if fighter.gladiator_class == Fighter.GladiatorClass.HOPLOMACHUS \
				and distance <= Fighter.SPEAR_CLOSE_GAP + 15.0 \
				and distance > sword_reach:
			keep_chance = 0.7
		if distance < fighter.reach * 0.6 and _rng.randf() < keep_chance:
			fighter.move_input = -toward  # keep some distance (long weapon)
		elif _rng.randf() < aggression:
			fighter.try_attack(_pick_attack(distance))
		return

	# 4. Too far away: walk closer.
	fighter.move_input = toward


## How far away the AI may start its signature move. The shield rush covers
## ground, so it may start further away; the others need to be in reach.
func _signature_range() -> float:
	match fighter.signature_kind():
		Fighter.Signature.CHARGE:
			return 180.0
		Fighter.Signature.SPEAR_THRUST:
			return fighter.reach + Fighter.THRUST_EXTRA_REACH
		Fighter.Signature.SHIELD_BASH:
			return 125.0
		_:
			return fighter.reach


## Chooses the height of a block: usually the height of the enemy's attack,
## but sometimes the wrong one, so the player can punish a wrong block.
func _pick_block_height() -> Fighter.AttackKind:
	var height := target.current_attack()
	if _rng.randf() >= correct_block_chance:
		height = Fighter.AttackKind.LOW if height == Fighter.AttackKind.HIGH else Fighter.AttackKind.HIGH
	return height


## True when this fighter stands at the arena edge behind it, so a back-step
## cannot make room.
func _backed_to_wall(toward: float) -> bool:
	var behind := fighter.position.x - toward * 60.0
	return behind < fighter.arena_left or behind > fighter.arena_right


## Picks the attack slot for the current distance (job 20).
## Hoplomachus: SPEAR at spear range, SWORD once the opponent is inside the
## sword's reach. Retiarius: JAB at trident range, DAGGER when the opponent is within dagger reach,
## which is also when a tangled opponent can be finished up close.
## Other types keep the old even mix of the high and low slot.
func _pick_attack(distance: float) -> Fighter.AttackKind:
	var low_reach := fighter.attack_reach(Fighter.AttackKind.LOW)
	if fighter.gladiator_class == Fighter.GladiatorClass.HOPLOMACHUS:
		if distance <= low_reach:
			return Fighter.AttackKind.LOW
		return Fighter.AttackKind.HIGH
	if fighter.gladiator_class == Fighter.GladiatorClass.RETIARIUS:
		if distance <= low_reach:
			return Fighter.AttackKind.LOW
		return Fighter.AttackKind.HIGH
	return Fighter.AttackKind.HIGH if _rng.randf() < 0.5 else Fighter.AttackKind.LOW

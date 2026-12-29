extends Node
## Computer opponent driven by Layer 3 fighting style doctrines
## (Fighter.STYLE_DOCTRINES).

@export var reaction_time := 0.28
@export_range(0.0, 1.0) var correct_block_chance := 0.8
@export var tired_stamina := 30.0

var fighter: Fighter
var target: Fighter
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
	var doc: Dictionary = Fighter.style_doctrine(fighter.gladiator_class)
	var block_chance: float = float(doc["block_chance"])
	var dodge_chance: float = float(doc["dodge_chance"])
	# Heavy scutum types cannot roll: their dodge share goes to blocking instead.
	if not fighter.can_roll():
		block_chance = minf(1.0, block_chance + dodge_chance)
		dodge_chance = 0.0
	var aggression: float = float(doc["aggression"])
	var sig_chance: float = float(doc["signature_chance"])
	var pref_min: float = float(doc["preferred_min_dist"])
	var kite_chance: float = float(doc["kite_chance"])
	var tangle_rush: bool = bool(doc["tangle_rush"])
	var pursue_fresh: bool = bool(doc["pursue_when_fresh"])
	fighter.wants_block = false

	# 0. Sprint 1: caught in the net. Defend when the enemy swings, otherwise
	# strike / cut the net (any attack cuts it) until free after 3 cuts.
	if fighter.is_tangled():
		if target.is_attacking() and distance <= target.attack_reach(target.current_attack()) + 30.0 \
				and _rng.randf() < maxf(block_chance, 0.5):
			_block_timer = _rng.randf_range(0.35, 0.55)
			fighter.wants_block = true
			fighter.block_height = _pick_block_height()
			fighter.move_input = 0.0
			return
		fighter.move_input = 0.0
		fighter.try_cut_net()
		return

	# 1. Defend when the enemy swings and could reach us.
	# Unshielded styles (Retiarius) strongly prefer rolling/dodging over blocking.
	if target.is_attacking() and distance <= target.attack_reach(target.current_attack()) + 30.0:
		var roll := _rng.randf()
		if dodge_chance > block_chance:
			# Job 95 P4: BACK STEP always moves away from the opponent, so never
			# trigger it when backed against the arena wall (would step into the wall).
			if roll < dodge_chance and not _backed_to_wall(toward):
				if fighter.try_dodge(-toward):
					return
			if roll < dodge_chance + block_chance:
				_block_timer = _rng.randf_range(0.35, 0.55)
				fighter.wants_block = true
				fighter.block_height = _pick_block_height()
				fighter.move_input = 0.0
				return
		else:
			if roll < block_chance:
				_block_timer = _rng.randf_range(0.35, 0.6)
				fighter.wants_block = true
				fighter.block_height = _pick_block_height()
				fighter.move_input = 0.0
				return
			if roll < block_chance + dodge_chance and not _backed_to_wall(toward) and fighter.try_dodge(0.0):
				return

	# 2. Tired: stand in stance and let stamina refill.
	if fighter.stamina < tired_stamina:
		fighter.move_input = 0.0
		return

	# 2a. Retiarius tangle finish: when the opponent is tangled in the net,
	# press in immediately to finish with DAGGER (or JAB if still at trident range).
	if tangle_rush and target.is_tangled():
		var dagger_reach := fighter.attack_reach(Fighter.AttackKind.LOW)
		if distance <= dagger_reach:
			fighter.move_input = 0.0
			fighter.try_attack(Fighter.AttackKind.LOW)
			return
		if distance <= fighter.reach * 0.96 and _rng.randf() < 0.55:
			fighter.move_input = 0.0
			fighter.try_attack(Fighter.AttackKind.HIGH)
			return
		fighter.move_input = toward
		return

	# 2b. Retiarius net throw from mid/long range. Skip a guard that is already up:
	# a raised shield turns the net aside (Layer 3, ASSUMED tactic).
	if fighter.signature_kind() == Fighter.Signature.NET 			and fighter.signature_cooldown_left() <= 0.0 			and fighter.stamina >= fighter.action_cost(Fighter.SIGNATURE_COST) 			and distance > fighter.reach * 0.72 and distance <= 410.0 			and target.state != Fighter.State.DODGE 			and not target.is_tangled() 			and not target.is_blocking() 			and _rng.randf() < sig_chance:
		fighter.move_input = 0.0
		if fighter.try_signature():
			return

	# 2c. Other types: use signature move when in range.
	if fighter.signature_kind() != Fighter.Signature.NET 			and fighter.signature_cooldown_left() <= 0.0 			and fighter.stamina >= fighter.action_cost(Fighter.SIGNATURE_COST) 			and distance <= _signature_range() 			and target.state != Fighter.State.DODGE 			and _rng.randf() < sig_chance:
		fighter.move_input = 0.0
		if fighter.try_signature():
			return

	# 2d. Job 95 P4: backed against the arena wall. BACK STEP cannot cross past
	# the opponent, so fight forward or hold guard instead of trapping into the wall.
	if _backed_to_wall(toward) and distance <= fighter.reach + 40.0:
		if target.is_attacking() and _rng.randf() < maxf(block_chance, 0.35):
			_block_timer = _rng.randf_range(0.30, 0.50)
			fighter.wants_block = true
			fighter.block_height = _pick_block_height()
			fighter.move_input = 0.0
			return
		if distance <= fighter.reach * 0.96 and _rng.randf() < maxf(aggression, 0.70):
			fighter.move_input = 0.0
			fighter.try_attack(_pick_attack(distance, doc))
			return
		fighter.move_input = toward
		return

	# 3. Close enough: attack, kite to preferred range, or press in.
	if distance <= fighter.reach * 0.96:
		fighter.move_input = 0.0
		# Distance fighters (Retiarius, Hoplomachus) back-step when crowded inside
		# their preferred range (unless Hoplomachus is already in backup sword range).
		if pref_min > 0.0 and distance < pref_min:
			var low_reach := fighter.attack_reach(Fighter.AttackKind.LOW)
			var should_kite := true
			if fighter.gladiator_class == Fighter.GladiatorClass.HOPLOMACHUS and distance <= low_reach:
				should_kite = false
			if should_kite and not _backed_to_wall(toward) and _rng.randf() < kite_chance:
				fighter.move_input = -toward
				return
		# Secutor pursuit: press forward aggressively while fresh until inside strike reach.
		if pursue_fresh and fighter.stamina >= 35.0 and distance > fighter.reach * 0.94:
			fighter.move_input = toward
			return
		if distance < fighter.reach * 0.78 and not pursue_fresh and _rng.randf() < kite_chance * 0.6:
			fighter.move_input = -toward
		elif _rng.randf() < aggression:
			fighter.try_attack(_pick_attack(distance, doc))
		return

	# 4. Too far away: walk closer.
	fighter.move_input = toward


func _signature_range() -> float:
	match fighter.signature_kind():
		Fighter.Signature.CHARGE:
			return 285.0  # ASSUMED: Job 86 Option 3 scale
		Fighter.Signature.SPEAR_THRUST:
			return fighter.reach + Fighter.THRUST_EXTRA_REACH
		Fighter.Signature.SHIELD_BASH:
			return 228.0  # ASSUMED: Job 86 Option 3 scale
		_:
			return fighter.reach


func _pick_block_height() -> Fighter.AttackKind:
	var height := target.current_attack()
	if _rng.randf() >= correct_block_chance:
		height = Fighter.AttackKind.LOW if height == Fighter.AttackKind.HIGH else Fighter.AttackKind.HIGH
	return height


func _backed_to_wall(toward: float) -> bool:
	var behind := fighter.position.x - toward * 60.0
	return behind < fighter.arena_left or behind > fighter.arena_right


func _pick_attack(distance: float, doc: Dictionary) -> Fighter.AttackKind:
	var low_reach := fighter.attack_reach(Fighter.AttackKind.LOW)
	if fighter.gladiator_class == Fighter.GladiatorClass.HOPLOMACHUS:
		return Fighter.AttackKind.LOW if distance <= low_reach else Fighter.AttackKind.HIGH
	if fighter.gladiator_class == Fighter.GladiatorClass.RETIARIUS:
		return Fighter.AttackKind.LOW if distance <= low_reach else Fighter.AttackKind.HIGH
	var high_bias: float = float(doc.get("high_attack_bias", 0.5))
	return Fighter.AttackKind.HIGH if _rng.randf() < high_bias else Fighter.AttackKind.LOW

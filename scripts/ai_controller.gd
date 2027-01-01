extends Node
const CombatSpeed = preload("res://scripts/combat_speed.gd")
## Computer opponent driven by Layer 3 fighting style doctrines
## (Fighter.STYLE_DOCTRINES) plus Job 96 Part 3 personal behaviour habits,
## punish awareness, and readable adaptation to repeated player patterns.

@export var reaction_time := CombatSpeed.AI_REACTION  ## ASSUMED: see combat_speed.gd
const AI_ATTACK_WINDUP_MULT := CombatSpeed.AI_ATTACK_WINDUP  ## ASSUMED: see combat_speed.gd
@export_range(0.0, 1.0) var correct_block_chance := 0.8
@export var tired_stamina := 30.0

# Job 96 Part 3 / review: opponent behaviour styles (English + Latin) with distinct,
# visible behaviour patterns (all ASSUMED). Behaviour is chosen by style, not by
# small probability nudges.
const HABIT_STYLES := {
	"rusher": {
		"english": "Aggressive Rusher",
		"latin": "Impetuosus",
	},
	"counter": {
		"english": "Patient Counter-Fighter",
		"latin": "Cautus",
	},
	"keeper": {
		"english": "Distance Keeper",
		"latin": "Longinquus",
	},
	"brawler": {
		"english": "Heavy Brawler",
		"latin": "Robustus",
	},
}
const NEUTRAL_HABIT := {
	"english": "Balanced Fighter",
	"latin": "Aequus",
}
const HABIT_STYLE_ORDER := ["rusher", "counter", "keeper", "brawler"]
# Style behaviour tuning (all ASSUMED).
const RUSHER_ATTACK_CHANCE := 0.92     ## ASSUMED: rusher attacks almost every decision in reach.
const RUSHER_LUNGE_REACH := 1.22       ## ASSUMED: rusher starts lunging attacks from just outside reach.
const COUNTER_GUARD_CHANCE := 0.62    ## ASSUMED: counter-fighter holds guard while waiting in reach.
const COUNTER_GUARD_S := 0.55         ## ASSUMED: guard hold duration while baiting.
const COUNTER_ATTACK_CHANCE := 0.22   ## ASSUMED: counter-fighter rarely attacks first.
const COUNTER_PUNISH_BONUS := 0.25    ## ASSUMED: counter-fighter punishes openings more reliably.
const KEEPER_TIP_FRAC := 0.94         ## ASSUMED: keeper holds just inside the tip of its own reach.
const KEEPER_STEP_OUT_FRAC := 0.80    ## ASSUMED: keeper steps out when the opponent gets closer than this.
const KEEPER_STEP_OUT_CHANCE := 0.85  ## ASSUMED
const KEEPER_ATTACK_CHANCE := 0.70    ## ASSUMED: keeper attacks from its tip range.
const BRAWLER_SIG_CHANCE := 0.50      ## ASSUMED: brawler still favours its signature, but mixes in normal attacks.
const BRAWLER_HIGH_BIAS := 0.85       ## ASSUMED: brawler favours the stronger HIGH attack (14 vs 9 damage).
const BRAWLER_ATTACK_CHANCE := 0.80   ## ASSUMED
const HABIT_MEMORY_SIZE := 6          ## ASSUMED: sliding window of recent target attacks/blocks remembered.
const HABIT_REPEAT_THRESHOLD := 4     ## ASSUMED: repeated height count (out of 6) that triggers adaptation.
const HABIT_STREAK_THRESHOLD := 3     ## ASSUMED: consecutive same-height attacks that trigger adaptation.
const HABIT_BLOCK_BONUS_MAX := 0.22   ## ASSUMED: max extra block-height accuracy vs repeated height (scaled by mastery).
const HABIT_MIXUP_SHIFT_MAX := 0.60   ## ASSUMED (Job 96 review): max attack-height shift away from a repeatedly blocked line (scaled by mastery).
const HABIT_DEFENCE_BONUS_MAX := 0.45 ## ASSUMED (Job 96 review): max extra chance to block/evade a repeated attack height (scaled by mastery).
const HABIT_DEFENCE_CAP := 0.90       ## ASSUMED (Job 96 review): defence chance cap so a repeating player can still land hits.
const HABIT_BLOCK_CAP := 0.94         ## ASSUMED: never 100% unbeatable even for champions.

var fighter: Fighter
var target: Fighter
var enabled := false
var style_id := ""

var _think_timer := 0.0
var _block_timer := 0.0
var _rng := RandomNumberGenerator.new()
var _recent_target_attacks: Array[int] = []
var _recent_target_blocks: Array[int] = []
var _target_was_attacking := false
var _last_seen_target_blocks := 0


func _ready() -> void:
	_rng.randomize()


static func _stable_name_jitter(fighter_name: String, key: String) -> float:
	if fighter_name.is_empty():
		return 0.0
	var s := fighter_name + ":" + key
	var h := 2166136261
	for i in s.length():
		h = int(((h ^ s.unicode_at(i)) * 16777619) & 0x7FFFFFFF)
	return float(h % 1000) / 1000.0 * 0.14


## Job 96 review: style comes from a stable hash of the opponent's name, spread
## evenly over the four styles, so Free Play opponents (whose class stats are
## fixed) really vary across styles, while a given name always fights the same way.
static func derive_style_id(_f: Fighter, fighter_name: String = "") -> String:
	var key := fighter_name
	if key.is_empty() and _f != null:
		key = "class:%d" % int(_f.gladiator_class)
	var h := 2166136261
	for i in key.length():
		h = int(((h ^ key.unicode_at(i)) * 16777619) & 0x7FFFFFFF)
	return HABIT_STYLE_ORDER[h % HABIT_STYLE_ORDER.size()]


func configure_style(fighter_name: String = "") -> String:
	style_id = derive_style_id(fighter, fighter_name)
	return style_id


func style_info() -> Dictionary:
	if not HABIT_STYLES.has(style_id):
		return NEUTRAL_HABIT
	return HABIT_STYLES[style_id]


func style_announcement_label() -> String:
	var info := style_info()
	return "%s (%s)" % [str(info["english"]), str(info["latin"])]


func reset_memory() -> void:
	_recent_target_attacks.clear()
	_recent_target_blocks.clear()
	_target_was_attacking = false
	_last_seen_target_blocks = target.stat_blocks if target != null else 0


## Maps AI reaction_time + fighter skill into a fair mastery scalar [0.25..0.85]:
## novices (~0.36 s) punish and adapt lightly; champions (~0.22 s) punish sharply.
func _mastery_factor() -> float:
	var react_norm := clampf((0.40 - reaction_time) / 0.22, 0.0, 1.0)
	var skill_bonus := clampf((fighter.skill - 1.0) * 0.35, -0.10, 0.18) if fighter != null else 0.0
	return clampf(0.26 + react_norm * 0.54 + skill_bonus, 0.24, 0.85)


func _observe_target() -> void:
	if target == null:
		return
	var attacking_now := target.state == Fighter.State.ATTACK
	if attacking_now and not _target_was_attacking:
		_recent_target_attacks.append(int(target.current_attack()))
		if _recent_target_attacks.size() > HABIT_MEMORY_SIZE:
			_recent_target_attacks.pop_front()
	_target_was_attacking = attacking_now

	if target.stat_blocks > _last_seen_target_blocks:
		_last_seen_target_blocks = target.stat_blocks
		# Job 96 review: remember which attack line the opponent's guard stopped (works for
		# light types whose single defence button covers both heights).
		var stopped := int(fighter.current_attack()) if fighter.state == Fighter.State.ATTACK else int(target.block_height)
		_recent_target_blocks.append(stopped)
		if _recent_target_blocks.size() > HABIT_MEMORY_SIZE:
			_recent_target_blocks.pop_front()


func _physics_process(delta: float) -> void:
	if fighter == null or target == null:
		return
	if enabled and fighter.ai_windup_mult < AI_ATTACK_WINDUP_MULT:
		fighter.ai_windup_mult = AI_ATTACK_WINDUP_MULT
	if not enabled or fighter.is_dead() or target.is_dead():
		fighter.move_input = 0.0
		fighter.wants_block = false
		return

	_observe_target()

	if _block_timer > 0.0:
		# After feeling a blow land on the shield, wake up after a brief human-like
		# reaction delay so a counter-strike can be considered (no frame-0 input reading).
		if fighter.has_counter_window():
			_block_timer = minf(_block_timer, maxf(reaction_time * 0.45, 0.09))
		_block_timer -= delta
		fighter.move_input = 0.0
		fighter.wants_block = _block_timer > 0.0
		if _block_timer <= 0.0 and fighter.has_counter_window():
			_think_timer = 0.0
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
	var style := style_id if HABIT_STYLES.has(style_id) else ""
	var block_chance: float = clampf(float(doc["block_chance"]), 0.12, 0.88)
	var dodge_chance: float = float(doc["dodge_chance"])
	# Heavy scutum types cannot roll: their dodge share goes to blocking instead.
	if not fighter.can_roll():
		block_chance = minf(1.0, block_chance + dodge_chance)
		dodge_chance = 0.0
	var aggression: float = clampf(float(doc["aggression"]), 0.25, 0.92)
	var sig_chance: float = clampf(float(doc["signature_chance"]), 0.05, 0.55)
	var pref_min: float = maxf(0.0, float(doc["preferred_min_dist"]))
	var kite_chance: float = clampf(float(doc["kite_chance"]), 0.0, 0.88)
	var punish_bias := COUNTER_PUNISH_BONUS if style == "counter" else 0.0
	# Job 96 review: style behaviour patterns.
	if style == "rusher":
		aggression = RUSHER_ATTACK_CHANCE
		kite_chance = 0.0
	elif style == "counter":
		aggression = minf(aggression, COUNTER_ATTACK_CHANCE)
		block_chance = minf(0.88, block_chance + 0.15)
	elif style == "keeper":
		aggression = KEEPER_ATTACK_CHANCE
	elif style == "brawler":
		aggression = BRAWLER_ATTACK_CHANCE
		sig_chance = BRAWLER_SIG_CHANCE
		kite_chance = 0.0
	# Habit adaptation: defend / evade more against a repeated attack height (all classes).
	var habit_def := _habit_defence_bonus()
	if habit_def > 0.0:
		block_chance = minf(HABIT_DEFENCE_CAP, block_chance + habit_def)
		if dodge_chance > 0.0:
			dodge_chance = minf(HABIT_DEFENCE_CAP, dodge_chance + habit_def)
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

	# 0b. Job 96 Part 3: punish openings (counter straight after a block, or
	# opponent visibly off-balance in whiff/rebound recovery). Mastery-scaled so
	# novices rarely punish while champions capitalize cleanly.
	var mastery := _mastery_factor()
	if fighter.stamina >= 12.0:
		if fighter.has_counter_window() and distance <= fighter.reach * 1.02:
			if _rng.randf() < clampf(mastery + punish_bias, 0.20, 0.86):
				fighter.move_input = 0.0
				if fighter.try_attack(_pick_punish_attack(distance)):
					return
		elif target.is_in_punish_recovery() and target.recovery_time_left() >= 0.16:
			var punish_prob := clampf(mastery + punish_bias, 0.18, 0.84)
			if distance <= fighter.reach * 1.02:
				if _rng.randf() < punish_prob:
					fighter.move_input = 0.0
					if fighter.try_attack(_pick_punish_attack(distance)):
						return
			elif distance <= fighter.reach + 42.0 and _rng.randf() < punish_prob * 0.7:
				fighter.move_input = toward
				return

	# 1. Defend when the enemy swings and could reach us.
	# Unshielded styles (Retiarius) strongly prefer rolling/dodging over blocking.
	var threat_reach := _target_threat_reach()
	if target.is_attacking() and not target.is_in_punish_recovery() \
			and distance <= threat_reach:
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
	if fighter.signature_kind() == Fighter.Signature.NET \
			and fighter.signature_cooldown_left() <= 0.0 \
			and fighter.stamina >= fighter.action_cost(Fighter.SIGNATURE_COST) \
			and distance > fighter.reach * 0.72 and distance <= 410.0 \
			and target.state != Fighter.State.DODGE \
			and not target.is_tangled() \
			and not target.is_blocking() \
			and _rng.randf() < sig_chance:
		fighter.move_input = 0.0
		if fighter.try_signature():
			return

	# 2c. Other types: use signature move when in range.
	if fighter.signature_kind() != Fighter.Signature.NET \
			and fighter.signature_cooldown_left() <= 0.0 \
			and fighter.stamina >= fighter.action_cost(Fighter.SIGNATURE_COST) \
			and distance <= _signature_range() \
			and target.state != Fighter.State.DODGE \
			and _rng.randf() < sig_chance:
		fighter.move_input = 0.0
		if fighter.try_signature():
			return

	# 2d. Job 95 P4: backed against the arena wall. BACK STEP cannot cross past
	# the opponent, so fight forward or hold guard instead of trapping into the wall.
	if _backed_to_wall(toward) and distance <= fighter.reach + 40.0:
		if target.is_attacking() and not target.is_in_punish_recovery() and _rng.randf() < maxf(block_chance, 0.35):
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

	# 2e. Job 96 review: style movement patterns outside / around striking range.
	var own_reach := fighter.reach
	if style == "keeper":
		# Hold near the tip of its own reach; step out when crowded.
		if distance < own_reach * KEEPER_STEP_OUT_FRAC and not _backed_to_wall(toward) \
				and _rng.randf() < KEEPER_STEP_OUT_CHANCE:
			fighter.move_input = -toward
			return
		if distance > own_reach * 1.04:
			fighter.move_input = toward
			return
	elif style == "counter" and distance <= own_reach * 1.15 and distance > own_reach * 0.70:
		# Wait in guard and bait: hold the guard, rarely start an attack.
		if _rng.randf() < COUNTER_GUARD_CHANCE:
			_block_timer = COUNTER_GUARD_S
			fighter.wants_block = true
			fighter.block_height = _pick_block_height()
			fighter.move_input = 0.0
			return
	elif style == "rusher" and distance > own_reach * 0.96 and distance <= own_reach * RUSHER_LUNGE_REACH \
			and fighter.stamina >= 20.0 and _rng.randf() < 0.55:
		# Rusher lunges in with an attack from just outside reach.
		fighter.move_input = 0.0
		if fighter.try_attack(_pick_attack(distance, doc)):
			return

	# 3. Close enough: attack, kite to preferred range, or press in.
	if distance <= fighter.reach * 0.96:
		fighter.move_input = 0.0
		if style == "counter" and _rng.randf() < COUNTER_GUARD_CHANCE:
			# Counter-fighter waits in guard inside reach too, baiting the opponent's attack.
			_block_timer = COUNTER_GUARD_S
			fighter.wants_block = true
			fighter.block_height = _pick_block_height()
			return
		# Distance fighters (Retiarius, Hoplomachus) back-step when crowded inside
		# their preferred range (unless Hoplomachus is already in backup sword range).
		if style == "rusher":
			pref_min = 0.0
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


func _target_threat_reach() -> float:
	if target.is_using_signature():
		match target.signature_kind():
			Fighter.Signature.CHARGE:
				return 300.0  # ASSUMED: detect incoming charge/pursuit rush
			Fighter.Signature.SPEAR_THRUST:
				return target.reach + Fighter.THRUST_EXTRA_REACH + 24.0
			Fighter.Signature.SHIELD_BASH:
				return 245.0
			_:
				return target.reach + 30.0
	return target.attack_reach(target.current_attack()) + 30.0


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


func _target_repeats_height(kind: Fighter.AttackKind) -> bool:
	var k := int(kind)
	var count := 0
	for a in _recent_target_attacks:
		if a == k:
			count += 1
	if count >= HABIT_REPEAT_THRESHOLD:
		return true
	var n := _recent_target_attacks.size()
	if n >= HABIT_STREAK_THRESHOLD:
		var streak := true
		for i in range(n - HABIT_STREAK_THRESHOLD, n):
			if _recent_target_attacks[i] != k:
				streak = false
				break
		if streak:
			return true
	return false


func _habit_defence_bonus() -> float:
	if target == null or not target.is_attacking():
		return 0.0
	if not _target_repeats_height(target.current_attack()):
		return 0.0
	return HABIT_DEFENCE_BONUS_MAX * _mastery_factor()


func _effective_block_accuracy(incoming: Fighter.AttackKind) -> float:
	var acc := correct_block_chance
	if _target_repeats_height(incoming):
		acc = minf(HABIT_BLOCK_CAP, acc + HABIT_BLOCK_BONUS_MAX * _mastery_factor())
	return acc


func _pick_block_height() -> Fighter.AttackKind:
	var height := target.current_attack()
	if _rng.randf() >= _effective_block_accuracy(height):
		height = Fighter.AttackKind.LOW if height == Fighter.AttackKind.HIGH else Fighter.AttackKind.HIGH
	return height


func _backed_to_wall(toward: float) -> bool:
	var behind := fighter.position.x - toward * 60.0
	return behind < fighter.arena_left or behind > fighter.arena_right


func _pick_punish_attack(distance: float) -> Fighter.AttackKind:
	var low_reach := fighter.attack_reach(Fighter.AttackKind.LOW)
	if (fighter.gladiator_class == Fighter.GladiatorClass.HOPLOMACHUS or fighter.gladiator_class == Fighter.GladiatorClass.RETIARIUS) and distance <= low_reach:
		return Fighter.AttackKind.LOW
	# High attacks have the shortest wind-up so they reliably fit inside the punish window.
	return Fighter.AttackKind.HIGH


func _blocked_line_shift() -> float:
	## Returns >0 if the opponent keeps stopping our HIGH attacks (switch to LOW),
	## <0 if it keeps stopping our LOW attacks (switch to HIGH), 0 otherwise.
	var hi := 0
	var lo := 0
	for b in _recent_target_blocks:
		if b == int(Fighter.AttackKind.HIGH):
			hi += 1
		else:
			lo += 1
	var recent: int = _recent_target_blocks[-1] if not _recent_target_blocks.is_empty() else -1
	if hi >= 2 and hi > lo and recent == int(Fighter.AttackKind.HIGH):
		return 1.0
	if lo >= 2 and lo > hi and recent == int(Fighter.AttackKind.LOW):
		return -1.0
	return 0.0


func _pick_attack(distance: float, doc: Dictionary) -> Fighter.AttackKind:
	var low_reach := fighter.attack_reach(Fighter.AttackKind.LOW)
	var high_bias: float = float(doc.get("high_attack_bias", 0.5))
	if fighter.gladiator_class == Fighter.GladiatorClass.HOPLOMACHUS \
			or fighter.gladiator_class == Fighter.GladiatorClass.RETIARIUS:
		high_bias = 0.0 if distance <= low_reach else 1.0
	if style_id == "brawler":
		high_bias = maxf(high_bias, BRAWLER_HIGH_BIAS) if high_bias < 1.0 else high_bias
		if high_bias == 0.0 and distance > low_reach:
			high_bias = BRAWLER_HIGH_BIAS
	# Job 96 review: switch the attack line away from a line the opponent keeps blocking.
	var dir := _blocked_line_shift()
	if dir != 0.0:
		var shift := HABIT_MIXUP_SHIFT_MAX * _mastery_factor()
		high_bias = clampf(high_bias - dir * shift, 0.08, 0.92)
		# Spear / trident users: the LOW backup weapon only reaches up close.
		if (fighter.gladiator_class == Fighter.GladiatorClass.HOPLOMACHUS \
				or fighter.gladiator_class == Fighter.GladiatorClass.RETIARIUS) and distance > low_reach:
			high_bias = 1.0
	return Fighter.AttackKind.HIGH if _rng.randf() < high_bias else Fighter.AttackKind.LOW

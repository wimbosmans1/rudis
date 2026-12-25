class_name CareerState
extends RefCounted
## Phase 1 (Job 9): One slave's life in Capua (~73-70 BC) — management between
## fights, realistic Roman pairings, Layer 1 training, Layer 2 gear durability
## & upgrades (Job 18), missio / permadeath, and earning the Rudis.
##
## Historical anchors:
## - Capua in Campania was the premier gladiator-school (ludus) centre of late
##   Republican Rome (73-70 BC).
## - Slaves could hold modest personal savings (peculium) from arena purses.
## - Ville (1981) estimates ~19% of 1st-century bouts ended in death; defeated
##   fighters could receive missio (spared by the editor/crowd) or fall.
## - All exact game-tuning figures below are marked ASSUMED.

const SAVE_PATH := "user://career.cfg"

const TOTAL_BOUTS := 6               ## ASSUMED: 6 scheduled Capua bouts to earn the Rudis.
const ACTIONS_PER_WEEK := 2          ## ASSUMED: 2 ludus actions before each bout.
const START_DENARII := 15            ## ASSUMED: modest starting peculium (denarii).
const START_HEALTH := 100.0          ## Full human baseline HP (Layer 1).
const MIN_SURVIVAL_HP := 20.0        ## ASSUMED: floor for carried-over HP after a win.
const MISSIO_RECOVERY_HP := 25.0     ## ASSUMED: heavy-injury HP after surviving via missio.

# Layer 1 rookie starting deltas & training progression (all ASSUMED).
const START_STRENGTH_DELTA := -0.06
const START_ENDURANCE_DELTA := -0.05
const START_SKILL_DELTA := -0.08
const TRAIN_STEP := 0.04
const TRAIN_CAP := 0.16

# Rest / Medicus recovery (all ASSUMED).
const REST_FREE_HEAL := 25.0
const MEDICUS_COST := 8
const MEDICUS_HEAL := 50.0

# Layer 2 gear durability & upgrades (Job 18; all ASSUMED).
enum GearTier { WORN, STANDARD, FINE_FORGED }

const GEAR_TIER_NAMES := {
	GearTier.WORN: "Worn",
	GearTier.STANDARD: "Standard",
	GearTier.FINE_FORGED: "Fine Forged",
}

const GEAR_TIER_STATS := {
	GearTier.WORN: {"weapon_mult": 0.95, "taken_mult": 1.05, "block_mult": 0.95},
	GearTier.STANDARD: {"weapon_mult": 1.00, "taken_mult": 1.00, "block_mult": 1.00},
	GearTier.FINE_FORGED: {"weapon_mult": 1.06, "taken_mult": 0.95, "block_mult": 1.04},
}

const UPGRADE_COSTS := {
	GearTier.STANDARD: 20,
	GearTier.FINE_FORGED: 45,
}

const REPAIR_COST := 5               ## ASSUMED: denarii to repair gear back to 100%.
const WEAR_THRESHOLD := 70.0         ## ASSUMED: below 70% condition, gear weakens.
const BOUT_WEAR_MIN := 15.0          ## ASSUMED: minimum condition lost per bout.
const BOUT_WEAR_MAX := 25.0          ## ASSUMED: maximum condition lost per bout.
const CLEAN_WIN_HP := 60.0           ## ASSUMED: remaining HP for clean-victory fame bonus.
const CLEAN_WIN_FAME_BONUS := 5      ## ASSUMED: extra fame for a clean victory.
const MISSIO_CONSOLATION_FAME := 2   ## ASSUMED: small fame for surviving defeat.

## Scheduled Capua bout ladder (all numeric tuning ASSUMED).
const BOUT_LADDER := [
	{"rank": "Novice", "reaction_time": 0.36, "block_chance": 0.65, "stat_delta": -0.06, "gear_tier": GearTier.WORN, "purse": 12, "fame": 12},
	{"rank": "Rookie", "reaction_time": 0.34, "block_chance": 0.70, "stat_delta": -0.03, "gear_tier": GearTier.WORN, "purse": 16, "fame": 15},
	{"rank": "Seasoned", "reaction_time": 0.29, "block_chance": 0.76, "stat_delta": 0.00, "gear_tier": GearTier.STANDARD, "purse": 22, "fame": 18},
	{"rank": "Arena Regular", "reaction_time": 0.27, "block_chance": 0.80, "stat_delta": 0.03, "gear_tier": GearTier.STANDARD, "purse": 28, "fame": 20},
	{"rank": "Veteran", "reaction_time": 0.24, "block_chance": 0.84, "stat_delta": 0.06, "gear_tier": GearTier.FINE_FORGED, "purse": 35, "fame": 24},
	{"rank": "Capua Champion", "reaction_time": 0.22, "block_chance": 0.88, "stat_delta": 0.09, "gear_tier": GearTier.FINE_FORGED, "purse": 50, "fame": 30},
]

var active := false
var player_kind: int = Fighter.GladiatorClass.MURMILLO
var week := 1
var bout_number := 1
var wins := 0
var losses := 0
var missio_count := 0
var fame := 0
var denarii := START_DENARII
var health := START_HEALTH
var gear_tier: int = GearTier.WORN
var gear_condition := 100.0
var strength_bonus := START_STRENGTH_DELTA
var endurance_bonus := START_ENDURANCE_DELTA
var skill_bonus := START_SKILL_DELTA
var actions_left := ACTIONS_PER_WEEK

var opponent_kind: int = Fighter.GladiatorClass.THRAEX
var opponent_rank := "Novice"
var status := "active"               ## "active", "dead", or "freed"
var last_log := ""
var cause_of_death := ""

## Optional deterministic hook for tests (if >= 0.0, used instead of RNG for missio roll).
var forced_missio_roll := -1.0

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


## Starts a fresh slave career in Capua, 73 BC.
func start_new(kind: int, rng_seed: int = 0) -> void:
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	active = true
	player_kind = kind
	week = 1
	bout_number = 1
	wins = 0
	losses = 0
	missio_count = 0
	fame = 0
	denarii = START_DENARII
	health = START_HEALTH
	gear_tier = GearTier.WORN
	gear_condition = 100.0
	strength_bonus = START_STRENGTH_DELTA
	endurance_bonus = START_ENDURANCE_DELTA
	skill_bonus = START_SKILL_DELTA
	actions_left = ACTIONS_PER_WEEK
	status = "active"
	cause_of_death = ""
	forced_missio_roll = -1.0
	schedule_next_bout()
	last_log = "Bought into the Capua ludus as a %s. Prepare for Bout 1." % Fighter.class_name_of(player_kind)


## Schedules a realistic Roman opponent for the current bout_number.
func schedule_next_bout() -> void:
	var allowed: Array = Fighter.allowed_opponents(player_kind)
	if allowed.is_empty():
		opponent_kind = player_kind
	else:
		opponent_kind = int(allowed[_rng.randi_range(0, allowed.size() - 1)])
	opponent_rank = str(current_bout_spec()["rank"])


func current_bout_spec() -> Dictionary:
	var idx := clampi(bout_number - 1, 0, BOUT_LADDER.size() - 1)
	return BOUT_LADDER[idx]


## Combined Layer 2 weapon/armour/block multipliers from gear tier + condition (Job 18).
static func gear_multipliers(tier: int, condition: float) -> Dictionary:
	var safe_tier := clampi(tier, GearTier.WORN, GearTier.FINE_FORGED)
	var base: Dictionary = GEAR_TIER_STATS[safe_tier]
	var weapon_mult := float(base["weapon_mult"])
	var taken_mult := float(base["taken_mult"])
	var block_mult := float(base["block_mult"])
	var cond := clampf(condition, 0.0, 100.0)
	if cond < WEAR_THRESHOLD:
		var wear_ratio := (WEAR_THRESHOLD - cond) / WEAR_THRESHOLD
		# ASSUMED: worn gear below 70% loses up to 12% weapon punch, 10% block, +8% damage taken.
		weapon_mult *= 1.0 - 0.12 * wear_ratio
		block_mult *= 1.0 - 0.10 * wear_ratio
		taken_mult *= 1.0 + 0.08 * wear_ratio
	return {
		"weapon_mult": weapon_mult,
		"taken_mult": taken_mult,
		"block_mult": block_mult,
	}


func gear_tier_name() -> String:
	return str(GEAR_TIER_NAMES.get(gear_tier, "Worn"))


func player_modifiers() -> Dictionary:
	return {
		"strength_delta": strength_bonus,
		"endurance_delta": endurance_bonus,
		"skill_delta": skill_bonus,
		"gear_tier": gear_tier,
		"gear_condition": gear_condition,
		"start_health": health,
	}


func opponent_modifiers() -> Dictionary:
	var spec := current_bout_spec()
	var d := float(spec["stat_delta"])
	return {
		"strength_delta": d,
		"endurance_delta": d,
		"skill_delta": d,
		"gear_tier": int(spec["gear_tier"]),
		"gear_condition": 100.0,
	}


func opponent_ai_profile() -> Dictionary:
	var spec := current_bout_spec()
	return {
		"reaction_time": float(spec["reaction_time"]),
		"correct_block_chance": float(spec["block_chance"]),
	}


# ---------------------------------------------------------------------------
# Between-fight Ludus actions
# ---------------------------------------------------------------------------

func can_train(stat: String) -> bool:
	if not active or actions_left <= 0:
		return false
	match stat:
		"strength":
			return strength_bonus < TRAIN_CAP - 0.0001
		"endurance":
			return endurance_bonus < TRAIN_CAP - 0.0001
		"skill":
			return skill_bonus < TRAIN_CAP - 0.0001
		_:
			return false


func train(stat: String) -> Dictionary:
	if not can_train(stat):
		return {"ok": false, "message": "Cannot train %s right now." % stat}
	actions_left -= 1
	match stat:
		"strength":
			strength_bonus = minf(TRAIN_CAP, strength_bonus + TRAIN_STEP)
			last_log = "Drilled at the palus. Strength is now %+d%%." % int(round(strength_bonus * 100.0))
		"endurance":
			endurance_bonus = minf(TRAIN_CAP, endurance_bonus + TRAIN_STEP)
			last_log = "Ran conditioning laps. Endurance is now %+d%%." % int(round(endurance_bonus * 100.0))
		"skill":
			skill_bonus = minf(TRAIN_CAP, skill_bonus + TRAIN_STEP)
			last_log = "Sparred with the doctores. Skill is now %+d%%." % int(round(skill_bonus * 100.0))
	return {"ok": true, "message": last_log}


func will_use_medicus() -> bool:
	return denarii >= MEDICUS_COST


func can_rest_or_heal() -> bool:
	return active and actions_left > 0 and health < START_HEALTH - 0.01


func rest_or_heal() -> Dictionary:
	if not can_rest_or_heal():
		return {"ok": false, "message": "Already at full health or no actions left."}
	actions_left -= 1
	var before := health
	if will_use_medicus():
		denarii -= MEDICUS_COST
		health = minf(START_HEALTH, health + MEDICUS_HEAL)
		last_log = "Paid the medicus (%dd). Recovered +%d HP (now %d / 100)." % [
			MEDICUS_COST, int(round(health - before)), int(round(health))]
	else:
		health = minf(START_HEALTH, health + REST_FREE_HEAL)
		last_log = "Rested in the cells. Recovered +%d HP (now %d / 100)." % [
			int(round(health - before)), int(round(health))]
	return {"ok": true, "message": last_log}


func can_repair_gear() -> bool:
	return active and actions_left > 0 and gear_condition < 99.9 and denarii >= REPAIR_COST


func repair_gear() -> Dictionary:
	if not can_repair_gear():
		return {"ok": false, "message": "Gear is intact, no actions left, or not enough denarii."}
	actions_left -= 1
	denarii -= REPAIR_COST
	gear_condition = 100.0
	last_log = "Armourer mended your %s gear to 100%% (-%dd)." % [gear_tier_name(), REPAIR_COST]
	return {"ok": true, "message": last_log}


func next_upgrade_cost() -> int:
	if gear_tier == GearTier.WORN:
		return int(UPGRADE_COSTS[GearTier.STANDARD])
	if gear_tier == GearTier.STANDARD:
		return int(UPGRADE_COSTS[GearTier.FINE_FORGED])
	return -1


func next_upgrade_name() -> String:
	if gear_tier == GearTier.WORN:
		return str(GEAR_TIER_NAMES[GearTier.STANDARD])
	if gear_tier == GearTier.STANDARD:
		return str(GEAR_TIER_NAMES[GearTier.FINE_FORGED])
	return "Max"


func can_upgrade_gear() -> bool:
	var cost := next_upgrade_cost()
	return active and actions_left > 0 and cost > 0 and denarii >= cost


func upgrade_gear() -> Dictionary:
	if not can_upgrade_gear():
		return {"ok": false, "message": "Cannot upgrade gear right now."}
	var cost := next_upgrade_cost()
	actions_left -= 1
	denarii -= cost
	gear_tier += 1
	gear_condition = 100.0
	last_log = "Forged %s gear (-%dd). Condition 100%%." % [gear_tier_name(), cost]
	return {"ok": true, "message": last_log}


# ---------------------------------------------------------------------------
# Bout outcome, missio / permadeath, and earning the Rudis
# ---------------------------------------------------------------------------

## Chance of receiving missio (being spared after defeat).
## Grounded in historical crowd mercy for famous fighters; ASSUMED curve.
func missio_survival_chance() -> float:
	var chance := 0.45 + float(fame) * 0.0045 - float(bout_number - 1) * 0.05
	return clampf(chance, 0.20, 0.80)


func record_bout_result(player_won: bool, remaining_health: float) -> Dictionary:
	var spec := current_bout_spec()
	var wear := _rng.randf_range(BOUT_WEAR_MIN, BOUT_WEAR_MAX)
	gear_condition = maxf(0.0, gear_condition - wear)
	var opp_name := "%s %s" % [opponent_rank, Fighter.class_name_of(opponent_kind)]

	if player_won:
		wins += 1
		var purse := int(spec["purse"])
		var fame_gain := int(spec["fame"])
		var clean := remaining_health >= CLEAN_WIN_HP
		if clean:
			fame_gain += CLEAN_WIN_FAME_BONUS
		denarii += purse
		fame += fame_gain
		health = clampf(remaining_health, MIN_SURVIVAL_HP, START_HEALTH)

		if bout_number >= TOTAL_BOUTS:
			status = "freed"
			active = false
			last_log = "Defeated %s and earned the Rudis — a free gladiator!" % opp_name
			clear_save()
			return {
				"outcome": "freed",
				"opponent_name": opp_name,
				"purse": purse,
				"fame_gain": fame_gain,
				"clean_win": clean,
				"gear_wear": int(round(wear)),
				"remaining_hp": int(round(health)),
			}

		week += 1
		bout_number += 1
		actions_left = ACTIONS_PER_WEEK
		schedule_next_bout()
		last_log = "Defeated %s! Earned %dd and +%d Fame." % [opp_name, purse, fame_gain]
		save_to_disk()
		return {
			"outcome": "win",
			"opponent_name": opp_name,
			"purse": purse,
			"fame_gain": fame_gain,
			"clean_win": clean,
			"gear_wear": int(round(wear)),
			"remaining_hp": int(round(health)),
		}

	# Defeat: roll for missio vs. permadeath.
	losses += 1
	var chance := missio_survival_chance()
	var roll := forced_missio_roll if forced_missio_roll >= 0.0 else _rng.randf()
	if roll < chance:
		missio_count += 1
		health = MISSIO_RECOVERY_HP
		fame += MISSIO_CONSOLATION_FAME
		week += 1
		actions_left = ACTIONS_PER_WEEK
		schedule_next_bout()
		last_log = "Defeated by %s, but the crowd granted missio. Recover and fight again." % opp_name
		save_to_disk()
		return {
			"outcome": "missio",
			"opponent_name": opp_name,
			"missio_chance": chance,
			"fame_gain": MISSIO_CONSOLATION_FAME,
			"gear_wear": int(round(wear)),
			"remaining_hp": int(round(health)),
		}

	status = "dead"
	active = false
	health = 0.0
	cause_of_death = "Slain in Capua by a %s (Bout %d, Week %d)" % [opp_name, bout_number, week]
	last_log = cause_of_death
	clear_save()
	return {
		"outcome": "dead",
		"opponent_name": opp_name,
		"missio_chance": chance,
		"cause_of_death": cause_of_death,
		"gear_wear": int(round(wear)),
		"remaining_hp": 0,
	}


# ---------------------------------------------------------------------------
# Optional persistence (fails gracefully on web if storage is unavailable)
# ---------------------------------------------------------------------------

func save_to_disk(path: String = SAVE_PATH) -> bool:
	if not active:
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("career", "active", active)
	cfg.set_value("career", "player_kind", player_kind)
	cfg.set_value("career", "week", week)
	cfg.set_value("career", "bout_number", bout_number)
	cfg.set_value("career", "wins", wins)
	cfg.set_value("career", "losses", losses)
	cfg.set_value("career", "missio_count", missio_count)
	cfg.set_value("career", "fame", fame)
	cfg.set_value("career", "denarii", denarii)
	cfg.set_value("career", "health", health)
	cfg.set_value("career", "gear_tier", gear_tier)
	cfg.set_value("career", "gear_condition", gear_condition)
	cfg.set_value("career", "strength_bonus", strength_bonus)
	cfg.set_value("career", "endurance_bonus", endurance_bonus)
	cfg.set_value("career", "skill_bonus", skill_bonus)
	cfg.set_value("career", "actions_left", actions_left)
	cfg.set_value("career", "opponent_kind", opponent_kind)
	cfg.set_value("career", "opponent_rank", opponent_rank)
	cfg.set_value("career", "last_log", last_log)
	return cfg.save(path) == OK


func load_from_disk(path: String = SAVE_PATH) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	if not bool(cfg.get_value("career", "active", false)):
		return false
	active = true
	status = "active"
	player_kind = int(cfg.get_value("career", "player_kind", Fighter.GladiatorClass.MURMILLO))
	week = int(cfg.get_value("career", "week", 1))
	bout_number = clampi(int(cfg.get_value("career", "bout_number", 1)), 1, TOTAL_BOUTS)
	wins = int(cfg.get_value("career", "wins", 0))
	losses = int(cfg.get_value("career", "losses", 0))
	missio_count = int(cfg.get_value("career", "missio_count", 0))
	fame = int(cfg.get_value("career", "fame", 0))
	denarii = int(cfg.get_value("career", "denarii", START_DENARII))
	health = clampf(float(cfg.get_value("career", "health", START_HEALTH)), 1.0, START_HEALTH)
	gear_tier = clampi(int(cfg.get_value("career", "gear_tier", GearTier.WORN)), GearTier.WORN, GearTier.FINE_FORGED)
	gear_condition = clampf(float(cfg.get_value("career", "gear_condition", 100.0)), 0.0, 100.0)
	strength_bonus = clampf(float(cfg.get_value("career", "strength_bonus", START_STRENGTH_DELTA)), -0.20, TRAIN_CAP)
	endurance_bonus = clampf(float(cfg.get_value("career", "endurance_bonus", START_ENDURANCE_DELTA)), -0.20, TRAIN_CAP)
	skill_bonus = clampf(float(cfg.get_value("career", "skill_bonus", START_SKILL_DELTA)), -0.20, TRAIN_CAP)
	actions_left = clampi(int(cfg.get_value("career", "actions_left", ACTIONS_PER_WEEK)), 0, ACTIONS_PER_WEEK)
	opponent_kind = int(cfg.get_value("career", "opponent_kind", Fighter.allowed_opponents(player_kind)[0]))
	if not Fighter.is_realistic_pairing(player_kind, opponent_kind):
		opponent_kind = int(Fighter.allowed_opponents(player_kind)[0])
	opponent_rank = str(cfg.get_value("career", "opponent_rank", current_bout_spec()["rank"]))
	last_log = str(cfg.get_value("career", "last_log", "Returned to the Capua ludus."))
	cause_of_death = ""
	return true


func clear_save(path: String = SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func has_saved_career(path: String = SAVE_PATH) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	return bool(cfg.get_value("career", "active", false))

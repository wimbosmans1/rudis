class_name CareerState
extends RefCounted
const CombatSpeed = preload("res://scripts/combat_speed.gd")
const RN = preload("res://scripts/roman_names.gd")
const SF = preload("res://scripts/style_fit.gd")
const LT = preload("res://scripts/ludus_training.gd")
## Phase 1 & 2 (Jobs 9, 10, 18): Capua Career Progression & Legacy Unlocks
## (Slave -> Free Gladiator -> Lanista) with realistic Roman pairings,
## Layer 1 training, Layer 2 gear durability & upgrades, contracts,
## ludus roster management, missio / permadeath, and earning the Rudis.
##
## Historical anchors:
## - Capua in Campania was the premier gladiator-school (ludus) centre of late
##   Republican Rome (73-70 BC).
## - Slaves could hold modest personal savings (peculium) from arena purses;
##   freed gladiators (rudiarii / auctorati) could fight under contract for
##   higher purses or become a lanista running their own ludus.
## - Ville (1981) estimates ~19% of 1st-century bouts ended in death; defeated
##   fighters could receive missio (spared by the editor/crowd) or fall.
## - All exact game-tuning figures below are marked ASSUMED.

const SAVE_PATH := "user://career.cfg"

## Sprint 5 (Job 33): political roles appended; SLAVE/FREE_GLADIATOR/LANISTA keep their values.
enum Role { SLAVE, FREE_GLADIATOR, LANISTA, EDITOR, SENATOR, EMPEROR }

const ROLE_NAMES := {
	Role.SLAVE: "Slave",
	Role.FREE_GLADIATOR: "Free Gladiator",
	Role.LANISTA: "Lanista",
	Role.EDITOR: "Editor",
	Role.SENATOR: "Senator",
	Role.EMPEROR: "Emperor",
}

## Job 84: Realistic Rudis Freedom Mechanics (Fik Meijer — replacing fixed 6-bout cap).
const MAX_SLAVE_BOUTS := 12                 ## ASSUMED: surviving 12 arena bouts (~3-4 years) earns automatic veteran rudis discharge.
const TOTAL_BOUTS := MAX_SLAVE_BOUTS        ## Backward-compatible alias for the Slave veteran bout cap.
const MIN_BOUTS_FOR_CROWD_RUDIS := 4        ## ASSUMED: minimum Slave bouts before the crowd & editor can grant an early rudis.
const CROWD_RUDIS_FAME_THRESHOLD := 45      ## ASSUMED: minimum Fame to trigger crowd-roar rudis consideration.
const CROWD_RUDIS_BASE_CHANCE := 0.18       ## ASSUMED: base crowd/editor rudis grant probability once thresholds are met.
const CROWD_RUDIS_FAME_SLOPE := 0.004       ## ASSUMED: additional chance per Fame point above threshold.
const CROWD_RUDIS_STREAK_BONUS := 0.08      ## ASSUMED: bonus chance per consecutive Slave victory above 2.
const CROWD_RUDIS_CLEAN_WIN_BONUS := 0.12   ## ASSUMED: bonus chance for a decisive / clean victory.
const CROWD_RUDIS_STANS_MISSUS_BONUS := 0.15 ## ASSUMED: bonus chance for an epic stans missus standing-ovation draw.
const CROWD_RUDIS_IMPERIAL_BONUS := 0.14    ## ASSUMED: bonus chance at prestigious imperial venues (Colosseum / capacity >= 30000).
const CROWD_RUDIS_MAX_CHANCE := 0.85        ## ASSUMED: upper cap on single-bout crowd rudis roll.
const PECULIUM_BUYOUT_BASE_COST := 160      ## ASSUMED: base denarii peculium buyout price from the lanista.
const PECULIUM_BUYOUT_FAME_STEP := 1        ## ASSUMED: modest lanista valuation increase per 2 Fame (capped).
const PECULIUM_BUYOUT_MAX_COST := 260       ## ASSUMED: maximum peculium buyout price so buyout remains achievable.
const FREE_TOTAL_BOUTS := 6          ## ASSUMED: 6 Free Gladiator contract bouts to unlock Lanista.
const LANISTA_MILESTONE_BOUTS := 6   ## ASSUMED: 6 Lanista arena wins for Master of Capua.
const LANISTA_MILESTONE_FAME := 200  ## ASSUMED: 200+ Fame for Master of Capua milestone.
const ACTIONS_PER_WEEK := 2          ## ASSUMED: 2 ludus actions before each bout.
const START_DENARII := 15            ## ASSUMED: modest starting peculium (denarii).
const RUDIS_FREEDOM_BONUS := 30      ## ASSUMED: freedom purse upon winning the Rudis.
const FREE_START_DENARII := 40       ## ASSUMED: starting purse for fresh Free Gladiator.
const FREE_START_FAME := 30          ## ASSUMED: starting fame for fresh Free Gladiator.
const LANISTA_PROMOTION_BONUS := 50  ## ASSUMED: bonus capital when founding your ludus.
const LANISTA_START_DENARII := 75    ## ASSUMED: starting capital for fresh Lanista.
const LANISTA_START_FAME := 60       ## ASSUMED: starting reputation for fresh Lanista.
const LANISTA_MAX_ROSTER := 3        ## ASSUMED: up to 3 gladiators in the Capua ludus.
const RECRUIT_COST := 35             ## ASSUMED: denarii to recruit a rookie gladiator.
const START_HEALTH := 100.0          ## Full human baseline HP (Layer 1).
const MIN_SURVIVAL_HP := 20.0        ## ASSUMED: floor for carried-over HP after a win.
const MISSIO_RECOVERY_HP := 25.0     ## ASSUMED: heavy-injury HP after surviving via missio.

# Layer 1 rookie starting deltas & training progression (all ASSUMED).
const START_STRENGTH_DELTA := -0.06
const START_ENDURANCE_DELTA := -0.05
const START_SKILL_DELTA := -0.08
const TRAIN_STEP := 0.04
const TRAIN_CAP := 0.16              ## ASSUMED: Slave training cap (+16%).
const FREE_TRAIN_CAP := 0.24         ## ASSUMED: Free Gladiator / Lanista training cap (+24%).

# Rest / Medicus recovery (all ASSUMED).
const REST_FREE_HEAL := 25.0
const MEDICUS_COST := 8
const MEDICUS_HEAL := 50.0
const REST_QUARTER_HEAL := 40.0       ## ASSUMED: full quarter recovery in ludus infirmary/barracks.

## Sprint 2: Quarterly time progression (1 turn = 1 quarter / 3 months, fitting Meijer's ~2-3 bouts/year).
const START_YEAR := 80                ## Job 49: Fixed AD 80 Flavian Rome / Colosseum inauguration year (negative = BC, positive = AD, no year 0).
const QUARTER_NAMES := {
	1: "Q1 (Winter)",
	2: "Q2 (Spring)",
	3: "Q3 (Summer)",
	4: "Q4 (Autumn)",
}

## Sprint 2: Prize money bonus shares (Fik Meijer: slaves received 20%, free auctorati 25%).
const SLAVE_BONUS_SHARE := 0.20       ## Sourced: Fik Meijer — slave gladiator bonus share (20%).
const FREE_BONUS_SHARE := 0.25        ## Sourced: Fik Meijer — free auctoratus bonus share (25%).

## Sprint 2: Authentic Roman ludus ranks (Tiro -> Veteranus -> Secundus Palus -> Primus Palus).
enum LudusRank { TIRO, VETERANUS, SECUNDUS_PALUS, PRIMUS_PALUS }

const LUDUS_RANK_NAMES := {
	LudusRank.TIRO: "Tiro",
	LudusRank.VETERANUS: "Veteranus",
	LudusRank.SECUNDUS_PALUS: "Secundus Palus",
	LudusRank.PRIMUS_PALUS: "Primus Palus",
}

## Palus rank thresholds (all ASSUMED). Stats are the average of the six 100-mean core stats.
const RANK_VETERANUS_WINS := 2            ## ASSUMED
const RANK_VETERANUS_SURVIVED := 3        ## ASSUMED: alternative route, wins + missios.
const RANK_VETERANUS_STATS := 88.0        ## ASSUMED
const RANK_SECUNDUS_WINS := 4             ## ASSUMED
const RANK_SECUNDUS_STATS := 94.0         ## ASSUMED
const RANK_PRIMUS_WINS := 6               ## ASSUMED
const RANK_PRIMUS_STATS := 100.0          ## ASSUMED
const RANK_HIGH_WIN_RATE := 0.5           ## ASSUMED: wins / total bouts for Secundus and Primus Palus.

## Sprint 2: Palus training progression (numbers marked ASSUMED).
const PALUS_STAT_STEP := 0.02         ## ASSUMED: +2% endurance & +2% skill per palus post drill.
const START_SPEED_DELTA := -0.05      ## ASSUMED: novice slave starting speed delta.
const START_TOUGHNESS_DELTA := -0.04  ## ASSUMED: novice slave starting toughness delta.
const SCAEVA_CROWD_FAME_BONUS := 2    ## ASSUMED: small extra crowd-interest fame for a rare left-handed scaeva (Meijer Ch. 2).

# Job 62: Crowd popularity bonuses for attack variety & special-attack finisher (all ASSUMED).
const VARIETY_FAME_2 := 2             ## ASSUMED extra fame for 2 distinct attack types.
const VARIETY_FAME_3 := 4             ## ASSUMED extra fame for 3 distinct attack types.
const VARIETY_FAME_4 := 6             ## ASSUMED extra fame for 4+ distinct attack types.
const SPECIAL_FINISHER_FAME := 5      ## ASSUMED extra fame for winning with class special attack.
const VARIETY_PURSE_BONUS_PCT := [0.0, 0.0, 0.04, 0.08, 0.12]  ## ASSUMED crowd bonus purse share by distinct types.
const SPECIAL_FINISHER_PURSE_PCT := 0.10  ## ASSUMED extra crowd bonus purse share for special finisher.

# Layer 2 gear durability & upgrades (Job 18 + Phase 2 Masterwork; all ASSUMED).
enum GearTier { WORN, STANDARD, FINE_FORGED, MASTERWORK }

const GEAR_TIER_NAMES := {
	GearTier.WORN: "Worn",
	GearTier.STANDARD: "Standard",
	GearTier.FINE_FORGED: "Fine Forged",
	GearTier.MASTERWORK: "Masterwork",
}

const GEAR_TIER_STATS := {
	GearTier.WORN: {"weapon_mult": 0.95, "taken_mult": 1.05, "block_mult": 0.95},
	GearTier.STANDARD: {"weapon_mult": 1.00, "taken_mult": 1.00, "block_mult": 1.00},
	GearTier.FINE_FORGED: {"weapon_mult": 1.06, "taken_mult": 0.95, "block_mult": 1.04},
	GearTier.MASTERWORK: {"weapon_mult": 1.10, "taken_mult": 0.92, "block_mult": 1.07}, # ASSUMED
}

const UPGRADE_COSTS := {
	GearTier.STANDARD: 20,
	GearTier.FINE_FORGED: 45,
	GearTier.MASTERWORK: 85, # ASSUMED
}

const REPAIR_COST := 5               ## ASSUMED: denarii to repair gear back to 100%.
## Job 46 ASSUMED: lanista-paid Slave care between bouts, by ludus rank (Tiro..Primus Palus).
const SLAVE_CARE_HP_BY_RANK: Array[float] = [60.0, 75.0, 90.0, 100.0]
const SLAVE_CARE_GEAR_CONDITION := 100.0  ## ASSUMED: issued gear is serviced back to full.
const WEAR_THRESHOLD := 70.0         ## ASSUMED: below 70% condition, gear weakens.
const BOUT_WEAR_MIN := 15.0          ## ASSUMED: minimum condition lost per bout.
const BOUT_WEAR_MAX := 25.0          ## ASSUMED: maximum condition lost per bout.
const CLEAN_WIN_HP := 60.0           ## ASSUMED: remaining HP for clean-victory fame bonus.
const CLEAN_WIN_FAME_BONUS := 5      ## ASSUMED: extra fame for a clean victory.
const MISSIO_CONSOLATION_FAME := 2   ## ASSUMED: small fame for surviving defeat.

## Common period-authentic Roman/Campanian gladiator names for Lanista recruits.
const ROSTER_NAMES: Array[String] = RN.GLADIATORS

## Scheduled Capua Slave bout ladder (all numeric tuning ASSUMED).
const BOUT_LADDER := [
	{"rank": "Novice", "reaction_time": 0.36, "block_chance": 0.65, "stat_delta": -0.06, "gear_tier": GearTier.WORN, "purse": 12, "fame": 12},
	{"rank": "Rookie", "reaction_time": 0.34, "block_chance": 0.70, "stat_delta": -0.03, "gear_tier": GearTier.WORN, "purse": 16, "fame": 15},
	{"rank": "Seasoned", "reaction_time": 0.29, "block_chance": 0.76, "stat_delta": 0.00, "gear_tier": GearTier.STANDARD, "purse": 22, "fame": 18},
	{"rank": "Arena Regular", "reaction_time": 0.27, "block_chance": 0.80, "stat_delta": 0.03, "gear_tier": GearTier.STANDARD, "purse": 28, "fame": 20},
	{"rank": "Veteran", "reaction_time": 0.24, "block_chance": 0.84, "stat_delta": 0.06, "gear_tier": GearTier.FINE_FORGED, "purse": 35, "fame": 24},
	{"rank": "Capua Champion", "reaction_time": 0.22, "block_chance": 0.88, "stat_delta": 0.09, "gear_tier": GearTier.FINE_FORGED, "purse": 50, "fame": 30},
]

## Free Gladiator contract ladder (Standard tier; High-Stakes scales above this, ASSUMED).
const FREE_BOUT_LADDER := [
	{"rank": "Auctoratus", "reaction_time": 0.26, "block_chance": 0.80, "stat_delta": 0.02, "gear_tier": GearTier.STANDARD, "purse": 34, "fame": 18},
	{"rank": "Campanian Duelist", "reaction_time": 0.25, "block_chance": 0.82, "stat_delta": 0.04, "gear_tier": GearTier.STANDARD, "purse": 42, "fame": 22},
	{"rank": "Ludus Veteran", "reaction_time": 0.23, "block_chance": 0.84, "stat_delta": 0.06, "gear_tier": GearTier.FINE_FORGED, "purse": 50, "fame": 25},
	{"rank": "Palus Master", "reaction_time": 0.22, "block_chance": 0.86, "stat_delta": 0.08, "gear_tier": GearTier.FINE_FORGED, "purse": 60, "fame": 28},
	{"rank": "Primus Palus", "reaction_time": 0.21, "block_chance": 0.88, "stat_delta": 0.10, "gear_tier": GearTier.FINE_FORGED, "purse": 72, "fame": 34},
	{"rank": "Capua Grandmaster", "reaction_time": 0.19, "block_chance": 0.90, "stat_delta": 0.12, "gear_tier": GearTier.MASTERWORK, "purse": 90, "fame": 42},
]

## Lanista arena bout ladder (all numeric tuning ASSUMED).
const LANISTA_BOUT_LADDER := [
	{"rank": "Rival Trainee", "reaction_time": 0.29, "block_chance": 0.76, "stat_delta": 0.00, "gear_tier": GearTier.STANDARD, "purse": 36, "fame": 24},
	{"rank": "House Regular", "reaction_time": 0.27, "block_chance": 0.80, "stat_delta": 0.03, "gear_tier": GearTier.STANDARD, "purse": 44, "fame": 26},
	{"rank": "Capua Veteran", "reaction_time": 0.25, "block_chance": 0.83, "stat_delta": 0.05, "gear_tier": GearTier.FINE_FORGED, "purse": 54, "fame": 30},
	{"rank": "Rival Champion", "reaction_time": 0.23, "block_chance": 0.85, "stat_delta": 0.07, "gear_tier": GearTier.FINE_FORGED, "purse": 65, "fame": 34},
	{"rank": "Campania Star", "reaction_time": 0.22, "block_chance": 0.88, "stat_delta": 0.09, "gear_tier": GearTier.FINE_FORGED, "purse": 78, "fame": 38},
	{"rank": "Primus of Capua", "reaction_time": 0.20, "block_chance": 0.90, "stat_delta": 0.11, "gear_tier": GearTier.MASTERWORK, "purse": 95, "fame": 45},
]

var active := false
var role: int = Role.SLAVE
var player_kind: int = Fighter.GladiatorClass.MURMILLO
var week := 1
var bout_number := 1
var wins := 0
var losses := 0
var missio_count := 0
var fame := 0
var denarii := START_DENARII
var health := START_HEALTH
## Old full-set tier. Sprint 2B: kept as a mirror of the equipped pieces (the
## lowest equipped tier) so older code and tests keep working. Assigning it
## (gear_tier = x) re-equips every slot with that tier's plain piece.
var gear_tier: int = GearTier.WORN:
	get:
		return gear_tier
	set(value):
		gear_tier = value
		if not _gear_sync_lock:
			_set_all_slots_to_tier(value)
var gear_condition := 100.0

## Sprint 2B (Job 37): individual equipment.
## gear_equipped: slot -> item id of the piece worn now.
## gear_owned: item ids owned by the active fighter.
var gear_equipped: Dictionary = {}
var gear_owned: Array = []
var _gear_sync_lock := false
var strength_bonus := START_STRENGTH_DELTA
var speed_bonus := START_SPEED_DELTA
var endurance_bonus := START_ENDURANCE_DELTA
var skill_bonus := START_SKILL_DELTA
var toughness_bonus := START_TOUGHNESS_DELTA
var bravery_bonus := 0.0
var height_cm := int(SF.HEIGHT_MEAN_CM)
var weight_kg := SF.WEIGHT_MEAN_KG
var is_left_handed := false
var opponent_height_cm := int(SF.HEIGHT_MEAN_CM)
var opponent_weight_kg := SF.WEIGHT_MEAN_KG
var opponent_is_left_handed := false
var lanista_assignment_reason_en := ""
var lanista_assignment_reason_la := ""
var actions_left := ACTIONS_PER_WEEK

var opponent_kind: int = Fighter.GladiatorClass.THRAEX
var opponent_rank := "Novice"
## Job 47: persistent Roman identities.
var player_name := ""
var lanista_name := ""
var school_name := ""
var opponent_name := ""
var opponent_school := ""
var opponent_lanista := ""
var name_seed := 0
var status := "active"               ## "active", "dead", "freed", "free_champion", "retired", "bankrupt"
var last_log := ""
var cause_of_death := ""

## Sprint 2: Quarterly calendar (year < 0 = BC, year > 0 = AD; quarter 1..4).
var year := START_YEAR
var quarter := 1


# Phase 2: Free Gladiator weekly bout pairings (2 realistic pairings).
var contracts: Array[Dictionary] = []
var selected_contract_index := 0

## Sprint 2: Real auctoramentum contracts (fixed bout count, locked weapon class, 25% bonus share).
var active_contract: Dictionary = {}
var contract_offers: Array[Dictionary] = []

# Phase 2: Lanista ludus roster.
var roster: Array[Dictionary] = []
var selected_fighter_index := 0
var lanista_wins := 0
var lanista_milestone_reached := false

## Optional path override for LegacyState persistence (handy for isolated tests).
var legacy_path: String = LegacyState.SAVE_PATH
## Job 24: which of the 10 manual save slots this career is linked to (0 = none).
var current_slot := 0
## Sprint 4 (Job 32): active historical arena & timeline milestone index.
var current_arena_id: String = "pompeii"
var timeline_index: int = 1

## Optional deterministic hook for tests (if >= 0.0, used instead of RNG for missio roll).
var forced_missio_roll := -1.0

## Sprint 3 (Job 31): career reputation with the crowd factions.
var scutarii_rep := 0
var parmularii_rep := 0
## Sprint 3: cena libera choice for the upcoming bout only ("", "calm", "light", "crowd").
var cena_choice := ""
## Sprint 3: summary of the faction outcome of the last bout (for the result screen).
var last_faction_note := ""

## Sprint 5 (Job 33): politics.
var public_opinion := 50            ## 0-100, arena as barometer of public opinion (Cicero, via Meijer).
var editor_munera_hosted := 0
var emperor_bouts_fought := 0
var last_card_tiers: Array = []
## Bout-scoped: missilia thrown and emperor stepping into the sand for the next headline bout.
var missilia_pending := false
var emperor_steps_in := false
## Summary of the political outcome of the last bout (for the result screen).
var last_politics_note := ""
## Political munus card prepared and paid for, waiting for its headline bout.
var munus_card_ready := false

## Sprint 6 (Job 35): unified economy — active sponsio wager and recent money-flow ledger.
var active_wager: Dictionary = {}
var economy_ledger: Array[Dictionary] = []
var last_economy_note := ""

## Sprint 7 (Jobs 36 & 34): living Roman universe, fighter aging & historical eras.
var fighter_age: int = RomanUniverse.DEFAULT_FIGHTER_AGE
var _quarters_lived := 0
var starting_era_id: String = "colosseum_80ad"
var world_state: Dictionary = {}
## Jobs 48 & 49: explicit ages, individual talent, and Lanista facility tiers.
var lanista_age: int = 38             ## ASSUMED starting age of your lanista (or yourself as Lanista).
var opponent_age: int = 22            ## ASSUMED age of the scheduled opponent.
var player_talent: float = 1.0        ## ASSUMED derived overall talent multiplier (0.65-1.45) from 4 domains.
var player_potentials: Dictionary = {} ## Job 66: 4-domain & 6-stat correlated potentials.
var ludus_tier: int = 0               ## 0 = Rented Yard, 1 = Basic Ludus, 2 = Full Ludus, 3 = Imperial Ludus.
var infirmary_tier: int = 0           ## 0 = Outside Medicus, 1 = Basic Valetudinarium, 2 = Staffed Valetudinarium.
var armoury_tier: int = 0             ## 0 = Basic Rack, 1 = Smithy & Rack, 2 = Master Armoury.
var training_tools_tier: int = 0      ## 0 = Basic Palus, 1 = Double-Weight & Halteres, 2 = Full Conditioning Yard.
## Sprint 9 (Jobs 39, 61, 41, 67): workout hours, fatigue, detraining, 5 facilities, slave origins/transfers & own-school premises.
var kitchen_tier: int = 0             ## 0 = Thin Porridge, 1 = Hordearii Barley/Beans, 2 = Ash-Water Tonic, 3 = Champion Diet.
var barracks_tier: int = 0            ## 0 = Locked Cells (3), 1 = Stone Cellae (5), 2 = Veteran Wing (8), 3 = Grand Barracks (12).
var quarter_hours_max: int = LT.QUARTER_BASE_HOURS
var quarter_hours_left: int = LT.QUARTER_BASE_HOURS
## Sprint 12 (Job 84): Realistic Rudis freedom state.
var slave_win_streak: int = 0
var last_rudis_path: String = ""
## Test hook: set >= 0.0 to override random crowd-grant rudis roll deterministically.
var forced_crowd_rudis_roll: float = -1.0
var fatigue: float = 0.0              ## 0..100 ASSUMED fatigue gauge.
var neglect_counts: Dictionary = {"strength": 0, "conditioning": 0, "weapon": 0}
var trained_this_quarter: Dictionary = {"strength": false, "conditioning": false, "weapon": false}
var last_decay_note_en := ""
var last_decay_note_la := ""
var owned_by_real_ludus: bool = false ## Job 61: false in small provincial yard; true once bought by a real ludus.
var slave_region_tier: int = 0        ## Job 61: 0 = Provincial Yard, 1 = Regional Ludus (Capua), 2 = Rome Imperial Ludus.
var last_transfer_record: Dictionary = {}
var transfer_history: Array[Dictionary] = []
## Job 80: persistent record of every completed bout, captured before the next bout is scheduled.
var fight_history: Array[Dictionary] = []
var legacy_fights_unrecorded := 0

const SLAVE_SUMMONS_CHANCE := 0.25  ## ASSUMED: chance per screen click that the lanista orders a slave gladiator straight to the arena
var _summons_rng := RandomNumberGenerator.new()
var _summons_rng_ready := false
static var summons_test_default := -1
var summons_forced := -1  ## Test hook: -1 = random, 0 = never summon, 1 = always summon.
var last_slave_upgrade_note := ""
var slave_origin_id: String = "market" ## Job 41: "pow", "criminal", "market".
var sacramentum_taken: bool = true    ## Job 41: false on fresh Slave start until oath is sworn/skipped.
var emperor_abolition_phase: String = "" ## Job 41 hook: "", "decree_issued", "hearts_changed".
var emperor_abolition_decree_year: int = 0
var premises_type: String = ""        ## Job 67: "", "rented", "owned".
var free_housing: String = "bunk"     ## Sprint 10 (Job 51): Free Gladiator home: "bunk", "insula", "domus".
var hired_doctor_quarters: int = 0    ## Job 67: quarters worked as a hired doctor while free.
var lanista_auctorati_offers: Array[Dictionary] = []
var seen_historical_events: Array[String] = []
var last_world_note := ""

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


static func role_name_of(r: int) -> String:
	return str(ROLE_NAMES.get(r, "Slave"))


func role_name() -> String:
	return role_name_of(role)


## Sprint 5: Lanista and the political roles manage a roster of hired fighters.
func manages_roster() -> bool:
	return role == Role.LANISTA or is_political_role()


func is_political_role() -> bool:
	return role == Role.EDITOR or role == Role.SENATOR or role == Role.EMPEROR


func stage_total_bouts() -> int:
	if role == Role.FREE_GLADIATOR:
		if has_active_contract():
			return maxi(1, int(active_contract.get("bouts_total", FREE_TOTAL_BOUTS)))
		return FREE_TOTAL_BOUTS
	if role == Role.LANISTA or is_political_role():
		return LANISTA_MILESTONE_BOUTS
	return MAX_SLAVE_BOUTS


## Job 84: Transparent peculium buyout price to purchase freedom from the lanista.
func peculium_buyout_cost() -> int:
	return clampi(
		PECULIUM_BUYOUT_BASE_COST + int(maxi(0, fame) / 2) * PECULIUM_BUYOUT_FAME_STEP,
		PECULIUM_BUYOUT_BASE_COST,
		PECULIUM_BUYOUT_MAX_COST
	)


func can_buy_freedom() -> bool:
	return role == Role.SLAVE and active and status != "freed" and status != "dead" and denarii >= peculium_buyout_cost()


## Job 84: Slave purchases the wooden rudis directly from their lanista with saved peculium.
func buy_freedom_with_peculium() -> Dictionary:
	var cost := peculium_buyout_cost()
	if not can_buy_freedom():
		return {"ok": false, "cost": cost, "denarii": denarii, "reason": "Need %dd peculium (have %dd)." % [cost, denarii]}
	denarii -= cost
	record_ledger("peculium_buyout", -cost, "Bought freedom (rudis) from %s" % lanista_name)
	status = "freed"
	active = false
	last_rudis_path = "peculium_buyout"
	var leg := LegacyState.load_or_default(legacy_path)
	var newly_unlocked := leg.record_rudis_earned(fame)
	leg.save_to_disk(legacy_path)
	last_log = "Paid %dd peculium to %s and bought your rudis — choose your path as a free man!" % [cost, lanista_name]
	clear_save()
	return {
		"ok": true,
		"outcome": "freed",
		"rudis_path": "peculium_buyout",
		"buyout_cost": cost,
		"opponent_name": lanista_name,
		"purse": 0,
		"fame_gain": 0,
		"remaining_hp": int(round(health)),
		"ludus_rank": ludus_rank_name(),
		"unlocked_role": Role.FREE_GLADIATOR,
		"newly_unlocked": newly_unlocked,
	}


## Job 84: Probability that the crowd roars for the rudis and the editor grants
## early freedom after a decisive win or epic stans missus performance.
func crowd_rudis_chance(is_clean_win: bool, is_stans_missus: bool = false) -> float:
	if role != Role.SLAVE:
		return 0.0
	if bout_number < MIN_BOUTS_FOR_CROWD_RUDIS:
		return 0.0
	if fame < CROWD_RUDIS_FAME_THRESHOLD:
		return 0.0
	var chance := CROWD_RUDIS_BASE_CHANCE + float(fame - CROWD_RUDIS_FAME_THRESHOLD) * CROWD_RUDIS_FAME_SLOPE
	if slave_win_streak > 2:
		chance += float(slave_win_streak - 2) * CROWD_RUDIS_STREAK_BONUS
	if is_clean_win:
		chance += CROWD_RUDIS_CLEAN_WIN_BONUS
	if is_stans_missus:
		chance += CROWD_RUDIS_STANS_MISSUS_BONUS
	var venue := current_arena_data()
	var cap := int(venue.get("capacity", 0))
	var vid := str(venue.get("id", ""))
	if vid == "colosseum" or cap >= 30000:
		chance += CROWD_RUDIS_IMPERIAL_BONUS
	return clampf(chance, 0.0, CROWD_RUDIS_MAX_CHANCE)


func _grant_slave_rudis(rudis_path: String, opp_name: String, leg: LegacyState,
		purse: int, base_purse: int, bonus_purse: int, bonus_pct: int,
		fame_gain: int, clean: bool, wear: float, crowd_chance: float = 0.0) -> Dictionary:
	status = "freed"
	active = false
	last_rudis_path = rudis_path
	var newly_unlocked := leg.record_rudis_earned(fame)
	leg.save_to_disk(legacy_path)
	if rudis_path == "crowd_grant":
		last_log = "The crowd roared for your release after facing %s — the editor awarded the wooden rudis on the spot!" % opp_name
	else:
		last_log = "Survived %d arena bouts and earned the veteran rudis — choose your path as a free man!" % MAX_SLAVE_BOUTS
	clear_save()
	return {
		"outcome": "freed",
		"rudis_path": rudis_path,
		"crowd_rudis_chance": crowd_chance,
		"opponent_name": opp_name,
		"purse": purse,
		"base_purse": base_purse,
		"bonus_purse": bonus_purse,
		"bonus_share_pct": bonus_pct,
		"fame_gain": fame_gain,
		"clean_win": clean,
		"gear_wear": int(round(wear)),
		"remaining_hp": int(round(health)),
		"ludus_rank": ludus_rank_name(),
		"unlocked_role": Role.FREE_GLADIATOR,
		"newly_unlocked": newly_unlocked,
	}


static func format_year(y: int, latin: bool = false) -> String:
	return RomanUniverse.format_year(y, latin)


func quarter_name() -> String:
	return str(QUARTER_NAMES.get(clampi(quarter, 1, 4), "Q1 (Winter)"))


func current_date_label() -> String:
	return "%s · %s" % [format_year(year), quarter_name()]


func advance_quarter() -> void:
	week += 1
	quarter += 1
	if quarter > 4:
		quarter = 1
		year += 1
		if year == 0:
			year = 1
	_quarters_lived += 1
	if _quarters_lived >= 4:
		_quarters_lived -= 4
		fighter_age += 1
		lanista_age += 1
		if manages_roster():
			for i in roster.size():
				if bool(roster[i].get("alive", false)):
					roster[i]["age"] = int(roster[i].get("age", RomanUniverse.DEFAULT_FIGHTER_AGE)) + 1
	ensure_world_state()
	_sync_reserved_names()
	var tick := RomanUniverse.tick_world(world_state, year, quarter, seen_historical_events, _rng)
	_reconcile_fighter_names()
	var evs: Array = tick.get("historical_events", [])
	if not evs.is_empty():
		last_world_note = "%s — %s" % [str(evs[0]["title"]), str(evs[0]["summary"])]
	else:
		last_world_note = ""
	# Sprint 9 (Job 39): realistic quarterly detraining / stat decay & fresh workout hour budget.
	_apply_quarterly_decay_and_reset_hours()
	# Sprint 9 (Job 67): rented premises quarterly rent & fresh auctorati recruiting offers.
	if role == Role.LANISTA and premises_type == "rented":
		var rent_paid := mini(denarii, LT.PREMISES_RENT_QUARTERLY)
		if rent_paid > 0:
			denarii -= rent_paid
			record_ledger("rent", -rent_paid, "Quarterly yard/house rent")
	# Sprint 10 (Job 51): Free Gladiator insula rent & home recovery bonus.
	if role == Role.FREE_GLADIATOR:
		if free_housing == "insula":
			if denarii >= LT.INSULA_RENT_QUARTERLY:
				denarii -= LT.INSULA_RENT_QUARTERLY
				record_ledger("rent", -LT.INSULA_RENT_QUARTERLY, "Quarterly insula room rent")
			else:
				free_housing = "bunk"
				last_log = "Could not cover %dd insula rent — moved back to the ludus barracks bunk." % LT.INSULA_RENT_QUARTERLY
		var h_hp := float(LT.HOUSING_HP_BONUS.get(free_housing, 0.0))
		if h_hp > 0.0 and health > 0.0:
			health = minf(100.0, health + h_hp)
	if manages_roster():
		generate_lanista_auctorati_offers()


static func average_core_stats(stats: Dictionary) -> float:
	var total := 0.0
	for k in ["strength", "endurance", "skill", "speed", "toughness", "bravery"]:
		total += float(stats.get(k, 100))
	return total / 6.0


static func compute_ludus_rank(w: int, missios: int, avg_stats: float, total_bouts: int = -1) -> int:
	## Palus rank depends only on the fighter's bout record and real stats.
	if total_bouts < 0:
		total_bouts = w + missios
	total_bouts = maxi(total_bouts, w + missios)
	var win_rate := float(w) / float(total_bouts) if total_bouts > 0 else 0.0
	if w >= RANK_PRIMUS_WINS and win_rate >= RANK_HIGH_WIN_RATE and avg_stats >= RANK_PRIMUS_STATS:
		return LudusRank.PRIMUS_PALUS
	if w >= RANK_SECUNDUS_WINS and win_rate >= RANK_HIGH_WIN_RATE and avg_stats >= RANK_SECUNDUS_STATS:
		return LudusRank.SECUNDUS_PALUS
	if avg_stats >= RANK_VETERANUS_STATS and (w >= RANK_VETERANUS_WINS or (w + missios) >= RANK_VETERANUS_SURVIVED):
		return LudusRank.VETERANUS
	return LudusRank.TIRO


func ludus_rank() -> int:
	var w := wins
	var m := missio_count
	var l := losses
	if manages_roster():
		var f := selected_fighter()
		if not f.is_empty():
			w = int(f.get("wins", 0))
			m = int(f.get("missio_count", 0))
			l = int(f.get("losses", 0))
	# Every missio is also a recorded loss; don't count it twice.
	var total_bouts := w + maxi(l, m)
	return compute_ludus_rank(w, m, average_core_stats(effective_stats_100()), total_bouts)


func ludus_rank_name() -> String:
	return str(LUDUS_RANK_NAMES.get(ludus_rank(), "Tiro"))


func active_fighter_age() -> int:
	if manages_roster():
		var f := selected_fighter()
		if not f.is_empty():
			return int(f.get("age", fighter_age))
	return fighter_age


func active_aging_modifiers() -> Dictionary:
	return RomanUniverse.aging_modifiers(active_fighter_age())


func effective_stat_deltas() -> Dictionary:
	var am := active_aging_modifiers()
	return {
		"strength": strength_bonus,
		"speed": speed_bonus + float(am.get("speed_delta", 0.0)),
		"endurance": endurance_bonus + float(am["endurance_delta"]),
		"toughness": toughness_bonus,
		"skill": skill_bonus + float(am["skill_delta"]),
		"bravery": bravery_bonus,
	}


## 100-mean player stats (100 = population average; no arbitrary cap at 100). ASSUMED.
func effective_stats_100() -> Dictionary:
	var eff := effective_stat_deltas()
	return {
		"strength": maxi(35, int(round(100.0 + float(eff["strength"]) * 100.0))),
		"speed": maxi(35, int(round(100.0 + float(eff["speed"]) * 100.0))),
		"endurance": maxi(35, int(round(100.0 + float(eff["endurance"]) * 100.0))),
		"toughness": maxi(35, int(round(100.0 + float(eff["toughness"]) * 100.0))),
		"skill": maxi(35, int(round(100.0 + float(eff["skill"]) * 100.0))),
		"bravery": maxi(35, int(round(100.0 + float(eff["bravery"]) * 100.0))),
		"height_cm": active_fighter_height_cm(),
		"weight_kg": active_fighter_weight_kg(),
		"is_left_handed": active_fighter_is_left_handed(),
	}


func active_fighter_height_cm() -> int:
	if manages_roster():
		var f := selected_fighter()
		if not f.is_empty():
			return int(f.get("height_cm", height_cm))
	return height_cm


func active_fighter_weight_kg() -> float:
	if manages_roster():
		var f := selected_fighter()
		if not f.is_empty():
			return float(f.get("weight_kg", weight_kg))
	return weight_kg


func active_fighter_is_left_handed() -> bool:
	if manages_roster():
		var f := selected_fighter()
		if not f.is_empty():
			return bool(f.get("is_left_handed", false))
	return is_left_handed


func active_fighter_style_fit() -> Dictionary:
	return SF.best_class_for_stats(effective_stats_100())


func bonus_share_rate() -> float:
	if role == Role.SLAVE:
		return SLAVE_BONUS_SHARE
	if role == Role.FREE_GLADIATOR:
		return float(active_contract.get("bonus_share", FREE_BONUS_SHARE)) if has_active_contract() else FREE_BONUS_SHARE
	return 0.0


func compute_bout_payout(base_purse: int) -> Dictionary:
	var rate := bonus_share_rate()
	var bonus := int(round(float(base_purse) * rate)) if rate > 0.0 else 0
	return {
		"base_purse": base_purse,
		"bonus_share": rate,
		"bonus_share_pct": int(round(rate * 100.0)),
		"bonus_purse": bonus,
		"total_payout": base_purse + bonus,
	}


func has_active_contract() -> bool:
	return role == Role.FREE_GLADIATOR and not active_contract.is_empty() and int(active_contract.get("bouts_remaining", 0)) > 0


func is_class_locked_by_contract() -> bool:
	return has_active_contract()


func set_player_class(new_kind: int) -> bool:
	if is_class_locked_by_contract():
		return false
	player_kind = new_kind
	adapt_gear_to_class()
	return true


func train_cap_for_role() -> float:
	return TRAIN_CAP if role == Role.SLAVE else FREE_TRAIN_CAP


func max_gear_tier_for_role() -> int:
	return GearTier.FINE_FORGED if role == Role.SLAVE else GearTier.MASTERWORK


## Starts a fresh slave career in Capua, 73 BC (Phase 1 signature preserved).
func start_new(kind: int, rng_seed: int = 0) -> void:
	start_role(Role.SLAVE, kind, rng_seed)


## Starts a fresh career in any role (Slave, Free Gladiator, Lanista, or Political).
## Optional era_id selects a historical starting era from RomanUniverse.STARTING_ERAS.
func start_role(new_role: int, kind: int, rng_seed: int = 0, era_id: String = "", origin_id: String = "") -> void:
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	role = clampi(new_role, Role.SLAVE, Role.EMPEROR)
	active = true
	current_slot = 0
	player_kind = kind
	week = 1
	bout_number = 1
	wins = 0
	losses = 0
	missio_count = 0
	actions_left = ACTIONS_PER_WEEK
	status = "active"
	cause_of_death = ""
	forced_missio_roll = -1.0
	year = START_YEAR
	quarter = 1
	contracts.clear()
	selected_contract_index = 0
	active_contract = {}
	contract_offers.clear()
	roster.clear()
	selected_fighter_index = 0
	lanista_wins = 0
	lanista_milestone_reached = false
	scutarii_rep = 0
	parmularii_rep = 0
	cena_choice = ""
	last_faction_note = ""
	_reset_politics()
	active_wager = {}
	economy_ledger.clear()
	last_economy_note = ""
	fighter_age = RomanUniverse.DEFAULT_FIGHTER_AGE
	_quarters_lived = 0
	starting_era_id = "colosseum_80ad"
	# Job 48 (ASSUMED): realistic starting age per role.
	match role:
		Role.SLAVE:
			fighter_age = RomanUniverse.DEFAULT_FIGHTER_AGE
			lanista_age = _rng.randi_range(34, 46)
		Role.FREE_GLADIATOR:
			fighter_age = _rng.randi_range(22, 27)
			lanista_age = _rng.randi_range(34, 46)
		Role.LANISTA:
			fighter_age = RomanUniverse.DEFAULT_FIGHTER_AGE
			lanista_age = _rng.randi_range(32, 44)
		Role.EDITOR, Role.SENATOR:
			fighter_age = _rng.randi_range(32, 48)
			lanista_age = fighter_age
		Role.EMPEROR:
			fighter_age = 40
			lanista_age = 40
	player_talent = RomanUniverse.roll_talent(_rng)
	# Job 49 & Sprint 9 (Jobs 39, 61, 67): 5 tiered facilities, workout hours, fatigue, origins & premises.
	ludus_tier = 1 if is_political_role() else 0
	infirmary_tier = 1 if is_political_role() else 0
	kitchen_tier = 1 if (role == Role.FREE_GLADIATOR or is_political_role()) else 0
	barracks_tier = 1 if is_political_role() else 0
	armoury_tier = 0
	training_tools_tier = 0
	owned_by_real_ludus = (role == Role.FREE_GLADIATOR or is_political_role())
	slave_region_tier = 0
	last_transfer_record = {}
	transfer_history.clear()
	fight_history.clear()
	legacy_fights_unrecorded = 0
	last_slave_upgrade_note = ""
	fatigue = 0.0
	neglect_counts = {"strength": 0, "conditioning": 0, "weapon": 0}
	trained_this_quarter = {"strength": false, "conditioning": false, "weapon": false}
	last_decay_note_en = ""
	last_decay_note_la = ""
	emperor_abolition_phase = ""
	emperor_abolition_decree_year = 0
	premises_type = "rented" if role == Role.LANISTA else ("owned" if is_political_role() else "")
	hired_doctor_quarters = 0
	lanista_auctorati_offers.clear()
	if not origin_id.is_empty() and LT.ORIGINS.has(origin_id):
		slave_origin_id = origin_id
	else:
		slave_origin_id = LT.ORIGIN_IDS[_rng.randi_range(0, LT.ORIGIN_IDS.size() - 1)]
	sacramentum_taken = (role != Role.SLAVE)
	world_state = {}
	seen_historical_events.clear()
	last_world_note = ""
	name_seed = rng_seed if rng_seed != 0 else int(posmod(_rng.seed, 2147483647))
	player_name = RN.gladiator("%d:player" % name_seed)
	lanista_name = ""
	school_name = ""
	opponent_name = ""
	opponent_school = ""
	opponent_lanista = ""

	height_cm = SF.roll_height_cm(_rng)
	weight_kg = SF.roll_weight_kg(_rng, height_cm)
	is_left_handed = SF.roll_is_left_handed(_rng)
	player_potentials = SF.roll_potentials(_rng, height_cm, weight_kg)
	player_talent = float(player_potentials["overall"])
	lanista_assignment_reason_en = ""
	lanista_assignment_reason_la = ""
	match role:
		Role.SLAVE:
			fame = 0
			denarii = START_DENARII
			health = START_HEALTH
			gear_tier = GearTier.WORN
			gear_condition = 100.0
			# Job 54, 58 & 59: roll novice slave bell-curve stats & physique; lanista assigns best-fitting armatura.
			strength_bonus = snappedf(clampf(RomanUniverse.roll_normal(_rng, START_STRENGTH_DELTA, 0.085), -0.20, 0.16), 0.005)
			speed_bonus = snappedf(clampf(RomanUniverse.roll_normal(_rng, START_SPEED_DELTA, 0.085), -0.20, 0.16), 0.005)
			endurance_bonus = snappedf(clampf(RomanUniverse.roll_normal(_rng, START_ENDURANCE_DELTA, 0.085), -0.20, 0.16), 0.005)
			toughness_bonus = snappedf(clampf(RomanUniverse.roll_normal(_rng, START_TOUGHNESS_DELTA, 0.085), -0.20, 0.16), 0.005)
			skill_bonus = snappedf(clampf(RomanUniverse.roll_normal(_rng, START_SKILL_DELTA, 0.085), -0.20, 0.16), 0.005)
			bravery_bonus = snappedf(clampf(RomanUniverse.roll_normal(_rng, -0.02, 0.09), -0.20, 0.18), 0.005)
			# Sprint 9 (Job 41): apply Fik Meijer slave origin stat/peculium skew before lanista class assignment.
			var orig_d := LT.origin_data(slave_origin_id)
			strength_bonus = snappedf(clampf(strength_bonus + float(orig_d["str_delta"]), -0.20, 0.18), 0.005)
			toughness_bonus = snappedf(clampf(toughness_bonus + float(orig_d["tgh_delta"]), -0.20, 0.18), 0.005)
			skill_bonus = snappedf(clampf(skill_bonus + float(orig_d["skl_delta"]), -0.20, 0.18), 0.005)
			bravery_bonus = snappedf(clampf(bravery_bonus + float(orig_d["brv_delta"]), -0.20, 0.20), 0.005)
			denarii += int(orig_d["denarii_bonus"])
			var assigned := SF.best_class_for_stats(effective_stats_100())
			player_kind = int(assigned["kind"])
			lanista_assignment_reason_en = str(assigned["reason_en"])
			lanista_assignment_reason_la = str(assigned["reason_la"])
			schedule_next_bout()
			last_log = lanista_assignment_reason_en
		Role.FREE_GLADIATOR:
			fame = FREE_START_FAME
			denarii = FREE_START_DENARII
			health = START_HEALTH
			gear_tier = GearTier.STANDARD
			gear_condition = 100.0
			strength_bonus = 0.0
			speed_bonus = 0.0
			endurance_bonus = 0.0
			toughness_bonus = 0.0
			skill_bonus = 0.0
			bravery_bonus = 0.0
			for sk in ["strength", "toughness", "speed", "endurance", "skill", "bravery"]:
				player_potentials[sk] = maxf(float(player_potentials.get(sk, 1.0)), 1.02)  ## ASSUMED proven free fighter baseline potential
			generate_auctoramentum_offers()
			generate_contracts()
			last_log = "Free %s in Capua (%s). Sign an auctoramentum contract (25%% bonus share) to begin." % [
				Fighter.class_name_of(player_kind), current_date_label()]
		Role.LANISTA:
			# Job 67: a new Lanista opens bare rented premises with 0 fighters and must recruit from scratch.
			fame = LANISTA_START_FAME
			denarii = LANISTA_START_DENARII
			health = START_HEALTH
			gear_tier = GearTier.WORN
			gear_condition = 100.0
			roster = []
			selected_fighter_index = -1
			schedule_next_bout()
			last_log = "Opened your bare rented yard with 0 fighters. Visit the Slave Market or sign an auctoratus to recruit your first gladiator."
		Role.EDITOR, Role.SENATOR, Role.EMPEROR:
			_setup_political_start(kind)
			starting_era_id = "colosseum_80ad"
	if not era_id.is_empty() and RomanUniverse.has_era(era_id):
		var era := RomanUniverse.get_era(era_id)
		year = int(era["year"])
		quarter = int(era["quarter"])
		starting_era_id = era_id
		current_arena_id = str(era["arena_id"])
	if role == Role.SLAVE:
		assign_slave_bout_by_lanista()  # Job 46: era year decides which munera are active.
	world_state = RomanUniverse.create_initial_world(year, quarter, _rng)
	_assign_starting_school()
	_resolve_rival_school_collisions()
	_reconcile_fighter_names()
	match role:
		Role.SLAVE:
			last_log = "%s was bought into %s, run by %s, as a %s. Prepare for Bout 1." % [
				player_name, school_name, lanista_name, Fighter.class_name_of(player_kind)]
		Role.FREE_GLADIATOR:
			last_log = "%s, free %s of %s, %s, trains under %s. Sign an auctoramentum contract (25%% bonus share) to begin." % [
				player_name, Fighter.class_name_of(player_kind), school_name, current_date_label(), lanista_name]
		Role.LANISTA:
			generate_lanista_auctorati_offers()
			last_log = "%s opened %s (0 fighters). Visit the Slave Market or sign an auctoratus to recruit your first gladiator." % [
				lanista_name, school_name]
		Role.EDITOR, Role.SENATOR, Role.EMPEROR:
			last_log = "%s %s in %s, with %s. Assemble a munus card and host the headline bout." % [
				role_name(), lanista_name, current_date_label(), school_name]
	_refresh_quarter_hours()
	_record_initial_historical_events()


## Seamless continuation after winning the Rudis (Slave Bout 6 -> Free Gladiator).
func promote_to_free_gladiator() -> bool:
	if role != Role.SLAVE or status != "freed":
		return false
	role = Role.FREE_GLADIATOR
	active = true
	status = "active"
	advance_quarter()
	bout_number = 1
	denarii += RUDIS_FREEDOM_BONUS
	actions_left = ACTIONS_PER_WEEK
	active_contract = {}
	contracts.clear()
	selected_contract_index = 0
	generate_auctoramentum_offers()
	generate_contracts()
	last_log = "Freed with the Rudis (+%dd freedom purse)! Sign an auctoramentum contract (25%% bonus share)." % RUDIS_FREEDOM_BONUS
	save_to_disk()
	return true


## Sprint 2: After completing an auctoramentum contract, sign a new one as Free Gladiator.
func continue_as_free_gladiator() -> bool:
	if role != Role.FREE_GLADIATOR or status != "free_champion":
		return false
	active = true
	status = "active"
	advance_quarter()
	bout_number = 1
	actions_left = ACTIONS_PER_WEEK
	active_contract = {}
	contracts.clear()
	selected_contract_index = 0
	generate_auctoramentum_offers()
	generate_contracts()
	last_log = "Contract fulfilled! Choose a new auctoramentum contract for %s." % current_date_label()
	save_to_disk()
	return true


## Sprint 2: Honorable retirement as a free man after winning the Rudis or completing a contract.
func retire_as_free_man() -> bool:
	var can_retire := (role == Role.SLAVE and status == "freed") or (role == Role.FREE_GLADIATOR and status == "free_champion")
	if not can_retire:
		return false
	var leg := LegacyState.load_or_default(legacy_path)
	leg.record_free_retirement(fame)
	leg.save_to_disk(legacy_path)
	if role == Role.SLAVE:
		denarii += RUDIS_FREEDOM_BONUS
	status = "retired"
	active = false
	active_contract = {}
	last_log = "Retired honorably as a free man in %s with %d Wins, %d Fame, and %dd." % [
		current_date_label(), wins, fame, denarii]
	clear_save()
	return true


## Seamless promotion to Lanista — available both directly after earning the Rudis
## (3-way choice) AND after completing a Free Gladiator auctoramentum circuit.
## Job 67: Checks whether a freed gladiator / free champion can rent or buy premises to become a Lanista.
func can_found_school(premises_choice: String = "rented") -> Dictionary:
	var from_rudis := (role == Role.SLAVE and status == "freed")
	var from_free := (role == Role.FREE_GLADIATOR and (status == "free_champion" or status == "active"))
	if not from_rudis and not from_free:
		return {"ok": false, "cost": 0, "reason": "Only a freed rudiarius or free gladiator can open a school."}
	var cost := LT.PREMISES_BUY_COST if premises_choice == "owned" else LT.PREMISES_RENT_DEPOSIT
	var avail := denarii + (RUDIS_FREEDOM_BONUS if from_rudis else 0)
	if avail < cost:
		return {
			"ok": false,
			"cost": cost,
			"reason": "Need %dd to %s premises (have %dd). Work as a hired doctor or fight contracts to save up." % [
				cost, "buy" if premises_choice == "owned" else "rent", avail],
		}
	return {"ok": true, "cost": cost, "reason": ""}


## Job 67: Per Fik Meijer, a freed rudiarius can work as a hired doctor (trainer) inside
## an existing lanista's ludus to earn steady denarii before renting/buying their own house.
func work_as_hired_doctor() -> Dictionary:
	var allowed := (role == Role.FREE_GLADIATOR and active) or (role == Role.SLAVE and status == "freed") or (role == Role.FREE_GLADIATOR and status == "free_champion")
	if not allowed:
		return {"ok": false, "message": "Only a freed rudiarius or free gladiator can work as a hired doctor."}
	if role == Role.SLAVE and status == "freed":
		promote_to_free_gladiator()
	elif role == Role.FREE_GLADIATOR and status == "free_champion":
		active = true
		status = "active"
	var wage := LT.DOCTOR_QUARTER_WAGE
	denarii += wage
	hired_doctor_quarters += 1
	health = minf(START_HEALTH, health + 20.0)
	record_ledger("doctor_wage", wage, "Quarter wage as hired doctor in a ludus")
	advance_quarter()
	actions_left = ACTIONS_PER_WEEK
	last_log = "Worked a quarter as a hired doctor (+%dd wage; treasury now %dd). Save %dd to rent or %dd to buy your own house." % [
		wage, denarii, LT.PREMISES_RENT_DEPOSIT, LT.PREMISES_BUY_COST]
	save_to_disk()
	return {"ok": true, "wage": wage, "denarii": denarii, "message": last_log}


## Sprint 10 (Job 51): Slave cell status label (locked stone cell for tiro, freer quarters for veteran).
func slave_cell_status_label(latin: bool = false) -> String:
	var rk := ludus_rank()
	if rk == LudusRank.TIRO:
		return "Cella Clausa (Tiro — custodia nocturna)" if latin else "Locked Stone Cell (Tiro — guarded at night)"
	elif rk == LudusRank.VETERANUS:
		return "Cella Cortis (Veteranus — aditus liberior)" if latin else "Courtyard Cell (Veteranus — freer yard access)"
	return "Cella Primoris (%s — honor ludi)" % ludus_rank_name() if latin else "Senior Cell (%s — honoured quarters)" % ludus_rank_name()


## Sprint 10 (Job 51): Free Gladiator residence label & housing actions.
func free_housing_label(latin: bool = false) -> String:
	var table: Dictionary = LT.HOUSING_NAMES_LA if latin else LT.HOUSING_NAMES_EN
	return str(table.get(free_housing, table["bunk"]))


func can_rent_insula() -> bool:
	return active and role == Role.FREE_GLADIATOR and free_housing == "bunk" and denarii >= LT.INSULA_RENT_QUARTERLY


func rent_insula() -> Dictionary:
	if role != Role.FREE_GLADIATOR:
		return {"ok": false, "message": "Only a Free Gladiator rents an insula room."}
	if free_housing == "insula":
		return {"ok": false, "message": "You already rent an insula room."}
	if free_housing == "domus":
		return {"ok": false, "message": "You already own a private domus house."}
	if denarii < LT.INSULA_RENT_QUARTERLY:
		return {"ok": false, "message": "Need %dd for first quarter's insula rent (have %dd)." % [LT.INSULA_RENT_QUARTERLY, denarii]}
	denarii -= LT.INSULA_RENT_QUARTERLY
	free_housing = "insula"
	record_ledger("rent", -LT.INSULA_RENT_QUARTERLY, "Rented an insula room")
	last_log = "Rented an insula room (-%dd/quarter). Commute to your contracted ludus for training and medicus care." % LT.INSULA_RENT_QUARTERLY
	save_to_disk()
	return {"ok": true, "cost": LT.INSULA_RENT_QUARTERLY, "housing": free_housing, "message": last_log}


func can_buy_domus() -> bool:
	return active and role == Role.FREE_GLADIATOR and free_housing != "domus" and denarii >= LT.DOMUS_BUY_COST


func buy_domus() -> Dictionary:
	if role != Role.FREE_GLADIATOR:
		return {"ok": false, "message": "Only a Free Gladiator can buy a fighter's domus."}
	if free_housing == "domus":
		return {"ok": false, "message": "You already own a domus house."}
	if denarii < LT.DOMUS_BUY_COST:
		return {"ok": false, "message": "Need %dd to buy a modest domus house (have %dd)." % [LT.DOMUS_BUY_COST, denarii]}
	denarii -= LT.DOMUS_BUY_COST
	free_housing = "domus"
	record_ledger("premises", -LT.DOMUS_BUY_COST, "Bought a private domus house")
	last_log = "Bought your own domus house (-%dd). No quarterly rent and stronger home recovery between bouts." % LT.DOMUS_BUY_COST
	save_to_disk()
	return {"ok": true, "cost": LT.DOMUS_BUY_COST, "housing": free_housing, "message": last_log}


func can_move_to_bunk() -> bool:
	return active and role == Role.FREE_GLADIATOR and free_housing == "insula"


func move_to_bunk() -> Dictionary:
	if not can_move_to_bunk():
		return {"ok": false, "message": "Not currently renting an insula room."}
	free_housing = "bunk"
	last_log = "Gave up your insula lease and returned to the contracted ludus barracks bunk (0 rent)."
	save_to_disk()
	return {"ok": true, "housing": free_housing, "message": last_log}


## Job 67: Buy out a rented yard/house so you own it outright (0 quarterly rent, unlocks Tier 3 yard).
func buy_out_rented_premises() -> Dictionary:
	if role != Role.LANISTA or premises_type != "rented":
		return {"ok": false, "message": "You do not have rented premises to buy out."}
	var cost := LT.PREMISES_BUY_COST - LT.PREMISES_RENT_DEPOSIT
	if denarii < cost:
		return {"ok": false, "message": "Need %dd to buy out your premises (have %dd)." % [cost, denarii]}
	denarii -= cost
	premises_type = "owned"
	record_ledger("premises", -cost, "Bought out rented yard/house outright")
	last_log = "Bought your yard/house outright (-%dd). No more quarterly rent; Imperial Complex unlocked." % cost
	save_to_disk()
	return {"ok": true, "cost": cost, "message": last_log}


func promote_to_lanista(premises_choice: String = "rented") -> bool:
	var check := can_found_school(premises_choice)
	if not bool(check["ok"]):
		last_log = str(check["reason"])
		return false
	var from_rudis := (role == Role.SLAVE and status == "freed")
	var leg := LegacyState.load_or_default(legacy_path)
	leg.record_lanista_founded(fame)
	leg.save_to_disk(legacy_path)
	var cost := int(check["cost"])
	if from_rudis:
		denarii += RUDIS_FREEDOM_BONUS
	denarii -= cost
	premises_type = "owned" if premises_choice == "owned" else "rented"
	role = Role.LANISTA
	active = true
	status = "active"
	_found_own_school()
	# Job 67: Newly rented/bought house starts completely bare (tier 0 facilities) and with 0 fighters.
	ludus_tier = 0
	infirmary_tier = 0
	kitchen_tier = 0
	barracks_tier = 0
	armoury_tier = 0
	training_tools_tier = 0
	owned_by_real_ludus = false
	roster = []
	selected_fighter_index = -1
	bout_number = 1
	lanista_wins = 0
	lanista_milestone_reached = false
	actions_left = ACTIONS_PER_WEEK
	active_contract = {}
	contract_offers.clear()
	contracts.clear()
	selected_contract_index = 0
	record_ledger("premises", -cost, "Opened %s (%s premises)" % [school_name, premises_type])
	advance_quarter()
	schedule_next_bout()
	last_log = "%s opened %s (%s premises, -%dd) with 0 fighters. Visit the Slave Market or sign an auctoratus to recruit your first gladiator." % [
		lanista_name, school_name, premises_type, cost]
	save_to_disk()
	return true

## Syncs current_arena_id and timeline_index to career progression.
func _sync_arena_and_timeline() -> void:
	current_arena_id = HistoricalData.career_arena_for(role, bout_number, lanista_wins)
	timeline_index = HistoricalData.career_timeline_index_for(role, bout_number, lanista_wins)


func current_arena_data() -> Dictionary:
	return HistoricalData.get_amphitheatre(current_arena_id)


func current_milestone() -> Dictionary:
	return HistoricalData.get_milestone(timeline_index)


## Schedules a realistic Roman opponent for the current bout_number.
func schedule_next_bout() -> void:
	_sync_arena_and_timeline()
	if role == Role.FREE_GLADIATOR:
		generate_contracts()
		return
	var allowed: Array = Fighter.allowed_opponents(player_kind)
	if allowed.is_empty():
		opponent_kind = player_kind
	else:
		opponent_kind = int(allowed[_rng.randi_range(0, allowed.size() - 1)])
	opponent_rank = str(current_bout_spec()["rank"])
	_assign_opponent_name()
	opponent_age = clampi(19 + bout_number + posmod(RN.stable_hash(opponent_name + str(week)), 9), 18, 36)
	if role == Role.SLAVE:
		assign_slave_bout_by_lanista()


## Job 46: A Slave never picks a venue or a contract. The lanista books the bout
## and sends the Slave to whichever active regional munus he thinks fits: smaller
## provincial arenas for a tiro, bigger famous arenas as the Slave's rank and bout
## number rise. Deterministic (no RNG consumed), so older bout sequences stay the same.
func assign_slave_bout_by_lanista() -> void:
	if role != Role.SLAVE:
		return
	var candidates: Array[Dictionary] = []
	for m in active_regional_munera():
		candidates.append(m)
	if candidates.is_empty():
		for id in HistoricalData.AMPHITHEATRE_ORDER:
			if RomanUniverse.is_venue_active(str(id), year):
				candidates.append({"arena_id": str(id), "capacity_num": int(HistoricalData.get_amphitheatre(str(id)).get("capacity_num", 10000))})
	if candidates.is_empty():
		return
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca := int(a.get("capacity_num", 0))
		var cb := int(b.get("capacity_num", 0))
		if ca == cb:
			return str(a["arena_id"]) < str(b["arena_id"])
		return ca < cb)
	var n := candidates.size()
	# Progress 0..1 across the 6 Slave bouts, nudged up by ludus rank.
	var progress := clampf(float(bout_number - 1) / float(maxi(1, TOTAL_BOUTS - 1)), 0.0, 1.0)
	progress = clampf(progress + 0.08 * float(ludus_rank()), 0.0, 1.0)
	var centre := int(round(progress * float(n - 1)))
	var span := maxi(1, n / 6)  # lanista's choice within a band around that level
	var lo := clampi(centre - span, 0, n - 1)
	var hi := clampi(centre + span, 0, n - 1)
	var pick := lo + posmod(bout_number * 7 + quarter * 3 + year, hi - lo + 1)
	current_arena_id = str(candidates[pick]["arena_id"])


## Job 46: Without Infirmary / Equipment buttons, the lanista looks after a Slave
## between bouts: the medicus treats wounds (better care for a more valuable,
## higher-ranked fighter) and the issued gear is serviced. Idempotent.
func apply_slave_lanista_care() -> bool:
	if role != Role.SLAVE or not active:
		return false
	var changed := false
	var target := SLAVE_CARE_HP_BY_RANK[clampi(ludus_rank(), 0, SLAVE_CARE_HP_BY_RANK.size() - 1)]
	if health < target:
		health = target
		changed = true
	if gear_condition < SLAVE_CARE_GEAR_CONDITION:
		gear_condition = SLAVE_CARE_GEAR_CONDITION
		changed = true
	if changed:
		last_log = (last_log + " " if not last_log.is_empty() else "") + "Your lanista had the medicus treat your wounds and serviced your issued gear."
	return changed


## Sprint 2: Generates 3 real auctoramentum contract offers (fixed bout count,
## locked gladiator weapon class, signing fee, purse per bout, 25% bonus share).
func generate_auctoramentum_offers() -> void:
	contract_offers.clear()
	var alt_kind := _pick_recruit_kind(player_kind)
	var specs := [
		{
			"id": "short_3",
			"label": "Short Auctoramentum",
			"bouts_total": 3,               ## ASSUMED: 3-bout seasonal contract.
			"bouts_remaining": 3,
			"locked_class": player_kind,
			"signing_fee": 15,              ## ASSUMED: upfront signing bonus.
			"purse_per_bout": 24,           ## ASSUMED: base purse per bout.
			"fame_per_bout": 14,            ## ASSUMED: base fame per bout.
			"bonus_share": FREE_BONUS_SHARE,
			"tier": "short",
		},
		{
			"id": "standard_5",
			"label": "Standard Auctoramentum",
			"bouts_total": 5,               ## ASSUMED: 5-bout full-year contract.
			"bouts_remaining": 5,
			"locked_class": player_kind,
			"signing_fee": 25,              ## ASSUMED: upfront signing bonus.
			"purse_per_bout": 30,           ## ASSUMED: base purse per bout.
			"fame_per_bout": 18,            ## ASSUMED: base fame per bout.
			"bonus_share": FREE_BONUS_SHARE,
			"tier": "standard",
		},
		{
			"id": "grand_8",
			"label": "Grand Auctoramentum",
			"bouts_total": 8,               ## ASSUMED: 8-bout multi-year star contract.
			"bouts_remaining": 8,
			"locked_class": alt_kind,
			"signing_fee": 45,              ## ASSUMED: upfront signing bonus.
			"purse_per_bout": 38,           ## ASSUMED: base purse per bout.
			"fame_per_bout": 24,            ## ASSUMED: base fame per bout.
			"bonus_share": FREE_BONUS_SHARE,
			"tier": "grand",
		},
	]
	for s in specs:
		contract_offers.append(s)


func sign_auctoramentum(offer_index: int) -> Dictionary:
	if role != Role.FREE_GLADIATOR or not active:
		return {"ok": false, "message": "Only an active Free Gladiator can sign an auctoramentum."}
	if has_active_contract():
		return {"ok": false, "message": "Already bound by an active auctoramentum."}
	if offer_index < 0 or offer_index >= contract_offers.size():
		return {"ok": false, "message": "Invalid contract offer."}
	var chosen: Dictionary = contract_offers[offer_index].duplicate(true)
	active_contract = chosen
	player_kind = int(chosen["locked_class"])
	adapt_gear_to_class()
	var fee := int(chosen.get("signing_fee", 0))
	denarii += fee
	bout_number = 1
	generate_contracts()
	last_log = "Signed %s (%d bouts, locked %s, +%dd fee, 25%% bonus share)." % [
		str(chosen["label"]),
		int(chosen["bouts_total"]),
		Fighter.class_name_of(player_kind),
		fee,
	]
	save_to_disk()
	return {"ok": true, "contract": active_contract, "message": last_log}


## Generates 2 realistic bout contracts for the current Free Gladiator quarter.
func generate_contracts() -> void:
	_sync_arena_and_timeline()
	contracts.clear()
	var idx := clampi(bout_number - 1, 0, FREE_BOUT_LADDER.size() - 1)
	var base: Dictionary = FREE_BOUT_LADDER[idx]
	var allowed: Array = Fighter.allowed_opponents(player_kind)
	var kind_std: int = player_kind if allowed.is_empty() else int(allowed[_rng.randi_range(0, allowed.size() - 1)])
	var kind_high: int = kind_std
	if allowed.size() > 1:
		var alt: Array = []
		for k in allowed:
			if int(k) != kind_std:
				alt.append(int(k))
		if not alt.is_empty():
			kind_high = int(alt[_rng.randi_range(0, alt.size() - 1)])

	var base_purse := int(active_contract.get("purse_per_bout", int(base["purse"]))) if has_active_contract() else int(base["purse"])
	var base_fame := int(active_contract.get("fame_per_bout", int(base["fame"]))) if has_active_contract() else int(base["fame"])
	var std_contract := {
		"tier": "standard",
		"label": "Standard Contract",
		"opponent_kind": kind_std,
		"rank": str(base["rank"]),
		"reaction_time": float(base["reaction_time"]),
		"block_chance": float(base["block_chance"]),
		"stat_delta": float(base["stat_delta"]),
		"gear_tier": int(base["gear_tier"]),
		"purse": base_purse,
		"fame": base_fame,
	}
	var high_gear := mini(int(base["gear_tier"]) + 1, GearTier.MASTERWORK)
	var high_contract := {
		"tier": "high_stakes",
		"label": "High-Stakes Contract",
		"opponent_kind": kind_high,
		"rank": "Elite " + str(base["rank"]),
		"reaction_time": maxf(0.16, float(base["reaction_time"]) - 0.03),
		"block_chance": minf(0.94, float(base["block_chance"]) + 0.04),
		"stat_delta": float(base["stat_delta"]) + 0.04,
		"gear_tier": high_gear,
		"purse": int(round(float(base["purse"]) * 1.45)),
		"fame": int(round(float(base["fame"]) * 1.50)),
	}
	contracts = [std_contract, high_contract]
	selected_contract_index = 0
	_assign_contract_names()
	_apply_selected_contract()


func select_contract(index: int) -> bool:
	if role != Role.FREE_GLADIATOR or index < 0 or index >= contracts.size():
		return false
	selected_contract_index = index
	_apply_selected_contract()
	var c := current_contract()
	last_log = "Selected %s: vs %s (%dd, +%d Fame)." % [
		str(c["label"]), opponent_display_name(),
		int(c["purse"]), int(c["fame"])]
	return true


func current_contract() -> Dictionary:
	if contracts.is_empty():
		return {}
	var idx := clampi(selected_contract_index, 0, contracts.size() - 1)
	return contracts[idx]


func _apply_selected_contract() -> void:
	var c := current_contract()
	if c.is_empty():
		return
	opponent_kind = int(c["opponent_kind"])
	opponent_rank = str(c["rank"])
	if c.has("opponent_name"):
		opponent_name = RN.clean(c.get("opponent_name", ""))
		opponent_school = RN.clean(c.get("opponent_school", ""))
		opponent_lanista = RN.clean(c.get("opponent_lanista", ""))


func current_bout_spec() -> Dictionary:
	if role == Role.FREE_GLADIATOR and not contracts.is_empty():
		return current_contract()
	if role == Role.LANISTA or is_political_role():
		var l_idx := clampi(bout_number - 1, 0, LANISTA_BOUT_LADDER.size() - 1)
		return LANISTA_BOUT_LADDER[l_idx]
	var idx := clampi(bout_number - 1, 0, BOUT_LADDER.size() - 1)
	return BOUT_LADDER[idx]


## Combined Layer 2 weapon/armour/block multipliers from gear tier + condition (Job 18).
static func gear_multipliers(tier: int, condition: float) -> Dictionary:
	var safe_tier := clampi(tier, GearTier.WORN, GearTier.MASTERWORK)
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


func active_fighter_display_name() -> String:
	if emperor_fights_personally():
		return "the Emperor %s (%s)" % [lanista_name, Fighter.class_name_of(player_kind)]
	if manages_roster():
		var f := selected_fighter()
		if not f.is_empty():
			return "%s (%s)" % [str(f.get("name", player_name)), Fighter.class_name_of(int(f["kind"]))]
	var n := player_name
	if RN.is_generic_fighter(n):
		n = RN.gladiator("%d:player" % name_seed)
	return "%s (%s)" % [n, Fighter.class_name_of(player_kind)]


func can_enter_arena() -> bool:
	if not active:
		return false
	if is_political_role():
		# Sprint 5: a political headline bout needs a valid, paid munus card.
		if not munus_card_ready or not bool(PoliticsDecree.validate_munus_card(last_card_tiers)["ok"]):
			return false
		if emperor_fights_personally():
			return true
		var pf := selected_fighter()
		return not pf.is_empty() and bool(pf.get("alive", false))
	if role == Role.LANISTA:
		var f := selected_fighter()
		return not f.is_empty() and bool(f.get("alive", false))
	return true


func player_modifiers() -> Dictionary:
	if manages_roster():
		_sync_from_selected_fighter()
	var eff := effective_stat_deltas()
	return {
		"strength_delta": float(eff["strength"]),
		"speed_delta": float(eff["speed"]),
		"endurance_delta": float(eff["endurance"]),
		"toughness_delta": float(eff["toughness"]),
		"skill_delta": float(eff["skill"]),
		"bravery_delta": float(eff["bravery"]),
		"height_cm": active_fighter_height_cm(),
		"weight_kg": active_fighter_weight_kg(),
		"is_left_handed": active_fighter_is_left_handed(),
		"gear_tier": gear_tier,
		"gear_condition": gear_condition,
		"gear_slots": gear_equipped.duplicate(true),
		"start_health": health,
	}


func opponent_modifiers() -> Dictionary:
	var spec := current_bout_spec()
	var d := float(spec["stat_delta"])
	var opp_phys := SF.backfill_physique("%s:%d:%d" % [opponent_name, week, opponent_kind], opponent_kind)
	opponent_height_cm = int(opp_phys["height_cm"])
	opponent_weight_kg = float(opp_phys["weight_kg"])
	var opp_rng := RandomNumberGenerator.new()
	opp_rng.seed = int(abs(("%s:%d" % [opponent_name, week]).hash())) + 6500
	opponent_is_left_handed = SF.roll_is_left_handed(opp_rng)
	return {
		"strength_delta": d,
		"speed_delta": d,
		"endurance_delta": d,
		"toughness_delta": d,
		"skill_delta": d,
		"bravery_delta": d * 0.5,
		"height_cm": opponent_height_cm,
		"weight_kg": opponent_weight_kg,
		"is_left_handed": opponent_is_left_handed,
		"gear_tier": int(spec["gear_tier"]),
		"gear_condition": 100.0,
		"gear_slots": GearItems.default_equipped(opponent_kind, int(spec["gear_tier"])),
	}


const AI_REACTION_SCALE := CombatSpeed.AI_CAREER_REACTION_SCALE  ## ASSUMED: see combat_speed.gd

func opponent_ai_profile() -> Dictionary:
	var spec := current_bout_spec()
	return {
		"reaction_time": float(spec["reaction_time"]) * AI_REACTION_SCALE,
		"correct_block_chance": float(spec["block_chance"]),
	}


# ---------------------------------------------------------------------------
# Lanista Roster Management (Phase 2)
# ---------------------------------------------------------------------------

func _make_roster_fighter(
	f_name: String,
	kind: int,
	tier: int,
	str_b: float,
	end_b: float,
	skl_b: float
) -> Dictionary:
	if RN.is_generic_fighter(f_name):
		f_name = RN.gladiator("%d:new:%d:%d" % [name_seed, week, roster.size()], _career_fighter_names(true))
	var rf_h := SF.roll_height_cm(_rng)
	var rf_w := SF.roll_weight_kg(_rng, rf_h)
	var rf_pots := SF.roll_potentials(_rng, rf_h, rf_w)
	for sk in ["strength", "toughness", "speed", "endurance", "skill", "bravery"]:
		rf_pots[sk] = maxf(float(rf_pots.get(sk, 1.0)), 0.98)  ## ASSUMED vetted ludus recruit baseline potential
	return {
		"name": f_name,
		"kind": kind,
		"health": START_HEALTH,
		"gear_tier": tier,
		"gear_condition": 100.0,
		"gear_equipped": GearItems.default_equipped(kind, tier),
		"gear_owned": GearItems.default_owned(kind, tier),
		"strength_bonus": str_b,
		"speed_bonus": snappedf(clampf(RomanUniverse.roll_normal(_rng, str_b, 0.05), -0.18, 0.18), 0.005),
		"endurance_bonus": end_b,
		"toughness_bonus": snappedf(clampf(RomanUniverse.roll_normal(_rng, end_b, 0.05), -0.18, 0.18), 0.005),
		"skill_bonus": skl_b,
		"bravery_bonus": snappedf(clampf(RomanUniverse.roll_normal(_rng, 0.0, 0.06), -0.18, 0.18), 0.005),
		"height_cm": rf_h,
		"weight_kg": rf_w,
		"is_left_handed": SF.roll_is_left_handed(_rng),
		"wins": 0,
		"losses": 0,
		"missio_count": 0,
		"age": clampi(18 + posmod(RN.stable_hash(f_name + str(week)), 9), 18, 28),
		"talent": float(rf_pots["overall"]),
		"potentials": rf_pots,
		"alive": true,
	}


func _pick_unused_name(extra_used: Array = []) -> String:
	var used: Array = extra_used.duplicate()
	used.append_array(_career_fighter_names(true))
	var pool: Array = []
	for n in ROSTER_NAMES:
		if not RN.contains_name(used, n):
			pool.append(n)
	if pool.is_empty():
		return RN.gladiator("%d:roster:%d:%d" % [name_seed, week, roster.size()], used)
	return str(pool[_rng.randi_range(0, pool.size() - 1)])


func _pick_recruit_kind(avoid_kind: int = -1) -> int:
	var pool: Array = []
	for k in Fighter.CLASS_ORDER:
		if int(k) != avoid_kind:
			pool.append(int(k))
	if pool.is_empty():
		return int(Fighter.CLASS_ORDER[0])
	return int(pool[_rng.randi_range(0, pool.size() - 1)])


func living_roster_indices() -> Array[int]:
	var out: Array[int] = []
	for i in roster.size():
		if bool(roster[i].get("alive", false)):
			out.append(i)
	return out


func living_roster_count() -> int:
	return living_roster_indices().size()


func selected_fighter() -> Dictionary:
	if not manages_roster() or roster.is_empty():
		return {}
	if selected_fighter_index < 0 or selected_fighter_index >= roster.size():
		return {}
	return roster[selected_fighter_index]


func _sync_from_selected_fighter() -> void:
	var f := selected_fighter()
	if f.is_empty():
		return
	player_kind = int(f["kind"])
	health = float(f["health"])
	_gear_sync_lock = true
	gear_tier = int(f["gear_tier"])
	_gear_sync_lock = false
	gear_condition = float(f["gear_condition"])
	_load_fighter_gear(f)
	strength_bonus = float(f["strength_bonus"])
	speed_bonus = float(f.get("speed_bonus", 0.0))
	endurance_bonus = float(f["endurance_bonus"])
	toughness_bonus = float(f.get("toughness_bonus", 0.0))
	skill_bonus = float(f["skill_bonus"])
	bravery_bonus = float(f.get("bravery_bonus", 0.0))
	height_cm = int(f.get("height_cm", int(SF.HEIGHT_MEAN_CM)))
	weight_kg = float(f.get("weight_kg", SF.WEIGHT_MEAN_KG))
	is_left_handed = bool(f.get("is_left_handed", false))
	if f.has("potentials") and f["potentials"] is Dictionary and not (f["potentials"] as Dictionary).is_empty():
		player_potentials = (f["potentials"] as Dictionary).duplicate(true)
		player_talent = float(player_potentials.get("overall", float(f.get("talent", 1.0))))


func _sync_to_selected_fighter() -> void:
	if not manages_roster() or selected_fighter_index < 0 or selected_fighter_index >= roster.size():
		return
	var f: Dictionary = roster[selected_fighter_index]
	f["kind"] = player_kind
	f["health"] = health
	f["gear_tier"] = gear_tier
	f["gear_condition"] = gear_condition
	f["gear_equipped"] = gear_equipped.duplicate(true)
	f["gear_owned"] = gear_owned.duplicate()
	f["strength_bonus"] = strength_bonus
	f["speed_bonus"] = speed_bonus
	f["endurance_bonus"] = endurance_bonus
	f["toughness_bonus"] = toughness_bonus
	f["skill_bonus"] = skill_bonus
	f["bravery_bonus"] = bravery_bonus
	f["height_cm"] = height_cm
	f["weight_kg"] = weight_kg
	f["is_left_handed"] = is_left_handed
	if not player_potentials.is_empty():
		f["potentials"] = player_potentials.duplicate(true)
		f["talent"] = float(player_potentials.get("overall", player_talent))
	roster[selected_fighter_index] = f


func select_fighter(index: int) -> bool:
	if not manages_roster() or index < 0 or index >= roster.size():
		return false
	if not bool(roster[index].get("alive", false)):
		return false
	selected_fighter_index = index
	_sync_from_selected_fighter()
	if not Fighter.is_realistic_pairing(player_kind, opponent_kind):
		schedule_next_bout()
	last_log = "Selected %s (%s) as active fighter." % [
		str(roster[index]["name"]), Fighter.class_name_of(player_kind)]
	return true


func barracks_roster_capacity() -> int:
	return LT.barracks_capacity_for_tier(barracks_tier)


func can_recruit() -> bool:
	if not active or not manages_roster():
		return false
	if living_roster_count() >= barracks_roster_capacity():
		return false
	if denarii < RECRUIT_COST:
		return false
	# Allow recruiting with 0 actions only in the emergency case of 0 living fighters.
	return actions_left > 0 or living_roster_count() == 0


func recruit_gladiator(preferred_kind: int = -1) -> Dictionary:
	if not can_recruit():
		return {"ok": false, "message": "Cannot recruit right now."}
	if actions_left > 0:
		actions_left -= 1
	denarii -= RECRUIT_COST
	var kind := preferred_kind if preferred_kind >= 0 else _pick_recruit_kind(player_kind)
	var new_name := _pick_unused_name()
	var rookie := _make_roster_fighter(
		new_name, kind, GearTier.WORN,
		START_STRENGTH_DELTA, START_ENDURANCE_DELTA, START_SKILL_DELTA
	)
	var placed_idx := -1
	for i in roster.size():
		if not bool(roster[i].get("alive", false)):
			roster[i] = rookie
			placed_idx = i
			break
	if placed_idx < 0:
		roster.append(rookie)
		placed_idx = roster.size() - 1
	var cur := selected_fighter()
	if cur.is_empty() or not bool(cur.get("alive", false)):
		selected_fighter_index = placed_idx
		_sync_from_selected_fighter()
		if not Fighter.is_realistic_pairing(player_kind, opponent_kind):
			schedule_next_bout()
	last_log = "Recruited %s (%s) to %s (-%dd)." % [
		new_name, Fighter.class_name_of(kind), school_name, RECRUIT_COST]
	return {"ok": true, "message": last_log, "index": placed_idx}


# ---------------------------------------------------------------------------
# Between-fight Ludus actions (work for Slave, Free Gladiator & selected Lanista fighter)
# ---------------------------------------------------------------------------

func _has_living_active_fighter() -> bool:
	if not manages_roster():
		return true
	var f := selected_fighter()
	return not f.is_empty() and bool(f.get("alive", false))


## Job 66: Active fighter's 4-domain & 6-stat correlated potentials (auto-backfilled if missing).
func active_fighter_potentials() -> Dictionary:
	if manages_roster():
		var f := selected_fighter()
		if not f.is_empty():
			var fp = f.get("potentials", {})
			if fp is Dictionary and not (fp as Dictionary).is_empty():
				return fp
			var bf := SF.backfill_potentials(str(f.get("name", "roster")), float(f.get("talent", 1.0)), int(f.get("height_cm", int(SF.HEIGHT_MEAN_CM))), float(f.get("weight_kg", SF.WEIGHT_MEAN_KG)))
			f["potentials"] = bf
			return bf
	if player_potentials.is_empty():
		player_potentials = SF.backfill_potentials("%s:%d" % [player_name, name_seed], player_talent, height_cm, weight_kg)
	return player_potentials


## Job 66: Shared per-stat physiological ceiling (100-mean) using facilities & doctores,
## identical to RomanUniverse AI training.
func stat_ceiling_100(stat: String) -> float:
	var pots := active_fighter_potentials()
	var p_mult := float(pots.get(stat, active_fighter_talent()))
	var doctores_bonus := 1.35 + float(clampi(ludus_tier, 0, 3)) * 0.08  ## ASSUMED Capua doctores/yard coaching bonus
	# Proven Free Gladiators / Lanista starters have at least basic conditioning headroom (105) if not explicitly overridden.
	return SF.effective_stat_ceiling_100(p_mult, training_facility_multiplier(), doctores_bonus)


func _max_bonus_for_ceiling(stat: String, cap: float) -> float:
	var ceil_100 := stat_ceiling_100(stat)
	var eff := effective_stat_deltas()
	var cur_bonus := 0.0
	match stat:
		"strength": cur_bonus = strength_bonus
		"speed": cur_bonus = speed_bonus
		"endurance": cur_bonus = endurance_bonus
		"toughness": cur_bonus = toughness_bonus
		"skill": cur_bonus = skill_bonus
	var non_bonus := float(eff.get(stat, 0.0)) - cur_bonus
	var ceil_bonus := (ceil_100 - 100.0) / 100.0 - non_bonus
	return minf(cap, ceil_bonus)


## Job 82: training availability depends only on the current lanista's facilities.
func training_available_at_ludus(action_id: String) -> bool:
	var drill := str(LT.STAT_TRAINING_FACILITY.get(action_id, action_id))
	return bool(LT.is_drill_unlocked(drill, ludus_tier, training_tools_tier, owned_by_real_ludus, false)["unlocked"])


func can_train(stat: String) -> bool:
	if not active or actions_left <= 0 or not _has_living_active_fighter():
		return false
	if quarter_hours_left < LT.SINGLE_STAT_TRAIN_HOURS or fatigue >= LT.FATIGUE_HARD_LIMIT:
		return false
	if not training_available_at_ludus("train_" + stat):
		return false
	var cap := train_cap_for_role()
	var max_b := _max_bonus_for_ceiling(stat, cap)
	match stat:
		"strength":
			return strength_bonus < max_b - 0.002
		"speed":
			return speed_bonus < max_b - 0.002
		"endurance":
			return endurance_bonus < max_b - 0.002
		"toughness":
			return toughness_bonus < max_b - 0.002
		"skill":
			return skill_bonus < max_b - 0.002
		_:
			return false


func train(stat: String) -> Dictionary:
	if not can_train(stat):
		return {"ok": false, "message": "Cannot train %s right now." % stat}
	actions_left -= 1
	var cap := train_cap_for_role()
	var max_b := _max_bonus_for_ceiling(stat, cap)
	var cur_100 := float(effective_stats_100().get(stat, 100))
	var ceil_100 := stat_ceiling_100(stat)
	var age_f := RomanUniverse.growth_age_factor(active_fighter_age())
	var taper := SF.stat_training_taper(cur_100, ceil_100, age_f)
	var stat_pot := float(active_fighter_potentials().get(stat, active_fighter_talent()))
	var raw_step := TRAIN_STEP * stat_pot * training_facility_multiplier() * taper
	var step := snappedf(clampf(raw_step, 0.01, TRAIN_STEP * 1.85), 0.005)
	match stat:
		"strength":
			strength_bonus = minf(max_b, strength_bonus + step)
			last_log = "Trained with double-weight wooden weapons, heavy cratis shield & halteres weights. Strength is now %d / %d." % [int(effective_stats_100()["strength"]), int(round(ceil_100))]
		"speed":
			speed_bonus = minf(max_b, speed_bonus + step)
			last_log = "Ran courtyard sand sprints, footwork ladders & explosive lunge drills. Speed is now %d / %d." % [int(effective_stats_100()["speed"]), int(round(ceil_100))]
		"endurance":
			endurance_bonus = minf(max_b, endurance_bonus + step)
			last_log = "Completed courtyard running laps, calisthenics & hordearii conditioning. Endurance is now %d / %d." % [int(effective_stats_100()["endurance"]), int(round(ceil_100))]
		"toughness":
			toughness_bonus = minf(max_b, toughness_bonus + step)
			last_log = "Hardened frame on hordearii barley diet & heavy-contact drills. Toughness is now %d / %d." % [int(effective_stats_100()["toughness"]), int(round(ceil_100))]
		"skill":
			skill_bonus = minf(max_b, skill_bonus + step)
			last_log = "Sparred with wooden rudis & palus post drills. Skill is now %d / %d." % [int(effective_stats_100()["skill"]), int(round(ceil_100))]
	_mark_stat_trained(stat)
	quarter_hours_left = maxi(0, quarter_hours_left - LT.SINGLE_STAT_TRAIN_HOURS)
	fatigue = minf(LT.FATIGUE_MAX, fatigue + LT.SINGLE_STAT_TRAIN_FATIGUE)
	_sync_to_selected_fighter()
	return {"ok": true, "message": last_log, "stat_gain": step}


## Sprint 2: Authentic Roman palus post training using double-weight wooden
## weapons (rudis) and wicker shield against the wooden post.
func can_palus_train() -> bool:
	return active and actions_left > 0 and _has_living_active_fighter() \
		and quarter_hours_left >= int(LT.DRILL_SPECS["palus"]["hours"]) \
		and fatigue < LT.FATIGUE_HARD_LIMIT and training_available_at_ludus("palus_train")


func palus_train() -> Dictionary:
	if not can_palus_train():
		return {"ok": false, "message": "No actions left for palus post training."}
	actions_left -= 1
	var cap := train_cap_for_role()
	endurance_bonus = minf(maxf(endurance_bonus, _max_bonus_for_ceiling("endurance", cap)), endurance_bonus + PALUS_STAT_STEP)
	skill_bonus = minf(maxf(skill_bonus, _max_bonus_for_ceiling("skill", cap)), skill_bonus + PALUS_STAT_STEP)
	trained_this_quarter["weapon"] = true
	trained_this_quarter["conditioning"] = true
	quarter_hours_left = maxi(0, quarter_hours_left - int(LT.DRILL_SPECS["palus"]["hours"]))
	fatigue = minf(LT.FATIGUE_MAX, fatigue + float(LT.DRILL_SPECS["palus"]["fatigue"]))
	last_log = "Palus drill (double-weight wooden weapons): END %+d%%, SKL %+d%%." % [
		int(round(endurance_bonus * 100.0)), int(round(skill_bonus * 100.0))]
	_sync_to_selected_fighter()
	return {
		"ok": true,
		"message": last_log,
		"ludus_rank": ludus_rank_name(),
	}


## Sprint 2: Spend a full off-bout quarter recovering & conditioning in the ludus.
func can_rest_quarter() -> bool:
	return active and _has_living_active_fighter()


func rest_quarter() -> Dictionary:
	if not can_rest_quarter():
		return {"ok": false, "message": "Cannot rest a quarter right now."}
	var before_hp := health
	health = minf(START_HEALTH, health + REST_QUARTER_HEAL)
	var upkeep := quarterly_upkeep_preview()
	var upkeep_paid := mini(denarii, int(upkeep["total"]))
	if upkeep_paid > 0:
		denarii -= upkeep_paid
		record_ledger("upkeep", -upkeep_paid, str(upkeep["summary"]))
	advance_quarter()
	actions_left = ACTIONS_PER_WEEK
	_sync_to_selected_fighter()
	last_log = "Rested a full quarter (%s): +%d HP. Ready with %d actions." % [
		current_date_label(), int(round(health - before_hp)), actions_left]
	if upkeep_paid > 0:
		last_log += " Upkeep -%dd." % upkeep_paid
	save_to_disk()
	return {
		"ok": true,
		"message": last_log,
		"healed": int(round(health - before_hp)),
		"year": year,
		"quarter": quarter,
		"upkeep_paid": upkeep_paid,
		"upkeep": upkeep,
	}


func medicus_cost_for_facilities() -> int:
	return LT.infirmary_cost_for_tier(infirmary_tier)


func medicus_heal_for_facilities() -> float:
	return LT.infirmary_heal_for_tier(infirmary_tier)


func will_use_medicus() -> bool:
	return denarii >= medicus_cost_for_facilities()


func can_rest_or_heal() -> bool:
	return active and actions_left > 0 and _has_living_active_fighter() and health < START_HEALTH - 0.01


func rest_or_heal() -> Dictionary:
	if not can_rest_or_heal():
		return {"ok": false, "message": "Already at full health or no actions left."}
	actions_left -= 1
	var before := health
	var m_cost := medicus_cost_for_facilities()
	var m_heal := medicus_heal_for_facilities()
	if will_use_medicus():
		denarii -= m_cost
		health = minf(START_HEALTH, health + m_heal)
		var source := "valetudinarium medicus" if infirmary_tier >= 1 else "outside medicus"
		last_log = "Paid the %s (%dd). Recovered +%d HP (now %d / 100)." % [
			source, m_cost, int(round(health - before)), int(round(health))]
	else:
		health = minf(START_HEALTH, health + REST_FREE_HEAL)
		last_log = "Rested in the cells. Recovered +%d HP (now %d / 100)." % [
			int(round(health - before)), int(round(health))]
	_sync_to_selected_fighter()
	return {"ok": true, "message": last_log}


func can_repair_gear() -> bool:
	return active and actions_left > 0 and _has_living_active_fighter() and gear_condition < 99.9 and denarii >= REPAIR_COST


func repair_gear() -> Dictionary:
	if not can_repair_gear():
		return {"ok": false, "message": "Gear is intact, no actions left, or not enough denarii."}
	actions_left -= 1
	denarii -= REPAIR_COST
	gear_condition = 100.0
	_sync_to_selected_fighter()
	last_log = "Armourer mended %s gear to 100%% (-%dd)." % [gear_tier_name(), REPAIR_COST]
	return {"ok": true, "message": last_log}


func next_upgrade_cost() -> int:
	if gear_tier >= max_gear_tier_for_role():
		return -1
	var next_tier := gear_tier + 1
	return int(UPGRADE_COSTS.get(next_tier, -1))


func next_upgrade_name() -> String:
	if gear_tier >= max_gear_tier_for_role():
		return "Max"
	return str(GEAR_TIER_NAMES.get(gear_tier + 1, "Max"))


func can_upgrade_gear() -> bool:
	var cost := next_upgrade_cost()
	return active and actions_left > 0 and _has_living_active_fighter() and cost > 0 and denarii >= cost


func upgrade_gear() -> Dictionary:
	if not can_upgrade_gear():
		return {"ok": false, "message": "Cannot upgrade gear right now."}
	var cost := next_upgrade_cost()
	actions_left -= 1
	denarii -= cost
	# Sprint 2B: the old full-set upgrade raises every slot one tier.
	var next_tier := mini(gear_tier + 1, GearTier.MASTERWORK)
	for slot in GearItems.SLOTS:
		if not GearItems.slot_available(player_kind, slot):
			continue
		var cur := GearItems.tier_of(str(gear_equipped.get(slot, "")))
		if cur < next_tier:
			var id := GearItems.make_id(slot, cur + 1)
			if not gear_owned.has(id):
				gear_owned.append(id)
			gear_equipped[slot] = id
	_refresh_gear_tier_mirror()
	gear_condition = 100.0
	_sync_to_selected_fighter()
	last_log = "Forged %s gear (-%dd). Condition 100%%." % [gear_tier_name(), cost]
	return {"ok": true, "message": last_log}


# ---------------------------------------------------------------------------
# Bout outcome, missio / permadeath, Rudis & Legacy unlocks
# ---------------------------------------------------------------------------

## Sprint 1 bravery of the defeated fighter, 0..1, from the bout itself:
## damage dealt to the victor, blocks / parries, active engagement (attacks
## started) and fight duration. Weights and scales are ASSUMED.
const BRAVERY_DAMAGE_FULL := 60.0     ## ASSUMED: damage dealt that counts as a full damage share.
const BRAVERY_BLOCKS_FULL := 6.0      ## ASSUMED: blocks / parries that count as a full defence share.
const BRAVERY_ATTACKS_FULL := 12.0    ## ASSUMED: attacks started that count as full engagement.
const BRAVERY_TIME_FULL := 40.0       ## ASSUMED: seconds of fighting that count as a full duration share.


static func bravery_score(damage_dealt: float, blocks: int, attacks: int, duration: float) -> float:
	var d := clampf(damage_dealt / BRAVERY_DAMAGE_FULL, 0.0, 1.0)
	var b := clampf(float(blocks) / BRAVERY_BLOCKS_FULL, 0.0, 1.0)
	var a := clampf(float(attacks) / BRAVERY_ATTACKS_FULL, 0.0, 1.0)
	var t := clampf(duration / BRAVERY_TIME_FULL, 0.0, 1.0)
	return clampf(0.40 * d + 0.25 * b + 0.20 * a + 0.15 * t, 0.0, 1.0)


## Bout statistics of the last finished bout, set by main.gd before
## record_bout_result. Empty = unknown (older callers / tests).
var last_bout_stats: Dictionary = {}
## Verdict of the last defeat: "mitte", "iugula" or "".
var last_verdict := ""


## Chance of receiving missio (being spared after defeat).
## Sprint 1: driven by bravery and fame / popularity only, never by free vs.
## slave status (freed gladiators get no special protection). ASSUMED curve.
## Job 62: Crowd popularity bonuses for attack variety & special-attack finisher.
static func compute_popularity_bonuses(bout_stats: Dictionary, player_won: bool, base_purse: int = 0) -> Dictionary:
	var variety_types := int(bout_stats.get("distinct_types", 0))
	var special_fin := bool(bout_stats.get("special_finisher", false))
	var v_fame := 0
	var v_missio := 0.0
	var v_purse_pct := 0.0
	var lines_en: Array[String] = []
	var lines_la: Array[String] = []
	if variety_types >= 4:
		v_fame = VARIETY_FAME_4
		v_missio = 0.06
		v_purse_pct = VARIETY_PURSE_BONUS_PCT[4]
		lines_en.append("Crowd Favour — Masterful attack variety (%d styles): +%d Fame" % [variety_types, v_fame])
		lines_la.append("Favor Populi — Varietas magistrorum (%d modi): +%d Fama" % [variety_types, v_fame])
	elif variety_types == 3:
		v_fame = VARIETY_FAME_3
		v_missio = 0.04
		v_purse_pct = VARIETY_PURSE_BONUS_PCT[3]
		lines_en.append("Crowd Favour — Varied fighting technique (%d styles): +%d Fame" % [variety_types, v_fame])
		lines_la.append("Favor Populi — Ars varia (%d modi): +%d Fama" % [variety_types, v_fame])
	elif variety_types == 2:
		v_fame = VARIETY_FAME_2
		v_missio = 0.02
		v_purse_pct = VARIETY_PURSE_BONUS_PCT[2]
		lines_en.append("Crowd Favour — Mixed attacks (%d styles): +%d Fame" % [variety_types, v_fame])
		lines_la.append("Favor Populi — Ictus varii (%d modi): +%d Fama" % [variety_types, v_fame])
	var f_fame := 0
	var f_purse_pct := 0.0
	if player_won and special_fin:
		f_fame = SPECIAL_FINISHER_FAME
		f_purse_pct = SPECIAL_FINISHER_PURSE_PCT
		lines_en.append("Crowd Favour — Signature special finisher: +%d Fame" % f_fame)
		lines_la.append("Favor Populi — Ictus proprius finalis: +%d Fama" % f_fame)
	var scaeva_fame := 0
	if bool(bout_stats.get("is_left_handed", false)):
		scaeva_fame = SCAEVA_CROWD_FAME_BONUS
		lines_en.append("Crowd Favour — Rare Left-Handed (Scaeva): +%d Fame" % scaeva_fame)
		lines_la.append("Favor Populi — Scaeva rarus: +%d Fama" % scaeva_fame)
	var crowd_purse := int(round(float(base_purse) * (v_purse_pct + f_purse_pct))) if player_won else 0
	return {
		"distinct_types": variety_types,
		"special_finisher": special_fin,
		"variety_fame": v_fame,
		"finisher_fame": f_fame,
		"scaeva_fame": scaeva_fame,
		"total_bonus_fame": v_fame + f_fame + scaeva_fame,
		"variety_missio_bonus": v_missio,
		"crowd_purse_bonus": crowd_purse,
		"lines_en": lines_en,
		"lines_la": lines_la,
	}


func missio_survival_chance(bravery: float = -1.0) -> float:
	var base := 0.30 + float(fame) * 0.004
	if bravery >= 0.0:
		base += 0.45 * clampf(bravery, 0.0, 1.0)
	else:
		base += 0.20  # ASSUMED: average bravery when the bout was not measured.
	# Job 54 (Bravery stat) & Job 62 (Attack variety crowd favour): ASSUMED modest bonus.
	base += clampf(bravery_bonus * 0.25, -0.06, 0.08)
	if not last_bout_stats.is_empty():
		var pop_b := compute_popularity_bonuses(last_bout_stats, false, 0)
		base += float(pop_b["variety_missio_bonus"])
	# Sprint 3: crowd faction sentiment (ASSUMED scale, see FactionsRituals).
	base += faction_missio_sentiment()
	return clampf(base, 0.15, 0.90)


## Sprint 3: scutarii share of the partisan crowd for the upcoming bout.
func crowd_scutarii_share() -> float:
	return FactionsRituals.crowd_scutarii_share(current_arena_id, year, quarter, bout_number)


## Sprint 3: modest missio edge / penalty from faction lean, reputation and cena.
func faction_missio_sentiment() -> float:
	return FactionsRituals.missio_sentiment(player_kind, opponent_kind, crowd_scutarii_share(),
		scutarii_rep, parmularii_rep, cena_choice)


## Sprint 3: choose the cena libera for the upcoming bout ("" clears it).
func choose_cena(choice: String) -> bool:
	if choice != "" and not choice in FactionsRituals.CENA_CHOICES:
		return false
	cena_choice = choice
	return true


## Sprint 3: player modifiers including the bout-scoped "eat light" edge.
func player_bout_modifiers() -> Dictionary:
	var mods := player_modifiers()
	if cena_choice == "light":
		mods["endurance_delta"] = float(mods.get("endurance_delta", 0.0)) + FactionsRituals.CENA_LIGHT_ENDURANCE
	return mods


func faction_rep_of_player() -> int:
	var pf := FactionsRituals.faction_of(player_kind)
	if pf == FactionsRituals.SCUTARII:
		return scutarii_rep
	if pf == FactionsRituals.PARMULARII:
		return parmularii_rep
	return 0


## Sprint 3: apply faction reputation / fame after a bout, then clear the
## bout-scoped cena libera choice.
func apply_bout_factions(outcome: String, bravery: float = -1.0) -> void:
	var ch := FactionsRituals.bout_reputation_change(player_kind, opponent_kind, outcome, bravery, cena_choice)
	var pf := str(ch["faction"])
	var rep := int(ch["rep"])
	if pf == FactionsRituals.SCUTARII:
		scutarii_rep = maxi(0, scutarii_rep + rep)
	elif pf == FactionsRituals.PARMULARII:
		parmularii_rep = maxi(0, parmularii_rep + rep)
	var fame_gain := int(ch["fame"])
	if fame_gain != 0 and status != "dead":
		fame += fame_gain
	var parts: Array[String] = []
	if bool(ch["rival"]) and outcome == "win":
		parts.append("Beat a rival faction's fighter: +%d %s reputation, +%d Fame" % [rep, FactionsRituals.faction_name(pf), FactionsRituals.FAME_WIN_RIVAL])
	elif rep != 0 and pf != FactionsRituals.UNALIGNED:
		parts.append("%s reputation %+d" % [FactionsRituals.faction_name(pf), rep])
	if cena_choice != "":
		parts.append("Cena libera (%s)" % FactionsRituals.cena_label(cena_choice))
	parts.append("Scutarii rep %d | Parmularii rep %d" % [scutarii_rep, parmularii_rep])
	last_faction_note = "   |   ".join(parts)
	cena_choice = ""



## Bravery of the player (the loser) from last_bout_stats, or -1 if unknown.
func last_loser_bravery() -> float:
	if last_bout_stats.is_empty() or not last_bout_stats.has("loser_damage"):
		return -1.0
	return bravery_score(
		float(last_bout_stats.get("loser_damage", 0.0)),
		int(last_bout_stats.get("loser_blocks", 0)),
		int(last_bout_stats.get("loser_attacks", 0)),
		float(last_bout_stats.get("duration", 0.0)))


## missus periit: a spared loser with extreme trauma may die of his wounds in
## the infirmary. ASSUMED rare probability, rising with trauma.
const MISSUS_PERIIT_TRAUMA_HP := 12.0   ## ASSUMED: loser HP at defeat at or below this = extreme trauma.
const MISSUS_PERIIT_CHANCE := 0.18      ## ASSUMED: rare chance given extreme trauma.
var forced_periit_roll := -1.0


func missus_periit_chance(loser_hp_at_defeat: float) -> float:
	if loser_hp_at_defeat > MISSUS_PERIIT_TRAUMA_HP:
		return 0.0
	return MISSUS_PERIIT_CHANCE


func record_bout_result(player_won: bool, remaining_health: float) -> Dictionary:
	# Fighting a live arena bout maintains combat form for this quarter (detraining only applies to idle/neglected quarters).
	trained_this_quarter = {"strength": true, "conditioning": true, "weapon": true}
	var political := is_political_role()
	# Meijer: no gladiator would dare to inflict real wounds on an emperor.
	var imperial := emperor_fights_personally() and not player_won
	var saved_missio := forced_missio_roll
	var saved_periit := forced_periit_roll
	if imperial:
		forced_missio_roll = 0.0
		forced_periit_roll = 1.0
	var pk := player_kind
	var ok_ := opponent_kind
	var brav := last_loser_bravery() if not player_won else -1.0
	var fought_as := active_fighter_display_name()
	var fought_school := opponent_school
	var pop_summary := compute_popularity_bonuses(last_bout_stats, player_won, int(current_bout_spec()["purse"]))
	var fight_record := _fight_snapshot()
	var res := _record_bout_result_core(player_won, remaining_health)
	_append_fight_record(fight_record, res)
	res["popularity_breakdown"] = pop_summary
	if not res.has("fighter_name"):
		res["fighter_name"] = fought_as
	res["opponent_school"] = fought_school
	var oc := str(res.get("outcome", ""))
	var fo := "win" if player_won else ("missio" if oc == "missio" or oc == "missus_periit" else "iugula")
	# Use the pairing of the bout just fought (the next bout is already scheduled).
	var nk := player_kind
	var no := opponent_kind
	player_kind = pk
	opponent_kind = ok_
	apply_bout_factions(fo, brav)
	player_kind = nk
	opponent_kind = no
	if imperial:
		forced_missio_roll = saved_missio
		forced_periit_roll = saved_periit
	if player_won and int(res.get("purse", 0)) > 0:
		var purse_kind := "rental" if manages_roster() else "purse"
		record_ledger(purse_kind, int(res["purse"]), "Bout purse vs %s" % str(res.get("opponent_name", opponent_display_name())))
	if political:
		apply_politics_after_bout(fo, res)
	_settle_active_wager("win" if player_won else "loss", res)
	if active:
		save_to_disk()
	return res


func _record_bout_result_core(player_won: bool, remaining_health: float) -> Dictionary:
	var spec := current_bout_spec()
	var wear := _rng.randf_range(BOUT_WEAR_MIN, BOUT_WEAR_MAX)
	gear_condition = maxf(0.0, gear_condition - wear)
	var opp_name := opponent_display_name()

	if player_won:
		wins += 1
		var payout := compute_bout_payout(int(spec["purse"]))
		var pop_bonuses := compute_popularity_bonuses(last_bout_stats, true, int(payout["base_purse"]))
		var crowd_purse := int(pop_bonuses["crowd_purse_bonus"])
		var purse := int(payout["total_payout"]) + crowd_purse
		var bonus_purse := int(payout["bonus_purse"]) + crowd_purse
		var bonus_pct := int(payout["bonus_share_pct"])
		var fame_gain := int(spec["fame"]) + int(pop_bonuses["total_bonus_fame"])
		var clean := remaining_health >= CLEAN_WIN_HP
		if clean:
			fame_gain += CLEAN_WIN_FAME_BONUS
		denarii += purse
		fame += fame_gain
		health = clampf(remaining_health, MIN_SURVIVAL_HP, START_HEALTH)
		_sync_to_selected_fighter()

		# Update Legacy best_fame on every victory.
		var leg := LegacyState.load_or_default(legacy_path)
		leg.record_fame(fame)

		if role == Role.SLAVE:
			slave_win_streak += 1
			if bout_number >= MAX_SLAVE_BOUTS:
				return _grant_slave_rudis("veteran_cap", opp_name, leg, purse, int(payout["base_purse"]), bonus_purse, bonus_pct, fame_gain, clean, wear)
			var c_chance := crowd_rudis_chance(clean, false)
			if c_chance > 0.0:
				var c_roll := forced_crowd_rudis_roll if forced_crowd_rudis_roll >= 0.0 else _rng.randf()
				if c_roll < c_chance:
					return _grant_slave_rudis("crowd_grant", opp_name, leg, purse, int(payout["base_purse"]), bonus_purse, bonus_pct, fame_gain, clean, wear, c_chance)
			leg.save_to_disk(legacy_path)
			advance_quarter()
			bout_number += 1
			actions_left = ACTIONS_PER_WEEK
			var prog := evaluate_slave_progression()
			schedule_next_bout()
			last_log = "Defeated %s! Earned %dd (+%d%% share) and +%d Fame." % [opp_name, purse, bonus_pct, fame_gain]
			if not str(prog.get("note", "")).is_empty():
				last_log += " " + str(prog["note"])
			save_to_disk()
			return {
				"outcome": "win",
				"opponent_name": opp_name,
				"purse": purse,
				"base_purse": int(payout["base_purse"]),
				"bonus_purse": bonus_purse,
				"bonus_share_pct": bonus_pct,
				"fame_gain": fame_gain,
				"clean_win": clean,
				"gear_wear": int(round(wear)),
				"remaining_hp": int(round(health)),
				"ludus_rank": ludus_rank_name(),
			}

		if role == Role.FREE_GLADIATOR:
			var contract_finished := false
			if has_active_contract():
				active_contract["bouts_remaining"] = maxi(0, int(active_contract.get("bouts_remaining", 1)) - 1)
				contract_finished = int(active_contract["bouts_remaining"]) <= 0
			else:
				contract_finished = bout_number >= FREE_TOTAL_BOUTS
			if contract_finished:
				status = "free_champion"
				active = false
				active_contract = {}
				var newly_lanista := leg.record_free_gladiator_completed(fame)
				leg.save_to_disk(legacy_path)
				last_log = "Conquered %s and fulfilled your auctoramentum — choose your next path!" % opp_name
				clear_save()
				return {
					"outcome": "free_champion",
					"opponent_name": opp_name,
					"purse": purse,
					"base_purse": int(payout["base_purse"]),
					"bonus_purse": bonus_purse,
					"bonus_share_pct": bonus_pct,
					"fame_gain": fame_gain,
					"clean_win": clean,
					"gear_wear": int(round(wear)),
					"remaining_hp": int(round(health)),
					"ludus_rank": ludus_rank_name(),
					"unlocked_role": Role.LANISTA,
					"newly_unlocked": newly_lanista,
				}
			leg.save_to_disk(legacy_path)
			advance_quarter()
			bout_number += 1
			actions_left = ACTIONS_PER_WEEK
			generate_contracts()
			last_log = "Defeated %s! Earned %dd (+%d%% share) and +%d Fame." % [opp_name, purse, bonus_pct, fame_gain]
			save_to_disk()
			return {
				"outcome": "win",
				"opponent_name": opp_name,
				"purse": purse,
				"base_purse": int(payout["base_purse"]),
				"bonus_purse": bonus_purse,
				"bonus_share_pct": bonus_pct,
				"fame_gain": fame_gain,
				"clean_win": clean,
				"gear_wear": int(round(wear)),
				"remaining_hp": int(round(health)),
				"ludus_rank": ludus_rank_name(),
			}

		if is_political_role():
			return _record_political_victory(opp_name, purse, fame_gain, clean, wear)

		# Role.LANISTA victory
		lanista_wins += 1
		if selected_fighter_index >= 0 and selected_fighter_index < roster.size():
			roster[selected_fighter_index]["wins"] = int(roster[selected_fighter_index]["wins"]) + 1
		_sync_to_selected_fighter()
		leg.save_to_disk(legacy_path)
		advance_quarter()
		bout_number = mini(bout_number + 1, LANISTA_BOUT_LADDER.size())
		actions_left = ACTIONS_PER_WEEK
		schedule_next_bout()
		if not lanista_milestone_reached and lanista_wins >= LANISTA_MILESTONE_BOUTS and fame >= LANISTA_MILESTONE_FAME:
			lanista_milestone_reached = true
			last_log = "Master of Capua! Your ludus has won %d bouts and reached %d Fame." % [lanista_wins, fame]
			save_to_disk()
			return {
				"outcome": "lanista_milestone",
				"opponent_name": opp_name,
				"purse": purse,
				"fame_gain": fame_gain,
				"clean_win": clean,
				"gear_wear": int(round(wear)),
				"remaining_hp": int(round(health)),
				"ludus_rank": ludus_rank_name(),
				"fighter_name": active_fighter_display_name(),
			}
		last_log = "%s defeated %s! House earned %dd and +%d Fame." % [
			active_fighter_display_name(), opp_name, purse, fame_gain]
		save_to_disk()
		return {
			"outcome": "win",
			"opponent_name": opp_name,
			"purse": purse,
			"fame_gain": fame_gain,
			"clean_win": clean,
			"gear_wear": int(round(wear)),
			"remaining_hp": int(round(health)),
			"ludus_rank": ludus_rank_name(),
			"fighter_name": active_fighter_display_name(),
		}

	# Defeat: roll for missio vs. permadeath.
	losses += 1
	if manages_roster() and selected_fighter_index >= 0 and selected_fighter_index < roster.size():
		roster[selected_fighter_index]["losses"] = int(roster[selected_fighter_index]["losses"]) + 1
	var chance := missio_survival_chance(last_loser_bravery())
	var roll := forced_missio_roll if forced_missio_roll >= 0.0 else _rng.randf()
	if roll < chance:
		last_verdict = "mitte"
		var trauma := float(last_bout_stats.get("loser_hp", 0.0))
		var periit_chance := missus_periit_chance(trauma)
		var periit_roll := forced_periit_roll if forced_periit_roll >= 0.0 else _rng.randf()
		if periit_chance > 0.0 and periit_roll < periit_chance:
			return _record_missus_periit(opp_name, chance, wear)
		if role == Role.SLAVE:
			slave_win_streak = 0
		missio_count += 1
		if manages_roster() and selected_fighter_index >= 0 and selected_fighter_index < roster.size():
			roster[selected_fighter_index]["missio_count"] = int(roster[selected_fighter_index].get("missio_count", 0)) + 1
		health = MISSIO_RECOVERY_HP
		var missio_pop := compute_popularity_bonuses(last_bout_stats, false, 0)
		var missio_fame := MISSIO_CONSOLATION_FAME + int(missio_pop["variety_fame"])
		fame += missio_fame
		_sync_to_selected_fighter()
		_sync_to_selected_fighter()
		advance_quarter()
		actions_left = ACTIONS_PER_WEEK
		schedule_next_bout()
		last_log = "Defeated by %s, but the crowd granted missio. Recover and fight again." % opp_name
		save_to_disk()
		return {
			"outcome": "missio",
			"opponent_name": opp_name,
			"missio_chance": chance,
			"fame_gain": missio_fame,
			"gear_wear": int(round(wear)),
			"remaining_hp": int(round(health)),
			"fighter_name": active_fighter_display_name(),
		}

	# Permadeath for the fighter!
	last_verdict = "iugula"
	health = 0.0
	if manages_roster():
		var fallen_name := active_fighter_display_name()
		var fallen_rank := ludus_rank()
		if selected_fighter_index >= 0 and selected_fighter_index < roster.size():
			roster[selected_fighter_index]["alive"] = false
			roster[selected_fighter_index]["health"] = 0.0
			roster[selected_fighter_index]["gear_condition"] = gear_condition
		var dc := _apply_fighter_death_compensation(fallen_rank)
		var living := living_roster_indices()
		if not living.is_empty() or denarii >= RECRUIT_COST:
			if not living.is_empty():
				selected_fighter_index = living[0]
				_sync_from_selected_fighter()
			advance_quarter()
			actions_left = ACTIONS_PER_WEEK
			schedule_next_bout()
			cause_of_death = "%s was slain by %s (Week %d)" % [fallen_name, opp_name, week - 1]
			last_log = "%s fell in the sand. Your ludus endures." % fallen_name
			if not str(dc["note"]).is_empty():
				last_log += " " + str(dc["note"])
			save_to_disk()
			return {
				"outcome": "fighter_dead",
				"opponent_name": opp_name,
				"fighter_name": fallen_name,
				"missio_chance": chance,
				"cause_of_death": cause_of_death,
				"gear_wear": int(round(wear)),
				"remaining_hp": 0,
				"living_count": living.size(),
				"death_compensation": int(dc["received"]),
				"death_compensation_paid": int(dc["paid"]),
			}
		# Bankruptcy: 0 living fighters and cannot afford a recruit.
		status = "bankrupt"
		active = false
		cause_of_death = "%s fell to %s; with %dd left, %s closed its doors." % [
			fallen_name, opp_name, denarii, school_name]
		last_log = cause_of_death
		clear_save()
		return {
			"outcome": "bankrupt",
			"opponent_name": opp_name,
			"fighter_name": fallen_name,
			"missio_chance": chance,
			"cause_of_death": cause_of_death,
			"gear_wear": int(round(wear)),
			"remaining_hp": 0,
		}

	# Slave or Free Gladiator permadeath (Legacy unlocks remain intact!).
	status = "dead"
	active = false
	cause_of_death = "Slain in Capua by %s (Bout %d, Week %d)" % [opp_name, bout_number, week]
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


## missus periit: spared in the arena (MITTE), then died of his wounds in the
## infirmary. Career consequences are those of a death, reported separately.
func _record_missus_periit(opp_name: String, chance: float, wear: float) -> Dictionary:
	missio_count += 1
	health = 0.0
	if manages_roster():
		var fallen_name := active_fighter_display_name()
		var fallen_rank := ludus_rank()
		if selected_fighter_index >= 0 and selected_fighter_index < roster.size():
			roster[selected_fighter_index]["alive"] = false
			roster[selected_fighter_index]["health"] = 0.0
		var dc := _apply_fighter_death_compensation(fallen_rank)
		var living := living_roster_indices()
		if not living.is_empty() or denarii >= RECRUIT_COST:
			if not living.is_empty():
				selected_fighter_index = living[0]
				_sync_from_selected_fighter()
			advance_quarter()
			actions_left = ACTIONS_PER_WEEK
			schedule_next_bout()
			cause_of_death = "%s was spared, but died of his wounds in the infirmary (Week %d)" % [fallen_name, week - 1]
			last_log = "%s died of his wounds after being spared. Your ludus endures." % fallen_name
			if not str(dc["note"]).is_empty():
				last_log += " " + str(dc["note"])
			return {"outcome": "missus_periit", "periit_ends_career": false, "opponent_name": opp_name,
				"fighter_name": fallen_name, "missio_chance": chance, "cause_of_death": cause_of_death,
				"gear_wear": int(round(wear)), "remaining_hp": 0, "living_count": living.size(),
				"death_compensation": int(dc["received"]), "death_compensation_paid": int(dc["paid"])}
		status = "bankrupt"
		active = false
		cause_of_death = "%s was spared, but died of his wounds; with %dd left, %s closed its doors." % [fallen_name, denarii, school_name]
		last_log = cause_of_death
		clear_save()
		return {"outcome": "missus_periit", "periit_ends_career": true, "opponent_name": opp_name,
			"fighter_name": fallen_name, "missio_chance": chance, "cause_of_death": cause_of_death,
			"gear_wear": int(round(wear)), "remaining_hp": 0}
	status = "dead"
	active = false
	cause_of_death = "Spared by missio, but died of his wounds in the infirmary (Bout %d, Week %d)" % [bout_number, week]
	last_log = cause_of_death
	clear_save()
	return {"outcome": "missus_periit", "periit_ends_career": true, "opponent_name": opp_name,
		"missio_chance": chance, "cause_of_death": cause_of_death,
		"gear_wear": int(round(wear)), "remaining_hp": 0}


func opponent_plain_name() -> String:
	var n := opponent_name
	if RN.is_generic_fighter(n):
		n = RN.gladiator("%d:opponent:%d:%d" % [name_seed, week, bout_number], [player_name])
	return n


func current_venue_label() -> String:
	var a := current_arena_data()
	var venue := str(a.get("name", "the arena"))
	var city := str(a.get("location", "")).split(",")[0].strip_edges()
	return venue if city.is_empty() else "%s, %s" % [venue, city]


func _fight_snapshot() -> Dictionary:
	var a := current_arena_data()
	return {
		"opponent": opponent_plain_name(),
		"date": current_date_label(),
		"year": year,
		"quarter": quarter,
		"bout": bout_number,
		"venue": str(a.get("name", "Unknown arena")),
		"city": str(a.get("location", "")).split(",")[0].strip_edges(),
		"arena_id": current_arena_id,
		"type": Fighter.class_name_of(opponent_kind),
		"role": role,
	}


func _append_fight_record(record: Dictionary, res: Dictionary) -> void:
	var oc := str(res.get("outcome", ""))
	var result := "Loss"
	match oc:
		"win", "freed", "free_champion", "lanista_milestone":
			result = "Win"
		"missio":
			result = "Missio (spared)"
		"missus_periit":
			result = "Missio (died of wounds)"
		"dead", "fighter_dead", "bankrupt":
			result = "Loss (killed)"
		"draw":
			result = "Draw (stantes missi)"
	record["result"] = result
	record["outcome"] = oc
	record["money"] = int(res.get("purse", 0))
	fight_history.append(record)


## Job 81: the lanista, not the Slave, decides when he goes to the arena (Fik Meijer).
func seed_slave_summons(seed_value: int) -> void:
	_summons_rng.seed = seed_value
	_summons_rng_ready = true


func slave_prebout_time_exhausted() -> bool:
	# The smallest training session is the single-stat session; with fewer hours
	# left the Slave cannot train any more.
	return quarter_hours_left < LT.SINGLE_STAT_TRAIN_HOURS


func roll_slave_summons() -> bool:
	if role != Role.SLAVE or not active or not sacramentum_taken or not can_enter_arena():
		return false
	if slave_prebout_time_exhausted():
		return true
	var mode := summons_forced if summons_forced != -1 else summons_test_default
	if mode == 0:
		return false
	if mode == 1:
		return true
	if not _summons_rng_ready:
		_summons_rng.randomize()
		_summons_rng_ready = true
	return _summons_rng.randf() < SLAVE_SUMMONS_CHANCE


## Stantes missi: time expired with both standing. Both are spared; the career
## continues without a win or a loss. ASSUMED: small fame for a brave draw.
const DRAW_FAME := 3  ## ASSUMED


func record_draw(ovation: bool) -> Dictionary:
	var political := is_political_role()
	var pk := player_kind
	var ok_ := opponent_kind
	var fight_record := _fight_snapshot()
	var res := _record_draw_core(ovation)
	_append_fight_record(fight_record, res)
	var nk := player_kind
	var no := opponent_kind
	player_kind = pk
	opponent_kind = ok_
	apply_bout_factions("draw", 0.6 if ovation else 0.0)
	player_kind = nk
	opponent_kind = no
	if political:
		apply_politics_after_bout("draw", res)
	_settle_active_wager("draw", res)
	if active:
		save_to_disk()
	return res


func _record_draw_core(ovation: bool) -> Dictionary:
	var opp_name := opponent_display_name()
	var wear := _rng.randf_range(BOUT_WEAR_MIN, BOUT_WEAR_MAX)
	gear_condition = maxf(0.0, gear_condition - wear)
	var fame_gain := DRAW_FAME if ovation else 0
	fame += fame_gain
	_sync_to_selected_fighter()
	if role == Role.SLAVE:
		var leg_d := LegacyState.load_or_default(legacy_path)
		leg_d.record_fame(fame)
		if bout_number >= MAX_SLAVE_BOUTS:
			return _grant_slave_rudis("veteran_cap", opp_name, leg_d, 0, 0, 0, 0, fame_gain, false, wear)
		if ovation:
			var sm_chance := crowd_rudis_chance(false, true)
			if sm_chance > 0.0:
				var sm_roll := forced_crowd_rudis_roll if forced_crowd_rudis_roll >= 0.0 else _rng.randf()
				if sm_roll < sm_chance:
					return _grant_slave_rudis("crowd_grant", opp_name, leg_d, 0, 0, 0, 0, fame_gain, false, wear, sm_chance)
		leg_d.save_to_disk(legacy_path)
		bout_number += 1
	advance_quarter()
	actions_left = ACTIONS_PER_WEEK
	if role == Role.FREE_GLADIATOR:
		generate_contracts()
	else:
		schedule_next_bout()
	if ovation:
		last_log = "Stantes missi: neither beat %s, and both left standing to an ovation. +%d Fame." % [opp_name, fame_gain]
	else:
		last_log = "The bout with %s ended without a winner. Both left the sand." % opp_name
	save_to_disk()
	return {"outcome": "draw", "ovation": ovation, "opponent_name": opp_name, "fame_gain": fame_gain,
		"gear_wear": int(round(wear)), "remaining_hp": int(round(health)),
		"fighter_name": active_fighter_display_name()}


# ---------------------------------------------------------------------------
# Persistence (user://career.cfg; fails gracefully if storage is unavailable)
# ---------------------------------------------------------------------------

func _strip_legacy_progression() -> void:
	for rf in roster:
		if rf is Dictionary:
			(rf as Dictionary).erase("level")
			(rf as Dictionary).erase("xp")


## Removes retired RPG wording from the last log stored by an older save.
static func _clean_legacy_progression_log(text: String) -> String:
	var cleaned := text
	for prefix in [" Reached Lv ", " Level up -> Lv "]:
		var start := cleaned.find(prefix)
		if start >= 0:
			var finish := cleaned.find(")!", start)
			if finish >= 0:
				cleaned = cleaned.substr(0, start) + cleaned.substr(finish + 2)
	if cleaned.begins_with("Palus drill (double-weight wooden weapons): +"):
		var xp_end := cleaned.find(" XP, ")
		var colon := cleaned.find("): ")
		if xp_end > colon:
			cleaned = cleaned.substr(0, colon + 3) + cleaned.substr(xp_end + 5)
	if cleaned.begins_with("Rested a full quarter"):
		var hp_end := cleaned.find(" HP, +")
		var xp_end2 := cleaned.find(" XP. Ready with")
		if hp_end >= 0 and xp_end2 > hp_end:
			cleaned = cleaned.substr(0, hp_end + 3) + "." + cleaned.substr(xp_end2 + 4)
	return cleaned


func save_to_disk(path: String = SAVE_PATH) -> bool:
	if not active:
		return false
	if manages_roster():
		_sync_to_selected_fighter()
	_strip_legacy_progression()
	var cfg := ConfigFile.new()
	cfg.set_value("career", "active", active)
	cfg.set_value("career", "role", role)
	cfg.set_value("career", "player_kind", player_kind)
	cfg.set_value("career", "week", week)
	cfg.set_value("career", "bout_number", bout_number)
	cfg.set_value("career", "wins", wins)
	cfg.set_value("career", "slave_win_streak", slave_win_streak)
	cfg.set_value("career", "last_rudis_path", last_rudis_path)
	cfg.set_value("career", "losses", losses)
	cfg.set_value("career", "missio_count", missio_count)
	cfg.set_value("career", "fame", fame)
	cfg.set_value("career", "denarii", denarii)
	cfg.set_value("career", "health", health)
	cfg.set_value("career", "gear_tier", gear_tier)
	cfg.set_value("career", "gear_condition", gear_condition)
	cfg.set_value("career", "gear_slots_version", 1)
	cfg.set_value("career", "gear_equipped", gear_equipped)
	cfg.set_value("career", "gear_owned", gear_owned)
	cfg.set_value("career", "strength_bonus", strength_bonus)
	cfg.set_value("career", "speed_bonus", speed_bonus)
	cfg.set_value("career", "endurance_bonus", endurance_bonus)
	cfg.set_value("career", "toughness_bonus", toughness_bonus)
	cfg.set_value("career", "skill_bonus", skill_bonus)
	cfg.set_value("career", "bravery_bonus", bravery_bonus)
	cfg.set_value("career", "height_cm", height_cm)
	cfg.set_value("career", "weight_kg", weight_kg)
	cfg.set_value("career", "is_left_handed", is_left_handed)
	cfg.set_value("career", "lanista_assignment_reason_en", lanista_assignment_reason_en)
	cfg.set_value("career", "lanista_assignment_reason_la", lanista_assignment_reason_la)
	cfg.set_value("career", "actions_left", actions_left)
	cfg.set_value("career", "opponent_kind", opponent_kind)
	cfg.set_value("career", "opponent_rank", opponent_rank)
	cfg.set_value("career", "names_version", 1)
	cfg.set_value("career", "name_seed", name_seed)
	cfg.set_value("career", "player_name", player_name)
	cfg.set_value("career", "lanista_name", lanista_name)
	cfg.set_value("career", "school_name", school_name)
	cfg.set_value("career", "opponent_name", opponent_name)
	cfg.set_value("career", "opponent_school", opponent_school)
	cfg.set_value("career", "opponent_lanista", opponent_lanista)
	cfg.set_value("career", "last_log", last_log)
	cfg.set_value("career", "selected_contract_index", selected_contract_index)
	cfg.set_value("career", "contracts", contracts)
	cfg.set_value("career", "roster", roster)
	cfg.set_value("career", "selected_fighter_index", selected_fighter_index)
	cfg.set_value("career", "lanista_wins", lanista_wins)
	cfg.set_value("career", "lanista_milestone_reached", lanista_milestone_reached)
	cfg.set_value("career", "status", status)
	cfg.set_value("career", "current_slot", current_slot)
	cfg.set_value("career", "current_arena_id", current_arena_id)
	cfg.set_value("career", "timeline_index", timeline_index)
	cfg.set_value("career", "year", year)
	cfg.set_value("career", "quarter", quarter)
	# Sprint 3: crowd faction reputation and the bout-scoped cena libera choice.
	cfg.set_value("career", "scutarii_rep", scutarii_rep)
	cfg.set_value("career", "parmularii_rep", parmularii_rep)
	cfg.set_value("career", "cena_choice", cena_choice)
	cfg.set_value("career", "active_contract", active_contract)
	cfg.set_value("career", "contract_offers", contract_offers)
	# Sprint 5: politics.
	cfg.set_value("career", "public_opinion", public_opinion)
	cfg.set_value("career", "editor_munera_hosted", editor_munera_hosted)
	cfg.set_value("career", "emperor_bouts_fought", emperor_bouts_fought)
	cfg.set_value("career", "last_card_tiers", last_card_tiers)
	cfg.set_value("career", "missilia_pending", missilia_pending)
	cfg.set_value("career", "emperor_steps_in", emperor_steps_in)
	cfg.set_value("career", "munus_card_ready", munus_card_ready)
	# Sprint 6: unified economy wager & ledger.
	cfg.set_value("career", "active_wager", active_wager)
	cfg.set_value("career", "economy_ledger", economy_ledger)
	# Sprint 7: living Roman universe, fighter aging & historical events.
	cfg.set_value("career", "fighter_age", fighter_age)
	cfg.set_value("career", "quarters_lived", _quarters_lived)
	cfg.set_value("career", "starting_era_id", starting_era_id)
	cfg.set_value("career", "world_state", world_state)
	cfg.set_value("career", "seen_historical_events", seen_historical_events)
	# Jobs 48 & 49: ages, talent & facility tiers.
	cfg.set_value("career", "lanista_age", lanista_age)
	cfg.set_value("career", "opponent_age", opponent_age)
	cfg.set_value("career", "player_talent", player_talent)
	cfg.set_value("career", "player_potentials", player_potentials)
	cfg.set_value("career", "ludus_tier", ludus_tier)
	cfg.set_value("career", "infirmary_tier", infirmary_tier)
	cfg.set_value("career", "armoury_tier", armoury_tier)
	cfg.set_value("career", "training_tools_tier", training_tools_tier)
	# Sprint 9 (Jobs 39, 61, 41, 67): workout hours, fatigue, 5 facilities, slave origins/transfers & own-school premises.
	cfg.set_value("career", "kitchen_tier", kitchen_tier)
	cfg.set_value("career", "barracks_tier", barracks_tier)
	cfg.set_value("career", "quarter_hours_max", quarter_hours_max)
	cfg.set_value("career", "quarter_hours_left", quarter_hours_left)
	cfg.set_value("career", "fatigue", fatigue)
	cfg.set_value("career", "neglect_counts", neglect_counts)
	cfg.set_value("career", "trained_this_quarter", trained_this_quarter)
	cfg.set_value("career", "owned_by_real_ludus", owned_by_real_ludus)
	cfg.set_value("career", "slave_region_tier", slave_region_tier)
	cfg.set_value("career", "last_transfer_record", last_transfer_record)
	cfg.set_value("career", "transfer_history", transfer_history)
	cfg.set_value("career", "fight_history", fight_history)
	cfg.set_value("career", "legacy_fights_unrecorded", legacy_fights_unrecorded)
	cfg.set_value("career", "slave_origin_id", slave_origin_id)
	cfg.set_value("career", "sacramentum_taken", sacramentum_taken)
	cfg.set_value("career", "emperor_abolition_phase", emperor_abolition_phase)
	cfg.set_value("career", "emperor_abolition_decree_year", emperor_abolition_decree_year)
	cfg.set_value("career", "premises_type", premises_type)
	cfg.set_value("career", "free_housing", free_housing)
	cfg.set_value("career", "hired_doctor_quarters", hired_doctor_quarters)
	cfg.set_value("career", "lanista_auctorati_offers", lanista_auctorati_offers)
	return cfg.save(path) == OK


func load_from_disk(path: String = SAVE_PATH) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	if not bool(cfg.get_value("career", "active", false)):
		return false
	active = true
	# Older autosaves have no status key and load as "active" (unchanged behaviour).
	status = str(cfg.get_value("career", "status", "active"))
	if status.is_empty():
		status = "active"
	current_slot = clampi(int(cfg.get_value("career", "current_slot", 0)), 0, SLOT_COUNT)
	role = clampi(int(cfg.get_value("career", "role", Role.SLAVE)), Role.SLAVE, Role.EMPEROR)
	player_kind = int(cfg.get_value("career", "player_kind", Fighter.GladiatorClass.MURMILLO))
	week = int(cfg.get_value("career", "week", 1))
	var max_bouts := stage_total_bouts()
	bout_number = clampi(int(cfg.get_value("career", "bout_number", 1)), 1, max_bouts)
	wins = int(cfg.get_value("career", "wins", 0))
	slave_win_streak = maxi(0, int(cfg.get_value("career", "slave_win_streak", 0)))
	last_rudis_path = str(cfg.get_value("career", "last_rudis_path", ""))
	losses = int(cfg.get_value("career", "losses", 0))
	missio_count = int(cfg.get_value("career", "missio_count", 0))
	fame = int(cfg.get_value("career", "fame", 0))
	denarii = int(cfg.get_value("career", "denarii", START_DENARII))
	health = clampf(float(cfg.get_value("career", "health", START_HEALTH)), 1.0, START_HEALTH)
	_gear_sync_lock = true
	gear_tier = clampi(int(cfg.get_value("career", "gear_tier", GearTier.WORN)), GearTier.WORN, GearTier.MASTERWORK)
	_gear_sync_lock = false
	gear_condition = clampf(float(cfg.get_value("career", "gear_condition", 100.0)), 0.0, 100.0)
	var cap := train_cap_for_role()
	strength_bonus = clampf(float(cfg.get_value("career", "strength_bonus", START_STRENGTH_DELTA)), -0.20, cap)
	speed_bonus = clampf(float(cfg.get_value("career", "speed_bonus", START_SPEED_DELTA if role == Role.SLAVE else 0.0)), -0.20, cap)
	endurance_bonus = clampf(float(cfg.get_value("career", "endurance_bonus", START_ENDURANCE_DELTA)), -0.20, cap)
	toughness_bonus = clampf(float(cfg.get_value("career", "toughness_bonus", START_TOUGHNESS_DELTA if role == Role.SLAVE else 0.0)), -0.20, cap)
	skill_bonus = clampf(float(cfg.get_value("career", "skill_bonus", START_SKILL_DELTA)), -0.20, cap)
	bravery_bonus = clampf(float(cfg.get_value("career", "bravery_bonus", 0.0)), -0.20, 0.35)
	is_left_handed = bool(cfg.get_value("career", "is_left_handed", false))
	var saved_h := int(cfg.get_value("career", "height_cm", 0))
	var saved_w := float(cfg.get_value("career", "weight_kg", 0.0))
	if saved_h <= 0 or saved_w <= 0.0:
		var bf_phys := SF.backfill_physique(str(cfg.get_value("career", "player_name", "player")) + ":" + str(role), player_kind)
		height_cm = int(bf_phys["height_cm"]) if saved_h <= 0 else clampi(saved_h, SF.HEIGHT_MIN_CM, SF.HEIGHT_MAX_CM)
		weight_kg = float(bf_phys["weight_kg"]) if saved_w <= 0.0 else clampf(saved_w, SF.WEIGHT_MIN_KG, SF.WEIGHT_MAX_KG)
	else:
		height_cm = clampi(saved_h, SF.HEIGHT_MIN_CM, SF.HEIGHT_MAX_CM)
		weight_kg = clampf(saved_w, SF.WEIGHT_MIN_KG, SF.WEIGHT_MAX_KG)
	lanista_assignment_reason_en = str(cfg.get_value("career", "lanista_assignment_reason_en", ""))
	lanista_assignment_reason_la = str(cfg.get_value("career", "lanista_assignment_reason_la", ""))
	actions_left = clampi(int(cfg.get_value("career", "actions_left", ACTIONS_PER_WEEK)), 0, ACTIONS_PER_WEEK)
	opponent_kind = int(cfg.get_value("career", "opponent_kind", Fighter.allowed_opponents(player_kind)[0]))
	if not Fighter.is_realistic_pairing(player_kind, opponent_kind):
		opponent_kind = int(Fighter.allowed_opponents(player_kind)[0])
	opponent_rank = str(cfg.get_value("career", "opponent_rank", current_bout_spec()["rank"]))
	last_log = _clean_legacy_progression_log(str(cfg.get_value("career", "last_log", "Returned to the Capua ludus.")))
	cause_of_death = ""

	contracts.clear()
	var raw_contracts = cfg.get_value("career", "contracts", [])
	if raw_contracts is Array:
		for item in raw_contracts:
			if item is Dictionary:
				contracts.append(item)
	selected_contract_index = clampi(int(cfg.get_value("career", "selected_contract_index", 0)), 0, maxi(0, contracts.size() - 1))
	if role == Role.FREE_GLADIATOR:
		if contracts.is_empty():
			generate_contracts()
		else:
			_apply_selected_contract()

	roster.clear()
	var raw_roster = cfg.get_value("career", "roster", [])
	if raw_roster is Array:
		for item in raw_roster:
			if item is Dictionary:
				var rf: Dictionary = item
				rf.erase("level")
				rf.erase("xp")
				if not rf.has("speed_bonus"):
					rf["speed_bonus"] = 0.0
				if not rf.has("toughness_bonus"):
					rf["toughness_bonus"] = 0.0
				if not rf.has("bravery_bonus"):
					rf["bravery_bonus"] = 0.0
				if not rf.has("is_left_handed"):
					rf["is_left_handed"] = false
				if not rf.has("potentials") or not (rf["potentials"] is Dictionary) or (rf["potentials"] as Dictionary).is_empty():
					rf["potentials"] = SF.backfill_potentials(str(rf.get("name", "roster")), float(rf.get("talent", 1.0)), int(rf.get("height_cm", int(SF.HEIGHT_MEAN_CM))), float(rf.get("weight_kg", SF.WEIGHT_MEAN_KG)))
				if not rf.has("height_cm") or not rf.has("weight_kg"):
					var rphys := SF.backfill_physique(str(rf.get("name", "roster")), int(rf.get("kind", -1)))
					if not rf.has("height_cm"):
						rf["height_cm"] = int(rphys["height_cm"])
					if not rf.has("weight_kg"):
						rf["weight_kg"] = float(rphys["weight_kg"])
				roster.append(rf)
	selected_fighter_index = clampi(int(cfg.get_value("career", "selected_fighter_index", 0)), 0, maxi(0, roster.size() - 1))
	lanista_wins = maxi(0, int(cfg.get_value("career", "lanista_wins", 0)))
	lanista_milestone_reached = bool(cfg.get_value("career", "lanista_milestone_reached", false))
	# Sprint 2B: per-slot equipment, migrating older full-set saves.
	roster_migrate_gear()
	if cfg.has_section_key("career", "gear_equipped"):
		_load_gear_fields(cfg.get_value("career", "gear_equipped", {}), cfg.get_value("career", "gear_owned", []), player_kind, gear_tier)
	else:
		_set_all_slots_to_tier(gear_tier)
	if manages_roster() and not roster.is_empty():
		_sync_from_selected_fighter()
	# Sprint 4: load arena & timeline with safe backwards-compatible defaults for older saves.
	var default_arena := HistoricalData.career_arena_for(role, bout_number, lanista_wins)
	var loaded_arena := str(cfg.get_value("career", "current_arena_id", default_arena))
	current_arena_id = loaded_arena if HistoricalData.has_amphitheatre(loaded_arena) else default_arena
	var default_tl := HistoricalData.career_timeline_index_for(role, bout_number, lanista_wins)
	timeline_index = clampi(int(cfg.get_value("career", "timeline_index", default_tl)), 0, HistoricalData.TIMELINE.size() - 1)
	# Sprint 2: load quarterly calendar and auctoramentum contracts with backward-compatible defaults.
	# Legacy saves may still contain retired RPG fields; they are ignored and never written back.
	year = int(cfg.get_value("career", "year", START_YEAR))
	if year == 0:
		year = 1
	quarter = clampi(int(cfg.get_value("career", "quarter", 1)), 1, 4)
	# Sprint 3: older saves without faction fields load with neutral defaults.
	scutarii_rep = maxi(0, int(cfg.get_value("career", "scutarii_rep", 0)))
	parmularii_rep = maxi(0, int(cfg.get_value("career", "parmularii_rep", 0)))
	var cena_loaded := str(cfg.get_value("career", "cena_choice", ""))
	cena_choice = cena_loaded if cena_loaded in FactionsRituals.CENA_CHOICES else ""
	var raw_ac = cfg.get_value("career", "active_contract", {})
	active_contract = raw_ac if raw_ac is Dictionary else {}
	contract_offers.clear()
	var raw_offers = cfg.get_value("career", "contract_offers", [])
	if raw_offers is Array:
		for item in raw_offers:
			if item is Dictionary:
				contract_offers.append(item)
	if role == Role.FREE_GLADIATOR:
		if has_active_contract():
			bout_number = clampi(int(cfg.get_value("career", "bout_number", 1)), 1, stage_total_bouts())
		elif contract_offers.is_empty():
			generate_auctoramentum_offers()
	# Sprint 5: older saves without politics fields load with neutral defaults.
	public_opinion = clampi(int(cfg.get_value("career", "public_opinion", 50)), 0, 100)
	editor_munera_hosted = maxi(0, int(cfg.get_value("career", "editor_munera_hosted", 0)))
	emperor_bouts_fought = maxi(0, int(cfg.get_value("career", "emperor_bouts_fought", 0)))
	last_card_tiers = []
	var raw_card = cfg.get_value("career", "last_card_tiers", [])
	if raw_card is Array:
		for t in raw_card:
			last_card_tiers.append(int(t))
	missilia_pending = bool(cfg.get_value("career", "missilia_pending", false))
	emperor_steps_in = bool(cfg.get_value("career", "emperor_steps_in", false)) and role == Role.EMPEROR
	munus_card_ready = bool(cfg.get_value("career", "munus_card_ready", false))
	last_politics_note = ""
	var raw_wager = cfg.get_value("career", "active_wager", {})
	active_wager = raw_wager.duplicate(true) if raw_wager is Dictionary else {}
	economy_ledger.clear()
	var raw_ledger = cfg.get_value("career", "economy_ledger", [])
	if raw_ledger is Array:
		for item in raw_ledger:
			if item is Dictionary:
				economy_ledger.append(item)
	last_economy_note = ""
	# Sprint 7: backward-compatible defaults for older saves.
	fighter_age = maxi(16, int(cfg.get_value("career", "fighter_age", RomanUniverse.DEFAULT_FIGHTER_AGE)))
	_quarters_lived = clampi(int(cfg.get_value("career", "quarters_lived", 0)), 0, 3)
	starting_era_id = str(cfg.get_value("career", "starting_era_id", "colosseum_80ad"))
	var raw_world = cfg.get_value("career", "world_state", {})
	world_state = raw_world.duplicate(true) if raw_world is Dictionary else {}
	seen_historical_events.clear()
	var raw_seen = cfg.get_value("career", "seen_historical_events", [])
	if raw_seen is Array:
		for ev_id in raw_seen:
			seen_historical_events.append(str(ev_id))
	last_world_note = ""
	var legacy_names := not cfg.has_section_key("career", "names_version")
	name_seed = int(cfg.get_value("career", "name_seed", 0)) if not legacy_names else RN.stable_hash(
		"legacy:%d:%d:%s" % [role, player_kind, starting_era_id])
	player_name = RN.clean(cfg.get_value("career", "player_name", ""))
	lanista_name = RN.clean(cfg.get_value("career", "lanista_name", ""))
	school_name = RN.clean(cfg.get_value("career", "school_name", ""))
	opponent_name = RN.clean(cfg.get_value("career", "opponent_name", ""))
	opponent_school = RN.clean(cfg.get_value("career", "opponent_school", ""))
	opponent_lanista = RN.clean(cfg.get_value("career", "opponent_lanista", ""))
	if is_political_role() and roster.is_empty():
		_setup_political_roster(player_kind)
	# Jobs 48 & 49: load or backfill ages, talent & facilities for older saves.
	lanista_age = maxi(24, int(cfg.get_value("career", "lanista_age", 34 + posmod(RN.stable_hash(lanista_name), 14))))
	opponent_age = maxi(18, int(cfg.get_value("career", "opponent_age", 20 + posmod(RN.stable_hash(opponent_name + str(bout_number)), 11))))
	player_talent = clampf(float(cfg.get_value("career", "player_talent", RomanUniverse.deterministic_talent("player:%d" % name_seed))), RomanUniverse.TALENT_MIN, RomanUniverse.TALENT_MAX)
	var raw_pots = cfg.get_value("career", "player_potentials", {})
	if raw_pots is Dictionary and not (raw_pots as Dictionary).is_empty():
		player_potentials = (raw_pots as Dictionary).duplicate(true)
	else:
		player_potentials = SF.backfill_potentials("%s:%d" % [player_name, name_seed], player_talent, height_cm, weight_kg)
	ludus_tier = clampi(int(cfg.get_value("career", "ludus_tier", 1 if is_political_role() else 0)), 0, 3)
	infirmary_tier = clampi(int(cfg.get_value("career", "infirmary_tier", 1 if is_political_role() else 0)), 0, 3)
	armoury_tier = clampi(int(cfg.get_value("career", "armoury_tier", 0)), 0, 2)
	training_tools_tier = clampi(int(cfg.get_value("career", "training_tools_tier", 0)), 0, 2)
	# Sprint 9: backward-compatible load for older saves.
	kitchen_tier = clampi(int(cfg.get_value("career", "kitchen_tier", 1 if role != Role.SLAVE else 0)), 0, 3)
	barracks_tier = clampi(int(cfg.get_value("career", "barracks_tier", 1 if is_political_role() else 0)), 0, 3)
	quarter_hours_max = maxi(LT.QUARTER_MIN_HOURS, int(cfg.get_value("career", "quarter_hours_max", LT.effective_quarter_hours(health, kitchen_tier, barracks_tier))))
	quarter_hours_left = clampi(int(cfg.get_value("career", "quarter_hours_left", quarter_hours_max)), 0, quarter_hours_max)
	fatigue = clampf(float(cfg.get_value("career", "fatigue", 0.0)), 0.0, LT.FATIGUE_MAX)
	var raw_neg = cfg.get_value("career", "neglect_counts", {})
	neglect_counts = raw_neg.duplicate(true) if (raw_neg is Dictionary and not (raw_neg as Dictionary).is_empty()) else {"strength": 0, "conditioning": 0, "weapon": 0}
	var raw_trq = cfg.get_value("career", "trained_this_quarter", {})
	trained_this_quarter = raw_trq.duplicate(true) if (raw_trq is Dictionary and not (raw_trq as Dictionary).is_empty()) else {"strength": false, "conditioning": false, "weapon": false}
	last_decay_note_en = ""
	last_decay_note_la = ""
	owned_by_real_ludus = bool(cfg.get_value("career", "owned_by_real_ludus", ludus_tier >= 2 or role != Role.SLAVE))
	slave_region_tier = clampi(int(cfg.get_value("career", "slave_region_tier", 1 if owned_by_real_ludus and role == Role.SLAVE else 0)), 0, 2)
	var raw_ltr = cfg.get_value("career", "last_transfer_record", {})
	last_transfer_record = raw_ltr.duplicate(true) if raw_ltr is Dictionary else {}
	transfer_history.clear()
	var raw_th = cfg.get_value("career", "transfer_history", [])
	if raw_th is Array:
		for item in raw_th:
			if item is Dictionary:
				transfer_history.append(item)
	fight_history.clear()
	var raw_fh = cfg.get_value("career", "fight_history", [])
	if raw_fh is Array:
		for item in raw_fh:
			if item is Dictionary:
				fight_history.append((item as Dictionary).duplicate(true))
	legacy_fights_unrecorded = int(cfg.get_value("career", "legacy_fights_unrecorded", 0))
	if not cfg.has_section_key("career", "fight_history"):
		# Older saves did not store individual bouts. Keep only the known winning purses.
		for entry in economy_ledger:
			if str(entry.get("kind", "")) == "purse":
				var detail := str(entry.get("detail", ""))
				if detail.begins_with("Bout purse vs "):
					var who := detail.trim_prefix("Bout purse vs ")
					var old_type := "Not recorded"
					var paren := who.rfind(" (")
					if paren > 0 and who.ends_with(")"):
						var inside := who.substr(paren + 2, who.length() - paren - 3)
						who = who.substr(0, paren)
						var space := inside.rfind(" ")
						old_type = inside.substr(space + 1) if space >= 0 else inside
					fight_history.append({
						"opponent": who,
						"date": str(entry.get("date", "Not recorded")),
						"venue": "Not recorded",
						"city": "",
						"type": old_type,
						"result": "Win",
						"money": int(entry.get("delta", 0)),
					})
		legacy_fights_unrecorded = maxi(0, wins + losses - fight_history.size())
	last_slave_upgrade_note = ""
	slave_origin_id = str(cfg.get_value("career", "slave_origin_id", "market"))
	if not LT.ORIGINS.has(slave_origin_id):
		slave_origin_id = "market"
	sacramentum_taken = bool(cfg.get_value("career", "sacramentum_taken", true))
	emperor_abolition_phase = str(cfg.get_value("career", "emperor_abolition_phase", ""))
	emperor_abolition_decree_year = int(cfg.get_value("career", "emperor_abolition_decree_year", 0))
	premises_type = str(cfg.get_value("career", "premises_type", "rented" if role == Role.LANISTA else ("owned" if is_political_role() else "")))
	free_housing = str(cfg.get_value("career", "free_housing", "bunk"))
	if not LT.FREE_HOUSING_TYPES.has(free_housing):
		free_housing = "bunk"
	hired_doctor_quarters = maxi(0, int(cfg.get_value("career", "hired_doctor_quarters", 0)))
	lanista_auctorati_offers.clear()
	var raw_ao = cfg.get_value("career", "lanista_auctorati_offers", [])
	if raw_ao is Array:
		for item in raw_ao:
			if item is Dictionary:
				lanista_auctorati_offers.append(item)
	if manages_roster() and lanista_auctorati_offers.is_empty():
		generate_lanista_auctorati_offers()
	for i in roster.size():
		if not roster[i].has("age"):
			roster[i]["age"] = 19 + posmod(RN.stable_hash(str(roster[i].get("name", i))), 9)
		if not roster[i].has("talent"):
			roster[i]["talent"] = RomanUniverse.deterministic_talent("roster:%d:%s" % [name_seed, str(roster[i].get("name", i))])
	ensure_world_state()
	RomanUniverse.ensure_amphitheatres_populated(world_state, year, _rng)
	_backfill_names(legacy_names)
	return true


func clear_save(path: String = SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func has_saved_career(path: String = SAVE_PATH) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	return bool(cfg.get_value("career", "active", false))


# ---------------------------------------------------------------------------
# Job 24: 10 manual career save slots (user://career_slot_1.cfg .. _10.cfg).
# The autosave (user://career.cfg) and the legacy (user://legacy.cfg) are separate;
# deleting a slot never touches user://legacy.cfg.
# ---------------------------------------------------------------------------

const SLOT_COUNT := 10
const SLOT_PATH_FORMAT := "user://career_slot_%d.cfg"


static func slot_path(slot_index: int) -> String:
	return SLOT_PATH_FORMAT % slot_index


static func is_valid_slot(slot_index: int) -> bool:
	return slot_index >= 1 and slot_index <= SLOT_COUNT


## Short description of who is being played, for slot cards.
func fighter_summary() -> String:
	if manages_roster():
		var living := living_roster_count()
		return "Ludus (%d fighter%s)" % [living, "" if living == 1 else "s"]
	return Fighter.class_name_of(player_kind)


## Saves the full career state into slot 1..10 and links this career to it.
func save_to_slot(slot_index: int) -> bool:
	if not is_valid_slot(slot_index) or not active:
		return false
	var previous := current_slot
	current_slot = slot_index
	var path := slot_path(slot_index)
	if not save_to_disk(path):
		current_slot = previous
		return false
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		current_slot = previous
		return false
	cfg.set_value("meta", "slot", slot_index)
	cfg.set_value("meta", "role_name", role_name())
	cfg.set_value("meta", "fighter_summary", fighter_summary())
	cfg.set_value("meta", "identity_name", lanista_name if manages_roster() else player_name)
	cfg.set_value("meta", "school_name", school_name)
	cfg.set_value("meta", "week", week)
	cfg.set_value("meta", "bout", bout_number)
	cfg.set_value("meta", "denarii", denarii)
	cfg.set_value("meta", "fame", fame)
	cfg.set_value("meta", "saved_at", Time.get_datetime_string_from_system(false, true))
	cfg.set_value("meta", "saved_unix", int(Time.get_unix_time_from_system()))
	return cfg.save(path) == OK


## Sprint 1 autosave: writes the career into its active slot (and the legacy
## autosave user://career.cfg while the career is active). Careers that ended
## (death, bankruptcy) clear their slot so a finished life cannot be reloaded;
## a retirement (rudis earned / circuit completed) stays saved until promotion.
func autosave() -> bool:
	if current_slot < 1 or not is_valid_slot(current_slot):
		return false
	if not active and (status == "dead" or status == "bankrupt"):
		delete_slot(current_slot)
		return true
	var was_active := active
	active = true
	var ok := save_to_slot(current_slot)
	active = was_active
	if was_active:
		save_to_disk()
	return ok


## First empty slot 1..10, or 0 when all are occupied.
static func first_empty_slot() -> int:
	for i in range(1, SLOT_COUNT + 1):
		if not slot_occupied(i):
			return i
	return 0


# ---------------------------------------------------------------------------
# Sprint 2B (Job 37): individual equipment items per slot
# ---------------------------------------------------------------------------

## Equips every available slot with the plain piece of `tier` and makes sure
## those pieces are owned. Used by legacy gear_tier assignment and migration.
func _set_all_slots_to_tier(tier: int) -> void:
	var t := clampi(tier, GearTier.WORN, GearTier.MASTERWORK)
	gear_equipped = GearItems.default_equipped(player_kind, t)
	for id in GearItems.default_owned(player_kind, t):
		if not gear_owned.has(id):
			gear_owned.append(id)
	_clean_owned()


func _clean_owned() -> void:
	var kept: Array = []
	for id in gear_owned:
		var sid := str(id)
		var p := GearItems.parse_id(sid)
		if p.is_empty() or not GearItems.slot_available(player_kind, str(p["slot"])):
			continue
		if not kept.has(sid):
			kept.append(sid)
	gear_owned = kept


## Loads saved per-slot gear, falling back to the old full-set tier for any
## missing or invalid slot.
func _load_gear_fields(equipped_raw, owned_raw, kind: int, fallback_tier: int) -> void:
	gear_equipped = GearItems.default_equipped(kind, fallback_tier)
	if equipped_raw is Dictionary:
		for slot in GearItems.SLOTS:
			if not equipped_raw.has(slot):
				continue
			var id := str(equipped_raw[slot])
			if GearItems.is_valid_for(kind, slot, id):
				gear_equipped[slot] = id
	gear_owned = []
	if owned_raw is Array:
		for id in owned_raw:
			gear_owned.append(str(id))
	for slot in gear_equipped.keys():
		var id := str(gear_equipped[slot])
		if not gear_owned.has(id):
			gear_owned.append(id)
	_clean_owned()
	_refresh_gear_tier_mirror()


func _load_fighter_gear(f: Dictionary) -> void:
	var kind := int(f.get("kind", player_kind))
	var tier := clampi(int(f.get("gear_tier", GearTier.WORN)), GearTier.WORN, GearTier.MASTERWORK)
	if f.has("gear_equipped") and _roster_tier_overridden(f, tier):
		# Legacy code set this roster fighter's gear_tier directly: follow it.
		gear_owned = []
		var owned_raw = f.get("gear_owned", [])
		if owned_raw is Array:
			for id in owned_raw:
				gear_owned.append(str(id))
		_set_all_slots_to_tier(tier)
		_refresh_gear_tier_mirror()
	elif f.has("gear_equipped"):
		_load_gear_fields(f.get("gear_equipped", {}), f.get("gear_owned", []), kind, tier)
	else:
		gear_owned = []
		_set_all_slots_to_tier(tier)
		_refresh_gear_tier_mirror()


## True when a roster entry's gear_tier was changed directly (legacy callers)
## while its stored pieces still form one uniform, different tier.
func _roster_tier_overridden(f: Dictionary, tier: int) -> bool:
	var ge = f.get("gear_equipped", {})
	if not (ge is Dictionary) or (ge as Dictionary).is_empty():
		return false
	var seen := -1
	for slot in (ge as Dictionary).keys():
		var t := GearItems.tier_of(str(ge[slot]))
		if GearItems.build_of(str(ge[slot])) != "normal":
			return false
		if seen < 0:
			seen = t
		elif seen != t:
			return false
	return seen >= 0 and seen != tier


## Old Lanista roster entries only had gear_tier: give each one matching pieces.
func roster_migrate_gear() -> void:
	for i in roster.size():
		var f: Dictionary = roster[i]
		var kind := int(f.get("kind", 0))
		var tier := clampi(int(f.get("gear_tier", GearTier.WORN)), GearTier.WORN, GearTier.MASTERWORK)
		if not f.has("gear_equipped") or not (f["gear_equipped"] is Dictionary):
			f["gear_equipped"] = GearItems.default_equipped(kind, tier)
			f["gear_owned"] = GearItems.default_owned(kind, tier)
		roster[i] = f


## gear_tier mirrors the lowest equipped tier (the old set was uniform).
func _refresh_gear_tier_mirror() -> void:
	var lowest := GearTier.MASTERWORK
	var any := false
	for slot in gear_equipped.keys():
		lowest = mini(lowest, GearItems.tier_of(str(gear_equipped[slot])))
		any = true
	_gear_sync_lock = true
	if any:
		gear_tier = lowest
	_gear_sync_lock = false


## Class changed: drop pieces the new class cannot wear (Retiarius helmet)
## and give it its own starting piece for any slot that became available.
func adapt_gear_to_class() -> void:
	for slot in GearItems.SLOTS:
		if not GearItems.slot_available(player_kind, slot):
			gear_equipped.erase(slot)
		elif not GearItems.is_valid_for(player_kind, slot, str(gear_equipped.get(slot, ""))):
			var id := GearItems.make_id(slot, GearTier.WORN if role == Role.SLAVE else GearTier.STANDARD)
			gear_equipped[slot] = id
			if not gear_owned.has(id):
				gear_owned.append(id)
	_clean_owned()
	_refresh_gear_tier_mirror()


func equipped_item(slot: String) -> String:
	return str(gear_equipped.get(slot, ""))


func owns_item(id: String) -> bool:
	return gear_owned.has(id)


func can_buy_item(id: String) -> bool:
	var p := GearItems.parse_id(id)
	if p.is_empty() or not active or not _has_living_active_fighter():
		return false
	if not GearItems.slot_available(player_kind, str(p["slot"])):
		return false
	if owns_item(id):
		return false
	if int(p["tier"]) > max_gear_tier_for_role():
		return false
	return denarii >= GearItems.price(id)


## Buys one piece (does not equip it). Autosave is done by the Ludus screen.
func buy_item(id: String) -> Dictionary:
	if not can_buy_item(id):
		var p := GearItems.parse_id(id)
		if not p.is_empty() and owns_item(id):
			return {"ok": false, "message": "You already own that piece."}
		if not p.is_empty() and int(p["tier"]) > max_gear_tier_for_role():
			return {"ok": false, "message": "Slaves may not buy Masterwork gear."}
		return {"ok": false, "message": "Not enough denarii for that piece."}
	var cost := GearItems.price(id)
	denarii -= cost
	gear_owned.append(id)
	_sync_to_selected_fighter()
	last_log = "Bought %s (-%dd). Tap Equip to wear it." % [GearItems.item_name(player_kind, id), cost]
	return {"ok": true, "message": last_log}


func can_equip_item(id: String) -> bool:
	var p := GearItems.parse_id(id)
	if p.is_empty() or not active or not _has_living_active_fighter():
		return false
	var slot := str(p["slot"])
	if not GearItems.slot_available(player_kind, slot) or not owns_item(id):
		return false
	return str(gear_equipped.get(slot, "")) != id


func equip_item(id: String) -> Dictionary:
	if not can_equip_item(id):
		return {"ok": false, "message": "That piece cannot be equipped right now."}
	var slot := str(GearItems.parse_id(id)["slot"])
	gear_equipped[slot] = id
	_refresh_gear_tier_mirror()
	_sync_to_selected_fighter()
	last_log = "Equipped %s." % GearItems.item_name(player_kind, id)
	return {"ok": true, "message": last_log}


## Short summary of what is worn, e.g. "Helmet: Standard Galea".
func gear_slots_summary() -> String:
	var bits: Array[String] = []
	for slot in GearItems.SLOTS:
		if not GearItems.slot_available(player_kind, slot):
			continue
		bits.append("%s: %s" % [GearItems.slot_label(slot), GearItems.item_name(player_kind, equipped_item(slot))])
	return " · ".join(bits)

## Loads slot 1..10 into this career and links it to that slot.
func load_from_slot(slot_index: int) -> bool:
	if not is_valid_slot(slot_index):
		return false
	if not load_from_disk(slot_path(slot_index)):
		return false
	current_slot = slot_index
	return true


static func slot_occupied(slot_index: int) -> bool:
	if not is_valid_slot(slot_index):
		return false
	return has_saved_career(slot_path(slot_index))


static func delete_slot(slot_index: int) -> void:
	if not is_valid_slot(slot_index):
		return
	var path := slot_path(slot_index)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Always 10 entries, slots 1..10.
static func list_slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(1, SLOT_COUNT + 1):
		var entry := {
			"slot": i,
			"occupied": false,
			"role_name": "",
			"fighter_summary": "",
			"week": 0,
			"bout": 0,
			"denarii": 0,
			"fame": 0,
			"saved_at": "",
		}
		var cfg := ConfigFile.new()
		if cfg.load(slot_path(i)) == OK and bool(cfg.get_value("career", "active", false)):
			var r := clampi(int(cfg.get_value("career", "role", Role.SLAVE)), Role.SLAVE, Role.EMPEROR)
			entry["occupied"] = true
			entry["role_name"] = str(cfg.get_value("meta", "role_name", role_name_of(r)))
			var summary := str(cfg.get_value("meta", "fighter_summary", ""))
			if summary.is_empty():
				summary = Fighter.class_name_of(int(cfg.get_value("career", "player_kind", 0)))
			entry["fighter_summary"] = summary
			entry["identity_name"] = RN.clean(cfg.get_value("meta", "identity_name", ""))
			entry["school_name"] = RN.clean(cfg.get_value("meta", "school_name", ""))
			entry["week"] = int(cfg.get_value("meta", "week", cfg.get_value("career", "week", 1)))
			entry["bout"] = int(cfg.get_value("meta", "bout", cfg.get_value("career", "bout_number", 1)))
			entry["denarii"] = int(cfg.get_value("meta", "denarii", cfg.get_value("career", "denarii", 0)))
			entry["fame"] = int(cfg.get_value("meta", "fame", cfg.get_value("career", "fame", 0)))
			entry["saved_at"] = str(cfg.get_value("meta", "saved_at", ""))
		out.append(entry)
	return out


# ---------------------------------------------------------------------------
# Sprint 5 (Job 33): AD 177 price decree and political roles
# (Editor, Senator, Emperor). Balance numbers are ASSUMED.
# ---------------------------------------------------------------------------

const POLITICAL_START_YEAR := 80           ## Job 49: Fixed AD 80 starting year for all careers (Colosseum inauguration).
const EDITOR_START_DENARII := 400         ## ASSUMED: starting treasury for a fresh Editor.
const SENATOR_START_DENARII := 700        ## ASSUMED: starting treasury for a fresh Senator.
const EMPEROR_START_DENARII := 1200       ## ASSUMED: starting treasury for a fresh Emperor.
const EDITOR_START_FAME := 120            ## ASSUMED
const SENATOR_START_FAME := 200           ## ASSUMED
const EMPEROR_START_FAME := 320           ## ASSUMED

## Promotion thresholds (all ASSUMED).
const EDITOR_PROMOTION_DENARII := 150     ## ASSUMED: treasury a Master of Capua lanista needs to sponsor munera.
const SENATOR_PROMOTION_MUNERA := 3       ## ASSUMED: munera hosted as Editor.
const SENATOR_PROMOTION_OPINION := 60     ## ASSUMED
const SENATOR_PROMOTION_FAME := 250       ## ASSUMED
const EMPEROR_PROMOTION_MUNERA := 6       ## ASSUMED: munera hosted in total.
const EMPEROR_PROMOTION_OPINION := 75     ## ASSUMED
const EMPEROR_PROMOTION_FAME := 400       ## ASSUMED

## Public opinion changes after a political headline bout (ASSUMED).
const OPINION_HEADLINE_WIN := 4           ## ASSUMED
const OPINION_HEADLINE_LOSS := -3         ## ASSUMED
const OPINION_HEADLINE_DRAW := 1          ## ASSUMED
const OPINION_TOP_TIER_BONUS := 2         ## ASSUMED: a primus palus on the card pleases the crowd.

## Prize tokens (missilia / sparsio): lottery tokens thrown to the crowd (Meijer:
## "lottery tokens were thrown into the arena, each with the name of an article").
const MISSILIA_COST := 20                 ## ASSUMED denarii per throw.
const MISSILIA_OPINION := 8               ## ASSUMED public opinion boost, bout-scoped.

## Emperor stepping into the sand (Commodus and other emperors, Meijer).
const EMPEROR_BOUT_FAME := 40             ## ASSUMED massive fame for an imperial appearance.
const EMPEROR_PLEBEIAN_CHEERS := 10       ## ASSUMED plebeian cheers.
const EMPEROR_SENATE_SCANDAL := -4        ## ASSUMED senatorial scandal.
const WATCH_HEADLINE_WIN_CHANCE := 0.55   ## ASSUMED chance the hired champion wins a watched headline bout.


func _reset_politics() -> void:
	public_opinion = 50
	editor_munera_hosted = 0
	emperor_bouts_fought = 0
	last_card_tiers = []
	missilia_pending = false
	emperor_steps_in = false
	last_politics_note = ""
	munus_card_ready = false


func emperor_fights_personally() -> bool:
	return role == Role.EMPEROR and emperor_steps_in


func _setup_political_roster(kind: int) -> void:
	var first_f := _make_roster_fighter(_pick_unused_name(), kind, GearTier.FINE_FORGED, 0.06, 0.06, 0.06)
	var second_kind := _pick_recruit_kind(kind)
	var second_f := _make_roster_fighter(_pick_unused_name([first_f["name"]]), second_kind,
		GearTier.STANDARD, 0.0, 0.0, 0.0)
	roster = [first_f, second_f]
	selected_fighter_index = 0
	_sync_from_selected_fighter()


func _setup_political_start(kind: int) -> void:
	year = POLITICAL_START_YEAR
	quarter = 1
	match role:
		Role.EDITOR:
			fame = EDITOR_START_FAME
			denarii = EDITOR_START_DENARII
		Role.SENATOR:
			fame = SENATOR_START_FAME
			denarii = SENATOR_START_DENARII
		_:
			fame = EMPEROR_START_FAME
			denarii = EMPEROR_START_DENARII
	_setup_political_roster(kind)
	last_card_tiers = PoliticsDecree.DEFAULT_CARD.duplicate()
	schedule_next_bout()
	last_log = "%s in %s. Assemble a munus card and host the headline bout." % [role_name(), current_date_label()]


## Editor name shown on the edictum muneris poster.
func editor_poster_name() -> String:
	if not is_political_role():
		return "the sponsor of the munus"
	var who := lanista_name
	if RN.is_generic_lanista(who):
		who = ""
		var f := selected_fighter()
		if not roster.is_empty():
			who = str(roster[0].get("name", ""))
		elif not f.is_empty():
			who = str(f.get("name", ""))
	match role:
		Role.EDITOR:
			return "Editor %s" % who if who != "" else "the Editor"
		Role.SENATOR:
			return "Senator %s" % who if who != "" else "the Senator"
		_:
			return "the Emperor"


func validate_munus_card(tiers: Array) -> Dictionary:
	return PoliticsDecree.validate_munus_card(tiers)


func decree_status_label() -> String:
	return PoliticsDecree.decree_status_label(year)


## Sets the political munus card. Rejected cards are not stored.
func set_munus_card(tiers: Array) -> Dictionary:
	if not is_political_role():
		return {"ok": false, "reason": "Only an Editor, Senator or Emperor assembles a munus card."}
	var v := PoliticsDecree.validate_munus_card(tiers)
	if not bool(v["ok"]):
		return v
	last_card_tiers = []
	for t in tiers:
		last_card_tiers.append(int(t))
	munus_card_ready = false
	save_to_disk()
	return v


## Cycles one slot of the card to the next tier. Returns the validation result.
func cycle_card_slot(index: int) -> Dictionary:
	if not is_political_role():
		return {"ok": false, "reason": "Only a political role edits a munus card."}
	if last_card_tiers.is_empty():
		last_card_tiers = PoliticsDecree.DEFAULT_CARD.duplicate()
	if index < 0 or index >= last_card_tiers.size():
		return {"ok": false, "reason": "No such place on the card."}
	last_card_tiers[index] = (int(last_card_tiers[index]) + 1) % PoliticsDecree.TIER_COUNT
	munus_card_ready = false
	var v := PoliticsDecree.validate_munus_card(last_card_tiers)
	save_to_disk()
	return v


## Pays the rental cost of a valid card and readies the headline bout.
func prepare_munus() -> Dictionary:
	if not is_political_role() or not active:
		return {"ok": false, "reason": "Only an active Editor, Senator or Emperor hosts a munus."}
	if last_card_tiers.is_empty():
		last_card_tiers = PoliticsDecree.DEFAULT_CARD.duplicate()
	var v := PoliticsDecree.validate_munus_card(last_card_tiers)
	if not bool(v["ok"]):
		last_log = str(v["reason"])
		return v
	if munus_card_ready:
		v["reason"] = "The munus card is already paid for. Run the headline bout."
		return v
	var cost := int(v["cost_denarii"])
	if denarii < cost:
		v["ok"] = false
		v["reason"] = "Not enough denarii to hire this card (%d needed, %d held)." % [cost, denarii]
		last_log = str(v["reason"])
		return v
	denarii -= cost
	munus_card_ready = true
	record_ledger("rental", -cost, "Hired munus card (%d fighters)" % int(v["total"]))
	last_log = "Munus card hired for %dd. %s" % [cost, str(v["reason"])]
	save_to_disk()
	v["cost_paid"] = cost
	return v


func can_throw_missilia() -> bool:
	return is_political_role() and active and not missilia_pending and denarii >= MISSILIA_COST


## Throws wooden prize tokens (tesserae / missilia) to the crowd before the bout.
func throw_missilia() -> Dictionary:
	if not is_political_role() or not active:
		return {"ok": false, "reason": "Only an Editor, Senator or Emperor throws prize tokens."}
	if missilia_pending:
		return {"ok": false, "reason": "Prize tokens are already thrown for this bout."}
	if denarii < MISSILIA_COST:
		return {"ok": false, "reason": "Not enough denarii for missilia (%d needed)." % MISSILIA_COST}
	denarii -= MISSILIA_COST
	missilia_pending = true
	record_ledger("missilia", -MISSILIA_COST, "Missilia prize tokens for the crowd")
	var before := public_opinion
	public_opinion = clampi(public_opinion + MISSILIA_OPINION, 0, 100)
	last_log = "Missilia thrown to the crowd (-%dd). Public opinion %d -> %d." % [MISSILIA_COST, before, public_opinion]
	save_to_disk()
	return {"ok": true, "reason": last_log, "opinion_gain": public_opinion - before, "public_opinion": public_opinion}


## Emperor only: choose to fight personally in the headline bout.
func set_emperor_steps_in(enabled: bool) -> bool:
	if role != Role.EMPEROR:
		return false
	emperor_steps_in = enabled
	save_to_disk()
	return true


func _record_political_victory(opp_name: String, purse: int, fame_gain: int, clean: bool, wear: float) -> Dictionary:
	if not emperor_fights_personally() and selected_fighter_index >= 0 and selected_fighter_index < roster.size():
		roster[selected_fighter_index]["wins"] = int(roster[selected_fighter_index].get("wins", 0)) + 1
	_sync_to_selected_fighter()
	advance_quarter()
	bout_number = mini(bout_number + 1, LANISTA_BOUT_LADDER.size())
	actions_left = ACTIONS_PER_WEEK
	schedule_next_bout()
	last_log = "%s defeated %s! The munus earned %dd and +%d Fame." % [
		active_fighter_display_name(), opp_name, purse, fame_gain]
	save_to_disk()
	return {
		"outcome": "win",
		"opponent_name": opp_name,
		"purse": purse,
		"fame_gain": fame_gain,
		"clean_win": clean,
		"gear_wear": int(round(wear)),
		"remaining_hp": int(round(health)),
		"ludus_rank": ludus_rank_name(),
		"fighter_name": active_fighter_display_name(),
	}


## Applies public opinion, munera count and imperial effects after a political bout.
## outcome_kind: win / missio / iugula / draw.
func apply_politics_after_bout(outcome_kind: String, res: Dictionary) -> void:
	if not is_political_role():
		return
	var before := public_opinion
	var notes: Array[String] = []
	var delta := OPINION_HEADLINE_DRAW
	if outcome_kind == "win":
		delta = OPINION_HEADLINE_WIN
	elif outcome_kind != "draw":
		delta = OPINION_HEADLINE_LOSS
	if last_card_tiers.has(PoliticsDecree.Tier.FIRST):
		delta += OPINION_TOP_TIER_BONUS
		notes.append("A primus palus on the card delighted the crowd (+%d)." % OPINION_TOP_TIER_BONUS)
	public_opinion = clampi(public_opinion + delta, 0, 100)
	notes.append("Headline bout: public opinion %+d." % delta)
	if missilia_pending:
		notes.append("Missilia (prize tokens) were thrown to the crowd before the bout.")
	if munus_card_ready:
		editor_munera_hosted += 1
		var sub := EconomyModel.munus_subsidy(role)
		var sub_amt := int(sub["amount"])
		if sub_amt > 0:
			denarii += sub_amt
			record_ledger("subsidy", sub_amt, str(sub["source"]))
			res["subsidy"] = sub_amt
			res["subsidy_source"] = str(sub["source"])
			notes.append("%s: +%dd." % [str(sub["source"]), sub_amt])
	if emperor_fights_personally():
		emperor_bouts_fought += 1
		fame += EMPEROR_BOUT_FAME
		public_opinion = clampi(public_opinion + EMPEROR_PLEBEIAN_CHEERS + EMPEROR_SENATE_SCANDAL, 0, 100)
		notes.append("The Emperor stepped into the sand: +%d Fame, plebeian cheers %+d, senatorial scandal %d." % [
			EMPEROR_BOUT_FAME, EMPEROR_PLEBEIAN_CHEERS, EMPEROR_SENATE_SCANDAL])
	missilia_pending = false
	munus_card_ready = false
	emperor_steps_in = false
	notes.append("Public opinion %d -> %d. Munera hosted: %d." % [before, public_opinion, editor_munera_hosted])
	last_politics_note = " ".join(notes)
	res["politics_note"] = last_politics_note
	res["public_opinion"] = public_opinion
	last_log = "%s %s" % [last_log, last_politics_note]
	if active:
		save_to_disk()


## Watches the headline bout instead of playing it (ASSUMED win chance).
func watch_headline_bout() -> Dictionary:
	if not is_political_role() or not active:
		return {"ok": false, "reason": "Only a political role watches a headline bout."}
	if not munus_card_ready:
		var prep := prepare_munus()
		if not bool(prep["ok"]):
			return prep
	var won := _rng.randf() < WATCH_HEADLINE_WIN_CHANCE
	var res: Dictionary
	if won:
		res = record_bout_result(true, maxf(health, 70.0))
	else:
		var saved_roll := forced_missio_roll
		forced_missio_roll = 0.0  # a watched defeat of the hired champion ends in missio (ASSUMED)
		res = record_bout_result(false, 30.0)
		forced_missio_roll = saved_roll
	res["ok"] = true
	res["watched"] = true
	return res


func can_promote_to_editor() -> bool:
	return role == Role.LANISTA and active and lanista_milestone_reached and denarii >= EDITOR_PROMOTION_DENARII


func can_promote_to_senator() -> bool:
	return role == Role.EDITOR and active and editor_munera_hosted >= SENATOR_PROMOTION_MUNERA \
		and public_opinion >= SENATOR_PROMOTION_OPINION and fame >= SENATOR_PROMOTION_FAME


func can_promote_to_emperor() -> bool:
	return role == Role.SENATOR and active and editor_munera_hosted >= EMPEROR_PROMOTION_MUNERA \
		and public_opinion >= EMPEROR_PROMOTION_OPINION and fame >= EMPEROR_PROMOTION_FAME


func promotion_hint() -> String:
	match role:
		Role.LANISTA:
			return "Editor: Master of Capua (%d wins, %d Fame) and %dd. Now %d wins, %d Fame, %dd." % [
				LANISTA_MILESTONE_BOUTS, LANISTA_MILESTONE_FAME, EDITOR_PROMOTION_DENARII, lanista_wins, fame, denarii]
		Role.EDITOR:
			return "Senator: %d munera, opinion %d, Fame %d. Now %d munera, opinion %d, Fame %d." % [
				SENATOR_PROMOTION_MUNERA, SENATOR_PROMOTION_OPINION, SENATOR_PROMOTION_FAME,
				editor_munera_hosted, public_opinion, fame]
		Role.SENATOR:
			return "Emperor: %d munera, opinion %d, Fame %d. Now %d munera, opinion %d, Fame %d." % [
				EMPEROR_PROMOTION_MUNERA, EMPEROR_PROMOTION_OPINION, EMPEROR_PROMOTION_FAME,
				editor_munera_hosted, public_opinion, fame]
		_:
			return ""


func _unlock_legacy_role(r: int) -> void:
	var leg := LegacyState.load_or_default(legacy_path)
	leg.unlock_role(r)
	leg.record_fame(fame)
	leg.save_to_disk(legacy_path)


func promote_to_editor() -> bool:
	if not can_promote_to_editor():
		return false
	role = Role.EDITOR
	_unlock_legacy_role(Role.EDITOR)
	advance_quarter()
	actions_left = ACTIONS_PER_WEEK
	if last_card_tiers.is_empty():
		last_card_tiers = PoliticsDecree.DEFAULT_CARD.duplicate()
	munus_card_ready = false
	schedule_next_bout()
	last_log = "Your thriving ludus made you an Editor. Assemble a munus card and host the games."
	save_to_disk()
	return true


func promote_to_senator() -> bool:
	if not can_promote_to_senator():
		return false
	role = Role.SENATOR
	_unlock_legacy_role(Role.SENATOR)
	advance_quarter()
	actions_left = ACTIONS_PER_WEEK
	munus_card_ready = false
	last_log = "The Senate admits you. As Senator you sponsor munera and court public opinion."
	save_to_disk()
	return true


func promote_to_emperor() -> bool:
	if not can_promote_to_emperor():
		return false
	role = Role.EMPEROR
	_unlock_legacy_role(Role.EMPEROR)
	advance_quarter()
	actions_left = ACTIONS_PER_WEEK
	munus_card_ready = false
	last_log = "You are proclaimed Emperor. Host the imperial munera, or step into the sand yourself."
	save_to_disk()
	return true


# ---------------------------------------------------------------------------
# Sprint 6 (Job 35): Unified Roman gladiator economic model & sponsiones
# ---------------------------------------------------------------------------

func record_ledger(kind: String, delta: int, detail: String) -> void:
	economy_ledger.append(EconomyModel.make_ledger_entry(current_date_label(), kind, delta, detail))
	while economy_ledger.size() > EconomyModel.LEDGER_MAX_ENTRIES:
		economy_ledger.remove_at(0)


func cost_bearer_matrix() -> Array[Dictionary]:
	return EconomyModel.cost_bearer_matrix(role)


func quarterly_upkeep_preview() -> Dictionary:
	var count := living_roster_count() if manages_roster() else 1
	return EconomyModel.quarterly_upkeep_breakdown(role, count)


func _apply_fighter_death_compensation(fallen_rank: int) -> Dictionary:
	if role == Role.LANISTA:
		var tier := EconomyModel.tier_for_ludus_rank(fallen_rank)
		var comp := EconomyModel.death_compensation_for_tier(tier)
		denarii += comp
		record_ledger("death_comp", comp, "Death compensation from editor (%s)" % PoliticsDecree.tier_name(tier))
		return {"received": comp, "paid": 0, "note": "Editor paid +%dd death compensation." % comp}
	if is_political_role() and not emperor_fights_personally():
		var comp := EconomyModel.death_compensation_for_card(last_card_tiers)
		var paid := mini(denarii, comp)
		denarii -= paid
		record_ledger("death_comp", -paid, "Death compensation paid to supplying lanista")
		return {"received": 0, "paid": paid, "note": "Paid -%dd death compensation to supplying lanista." % paid}
	return {"received": 0, "paid": 0, "note": ""}


func _fighter_power_estimate() -> float:
	var deltas := effective_stat_deltas()
	return 1.0 + float(deltas["strength"]) + float(deltas["endurance"]) + float(deltas["skill"]) + float(gear_tier) * 0.08


func _opponent_power_estimate() -> float:
	var spec := current_bout_spec()
	return 1.0 + float(spec.get("ai_bonus", 0.0)) * 2.5


func current_wager_odds() -> Dictionary:
	var bias := clampf(float(scutarii_rep - parmularii_rep) / 100.0, -0.15, 0.15)
	return EconomyModel.compute_wager_odds(_fighter_power_estimate(), _opponent_power_estimate(), fame, bias)


func has_active_wager() -> bool:
	return not active_wager.is_empty() and int(active_wager.get("stake", 0)) > 0


## Places an optional pre-bout arena wager (sponsio). pick: "win" or "opponent".
func place_wager(amount: int, pick: String = "win") -> Dictionary:
	if not active:
		return {"ok": false, "reason": "No active career."}
	if has_active_wager():
		return {"ok": false, "reason": "A sponsio wager is already placed on this bout."}
	if pick != "win" and pick != "opponent":
		return {"ok": false, "reason": "Invalid wager pick."}
	if amount < EconomyModel.WAGER_MIN or amount > EconomyModel.WAGER_MAX:
		return {"ok": false, "reason": "Wager must be between %dd and %dd." % [EconomyModel.WAGER_MIN, EconomyModel.WAGER_MAX]}
	if denarii < amount:
		return {"ok": false, "reason": "Not enough denarii (%dd needed, %dd held)." % [amount, denarii]}
	var odds := current_wager_odds()
	var mult := float(odds["win_mult"]) if pick == "win" else float(odds["opponent_mult"])
	denarii -= amount
	active_wager = {
		"stake": amount,
		"pick": pick,
		"multiplier": mult,
		"opponent": opponent_display_name(),
	}
	record_ledger("wager_stake", -amount, "Sponsio stake on %s (%.2fx)" % [pick, mult])
	last_log = "Placed %dd sponsio on %s at %.2fx." % [amount, pick, mult]
	save_to_disk()
	return {"ok": true, "reason": last_log, "wager": active_wager.duplicate(true)}


## Cancels an active pre-bout wager and refunds the stake.
func cancel_wager() -> Dictionary:
	if not has_active_wager():
		return {"ok": false, "reason": "No active wager to cancel."}
	var stake := int(active_wager.get("stake", 0))
	denarii += stake
	active_wager = {}
	record_ledger("wager_refund", stake, "Cancelled sponsio stake refunded")
	last_log = "Cancelled sponsio; %dd refunded." % stake
	save_to_disk()
	return {"ok": true, "reason": last_log, "refunded": stake}


func _settle_active_wager(bout_outcome: String, res: Dictionary) -> void:
	last_economy_note = ""
	if not has_active_wager():
		return
	var settled := EconomyModel.settle_wager(active_wager, bout_outcome)
	active_wager = {}
	if not bool(settled["settled"]):
		return
	var payout := int(settled["payout"])
	if payout > 0:
		denarii += payout
		record_ledger("wager_payout", payout, str(settled["summary"]))
	else:
		record_ledger("wager_loss", 0, str(settled["summary"]))
	last_economy_note = str(settled["summary"])
	res["wager_result"] = settled
	res["economy_note"] = last_economy_note
	last_log = "%s %s" % [last_log, last_economy_note]


# ---------------------------------------------------------------------------
# Sprint 7 (Jobs 36 & 34): Living Roman Universe & AI Recruiting Market
# ---------------------------------------------------------------------------

func ensure_world_state() -> void:
	if world_state.is_empty() or not world_state.has("ai_gladiators"):
		world_state = RomanUniverse.create_initial_world(year, quarter, _rng)
		if not school_name.is_empty():
			_resolve_rival_school_collisions()
			_reconcile_fighter_names()
	else:
		RomanUniverse.ensure_amphitheatres_populated(world_state, year, _rng)
		# Job 56: backfill era trends and chronicle for older saves.
		RomanUniverse.ET.ensure(world_state, year, quarter, false)


func _record_initial_historical_events() -> void:
	ensure_world_state()
	var evs := RomanUniverse.check_historical_events(year, quarter, seen_historical_events)
	var chronicle: Array = world_state.get("chronicle", [])
	var date_lbl := "%s · Q%d" % [format_year(year), clampi(quarter, 1, 4)]
	for ev in evs:
		var ev_id := str(ev["id"])
		if not seen_historical_events.has(ev_id):
			seen_historical_events.append(ev_id)
		chronicle.append({
			"date": date_lbl,
			"kind": "historical",
			"text": "[HISTORY] %s: %s" % [str(ev["title"]), str(ev["summary"])],
		})
	while chronicle.size() > RomanUniverse.MAX_CHRONICLE_ENTRIES:
		chronicle.remove_at(0)
	world_state["chronicle"] = chronicle
	if not evs.is_empty():
		last_world_note = "%s — %s" % [str(evs[0]["title"]), str(evs[0]["summary"])]


func active_regional_munera() -> Array[Dictionary]:
	var out := RomanUniverse.active_munera_for_quarter(year, quarter)
	var ludi = world_state.get("rival_ludi", [])
	if ludi is Array and not (ludi as Array).is_empty():
		for i in out.size():
			var supplier := RomanUniverse.supplier_for_munus(out[i], ludi, i)
			out[i]["school_name"] = str(supplier.get("name", ""))
			out[i]["lanista"] = str(supplier.get("lanista", ""))
	return out


func world_chronicle() -> Array:
	ensure_world_state()
	return world_state.get("chronicle", [])


func market_gladiators() -> Array:
	ensure_world_state()
	var out: Array = []
	for f in world_state.get("ai_gladiators", []):
		if f is Dictionary and bool(f.get("alive", false)) and bool(f.get("available", false)):
			out.append(f)
	return out


func rival_ludi() -> Array:
	ensure_world_state()
	return world_state.get("rival_ludi", [])


## Job 56: the player's recruiting market follows the same era prices and caps.
func era_market_cost(af: Dictionary) -> int:
	var base := int(af.get("cost", RomanUniverse.market_cost_for_tier(int(af.get("tier", 1)))))
	var era: Dictionary = world_state.get("era_state", {})
	if era.is_empty():
		return base
	return RomanUniverse.ET.recruit_cost(era, base, str(af.get("status", "slave")) == "free")


func can_recruit_market_gladiator(ai_id: int) -> bool:
	if not active or not manages_roster():
		return false
	if living_roster_count() >= barracks_roster_capacity():
		return false
	for f in market_gladiators():
		if int(f.get("id", -1)) == ai_id:
			return denarii >= era_market_cost(f)
	return false


## Recruits a named AI gladiator directly from the living regional market
## (available to Lanista, Editor, Senator, and Emperor careers).
func recruit_market_gladiator(ai_id: int) -> Dictionary:
	if not active or not manages_roster():
		return {"ok": false, "reason": "Only Lanista or Political careers can recruit from the market."}
	var cap_r := barracks_roster_capacity()
	if living_roster_count() >= cap_r:
		return {"ok": false, "reason": "Your barracks are full (%d/%d). Upgrade Barracks (Cellae) to house more fighters." % [living_roster_count(), cap_r]}
	ensure_world_state()
	var pool: Array = world_state.get("ai_gladiators", [])
	var found_idx := -1
	for i in pool.size():
		if int(pool[i].get("id", -1)) == ai_id and bool(pool[i].get("available", false)):
			found_idx = i
			break
	if found_idx < 0:
		return {"ok": false, "reason": "Fighter is no longer available on the market."}
	var af: Dictionary = pool[found_idx]
	var cost := era_market_cost(af)
	if denarii < cost:
		return {"ok": false, "reason": "Not enough denarii (%dd needed, %dd held)." % [cost, denarii]}
	denarii -= cost
	var tier_i := clampi(int(af.get("tier", 1)), 0, 4)
	var g_tier: int = GearTier.WORN if tier_i == 0 else (GearTier.STANDARD if tier_i <= 2 else GearTier.FINE_FORGED)
	var stat_b := -0.02 + float(tier_i) * 0.025
	var kind_i := int(af.get("kind", Fighter.GladiatorClass.MURMILLO))
	var f_name := RN.clean(af.get("name", ""))
	var own_names: Array = []
	for rf in roster:
		own_names.append(RN.clean(rf.get("name", "")))
	if RN.is_generic_fighter(f_name) or RN.contains_name(own_names, f_name):
		f_name = RN.gladiator("%d:hire:%d" % [name_seed, ai_id], _career_fighter_names(true))
	var recruit := _make_roster_fighter(f_name, kind_i, g_tier, stat_b, stat_b, stat_b)
	recruit["age"] = int(af.get("age", RomanUniverse.DEFAULT_FIGHTER_AGE))
	recruit["talent"] = clampf(float(af.get("talent", RomanUniverse.roll_talent(_rng))), RomanUniverse.TALENT_MIN, RomanUniverse.TALENT_MAX)
	recruit["wins"] = int(af.get("wins", 0))
	recruit["losses"] = int(af.get("losses", 0))
	var placed_idx := -1
	for i in roster.size():
		if not bool(roster[i].get("alive", false)):
			roster[i] = recruit
			placed_idx = i
			break
	if placed_idx < 0:
		roster.append(recruit)
		placed_idx = roster.size() - 1
	af["available"] = false
	pool.remove_at(found_idx)
	world_state["ai_gladiators"] = pool
	var chronicle: Array = world_state.get("chronicle", [])
	chronicle.append({
		"date": "%s · Q%d" % [format_year(year), clampi(quarter, 1, 4)],
		"kind": "market",
		"text": "Your house recruited %s (%s, age %d, %dW-%dL) from the market for %dd." % [
			f_name, Fighter.class_name_of(kind_i), int(recruit["age"]),
			int(recruit["wins"]), int(recruit["losses"]), cost],
	})
	while chronicle.size() > RomanUniverse.MAX_CHRONICLE_ENTRIES:
		chronicle.remove_at(0)
	world_state["chronicle"] = chronicle
	record_ledger("recruit", -cost, "Market recruit: %s (%s)" % [f_name, Fighter.class_name_of(kind_i)])
	last_log = "Recruited %s (%s, age %d) from the market for %dd." % [
		f_name, Fighter.class_name_of(kind_i), int(recruit["age"]), cost]
	save_to_disk()
	return {"ok": true, "reason": last_log, "index": placed_idx, "cost": cost, "name": f_name}


# ---------------------------------------------------------------------------
# Job 47: Roman names, uniqueness and save migration
# ---------------------------------------------------------------------------

func opponent_display_name() -> String:
	var n := opponent_name
	if RN.is_generic_fighter(n):
		n = RN.gladiator("%d:opponent:%d:%d" % [name_seed, week, bout_number], [player_name])
	return "%s (%s %s)" % [n, opponent_rank, Fighter.class_name_of(opponent_kind)]


func contract_opponent_display_name(c: Dictionary) -> String:
	var n := RN.clean(c.get("opponent_name", ""))
	if RN.is_generic_fighter(n):
		n = RN.gladiator("%d:contract" % name_seed, [player_name])
	return "%s (%s %s)" % [n, str(c.get("rank", "")), Fighter.class_name_of(int(c.get("opponent_kind", opponent_kind)))]


## One-line identity shown in the career hub.
func identity_summary() -> String:
	if manages_roster():
		var title := "Lanista" if role == Role.LANISTA else role_name()
		return "%s %s · %s · Fighter: %s" % [title, lanista_name, school_name, active_fighter_display_name()]
	return "%s · %s · Lanista: %s" % [active_fighter_display_name(), school_name, lanista_name]


func _rival_list() -> Array:
	var l = world_state.get("rival_ludi", [])
	return l if l is Array else []


func _assign_starting_school() -> void:
	if manages_roster():
		_found_own_school()
	else:
		var e: Dictionary = RN.employer_school(starting_era_id, year, role == Role.FREE_GLADIATOR)
		school_name = str(e["name"])
		lanista_name = str(e["lanista"])


func _found_own_school() -> void:
	var used_l: Array = []
	var used_s: Array = []
	if not lanista_name.is_empty():
		used_l.append(lanista_name)
	if not school_name.is_empty():
		used_s.append(school_name)
	for r in _rival_list():
		if r is Dictionary:
			used_l.append(RN.clean(r.get("lanista", "")))
			used_s.append(RN.clean(r.get("name", "")))
	var city: String = RN.city_for_era(starting_era_id, year)
	var owner: String = RN.lanista("%d:owner" % name_seed, used_l)
	var sn: String = RN.school_for_lanista(owner, city)
	var tries := 0
	while RN.contains_name(used_s, sn) and tries < 30:
		used_l.append(owner)
		owner = RN.lanista("%d:owner:%d" % [name_seed, tries], used_l)
		sn = RN.school_for_lanista(owner, city)
		tries += 1
	lanista_name = owner
	school_name = sn


func _resolve_rival_school_collisions() -> Dictionary:
	var renamed := {}
	var ludi := _rival_list()
	if ludi.is_empty():
		return renamed
	var all_s: Array = [school_name]
	var all_l: Array = [lanista_name]
	for r in ludi:
		if r is Dictionary:
			all_s.append(RN.clean(r.get("name", "")))
			all_l.append(RN.clean(r.get("lanista", "")))
	var seen_s: Array = [school_name]
	var seen_l: Array = [lanista_name]
	for r in ludi:
		if not (r is Dictionary):
			continue
		var sn := RN.clean(r.get("name", ""))
		var ln := RN.clean(r.get("lanista", ""))
		if RN.contains_name(seen_s, sn) or RN.contains_name(seen_l, ln):
			var alt: Dictionary = RN.alternative_school(year, all_s, all_l, RN.clean(r.get("region", "")))
			r["name"] = str(alt["name"])
			r["lanista"] = str(alt["lanista"])
			r["city"] = str(alt["city"])
			all_s.append(str(r["name"]))
			all_l.append(str(r["lanista"]))
			if not sn.is_empty():
				renamed[sn] = str(r["name"])
			sn = str(r["name"])
			ln = str(r["lanista"])
		seen_s.append(sn)
		seen_l.append(ln)
	if not renamed.is_empty():
		_apply_school_renames(renamed)
	return renamed


func _school_owner(sn: String) -> String:
	for r in _rival_list():
		if r is Dictionary and RN.clean(r.get("name", "")) == sn:
			return RN.clean(r.get("lanista", ""))
	return ""


func _apply_school_renames(renamed: Dictionary) -> void:
	var pool = world_state.get("ai_gladiators", [])
	if pool is Array:
		for f in pool:
			if f is Dictionary:
				var old := RN.clean(f.get("ludus", ""))
				if renamed.has(old):
					f["ludus"] = str(renamed[old])
					f["lanista"] = _school_owner(str(f["ludus"]))
	for c in contracts:
		var old_c := RN.clean(c.get("opponent_school", ""))
		if renamed.has(old_c):
			c["opponent_school"] = str(renamed[old_c])
			c["opponent_lanista"] = _school_owner(str(c["opponent_school"]))
	if renamed.has(opponent_school):
		opponent_school = str(renamed[opponent_school])
		opponent_lanista = _school_owner(opponent_school)


func _opponent_house(key: String) -> Dictionary:
	var ludi := _rival_list()
	if ludi.is_empty():
		ludi = RN.rival_schools(year)
		var filtered: Array = []
		for r in ludi:
			if str(r["name"]) != school_name and str(r["lanista"]) != lanista_name:
				filtered.append(r)
		if not filtered.is_empty():
			ludi = filtered
	return ludi[posmod(RN.stable_hash(key), ludi.size())]


func _own_fighter_names() -> Array:
	var used: Array = []
	if not player_name.is_empty():
		used.append(player_name)
	for f in roster:
		var n := RN.clean(f.get("name", ""))
		if not n.is_empty():
			used.append(n)
	return used


func _market_names() -> Array:
	var used: Array = []
	var pool = world_state.get("ai_gladiators", [])
	if pool is Array:
		for f in pool:
			if f is Dictionary and bool(f.get("alive", true)) and bool(f.get("available", true)):
				var n := RN.clean(f.get("name", ""))
				if not n.is_empty():
					used.append(n)
	return used


func _career_fighter_names(include_market: bool) -> Array:
	var used := _own_fighter_names()
	if not opponent_name.is_empty():
		used.append(opponent_name)
	if role == Role.FREE_GLADIATOR:
		for c in contracts:
			var n := RN.clean(c.get("opponent_name", ""))
			if not n.is_empty():
				used.append(n)
	if include_market:
		used.append_array(_market_names())
	return used


func _bout_key(suffix: String = "") -> String:
	return "%d:bout:%d:%d:%d:%d:%d%s" % [name_seed, role, week, bout_number, wins, losses, suffix]


func _assign_opponent_name() -> void:
	var used := _own_fighter_names()
	used.append_array(_market_names())
	if not opponent_name.is_empty():
		used.append(opponent_name)  # A new bout brings a different opponent.
	var key := _bout_key()
	opponent_name = RN.gladiator(key, used)
	var house := _opponent_house(key)
	opponent_school = RN.clean(house.get("name", ""))
	opponent_lanista = RN.clean(house.get("lanista", ""))


func _assign_contract_names() -> void:
	var used := _own_fighter_names()
	used.append_array(_market_names())
	if not opponent_name.is_empty():
		used.append(opponent_name)
	for i in contracts.size():
		var key := _bout_key(":contract%d" % i)
		var n: String = RN.gladiator(key, used)
		used.append(n)
		var house := _opponent_house(key)
		contracts[i]["opponent_name"] = n
		contracts[i]["opponent_school"] = RN.clean(house.get("name", ""))
		contracts[i]["opponent_lanista"] = RN.clean(house.get("lanista", ""))


func _sync_reserved_names() -> void:
	if world_state.is_empty():
		return
	var reserved := _own_fighter_names()
	if not opponent_name.is_empty():
		reserved.append(opponent_name)
	if role == Role.FREE_GLADIATOR:
		for c in contracts:
			var n := RN.clean(c.get("opponent_name", ""))
			if not n.is_empty():
				reserved.append(n)
	world_state["reserved_names"] = reserved


## Keeps every active fighter (player, roster, current card, market) uniquely named.
## Existing valid names are preserved; only missing, generic or duplicate ones change.
func _reconcile_fighter_names(legacy: bool = false) -> Dictionary:
	var mapping := {}
	var used: Array = []

	# Reserve valid names first, in priority order, so a repair cannot take a name
	# that belongs to another fighter later in the list.
	var entries: Array = []
	if RN.is_generic_fighter(player_name):
		var old_p := player_name
		player_name = ""
		mapping[old_p] = ""
	var player_ok: bool = not player_name.is_empty()
	if player_ok:
		used.append(player_name)

	for i in roster.size():
		entries.append({"d": roster[i], "k": "name", "id": "roster:%d" % i, "roster": true})
	if role == Role.FREE_GLADIATOR and not contracts.is_empty():
		for i in contracts.size():
			entries.append({"d": contracts[i], "k": "opponent_name", "id": "contract:%d" % i, "roster": false})
	else:
		entries.append({"d": {"opponent_name": opponent_name}, "k": "opponent_name", "id": "opponent", "roster": false, "self": true})
	var pool = world_state.get("ai_gladiators", [])
	if pool is Array:
		for i in pool.size():
			if pool[i] is Dictionary and bool(pool[i].get("alive", true)) and bool(pool[i].get("available", true)):
				entries.append({"d": pool[i], "k": "name", "id": "market:%s" % str(pool[i].get("id", i)), "roster": false})

	for e in entries:
		var d: Dictionary = e["d"]
		var n := RN.clean(d.get(e["k"], ""))
		var ok: bool = not RN.is_generic_fighter(n, legacy and bool(e["roster"]))
		if ok and RN.contains_name(used, n):
			ok = false
		e["ok"] = ok
		e["old"] = n
		if ok:
			used.append(n)

	if not player_ok:
		player_name = RN.gladiator("%d:player" % name_seed, used)
		used.append(player_name)
	mapping.erase("")

	for e in entries:
		var d2: Dictionary = e["d"]
		if not bool(e["ok"]):
			var replacement: String = RN.gladiator("%d:%s:%d" % [name_seed, str(e["id"]), week], used)
			d2[e["k"]] = replacement
			used.append(replacement)
			var old2 := str(e["old"])
			if not old2.is_empty() and not RN.contains_name(used.slice(0, used.size() - 1), old2) and not mapping.has(old2):
				mapping[old2] = replacement
		if bool(e.get("self", false)):
			opponent_name = str(d2[e["k"]])

	if role == Role.FREE_GLADIATOR and not contracts.is_empty():
		for i in contracts.size():
			var c: Dictionary = contracts[i]
			_fix_opponent_house(c, _bout_key(":contract%d" % i))
		var selected := current_contract()
		opponent_name = str(selected["opponent_name"])
		opponent_school = str(selected["opponent_school"])
		opponent_lanista = str(selected["opponent_lanista"])
	else:
		var h := {"opponent_school": opponent_school, "opponent_lanista": opponent_lanista}
		_fix_opponent_house(h, _bout_key())
		opponent_school = str(h["opponent_school"])
		opponent_lanista = str(h["opponent_lanista"])

	_sync_reserved_names()
	return mapping


func _fix_opponent_house(c: Dictionary, key: String) -> void:
	var sn := RN.clean(c.get("opponent_school", ""))
	var ln := RN.clean(c.get("opponent_lanista", ""))
	var ludi := _rival_list()
	var known := false
	for r in ludi:
		if r is Dictionary and RN.clean(r.get("name", "")) == sn:
			known = true
			ln = RN.clean(r.get("lanista", ""))
			break
	if not known or RN.is_generic_school(sn):
		var house := _opponent_house(key)
		sn = RN.clean(house.get("name", ""))
		ln = RN.clean(house.get("lanista", ""))
	c["opponent_school"] = sn
	c["opponent_lanista"] = ln


func _backfill_names(legacy: bool) -> void:
	# Player's own school and lanista.
	var school_bad: bool = RN.is_generic_school(school_name)
	var lanista_bad: bool = RN.is_generic_lanista(lanista_name)
	if school_bad and lanista_bad:
		_assign_starting_school()
	elif school_bad:
		if RN.LEGACY_LANISTAE.has(lanista_name):
			lanista_name = str(RN.LEGACY_LANISTAE[lanista_name])
		var city: String = RN.city_for_era(starting_era_id, year)
		school_name = RN.school_for_lanista(lanista_name, city)
	elif lanista_bad:
		var found := ""
		for candidate in RN.rival_schools(year) + RN.alternative_schools(year) + [
			RN.employer_school(starting_era_id, year, false),
			RN.employer_school(starting_era_id, year, true)]:
			if str(candidate["name"]) == school_name:
				found = str(candidate["lanista"])
				break
		if found.is_empty():
			for e in RN.LANISTAE:
				if school_name.begins_with("Ludus %s — " % str(e[1])):
					found = str(e[0])
					break
		if found.is_empty():
			var taken: Array = []
			for r in _rival_list():
				if r is Dictionary:
					taken.append(RN.clean(r.get("lanista", "")))
			found = RN.lanista("%d:owner" % name_seed, taken)
		lanista_name = found

	var renamed: Dictionary = RomanUniverse.backfill_world_names(world_state, year)
	_apply_school_renames(renamed)
	var collisions := _resolve_rival_school_collisions()
	renamed.merge(collisions, true)

	var mapping := _reconcile_fighter_names(legacy)
	for k in renamed:
		mapping[k] = renamed[k]

	# Legacy opponent descriptions, e.g. "Novice Thraex".
	var old_opp := "%s %s" % [opponent_rank, Fighter.class_name_of(opponent_kind)]
	if legacy:
		mapping[old_opp] = opponent_display_name()
		for c in contracts:
			var co := "%s %s" % [str(c.get("rank", "")), Fighter.class_name_of(int(c.get("opponent_kind", opponent_kind)))]
			if not mapping.has(co):
				mapping[co] = contract_opponent_display_name(c)
		var wager_opp := RN.clean(active_wager.get("opponent", ""))
		if not wager_opp.is_empty() and RN.is_generic_fighter(wager_opp):
			active_wager["opponent"] = opponent_display_name()

		# Rewrite the opening career message of an older save.
		if last_log.begins_with("Bought into the Capua ludus as a "):
			last_log = "%s was bought into %s, run by %s, as a %s. Prepare for Bout 1." % [
				player_name, school_name, lanista_name, Fighter.class_name_of(player_kind)]
		elif last_log.begins_with("Free ") and last_log.contains(" in Capua (") and last_log.contains("Sign an auctoramentum"):
			last_log = "%s, free %s of %s, %s, trains under %s. Sign an auctoramentum contract (25%% bonus share) to begin." % [
				player_name, Fighter.class_name_of(player_kind), school_name, current_date_label(), lanista_name]
		elif last_log.begins_with("Founded your Capua ludus"):
			last_log = last_log.replace("Founded your Capua ludus", "%s founded %s" % [lanista_name, school_name])

	if not active_wager.is_empty():
		var wo := RN.clean(active_wager.get("opponent", ""))
		if RN.is_generic_fighter(wo):
			active_wager["opponent"] = opponent_display_name()

	if mapping.is_empty():
		return
	last_log = RN.replace_names(last_log, mapping)
	for entry in economy_ledger:
		for k in entry.keys():
			if entry[k] is String and str(k) in ["detail", "text", "description"]:
				entry[k] = RN.replace_names(str(entry[k]), mapping)
	var chronicle = world_state.get("chronicle", [])
	if chronicle is Array:
		for entry in chronicle:
			if entry is Dictionary and str(entry.get("kind", "")) != "historical":
				entry["text"] = RN.replace_names(str(entry.get("text", "")), mapping)


## Names of the hired fighters on a political munus card, unique among active fighters.
func munus_card_fighter_names() -> Array:
	var used := _career_fighter_names(true)
	var out: Array = []
	for i in last_card_tiers.size():
		var n: String = RN.gladiator("%d:munus:%d:%d" % [name_seed, editor_munera_hosted, i], used)
		used.append(n)
		out.append(n)
	return out

# ---------------------------------------------------------------------------
# Jobs 48 & 49: Talent, Facility Progression & 45-Amphitheatre World Accessors
# ---------------------------------------------------------------------------

func active_fighter_talent() -> float:
	if manages_roster():
		var f := selected_fighter()
		if not f.is_empty():
			return clampf(float(f.get("talent", 1.0)), RomanUniverse.TALENT_MIN, RomanUniverse.TALENT_MAX)
	return clampf(player_talent, RomanUniverse.TALENT_MIN, RomanUniverse.TALENT_MAX)


func active_fighter_talent_label() -> String:
	return RomanUniverse.talent_label(active_fighter_talent())


func training_facility_multiplier() -> float:
	## ASSUMED: Ludus tier (+10% per tier) * Training Tools tier (1.0 / 1.15 / 1.30).
	var lt := clampi(ludus_tier, 0, 3)
	var tt := clampi(training_tools_tier, 0, 2)
	return (1.0 + 0.10 * float(lt)) * RomanUniverse.FACILITY_TOOLS_MULT[tt]


func facility_info(facility_id: String, latin: bool = false) -> Dictionary:
	match facility_id:
		"ludus", "yard":
			var max_t := LT.PREMISES_RENT_MAX_YARD_TIER if (role == Role.LANISTA and premises_type == "rented") else 3
			var t := clampi(ludus_tier, 0, max_t)
			return {
				"id": "ludus",
				"title": "Area et Pali" if latin else "Training Yard & Palus Posts",
				"tier": t,
				"max_tier": max_t,
				"label": LT.facility_tier_label("ludus", t, latin),
				"next_label": LT.facility_tier_label("ludus", t + 1, latin) if t < max_t else ("Maximus" if latin else "Maxed"),
				"next_cost": LT.YARD_COSTS[t + 1] if t < max_t else 0,
			}
		"infirmary":
			var t := clampi(infirmary_tier, 0, 3)
			var max_t := 3
			return {
				"id": "infirmary",
				"title": "Valetudinarium" if latin else "Infirmary & Medici",
				"tier": t,
				"max_tier": max_t,
				"label": LT.facility_tier_label("infirmary", t, latin),
				"next_label": LT.facility_tier_label("infirmary", t + 1, latin) if t < max_t else ("Maximus" if latin else "Maxed"),
				"next_cost": LT.INFIRMARY_COSTS[t + 1] if t < max_t else 0,
			}
		"kitchen":
			var t := clampi(kitchen_tier, 0, 3)
			var max_t := 3
			return {
				"id": "kitchen",
				"title": "Culina (Victus Hordearii)" if latin else "Kitchen & Diet",
				"tier": t,
				"max_tier": max_t,
				"label": LT.facility_tier_label("kitchen", t, latin),
				"next_label": LT.facility_tier_label("kitchen", t + 1, latin) if t < max_t else ("Maximus" if latin else "Maxed"),
				"next_cost": LT.KITCHEN_COSTS[t + 1] if t < max_t else 0,
			}
		"barracks":
			var t := clampi(barracks_tier, 0, 3)
			var max_t := 3
			return {
				"id": "barracks",
				"title": "Cellae (Habitacula)" if latin else "Barracks (Cellae)",
				"tier": t,
				"max_tier": max_t,
				"label": LT.facility_tier_label("barracks", t, latin),
				"next_label": LT.facility_tier_label("barracks", t + 1, latin) if t < max_t else ("Maximus" if latin else "Maxed"),
				"next_cost": LT.BARRACKS_COSTS[t + 1] if t < max_t else 0,
			}
		"armoury":
			var t := clampi(armoury_tier, 0, 2)
			var max_t := 2
			return {
				"id": "armoury",
				"title": "Armamentarium" if latin else "Armoury & Smith",
				"tier": t,
				"max_tier": max_t,
				"label": LT.facility_tier_label("armoury", t, latin),
				"next_label": LT.facility_tier_label("armoury", t + 1, latin) if t < max_t else ("Maximus" if latin else "Maxed"),
				"next_cost": LT.ARMOURY_COSTS[t + 1] if t < max_t else 0,
			}
		"training_tools":
			var t := clampi(training_tools_tier, 0, 2)
			var max_t := 2
			return {
				"id": "training_tools",
				"title": "Instrumenta" if latin else "Training Tools",
				"tier": t,
				"max_tier": max_t,
				"label": RomanUniverse.tools_tier_name(t),
				"next_label": RomanUniverse.tools_tier_name(t + 1) if t < max_t else "Maxed",
				"next_cost": RomanUniverse.FACILITY_TOOLS_COSTS[t + 1] if t < max_t else 0,
			}
		_:
			return {}
	return {}


func can_upgrade_facility(facility_id: String) -> bool:
	if not active or not manages_roster():
		return false
	var info := facility_info(facility_id)
	if info.is_empty():
		return false
	if int(info["tier"]) >= int(info["max_tier"]):
		return false
	return denarii >= int(info["next_cost"])


func upgrade_facility(facility_id: String) -> Dictionary:
	var info := facility_info(facility_id)
	if info.is_empty():
		return {"ok": false, "message": "Unknown facility: %s" % facility_id}
	if not manages_roster():
		return {"ok": false, "message": "Only a Lanista or political patron can upgrade ludus facilities."}
	if int(info["tier"]) >= int(info["max_tier"]):
		return {"ok": false, "message": "%s is already at maximum tier (%s)." % [str(info["title"]), str(info["label"])]}
	var cost := int(info["next_cost"])
	if denarii < cost:
		return {"ok": false, "message": "Need %dd to upgrade to %s (have %dd)." % [cost, str(info["next_label"]), denarii]}
	denarii -= cost
	var new_tier := int(info["tier"]) + 1
	match facility_id:
		"ludus", "yard":
			ludus_tier = new_tier
			if new_tier >= 1:
				training_tools_tier = maxi(training_tools_tier, mini(new_tier, 2))
			if new_tier >= 2:
				owned_by_real_ludus = true
		"infirmary":
			infirmary_tier = new_tier
		"kitchen":
			kitchen_tier = new_tier
		"barracks":
			barracks_tier = new_tier
		"armoury":
			armoury_tier = new_tier
		"training_tools":
			training_tools_tier = new_tier
	_refresh_quarter_hours()
	var new_label := str(info["next_label"])
	record_ledger("facility", -cost, "Upgraded %s to %s" % [str(info["title"]), new_label])
	last_log = "Upgraded %s to %s (-%dd)." % [str(info["title"]), new_label, cost]
	save_to_disk()
	return {"ok": true, "message": last_log, "tier": new_tier, "cost": cost, "label": new_label}


func facilities_summary(latin: bool = false) -> String:
	return "%s · %s · %s · %s · %s" % [
		LT.facility_tier_label("ludus", ludus_tier, latin),
		LT.facility_tier_label("infirmary", infirmary_tier, latin),
		LT.facility_tier_label("kitchen", kitchen_tier, latin),
		LT.facility_tier_label("barracks", barracks_tier, latin),
		LT.facility_tier_label("armoury", armoury_tier, latin),
	]


# ---------------------------------------------------------------------------
# Sprint 9 (Jobs 39, 61, 41, 67): Workout Hours, Detraining, Mini-Game Drills,
# Slave Progression/Transfers, Origin/Sacramentum & Auctorati Recruiting
# ---------------------------------------------------------------------------

func _refresh_quarter_hours() -> void:
	quarter_hours_max = LT.effective_quarter_hours(health, kitchen_tier, barracks_tier)
	quarter_hours_left = quarter_hours_max


func _mark_stat_trained(stat: String) -> void:
	match stat:
		"strength":
			trained_this_quarter["strength"] = true
		"endurance", "toughness":
			trained_this_quarter["conditioning"] = true
		"skill", "speed":
			trained_this_quarter["weapon"] = true


func _apply_quarterly_decay_and_reset_hours() -> void:
	var decay := LT.compute_quarter_decay(neglect_counts, trained_this_quarter, active_fighter_age(), kitchen_tier)
	neglect_counts = decay["neglect"]
	last_decay_note_en = str(decay["note_en"])
	last_decay_note_la = str(decay["note_la"])
	var d: Dictionary = decay["deltas"]
	if _has_living_active_fighter():
		strength_bonus = maxf(LT.DECAY_FLOOR_BONUS, snappedf(strength_bonus + float(d["strength"]), 0.005))
		endurance_bonus = maxf(LT.DECAY_FLOOR_BONUS, snappedf(endurance_bonus + float(d["endurance"]), 0.005))
		toughness_bonus = maxf(LT.DECAY_FLOOR_BONUS, snappedf(toughness_bonus + float(d["toughness"]), 0.005))
		skill_bonus = maxf(LT.DECAY_FLOOR_BONUS, snappedf(skill_bonus + float(d["skill"]), 0.005))
		speed_bonus = maxf(LT.DECAY_FLOOR_BONUS, snappedf(speed_bonus + float(d["speed"]), 0.005))
		_sync_to_selected_fighter()
	trained_this_quarter = {"strength": false, "conditioning": false, "weapon": false}
	# Job 82: passing time alone does not reduce fatigue; only bed rest does.
	_refresh_quarter_hours()


func take_sacramentum() -> void:
	sacramentum_taken = true
	save_to_disk()


func can_run_drill(drill_id: String) -> Dictionary:
	if not active or not _has_living_active_fighter():
		return {"ok": false, "reason_en": "No active fighter ready to train.", "reason_la": "Nullus gladiator paratus."}
	var unlock := LT.is_drill_unlocked(drill_id, ludus_tier, training_tools_tier, owned_by_real_ludus, false)
	if not bool(unlock["unlocked"]):
		return {"ok": false, "reason_en": str(unlock["reason_en"]), "reason_la": str(unlock["reason_la"])}
	var spec: Dictionary = LT.DRILL_SPECS[drill_id]
	var h_cost := int(spec["hours"])
	if quarter_hours_left < h_cost:
		return {
			"ok": false,
			"reason_en": "Not enough workout hours left this quarter (%dh left, %dh needed)." % [quarter_hours_left, h_cost],
			"reason_la": "Horarum parum reliquum (%dh / %dh)." % [quarter_hours_left, h_cost],
		}
	if fatigue >= LT.FATIGUE_HARD_LIMIT:
		return {
			"ok": false,
			"reason_en": "Too fatigued (%d%%) — rest in bed first." % int(round(fatigue)),
			"reason_la": "Nimis fessus (%d%%) — requiesce primum." % int(round(fatigue)),
		}
	return {"ok": true, "reason_en": "", "reason_la": ""}


## Job 61: Applies the outcome of an interactive training mini-game (score in 0.0..1.0).
func complete_training_drill(drill_id: String, score_0_to_1: float) -> Dictionary:
	var gate := can_run_drill(drill_id)
	if not bool(gate["ok"]):
		return {"ok": false, "message": str(gate["reason_en"]), "message_la": str(gate["reason_la"])}
	var stats_now := effective_stats_100()
	var ceils := {}
	for sk in ["strength", "speed", "endurance", "toughness", "skill", "bravery"]:
		ceils[sk] = stat_ceiling_100(sk)
	var fac_mult := LT.yard_training_mult(ludus_tier) * RomanUniverse.FACILITY_TOOLS_MULT[clampi(training_tools_tier, 0, 2)]
	var age_f := RomanUniverse.growth_age_factor(active_fighter_age())
	var res := LT.evaluate_drill_result(
		drill_id, score_0_to_1, active_fighter_potentials(), fac_mult, age_f, fatigue, stats_now, ceils
	)
	if not bool(res.get("ok", false)):
		return {"ok": false, "message": "Invalid training drill."}

	var cap := train_cap_for_role()
	var gains: Dictionary = res["gains"]
	var applied: Dictionary = {}
	for sk in gains.keys():
		var g := float(gains[sk])
		if g <= 0.0:
			applied[sk] = 0.0
			continue
		var max_b := _max_bonus_for_ceiling(sk, cap)
		match sk:
			"strength":
				var before := strength_bonus
				strength_bonus = minf(max_b, snappedf(strength_bonus + g, 0.005))
				applied[sk] = snappedf(strength_bonus - before, 0.005)
			"speed":
				var before := speed_bonus
				speed_bonus = minf(max_b, snappedf(speed_bonus + g, 0.005))
				applied[sk] = snappedf(speed_bonus - before, 0.005)
			"endurance":
				var before := endurance_bonus
				endurance_bonus = minf(max_b, snappedf(endurance_bonus + g, 0.005))
				applied[sk] = snappedf(endurance_bonus - before, 0.005)
			"toughness":
				var before := toughness_bonus
				toughness_bonus = minf(max_b, snappedf(toughness_bonus + g, 0.005))
				applied[sk] = snappedf(toughness_bonus - before, 0.005)
			"skill":
				var before := skill_bonus
				skill_bonus = minf(max_b, snappedf(skill_bonus + g, 0.005))
				applied[sk] = snappedf(skill_bonus - before, 0.005)
			"bravery":
				var before := bravery_bonus
				bravery_bonus = minf(max_b, snappedf(bravery_bonus + g, 0.005))
				applied[sk] = snappedf(bravery_bonus - before, 0.005)

	quarter_hours_left = maxi(0, quarter_hours_left - int(res["hours_cost"]))
	fatigue = minf(LT.FATIGUE_MAX, snappedf(fatigue + float(res["fatigue_cost"]), 0.5))
	var cat := str(res["category"])
	trained_this_quarter[cat] = true
	if drill_id == "palus":
		trained_this_quarter["strength"] = true
	if actions_left > 0:
		actions_left -= 1
	_sync_to_selected_fighter()

	var spec: Dictionary = LT.DRILL_SPECS[drill_id]
	var gain_parts: Array[String] = []
	for sk in applied.keys():
		if float(applied[sk]) > 0.0:
			gain_parts.append("%s +%d" % [sk.substr(0, 3).to_upper(), int(round(float(applied[sk]) * 100.0))])
	var gain_str := ", ".join(gain_parts) if not gain_parts.is_empty() else "ceiling reached"
	last_log = "%s — %s (%d%%): %s [-%dh, fatigue %d%%]." % [
		str(spec["name_en"]), str(res["grade_en"]), int(round(float(res["score"]) * 100.0)),
		gain_str, int(res["hours_cost"]), int(round(fatigue))]
	save_to_disk()
	res["applied_gains"] = applied
	res["message"] = last_log
	return res


func can_recover_in_bed() -> bool:
	return active and _has_living_active_fighter() and quarter_hours_left > 0


## Job 39 / 82: the only way to reduce fatigue is resting in bed
## (Cella cot, home bed, or Valetudinarium recovery cot).
func recover_in_ludus() -> Dictionary:
	if not active or not _has_living_active_fighter():
		return {"ok": false, "message": "No active fighter."}
	if quarter_hours_left <= 0:
		return {"ok": false, "message": "Not enough hours left this quarter (%dh left)." % quarter_hours_left}
	var rest_hours := mini(LT.RECOVERY_HOURS, quarter_hours_left)
	quarter_hours_left -= rest_hours
	var k_mult := LT.kitchen_recovery_mult(kitchen_tier)
	var f_drop := snappedf(LT.RECOVERY_BASE_FATIGUE_DROP * k_mult + float(infirmary_tier) * 5.0, 0.5)
	if role == Role.FREE_GLADIATOR:
		f_drop += float(LT.HOUSING_RECOVERY_BONUS.get(free_housing, 0.0))
	if rest_hours < LT.RECOVERY_HOURS:
		f_drop = snappedf(f_drop * float(rest_hours) / float(LT.RECOVERY_HOURS), 0.5)
	var hp_gain := snappedf((12.0 + float(infirmary_tier) * 8.0) * k_mult, 0.5)
	var before_hp := health
	var before_fat := fatigue
	fatigue = maxf(0.0, fatigue - f_drop)
	health = minf(START_HEALTH, health + hp_gain)
	_sync_to_selected_fighter()
	last_log = "Rested in bed: -%d%% fatigue, +%d HP [-%dh]." % [
		int(round(before_fat - fatigue)), int(round(health - before_hp)), rest_hours]
	save_to_disk()
	return {
		"ok": true,
		"message": last_log,
		"fatigue_dropped": before_fat - fatigue,
		"hp_healed": health - before_hp,
	}


## Job 39 & 61: Slave transfer / sale to a wealthier lanista in a bigger region.
## Sale proceeds go to the SELLING lanista, NOT the slave gladiator!
func transfer_slave_to_lanista(target_region_tier: int, buyer_name: String = "", buyer_school: String = "") -> Dictionary:
	if role != Role.SLAVE:
		return {"ok": false, "message": "Only slave gladiators are sold between lanistae."}
	var new_region := clampi(target_region_tier, 1, 2)
	var seller_name := lanista_name
	var seller_school := school_name
	var sale_price := (95 + wins * 25 + fame * 2) if new_region == 1 else (220 + wins * 40 + fame * 3)  ## ASSUMED
	var new_lanista := buyer_name if not buyer_name.is_empty() else RN.lanista("%d:buyer:%d:%d" % [name_seed, new_region, transfer_history.size()])
	var region_city := "Capua" if new_region == 1 else "Rome"
	var new_school := buyer_school if not buyer_school.is_empty() else ("Ludus %s — %s" % [new_lanista.split(" ")[0], region_city])

	lanista_name = new_lanista
	school_name = new_school
	slave_region_tier = new_region
	owned_by_real_ludus = true
	if new_region == 1:
		ludus_tier = maxi(ludus_tier, 2)
		training_tools_tier = maxi(training_tools_tier, 1)
		infirmary_tier = maxi(infirmary_tier, 1)
		kitchen_tier = maxi(kitchen_tier, 1)
		armoury_tier = maxi(armoury_tier, 1)
		current_arena_id = "capua"
	else:
		ludus_tier = 3
		training_tools_tier = 2
		infirmary_tier = maxi(infirmary_tier, 2)
		kitchen_tier = maxi(kitchen_tier, 2)
		armoury_tier = 2
		current_arena_id = "colosseum"

	# Peculium transfers cleanly to the new ludus; sale price goes to the selling lanista (NOT denarii!).
	var rec := {
		"date": current_date_label(),
		"seller_lanista": seller_name,
		"seller_school": seller_school,
		"buyer_lanista": new_lanista,
		"buyer_school": new_school,
		"sale_price_to_seller": sale_price,
		"slave_received": 0,
		"peculium_preserved": denarii,
		"region_tier": new_region,
		"region_city": region_city,
	}
	last_transfer_record = rec
	transfer_history.append(rec)
	_refresh_quarter_hours()
	var msg := "Sold by %s to %s (%s) for %dd (proceeds went to %s; your %dd peculium transferred). Real ludus sparring & valetudinarium unlocked!" % [
		seller_name, new_lanista, new_school, sale_price, seller_name, denarii]
	last_log = msg
	save_to_disk()
	return {"ok": true, "message": msg, "record": rec}


## Job 61: Evaluates earned gear upgrades, infirmary care improvements & cross-region trades for Slave fighters.
func evaluate_slave_progression() -> Dictionary:
	if role != Role.SLAVE:
		return {"upgraded": false, "transferred": false, "note": ""}
	var notes: Array[String] = []
	var upgraded := false
	var transferred := false

	# Cross-region transfers based on wins & fame (ASSUMED thresholds).
	if slave_region_tier == 0 and (wins >= 2 or fame >= 25):
		var tr1 := transfer_slave_to_lanista(1)
		if bool(tr1["ok"]):
			transferred = true
			notes.append(str(tr1["message"]))
	elif slave_region_tier == 1 and wins >= 4 and fame >= 55:
		var tr2 := transfer_slave_to_lanista(2)
		if bool(tr2["ok"]):
			transferred = true
			notes.append(str(tr2["message"]))

	# Earned armour/weapon upgrades & medical care via wins and crowd popularity (Job 61).
	if (wins >= 4 or fame >= 65) and gear_tier < GearTier.MASTERWORK:
		gear_tier = GearTier.MASTERWORK
		gear_condition = 100.0
		infirmary_tier = maxi(infirmary_tier, 2)
		upgraded = true
		notes.append("Your lanista rewarded your fame with ornate champion gear and full valetudinarium care.")
	elif (wins >= 2 or fame >= 25) and gear_tier < GearTier.STANDARD:
		gear_tier = GearTier.STANDARD
		gear_condition = 100.0
		if owned_by_real_ludus:
			infirmary_tier = maxi(infirmary_tier, 1)
		upgraded = true
		notes.append("Your lanista upgraded you from worn issue to reinforced, well-fitted armour & weapons.")

	last_slave_upgrade_note = " ".join(notes)
	return {"upgraded": upgraded, "transferred": transferred, "note": last_slave_upgrade_note}


## Job 67: Generates quarterly Free Auctorati volunteer recruiting offers for a Lanista.
func generate_lanista_auctorati_offers() -> void:
	lanista_auctorati_offers.clear()
	if not manages_roster():
		return
	var used: Array = []
	for rf in roster:
		used.append(str(rf.get("name", "")))
	for i in 3:
		var k := _pick_recruit_kind(-1 if i == 0 else int(lanista_auctorati_offers[i - 1]["kind"]))
		var nm := _pick_unused_name(used)
		used.append(nm)
		var age := _rng.randi_range(21, 29)
		var h_cm := SF.roll_height_cm(_rng)
		var w_kg := SF.roll_weight_kg(_rng, h_cm)
		var scaeva := SF.roll_is_left_handed(_rng)
		var pots := SF.roll_potentials(_rng, h_cm, w_kg)
		var bonus := 22 + i * 10           ## ASSUMED signing bonus (denarii)
		var wage := 8 + i * 3              ## ASSUMED quarterly wage (denarii)
		lanista_auctorati_offers.append({
			"name": nm,
			"kind": k,
			"age": age,
			"height_cm": h_cm,
			"weight_kg": w_kg,
			"is_left_handed": scaeva,
			"potentials": pots,
			"talent": float(pots["overall"]),
			"signing_bonus": bonus,
			"quarterly_wage": wage,
			"purse_share": FREE_BONUS_SHARE,
			"status": "free",
		})


func can_sign_auctoratus_recruit(offer_index: int) -> Dictionary:
	if not active or not manages_roster():
		return {"ok": false, "reason": "Only a Lanista or patron can sign auctorati."}
	if living_roster_count() >= barracks_roster_capacity():
		return {"ok": false, "reason": "Barracks full (%d/%d). Upgrade Barracks (Cellae) first." % [living_roster_count(), barracks_roster_capacity()]}
	if offer_index < 0 or offer_index >= lanista_auctorati_offers.size():
		return {"ok": false, "reason": "Invalid auctoratus offer."}
	var o: Dictionary = lanista_auctorati_offers[offer_index]
	var cost := int(o["signing_bonus"])
	if denarii < cost:
		return {"ok": false, "reason": "Need %dd signing bonus (have %dd)." % [cost, denarii]}
	return {"ok": true, "reason": "", "cost": cost}


func sign_auctoratus_recruit(offer_index: int) -> Dictionary:
	var check := can_sign_auctoratus_recruit(offer_index)
	if not bool(check["ok"]):
		return {"ok": false, "message": str(check["reason"])}
	var o: Dictionary = lanista_auctorati_offers[offer_index]
	var cost := int(o["signing_bonus"])
	denarii -= cost
	var f := _make_roster_fighter(
		str(o["name"]), int(o["kind"]), GearTier.STANDARD, 0.0, 0.0, 0.0
	)
	f["age"] = int(o["age"])
	f["height_cm"] = int(o["height_cm"])
	f["weight_kg"] = float(o["weight_kg"])
	f["is_left_handed"] = bool(o["is_left_handed"])
	f["potentials"] = (o["potentials"] as Dictionary).duplicate(true)
	f["talent"] = float(o["talent"])
	f["contract_status"] = "auctoratus"
	f["quarterly_wage"] = int(o["quarterly_wage"])
	roster.append(f)
	lanista_auctorati_offers.remove_at(offer_index)
	if selected_fighter_index < 0 or selected_fighter_index >= roster.size() or not bool(roster[selected_fighter_index].get("alive", false)):
		selected_fighter_index = roster.size() - 1
		_sync_from_selected_fighter()
		schedule_next_bout()
	record_ledger("recruit", -cost, "Signed free auctoratus %s (%s)" % [str(f["name"]), Fighter.class_name_of(int(f["kind"]))])
	last_log = "Signed free auctoratus %s (%s) for %dd signing bonus (+%dd/quarter wage)." % [
		str(f["name"]), Fighter.class_name_of(int(f["kind"])), cost, int(o["quarterly_wage"])]
	save_to_disk()
	return {"ok": true, "message": last_log, "fighter": f}

func world_amphitheatres() -> Dictionary:
	ensure_world_state()
	var a = world_state.get("amphitheatres", {})
	return a if a is Dictionary else {}


func world_amphitheatre(arena_id: String) -> Dictionary:
	var all := world_amphitheatres()
	if all.has(arena_id):
		return all[arena_id]
	return {}


func last_quarter_economy() -> Dictionary:
	ensure_world_state()
	var e = world_state.get("last_quarter_economy", {})
	return e if e is Dictionary else {}

class_name LudusTraining
extends RefCounted
## Sprint 9 (Jobs 39, 61, 41, 67): Ludus workout hour budget, realistic stat decay,
## 5 tiered Lanista facilities, interactive training mini-game scoring,
## Slave origin storyline & Sacramentum oath, and Free-to-Lanista premises constants.
## Every unverified gameplay constant is marked ASSUMED.

const SF = preload("res://scripts/style_fit.gd")

# ---------------------------------------------------------------------------
# Job 39: Quarterly Workout Hours, Fatigue & Detraining Constants
# ---------------------------------------------------------------------------

const QUARTER_BASE_HOURS := 140            ## ASSUMED: realistic quarterly pool of structured yard & recovery hours (~11h/week).
const QUARTER_MIN_HOURS := 48              ## ASSUMED: minimum hours even when heavily injured.
const FATIGUE_MAX := 100.0                 ## ASSUMED: 0-100 fatigue gauge.
const FATIGUE_SOFT_PENALTY := 65.0         ## ASSUMED: above 65 fatigue, drill efficiency tapers.
const FATIGUE_HARD_LIMIT := 92.0           ## ASSUMED: above 92 fatigue, fighter must recover before heavy drills.

## ASSUMED: hour & fatigue costs per training / recovery activity.
const DRILL_SPECS := {
	"palus": {
		"id": "palus",
		"hours": 24,
		"fatigue": 18.0,
		"category": "weapon",
		"stats": ["skill", "strength", "speed"],
		"weights": [0.032, 0.018, 0.012],
		"name_en": "Palus Post Strike Drill",
		"name_la": "Exercitatio ad Palum",
		"desc_en": "Double-weight wooden rudis & wicker cratis against the wooden post.",
		"desc_la": "Rudis duplex et cratis ad palum.",
	},
	"conditioning": {
		"id": "conditioning",
		"hours": 28,
		"fatigue": 24.0,
		"category": "conditioning",
		"stats": ["endurance", "toughness"],
		"weights": [0.032, 0.024],
		"name_en": "Conditioning & Heavy Load Drill",
		"name_la": "Halteres et Labor Gravis",
		"desc_en": "Halteres weights, sand sprints & hordearii stamina pacing.",
		"desc_la": "Halteres, cursus arenae et victus hordearii.",
	},
	"sparring": {
		"id": "sparring",
		"hours": 32,
		"fatigue": 26.0,
		"category": "weapon",
		"stats": ["skill", "bravery", "speed"],
		"weights": [0.038, 0.024, 0.022],
		"name_en": "Doctor-Led Tactical Sparring",
		"name_la": "Pugna Simulacra cum Doctore",
		"desc_en": "Live wooden-weapon exchanges with fellow ludus fighters under a doctor.",
		"desc_la": "Pugna rudibus cum commilitonibus sub doctore.",
	},
}

const SINGLE_STAT_TRAIN_HOURS := 20        ## ASSUMED: hours for a focused single-stat drill.
## ASSUMED: focused stat training uses the same school facilities as the related drill.
const STAT_TRAINING_FACILITY := {
	"palus_train": "palus",
	"train_skill": "palus",
	"train_strength": "conditioning",
	"train_speed": "conditioning",
	"train_endurance": "conditioning",
	"train_toughness": "conditioning",
}
const SINGLE_STAT_TRAIN_FATIGUE := 14.0    ## ASSUMED: fatigue added by a focused single-stat drill.
const RECOVERY_HOURS := 16                 ## ASSUMED: hours spent on infirmary / rest session.
const RECOVERY_BASE_FATIGUE_DROP := 32.0   ## ASSUMED: fatigue removed by a recovery session.

## ASSUMED: realistic detraining / stat decay rates per neglected quarter.
const DECAY_GRACE_QUARTERS := 1            ## ASSUMED: 1 missed quarter starts gentle decay on the 2nd consecutive neglect.
const DECAY_BASE_STEP := 0.009             ## ASSUMED: -0.9% bonus per neglected quarter (~0.9 stat points).
const DECAY_OLDER_EXTRA := 0.004           ## ASSUMED: extra decay step for fighters age >= 30.
const DECAY_FLOOR_BONUS := -0.22           ## ASSUMED: natural floor so detraining never breaks a fighter's frame.

# ---------------------------------------------------------------------------
# Job 39 & 67: Five Tiered Lanista Facilities
# ---------------------------------------------------------------------------

const YARD_NAMES_EN: Array[String] = [
	"Provincial Dirt Yard",
	"Palus Posts & Weights",
	"Full Ludus Courtyard & Sparring Ring",
	"Imperial-Grade Complex",
]
const YARD_NAMES_LA: Array[String] = [
	"Area Rudis",
	"Pali et Halteres",
	"Ludus et Doctores",
	"Ludus Magnus",
]
const YARD_COSTS: Array[int] = [0, 80, 180, 380]          ## ASSUMED upgrade costs (denarii).
const YARD_MULT: Array[float] = [0.92, 1.05, 1.22, 1.40]  ## ASSUMED training gain multiplier.

const INFIRMARY_NAMES_EN: Array[String] = [
	"Outside Barber / Medicus",
	"Basic Sickroom",
	"Valetudinarium & Resident Medicus",
	"Elite Physician (Galen-Grade)",
]
const INFIRMARY_NAMES_LA: Array[String] = [
	"Medicus Externus",
	"Cubiculum Aegrorum",
	"Valetudinarium",
	"Valetudinarium Galeni",
]
const INFIRMARY_COSTS: Array[int] = [0, 75, 160, 310]     ## ASSUMED upgrade costs (denarii).
const INFIRMARY_HEAL_HP: Array[float] = [50.0, 62.0, 76.0, 92.0]  ## ASSUMED HP healed per treatment.
const INFIRMARY_HEAL_COST: Array[int] = [8, 5, 3, 1]      ## ASSUMED cost per treatment.

const KITCHEN_NAMES_EN: Array[String] = [
	"Thin Porridge & Water",
	"Hordearii Barley & Beans",
	"Barley, Beans & Ash-Water Tonic",
	"Champion Protein & Physician Diet",
]
const KITCHEN_NAMES_LA: Array[String] = [
	"Puls Tenuis",
	"Hordeum et Fabae",
	"Cinis et Hordeum",
	"Victus Campioni",
]
const KITCHEN_COSTS: Array[int] = [0, 55, 125, 240]       ## ASSUMED upgrade costs (denarii).
const KITCHEN_BONUS_HOURS: Array[int] = [0, 6, 12, 20]    ## ASSUMED extra workout hours/quarter.
const KITCHEN_RECOVERY_MULT: Array[float] = [0.92, 1.00, 1.14, 1.28]  ## ASSUMED fatigue & HP recovery multiplier.
const KITCHEN_DECAY_REDUCTION: Array[float] = [1.0, 0.90, 0.78, 0.65] ## ASSUMED multiplier on stat decay.

const BARRACKS_NAMES_EN: Array[String] = [
	"Locked Guarded Cells (3 Cap)",
	"Expanded Stone Cellae (5 Cap)",
	"Veteran Courtyard Wing (8 Cap)",
	"Grand Ludus Barracks (12 Cap)",
]
const BARRACKS_NAMES_LA: Array[String] = [
	"Cellae Clausae (III)",
	"Cellae Lapideae (V)",
	"Ala Veteranorum (VIII)",
	"Castra Ludi (XII)",
]
const BARRACKS_COSTS: Array[int] = [0, 70, 150, 290]      ## ASSUMED upgrade costs (denarii).
const BARRACKS_CAPACITY: Array[int] = [3, 5, 8, 12]       ## ASSUMED fighter roster capacity.

const ARMOURY_NAMES_EN: Array[String] = [
	"Worn School-Issue Rack",
	"Reinforced & Fitted Smithy",
	"Ornate Champion Armoury",
]
const ARMOURY_NAMES_LA: Array[String] = [
	"Armamentarium Vetus",
	"Fabrica Armorum",
	"Armamentarium Aureum",
]
const ARMOURY_COSTS: Array[int] = [0, 80, 180]            ## ASSUMED upgrade costs (denarii).

# ---------------------------------------------------------------------------
# Job 41: Slave Origins & Sacramentum Gladiatorium (Fik Meijer)
# ---------------------------------------------------------------------------

const ORIGIN_IDS: Array[String] = ["pow", "criminal", "market"]

const ORIGINS := {
	"pow": {
		"id": "pow",
		"title_en": "Prisoner of War",
		"title_la": "Captivus Belli",
		"summary_en": "Captured on the imperial frontier and marched in chains to a provincial yard. Hardened in battle (+STR, +BRV).",
		"summary_la": "In finibus imperii captus et in catenis ad aream ductus. Bello duratus (+STR, +BRV).",
		"intro_en": "Your banner fell on the frontier. Bound in iron, you were sold off the wagon to a provincial lanista who cares only whether your arms can swing a wooden rudis.",
		"intro_la": "Signum tuum in finibus cecidit. Ferro vinctus lanistae provinciali venditus es, qui solum quaerit num bracchia tua rudem ferre possint.",
		"str_delta": 0.025,   ## ASSUMED
		"tgh_delta": 0.010,   ## ASSUMED
		"skl_delta": 0.000,
		"brv_delta": 0.020,   ## ASSUMED
		"denarii_bonus": 0,
	},
	"criminal": {
		"id": "criminal",
		"title_en": "Condemned Criminal (Damnatus ad Ludum)",
		"title_la": "Damnatus ad Ludum",
		"summary_en": "Sentenced by a Roman magistrate to the gladiator school under strict guard. Unyielding grit (+TGH, +BRV).",
		"summary_la": "A magistratu Romano ad ludum damnatus sub custodia arta. Animus indomitus (+Duritia, +BRV).",
		"intro_en": "The magistrate's tablet spared you the cross and condemned you ad ludum. Locked in a narrow cella at night, you survive only if you outlast the sand.",
		"intro_la": "Tabula magistratus crucem avertit et te ad ludum damnavit. Nocte in cella arta clausus, solum si arenam superaveris vives.",
		"str_delta": 0.005,   ## ASSUMED
		"tgh_delta": 0.030,   ## ASSUMED
		"skl_delta": 0.000,
		"brv_delta": 0.025,   ## ASSUMED
		"denarii_bonus": 0,
	},
	"market": {
		"id": "market",
		"title_en": "Sold at the Slave Market",
		"title_la": "Venalicius in Foro",
		"summary_en": "Sold from debt or a broken household on the wooden platform. Sharp eyes and a small hidden peculium (+SKL, +8d).",
		"summary_la": "Ob aes alienum in catasta venditus. Oculi acres et parvum peculium (+SKL, +8d).",
		"intro_en": "Chalk on your heels, a wooden placard around your neck. A provincial lanista checked your stance, counted out silver, and marched you through the yard gate.",
		"intro_la": "Creta in pedibus, titulus circa collum. Lanista provincialis statum tuum inspexit, argentum numeravit, et te per portam areae duxit.",
		"str_delta": 0.000,
		"tgh_delta": 0.000,
		"skl_delta": 0.020,   ## ASSUMED
		"brv_delta": 0.005,   ## ASSUMED
		"denarii_bonus": 8,   ## ASSUMED
	},
}

const SACRAMENTUM_LATIN := "Uri, vinciri, verberari, ferroque necari."
const SACRAMENTUM_ENGLISH := "To be burned, bound, beaten, and killed by the sword."

# ---------------------------------------------------------------------------
# Job 67: Free-to-Lanista Premises & Hired Doctor Constants
# ---------------------------------------------------------------------------

const DOCTOR_QUARTER_WAGE := 28            ## ASSUMED: quarterly wage earned by a freed rudiarius working as a hired doctor.
const PREMISES_RENT_DEPOSIT := 45          ## ASSUMED: upfront deposit to rent a modest yard/house.
const PREMISES_RENT_QUARTERLY := 18        ## ASSUMED: quarterly rent for rented premises.
const PREMISES_BUY_COST := 140             ## ASSUMED: outright purchase price of a house/compound.
const PREMISES_RENT_MAX_YARD_TIER := 2     ## ASSUMED: rented yard can expand up to tier 2; owned compound reaches tier 3.

# ---------------------------------------------------------------------------
# Pure Helper Functions
# ---------------------------------------------------------------------------

static func origin_data(origin_id: String) -> Dictionary:
	if ORIGINS.has(origin_id):
		return ORIGINS[origin_id]
	return ORIGINS["market"]


static func origin_title(origin_id: String, latin: bool = false) -> String:
	var d := origin_data(origin_id)
	return str(d["title_la"] if latin else d["title_en"])


static func sacramentum_text(latin: bool = false) -> String:
	if latin:
		return "Sacramentum Gladiatorium: \"%s\"" % SACRAMENTUM_LATIN
	return "Gladiator's Oath (Sacramentum): \"%s\" (%s)" % [SACRAMENTUM_ENGLISH, SACRAMENTUM_LATIN]


static func effective_quarter_hours(health: float, kitchen_tier: int, barracks_tier: int) -> int:
	## ASSUMED: injured fighters lose training hours; better kitchen & barracks add recovery/schedule margin.
	var hp_ratio := clampf(health / 100.0, 0.35, 1.0)
	var kt := clampi(kitchen_tier, 0, KITCHEN_BONUS_HOURS.size() - 1)
	var bt := clampi(barracks_tier, 0, BARRACKS_CAPACITY.size() - 1)
	var raw := int(round(float(QUARTER_BASE_HOURS) * (0.45 + 0.55 * hp_ratio))) + KITCHEN_BONUS_HOURS[kt] + bt * 4
	return maxi(QUARTER_MIN_HOURS, raw)


static func barracks_capacity_for_tier(barracks_tier: int) -> int:
	return BARRACKS_CAPACITY[clampi(barracks_tier, 0, BARRACKS_CAPACITY.size() - 1)]


static func kitchen_recovery_mult(kitchen_tier: int) -> float:
	return KITCHEN_RECOVERY_MULT[clampi(kitchen_tier, 0, KITCHEN_RECOVERY_MULT.size() - 1)]


static func kitchen_decay_mult(kitchen_tier: int) -> float:
	return KITCHEN_DECAY_REDUCTION[clampi(kitchen_tier, 0, KITCHEN_DECAY_REDUCTION.size() - 1)]


static func yard_training_mult(yard_tier: int) -> float:
	return YARD_MULT[clampi(yard_tier, 0, YARD_MULT.size() - 1)]


static func infirmary_heal_for_tier(infirmary_tier: int) -> float:
	return INFIRMARY_HEAL_HP[clampi(infirmary_tier, 0, INFIRMARY_HEAL_HP.size() - 1)]


static func infirmary_cost_for_tier(infirmary_tier: int) -> int:
	return INFIRMARY_HEAL_COST[clampi(infirmary_tier, 0, INFIRMARY_HEAL_COST.size() - 1)]


static func facility_tier_label(facility_id: String, tier: int, latin: bool = false) -> String:
	match facility_id:
		"ludus", "yard":
			var arr := YARD_NAMES_LA if latin else YARD_NAMES_EN
			return arr[clampi(tier, 0, arr.size() - 1)]
		"infirmary":
			var arr := INFIRMARY_NAMES_LA if latin else INFIRMARY_NAMES_EN
			return arr[clampi(tier, 0, arr.size() - 1)]
		"kitchen":
			var arr := KITCHEN_NAMES_LA if latin else KITCHEN_NAMES_EN
			return arr[clampi(tier, 0, arr.size() - 1)]
		"barracks":
			var arr := BARRACKS_NAMES_LA if latin else BARRACKS_NAMES_EN
			return arr[clampi(tier, 0, arr.size() - 1)]
		"armoury":
			var arr := ARMOURY_NAMES_LA if latin else ARMOURY_NAMES_EN
			return arr[clampi(tier, 0, arr.size() - 1)]
		_:
			return ""


## Job 61 & 67: Facility-gated drill unlock check.
## Small provincial yards (tier 0) only allow Palus Post drills; Conditioning needs tier >= 1 yard/tools;
## Doctor-Led Tactical Sparring requires a real ludus (yard_tier >= 2 AND owned_by_real_ludus for slaves).
static func is_drill_unlocked(
	drill_id: String,
	yard_tier: int,
	tools_tier: int,
	owned_by_real_ludus: bool,
	is_slave: bool
) -> Dictionary:
	match drill_id:
		"palus":
			return {"unlocked": true, "reason_en": "", "reason_la": ""}
		"conditioning":
			if yard_tier >= 1 or tools_tier >= 1 or (not is_slave and owned_by_real_ludus):
				return {"unlocked": true, "reason_en": "", "reason_la": ""}
			return {
				"unlocked": false,
				"reason_en": "Requires Palus Posts & Weights (Yard Tier 1) or Conditioning Tools.",
				"reason_la": "Requirit Palos et Halteres (Gradus I).",
			}
		"sparring":
			if is_slave and not owned_by_real_ludus:
				return {
					"unlocked": false,
					"reason_en": "Locked in a small provincial yard — unlocks once bought by a lanista with a real ludus.",
					"reason_la": "Clausum in area provinciali — patet cum lanista cum vero ludo te emerit.",
				}
			if yard_tier >= 2 or (not is_slave and owned_by_real_ludus):
				return {"unlocked": true, "reason_en": "", "reason_la": ""}
			return {
				"unlocked": false,
				"reason_en": "Requires a Full Ludus Courtyard & Sparring Ring (Yard Tier 2).",
				"reason_la": "Requirit Ludum et Doctores (Gradus II).",
			}
		_:
			return {"unlocked": false, "reason_en": "Unknown drill.", "reason_la": "Exercitatio ignota."}


## Job 61: Interactive training mini-game scoring & stat gain calculation.
## score_0_to_1 in [0.0, 1.0] maps to Poor / Solid / Masterwork execution,
## bounded by Sprint 8 personal per-stat ceilings and fatigue.
static func evaluate_drill_result(
	drill_id: String,
	score_0_to_1: float,
	potentials: Dictionary,
	facility_mult: float,
	age_factor: float,
	fatigue: float,
	current_stats_100: Dictionary,
	ceilings_100: Dictionary
) -> Dictionary:
	if not DRILL_SPECS.has(drill_id):
		return {"ok": false, "grade": "poor", "gains": {}}
	var spec: Dictionary = DRILL_SPECS[drill_id]
	var sc := clampf(score_0_to_1, 0.0, 1.0)
	var grade := "poor"
	var grade_en := "Poor"
	var grade_la := "Debilis"
	var grade_mult := 0.55  ## ASSUMED
	if sc >= 0.80:
		grade = "masterwork"
		grade_en = "Masterwork"
		grade_la = "Egregia"
		grade_mult = 1.45   ## ASSUMED
	elif sc >= 0.45:
		grade = "solid"
		grade_en = "Solid"
		grade_la = "Firma"
		grade_mult = 1.00   ## ASSUMED

	var fatigue_mult := 1.0
	if fatigue > FATIGUE_SOFT_PENALTY:
		var over := clampf((fatigue - FATIGUE_SOFT_PENALTY) / (FATIGUE_MAX - FATIGUE_SOFT_PENALTY), 0.0, 1.0)
		fatigue_mult = lerpf(1.0, 0.55, over)  ## ASSUMED fatigue dampening.

	var stats_arr: Array = spec["stats"]
	var weights_arr: Array = spec["weights"]
	var gains: Dictionary = {}
	for i in stats_arr.size():
		var st := str(stats_arr[i])
		var base_w := float(weights_arr[i])
		var cur_100 := float(current_stats_100.get(st, 100.0))
		var ceil_100 := float(ceilings_100.get(st, 130.0))
		if cur_100 >= ceil_100 - 0.1:
			gains[st] = 0.0
			continue
		var taper := SF.stat_training_taper(cur_100, ceil_100, age_factor)
		var pot := float(potentials.get(st, potentials.get("overall", 1.0)))
		var raw := base_w * grade_mult * pot * facility_mult * taper * fatigue_mult
		var max_room := maxf(0.0, (ceil_100 - cur_100) / 100.0)
		gains[st] = snappedf(minf(max_room, clampf(raw, 0.005, base_w * 2.2)), 0.005)

	return {
		"ok": true,
		"drill_id": drill_id,
		"score": sc,
		"grade": grade,
		"grade_en": grade_en,
		"grade_la": grade_la,
		"grade_mult": grade_mult,
		"fatigue_mult": fatigue_mult,
		"hours_cost": int(spec["hours"]),
		"fatigue_cost": float(spec["fatigue"]),
		"category": str(spec["category"]),
		"gains": gains,
	}


## Job 39: Computes realistic quarterly detraining / stat decay when categories are neglected.
static func compute_quarter_decay(
	neglect_counts: Dictionary,
	trained_this_quarter: Dictionary,
	fighter_age: int,
	kitchen_tier: int
) -> Dictionary:
	var new_neglect: Dictionary = {
		"strength": int(neglect_counts.get("strength", 0)),
		"conditioning": int(neglect_counts.get("conditioning", 0)),
		"weapon": int(neglect_counts.get("weapon", 0)),
	}
	var deltas: Dictionary = {
		"strength": 0.0,
		"endurance": 0.0,
		"toughness": 0.0,
		"skill": 0.0,
		"speed": 0.0,
	}
	var age_extra := DECAY_OLDER_EXTRA if fighter_age >= 30 else 0.0
	var k_mult := kitchen_decay_mult(kitchen_tier)
	var decayed_cats: Array[String] = []

	for cat in ["strength", "conditioning", "weapon"]:
		if bool(trained_this_quarter.get(cat, false)):
			new_neglect[cat] = 0
		else:
			new_neglect[cat] = int(new_neglect[cat]) + 1
			if int(new_neglect[cat]) > DECAY_GRACE_QUARTERS:
				var streak := mini(int(new_neglect[cat]) - DECAY_GRACE_QUARTERS, 3)
				var step := snappedf((DECAY_BASE_STEP + age_extra) * (1.0 + 0.25 * float(streak - 1)) * k_mult, 0.005)
				step = maxf(0.005, step)
				decayed_cats.append(cat)
				match cat:
					"strength":
						deltas["strength"] = -step
					"conditioning":
						deltas["endurance"] = -step
						deltas["toughness"] = -snappedf(step * 0.75, 0.005)
					"weapon":
						deltas["skill"] = -step
						deltas["speed"] = -snappedf(step * 0.75, 0.005)

	var note_en := ""
	var note_la := ""
	if not decayed_cats.is_empty():
		note_en = "Detraining from neglected drills (%s): slight form loss." % ", ".join(decayed_cats)
		note_la = "Desuetudo exercitationis (%s): levis iactura virium." % ", ".join(decayed_cats)
	return {
		"neglect": new_neglect,
		"deltas": deltas,
		"decayed_categories": decayed_cats,
		"note_en": note_en,
		"note_la": note_la,
	}

# ---------------------------------------------------------------------------
# Sprint 10 (Job 51): Free Gladiator Residence (Barracks Bunk / Insula / Domus)
# ---------------------------------------------------------------------------

const FREE_HOUSING_TYPES: Array[String] = ["bunk", "insula", "domus"]
const INSULA_RENT_QUARTERLY := 12           ## ASSUMED: quarterly rent (denarii) for a rented Roman insula apartment room.
const DOMUS_BUY_COST := 95                  ## ASSUMED: one-time purchase cost (denarii) for a modest private domus house (0 rent).
const HOUSING_RECOVERY_BONUS := {           ## ASSUMED: extra quarterly fatigue drop & HP comfort recovery by residence.
	"bunk": 0.0,
	"insula": 10.0,
	"domus": 20.0,
}
const HOUSING_HP_BONUS := {                 ## ASSUMED: extra quarterly HP recovery at home.
	"bunk": 0.0,
	"insula": 4.0,
	"domus": 8.0,
}
const HOUSING_NAMES_EN := {
	"bunk": "Ludus Barracks Bunk",
	"insula": "Rented Insula Room",
	"domus": "Owned Domus House",
}
const HOUSING_NAMES_LA := {
	"bunk": "Cubiculum Ludi",
	"insula": "Cenaculum in Insula",
	"domus": "Domus Propria",
}

class_name StyleFit
extends RefCounted
## Jobs 54, 58 & 59: Roman-era fighter height/weight distributions and
## shared style-fit matrix scoring which historical armatura best suits
## a gladiator's physique and five core stats.
##
## Historical grounding:
## - Ephesus gladiator cemetery osteological study (Kanz & Grossschmidt 2006/2009):
##   adult male gladiator mean stature ~168 cm (range ~156-182 cm).
## - Fik Meijer, "The Gladiators" Ch. 2 & Galen: barley-and-bean (hordearii)
##   diet produced sturdy, stocky builds with a protective subcutaneous layer.
## - Exact standard deviations, weight means, and class-fit weights below are ASSUMED.

const HEIGHT_MEAN_CM := 168.0      ## Ephesus bone study mean adult male stature (cm).
const HEIGHT_SD_CM := 6.0          ## ASSUMED height standard deviation (cm).
const HEIGHT_MIN_CM := 154         ## ASSUMED minimum adult gladiator height (cm).
const HEIGHT_MAX_CM := 188         ## ASSUMED maximum adult gladiator height (cm).

const WEIGHT_MEAN_KG := 77.0       ## ASSUMED stocky hordearii mean body mass (kg).
const WEIGHT_BMI_TARGET := 27.3    ## ASSUMED mean BMI for sturdy gladiator frame.
const WEIGHT_SD_KG := 7.0          ## ASSUMED individual weight SD around height-expected mass (kg).
const WEIGHT_MIN_KG := 58.0        ## ASSUMED minimum adult gladiator mass (kg).
const WEIGHT_MAX_KG := 108.0       ## ASSUMED maximum adult gladiator mass (kg).
const SCAEVA_CHANCE := 0.10        ## ASSUMED ~10% of fighters are left-handed (scaeva; Meijer Ch. 2).

## Playable class ideal profiles on the 100-mean stat scale + cm/kg physique.
## Qualitative roles follow Fik Meijer Ch. 2 and /workspace/rudis-research/gladiator-types.md;
## numeric targets and weights are ASSUMED.
const CLASS_PROFILES := {
	Fighter.GladiatorClass.MURMILLO: {
		"height_cm": 175.0, "weight_kg": 86.0,
		"strength": 112.0, "speed": 94.0, "endurance": 108.0, "toughness": 112.0, "skill": 100.0, "bravery": 104.0,
		"weights": {"height_cm": 1.3, "weight_kg": 1.4, "strength": 1.8, "speed": 0.6, "endurance": 1.3, "toughness": 1.5, "skill": 0.8, "bravery": 0.8},
		"key_traits": ["strength", "toughness", "weight_kg"],
	},
	Fighter.GladiatorClass.SECUTOR: {
		"height_cm": 173.0, "weight_kg": 83.0,
		"strength": 109.0, "speed": 104.0, "endurance": 107.0, "toughness": 108.0, "skill": 98.0, "bravery": 106.0,
		"weights": {"height_cm": 1.1, "weight_kg": 1.2, "strength": 1.5, "speed": 1.2, "endurance": 1.4, "toughness": 1.3, "skill": 0.7, "bravery": 1.1},
		"key_traits": ["strength", "endurance", "toughness"],
	},
	Fighter.GladiatorClass.RETIARIUS: {
		"height_cm": 174.0, "weight_kg": 69.0,
		"strength": 93.0, "speed": 114.0, "endurance": 105.0, "toughness": 94.0, "skill": 109.0, "bravery": 100.0,
		"weights": {"height_cm": 1.3, "weight_kg": 1.4, "strength": 0.6, "speed": 1.9, "endurance": 1.1, "toughness": 0.6, "skill": 1.4, "bravery": 0.7},
		"key_traits": ["speed", "skill", "height_cm"],
	},
	Fighter.GladiatorClass.THRAEX: {
		"height_cm": 162.0, "weight_kg": 70.0,
		"strength": 100.0, "speed": 111.0, "endurance": 100.0, "toughness": 97.0, "skill": 111.0, "bravery": 102.0,
		"weights": {"height_cm": 1.3, "weight_kg": 1.2, "strength": 0.8, "speed": 1.6, "endurance": 0.8, "toughness": 0.7, "skill": 1.7, "bravery": 0.8},
		"key_traits": ["skill", "speed", "height_cm"],
	},
	Fighter.GladiatorClass.HOPLOMACHUS: {
		"height_cm": 169.0, "weight_kg": 80.0,
		"strength": 106.0, "speed": 95.0, "endurance": 106.0, "toughness": 108.0, "skill": 108.0, "bravery": 102.0,
		"weights": {"height_cm": 0.9, "weight_kg": 1.0, "strength": 1.3, "speed": 0.7, "endurance": 1.3, "toughness": 1.3, "skill": 1.6, "bravery": 0.9},
		"key_traits": ["skill", "toughness", "endurance"],
	},
	Fighter.GladiatorClass.PROVOCATOR: {
		"height_cm": 168.0, "weight_kg": 77.0,
		"strength": 101.0, "speed": 101.0, "endurance": 102.0, "toughness": 104.0, "skill": 104.0, "bravery": 107.0,
		"weights": {"height_cm": 0.9, "weight_kg": 0.9, "strength": 1.1, "speed": 1.1, "endurance": 1.1, "toughness": 1.1, "skill": 1.2, "bravery": 1.5},
		"key_traits": ["bravery", "skill", "toughness"],
	},
}

## Extended non-playable historical armatura profiles for reference & future classes (ASSUMED).
const EXTENDED_HISTORICAL_PROFILES := {
	"dimachaerus": {"height_cm": 164.0, "weight_kg": 71.0, "strength": 98.0, "speed": 112.0, "endurance": 104.0, "skill": 114.0, "bravery": 105.0},
	"eques": {"height_cm": 168.0, "weight_kg": 74.0, "strength": 102.0, "speed": 108.0, "endurance": 105.0, "skill": 108.0, "bravery": 104.0},
	"essedarius": {"height_cm": 170.0, "weight_kg": 78.0, "strength": 105.0, "speed": 106.0, "endurance": 106.0, "skill": 105.0, "bravery": 106.0},
}


static func _normal_draw(rng: RandomNumberGenerator, mean: float, sd: float) -> float:
	var u1 := maxf(0.0001, rng.randf())
	var u2 := rng.randf()
	var z := sqrt(-2.0 * log(u1)) * cos(TAU * u2)
	return mean + z * sd


## Rolls realistic Roman-era gladiator height in cm (Ephesus mean ~168 cm).
static func roll_height_cm(rng: RandomNumberGenerator) -> int:
	return clampi(int(round(_normal_draw(rng, HEIGHT_MEAN_CM, HEIGHT_SD_CM))), HEIGHT_MIN_CM, HEIGHT_MAX_CM)


## Rolls realistic gladiator body weight in kg correlated with height_cm (hordearii build).
## Job 65: Rolls whether a fighter is left-handed (scaeva, ~10%, ASSUMED).
static func roll_is_left_handed(rng: RandomNumberGenerator) -> bool:
	return rng.randf() < SCAEVA_CHANCE


static func roll_weight_kg(rng: RandomNumberGenerator, height_cm: int) -> float:
	var h_m := float(clampi(height_cm, HEIGHT_MIN_CM, HEIGHT_MAX_CM)) / 100.0
	var expected_kg := WEIGHT_BMI_TARGET * h_m * h_m
	return snappedf(clampf(_normal_draw(rng, expected_kg, WEIGHT_SD_KG), WEIGHT_MIN_KG, WEIGHT_MAX_KG), 0.1)


## Deterministic fallback height/weight for legacy saves lacking physique fields.
static func backfill_physique(seed_key: String, kind: int = -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(abs(seed_key.hash())) + 8059
	var h := roll_height_cm(rng)
	var w := roll_weight_kg(rng, h)
	# Gentle bias toward existing class when backfilling an already-assigned fighter.
	if CLASS_PROFILES.has(kind):
		var prof: Dictionary = CLASS_PROFILES[kind]
		h = clampi(int(round(lerpf(float(h), float(prof["height_cm"]), 0.35))), HEIGHT_MIN_CM, HEIGHT_MAX_CM)
		w = snappedf(clampf(lerpf(w, float(prof["weight_kg"]), 0.35), WEIGHT_MIN_KG, WEIGHT_MAX_KG), 0.1)
	return {"height_cm": h, "weight_kg": w}


## Scores how well a fighter's stats & physique suit a given gladiator class (0..100).
## Higher is a closer, stronger match.
static func score_class(kind: int, stats: Dictionary) -> float:
	if not CLASS_PROFILES.has(kind):
		return 50.0
	var prof: Dictionary = CLASS_PROFILES[kind]
	var weights: Dictionary = prof["weights"]
	var h := float(stats.get("height_cm", HEIGHT_MEAN_CM))
	var w := float(stats.get("weight_kg", WEIGHT_MEAN_KG))
	var st := float(stats.get("strength", 100.0))
	var sp := float(stats.get("speed", 100.0))
	var en := float(stats.get("endurance", 100.0))
	var tg := float(stats.get("toughness", 100.0))
	var sk := float(stats.get("skill", 100.0))
	var br := float(stats.get("bravery", 100.0))

	# Normalise deviations to comparable z-units (height ~6 cm, weight ~8 kg, stats ~12 pts).
	var diffs := {
		"height_cm": (h - float(prof["height_cm"])) / 6.0,
		"weight_kg": (w - float(prof["weight_kg"])) / 8.0,
		"strength": (st - float(prof["strength"])) / 12.0,
		"speed": (sp - float(prof["speed"])) / 12.0,
		"endurance": (en - float(prof["endurance"])) / 12.0,
		"toughness": (tg - float(prof.get("toughness", 100.0))) / 12.0,
		"skill": (sk - float(prof["skill"])) / 12.0,
		"bravery": (br - float(prof["bravery"])) / 12.0,
	}

	var weighted_penalty := 0.0
	var total_w := 0.0
	for k in diffs.keys():
		var wk := float(weights.get(k, 1.0))
		var z := float(diffs[k])
		# For core combat stats, exceeding a class's target helps slightly instead of hurting;
		# for height/weight, matching the armatura's ideal frame matters on both sides.
		if k != "height_cm" and k != "weight_kg" and z > 0.0:
			weighted_penalty += wk * (z * z * 0.12)
		else:
			weighted_penalty += wk * (z * z)
		total_w += wk

	var mean_pen := weighted_penalty / maxf(total_w, 0.01)
	var affinity := 0.0
	match kind:
		Fighter.GladiatorClass.MURMILLO:
			affinity = (st - 100.0) * 0.26 + (tg - 100.0) * 0.22 + (w - WEIGHT_MEAN_KG) * 0.32 + (en - 100.0) * 0.16 + (h - HEIGHT_MEAN_CM) * 0.20 - (sp - 100.0) * 0.08
		Fighter.GladiatorClass.SECUTOR:
			affinity = (st - 100.0) * 0.20 + (tg - 100.0) * 0.16 + (en - 100.0) * 0.20 + (sp - 100.0) * 0.14 + (br - 100.0) * 0.15 + (w - WEIGHT_MEAN_KG) * 0.18
		Fighter.GladiatorClass.RETIARIUS:
			affinity = (sp - 100.0) * 0.32 + (sk - 100.0) * 0.20 + (h - HEIGHT_MEAN_CM) * 0.30 - (w - WEIGHT_MEAN_KG) * 0.32 - (st - 100.0) * 0.06
		Fighter.GladiatorClass.THRAEX:
			affinity = (sk - 100.0) * 0.28 + (sp - 100.0) * 0.26 - (h - HEIGHT_MEAN_CM) * 0.35 - (w - WEIGHT_MEAN_KG) * 0.24
		Fighter.GladiatorClass.HOPLOMACHUS:
			affinity = (sk - 100.0) * 0.26 + (en - 100.0) * 0.20 + (st - 100.0) * 0.18 + (w - WEIGHT_MEAN_KG) * 0.10
		Fighter.GladiatorClass.PROVOCATOR:
			affinity = (br - 100.0) * 0.26 + (sk - 100.0) * 0.18 + (en - 100.0) * 0.12 - absf(h - HEIGHT_MEAN_CM) * 0.18 - absf(w - WEIGHT_MEAN_KG) * 0.14

	var raw := 82.0 - mean_pen * 11.5 + affinity * 0.65
	return snappedf(clampf(raw, 10.0, 99.9), 0.1)


## Evaluates all 6 playable classes and returns the best fit + lanista explanations (EN & LA).
static func best_class_for_stats(stats: Dictionary) -> Dictionary:
	var scores: Dictionary = {}
	var best_kind: int = Fighter.GladiatorClass.PROVOCATOR
	var best_score := -1.0
	for kind in Fighter.CLASS_ORDER:
		var sc := score_class(int(kind), stats)
		scores[int(kind)] = sc
		if sc > best_score:
			best_score = sc
			best_kind = int(kind)
	var reasons := lanista_assignment_reason(best_kind, stats)
	return {
		"kind": best_kind,
		"class_name": Fighter.class_name_of(best_kind),
		"score": best_score,
		"scores": scores,
		"reason_en": str(reasons["en"]),
		"reason_la": str(reasons["la"]),
	}


## Brief in-character lanista & doctores explanation for assigning a class to stats.
static func lanista_assignment_reason(kind: int, stats: Dictionary) -> Dictionary:
	var h := int(round(float(stats.get("height_cm", HEIGHT_MEAN_CM))))
	var w := int(round(float(stats.get("weight_kg", WEIGHT_MEAN_KG))))
	var st := int(round(float(stats.get("strength", 100.0))))
	var sp := int(round(float(stats.get("speed", 100.0))))
	var en := int(round(float(stats.get("endurance", 100.0))))
	var sk := int(round(float(stats.get("skill", 100.0))))
	var br := int(round(float(stats.get("bravery", 100.0))))
	match kind:
		Fighter.GladiatorClass.MURMILLO:
			return {
				"en": "The trainer and instructors inspected your frame (%d cm, %d kg; STR %d, END %d) and assigned you to Murmillo — built to bear the heavy shield." % [h, w, st, en],
				"la": "Lanista et doctores corpus tuum (%d cm, %d kg; VIR %d, TOL %d) inspexerunt et te Murmilloni addixerunt — scuto gravi parem." % [h, w, st, en],
			}
		Fighter.GladiatorClass.SECUTOR:
			return {
				"en": "The trainer and instructors saw your power and relentless drive (%d cm, %d kg; STR %d, END %d, SPD %d) and assigned you to Secutor — the pursuer." % [h, w, st, en, sp],
				"la": "Lanista et doctores vires et impetum tuum (%d cm, %d kg; VIR %d, TOL %d, VEL %d) viderunt et te Secutori addixerunt." % [h, w, st, en, sp],
			}
		Fighter.GladiatorClass.RETIARIUS:
			return {
				"en": "The trainer and instructors noted your reach and quickness (%d cm, %d kg; SPD %d, SKL %d) and assigned you to Retiarius — swift with net and trident." % [h, w, sp, sk],
				"la": "Lanista et doctores velocitatem et artem tuam (%d cm, %d kg; VEL %d, ARS %d) probarunt et te Retiario addixerunt — reti ac tridente celerem." % [h, w, sp, sk],
			}
		Fighter.GladiatorClass.THRAEX:
			return {
				"en": "The trainer and instructors judged your compact agility (%d cm, %d kg; SKL %d, SPD %d) ideal for Thraex — darting around tall shields with the curved blade." % [h, w, sk, sp],
				"la": "Lanista et doctores agilitatem tuam (%d cm, %d kg; ARS %d, VEL %d) laudaverunt et te Thraeci addixerunt — sica celerem." % [h, w, sk, sp],
			}
		Fighter.GladiatorClass.HOPLOMACHUS:
			return {
				"en": "The trainer and instructors valued your discipline and spear poise (%d cm, %d kg; SKL %d, END %d, STR %d) and assigned you to Hoplomachus." % [h, w, sk, en, st],
				"la": "Lanista et doctores disciplinam tuam (%d cm, %d kg; ARS %d, TOL %d, VIR %d) probarunt et te Hoplomacho addixerunt." % [h, w, sk, en, st],
			}
		_:
			return {
				"en": "The trainer and instructors saw a balanced, fearless build (%d cm, %d kg; BRV %d, SKL %d) and assigned you to Provocator — steady behind the breastplate." % [h, w, br, sk],
				"la": "Lanista et doctores aequum animum tuum (%d cm, %d kg; AUD %d, ARS %d) inspexerunt et te Provocatori addixerunt." % [h, w, br, sk],
			}


# ---------------------------------------------------------------------------
# Job 66: Divided, Realistic Correlated Talents & Per-Stat Potential Ceilings
# ---------------------------------------------------------------------------
# Four partially correlated talent domains (all constants ASSUMED):
#   - power     -> strength & toughness (positively correlated with skeletal frame: height + weight)
#   - quickness -> speed & endurance (positively correlated with lean power-to-weight ratio)
#   - combat_iq -> skill (independent of body size)
#   - grit      -> bravery (independent mental trait)
const POT_MULT_MIN := 0.65            ## ASSUMED minimum domain/stat talent multiplier.
const POT_MULT_MAX := 1.45            ## ASSUMED maximum domain/stat talent multiplier.
const POT_FRAME_POWER_SLOPE := 0.095  ## ASSUMED Power/Durability talent shift per frame z-score.
const POT_LEAN_QUICK_SLOPE := 0.085   ## ASSUMED Quickness/Conditioning talent shift per lean z-score.
const POT_DOMAIN_SD := 0.135          ## ASSUMED bell-curve SD for correlated domains.
const POT_INDEP_SD := 0.15            ## ASSUMED bell-curve SD for independent domains (Combat IQ, Grit).
const POT_STAT_SPREAD_SD := 0.045     ## ASSUMED individual stat variance around its domain multiplier.
const POT_CEILING_MIN := 72.0         ## ASSUMED lowest physiological 100-mean stat ceiling.
const POT_CEILING_MAX := 175.0        ## ASSUMED highest physiological 100-mean stat ceiling.


static func _frame_z(height_cm: int, weight_kg: float) -> Dictionary:
	var zh := (float(height_cm) - HEIGHT_MEAN_CM) / HEIGHT_SD_CM
	var zw := (weight_kg - WEIGHT_MEAN_KG) / WEIGHT_SD_KG
	var size_z := clampf(0.55 * zw + 0.45 * zh, -2.5, 2.5)
	var lean_z := clampf(-0.70 * zw + 0.25 * zh, -2.5, 2.5)
	return {"size_z": size_z, "lean_z": lean_z}


## Rolls 4 partially correlated talent domains and 6 per-stat talent multipliers.
static func roll_potentials(rng: RandomNumberGenerator, height_cm: int, weight_kg: float) -> Dictionary:
	var fz := _frame_z(height_cm, weight_kg)
	var size_z := float(fz["size_z"])
	var lean_z := float(fz["lean_z"])

	var d_power := snappedf(clampf(_normal_draw(rng, 1.0 + size_z * POT_FRAME_POWER_SLOPE, POT_DOMAIN_SD), POT_MULT_MIN, POT_MULT_MAX), 0.01)
	var d_quick := snappedf(clampf(_normal_draw(rng, 1.0 + lean_z * POT_LEAN_QUICK_SLOPE, POT_DOMAIN_SD), POT_MULT_MIN, POT_MULT_MAX), 0.01)
	var d_iq := snappedf(clampf(_normal_draw(rng, 1.0, POT_INDEP_SD), POT_MULT_MIN, POT_MULT_MAX), 0.01)
	var d_grit := snappedf(clampf(_normal_draw(rng, 1.0, POT_INDEP_SD), POT_MULT_MIN, POT_MULT_MAX), 0.01)

	var p_str := snappedf(clampf(_normal_draw(rng, d_power, POT_STAT_SPREAD_SD), POT_MULT_MIN, POT_MULT_MAX), 0.01)
	var p_tgh := snappedf(clampf(_normal_draw(rng, d_power, POT_STAT_SPREAD_SD), POT_MULT_MIN, POT_MULT_MAX), 0.01)
	var p_spd := snappedf(clampf(_normal_draw(rng, d_quick, POT_STAT_SPREAD_SD), POT_MULT_MIN, POT_MULT_MAX), 0.01)
	var p_end := snappedf(clampf(_normal_draw(rng, d_quick, POT_STAT_SPREAD_SD), POT_MULT_MIN, POT_MULT_MAX), 0.01)
	var p_skl := snappedf(clampf(_normal_draw(rng, d_iq, POT_STAT_SPREAD_SD * 0.6), POT_MULT_MIN, POT_MULT_MAX), 0.01)
	var p_brv := snappedf(clampf(_normal_draw(rng, d_grit, POT_STAT_SPREAD_SD * 0.6), POT_MULT_MIN, POT_MULT_MAX), 0.01)

	var overall := snappedf(clampf((d_power + d_quick + d_iq + d_grit) * 0.25, POT_MULT_MIN, POT_MULT_MAX), 0.01)
	return {
		"domains": {
			"power": d_power,
			"quickness": d_quick,
			"combat_iq": d_iq,
			"grit": d_grit,
		},
		"strength": p_str,
		"toughness": p_tgh,
		"speed": p_spd,
		"endurance": p_end,
		"skill": p_skl,
		"bravery": p_brv,
		"overall": overall,
	}


## Deterministically backfills correlated 4-domain & 6-stat potentials for legacy saves
## that only stored a single overall talent value.
static func backfill_potentials(seed_key: String, legacy_talent: float, height_cm: int, weight_kg: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(abs(seed_key.hash())) + 6600
	var rolled := roll_potentials(rng, height_cm, weight_kg)
	var target := clampf(legacy_talent, POT_MULT_MIN, POT_MULT_MAX)
	var shift := target - float(rolled["overall"])
	var doms: Dictionary = rolled["domains"]
	for dk in ["power", "quickness", "combat_iq", "grit"]:
		doms[dk] = snappedf(clampf(float(doms[dk]) + shift, POT_MULT_MIN, POT_MULT_MAX), 0.01)
	for sk in ["strength", "toughness", "speed", "endurance", "skill", "bravery"]:
		rolled[sk] = snappedf(clampf(float(rolled[sk]) + shift, POT_MULT_MIN, POT_MULT_MAX), 0.01)
	rolled["domains"] = doms
	rolled["overall"] = snappedf(clampf((float(doms["power"]) + float(doms["quickness"]) + float(doms["combat_iq"]) + float(doms["grit"])) * 0.25, POT_MULT_MIN, POT_MULT_MAX), 0.01)
	return rolled


## Shared physiological 100-mean stat ceiling for BOTH player training and AI world sim.
## Facilities (tools_mult) and doctores (doctores_bonus) help push a fighter's effective ceiling.
static func effective_stat_ceiling_100(stat_pot_mult: float, tools_mult: float = 1.0, doctores_bonus: float = 1.0) -> float:
	var raw := 96.5 + (stat_pot_mult - 1.0) * 105.0 + (tools_mult - 1.0) * 22.0 + (doctores_bonus - 1.0) * 16.0
	return snappedf(clampf(raw, POT_CEILING_MIN, POT_CEILING_MAX), 0.1)


## Shared training taper factor (0.0 at/above ceiling, smoothly tapering as current approaches ceiling).
static func stat_training_taper(current_100: float, ceiling_100: float, age_factor: float) -> float:
	var headroom := ceiling_100 - current_100
	if headroom <= 0.05:
		return 0.0
	var taper := clampf(headroom / 28.0, 0.12, 1.35)  ## ASSUMED diminishing-returns curve near ceiling
	return taper * clampf(age_factor, 0.25, 1.25)


## Concise English or Latin scouting summary of the 4 talent domains (100-mean scores).
static func potential_summary(potentials: Dictionary, use_latin: bool = false) -> String:
	var doms: Dictionary = potentials.get("domains", {})
	var pw := int(round(float(doms.get("power", 1.0)) * 100.0))
	var qk := int(round(float(doms.get("quickness", 1.0)) * 100.0))
	var iq := int(round(float(doms.get("combat_iq", 1.0)) * 100.0))
	var gr := int(round(float(doms.get("grit", 1.0)) * 100.0))
	if use_latin:
		return "Indoles: Vis %d · Celeritas %d · Ingenium %d · Animus %d" % [pw, qk, iq, gr]
	return "Potential: Power %d · Quick %d · Combat IQ %d · Grit %d" % [pw, qk, iq, gr]

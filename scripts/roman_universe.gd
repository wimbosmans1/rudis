class_name RomanUniverse
extends RefCounted
const RN = preload("res://scripts/roman_names.gd")
## Sprint 7 (Jobs 36 & 34): Living Roman Universe — regional munera calendars,
## show organizers across all 45 amphitheatres, quarterly AI ecosystem
## (gladiator pool, rival ludi, World Chronicle), landmark historical figures
## & happenings (264 BC - AD 404), fighter aging modifiers, and selectable
## historical starting eras.
##
## Grounded in Fik Meijer, "The Gladiators: History's Most Deadly Sport" and
## /home/box/Desktop/rudis/research/economics-and-calendar.md.
## Every unverified local date or gameplay tuning constant is marked ASSUMED.

const MAX_CHRONICLE_ENTRIES := 10  ## ASSUMED rolling dispatch window.
const TARGET_MARKET_SIZE := 8      ## ASSUMED living AI gladiator pool size.
const DEFAULT_FIGHTER_AGE := 20    ## ASSUMED starting career fighter age.
const VETERAN_AGE := 35            ## ASSUMED age where veteran modifiers begin.
const RETIREMENT_NUDGE_AGE := 42   ## ASSUMED age where retirement nudge appears.
const AI_LOSS_DEATH_CHANCE := 0.12 ## ASSUMED probability an AI loser dies in a regional munus.
const AI_RETIRE_AGE := 40          ## ASSUMED age where AI gladiators may retire.

## ASSUMED fair tier-based recruiting cost (denarii) from the living AI market.
const MARKET_TIER_COST := {
	0: 25,
	1: 35,
	2: 50,
	3: 70,
	4: 95,
}

## Jobs 48 & 49 (ASSUMED): AD 80 lock, facility progression, individual talent & living-world economy.
const DEFAULT_ERA_ID := "colosseum_80ad"
const DEFAULT_START_YEAR := 80
const TALENT_MIN := 0.65            ## ASSUMED minimum individual training growth multiplier.
const TALENT_MAX := 1.45            ## ASSUMED maximum individual training growth multiplier.

const FACILITY_LUDUS_NAMES: Array[String] = ["Rented Yard", "Basic Ludus", "Full Ludus", "Imperial Ludus"]
const FACILITY_LUDUS_COSTS: Array[int] = [0, 120, 260, 500]        ## ASSUMED upgrade costs (denarii).
const FACILITY_LUDUS_ROSTER_CAP: Array[int] = [3, 5, 7, 9]         ## ASSUMED max fighters per ludus tier.
const FACILITY_INFIRMARY_NAMES: Array[String] = ["Outside Medicus", "Basic Valetudinarium", "Staffed Valetudinarium"]
const FACILITY_INFIRMARY_COSTS: Array[int] = [0, 90, 200]          ## ASSUMED upgrade costs (denarii).
const FACILITY_INFIRMARY_HEAL_COST: Array[int] = [10, 5, 2]        ## ASSUMED AI medicus cost per treatment.
const FACILITY_ARMOURY_NAMES: Array[String] = ["Basic Rack", "Smithy & Rack", "Master Armoury"]
const FACILITY_ARMOURY_COSTS: Array[int] = [0, 80, 180]            ## ASSUMED upgrade costs (denarii).
const FACILITY_TOOLS_NAMES: Array[String] = ["Basic Palus", "Double-Weight & Halteres", "Full Conditioning Yard"]
const FACILITY_TOOLS_COSTS: Array[int] = [0, 75, 165]              ## ASSUMED upgrade costs (denarii).
const FACILITY_TOOLS_MULT: Array[float] = [1.0, 1.15, 1.30]        ## ASSUMED training gain multiplier.

const POLITICIAN_ROLES_SMALL: Array[String] = ["Aedile", "Duovir", "Municipal Magistrate"]
const POLITICIAN_ROLES_MEDIUM: Array[String] = ["Duovir", "Quaestor", "Flamen Augustalis", "Praetor"]
const POLITICIAN_ROLES_MAJOR: Array[String] = ["Senator", "Praetor", "Procurator Munerum", "Consularis"]
const POLITICIAN_FACTIONS: Array[String] = ["parmularii", "scutarii", "neutral"]

## Selectable Historical Starting Eras (264 BC - AD 404 arc across generations).
const STARTING_ERAS: Array[Dictionary] = [
	{
		"id": "spartacus_73bc",
		"year": -73,
		"quarter": 1,
		"label": "73 BC — Spartacus",
		"subtitle": "Capua, 73 BC",
		"arena_id": "capua",
		"summary": "Campanian ludi at peak; Spartacus & Crixus rise at Capua.",
	},
	{
		"id": "pompeii_55ad",
		"year": 55,
		"quarter": 1,
		"label": "AD 55 — Pompeii",
		"subtitle": "Pompeii, AD 55",
		"arena_id": "pompeii",
		"summary": "Nero's Rome & Campanian rivalries before the AD 59 Nuceria riot.",
	},
	{
		"id": "colosseum_80ad",
		"year": 80,
		"quarter": 1,
		"label": "AD 80 — Colosseum",
		"subtitle": "Rome, AD 80",
		"arena_id": "colosseum",
		"summary": "Emperor Titus inaugurates Rome's Flavian Amphitheatre.",
	},
	{
		"id": "decree_177ad",
		"year": 177,
		"quarter": 1,
		"label": "AD 177 — Price Decree",
		"subtitle": "Verona, AD 177",
		"arena_id": "verona",
		"summary": "Marcus Aurelius caps gladiator rental fees across five tiers.",
	},
	{
		"id": "twilight_395ad",
		"year": 395,
		"quarter": 1,
		"label": "AD 395 — Twilight",
		"subtitle": "El Djem, AD 395",
		"arena_id": "el_djem",
		"summary": "Final decade of Western arena games before Honorius's AD 404 ban.",
	},
]

## Regional show organizers (era-appropriate editores, municipal magistrates,
## provincial priests, and imperial sponsors). Rome's Procurator Munerum and
## Campanian Duoviri are attested in Meijer; provincial titles marked ASSUMED.
const REGIONAL_ORGANIZERS: Dictionary = {
	"Italy": {
		"republic": ["Campanian Duoviri (Capua)", "Pompeian Aediles", "Praetor Urbanus (Rome)"],
		"early_empire": ["Imperial Procurator Munerum", "Aulus Clodius Flaccus (Pompeii)", "Puteoli Merchant Guilds"],
		"high_empire": ["Procurator Munerum (Rome)", "Verona Municipal Curia", "Campanian Flamen Augustalis"],
		"late_empire": ["Praefectus Urbi (Rome)", "Italian Consularis (ASSUMED)", "Milan Imperial Court"],
	},
	"Sicily & Sardinia": {
		"republic": ["Syracusan Civic Magistrates (ASSUMED)"],
		"early_empire": ["Proconsul of Sicilia (ASSUMED)", "Caralis Duoviri (ASSUMED)"],
		"high_empire": ["Catina Municipal Curia (ASSUMED)", "Syracusan Flamen (ASSUMED)"],
		"late_empire": ["Corrector Siciliae (ASSUMED)", "Sardinian Praeses (ASSUMED)"],
	},
	"Gaul": {
		"republic": ["Transalpine Provincial Magistrates (ASSUMED)"],
		"early_empire": ["Council of the Three Gauls (Lugdunum)", "Nemausus Seviri Augustales (ASSUMED)"],
		"high_empire": ["Arelate Municipal Curia (ASSUMED)", "Lugdunum Imperial Priest", "Burdigala Civic Patron (ASSUMED)"],
		"late_empire": ["Praetorian Prefect of Gaul (ASSUMED)", "Arelate Civic Magistrates (ASSUMED)"],
	},
	"Hispania": {
		"republic": ["Hispania Ulterior Quaestor (ASSUMED)"],
		"early_empire": ["Emerita Augusta Duoviri (ASSUMED)", "Tarraco Concilium Provinciae"],
		"high_empire": ["Italica Flamen of Baetica", "Tarraco Provincial Curia (ASSUMED)"],
		"late_empire": ["Vicarius Hispaniarum (ASSUMED)", "Baetica Municipal Patron (ASSUMED)"],
	},
	"North Africa": {
		"republic": ["Proconsul of Africa (ASSUMED)"],
		"early_empire": ["Carthage Proconsular Curia", "Leptis Magna Civic Council (ASSUMED)"],
		"high_empire": ["Thysdrus Olive Magnates (ASSUMED)", "Carthage Priest of Ceres (ASSUMED)"],
		"late_empire": ["Proconsul Africae (Carthage)", "Thysdrus Municipal Benefactor (ASSUMED)"],
	},
	"Alps, Rhine & Danube": {
		"republic": ["Alpine Frontier Legate (ASSUMED)"],
		"early_empire": ["Vindonissa Garrison Tribune (ASSUMED)", "Aventicum Civic Curia (ASSUMED)"],
		"high_empire": ["Carnuntum Legatus Legionis (ASSUMED)", "Augusta Treverorum Magistrates (ASSUMED)", "Aquincum Colonial Curia (ASSUMED)"],
		"late_empire": ["Trier Imperial Court", "Danube Frontier Dux (ASSUMED)"],
	},
	"Istria & Dalmatia": {
		"republic": ["Illyricum Provincial Governor (ASSUMED)"],
		"early_empire": ["Pola Colonial Duoviri (ASSUMED)"],
		"high_empire": ["Salona Provincial Legate (ASSUMED)", "Pola Seviri Augustales (ASSUMED)"],
		"late_empire": ["Salona Imperial Curia (ASSUMED)", "Dalmatian Praeses (ASSUMED)"],
	},
}

## Quarterly festival calendar by region.
## Rome's Q1 (March: Quinquatrus, 19-23 Mar) and Q4 (December: Saturnalia,
## 2-8 & 17-23 Dec) follow Augustus's 22 BC calendar in Meijer Ch. 1.
## Provincial quarterly festival windows are marked ASSUMED.
const REGIONAL_QUARTER_FESTIVALS: Dictionary = {
	"Italy": {
		1: "Quinquatrus Games (March, 19-23 Mar)",
		2: "Campanian Spring Munera (ASSUMED)",
		4: "Saturnalia Games (Dec 2-8 & 17-23)",
	},
	"Sicily & Sardinia": {
		1: "Sicilian Winter-Spring Munera (ASSUMED)",
		4: "Autumn Harvest & Imperial Cult Games (ASSUMED)",
	},
	"Gaul": {
		2: "Spring Civic Munera of Gaul (ASSUMED)",
		3: "Council of the Three Gauls Festival (ASSUMED)",
	},
	"Hispania": {
		1: "Baetica Spring Opening Munera (ASSUMED)",
		2: "Provincial Imperial Cult Games (ASSUMED)",
		4: "Hispania Winter Munera (ASSUMED)",
	},
	"North Africa": {
		1: "Proconsular New-Year Munera (ASSUMED)",
		4: "Olive Harvest & Saturnalia Munera (ASSUMED)",
	},
	"Alps, Rhine & Danube": {
		2: "Legionary Spring Inspections (ASSUMED)",
		3: "Danube & Rhine Summer Garrison Games (ASSUMED)",
	},
	"Istria & Dalmatia": {
		2: "Adriatic Civic Spring Munera (ASSUMED)",
		3: "Salona & Pola Summer Games (ASSUMED)",
	},
}

## Landmark historical figures & happenings along 264 BC - AD 404 (Meijer).
const HISTORICAL_EVENTS: Array[Dictionary] = [
	{
		"id": "first_munus_264bc",
		"year": -264,
		"quarter": 1,
		"title": "First Roman Munus (264 BC)",
		"figure": "Junius Brutus Pera",
		"arena_id": "pompeii",
		"summary": "Three pairs of gladiators fight at Rome's Forum Boarium for the funeral of Junius Brutus Pera — the dawn of Roman gladiatorial combat.",
	},
	{
		"id": "spartacus_73bc",
		"year": -73,
		"quarter": 2,
		"title": "Spartacus & Crixus Uprising (73 BC)",
		"figure": "Spartacus & Crixus",
		"arena_id": "capua",
		"summary": "Eighty gladiators led by Spartacus, Crixus, and Oenomaus break out of Lentulus Batiatus's ludus in Capua with kitchen knives, sparking a two-year revolt.",
	},
	{
		"id": "state_games_42bc",
		"year": -42,
		"quarter": 1,
		"title": "State-Sponsored Munera (42 BC)",
		"figure": "Roman Magistrates",
		"arena_id": "capua",
		"summary": "Roman magistrates institutionalize public state-financed gladiator games alongside private funeral tributes.",
	},
	{
		"id": "augustus_calendar_22bc",
		"year": -22,
		"quarter": 1,
		"title": "Augustus's Munera Decree (22 BC)",
		"figure": "Emperor Augustus",
		"arena_id": "puteoli_republican",
		"summary": "Augustus fixes official Roman gladiator dates in March (Quinquatrus) and December (Saturnalia) and caps senatorial shows at 120 gladiators.",
	},
	{
		"id": "pompeii_riot_59ad",
		"year": 59,
		"quarter": 2,
		"title": "Pompeii vs. Nuceria Riot (AD 59)",
		"figure": "Livineius Regulus",
		"arena_id": "pompeii",
		"summary": "Rival spectators from Pompeii and Nuceria clash with stones and swords in Pompeii's amphitheatre. The Senate bans Pompeii from hosting games for ten years (AD 59-69).",
	},
	{
		"id": "spiculus_65ad",
		"year": 65,
		"quarter": 1,
		"title": "Spiculus, Nero's Murmillo (AD 65)",
		"figure": "Spiculus",
		"arena_id": "puteoli_republican",
		"summary": "Emperor Nero showers his favourite murmillo Spiculus with estates and a palace, making him the richest fighter in Rome.",
	},
	{
		"id": "vesuvius_79ad",
		"year": 79,
		"quarter": 3,
		"title": "Eruption of Mount Vesuvius (AD 79)",
		"figure": "Mount Vesuvius",
		"arena_id": "pompeii",
		"summary": "Mount Vesuvius erupts across Campania, burying Pompeii and Herculaneum in ash. Pompeii's stone amphitheatre falls silent forever.",
	},
	{
		"id": "colosseum_80ad",
		"year": 80,
		"quarter": 2,
		"title": "Colosseum Inauguration (AD 80)",
		"figure": "Emperor Titus · Verus & Priscus",
		"arena_id": "colosseum",
		"summary": "Emperor Titus opens the Flavian Amphitheatre with 100 days of games. Verus and Priscus fight to a celebrated stantes missi draw and both receive the rudis.",
	},
	{
		"id": "trajan_dacian_107ad",
		"year": 107,
		"quarter": 2,
		"title": "Trajan's Dacian Triumph (AD 107)",
		"figure": "Emperor Trajan",
		"arena_id": "colosseum",
		"summary": "Emperor Trajan celebrates victory over Dacia with 123 days of spectacles involving roughly 10,000 gladiators — the all-time zenith of the arena.",
	},
	{
		"id": "price_decree_177ad",
		"year": 177,
		"quarter": 1,
		"title": "Marcus Aurelius's Price Decree (AD 177)",
		"figure": "Marcus Aurelius",
		"arena_id": "italica",
		"summary": "Recorded on the bronze plate of Italica: Marcus Aurelius caps gladiator rental prices across five tiers and mandates at least half gregarii on every card.",
	},
	{
		"id": "commodus_185ad",
		"year": 185,
		"quarter": 4,
		"title": "Commodus in the Sand (AD 185)",
		"figure": "Emperor Commodus",
		"arena_id": "colosseum",
		"summary": "Emperor Commodus steps into the Colosseum as a Secutor, drawing roars from the plebs and scandalized murmurs from the Senate.",
	},
	{
		"id": "honorius_ban_404ad",
		"year": 404,
		"quarter": 1,
		"title": "Telemachus & Honorius's Ban (AD 404)",
		"figure": "Monk Telemachus · Honorius",
		"arena_id": "colosseum",
		"summary": "After the monk Telemachus leaps into the Colosseum arena to halt a bout, Emperor Honorius permanently bans gladiatorial games in the Western Empire.",
	},
]

const AI_FIRST_NAMES: Array[String] = RN.GLADIATORS

const RIVAL_LUDI_TEMPLATES: Array[Dictionary] = [
	{"name": "Ludus Lentuli Batiati — Capua", "lanista": "Gnaeus Lentulus Batiatus", "city": "Capua", "region": "Italy", "renown": 58, "funds": 260, "shows_supplied": 3},
	{"name": "Ludus Pompeiensis — Pompeii", "lanista": "Numerius Popidius Celsinus", "city": "Pompeii", "region": "Italy", "renown": 52, "funds": 220, "shows_supplied": 2},
	{"name": "Ludus Galbae — Arelate", "lanista": "Servius Sulpicius Galba", "city": "Arelate", "region": "Gaul", "renown": 46, "funds": 190, "shows_supplied": 2},
	{"name": "Ludus Varronis — Tarraco", "lanista": "Gaius Cassius Varro", "city": "Tarraco", "region": "Hispania", "renown": 48, "funds": 200, "shows_supplied": 2},
]


# ---------------------------------------------------------------------------
# Starting Eras
# ---------------------------------------------------------------------------

static func starting_eras() -> Array[Dictionary]:
	return STARTING_ERAS.duplicate(true)


static func get_era(era_id: String) -> Dictionary:
	for era in STARTING_ERAS:
		if str(era["id"]) == era_id:
			return era.duplicate(true)
	return STARTING_ERAS[0].duplicate(true)


static func has_era(era_id: String) -> bool:
	for era in STARTING_ERAS:
		if str(era["id"]) == era_id:
			return true
	return false


static func era_label_for_year(year: int) -> String:
	if year <= -27:
		return "Late Republic"
	if year <= 68:
		return "Julio-Claudian Era"
	if year <= 96:
		return "Flavian Era"
	if year <= 192:
		return "Antonine Peak"
	if year <= 284:
		return "Severan & 3rd c. Empire"
	return "Late Empire"


# ---------------------------------------------------------------------------
# Venue Active Date Ranges & Regional Calendars (All 45 Amphitheatres)
# ---------------------------------------------------------------------------

## Returns [active_from, active_to] inclusive year bounds for any of the 45 venues.
static func venue_active_years(arena_id: String) -> Array[int]:
	var data := HistoricalData.get_amphitheatre(arena_id)
	var start_y := int(data.get("era_year", 80))
	var to_str := str(data.get("games_to", "c. AD 400 (est.)"))
	var end_y := 400
	if arena_id == "pompeii" or to_str.contains("AD 79"):
		end_y = 79
	elif arena_id == "colosseum" or to_str.contains("AD 404"):
		end_y = 404
	return [start_y, end_y]


## Returns {"active": bool, "status": String, "reason": String} for a venue in a given year.
static func venue_status(arena_id: String, year: int) -> Dictionary:
	if not HistoricalData.has_amphitheatre(arena_id):
		return {"active": false, "status": "unknown", "reason": "Unknown amphitheatre."}
	if arena_id == "pompeii":
		if year >= 59 and year <= 69:
			return {
				"active": false,
				"status": "banned",
				"reason": "10-year Senate ban after the AD 59 Pompeii-Nuceria riot.",
			}
		if year > 79:
			return {
				"active": false,
				"status": "destroyed",
				"reason": "Buried by Mount Vesuvius in AD 79.",
			}
	var bounds := venue_active_years(arena_id)
	if year < bounds[0]:
		return {
			"active": false,
			"status": "unbuilt",
			"reason": "Not yet built (opens around %s)." % _fmt_year(bounds[0]),
		}
	if year > bounds[1]:
		return {
			"active": false,
			"status": "closed",
			"reason": "Games ended around %s." % _fmt_year(bounds[1]),
		}
	return {"active": true, "status": "active", "reason": "Active amphitheatre."}


static func is_venue_active(arena_id: String, year: int) -> bool:
	return bool(venue_status(arena_id, year)["active"])


static func all_venues_by_region() -> Dictionary:
	var grouped: Dictionary = {}
	for region in HistoricalData.REGIONS:
		grouped[region] = HistoricalData.amphitheatre_ids_in_region(region)
	return grouped


static func organizer_for(region: String, year: int, venue_index: int = 0) -> String:
	var era_key := "republic"
	if year >= 235:
		era_key = "late_empire"
	elif year >= 96:
		era_key = "high_empire"
	elif year >= -27:
		era_key = "early_empire"
	var reg_map: Dictionary = REGIONAL_ORGANIZERS.get(region, REGIONAL_ORGANIZERS["Italy"])
	var list: Array = reg_map.get(era_key, ["Municipal Magistrates (ASSUMED)"])
	if list.is_empty():
		return "Municipal Magistrates (ASSUMED)"
	return str(list[posmod(venue_index, list.size())])


## Returns all active regional munera scheduled for (year, quarter), strictly
## respecting each amphitheatre's historical active date range and active bans.
static func active_munera_for_quarter(year: int, quarter: int) -> Array[Dictionary]:
	var q := clampi(quarter, 1, 4)
	var out: Array[Dictionary] = []
	var idx := 0
	for arena_id in HistoricalData.AMPHITHEATRE_ORDER:
		if not is_venue_active(arena_id, year):
			idx += 1
			continue
		var data := HistoricalData.get_amphitheatre(arena_id)
		var region := str(data.get("region", "Italy"))
		var q_map: Dictionary = REGIONAL_QUARTER_FESTIVALS.get(region, {})
		# Colosseum / Rome strictly observes Augustus's March (Q1) & December (Q4) peaks
		# from 22 BC onward (Meijer Ch. 1), avoiding Q2/Q3 heat unless extraordinary.
		if arena_id == "colosseum" and (q != 1 and q != 4):
			idx += 1
			continue
		if not q_map.has(q):
			idx += 1
			continue
		var festival := str(q_map[q])
		var is_rome := arena_id == "colosseum"
		var org := organizer_for(region, year, idx)
		if is_rome:
			org = "Imperial Procurator Munerum" if year < 300 else "Praefectus Urbi (Rome)"
		out.append({
			"arena_id": arena_id,
			"arena_name": str(data.get("name", arena_id)),
			"region": region,
			"organizer": org,
			"festival": festival,
			"capacity_num": int(data.get("capacity_num", 10000)),
			"is_official_rome": is_rome,
		})
		idx += 1
	return out


# ---------------------------------------------------------------------------
# Historical Events & Figures (Job 34)
# ---------------------------------------------------------------------------

static func all_historical_events() -> Array[Dictionary]:
	return HISTORICAL_EVENTS.duplicate(true)


## Returns landmark historical events newly triggered at (year, quarter).
## Prevents retroactive spam from centuries before the player's starting era
## by only matching events whose year == current year and quarter <= current quarter
## (or exact year match). Already-seen ids are skipped.
static func check_historical_events(year: int, quarter: int, seen_ids: Array) -> Array[Dictionary]:
	var triggered: Array[Dictionary] = []
	for ev in HISTORICAL_EVENTS:
		var ev_id := str(ev["id"])
		if seen_ids.has(ev_id):
			continue
		var ev_y := int(ev["year"])
		var ev_q := int(ev["quarter"])
		if year == ev_y and quarter >= ev_q:
			triggered.append(ev.duplicate(true))
	return triggered


# ---------------------------------------------------------------------------
# Fighter Aging Modifiers (Job 34)
# ---------------------------------------------------------------------------

## Returns gentle, realistic aging modifiers.
## Zero effect for ages 20-34 so baseline combat & existing tests stay identical.
## ASSUMED veteran tuning for age >= 35; retirement nudge at age >= 42.
static func aging_modifiers(age: int) -> Dictionary:
	if age < VETERAN_AGE:
		return {
			"skill_delta": 0.0,
			"endurance_delta": 0.0,
			"retire_nudge": false,
			"stage": "Prime",
		}
	var years_over := age - (VETERAN_AGE - 1)
	var skill_bonus := minf(0.08, 0.02 + float(years_over - 1) * 0.01)
	var end_penalty := -minf(0.12, 0.02 + float(years_over - 1) * 0.015)
	var nudge := age >= RETIREMENT_NUDGE_AGE
	return {
		"skill_delta": skill_bonus,
		"endurance_delta": end_penalty,
		"retire_nudge": nudge,
		"stage": "Aging Veteran (Consider Retirement)" if nudge else "Veteran",
	}


# ---------------------------------------------------------------------------
# Living AI Ecosystem (Quarterly World Tick & Recruiting Market)
# ---------------------------------------------------------------------------

static func market_cost_for_tier(tier: int) -> int:
	return int(MARKET_TIER_COST.get(clampi(tier, 0, 4), 35))


static func _make_ai_fighter(id_num: int, used_names: Array, rng: RandomNumberGenerator, rival_ludi: Array) -> Dictionary:
	var chosen_name := ""
	for attempt in 12:
		var candidate := str(AI_FIRST_NAMES[rng.randi_range(0, AI_FIRST_NAMES.size() - 1)])
		if not used_names.has(candidate):
			chosen_name = candidate
			break
	if chosen_name.is_empty():
		chosen_name = RN.gladiator("market:%d" % id_num, used_names)
	var kind: int = int(Fighter.CLASS_ORDER[rng.randi_range(0, Fighter.CLASS_ORDER.size() - 1)])
	var tier := rng.randi_range(0, 3)
	var age := rng.randi_range(18, 28)
	var w := tier * 2 + rng.randi_range(0, 2)
	var l := rng.randi_range(0, 2)
	var ludus_name := ""
	var ludus_owner := ""
	if not rival_ludi.is_empty():
		# Keep the original random draws so existing seeded worlds retain their sequence.
		var affiliated := rng.randf() < 0.65
		var li := 0
		if affiliated:
			li = rng.randi_range(0, rival_ludi.size() - 1)
		else:
			li = posmod(id_num, rival_ludi.size())
		ludus_name = str(rival_ludi[li].get("name", ""))
		ludus_owner = str(rival_ludi[li].get("lanista", ""))
	if ludus_name.is_empty():
		var fallback: Dictionary = RIVAL_LUDI_TEMPLATES[posmod(id_num, RIVAL_LUDI_TEMPLATES.size())]
		ludus_name = str(fallback["name"])
		ludus_owner = str(fallback["lanista"])
	var talent := roll_talent(rng)
	var base_stat := 38.0 + float(tier) * 9.0
	var skill_v := snappedf(clampf(base_stat + rng.randf_range(-5.0, 7.0), 18.0, 95.0), 0.1)
	var str_v := snappedf(clampf(base_stat + rng.randf_range(-5.0, 7.0), 18.0, 95.0), 0.1)
	var end_v := snappedf(clampf(base_stat + rng.randf_range(-5.0, 7.0), 18.0, 95.0), 0.1)
	var brav_v := snappedf(clampf(45.0 + float(tier) * 6.0 + rng.randf_range(-8.0, 10.0), 20.0, 95.0), 0.1)
	return {
		"id": id_num,
		"name": chosen_name,
		"lanista": ludus_owner,
		"kind": kind,
		"tier": tier,
		"age": age,
		"status": "free" if tier >= 3 else "slave",
		"wins": w,
		"losses": l,
		"fame": w * 12 + tier * 15,
		"skill": skill_v,
		"strength": str_v,
		"endurance": end_v,
		"bravery": brav_v,
		"hp": 100.0,
		"max_hp": 100.0,
		"injuries": 0,
		"talent": talent,
		"talent_label": talent_label(talent),
		"peculium": w * 4 + tier * 6,
		"market_value": market_cost_for_tier(tier),
		"ludus": ludus_name,
		"available": true,
		"cost": market_cost_for_tier(tier),
		"alive": true,
	}


static func create_initial_world(year: int, quarter: int, rng: RandomNumberGenerator) -> Dictionary:
	var ludi: Array = RN.rival_schools(year)
	var pool: Array = []
	var used: Array = []
	var next_id := 1
	for i in TARGET_MARKET_SIZE:
		var f := _make_ai_fighter(next_id, used, rng, ludi)
		used.append(f["name"])
		pool.append(f)
		next_id += 1
	var date_lbl := "%s · Q%d" % [_fmt_year(year), clampi(quarter, 1, 4)]
	var chronicle: Array = [
		{
			"date": date_lbl,
			"kind": "world",
			"text": "The %s opens across the Empire. Regional editores post edicta for upcoming munera." % era_label_for_year(year),
		}
	]
	for i in ludi.size():
		_ensure_rival_ludus_fields(ludi[i], i, rng)
	var world := {
		"ai_gladiators": pool,
		"rival_ludi": ludi,
		"chronicle": chronicle,
		"next_id": next_id,
		"world_quarters_for_age": 0,
		"last_quarter_economy": {},
	}
	ensure_amphitheatres_populated(world, year, rng)
	return world


## Advances the living Roman world by one quarter. Mutates world_state and
## seen_events in place and returns a summary Dictionary of what happened.
static func tick_world(
	world_state: Dictionary,
	year: int,
	quarter: int,
	seen_events: Array,
	rng: RandomNumberGenerator
) -> Dictionary:
	if world_state.is_empty() or not world_state.has("ai_gladiators"):
		var fresh := create_initial_world(year, quarter, rng)
		for k in fresh:
			world_state[k] = fresh[k]

	backfill_world_names(world_state, year)
	var date_lbl := "%s · Q%d" % [_fmt_year(year), clampi(quarter, 1, 4)]
	var chronicle: Array = world_state.get("chronicle", [])
	var pool: Array = world_state.get("ai_gladiators", [])
	var ludi: Array = world_state.get("rival_ludi", [])
	var next_id := int(world_state.get("next_id", pool.size() + 1))

	# 1. Historical landmark events & figures.
	var new_events := check_historical_events(year, quarter, seen_events)
	for ev in new_events:
		var ev_id := str(ev["id"])
		if not seen_events.has(ev_id):
			seen_events.append(ev_id)
		chronicle.append({
			"date": date_lbl,
			"kind": "historical",
			"text": "[HISTORY] %s: %s" % [str(ev["title"]), str(ev["summary"])],
		})

	# 2. Age AI gladiators on Q1 of each new year; retire veterans >= AI_RETIRE_AGE.
	if quarter == 1:
		for f in pool:
			if not bool(f.get("alive", true)):
				continue
			f["age"] = int(f.get("age", 20)) + 1
			if int(f["age"]) >= AI_RETIRE_AGE and rng.randf() < 0.45:
				f["alive"] = false
				f["available"] = false
				chronicle.append({
					"date": date_lbl,
					"kind": "market",
					"text": "%s (%s) retired with the rudis at age %d (%dW-%dL)." % [
						str(f["name"]), Fighter.class_name_of(int(f["kind"])),
						int(f["age"]), int(f["wins"]), int(f["losses"])],
				})

	# 3. Simulate a regional AI munus at an active venue this quarter.
	var munera := active_munera_for_quarter(year, quarter)
	var living_indices: Array[int] = []
	for i in pool.size():
		if bool(pool[i].get("alive", false)) and bool(pool[i].get("available", false)):
			living_indices.append(i)

	var bouts_simulated := 0
	if not munera.is_empty() and living_indices.size() >= 2:
		var venue: Dictionary = munera[rng.randi_range(0, munera.size() - 1)]
		var idx_a := living_indices[rng.randi_range(0, living_indices.size() - 1)]
		living_indices.erase(idx_a)
		var idx_b := living_indices[rng.randi_range(0, living_indices.size() - 1)]
		var fa: Dictionary = pool[idx_a]
		var fb: Dictionary = pool[idx_b]
		var score_a := float(int(fa.get("tier", 0))) * 1.4 + float(int(fa.get("wins", 0))) * 0.35 + rng.randf() * 2.2
		var score_b := float(int(fb.get("tier", 0))) * 1.4 + float(int(fb.get("wins", 0))) * 0.35 + rng.randf() * 2.2
		var winner: Dictionary = fa if score_a >= score_b else fb
		var loser: Dictionary = fb if score_a >= score_b else fa
		winner["wins"] = int(winner.get("wins", 0)) + 1
		winner["fame"] = int(winner.get("fame", 0)) + 15
		if int(winner["wins"]) % 3 == 0 and int(winner.get("tier", 0)) < 4:
			winner["tier"] = int(winner["tier"]) + 1
			winner["cost"] = market_cost_for_tier(int(winner["tier"]))
		loser["losses"] = int(loser.get("losses", 0)) + 1
		var died := rng.randf() < AI_LOSS_DEATH_CHANCE
		if died:
			loser["alive"] = false
			loser["available"] = false
		bouts_simulated = 1
		var verdict_txt := "fell in the sand" if died else "spared by missio"
		chronicle.append({
			"date": date_lbl,
			"kind": "munus",
			"text": "%s (%s): %s defeated %s (%s). Sponsored by %s." % [
				str(venue["arena_name"]), str(venue["region"]),
				str(winner["name"]), str(loser["name"]), verdict_txt, str(venue["organizer"])],
		})
		# Update rival ludus renown.
		for r in ludi:
			if str(r.get("name", "")) == str(winner.get("ludus", "")):
				r["renown"] = clampi(int(r.get("renown", 50)) + 3, 0, 100)
				r["shows_supplied"] = int(r.get("shows_supplied", 0)) + 1
			elif str(r.get("name", "")) == str(loser.get("ludus", "")):
				r["renown"] = clampi(int(r.get("renown", 50)) - 2, 0, 100)

	# 4. Prune dead/hired AI fighters and replenish fresh recruits.
	var alive_pool: Array = []
	var used_names: Array = []
	var reserved = world_state.get("reserved_names", [])
	if reserved is Array:
		used_names.append_array(reserved)
	for f in pool:
		if bool(f.get("alive", false)) and bool(f.get("available", false)):
			alive_pool.append(f)
			used_names.append(str(f["name"]))
	while alive_pool.size() < TARGET_MARKET_SIZE:
		var rec := _make_ai_fighter(next_id, used_names, rng, ludi)
		used_names.append(str(rec["name"]))
		alive_pool.append(rec)
		next_id += 1

	# 4b. Tick the full 45-amphitheatre living world & real money flow (Jobs 48 & 49).
	ensure_amphitheatres_populated(world_state, year, rng)
	var econ := _tick_living_amphitheatres(world_state, year, quarter, date_lbl, chronicle, rng)
	bouts_simulated += int(econ.get("bouts_fought", 0))
	for i in ludi.size():
		_ensure_rival_ludus_fields(ludi[i], i, rng)
		if quarter == 1:
			ludi[i]["lanista_age"] = int(ludi[i].get("lanista_age", 38)) + 1

	# 5. Trim chronicle to MAX_CHRONICLE_ENTRIES.
	while chronicle.size() > MAX_CHRONICLE_ENTRIES:
		chronicle.remove_at(0)

	world_state["ai_gladiators"] = alive_pool
	world_state["rival_ludi"] = ludi
	world_state["chronicle"] = chronicle
	world_state["next_id"] = next_id
	world_state["last_quarter_economy"] = econ
	return {
		"historical_events": new_events,
		"bouts_simulated": bouts_simulated,
		"active_munera_count": munera.size(),
		"economy": econ,
	}


## Job 47: repairs missing, generic or legacy names in a saved living world.
## Returns a mapping of renamed schools so the career can update its references.
static func backfill_world_names(ws: Dictionary, year: int, reserved: Array = []) -> Dictionary:
	var renamed := {}
	var defaults: Array = RN.rival_schools(year)
	var raw_ludi = ws.get("rival_ludi", [])
	var ludi: Array = raw_ludi if raw_ludi is Array else []
	if ludi.is_empty():
		ludi = defaults.duplicate(true)
	var used_schools: Array = []
	var used_lanistae: Array = []

	# First reserve every valid, already-unique name so repairs never steal one.
	var keep_school: Array = []
	var keep_lanista: Array = []
	for i in ludi.size():
		if not (ludi[i] is Dictionary):
			ludi[i] = {}
		var r: Dictionary = ludi[i]
		var sn := RN.clean(r.get("name", ""))
		var ln := RN.clean(r.get("lanista", ""))
		var ok_s: bool = not RN.is_generic_school(sn) and not RN.contains_name(used_schools, sn)
		var ok_l: bool = not RN.is_generic_lanista(ln) and not RN.contains_name(used_lanistae, ln)
		# Vesuvius destroyed Pompeii in AD 79; its surviving school moves to Puteoli.
		if ok_s and year >= 80 and sn == "Ludus Pompeiensis — Pompeii":
			ok_s = false
		keep_school.append(ok_s)
		keep_lanista.append(ok_l)
		if ok_s:
			used_schools.append(sn)
		if ok_l:
			used_lanistae.append(ln)

	for i in ludi.size():
		var r: Dictionary = ludi[i]
		var old_sn := RN.clean(r.get("name", ""))
		var old_ln := RN.clean(r.get("lanista", ""))
		var idx := int(RN.LEGACY_SCHOOLS.get(old_sn, i))
		var preferred: Dictionary = defaults[posmod(idx, defaults.size())]
		var region := RN.clean(r.get("region", ""))
		if region.is_empty():
			region = str(preferred["region"])
			r["region"] = region

		if not bool(keep_school[i]):
			var choice: Dictionary = {}
			if year >= 80 and old_sn == "Ludus Pompeiensis — Pompeii":
				if not RN.contains_name(used_schools, "Ludus Celsini — Puteoli"):
					choice = RN.school("Ludus Celsini — Puteoli", "Numerius Popidius Celsinus", "Puteoli", "Italy")
			if choice.is_empty() and not RN.contains_name(used_schools, str(preferred["name"])):
				var pref_owner := str(preferred["lanista"])
				if (bool(keep_lanista[i]) and old_ln == pref_owner) or (not bool(keep_lanista[i]) and not RN.contains_name(used_lanistae, pref_owner)):
					choice = preferred.duplicate(true)
			if choice.is_empty():
				if bool(keep_lanista[i]):
					var city := RN.clean(r.get("city", ""))
					if city.is_empty():
						city = str(preferred["city"])
					var candidate: String = RN.school_for_lanista(old_ln, city)
					if not RN.contains_name(used_schools, candidate):
						choice = RN.school(candidate, old_ln, city, region)
				if choice.is_empty():
					choice = RN.alternative_school(year, used_schools, used_lanistae, region)
			r["name"] = str(choice["name"])
			r["city"] = str(choice["city"])
			used_schools.append(str(r["name"]))
			if not bool(keep_lanista[i]):
				var co := str(choice["lanista"])
				if RN.contains_name(used_lanistae, co):
					co = RN.lanista("rival:%d" % i, used_lanistae)
				r["lanista"] = co
				used_lanistae.append(co)
				keep_lanista[i] = true
			if not old_sn.is_empty():
				renamed[old_sn] = str(r["name"])
		elif not bool(keep_lanista[i]):
			var owner := ""
			for candidate_school in defaults + RN.alternative_schools(year):
				if str(candidate_school["name"]) == old_sn:
					owner = str(candidate_school["lanista"])
					break
			if owner.is_empty() or RN.contains_name(used_lanistae, owner):
				owner = RN.lanista("rival:%d:%s" % [i, old_sn], used_lanistae)
			r["lanista"] = owner
			used_lanistae.append(owner)
		if RN.clean(r.get("city", "")).is_empty():
			r["city"] = city_of_school(str(r["name"]))
		if not r.has("renown"):
			r["renown"] = int(preferred["renown"])
		if not r.has("funds"):
			r["funds"] = int(preferred["funds"])
		if not r.has("shows_supplied"):
			r["shows_supplied"] = int(preferred["shows_supplied"])

	var raw_pool = ws.get("ai_gladiators", [])
	var pool: Array = raw_pool if raw_pool is Array else []
	var used: Array = reserved.duplicate()
	var keep: Array = []
	for i in pool.size():
		if not (pool[i] is Dictionary):
			keep.append(true)
			continue
		var f: Dictionary = pool[i]
		var fn := RN.clean(f.get("name", ""))
		var alive := bool(f.get("alive", true)) and bool(f.get("available", true))
		var ok: bool = not RN.is_generic_fighter(fn)
		if ok and alive and RN.contains_name(used, fn):
			ok = false
		keep.append(ok)
		if ok and alive:
			used.append(fn)

	for i in pool.size():
		if not (pool[i] is Dictionary):
			continue
		var f: Dictionary = pool[i]
		if not bool(keep[i]):
			f["name"] = RN.gladiator("market:%s:%d" % [str(f.get("id", i)), i], used)
			used.append(str(f["name"]))
		var fl := RN.clean(f.get("ludus", ""))
		if renamed.has(fl):
			fl = str(renamed[fl])
		var matched: Dictionary = {}
		for r in ludi:
			if str(r["name"]) == fl:
				matched = r
				break
		if matched.is_empty() and (RN.is_generic_school(fl) or fl.is_empty()):
			matched = ludi[posmod(i, ludi.size())]
			fl = str(matched["name"])
		f["ludus"] = fl
		if not matched.is_empty():
			f["lanista"] = str(matched["lanista"])
		elif RN.is_generic_lanista(f.get("lanista", "")):
			f["lanista"] = RN.lanista("market-lanista:" + fl)

	ws["rival_ludi"] = ludi
	ws["ai_gladiators"] = pool
	return renamed


static func city_of_school(school_name: String) -> String:
	var parts := school_name.split(" — ")
	if parts.size() > 1:
		return str(parts[parts.size() - 1])
	if school_name in ["Ludus Magnus", "Ludus Dacicus", "Ludus Matutinus", "Ludus Gallicus"]:
		return "Roma"
	return "Capua"


## School supplying fighters to a regional munus.
static func supplier_for_munus(m: Dictionary, ludi: Array, index: int = 0) -> Dictionary:
	if ludi.is_empty():
		return {}
	var region := str(m.get("region", ""))
	var matching: Array = []
	for r in ludi:
		if r is Dictionary and str(r.get("region", "")) == region:
			matching.append(r)
	if not matching.is_empty():
		return matching[posmod(index, matching.size())]
	return ludi[posmod(index, ludi.size())]


static func _fmt_year(y: int) -> String:
	if y < 0:
		return "%d BC" % absi(y)
	return "AD %d" % maxi(1, y)

# ---------------------------------------------------------------------------
# Jobs 48 & 49: Talent, Facility Progression & 45-Amphitheatre Living World
# ---------------------------------------------------------------------------

## ASSUMED bell-curved individual training talent in [0.65, 1.45].
static func roll_talent(rng: RandomNumberGenerator) -> float:
	var t := TALENT_MIN + (rng.randf() + rng.randf()) * ((TALENT_MAX - TALENT_MIN) * 0.5)
	return float("%.2f" % clampf(t, TALENT_MIN, TALENT_MAX))


static func deterministic_talent(seed_key: String) -> float:
	var h := RN.stable_hash(seed_key)
	var a := float(posmod(h, 1000)) / 1000.0
	var b := float(posmod(int(h / 1000) + 37, 1000)) / 1000.0
	var t := TALENT_MIN + (a + b) * ((TALENT_MAX - TALENT_MIN) * 0.5)
	return float("%.2f" % clampf(t, TALENT_MIN, TALENT_MAX))


static func talent_label(t: float) -> String:
	if t >= 1.25:
		return "Prodigy"
	if t >= 1.08:
		return "Gifted"
	if t >= 0.88:
		return "Solid"
	return "Modest"


## ASSUMED age-based training growth curve: young fighters grow faster, veterans plateau.
static func growth_age_factor(age: int) -> float:
	if age <= 24:
		return 1.15
	if age <= 32:
		return 1.00
	if age <= 38:
		return 0.70
	return 0.40


static func ludus_tier_name(tier: int) -> String:
	return FACILITY_LUDUS_NAMES[clampi(tier, 0, FACILITY_LUDUS_NAMES.size() - 1)]


static func infirmary_tier_name(tier: int) -> String:
	return FACILITY_INFIRMARY_NAMES[clampi(tier, 0, FACILITY_INFIRMARY_NAMES.size() - 1)]


static func armoury_tier_name(tier: int) -> String:
	return FACILITY_ARMOURY_NAMES[clampi(tier, 0, FACILITY_ARMOURY_NAMES.size() - 1)]


static func tools_tier_name(tier: int) -> String:
	return FACILITY_TOOLS_NAMES[clampi(tier, 0, FACILITY_TOOLS_NAMES.size() - 1)]


static func facility_summary_badges(ludus_dict: Dictionary) -> String:
	var lt := clampi(int(ludus_dict.get("ludus_tier", 0)), 0, FACILITY_LUDUS_NAMES.size() - 1)
	var it := clampi(int(ludus_dict.get("infirmary_tier", 0)), 0, FACILITY_INFIRMARY_NAMES.size() - 1)
	var tt := clampi(int(ludus_dict.get("training_tools_tier", 0)), 0, FACILITY_TOOLS_NAMES.size() - 1)
	return "%s · %s · %s" % [ludus_tier_name(lt), infirmary_tier_name(it), tools_tier_name(tt)]


static func _ensure_rival_ludus_fields(r: Dictionary, idx: int, rng: RandomNumberGenerator) -> void:
	if not r.has("lanista_age"):
		r["lanista_age"] = 34 + posmod(idx * 5 + RN.stable_hash(str(r.get("lanista", ""))), 18)
	if not r.has("talent"):
		r["talent"] = roll_talent(rng) if rng != null else deterministic_talent("rival:" + str(r.get("name", idx)))
	if not r.has("ludus_tier"):
		var lt := 1 if idx < 2 else 0
		r["ludus_tier"] = lt
		r["has_ludus"] = lt >= 1
	if not r.has("infirmary_tier"):
		var it := 1 if idx == 0 else 0
		r["infirmary_tier"] = it
		r["has_infirmary"] = it >= 1
	if not r.has("armoury_tier"):
		r["armoury_tier"] = 1 if idx == 0 else 0
	if not r.has("training_tools_tier"):
		r["training_tools_tier"] = 1 if idx == 0 else 0


static func _venue_size_tier(capacity_num: int) -> int:
	## 0 = small (< 12k), 1 = medium (12k-24.9k), 2 = major (>= 25k). ASSUMED.
	if capacity_num >= 25000:
		return 2
	if capacity_num >= 12000:
		return 1
	return 0


static func _venue_city_name(data: Dictionary) -> String:
	var loc := str(data.get("location", ""))
	if not loc.is_empty():
		var parts := loc.split(",")
		var first := str(parts[0]).strip_edges()
		var paren := first.find(" (")
		if paren > 0:
			first = first.substr(0, paren)
		if not first.is_empty():
			return first
	return str(data.get("name", "Roma"))


static func _compute_market_value(f: Dictionary) -> int:
	var avg_stat := (float(f.get("skill", 40.0)) + float(f.get("strength", 40.0)) + float(f.get("endurance", 40.0))) / 3.0
	var val := int(round(avg_stat * 0.75 + float(int(f.get("fame", 0))) * 0.35 + float(f.get("talent", 1.0)) * 18.0))
	return clampi(val, 22, 260)


static func _compute_fighter_tier(f: Dictionary) -> int:
	var avg_stat := (float(f.get("skill", 40.0)) + float(f.get("strength", 40.0)) + float(f.get("endurance", 40.0))) / 3.0
	var score := avg_stat + float(int(f.get("wins", 0))) * 2.5
	if score >= 82.0:
		return 4
	if score >= 68.0:
		return 3
	if score >= 54.0:
		return 2
	if score >= 42.0:
		return 1
	return 0


static func _make_world_fighter(
	fighter_id: int,
	arena_id: String,
	ludus_id: String,
	ludus_name: String,
	lanista_name: String,
	size_tier: int,
	used_fighters: Array,
	rng: RandomNumberGenerator,
	young_recruit: bool = false
) -> Dictionary:
	var fname := RN.gladiator("wf:%s:%d" % [arena_id, fighter_id], used_fighters)
	used_fighters.append(fname)
	var kind: int = int(Fighter.CLASS_ORDER[rng.randi_range(0, Fighter.CLASS_ORDER.size() - 1)])
	var age := rng.randi_range(18, 22) if young_recruit else rng.randi_range(18, 32)
	var is_free := (not young_recruit) and (rng.randf() < (0.22 + float(size_tier) * 0.06))
	var talent := roll_talent(rng)
	var base := (30.0 if young_recruit else 36.0) + float(size_tier) * 5.0 + float(maxi(0, age - 20)) * 0.8
	var skill_v := snappedf(clampf(base + rng.randf_range(-6.0, 8.0), 18.0, 88.0), 0.1)
	var str_v := snappedf(clampf(base + rng.randf_range(-6.0, 8.0), 18.0, 88.0), 0.1)
	var end_v := snappedf(clampf(base + rng.randf_range(-6.0, 8.0), 18.0, 88.0), 0.1)
	var brav_v := snappedf(clampf(42.0 + float(size_tier) * 5.0 + rng.randf_range(-10.0, 14.0), 20.0, 92.0), 0.1)
	var w := 0 if young_recruit else rng.randi_range(0, 2 + size_tier * 2)
	var l := 0 if young_recruit else rng.randi_range(0, 2)
	var fame := w * 10 + (15 if is_free else 0)
	var f := {
		"id": fighter_id,
		"name": fname,
		"age": age,
		"status": "free" if is_free else "slave",
		"kind": kind,
		"skill": skill_v,
		"strength": str_v,
		"endurance": end_v,
		"bravery": brav_v,
		"hp": 100.0,
		"max_hp": 100.0,
		"fame": fame,
		"wins": w,
		"losses": l,
		"injuries": 0,
		"talent": talent,
		"talent_label": talent_label(talent),
		"peculium": rng.randi_range(4, 14) if young_recruit else rng.randi_range(8, 25 + size_tier * 18),
		"alive": true,
		"ludus_id": ludus_id,
		"ludus": ludus_name,
		"lanista": lanista_name,
		"arena_id": arena_id,
	}
	f["tier"] = _compute_fighter_tier(f)
	f["market_value"] = _compute_market_value(f)
	return f


## Ensures all 45 historical amphitheatres are populated with named politicians,
## lanistae, schools (with tiered facilities), and slaves/free gladiators.
## Safe to call on legacy saves to backfill the living world.
static func ensure_amphitheatres_populated(
	world_state: Dictionary,
	year: int,
	rng: RandomNumberGenerator
) -> void:
	var existing = world_state.get("amphitheatres", {})
	if existing is Dictionary and (existing as Dictionary).size() >= HistoricalData.AMPHITHEATRE_ORDER.size():
		if not world_state.has("world_quarters_for_age"):
			world_state["world_quarters_for_age"] = 0
		return

	var local_rng := rng
	if local_rng == null:
		local_rng = RandomNumberGenerator.new()
		local_rng.seed = 80080 + absi(year)

	var amphs: Dictionary = {}
	var used_politicians: Array = []
	var used_lanistae: Array = []
	var used_schools: Array = []
	var used_fighters: Array = []
	var reserved = world_state.get("reserved_names", [])
	if reserved is Array:
		used_fighters.append_array(reserved)
	for af in world_state.get("ai_gladiators", []):
		if af is Dictionary:
			used_fighters.append(str(af.get("name", "")))

	var next_actor_id := int(world_state.get("next_world_actor_id", 1000))
	var venue_idx := 0
	for arena_id in HistoricalData.AMPHITHEATRE_ORDER:
		var data := HistoricalData.get_amphitheatre(arena_id)
		var region := str(data.get("region", "Italy"))
		var city := _venue_city_name(data)
		var cap := int(data.get("capacity_num", 10000))
		var size_tier := _venue_size_tier(cap)

		# 1. Politicians (editores / magistrates / senators)
		var pol_count := 1 if size_tier == 0 else (2 if size_tier == 1 else (3 if arena_id in ["colosseum", "capua", "puteoli", "verona"] else 2))
		var role_pool: Array[String] = POLITICIAN_ROLES_SMALL if size_tier == 0 else (POLITICIAN_ROLES_MEDIUM if size_tier == 1 else POLITICIAN_ROLES_MAJOR)
		var politicians: Array = []
		for pi in pol_count:
			var pname := RN.politician("pol:%s:%d:%d" % [arena_id, pi, year], used_politicians)
			used_politicians.append(pname)
			var ptalent := snappedf(clampf(0.75 + local_rng.randf() * 0.60, 0.75, 1.35), 0.01)
			var base_treasury := (180 if size_tier == 0 else (340 if size_tier == 1 else 620)) + local_rng.randi_range(-30, 140)
			var base_income := (55 if size_tier == 0 else (95 if size_tier == 1 else 165)) + local_rng.randi_range(-10, 35)
			politicians.append({
				"id": next_actor_id,
				"name": pname,
				"age": local_rng.randi_range(28, 56),
				"role": role_pool[(venue_idx + pi) % role_pool.size()],
				"arena_id": arena_id,
				"treasury": base_treasury,
				"income_per_quarter": base_income,
				"popularity": local_rng.randi_range(38, 76),
				"faction": POLITICIAN_FACTIONS[local_rng.randi_range(0, POLITICIAN_FACTIONS.size() - 1)],
				"games_hosted": local_rng.randi_range(0, 2 + size_tier * 2),
				"talent": ptalent,
				"talent_label": talent_label(ptalent),
			})
			next_actor_id += 1

		# 2. Lanistae & Schools (not every lanista starts with a full ludus or infirmary!)
		var ludi_count := 1 if size_tier == 0 else (2 if size_tier == 2 or (size_tier == 1 and venue_idx % 2 == 0) else 1)
		var venue_ludi: Array = []
		for li in ludi_count:
			var lname := RN.lanista("wlan:%s:%d:%d" % [arena_id, li, year], used_lanistae)
			used_lanistae.append(lname)
			var sname := ""
			if arena_id == "colosseum" and li == 0 and year >= 80 and not RN.contains_name(used_schools, "Ludus Magnus"):
				sname = "Ludus Magnus"
			elif arena_id == "colosseum" and li == 1 and year >= 80 and not RN.contains_name(used_schools, "Ludus Matutinus"):
				sname = "Ludus Matutinus"
			else:
				sname = RN.school_for_city(lname, city, used_schools)
			used_schools.append(sname)

			# Small venues and second schools start without a full ludus or infirmary (tier 0).
			var l_tier := 0
			var inf_tier := 0
			var arm_tier := 0
			var tools_tier := 0
			if arena_id == "colosseum" and li == 0:
				l_tier = 3
				inf_tier = 2
				arm_tier = 2
				tools_tier = 2
			elif size_tier == 2 and li == 0:
				l_tier = 1 if local_rng.randf() < 0.55 else 2
				inf_tier = 1 if local_rng.randf() < 0.65 else 0
				arm_tier = 1 if l_tier >= 2 else 0
				tools_tier = 1 if l_tier >= 1 else 0
			elif size_tier == 1 and li == 0:
				l_tier = 1 if local_rng.randf() < 0.45 else 0
				inf_tier = 1 if (l_tier >= 1 and local_rng.randf() < 0.40) else 0
				tools_tier = 1 if l_tier >= 1 and local_rng.randf() < 0.40 else 0
			# All size_tier == 0 and all li > 0 start at l_tier == 0 (Rented Yard) & inf_tier == 0 (Outside Medicus)!

			var ludus_id := "%s_l%d" % [arena_id, li]
			var ltalent := snappedf(clampf(0.70 + local_rng.randf() * 0.70, 0.70, 1.40), 0.01)
			var start_treasury := (95 if l_tier == 0 else (165 if l_tier == 1 else 280)) + local_rng.randi_range(0, 65)
			var target_fighters := 3 if size_tier == 0 else (4 if size_tier == 1 else (5 if li == 0 else 4))
			var fighters: Array = []
			for fi in target_fighters:
				var wf := _make_world_fighter(next_actor_id, arena_id, ludus_id, sname, lname, size_tier, used_fighters, local_rng, false)
				fighters.append(wf)
				next_actor_id += 1

			venue_ludi.append({
				"id": ludus_id,
				"name": sname,
				"lanista": lname,
				"lanista_age": local_rng.randi_range(30, 54),
				"arena_id": arena_id,
				"city": city,
				"region": region,
				"treasury": start_treasury,
				"reputation": 35 + size_tier * 14 + l_tier * 8 + local_rng.randi_range(-6, 10),
				"talent": ltalent,
				"talent_label": talent_label(ltalent),
				"ludus_tier": l_tier,
				"has_ludus": l_tier >= 1,
				"infirmary_tier": inf_tier,
				"has_infirmary": inf_tier >= 1,
				"armoury_tier": arm_tier,
				"training_tools_tier": tools_tier,
				"shows_supplied": local_rng.randi_range(0, 2 + size_tier * 2),
				"fighters": fighters,
			})

		amphs[arena_id] = {
			"arena_id": arena_id,
			"name": str(data.get("name", arena_id)),
			"region": region,
			"city": city,
			"capacity_num": cap,
			"size_tier": size_tier,
			"politicians": politicians,
			"ludi": venue_ludi,
		}
		venue_idx += 1

	world_state["amphitheatres"] = amphs
	world_state["next_world_actor_id"] = next_actor_id
	if not world_state.has("world_quarters_for_age"):
		world_state["world_quarters_for_age"] = 0


## Quarterly simulation of all 45 amphitheatres: politician budgets & munera
## sponsorship, real denarii transfers, AI bouts with missio/iugula verdicts,
## talent-scaled training, upkeep, infirmary healing, facility progression,
## aging, and named slave replenishment.
static func _tick_living_amphitheatres(
	world_state: Dictionary,
	year: int,
	quarter: int,
	date_lbl: String,
	chronicle: Array,
	rng: RandomNumberGenerator
) -> Dictionary:
	var amphs: Dictionary = world_state.get("amphitheatres", {})
	var next_actor_id := int(world_state.get("next_world_actor_id", 2000))
	var q_age := int(world_state.get("world_quarters_for_age", 0)) + 1
	var age_tick := false
	if q_age >= 4:
		q_age -= 4
		age_tick = true
	world_state["world_quarters_for_age"] = q_age

	var used_fighters: Array = []
	var used_lanistae: Array = []
	var used_politicians: Array = []
	for aid in amphs.keys():
		var v: Dictionary = amphs[aid]
		for p in v.get("politicians", []):
			if p is Dictionary:
				used_politicians.append(str(p.get("name", "")))
		for l in v.get("ludi", []):
			if l is Dictionary:
				used_lanistae.append(str(l.get("lanista", "")))
				for f in l.get("fighters", []):
					if f is Dictionary and bool(f.get("alive", true)):
						used_fighters.append(str(f.get("name", "")))

	var munera_held := 0
	var bouts_fought := 0
	var deaths := 0
	var facility_upgrades := 0
	var recruits_bought := 0
	var d_pol_to_lanista := 0
	var d_to_fighters := 0
	var d_upkeep_medicus := 0
	var d_facility_upgrades := 0
	var d_recruiting := 0
	var notable_events: Array[String] = []

	for arena_id in HistoricalData.AMPHITHEATRE_ORDER:
		if not amphs.has(arena_id):
			continue
		var venue: Dictionary = amphs[arena_id]
		var size_tier := int(venue.get("size_tier", 0))
		var region := str(venue.get("region", "Italy"))
		var politicians: Array = venue.get("politicians", [])
		var venue_ludi: Array = venue.get("ludi", [])

		# 1. Age & succession every 4 quarters.
		if age_tick:
			for p in politicians:
				p["age"] = int(p.get("age", 38)) + 1
				if int(p["age"]) > 68:
					# Successor inherits estate and civic seat.
					var new_p := RN.politician("pol_succ:%s:%d" % [arena_id, next_actor_id], used_politicians)
					used_politicians.append(new_p)
					next_actor_id += 1
					p["name"] = new_p
					p["age"] = rng.randi_range(30, 42)
					p["games_hosted"] = 0
					p["popularity"] = clampi(int(p.get("popularity", 50)) - 10, 30, 70)
			for l in venue_ludi:
				l["lanista_age"] = int(l.get("lanista_age", 38)) + 1
				if int(l["lanista_age"]) > 68:
					var new_l := RN.lanista("lan_succ:%s:%d" % [arena_id, next_actor_id], used_lanistae)
					used_lanistae.append(new_l)
					next_actor_id += 1
					l["lanista"] = new_l
					l["lanista_age"] = rng.randi_range(30, 42)
				for f in l.get("fighters", []):
					if not bool(f.get("alive", true)):
						continue
					f["age"] = int(f.get("age", 22)) + 1
					if int(f["age"]) >= AI_RETIRE_AGE and rng.randf() < 0.35:
						f["alive"] = false
						f["retired"] = true

		# 2. Politician quarterly civic/estate income & munera sponsorship.
		var sponsor: Dictionary = {}
		var best_treasury := -1
		for p in politicians:
			var inc := int(round(float(int(p.get("income_per_quarter", 60))) * (0.80 + 0.30 * float(p.get("talent", 1.0)))))
			p["treasury"] = int(p.get("treasury", 0)) + maxi(15, inc)
			if int(p["treasury"]) > best_treasury:
				best_treasury = int(p["treasury"])
				sponsor = p

		var q_map: Dictionary = REGIONAL_QUARTER_FESTIVALS.get(region, {})
		var is_festival := q_map.has(quarter)
		var min_show_cost := 90 if size_tier == 0 else (150 if size_tier == 1 else 230)  ## ASSUMED
		var host_show := (not sponsor.is_empty()) and int(sponsor.get("treasury", 0)) >= min_show_cost and (is_festival or rng.randf() < 0.45)

		if host_show:
			# Collect healthy fighters from this venue's ludi.
			var eligible: Array = []
			for l in venue_ludi:
				for f in l.get("fighters", []):
					if bool(f.get("alive", true)) and float(f.get("hp", 100.0)) >= 50.0:
						eligible.append({"fighter": f, "ludus": l})
			if eligible.size() >= 2:
				munera_held += 1
				var max_bouts := 1 if size_tier == 0 else (2 if size_tier == 1 else 3)
				var num_bouts := mini(max_bouts, int(eligible.size() / 2))
				var app_fee := 22 if size_tier == 0 else (34 if size_tier == 1 else 52)   ## ASSUMED appearance fee per fighter
				var win_purse := 18 if size_tier == 0 else (28 if size_tier == 1 else 42) ## ASSUMED winner purse
				for _bi in num_bouts:
					if eligible.size() < 2 or int(sponsor.get("treasury", 0)) < (app_fee * 2 + win_purse):
						break
					var ia := rng.randi_range(0, eligible.size() - 1)
					var entry_a: Dictionary = eligible[ia]
					eligible.remove_at(ia)
					var ib := rng.randi_range(0, eligible.size() - 1)
					var entry_b: Dictionary = eligible[ib]
					eligible.remove_at(ib)

					var fa: Dictionary = entry_a["fighter"]
					var la: Dictionary = entry_a["ludus"]
					var fb: Dictionary = entry_b["fighter"]
					var lb: Dictionary = entry_b["ludus"]

					# Real denarii transfer: politician -> lanistae (appearance fees)
					sponsor["treasury"] = int(sponsor["treasury"]) - (app_fee * 2 + win_purse)
					la["treasury"] = int(la.get("treasury", 0)) + app_fee
					lb["treasury"] = int(lb.get("treasury", 0)) + app_fee
					d_pol_to_lanista += app_fee * 2

					# Resolve bout from real fighter stats & armoury tier.
					var pow_a := float(fa.get("skill", 40.0)) * 0.40 + float(fa.get("strength", 40.0)) * 0.30 						+ float(fa.get("endurance", 40.0)) * 0.20 + float(fa.get("bravery", 45.0)) * 0.10 						+ float(int(la.get("armoury_tier", 0))) * 3.0 + rng.randf_range(-10.0, 10.0)
					var pow_b := float(fb.get("skill", 40.0)) * 0.40 + float(fb.get("strength", 40.0)) * 0.30 						+ float(fb.get("endurance", 40.0)) * 0.20 + float(fb.get("bravery", 45.0)) * 0.10 						+ float(int(lb.get("armoury_tier", 0))) * 3.0 + rng.randf_range(-10.0, 10.0)

					var win_f: Dictionary = fa if pow_a >= pow_b else fb
					var win_l: Dictionary = la if pow_a >= pow_b else lb
					var los_f: Dictionary = fb if pow_a >= pow_b else fa
					var los_l: Dictionary = lb if pow_a >= pow_b else la

					win_f["wins"] = int(win_f.get("wins", 0)) + 1
					win_f["fame"] = int(win_f.get("fame", 0)) + 12 + size_tier * 4
					win_f["hp"] = clampf(float(win_f.get("hp", 100.0)) - rng.randf_range(6.0, 18.0), 30.0, 100.0)
					win_l["shows_supplied"] = int(win_l.get("shows_supplied", 0)) + 1
					win_l["reputation"] = clampi(int(win_l.get("reputation", 50)) + 2, 10, 100)

					# Purse split: free gladiator keeps 100%, slave keeps 20% peculium (Meijer), 80% to lanista.
					if str(win_f.get("status", "slave")) == "free":
						win_f["peculium"] = int(win_f.get("peculium", 0)) + win_purse
						d_to_fighters += win_purse
					else:
						var slave_share := maxi(2, int(round(float(win_purse) * 0.20)))
						var lan_share := win_purse - slave_share
						win_f["peculium"] = int(win_f.get("peculium", 0)) + slave_share
						win_l["treasury"] = int(win_l.get("treasury", 0)) + lan_share
						d_to_fighters += slave_share
						d_pol_to_lanista += lan_share

					# Loser outcome & real missio / iugula verdict roll (FactionsRituals).
					los_f["losses"] = int(los_f.get("losses", 0)) + 1
					los_l["shows_supplied"] = int(los_l.get("shows_supplied", 0)) + 1
					var verdict := FactionsRituals.roll_opponent_verdict(
						clampf(float(los_f.get("bravery", 45.0)) / 100.0, 0.0, 1.0),
						0.0,
						rng.randf()
					)
					if verdict == "iugula":
						los_f["alive"] = false
						los_f["hp"] = 0.0
						deaths += 1
						# Historical rental indemnity: sponsor compensates lanista for a slain fighter (ASSUMED).
						var indemnity := mini(int(sponsor.get("treasury", 0)), 30 + size_tier * 12)
						if indemnity > 0:
							sponsor["treasury"] = int(sponsor["treasury"]) - indemnity
							los_l["treasury"] = int(los_l.get("treasury", 0)) + indemnity
							d_pol_to_lanista += indemnity
					else:
						los_f["hp"] = clampf(float(los_f.get("hp", 100.0)) - rng.randf_range(22.0, 46.0), 15.0, 85.0)
						los_f["injuries"] = mini(3, int(los_f.get("injuries", 0)) + 1)
					bouts_fought += 1

				sponsor["games_hosted"] = int(sponsor.get("games_hosted", 0)) + 1
				sponsor["popularity"] = clampi(int(sponsor.get("popularity", 50)) + 4 + size_tier, 10, 100)

		# 3. Training (individual talent + age curve + facility tools), upkeep, infirmary, upgrades & replenishment.
		var target_fighters := 3 if size_tier == 0 else (4 if size_tier == 1 else 4)
		for l in venue_ludi:
			var l_tier := clampi(int(l.get("ludus_tier", 0)), 0, 3)
			var inf_tier := clampi(int(l.get("infirmary_tier", 0)), 0, 2)
			var arm_tier := clampi(int(l.get("armoury_tier", 0)), 0, 2)
			var tools_tier := clampi(int(l.get("training_tools_tier", 0)), 0, 2)
			var fac_mult := (1.0 + 0.10 * float(l_tier)) * FACILITY_TOOLS_MULT[tools_tier]  ## ASSUMED

			var living: Array = []
			for f in l.get("fighters", []):
				if not bool(f.get("alive", true)):
					continue
				# Train surviving fighters across skill, strength, endurance.
				var t := float(f.get("talent", 1.0))
				var age_f := growth_age_factor(int(f.get("age", 22)))
				var d_skl := snappedf(1.25 * t * age_f * fac_mult, 0.1)  ## ASSUMED
				var d_str := snappedf(1.05 * t * age_f * fac_mult, 0.1)  ## ASSUMED
				var d_end := snappedf(1.05 * t * age_f * fac_mult, 0.1)  ## ASSUMED
				if int(f.get("age", 22)) >= 38:
					d_end = -0.4  ## ASSUMED gentle physical taper for aging veterans.
				f["skill"] = snappedf(clampf(float(f.get("skill", 40.0)) + d_skl, 10.0, 99.0), 0.1)
				f["strength"] = snappedf(clampf(float(f.get("strength", 40.0)) + d_str, 10.0, 99.0), 0.1)
				f["endurance"] = snappedf(clampf(float(f.get("endurance", 40.0)) + d_end, 10.0, 99.0), 0.1)
				f["tier"] = _compute_fighter_tier(f)
				f["market_value"] = _compute_market_value(f)

				# Infirmary / outside medicus healing.
				if float(f.get("hp", 100.0)) < 95.0 or int(f.get("injuries", 0)) > 0:
					var med_cost := FACILITY_INFIRMARY_HEAL_COST[inf_tier]
					var paid := mini(int(l.get("treasury", 0)), med_cost)
					if paid > 0:
						l["treasury"] = int(l.get("treasury", 0)) - paid
						d_upkeep_medicus += paid
					var heal_amt := 32.0 if inf_tier == 0 else (48.0 if inf_tier == 1 else 65.0)  ## ASSUMED
					f["hp"] = clampf(float(f.get("hp", 100.0)) + heal_amt, 10.0, 100.0)
					f["injuries"] = maxi(0, int(f.get("injuries", 0)) - 1)
				living.append(f)

			# Quarterly food & quarters upkeep (rented yard costs a rent fee too).
			var upkeep := living.size() * 5 + (8 if l_tier == 0 else l_tier * 4)  ## ASSUMED
			var upkeep_paid := mini(int(l.get("treasury", 0)), upkeep)
			l["treasury"] = int(l.get("treasury", 0)) - upkeep_paid
			d_upkeep_medicus += upkeep_paid

			# Facility progression: profitable lanistae unlock/upgrade their own ludus, infirmary, tools & armoury!
			var reserve := 45  ## ASSUMED operating cash reserve before capital upgrade.
			var upgraded_label := ""
			if l_tier == 0 and int(l.get("treasury", 0)) >= FACILITY_LUDUS_COSTS[1] + reserve:
				l["treasury"] = int(l["treasury"]) - FACILITY_LUDUS_COSTS[1]
				l["ludus_tier"] = 1
				l["has_ludus"] = true
				d_facility_upgrades += FACILITY_LUDUS_COSTS[1]
				facility_upgrades += 1
				upgraded_label = "built a Basic Ludus"
			elif inf_tier == 0 and int(l.get("treasury", 0)) >= FACILITY_INFIRMARY_COSTS[1] + reserve:
				l["treasury"] = int(l["treasury"]) - FACILITY_INFIRMARY_COSTS[1]
				l["infirmary_tier"] = 1
				l["has_infirmary"] = true
				d_facility_upgrades += FACILITY_INFIRMARY_COSTS[1]
				facility_upgrades += 1
				upgraded_label = "opened a Valetudinarium (Infirmary)"
			elif tools_tier < 2 and int(l.get("treasury", 0)) >= FACILITY_TOOLS_COSTS[tools_tier + 1] + reserve:
				var c_tools := FACILITY_TOOLS_COSTS[tools_tier + 1]
				l["treasury"] = int(l["treasury"]) - c_tools
				l["training_tools_tier"] = tools_tier + 1
				d_facility_upgrades += c_tools
				facility_upgrades += 1
				upgraded_label = "upgraded to %s" % tools_tier_name(tools_tier + 1)
			elif arm_tier < 2 and int(l.get("treasury", 0)) >= FACILITY_ARMOURY_COSTS[arm_tier + 1] + reserve:
				var c_arm := FACILITY_ARMOURY_COSTS[arm_tier + 1]
				l["treasury"] = int(l["treasury"]) - c_arm
				l["armoury_tier"] = arm_tier + 1
				d_facility_upgrades += c_arm
				facility_upgrades += 1
				upgraded_label = "expanded to %s" % armoury_tier_name(arm_tier + 1)
			elif l_tier < 3 and int(l.get("treasury", 0)) >= FACILITY_LUDUS_COSTS[l_tier + 1] + reserve:
				var c_lud := FACILITY_LUDUS_COSTS[l_tier + 1]
				l["treasury"] = int(l["treasury"]) - c_lud
				l["ludus_tier"] = l_tier + 1
				l["has_ludus"] = true
				d_facility_upgrades += c_lud
				facility_upgrades += 1
				upgraded_label = "expanded to %s" % ludus_tier_name(l_tier + 1)
			elif inf_tier < 2 and int(l.get("treasury", 0)) >= FACILITY_INFIRMARY_COSTS[inf_tier + 1] + reserve:
				var c_inf := FACILITY_INFIRMARY_COSTS[inf_tier + 1]
				l["treasury"] = int(l["treasury"]) - c_inf
				l["infirmary_tier"] = inf_tier + 1
				l["has_infirmary"] = true
				d_facility_upgrades += c_inf
				facility_upgrades += 1
				upgraded_label = "staffed a full Valetudinarium"
			if not upgraded_label.is_empty() and notable_events.size() < 2:
				notable_events.append("%s (%s) %s." % [str(l["lanista"]), str(venue["name"]), upgraded_label])

			# Replenish dead/retired fighters with named young slaves so all 45 venues stay populated.
			var max_cap := FACILITY_LUDUS_ROSTER_CAP[clampi(int(l.get("ludus_tier", 0)), 0, 3)]
			var desired := mini(max_cap, target_fighters)
			while living.size() < desired:
				var rec_cost := 30  ## ASSUMED young slave recruit price.
				if int(l.get("treasury", 0)) >= rec_cost:
					l["treasury"] = int(l["treasury"]) - rec_cost
					d_recruiting += rec_cost
				elif living.size() >= 2:
					break
				else:
					# Local civic patron advances minimal credit so the school stays open.
					d_recruiting += rec_cost
				var nf := _make_world_fighter(
					next_actor_id, arena_id, str(l["id"]), str(l["name"]), str(l["lanista"]),
					size_tier, used_fighters, rng, true
				)
				next_actor_id += 1
				living.append(nf)
				recruits_bought += 1

			l["fighters"] = living

	for note in notable_events:
		chronicle.append({
			"date": date_lbl,
			"kind": "world",
			"text": note,
		})

	world_state["next_world_actor_id"] = next_actor_id
	var totals := world_population_totals(world_state)
	var total_circ := d_pol_to_lanista + d_to_fighters + d_upkeep_medicus + d_facility_upgrades + d_recruiting
	return {
		"year": year,
		"quarter": quarter,
		"date": date_lbl,
		"venues_total": int(totals["venues"]),
		"munera_held": munera_held,
		"bouts_fought": bouts_fought,
		"deaths": deaths,
		"facility_upgrades": facility_upgrades,
		"recruits_bought": recruits_bought,
		"denarii_politician_to_lanista": d_pol_to_lanista,
		"denarii_to_fighters": d_to_fighters,
		"denarii_upkeep_and_medicus": d_upkeep_medicus,
		"denarii_facility_upgrades": d_facility_upgrades,
		"denarii_recruiting": d_recruiting,
		"total_denarii_circulated": total_circ,
		"total_politicians": int(totals["politicians"]),
		"total_ludi": int(totals["ludi"]),
		"total_fighters": int(totals["fighters"]),
	}


static func world_population_totals(world_state: Dictionary) -> Dictionary:
	var amphs: Dictionary = world_state.get("amphitheatres", {})
	var venues := amphs.size()
	var pols := 0
	var ludi := 0
	var fighters := 0
	var slaves := 0
	var free_glads := 0
	var treasury_sum := 0
	for aid in amphs.keys():
		var v: Dictionary = amphs[aid]
		var ps: Array = v.get("politicians", [])
		pols += ps.size()
		for p in ps:
			treasury_sum += int(p.get("treasury", 0))
		var ls: Array = v.get("ludi", [])
		ludi += ls.size()
		for l in ls:
			treasury_sum += int(l.get("treasury", 0))
			for f in l.get("fighters", []):
				if bool(f.get("alive", true)):
					fighters += 1
					treasury_sum += int(f.get("peculium", 0))
					if str(f.get("status", "slave")) == "free":
						free_glads += 1
					else:
						slaves += 1
	return {
		"venues": venues,
		"politicians": pols,
		"ludi": ludi,
		"fighters": fighters,
		"slaves": slaves,
		"free_gladiators": free_glads,
		"total_denarii_held": treasury_sum,
	}

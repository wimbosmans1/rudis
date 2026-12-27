class_name RomanUniverse
extends RefCounted
const RN = preload("res://scripts/roman_names.gd")
const ET = preload("res://scripts/era_trends.gd")
const FE = preload("res://scripts/full_era.gd")
const SF = preload("res://scripts/style_fit.gd")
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
## Fik Meijer, The Gladiators, citing Georges Ville (1st century AD): 19 deaths per
## 100 fights, ~10% risk per gladiator at the start of a fight; ~25% for the loser
## (some fights ended without a decisive loser). 21% is the ASSUMED calibration
## between those figures for a model in which every bout has one loser.
const AI_LOSS_DEATH_CHANCE := 0.21  ## ASSUMED calibration to Meijer/Ville.
const AI_DEATH_BRAVERY_SLOPE := 0.001   ## ASSUMED: brave losers are slightly more likely to be spared.
const AI_DEATH_MIN := 0.17              ## ASSUMED lower bound for a world-bout loser's death chance.
const AI_DEATH_MAX := 0.25              ## ASSUMED upper bound for a world-bout loser's death chance.
## Meijer estimates two or three fights a year. ASSUMED share of a venue's active
## fighters entered in each munus, giving ~2.1 fights per fighter per year.
const AI_SHOW_PARTICIPATION := 0.70  ## ASSUMED
## Meijer: relative numbers are unknown; volunteers increased in the 1st century AD,
## and there were more free gladiators in the provinces than in Rome.
## Exact regional shares below are ASSUMED (~28% free Empire-wide).
const FREE_SHARE_ROME := 0.21           ## ASSUMED
const FREE_SHARE_ITALY := 0.235          ## ASSUMED
const FREE_SHARE_PROVINCES := 0.305      ## ASSUMED
const RECRUIT_STATUS_FEEDBACK := 0.30   ## ASSUMED adjustment toward the regional status mix.
## ASSUMED: new recruits include fewer free men than the active roster, because
## freed slaves re-sign as auctorati and experienced free recruits survive longer.
const RECRUIT_FREE_OFFSET := 0.07       ## ASSUMED
const MANUMISSION_MIN_WINS := 4         ## ASSUMED victories before a slave may earn the rudis.
const MANUMISSION_CHANCE := 0.06        ## ASSUMED annual chance; Meijer: many freed gladiators signed on again as auctorati.
const FREE_CONTRACT_END_CHANCE := 0.05  ## ASSUMED annual chance a free auctoratus leaves after completing his fixed-term contract (Meijer Ch. 2).
## ASSUMED civic funding multiplier for the larger 1st-century AD fight cards.
const CIVIC_FUNDING_MULT: Array[float] = [1.65, 1.35, 1.20]  ## ASSUMED
const RECRUIT_SLAVE_COST := 20          ## ASSUMED base price of a young untrained slave (denarii).
const RECRUIT_FREE_COST := 16           ## ASSUMED auctoramentum signing bonus (denarii).
const RECRUIT_TALENT_PRICE := 12.0      ## ASSUMED price change per unit of talent above/below 1.0.
const AI_RETIRE_AGE := 40          ## ASSUMED age where AI gladiators may retire.
const SCAEVA_AI_RATING_EDGE := 3.5 ## ASSUMED tactical edge in AI bout sim for scaeva vs right-hander (neutralized vs scaeva).

## ASSUMED fair tier-based recruiting cost (denarii) from the living AI market.
const MARKET_TIER_COST := {
	0: 25,
	1: 35,
	2: 50,
	3: 70,
	4: 95,
}

## Jobs 48 & 49 (ASSUMED): AD 80 lock, 100-mean bell-curve stats, facility progression,
## individual talent & realistic Fik Meijer living-world economy.
const DEFAULT_ERA_ID := "colosseum_80ad"
const DEFAULT_START_YEAR := 80
const STAT_MEAN := 100.0            ## ASSUMED population mean average for all core stats (IQ-style).
const STAT_STDDEV := 15.0           ## ASSUMED bell-curve standard deviation for core stats.
const STAT_MIN := 35.0              ## ASSUMED soft floor for core stats.
const STAT_MAX := 220.0             ## ASSUMED soft ceiling (no hard cap at 100; elite veterans reach 130-165+).
const STAT_SCALE_VERSION := 100     ## Save migration marker for 100-mean stat scale.
const TALENT_MIN := 0.65            ## ASSUMED minimum individual training growth multiplier.
const TALENT_MAX := 1.45            ## ASSUMED maximum individual training growth multiplier.

const FACILITY_LUDUS_NAMES: Array[String] = ["Rented Yard", "Basic Ludus", "Full Ludus", "Imperial Ludus"]
const FACILITY_LUDUS_COSTS: Array[int] = [0, 120, 260, 500]        ## ASSUMED upgrade costs (denarii).
const FACILITY_LUDUS_ROSTER_CAP: Array[int] = [14, 24, 42, 72]     ## ASSUMED realistic max fighters per ludus tier (Meijer Ch. 1-2).
const FACILITY_LUDUS_MAINT: Array[int] = [8, 22, 52, 105]          ## ASSUMED quarterly rent/facility upkeep per tier.
const FACILITY_INFIRMARY_NAMES: Array[String] = ["Outside Medicus", "Basic Valetudinarium", "Staffed Valetudinarium"]
const FACILITY_INFIRMARY_COSTS: Array[int] = [0, 90, 200]          ## ASSUMED upgrade costs (denarii).
const FACILITY_INFIRMARY_HEAL_COST: Array[int] = [5, 3, 2]        ## ASSUMED AI medicus cost per treatment.
const FACILITY_INFIRMARY_MAINT: Array[int] = [0, 12, 28]           ## ASSUMED quarterly valetudinarium staff upkeep.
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
			"speed_delta": 0.0,
			"retire_nudge": false,
			"stage": "Prime",
		}
	var years_over := age - (VETERAN_AGE - 1)
	var skill_bonus := minf(0.08, 0.02 + float(years_over - 1) * 0.01)
	var end_penalty := -minf(0.12, 0.02 + float(years_over - 1) * 0.015)
	var spd_penalty := -minf(0.10, 0.015 + float(years_over - 1) * 0.012)  ## ASSUMED veteran explosiveness decline
	var nudge := age >= RETIREMENT_NUDGE_AGE
	return {
		"skill_delta": skill_bonus,
		"endurance_delta": end_penalty,
		"speed_delta": spd_penalty,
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
	var h_cm := SF.roll_height_cm(rng)
	var w_kg := SF.roll_weight_kg(rng, h_cm)
	var left_h := SF.roll_is_left_handed(rng)
	var pots := SF.roll_potentials(rng, h_cm, w_kg)
	var talent := float(pots["overall"])
	var base_stat := 86.0 + float(tier) * 9.5  ## ASSUMED 100-mean scale across market tiers 0..3.
	var skill_v := snappedf(clampf(roll_normal(rng, base_stat, 9.0), STAT_MIN, STAT_MAX), 0.1)
	var str_v := snappedf(clampf(roll_normal(rng, base_stat, 9.0), STAT_MIN, STAT_MAX), 0.1)
	var spd_v := snappedf(clampf(roll_normal(rng, base_stat, 9.0), STAT_MIN, STAT_MAX), 0.1)
	var end_v := snappedf(clampf(roll_normal(rng, base_stat, 9.0), STAT_MIN, STAT_MAX), 0.1)
	var tgh_v := snappedf(clampf(roll_normal(rng, base_stat, 9.0), STAT_MIN, STAT_MAX), 0.1)
	var brav_v := snappedf(clampf(roll_normal(rng, 92.0 + float(tier) * 6.0, 10.0), STAT_MIN, STAT_MAX), 0.1)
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
		"speed": spd_v,
		"endurance": end_v,
		"toughness": tgh_v,
		"bravery": brav_v,
		"height_cm": h_cm,
		"weight_kg": w_kg,
		"is_left_handed": left_h,
		"hp": 100.0,
		"max_hp": 100.0,
		"injuries": 0,
		"talent": talent,
		"talent_score": talent_score(talent),
		"talent_label": talent_label(talent),
		"potentials": pots,
		"peculium": w * 4 + tier * 6,
		"market_value": market_cost_for_tier(tier),
		"ludus": ludus_name,
		"available": true,
		"cost": market_cost_for_tier(tier),
		"alive": true,
	}


static func format_year(year: int, latin: bool = false) -> String:
	return ET.format_year(year, latin)


## Job 57: convenience entry point. Career Mode still starts in AD 80 by default.
static func create_world(seed_value: int, start_year: int = DEFAULT_START_YEAR) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var year := 1 if start_year == 0 else start_year
	var world := create_initial_world(year, 1, rng, year < DEFAULT_START_YEAR)
	if year < DEFAULT_START_YEAR:
		world["calendar_year"] = year
		world["calendar_quarter"] = 1
		world["simulation_rng_state"] = str(rng.state)
		world["simulation_rng_seed"] = str(seed_value)
	return world


## Advances a full-era world by one quarter using its own stored calendar and RNG.
## The first call simulates the starting quarter itself.
static func advance_world(world: Dictionary, seen_events: Array = []) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(world.get("simulation_rng_seed", "8080"))
	if world.has("simulation_rng_state"):
		rng.state = int(world["simulation_rng_state"])
	var year := int(world.get("calendar_year", world.get("era_state", {}).get("year", DEFAULT_START_YEAR)))
	var quarter := int(world.get("calendar_quarter", world.get("era_state", {}).get("quarter", 1)))
	if bool(world.get("calendar_started", false)) or not FE.enabled(world):
		var nxt := ET.next_quarter(year, quarter)
		year = nxt[0]
		quarter = nxt[1]
	world["calendar_started"] = true
	world["calendar_year"] = year
	world["calendar_quarter"] = quarter
	var result := tick_world(world, year, quarter, seen_events, rng)
	world["simulation_rng_state"] = str(rng.state)
	return result


static func create_initial_world(year: int, quarter: int, rng: RandomNumberGenerator, full_era: bool = false) -> Dictionary:
	if year == 0:
		year = 1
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
		"stat_scale": STAT_SCALE_VERSION,
		"world_quarters_for_age": 0,
		"last_quarter_economy": {},
	}
	ensure_amphitheatres_populated(world, year, rng)
	if full_era and year < DEFAULT_START_YEAR:
		FE.initialize(world, year, quarter, rng)
	ET.ensure(world, year, quarter, true)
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
	if year == 0:
		year = 1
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
		var pool_blood := float((world_state.get("era_state", {}) as Dictionary).get("crowd_bloodlust_mod", 0.0))
		var died := rng.randf() < AI_LOSS_DEATH_CHANCE + pool_blood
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
		"era_events": world_state.get("recent_events", []),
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
	return format_year(y)

# ---------------------------------------------------------------------------
# Jobs 48 & 49: Talent, Facility Progression & 45-Amphitheatre Living World
# ---------------------------------------------------------------------------

## ASSUMED bell-curve normal sampler (sum of 6 uniforms -> exact mean & stddev, fast).
static func roll_normal(rng: RandomNumberGenerator, mean: float = STAT_MEAN, sd: float = STAT_STDDEV) -> float:
	var s := rng.randf() + rng.randf() + rng.randf() + rng.randf() + rng.randf() + rng.randf() - 3.0
	return mean + s * 1.41421356 * sd


## ASSUMED bell-curved individual training talent in [0.65, 1.45], centered at 1.00 (score 100).
static func roll_talent(rng: RandomNumberGenerator) -> float:
	var t := roll_normal(rng, 1.0, 0.15)
	return float("%.2f" % clampf(t, TALENT_MIN, TALENT_MAX))


static func talent_score(t: float) -> int:
	return int(round(t * 100.0))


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
	if age <= 31:
		return 0.95
	if age <= 36:
		return 0.60
	return 0.30


## ASSUMED Roman adult annual natural mortality probability by age & role.
static func _natural_mortality_chance(age: int, role_kind: String) -> float:
	if role_kind == "fighter":
		if age < 35:
			return 0.008
		if age < 45:
			return 0.022
		if age < 55:
			return 0.055
		return 0.15
	elif role_kind == "lanista":
		if age < 45:
			return 0.008
		if age < 55:
			return 0.024
		if age < 65:
			return 0.065
		if age < 73:
			return 0.17
		return 0.38
	else:
		# Politician / magistrate / senator
		if age < 45:
			return 0.006
		if age < 55:
			return 0.020
		if age < 65:
			return 0.058
		if age < 73:
			return 0.16
		return 0.35


## ASSUMED annual veteran gladiator retirement probability (rudis / leaving arena).
static func _fighter_retire_chance(age: int) -> float:
	if age < 34:
		return 0.0
	if age < 38:
		return 0.12
	if age < 42:
		return 0.30
	return 0.58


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
	if not r.has("acumen"):
		r["acumen"] = talent_score(float(r.get("talent", 1.0)))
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
	## ASSUMED market value (denarii) on 100-mean stat scale (including Speed/Explosiveness).
	var avg_stat := (float(f.get("skill", STAT_MEAN)) + float(f.get("strength", STAT_MEAN)) + float(f.get("speed", STAT_MEAN)) + float(f.get("endurance", STAT_MEAN)) + float(f.get("toughness", STAT_MEAN))) / 5.0
	var scaeva_val := 8.0 if bool(f.get("is_left_handed", false)) else 0.0  ## ASSUMED prized rare scaeva market premium
	var val := int(round(avg_stat * 0.45 + float(int(f.get("fame", 0))) * 0.25 + float(f.get("talent", 1.0)) * 12.0 + scaeva_val))
	return clampi(val, 22, 260)


static func _compute_fighter_tier(f: Dictionary) -> int:
	## ASSUMED tier bands on 100-mean stat scale (including Speed/Explosiveness).
	var avg_stat := (float(f.get("skill", STAT_MEAN)) + float(f.get("strength", STAT_MEAN)) + float(f.get("speed", STAT_MEAN)) + float(f.get("endurance", STAT_MEAN)) + float(f.get("toughness", STAT_MEAN))) / 5.0
	var score := avg_stat + float(int(f.get("wins", 0))) * 2.0
	if score >= 128.0:
		return 4
	if score >= 112.0:
		return 3
	if score >= 98.0:
		return 2
	if score >= 85.0:
		return 1
	return 0


## Migrates legacy 0-100 scale saves cleanly to the 100-mean scale (old 50 -> 100).
static func migrate_world_stat_scale(world_state: Dictionary) -> void:
	var scale_done := int(world_state.get("stat_scale", 0)) >= STAT_SCALE_VERSION
	if scale_done and bool(world_state.get("sprint8_backfilled", false)) and bool(world_state.get("job66_backfilled", false)):
		return
	var migrate_fighter := func(f: Dictionary) -> void:
		var sk := float(f.get("skill", 50.0))
		if not scale_done and sk < 72.0:
			f["skill"] = snappedf(clampf(sk * 2.0, STAT_MIN, STAT_MAX), 0.1)
			f["strength"] = snappedf(clampf(float(f.get("strength", 50.0)) * 2.0, STAT_MIN, STAT_MAX), 0.1)
			f["endurance"] = snappedf(clampf(float(f.get("endurance", 50.0)) * 2.0, STAT_MIN, STAT_MAX), 0.1)
			f["bravery"] = snappedf(clampf(float(f.get("bravery", 50.0)) * 2.0, STAT_MIN, STAT_MAX), 0.1)
		if not f.has("speed") or not f.has("toughness") or not f.has("is_left_handed"):
			var avg3 := (float(f.get("skill", STAT_MEAN)) + float(f.get("strength", STAT_MEAN)) + float(f.get("endurance", STAT_MEAN))) / 3.0
			var srng := RandomNumberGenerator.new()
			srng.seed = int(abs(str(f.get("name", "f")).hash())) + int(f.get("id", 1)) * 31 + 5400
			if not f.has("speed"):
				f["speed"] = snappedf(clampf(roll_normal(srng, avg3, 8.0), STAT_MIN, STAT_MAX), 0.1)
			if not f.has("toughness"):
				f["toughness"] = snappedf(clampf(roll_normal(srng, avg3, 8.0), STAT_MIN, STAT_MAX), 0.1)
			if not f.has("is_left_handed"):
				f["is_left_handed"] = SF.roll_is_left_handed(srng)
		if not f.has("height_cm") or not f.has("weight_kg"):
			var phys := SF.backfill_physique(str(f.get("name", "f")) + ":" + str(f.get("id", 0)), int(f.get("kind", -1)))
			if not f.has("height_cm"):
				f["height_cm"] = int(phys["height_cm"])
			if not f.has("weight_kg"):
				f["weight_kg"] = float(phys["weight_kg"])
		if not f.has("potentials") or not (f["potentials"] is Dictionary) or (f["potentials"] as Dictionary).is_empty():
			var p_bf := SF.backfill_potentials(str(f.get("name", "f")) + ":" + str(f.get("id", 0)), float(f.get("talent", 1.0)), int(f.get("height_cm", int(SF.HEIGHT_MEAN_CM))), float(f.get("weight_kg", SF.WEIGHT_MEAN_KG)))
			f["potentials"] = p_bf
		if not f.has("talent_score"):
			f["talent_score"] = talent_score(float(f.get("talent", 1.0)))
		f["tier"] = _compute_fighter_tier(f)
		f["market_value"] = _compute_market_value(f)

	for af in world_state.get("ai_gladiators", []):
		if af is Dictionary:
			migrate_fighter.call(af)
	var amphs = world_state.get("amphitheatres", {})
	if amphs is Dictionary:
		for aid in (amphs as Dictionary).keys():
			var v: Dictionary = amphs[aid]
			for p in v.get("politicians", []):
				if p is Dictionary and not p.has("acumen"):
					p["acumen"] = talent_score(float(p.get("talent", 1.0)))
			for l in v.get("ludi", []):
				if l is Dictionary:
					if not l.has("acumen"):
						l["acumen"] = talent_score(float(l.get("talent", 1.0)))
					for f in l.get("fighters", []):
						if f is Dictionary:
							migrate_fighter.call(f)
	world_state["stat_scale"] = STAT_SCALE_VERSION
	world_state["sprint8_backfilled"] = true
	world_state["job66_backfilled"] = true


static func _free_share(arena_id: String) -> float:
	if arena_id == "colosseum":
		return FREE_SHARE_ROME
	var region := str(HistoricalData.get_amphitheatre(arena_id).get("region", "Italy"))
	return FREE_SHARE_ITALY if region == "Italy" else FREE_SHARE_PROVINCES


## World AI verdict: keeps the shared missio/iugula verdict, calibrated to the
## 1st-century AD rate. Player Career verdicts use FactionsRituals unchanged.
static func _roll_world_verdict(loser: Dictionary, rng: RandomNumberGenerator, era_mod: float = 0.0) -> String:
	var bravery := float(loser.get("bravery", STAT_MEAN))
	var death_p := clampf(AI_LOSS_DEATH_CHANCE - (bravery - STAT_MEAN) * AI_DEATH_BRAVERY_SLOPE, AI_DEATH_MIN, AI_DEATH_MAX)
	if not is_zero_approx(era_mod):
		death_p = clampf(death_p + era_mod, 0.0, 0.85)
	var b := clampf(bravery / 200.0, 0.0, 1.0)
	var base_spare := FactionsRituals.OPPONENT_SPARE_BASE + FactionsRituals.OPPONENT_SPARE_BRAVERY * b
	return FactionsRituals.roll_opponent_verdict(b, (1.0 - death_p) - base_spare, rng.randf())


static func _bout_rating(entry: Dictionary) -> float:
	var f: Dictionary = entry["fighter"]
	var l: Dictionary = entry["ludus"]
	# Jobs 54, 59 & 65: all 6 core stats + class style-fit + armoury tier (ASSUMED weights).
	var fit_bonus := (SF.score_class(int(f.get("kind", Fighter.GladiatorClass.PROVOCATOR)), f) - 70.0) * 0.08
	return float(f.get("skill", STAT_MEAN)) * 0.27 + float(f.get("strength", STAT_MEAN)) * 0.22 \
		+ float(f.get("speed", STAT_MEAN)) * 0.18 + float(f.get("endurance", STAT_MEAN)) * 0.13 \
		+ float(f.get("toughness", STAT_MEAN)) * 0.12 + float(f.get("bravery", STAT_MEAN)) * 0.08 + fit_bonus \
		+ float(int(l.get("armoury_tier", 0))) * 4.5


static func _recruit_cost(f: Dictionary) -> int:
	var base := RECRUIT_FREE_COST if str(f.get("status", "slave")) == "free" else RECRUIT_SLAVE_COST
	return maxi(10, base + int(round((float(f.get("talent", 1.0)) - 1.0) * RECRUIT_TALENT_PRICE)))  ## ASSUMED minimum price 10d.


static func _make_world_fighter(
	fighter_id: int,
	arena_id: String,
	ludus_id: String,
	ludus_name: String,
	lanista_name: String,
	size_tier: int,
	taken_fighters: Dictionary,
	rng: RandomNumberGenerator,
	young_recruit: bool = false,
	force_free: bool = false
) -> Dictionary:
	var fname := RN.gladiator_unique("wf:%s:%d" % [arena_id, fighter_id], taken_fighters)
	var kind: int = int(Fighter.CLASS_ORDER[rng.randi_range(0, Fighter.CLASS_ORDER.size() - 1)])
	var is_free := force_free
	if not young_recruit and not force_free:
		# ASSUMED regional share; Meijer Ch. 2 gives only the qualitative trend.
		is_free = rng.randf() < _free_share(arena_id)
	var age := 20
	if young_recruit:
		age = rng.randi_range(19, 28) if is_free else rng.randi_range(16, 22)
	else:
		age = rng.randi_range(17, 36)
	var h_cm := SF.roll_height_cm(rng)
	var w_kg := SF.roll_weight_kg(rng, h_cm)
	var left_h := SF.roll_is_left_handed(rng)
	var pots := SF.roll_potentials(rng, h_cm, w_kg)
	var talent := float(pots["overall"])
	# ASSUMED 100-mean IQ-style bell curve:
	# - Raw young slaves enter around ~88 (sd 11)
	# - Newly signed free auctorati enter around ~96 (sd 12)
	# - Active initial Q0 fighters span ~70-135+ with Empire-wide mean ~100.0
	var base_mean := STAT_MEAN
	var sd := STAT_STDDEV
	if young_recruit:
		base_mean = 96.0 if is_free else 88.0
		sd = 12.0 if is_free else 11.0
	else:
		base_mean = 94.5 + float(size_tier) * 2.5 + clampf(float(age - 22) * 0.65, -4.0, 9.5)
		sd = 14.0
	var skill_v := snappedf(clampf(roll_normal(rng, base_mean, sd), STAT_MIN, STAT_MAX), 0.1)
	var str_v := snappedf(clampf(roll_normal(rng, base_mean, sd), STAT_MIN, STAT_MAX), 0.1)
	var spd_v := snappedf(clampf(roll_normal(rng, base_mean, sd), STAT_MIN, STAT_MAX), 0.1)
	var end_v := snappedf(clampf(roll_normal(rng, base_mean, sd), STAT_MIN, STAT_MAX), 0.1)
	var tgh_v := snappedf(clampf(roll_normal(rng, base_mean, sd), STAT_MIN, STAT_MAX), 0.1)
	var brav_mean := (102.0 if is_free else 92.0) if young_recruit else (96.0 + float(size_tier) * 2.0 + (4.0 if is_free else 0.0))
	var brav_v := snappedf(clampf(roll_normal(rng, brav_mean, 14.0), STAT_MIN, STAT_MAX), 0.1)
	var w := 0 if young_recruit else rng.randi_range(0, 2 + size_tier * 2 + maxi(0, int((age - 22) / 3)))
	var l := 0 if young_recruit else rng.randi_range(0, 2 + maxi(0, int((age - 24) / 4)))
	var fame := w * 10 + (15 if is_free else 0)
	var f := {
		"id": fighter_id,
		"name": fname,
		"age": age,
		"status": "free" if is_free else "slave",
		"kind": kind,
		"skill": skill_v,
		"strength": str_v,
		"speed": spd_v,
		"endurance": end_v,
		"toughness": tgh_v,
		"bravery": brav_v,
		"height_cm": h_cm,
		"weight_kg": w_kg,
		"is_left_handed": left_h,
		"hp": 100.0,
		"max_hp": 100.0,
		"fame": fame,
		"wins": w,
		"losses": l,
		"injuries": 0,
		"talent": talent,
		"talent_score": talent_score(talent),
		"talent_label": talent_label(talent),
		"potentials": pots,
		"peculium": rng.randi_range(4, 14) if young_recruit else rng.randi_range(10, 26 + size_tier * 16),
		"alive": true,
		"ludus_id": ludus_id,
		"ludus": ludus_name,
		"lanista": lanista_name,
		"arena_id": arena_id,
	}
	f["tier"] = _compute_fighter_tier(f)
	f["market_value"] = _compute_market_value(f)
	return f


static func _make_world_politician(
	actor_id: int,
	arena_id: String,
	size_tier: int,
	role_pool: Array[String],
	role_idx: int,
	year: int,
	taken_pols: Dictionary,
	rng: RandomNumberGenerator,
	young_entrant: bool = false
) -> Dictionary:
	var pname := RN.politician_unique("pol:%s:%d:%d" % [arena_id, actor_id, year], taken_pols)
	var ptalent := roll_talent(rng)
	var age := rng.randi_range(27, 38) if young_entrant else rng.randi_range(28, 64)
	# ASSUMED patrimony & quarterly estate/civic income scaled to venue tier.
	var base_treasury := (260 if size_tier == 0 else (520 if size_tier == 1 else 960)) + rng.randi_range(-60, 200)
	var base_income := (115 if size_tier == 0 else (225 if size_tier == 1 else 410)) + rng.randi_range(-20, 65)
	if arena_id == "colosseum":
		base_treasury += 320
		base_income += 140
	return {
		"id": actor_id,
		"name": pname,
		"age": age,
		"role": role_pool[role_idx % role_pool.size()],
		"arena_id": arena_id,
		"treasury": maxi(120, base_treasury),
		"income_per_quarter": maxi(60, base_income),
		"popularity": rng.randi_range(38, 76),
		"faction": POLITICIAN_FACTIONS[rng.randi_range(0, POLITICIAN_FACTIONS.size() - 1)],
		"games_hosted": 0 if young_entrant else rng.randi_range(0, 2 + size_tier * 2),
		"talent": ptalent,
		"acumen": talent_score(ptalent),
		"talent_label": talent_label(ptalent),
	}


static func _make_new_startup_ludus(
	next_actor_id: int,
	arena_id: String,
	city: String,
	region: String,
	size_tier: int,
	year: int,
	taken_lans: Dictionary,
	taken_schools: Dictionary,
	taken_fighters: Dictionary,
	rng: RandomNumberGenerator,
	inherit_target: int = 0,
	inherited_count: int = 0,
	era_free: float = 0.0,
	early_free: float = -1.0
) -> Dictionary:
	## Brand-new lanista entering the business from scratch in a Rented Yard + Outside Medicus.
	var lname := RN.lanista_unique("wlan_new:%s:%d:%d" % [arena_id, next_actor_id, year], taken_lans)
	var sname := RN.school_for_city_unique(lname, city, taken_schools)
	var ltalent := roll_talent(rng)
	var lid := "%s_ludus_%d" % [arena_id, next_actor_id]
	var target_sz := 10 if size_tier == 0 else (16 if size_tier == 1 else 22)
	var start_count := 6 if size_tier == 0 else (9 if size_tier == 1 else 11)
	var start_tier := 0
	if inherit_target > 0:
		# Replacement school keeps the venue's established capacity; a larger
		# inherited troop leases a correspondingly larger premises (ASSUMED).
		target_sz = inherit_target
		while start_tier < 3 and FACILITY_LUDUS_ROSTER_CAP[start_tier] < target_sz:
			start_tier += 1
		start_count = maxi(0, mini(target_sz, maxi(start_count, int(ceil(float(target_sz) * 0.6)))) - inherited_count)  ## ASSUMED 60% initial staffing.
	var fighters: Array = []
	var cur_id := next_actor_id + 1
	for fi in start_count:
		var startup_free := _free_share(arena_id)
		if not is_zero_approx(era_free):
			startup_free = clampf(startup_free + era_free, 0.03, 0.85)
		if early_free >= 0.0:
			startup_free = early_free
		var is_free := rng.randf() < startup_free
		fighters.append(_make_world_fighter(
			cur_id, arena_id, lid, sname, lname, size_tier, taken_fighters, rng, true, is_free
		))
		cur_id += 1
	var start_treasury := (110 if size_tier == 0 else (180 if size_tier == 1 else 260)) + rng.randi_range(-20, 60)
	return {
		"ludus": {
			"id": lid,
			"name": sname,
			"lanista": lname,
			"lanista_age": rng.randi_range(26, 38),
			"arena_id": arena_id,
			"city": city,
			"region": region,
			"treasury": start_treasury,
			"reputation": 34 + size_tier * 8 + rng.randi_range(-4, 8),
			"talent": ltalent,
			"acumen": talent_score(ltalent),
			"talent_label": talent_label(ltalent),
			"ludus_tier": start_tier,
			"has_ludus": start_tier >= 1,
			"infirmary_tier": 0,
			"has_infirmary": false,
			"armoury_tier": 0,
			"training_tools_tier": 0,
			"is_imperial": false,
			"target_size": target_sz,
			"insolvent_quarters": 0,
			"shows_supplied": 0,
			"fighters": fighters,
		},
		"next_actor_id": cur_id,
		"fighters_added": start_count,
	}


## Populates all 45 historical amphitheatres to realistic Fik Meijer AD 80 scale:
## ~106 gladiator schools (over 100 empire-wide, including Rome's 4 imperial schools),
## ~1,450 named slaves & free gladiators (ASSUMED ~72% slaves / ~28% auctorati), and
## ~100 named politicians. Safe to call on legacy saves to backfill/migrate.
static func ensure_amphitheatres_populated(
	world_state: Dictionary,
	year: int,
	rng: RandomNumberGenerator
) -> void:
	var existing = world_state.get("amphitheatres", {})
	if existing is Dictionary and (existing as Dictionary).size() >= HistoricalData.AMPHITHEATRE_ORDER.size():
		if not world_state.has("world_quarters_for_age"):
			world_state["world_quarters_for_age"] = 0
		migrate_world_stat_scale(world_state)
		return

	var local_rng := rng
	if local_rng == null:
		local_rng = RandomNumberGenerator.new()
		local_rng.seed = 80080 + absi(year)

	var amphs: Dictionary = {}
	var taken_pols := {}
	var taken_lans := {}
	var taken_schools := {}
	var taken_fighters := {}
	var reserved = world_state.get("reserved_names", [])
	if reserved is Array:
		for rname in reserved:
			taken_fighters[str(rname).to_lower()] = true
	for af in world_state.get("ai_gladiators", []):
		if af is Dictionary:
			taken_fighters[str(af.get("name", "")).to_lower()] = true

	var next_actor_id := int(world_state.get("next_world_actor_id", 1000))
	var venue_idx := 0
	for arena_id in HistoricalData.AMPHITHEATRE_ORDER:
		var data := HistoricalData.get_amphitheatre(arena_id)
		var region := str(data.get("region", "Italy"))
		var city := _venue_city_name(data)
		var cap := int(data.get("capacity_num", 10000))
		var size_tier := _venue_size_tier(cap)

		# 1. Politicians (editores / magistrates / senators) — realistic AD 80 counts.
		var pol_count := 1
		if arena_id == "colosseum":
			pol_count = 10
		elif arena_id == "capua":
			pol_count = 6
		elif size_tier == 2:
			pol_count = 5
		elif arena_id == "pompeii":
			pol_count = 4
		elif size_tier == 1:
			pol_count = 3
		else:
			pol_count = 2 if (venue_idx % 5 != 0 and venue_idx % 5 != 3) else 1  # ~1.6 avg across 37 small venues

		var role_pool: Array[String] = POLITICIAN_ROLES_SMALL if size_tier == 0 else (POLITICIAN_ROLES_MEDIUM if size_tier == 1 else POLITICIAN_ROLES_MAJOR)
		var politicians: Array = []
		for pi in pol_count:
			politicians.append(_make_world_politician(
				next_actor_id, arena_id, size_tier, role_pool, venue_idx + pi, year, taken_pols, local_rng, false
			))
			next_actor_id += 1

		# 2. Lanistae & Gladiator Schools — ~106 ludi empire-wide (Meijer Ch. 2: >100 schools).
		var ludi_count := 2
		if arena_id == "colosseum":
			ludi_count = 6  # 4 imperial schools + 2 private Roman lanistae
		elif arena_id == "capua":
			ludi_count = 4  # Flagship Ludus Lentuli + 3 Campanian schools
		elif size_tier == 2:
			ludi_count = 3
		elif size_tier == 1:
			ludi_count = 3
		else:
			ludi_count = 3 if venue_idx % 9 == 0 else 2  # ~78 small provincial schools

		var venue_ludi: Array = []
		for li in ludi_count:
			var lname := RN.lanista_unique("wlan:%s:%d:%d" % [arena_id, li, year], taken_lans)
			var sname := ""
			var is_imperial := false
			if arena_id == "colosseum" and li < 4 and year >= 80:
				var imp_names := ["Ludus Magnus", "Ludus Dacicus", "Ludus Matutinus", "Ludus Gallicus"]
				var wanted: String = imp_names[li]
				if not taken_schools.has(wanted.to_lower()):
					sname = wanted
					taken_schools[wanted.to_lower()] = true
					is_imperial = true
			if sname.is_empty() and arena_id == "capua" and li == 0 and not taken_schools.has("ludus lentuli — capua"):
				sname = "Ludus Lentuli — Capua"
				taken_schools[sname.to_lower()] = true
			if sname.is_empty():
				sname = RN.school_for_city_unique(lname, city, taken_schools)

			# Starting facilities: Imperial schools & Capua flagship have full complexes;
			# ~70%+ of provincial & smaller urban lanistae start in a Rented Yard + Outside Medicus.
			var l_tier := 0
			var inf_tier := 0
			var arm_tier := 0
			var tools_tier := 0
			var f_count := 9
			if arena_id == "colosseum" and li == 0:
				l_tier = 3; inf_tier = 2; arm_tier = 2; tools_tier = 2
				f_count = 64  # Ludus Magnus flagship
			elif arena_id == "colosseum" and li < 4:
				l_tier = 3; inf_tier = 2; arm_tier = 1 + (1 if li == 1 else 0); tools_tier = 1
				f_count = 38 + local_rng.randi_range(-2, 4)  # Dacicus, Matutinus, Gallicus
			elif arena_id == "colosseum":
				l_tier = 1 if li == 4 else 0
				inf_tier = 1 if li == 4 else 0
				f_count = 18 if li == 4 else 14
			elif arena_id == "capua" and li == 0:
				l_tier = 3; inf_tier = 2; arm_tier = 2; tools_tier = 2
				f_count = 54  # Flagship Capua school (honoring Meijer Ch. 1)
			elif size_tier == 2 and li == 0:
				l_tier = 2; inf_tier = 1; arm_tier = 1; tools_tier = 1
				f_count = 34 + local_rng.randi_range(-2, 4)
			elif size_tier == 2:
				l_tier = 1 if (li == 1 and local_rng.randf() < 0.55) else 0
				inf_tier = 1 if (l_tier >= 1 and local_rng.randf() < 0.45) else 0
				f_count = (22 if l_tier >= 1 else 14) + local_rng.randi_range(-2, 2)
			elif size_tier == 1:
				l_tier = 1 if li == 0 else 0
				inf_tier = 1 if (li == 0 and local_rng.randf() < 0.50) else 0
				f_count = (22 if li == 0 else 14) + local_rng.randi_range(-2, 2)
			else:
				# Small provincial venues: almost all start in Rented Yard + Outside Medicus
				l_tier = 1 if (li == 0 and local_rng.randf() < 0.14) else 0
				inf_tier = 1 if (l_tier >= 1 and local_rng.randf() < 0.40) else 0
				f_count = local_rng.randi_range(8, 11) + (3 if l_tier >= 1 else 0)

			var cap_max := FACILITY_LUDUS_ROSTER_CAP[l_tier]
			f_count = clampi(f_count, 6, cap_max)
			var lid := "%s_ludus_%d" % [arena_id, li]
			var fighters: Array = []
			for _fi in f_count:
				var wf := _make_world_fighter(
					next_actor_id, arena_id, lid, sname, lname, size_tier, taken_fighters, local_rng, false, false
				)
				next_actor_id += 1
				fighters.append(wf)

			var ltalent := roll_talent(local_rng)
			var start_treasury := (110 + f_count * 6 + l_tier * 90) + local_rng.randi_range(-25, 70)
			venue_ludi.append({
				"id": lid,
				"name": sname,
				"lanista": lname,
				"lanista_age": local_rng.randi_range(28, 64),
				"arena_id": arena_id,
				"city": city,
				"region": region,
				"treasury": maxi(75, start_treasury),
				"reputation": 35 + size_tier * 14 + l_tier * 8 + local_rng.randi_range(-6, 10),
				"talent": ltalent,
				"acumen": talent_score(ltalent),
				"talent_label": talent_label(ltalent),
				"ludus_tier": l_tier,
				"has_ludus": l_tier >= 1,
				"infirmary_tier": inf_tier,
				"has_infirmary": inf_tier >= 1,
				"armoury_tier": arm_tier,
				"training_tools_tier": tools_tier,
				"is_imperial": is_imperial,
				"target_size": f_count,
				"insolvent_quarters": 0,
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
			"target_ludi_count": ludi_count,
			"target_pol_count": pol_count,
			"politicians": politicians,
			"ludi": venue_ludi,
		}
		venue_idx += 1

	world_state["amphitheatres"] = amphs
	world_state["next_world_actor_id"] = next_actor_id
	world_state["stat_scale"] = STAT_SCALE_VERSION
	if not world_state.has("world_quarters_for_age"):
		world_state["world_quarters_for_age"] = 0


## Quarterly simulation of all 45 amphitheatres:
## - Multi-level aging, natural old-age mortality, retirement, and new entrants
##   across fighters (slaves & free auctorati), lanistae/schools, and politicians.
## - Politician budgets, civic outlays/taxes & munera sponsorship.
## - Real denarii transfers, AI bouts with missio/iugula verdicts, 100-mean
##   talent-scaled training, upkeep, medicus/valetudinarium healing, and
##   tiered facility progression.
static func _tick_living_amphitheatres(
	world_state: Dictionary,
	year: int,
	quarter: int,
	date_lbl: String,
	chronicle: Array,
	rng: RandomNumberGenerator
) -> Dictionary:
	migrate_world_stat_scale(world_state)
	var era: Dictionary = ET.begin(world_state, year, quarter)
	var full_era := FE.enabled(world_state)
	var full_stats := {}
	if full_era:
		full_stats = FE.progress(world_state, year, quarter, rng)
	var era_blood := float(era["crowd_bloodlust_mod"])
	var era_sine := float(era["sine_missione_chance"])
	var era_free := float(era["free_share_mod"])
	var era_ban := int(era["late_empire_ban_stage"])
	var era_tax := 0
	var era_plague_deaths := 0
	var era_sine_bouts := 0
	var era_fee_sum := 0
	var amphs: Dictionary = world_state.get("amphitheatres", {})
	var next_actor_id := int(world_state.get("next_world_actor_id", 2000))
	var q_age := int(world_state.get("world_quarters_for_age", 0)) + 1
	var age_tick := false
	if q_age >= 4:
		q_age -= 4
		age_tick = true
	world_state["world_quarters_for_age"] = q_age

	# Build O(1) lowercase name dictionaries once per quarter.
	var taken_fighters := {}
	var taken_lans := {}
	var taken_schools := {}
	var taken_pols := {}
	for aid in amphs.keys():
		var v: Dictionary = amphs[aid]
		for p in v.get("politicians", []):
			if p is Dictionary:
				taken_pols[str(p.get("name", "")).to_lower()] = true
		for l in v.get("ludi", []):
			if l is Dictionary:
				taken_lans[str(l.get("lanista", "")).to_lower()] = true
				taken_schools[str(l.get("name", "")).to_lower()] = true
				for f in l.get("fighters", []):
					if f is Dictionary and bool(f.get("alive", true)):
						taken_fighters[str(f.get("name", "")).to_lower()] = true

	var munera_held := 0
	var bouts_fought := 0
	var arena_deaths := 0
	var fighter_natural_deaths := 0
	var fighter_retirements := 0
	var lanista_natural_deaths := 0
	var lanista_folds := 0
	var politician_natural_deaths := 0
	var politician_retirements := 0
	var slave_entrants := 0
	var free_entrants := 0
	var manumissions := 0
	var lanista_entrants := 0
	var new_lanista_startups := 0
	var politician_entrants := 0
	var facility_upgrades := 0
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
		if full_era and not FE.is_active(venue):
			continue
		var size_tier := int(venue.get("size_tier", 0))
		var region := str(venue.get("region", "Italy"))
		var city := str(venue.get("city", "Roma"))
		var politicians: Array = venue.get("politicians", [])
		var venue_ludi: Array = venue.get("ludi", [])
		var role_pool: Array[String] = POLITICIAN_ROLES_SMALL if size_tier == 0 else (POLITICIAN_ROLES_MEDIUM if size_tier == 1 else POLITICIAN_ROLES_MAJOR)
		var v_plague := ET.venue_plague(era, region)

		# 1. Multi-level aging, natural old-age mortality & succession every 4 quarters.
		if age_tick:
			# 1a. Politicians age, die of old age or retire -> fresh younger politicians enter.
			for pi in politicians.size():
				var p: Dictionary = politicians[pi]
				var p_age := int(p.get("age", 40)) + 1
				p["age"] = p_age
				var died := rng.randf() < _natural_mortality_chance(p_age, "politician")
				var retired := (not died) and p_age >= 66 and rng.randf() < 0.16
				if died or retired:
					if died:
						politician_natural_deaths += 1
					else:
						politician_retirements += 1
					var fresh_p := _make_world_politician(
						next_actor_id, arena_id, size_tier, role_pool, pi, year, taken_pols, rng, true
					)
					next_actor_id += 1
					politicians[pi] = fresh_p
					politician_entrants += 1

			# 1b. Lanistae age & die of old age -> either an heir takes over OR school folds & a brand-new lanista starts in a Rented Yard!
			var surviving_ludi: Array = []
			var dispersed_fighters: Array = []
			var folded_targets: Array = []
			for l in venue_ludi:
				var l_age := int(l.get("lanista_age", 40)) + 1
				l["lanista_age"] = l_age
				var is_imp := bool(l.get("is_imperial", false))
				var died_l := rng.randf() < _natural_mortality_chance(l_age, "lanista")
				if died_l:
					lanista_natural_deaths += 1
					var keep_school := is_imp or (int(l.get("ludus_tier", 0)) >= 1 and int(l.get("treasury", 0)) >= 60 and rng.randf() < 0.65)
					if keep_school:
						# Heir / veteran doctor inherits school after 30% estate tax sink (ASSUMED).
						var heir := RN.lanista_unique("lan_heir:%s:%d" % [arena_id, next_actor_id], taken_lans)
						next_actor_id += 1
						var ht := roll_talent(rng)
						l["lanista"] = heir
						l["lanista_age"] = rng.randi_range(28, 42)
						l["talent"] = ht
						l["acumen"] = talent_score(ht)
						l["talent_label"] = talent_label(ht)
						l["treasury"] = int(round(float(int(l.get("treasury", 0))) * 0.70))
						for f in l.get("fighters", []):
							f["lanista"] = heir
						lanista_entrants += 1
						surviving_ludi.append(l)
					else:
						# School folds: disperse living fighters to other ludi at this venue.
						lanista_folds += 1
						folded_targets.append(int(l.get("target_size", 10)))
						for f in l.get("fighters", []):
							if bool(f.get("alive", true)):
								dispersed_fighters.append(f)
				else:
					surviving_ludi.append(l)

			# Disperse folded school's fighters into surviving local schools below their target.
			# Remaining fighters wait for the replacement school at the same venue.
			var waiting_fighters: Array = []
			for df in dispersed_fighters:
				var placed := false
				for sl in surviving_ludi:
					var sl_cap := mini(FACILITY_LUDUS_ROSTER_CAP[clampi(int(sl.get("ludus_tier", 0)), 0, 3)], int(sl.get("target_size", 10)))
					var sl_fs: Array = sl.get("fighters", [])
					if sl_fs.size() < sl_cap:
						df["ludus_id"] = str(sl["id"])
						df["ludus"] = str(sl["name"])
						df["lanista"] = str(sl["lanista"])
						sl_fs.append(df)
						placed = true
						break
				if not placed:
					waiting_fighters.append(df)
			venue["_waiting_fighters"] = waiting_fighters
			venue["_folded_targets"] = folded_targets

			# 1c. Fighters age, die of natural causes/illness, or retire with the rudis.
			for l in surviving_ludi:
				for f in l.get("fighters", []):
					if not bool(f.get("alive", true)):
						continue
					var f_age := int(f.get("age", 22)) + 1
					f["age"] = f_age
					var natural_p := _natural_mortality_chance(f_age, "fighter")
					if v_plague > 0.0:
						natural_p += 0.035 * v_plague  ## ASSUMED additional annual plague mortality
					var natural_roll := rng.randf()
					if natural_roll < natural_p:
						f["alive"] = false
						fighter_natural_deaths += 1
						if v_plague > 0.0 and natural_roll >= _natural_mortality_chance(f_age, "fighter"):
							era_plague_deaths += 1
					elif rng.randf() < _fighter_retire_chance(f_age):
						f["alive"] = false
						fighter_retirements += 1
					elif str(f.get("status", "slave")) == "free" and rng.randf() < FREE_CONTRACT_END_CHANCE:
						f["alive"] = false
						fighter_retirements += 1
					elif str(f.get("status", "slave")) == "slave" and int(f.get("wins", 0)) >= MANUMISSION_MIN_WINS and rng.randf() < (MANUMISSION_CHANCE * (FE.curve(FE.FREE, year, quarter) / 0.27 if full_era and year < 80 else 1.0)):
						# Freed with the rudis, then signs an auctoramentum to keep fighting (Meijer Ch. 2).
						f["status"] = "free"
						f["freedman"] = true
						manumissions += 1

			# Fighters awaiting transfer also age this year.
			for wf in venue.get("_waiting_fighters", []):
				wf["age"] = int(wf.get("age", 22)) + 1

			venue_ludi = surviving_ludi
			venue["ludi"] = venue_ludi

		# 1d. Ensure venue maintains its historical school count via brand-new lanista startups!
		var target_ludi := int(venue.get("target_ludi_count", maxi(2, venue_ludi.size())))
		if era_ban > 0:
			target_ludi = ET.school_target(era, venue, year)
			if age_tick and venue_ludi.size() > target_ludi:
				# Late-Empire restrictions close one school per venue per year; fighters are released.
				var closing: Dictionary = venue_ludi.pop_back()
				lanista_folds += 1
				fighter_retirements += (closing.get("fighters", []) as Array).size()
				venue["ludi"] = venue_ludi
		while venue_ludi.size() < target_ludi:
			var inherited: Array = venue.get("_waiting_fighters", [])
			var folded: Array = venue.get("_folded_targets", [])
			var vacant: Array = venue.get("vacant_school_targets", [])
			var inherit_target := 0
			if not folded.is_empty():
				inherit_target = int(folded.pop_front())
			elif not vacant.is_empty():
				inherit_target = int(vacant.pop_front())
				if vacant.is_empty():
					venue.erase("vacant_school_targets")
			var full_slot := -1
			var early_free := -1.0
			if full_era:
				full_slot = FE.next_slot(venue)
				var slot_targets: Array = venue.get("era_targets", [])
				if inherit_target <= 0 and full_slot < slot_targets.size():
					inherit_target = int(slot_targets[full_slot])
				if year < 80:
					early_free = FE.free_target(year, quarter, _free_share(str(arena_id)), float(era.get("war_captive_surge", 0.0)))
			var startup := _make_new_startup_ludus(
				next_actor_id, arena_id, city, region, size_tier, year,
				taken_lans, taken_schools, taken_fighters, rng, inherit_target, inherited.size(), era_free, early_free
			)
			next_actor_id = int(startup["next_actor_id"])
			var nl: Dictionary = startup["ludus"]
			if full_era:
				nl["era_slot"] = full_slot
			venue_ludi.append(nl)
			lanista_entrants += 1
			new_lanista_startups += 1
			for sf in nl.get("fighters", []):
				if str(sf.get("status", "slave")) == "free":
					free_entrants += 1
				else:
					slave_entrants += 1
			# The new lanista takes over fighters left without a school (no new entrants).
			var take := mini(inherited.size(), int(nl["target_size"]))
			for _ti in take:
				var tf: Dictionary = inherited.pop_front()
				tf["ludus_id"] = str(nl["id"])
				tf["ludus"] = str(nl["name"])
				tf["lanista"] = str(nl["lanista"])
				(nl["fighters"] as Array).append(tf)
			if notable_events.size() < 2:
				notable_events.append("%s opened %s in a %s (%s)." % [str(nl["lanista"]), str(nl["name"]), ludus_tier_name(int(nl["ludus_tier"])), str(venue["name"])])

		if venue.has("_waiting_fighters"):
			for leftover in venue["_waiting_fighters"]:
				var placed_left := false
				for sl in venue_ludi:
					var sl_cap := FACILITY_LUDUS_ROSTER_CAP[clampi(int(sl.get("ludus_tier", 0)), 0, 3)]
					var sl_fs: Array = sl.get("fighters", [])
					if sl_fs.size() < sl_cap:
						leftover["ludus_id"] = str(sl["id"])
						leftover["ludus"] = str(sl["name"])
						leftover["lanista"] = str(sl["lanista"])
						sl_fs.append(leftover)
						placed_left = true
						break
				if not placed_left:
					# Sold out of district / retired.
					fighter_retirements += 1
			venue.erase("_waiting_fighters")
			venue.erase("_folded_targets")

		# Full-era growth adds sponsors as venues open and political competition grows.
		if full_era and year <= 80:
			var wanted_pols := int(venue.get("target_pol_count", politicians.size()))
			while politicians.size() < wanted_pols:
				var added_p := _make_world_politician(
					next_actor_id, arena_id, size_tier, role_pool, politicians.size(), year, taken_pols, rng, true
				)
				next_actor_id += 1
				if year < -122:
					added_p["role"] = "Funeral Sponsor"
				politicians.append(added_p)
				politician_entrants += 1

		# 2. Politician quarterly civic/estate income, non-arena civic outlays & munera sponsorship.
		var sponsor: Dictionary = {}
		var best_treasury := -1
		var wealth_cap := 550 if size_tier == 0 else (1050 if size_tier == 1 else 1950)  ## ASSUMED civic outlay threshold
		for p in politicians:
			var gross := int(round(float(int(p.get("income_per_quarter", 110))) * (0.80 + 0.30 * float(p.get("talent", 1.0)))))
			# 26% of civic/estate income goes to non-arena civic duties (grain, roads, household; ASSUMED).
			var net_inc := maxi(25, int(round(float(gross) * 0.74 * CIVIC_FUNDING_MULT[clampi(size_tier, 0, 2)])))
			var era_civic := float(era["civic_mult"]) * (1.0 - 0.20 * v_plague)  ## ASSUMED plague fiscal strain
			if year >= 235 and region == "Italy":
				# Meijer Ch. 8: Rome retained its spectacles longer than the provinces.
				era_civic = minf(1.0, era_civic + 0.04)  ## ASSUMED
			if not is_equal_approx(era_civic, 1.0):
				net_inc = maxi(25, int(round(float(net_inc) * era_civic)))
			var new_t := int(p.get("treasury", 0)) + net_inc
			# Excess wealth above threshold pays civic munificence / taxes (ASSUMED equilibrium sink).
			if new_t > wealth_cap:
				new_t -= int(round(float(new_t - wealth_cap) * 0.40))  ## ASSUMED surplus civic spending
			p["treasury"] = maxi(0, new_t)
			if int(p["treasury"]) > best_treasury:
				best_treasury = int(p["treasury"])
				sponsor = p

		var q_map: Dictionary = REGIONAL_QUARTER_FESTIVALS.get(region, {})
		var is_festival := q_map.has(quarter)
		var min_show_cost := 110 if size_tier == 0 else (220 if size_tier == 1 else 380)  ## ASSUMED
		var show_chance := 0.62
		var era_demand := float(era["demand_mult"]) * (1.0 - 0.15 * v_plague)  ## ASSUMED
		if str(arena_id) == "colosseum" and year >= 180 and year <= 192:
			era_demand += 0.08  ## ASSUMED Commodus's lavish Roman shows
		if str(arena_id) == "colosseum" and year == 281:
			era_demand += 0.08  ## ASSUMED Probus's games
		if not is_equal_approx(era_demand, 1.0):
			show_chance = clampf(show_chance + (era_demand - 1.0) * 0.5, 0.15, 0.95)  ## ASSUMED
		var host_show := (not sponsor.is_empty()) and int(sponsor.get("treasury", 0)) >= min_show_cost and (is_festival or rng.randf() < show_chance)
		if str(arena_id) == "colosseum" and year >= 404:
			host_show = false  # Meijer: gladiator games disappear from the Colosseum from AD 404.
		if full_era and year < 80:
			# ASSUMED: early private funeral munera were occasional, not held every festival.
			if year < -42:
				var early_chance := clampf(0.55 + 0.45 * FE.curve(FE.ACTIVITY, year, quarter), 0.0, 1.0)
				if host_show and rng.randf() > early_chance:
					host_show = false
			if FE.is_revolt(year, quarter) and FE.SOUTHERN_ITALY.has(str(arena_id)):
				if host_show and rng.randf() < 0.65:  ## ASSUMED disruption of southern munera
					host_show = false
			if str(arena_id) == "pompeii" and year >= 59 and year <= 69 and (year > 59 or quarter >= 2):
				host_show = false  # Meijer / existing timeline: ten-year ban after the AD 59 riot.
			if str(arena_id) == "colosseum" and year == -264 and quarter == 1 and not sponsor.is_empty():
				host_show = true

		if host_show:
			var eligible: Array = []
			for l in venue_ludi:
				for f in l.get("fighters", []):
					if bool(f.get("alive", true)) and float(f.get("hp", 100.0)) >= 55.0:
						eligible.append({"fighter": f, "ludus": l})
			if eligible.size() >= 2:
				munera_held += 1
				ET.record_show(world_state, venue, str(arena_id), year, quarter)
				var active_at_venue := 0
				for vl in venue_ludi:
					for vf in vl.get("fighters", []):
						if bool(vf.get("alive", true)):
							active_at_venue += 1
				# Card size scales with the venue's active fighters (ASSUMED participation).
				var expected_pairs := float(active_at_venue) * AI_SHOW_PARTICIPATION * 0.5
				if not is_equal_approx(era_demand, 1.0):
					expected_pairs *= era_demand
				var max_bouts := int(floor(expected_pairs))
				if rng.randf() < expected_pairs - float(max_bouts):
					max_bouts += 1
				var num_bouts := mini(max_bouts, int(eligible.size() / 2))
				if full_era and str(arena_id) == "colosseum" and year == -264 and quarter == 1:
					num_bouts = mini(3, int(eligible.size() / 2))  # Meijer: three pairs for Brutus Pera.
				var app_fee := 18 if size_tier == 0 else (19 if size_tier == 1 else 22)   ## ASSUMED appearance fee per fighter
				var win_purse := 10 if size_tier == 0 else (14 if size_tier == 1 else 18) ## ASSUMED winner purse
				var death_comp := 16 if size_tier == 0 else (18 if size_tier == 1 else 20) ## ASSUMED editor compensation for a killed fighter (Gaius 3.146 principle)
				var era_fees: Array = ET.bout_fees(era, venue, app_fee, win_purse)
				app_fee = int(era_fees[0])
				win_purse = int(era_fees[1])
				var bout_cost := app_fee * 2 + win_purse
				for _bi in num_bouts:
					if eligible.size() < 2:
						break
					if int(sponsor.get("treasury", 0)) < bout_cost + death_comp:
						# Another local magistrate co-funds the remaining pairs (ASSUMED).
						var other: Dictionary = {}
						for op in politicians:
							if int(op.get("treasury", 0)) >= bout_cost + death_comp and (other.is_empty() or int(op["treasury"]) > int(other["treasury"])):
								other = op
						if other.is_empty():
							break
						sponsor = other
					var ia := rng.randi_range(0, eligible.size() - 1)
					var entry_a: Dictionary = eligible[ia]
					eligible.remove_at(ia)
					# Meijer Ch. 2: organisers paired gladiators of comparable strength.
					# ASSUMED: choose the closest of up to 4 randomly drawn candidates.
					var ib := rng.randi_range(0, eligible.size() - 1)
					var rating_a := _bout_rating(entry_a)
					var best_gap := absf(rating_a - _bout_rating(eligible[ib]))
					for _ci in range(mini(3, eligible.size() - 1)):
						var ic := rng.randi_range(0, eligible.size() - 1)
						var gap := absf(rating_a - _bout_rating(eligible[ic]))
						if gap < best_gap:
							ib = ic
							best_gap = gap
					var entry_b: Dictionary = eligible[ib]
					eligible.remove_at(ib)

					var fa: Dictionary = entry_a["fighter"]
					var la: Dictionary = entry_a["ludus"]
					var fb: Dictionary = entry_b["fighter"]
					var lb: Dictionary = entry_b["ludus"]

					# Real denarii transfer: politician -> lanistae (appearance fees)
					sponsor["treasury"] = int(sponsor["treasury"]) - bout_cost
					la["treasury"] = int(la.get("treasury", 0)) + app_fee
					lb["treasury"] = int(lb.get("treasury", 0)) + app_fee
					d_pol_to_lanista += app_fee * 2
					era_fee_sum += app_fee * 2
					if float(era["lanista_tax_rate"]) > 0.0:
						var tax_a := mini(int(la["treasury"]), ET.lanista_tax(era, app_fee))
						la["treasury"] = int(la["treasury"]) - tax_a
						var tax_b := mini(int(lb["treasury"]), ET.lanista_tax(era, app_fee))
						lb["treasury"] = int(lb["treasury"]) - tax_b
						era_tax += tax_a + tax_b

					# Resolve bout on shared 6-stat + style-fit + scaeva tactical edge + armoury tier model.
					var left_a := bool(fa.get("is_left_handed", false))
					var left_b := bool(fb.get("is_left_handed", false))
					var scaeva_a := SCAEVA_AI_RATING_EDGE if (left_a and not left_b) else 0.0
					var scaeva_b := SCAEVA_AI_RATING_EDGE if (left_b and not left_a) else 0.0
					var pow_a := _bout_rating(entry_a) + scaeva_a + rng.randf_range(-16.0, 16.0)
					var pow_b := _bout_rating(entry_b) + scaeva_b + rng.randf_range(-16.0, 16.0)

					var win_f: Dictionary = fa if pow_a >= pow_b else fb
					var win_l: Dictionary = la if pow_a >= pow_b else lb
					var los_f: Dictionary = fb if pow_a >= pow_b else fa
					var los_l: Dictionary = lb if pow_a >= pow_b else la

					win_f["wins"] = int(win_f.get("wins", 0)) + 1
					win_f["fame"] = int(win_f.get("fame", 0)) + 12 + size_tier * 4
					win_f["bravery"] = snappedf(clampf(float(win_f.get("bravery", STAT_MEAN)) + 1.4, STAT_MIN, STAT_MAX), 0.1)
					win_f["hp"] = clampf(float(win_f.get("hp", 100.0)) - rng.randf_range(6.0, 18.0), 30.0, 100.0)
					win_l["shows_supplied"] = int(win_l.get("shows_supplied", 0)) + 1
					win_l["reputation"] = clampi(int(win_l.get("reputation", 50)) + 1, 10, 100)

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

					los_f["losses"] = int(los_f.get("losses", 0)) + 1
					los_f["fame"] = int(los_f.get("fame", 0)) + 3
					los_f["hp"] = clampf(float(los_f.get("hp", 100.0)) - rng.randf_range(26.0, 48.0), 12.0, 80.0)
					los_f["injuries"] = int(los_f.get("injuries", 0)) + 1
					los_l["shows_supplied"] = int(los_l.get("shows_supplied", 0)) + 1

					# Authentic Roman verdict (missio vs iugula), calibrated to 1st-century AD.
					var verdict := ""
					if era_blood > 0.0:
						if rng.randf() < era_sine:
							verdict = "iugula"
							era_sine_bouts += 1
						else:
							# Distribute the era's extra deaths between no-mercy and ordinary bouts.
							var base_death := clampf(AI_LOSS_DEATH_CHANCE - (float(los_f.get("bravery", STAT_MEAN)) - STAT_MEAN) * AI_DEATH_BRAVERY_SLOPE, AI_DEATH_MIN, AI_DEATH_MAX)
							var target_death := minf(0.85, base_death + era_blood)
							var ordinary := clampf((target_death - era_sine) / maxf(0.01, 1.0 - era_sine), 0.0, 0.85)
							verdict = _roll_world_verdict(los_f, rng, ordinary - base_death)
					else:
						verdict = _roll_world_verdict(los_f, rng)
					if verdict == "iugula":
						los_f["alive"] = false
						arena_deaths += 1
						sponsor["treasury"] = int(sponsor["treasury"]) - death_comp
						los_l["treasury"] = int(los_l.get("treasury", 0)) + death_comp
						d_pol_to_lanista += death_comp
						if notable_events.size() < 2 and size_tier == 2:
							notable_events.append("%s defeated %s (iugula) at %s's munus in %s." % [
								str(win_f["name"]), str(los_f["name"]), str(sponsor["name"]), str(venue["name"])])
					bouts_fought += 1

				sponsor["games_hosted"] = int(sponsor.get("games_hosted", 0)) + 1
				sponsor["popularity"] = clampi(int(sponsor.get("popularity", 50)) + 3 + size_tier, 10, 100)

		# 3. Each ludus: 100-mean training, upkeep, medicus/valetudinarium healing,
		#    facility upgrades, insolvency check, and slave + free auctorati recruiting.
		var kept_ludi: Array = []
		for l in venue_ludi:
			var l_tier := clampi(int(l.get("ludus_tier", 0)), 0, 3)
			var inf_tier := clampi(int(l.get("infirmary_tier", 0)), 0, 2)
			var arm_tier := clampi(int(l.get("armoury_tier", 0)), 0, 2)
			var tools_tier := clampi(int(l.get("training_tools_tier", 0)), 0, 2)
			var tools_mult := FACILITY_TOOLS_MULT[tools_tier]
			var lan_bonus := 0.85 + 0.30 * float(l.get("talent", 1.0))

			var living: Array = []
			for f in l.get("fighters", []):
				if not bool(f.get("alive", true)):
					continue
				living.append(f)

			# Upkeep (hordearii food, guards, rent, facility maintenance) + healing.
			var food_upkeep := living.size() * 4  ## ASSUMED 4d per fighter/quarter.
			var fac_maint := FACILITY_LUDUS_MAINT[l_tier] + FACILITY_INFIRMARY_MAINT[inf_tier]
			var total_upkeep := food_upkeep + fac_maint
			if full_era and year < 80:
				# ASSUMED: early troupes were smaller household or travelling groups with lower overhead.
				var activity := FE.curve(FE.ACTIVITY, year, quarter)
				total_upkeep = int(round(float(total_upkeep) * lerpf(0.45, 1.0, clampf((activity - 0.30) / 0.70, 0.0, 1.0))))
				total_upkeep += int(era.get("security_cost", 0)) * living.size()
			if full_era and year < 80:
				# ASSUMED: aristocratic patrons retain troupes between occasional funeral munera.
				var retain_need := total_upkeep + 30 + maxi(0, int(l.get("target_size", 10)) - living.size()) * RECRUIT_SLAVE_COST
				var shortfall := retain_need - int(l.get("treasury", 0))
				if shortfall > 0:
					for patron in politicians:
						var available := maxi(0, int(patron.get("treasury", 0)) - 100)
						var grant := mini(shortfall, available)
						if grant > 0:
							patron["treasury"] = int(patron["treasury"]) - grant
							l["treasury"] = int(l.get("treasury", 0)) + grant
							d_pol_to_lanista += grant
							shortfall -= grant
						if shortfall <= 0:
							break
			var paid_upkeep := mini(int(l.get("treasury", 0)), total_upkeep)
			l["treasury"] = int(l.get("treasury", 0)) - paid_upkeep
			d_upkeep_medicus += paid_upkeep

			# Track persistent insolvency for non-imperial schools (natural market exit).
			if not bool(l.get("is_imperial", false)) and int(l.get("treasury", 0)) == 0 and paid_upkeep < int(total_upkeep / 2):
				l["insolvent_quarters"] = int(l.get("insolvent_quarters", 0)) + 1
			else:
				l["insolvent_quarters"] = 0

			# Train & heal surviving fighters on 100-mean scale (talent-driven physiological ceiling, ASSUMED).
			var heal_cost := FACILITY_INFIRMARY_HEAL_COST[inf_tier]
			var heal_amt := 26.0 if inf_tier == 0 else (38.0 if inf_tier == 1 else 52.0)
			var base_br := 96.5 + (lan_bonus - 1.0) * 16.0
			var base_c := base_br + (tools_mult - 1.0) * 22.0
			for f in living:
				var f_age := int(f["age"])
				var ftal := float(f["talent"])
				var age_f := growth_age_factor(f_age)

				# Job 66: shared per-stat physiological ceilings (same formula as player training).
				var fpots: Dictionary = f["potentials"] if f.has("potentials") else {}
				if fpots.is_empty():
					fpots = SF.backfill_potentials(str(f.get("name", "f")) + ":" + str(f.get("id", 0)), ftal, int(f.get("height_cm", int(SF.HEIGHT_MEAN_CM))), float(f.get("weight_kg", SF.WEIGHT_MEAN_KG)))
					f["potentials"] = fpots
				var c_sk := clampf(base_c + (float(fpots["skill"]) - 1.0) * 105.0, 72.0, 175.0) + 1.0
				var c_st := clampf(base_c + (float(fpots["strength"]) - 1.0) * 105.0, 72.0, 175.0)
				var c_sp := clampf(base_c + (float(fpots["speed"]) - 1.0) * 105.0, 72.0, 175.0)
				var c_en := clampf(base_c + (float(fpots["endurance"]) - 1.0) * 105.0, 72.0, 175.0)
				var c_tg := clampf(base_c + (float(fpots["toughness"]) - 1.0) * 105.0, 72.0, 175.0)
				var c_br := clampf(base_br + (float(fpots["bravery"]) - 1.0) * 105.0, 72.0, 175.0)
				var sk := float(f.get("skill", STAT_MEAN))
				var st := float(f.get("strength", STAT_MEAN))
				var sp := float(f.get("speed", STAT_MEAN))
				var en := float(f.get("endurance", STAT_MEAN))
				var tg := float(f.get("toughness", STAT_MEAN))
				var br := float(f.get("bravery", STAT_MEAN))

				var phys_decay := 0.0 if f_age <= 32 else (float(f_age - 32) * 0.35)
				var sk_decay := 0.0 if f_age <= 37 else (float(f_age - 37) * 0.18)

				var g_sk := (c_sk - sk) * (0.095 * age_f if sk < c_sk else 0.03)
				var g_st := (c_st - st) * (0.095 * age_f if st < c_st else 0.03)
				var g_sp := (c_sp - sp) * (0.095 * age_f if sp < c_sp else 0.03)
				var g_en := (c_en - en) * (0.095 * age_f if en < c_en else 0.03)
				var g_tg := (c_tg - tg) * (0.095 * age_f if tg < c_tg else 0.03)

				f["skill"] = snappedf(clampf(sk + g_sk * rng.randf_range(0.80, 1.20) - sk_decay, STAT_MIN, STAT_MAX), 0.1)
				f["strength"] = snappedf(clampf(st + g_st * rng.randf_range(0.80, 1.20) - phys_decay, STAT_MIN, STAT_MAX), 0.1)
				f["speed"] = snappedf(clampf(sp + g_sp * rng.randf_range(0.80, 1.20) - phys_decay, STAT_MIN, STAT_MAX), 0.1)
				f["endurance"] = snappedf(clampf(en + g_en * rng.randf_range(0.80, 1.20) - phys_decay, STAT_MIN, STAT_MAX), 0.1)
				f["toughness"] = snappedf(clampf(tg + g_tg * rng.randf_range(0.80, 1.20) - phys_decay * 0.7, STAT_MIN, STAT_MAX), 0.1)
				# Gentle drift toward personal grit/bravery potential when idle.
				f["bravery"] = snappedf(clampf(br + (c_br - br) * 0.025, STAT_MIN, STAT_MAX), 0.1)
				f["tier"] = _compute_fighter_tier(f)
				f["market_value"] = _compute_market_value(f)

				# Free gladiators spend 18% of peculium on urban living each quarter (ASSUMED sink).
				if str(f.get("status", "slave")) == "free" and int(f.get("peculium", 0)) > 20:
					f["peculium"] = maxi(10, int(round(float(int(f["peculium"])) * 0.82)))

				# Heal injured fighters via Outside Medicus or Valetudinarium.
				if float(f.get("hp", 100.0)) < 85.0:
					if int(l.get("treasury", 0)) >= heal_cost:
						l["treasury"] = int(l["treasury"]) - heal_cost
						d_upkeep_medicus += heal_cost
						f["hp"] = minf(100.0, float(f["hp"]) + heal_amt)
					else:
						f["hp"] = minf(100.0, float(f["hp"]) + 14.0)

			# Excess lanista wealth pays municipal taxes / patron fees (ASSUMED equilibrium sink).
			var lan_wealth_cap := 220 + l_tier * 100 + living.size() * 4  ## ASSUMED lanista savings threshold
			if int(l.get("treasury", 0)) > lan_wealth_cap:
				l["treasury"] = int(l["treasury"]) - int(round(float(int(l["treasury"]) - lan_wealth_cap) * 0.35))  ## ASSUMED surplus tax

			# Recruit new named slaves & free auctorati volunteers into open slots.
			var max_cap := FACILITY_LUDUS_ROSTER_CAP[clampi(int(l.get("ludus_tier", 0)), 0, 3)]
			var base_target := int(l.get("target_size", 10))
			var desired := mini(max_cap, base_target)
			if era_ban > 0:
				desired = maxi(2, int(round(float(desired) * float([1.0, 0.85, 0.72, 0.45][era_ban]))))  ## ASSUMED late-Empire contraction
			if full_era and era_ban > 0:
				# ASSUMED stronger contraction in the full-period simulation.
				desired = maxi(2, int(round(float(mini(max_cap, base_target)) * float([1.0, 0.75, 0.60, 0.45][era_ban]))))
			var hires_this_q := 0
			var max_hires_per_q := maxi(3, int(ceil(float(desired) * 0.50)))  ## ASSUMED quarterly hiring limit.
			var free_share := _free_share(str(arena_id))
			if not is_zero_approx(era_free):
				free_share = clampf(free_share + era_free, 0.03, 0.85)
			if full_era and year < 80:
				free_share = FE.free_target(year, quarter, _free_share(str(arena_id)), float(era.get("war_captive_surge", 0.0)))
			var free_now := 0
			for lf in living:
				if str(lf.get("status", "slave")) == "free":
					free_now += 1
			if full_era and FE.is_revolt(year, quarter) and FE.SOUTHERN_ITALY.has(str(arena_id)):
				max_hires_per_q = mini(max_hires_per_q, 1)  ## ASSUMED: revolt slows replacement hiring
			while living.size() < desired and hires_this_q < max_hires_per_q:
				var free_p := clampf(free_share - RECRUIT_FREE_OFFSET + (free_share * float(living.size() + 1) - float(free_now)) * RECRUIT_STATUS_FEEDBACK, 0.0, 1.0)
				if full_era and year < 80:
					free_p = clampf(free_share * 0.75 + (free_share * float(living.size() + 1) - float(free_now)) * RECRUIT_STATUS_FEEDBACK, 0.0, 1.0)  ## ASSUMED
				var want_free := rng.randf() < free_p
				var nf := _make_world_fighter(
					next_actor_id, arena_id, str(l["id"]), str(l["name"]), str(l["lanista"]),
					size_tier, taken_fighters, rng, true, want_free
				)
				var rec_cost := ET.recruit_cost(era, _recruit_cost(nf), want_free)
				if int(l.get("treasury", 0)) >= rec_cost:
					l["treasury"] = int(l["treasury"]) - rec_cost
					d_recruiting += rec_cost
					if want_free:
						# The signing bonus is paid to the free volunteer himself.
						nf["peculium"] = int(nf.get("peculium", 0)) + rec_cost
				elif living.size() >= maxi(4, int(desired / 2)):
					taken_fighters.erase(str(nf["name"]).to_lower())
					break
				else:
					# Civic / imperial patron advances minimal credit so the school stays viable.
					var patron_paid := false
					for patron in politicians:
						if int(patron.get("treasury", 0)) >= rec_cost:
							patron["treasury"] = int(patron["treasury"]) - rec_cost
							patron_paid = true
							break
					if want_free and patron_paid:
						nf["peculium"] = int(nf.get("peculium", 0)) + rec_cost
					d_recruiting += rec_cost
				next_actor_id += 1
				living.append(nf)
				hires_this_q += 1
				if want_free:
					free_entrants += 1
					free_now += 1
				else:
					slave_entrants += 1

			# Facility progression for profitable lanistae.
			var vacancies := maxi(0, int(l.get("target_size", 10)) - living.size())
			var reserve := 75 + living.size() * 6 + vacancies * RECRUIT_SLAVE_COST  ## ASSUMED: keep funds for upkeep and replacing lost fighters.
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
			elif l_tier < 3 and int(l.get("target_size", 10)) >= (18 if l_tier == 1 else 30) and int(l.get("treasury", 0)) >= FACILITY_LUDUS_COSTS[l_tier + 1] + reserve + 120:  ## ASSUMED minimum school sizes for expansion.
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
				upgraded_label = "upgraded to %s" % infirmary_tier_name(inf_tier + 1)
			if not upgraded_label.is_empty() and notable_events.size() < 2:
				notable_events.append("%s (%s) %s." % [str(l["lanista"]), str(venue["name"]), upgraded_label])

			l["fighters"] = living
			# Persist or fold insolvent non-imperial schools (only when another school exists at venue).
			if int(l.get("insolvent_quarters", 0)) >= 4 and not bool(l.get("is_imperial", false)) and venue_ludi.size() > 1:
				lanista_folds += 1
				var vacant_targets: Array = venue.get("vacant_school_targets", [])
				vacant_targets.append(int(l.get("target_size", 10)))
				venue["vacant_school_targets"] = vacant_targets
				for f in living:
					var absorbed := false
					for other_l in venue_ludi:
						if is_same(other_l, l) or int(other_l.get("insolvent_quarters", 0)) >= 4:
							continue
						var other_fs: Array = other_l.get("fighters", [])
						var other_cap := FACILITY_LUDUS_ROSTER_CAP[clampi(int(other_l.get("ludus_tier", 0)), 0, 3)]
						if other_fs.size() < other_cap:
							f["ludus_id"] = str(other_l["id"])
							f["ludus"] = str(other_l["name"])
							f["lanista"] = str(other_l["lanista"])
							other_fs.append(f)
							absorbed = true
							break
					if not absorbed:
						fighter_retirements += 1
			else:
				kept_ludi.append(l)

		venue["ludi"] = kept_ludi

	for note in notable_events:
		chronicle.append({
			"date": date_lbl,
			"kind": "world",
			"text": note,
		})

	ET.update_construction(world_state, year, quarter)
	era["tax_collected"] = int(era.get("tax_collected", 0)) + era_tax
	ET.finish(world_state)
	world_state["next_world_actor_id"] = next_actor_id
	var totals := world_population_totals(world_state)
	var total_circ := d_pol_to_lanista + d_to_fighters + d_upkeep_medicus + d_facility_upgrades + d_recruiting
	var total_deaths := arena_deaths + fighter_natural_deaths
	var total_recruits := slave_entrants + free_entrants
	return {
		"year": year,
		"quarter": quarter,
		"date": date_lbl,
		"venues_total": int(totals["venues"]),
		"munera_held": munera_held,
		"bouts_fought": bouts_fought,
		"deaths": total_deaths,
		"arena_deaths": arena_deaths,
		"fighter_natural_deaths": fighter_natural_deaths,
		"fighter_retirements": fighter_retirements,
		"lanista_natural_deaths": lanista_natural_deaths,
		"lanista_folds": lanista_folds,
		"politician_natural_deaths": politician_natural_deaths,
		"politician_retirements": politician_retirements,
		"facility_upgrades": facility_upgrades,
		"recruits_bought": total_recruits,
		"slave_entrants": slave_entrants,
		"free_entrants": free_entrants,
		"manumissions": manumissions,
		"lanista_entrants": lanista_entrants,
		"new_lanista_startups": new_lanista_startups,
		"politician_entrants": politician_entrants,
		"denarii_politician_to_lanista": d_pol_to_lanista,
		"denarii_to_fighters": d_to_fighters,
		"denarii_upkeep_and_medicus": d_upkeep_medicus,
		"denarii_facility_upgrades": d_facility_upgrades,
		"denarii_recruiting": d_recruiting,
		"total_denarii_circulated": total_circ,
		"lanista_tax": era_tax,
		"plague_deaths": era_plague_deaths,
		"sine_missione_bouts": era_sine_bouts,
		"mean_appearance_fee": float(era_fee_sum) / float(maxi(1, bouts_fought * 2)),
		"total_politicians": int(totals["politicians"]),
		"total_ludi": int(totals["ludi"]),
		"total_fighters": int(totals["fighters"]),
		"mean_skill": float(totals["mean_skill"]),
		"mean_strength": float(totals["mean_strength"]),
		"mean_endurance": float(totals["mean_endurance"]),
		"mean_bravery": float(totals["mean_bravery"]),
	}


static func world_population_totals(world_state: Dictionary) -> Dictionary:
	var amphs: Dictionary = world_state.get("amphitheatres", {})
	var venues := amphs.size()
	if bool(world_state.get("full_era", false)):
		venues = 0
		for aid in amphs:
			if FE.is_active(amphs[aid]):
				venues += 1
	var pols := 0
	var ludi := 0
	var fighters := 0
	var slaves := 0
	var free_glads := 0
	var treasury_sum := 0
	var sum_skl := 0.0
	var sum_str := 0.0
	var sum_end := 0.0
	var sum_brv := 0.0
	var sum_tal := 0.0
	var max_skl := 0.0
	var rented_yard := 0
	var no_inf := 0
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
			if int(l.get("ludus_tier", 0)) == 0:
				rented_yard += 1
			if int(l.get("infirmary_tier", 0)) == 0:
				no_inf += 1
			for f in l.get("fighters", []):
				if bool(f.get("alive", true)):
					fighters += 1
					treasury_sum += int(f.get("peculium", 0))
					var sk := float(f.get("skill", STAT_MEAN))
					sum_skl += sk
					sum_str += float(f.get("strength", STAT_MEAN))
					sum_end += float(f.get("endurance", STAT_MEAN))
					sum_brv += float(f.get("bravery", STAT_MEAN))
					sum_tal += float(f.get("talent", 1.0)) * 100.0
					if sk > max_skl:
						max_skl = sk
					if str(f.get("status", "slave")) == "free":
						free_glads += 1
					else:
						slaves += 1
	var inv := 1.0 / float(maxi(1, fighters))
	return {
		"venues": venues,
		"politicians": pols,
		"ludi": ludi,
		"fighters": fighters,
		"slaves": slaves,
		"free_gladiators": free_glads,
		"total_denarii_held": treasury_sum,
		"mean_skill": snappedf(sum_skl * inv, 0.1),
		"mean_strength": snappedf(sum_str * inv, 0.1),
		"mean_endurance": snappedf(sum_end * inv, 0.1),
		"mean_bravery": snappedf(sum_brv * inv, 0.1),
		"mean_talent_score": snappedf(sum_tal * inv, 0.1),
		"max_skill": snappedf(max_skl, 0.1),
		"rented_yard_ludi": rented_yard,
		"no_infirmary_ludi": no_inf,
	}

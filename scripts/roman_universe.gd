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
	return {
		"id": id_num,
		"name": chosen_name,
		"lanista": ludus_owner,
		"kind": kind,
		"tier": tier,
		"age": age,
		"wins": w,
		"losses": l,
		"fame": w * 12 + tier * 15,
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
	return {
		"ai_gladiators": pool,
		"rival_ludi": ludi,
		"chronicle": chronicle,
		"next_id": next_id,
	}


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

	# 5. Trim chronicle to MAX_CHRONICLE_ENTRIES.
	while chronicle.size() > MAX_CHRONICLE_ENTRIES:
		chronicle.remove_at(0)

	world_state["ai_gladiators"] = alive_pool
	world_state["rival_ludi"] = ludi
	world_state["chronicle"] = chronicle
	world_state["next_id"] = next_id
	return {
		"historical_events": new_events,
		"bouts_simulated": bouts_simulated,
		"active_munera_count": munera.size(),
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

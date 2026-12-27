extends RefCounted
## Job 56: deterministic, serializable historical era trends and dispatches.
## Sources: Fik Meijer, The Gladiators (chronology, Ch. 1-3, 5, 8-9, appendix).
## Meijer does not detail Nerva, Hadrian's laws, the Antonine and Cyprian plagues,
## or every imperial succession; those follow general Roman history.
## All gameplay magnitudes and all unrecorded quarters are ASSUMED.
## "_la" text uses Roman terminology; "_en" is plain English, matching Terminology.

const RN = preload("res://scripts/roman_names.gd")
const FE = preload("res://scripts/full_era.gd")
const MAX_RECENT := 3       ## ASSUMED
const MAX_LOG := 80         ## ASSUMED
const VERSION := 1

## ASSUMED: hold the AD 80-89 baseline, then rise toward Meijer/Ville's 3rd-century
## 50% loser fatality. 0.21 + 0.27 = 0.48.
const BLOODLUST_START_YEAR := 90
const BLOODLUST_PEAK_YEAR := 230
const BLOODLUST_MAX := 0.27
## Meijer Ch. 2: Marcus Aurelius imposed 25-35%; the Senate then replaced it with
## price caps. 30% is the ASSUMED midpoint.
const LANISTA_TAX := 0.30
const TAX_PROFIT_ALLOWANCE := 10   ## ASSUMED denarii of each appearance fee treated as costs.
const STONE_CAPACITY_GAIN := 0.25  ## ASSUMED
const MONUMENTAL_CAPACITY_GAIN := 0.50  ## ASSUMED
const CONSTRUCTION_COST := 60      ## ASSUMED denarii paid by the richest local politician.

## ASSUMED classification: these early provincial venues are treated as timber in AD 80.
const EARLY_TIMBER := ["tarragona", "carthage", "pula", "saintes"]
const REGIONS := ["Italy", "Sicily & Sardinia", "Gaul", "Hispania", "North Africa", "Alps, Rhine & Danube", "Istria & Dalmatia"]

## ASSUMED quarters unless noted. Format: id, year, quarter, category, important, venue, title, body, effect.
const EVENTS: Array = [
	["era_colosseum_80", 80, 2, "imperial", 1, "colosseum", "Titus Opens the Colosseum", "Emperor Titus inaugurates the Flavian Amphitheatre with a hundred days of munera.", "Rome's monumental arena becomes the centre of the imperial circuit."],
	["era_domitian_81", 81, 3, "imperial", 1, "colosseum", "Domitian Becomes Emperor", "Domitian succeeds Titus and expands Rome's imperial spectacles around the Colosseum and its ludi.", "Rome's imperial schools receive a small grant for their fighters."],
	["era_domitian_hypogeum", 86, 2, "construction", 0, "colosseum", "New Machinery Beneath the Colosseum", "Domitian adds underground passages and lifts beneath the Colosseum arena.", "Sea battles move away from the Colosseum to other sites."],
	["era_domitian_women", 89, 4, "culture", 0, "colosseum", "Domitian's Night Games", "Domitian stages a nocturnal spectacle with female gladiators fighting by torchlight.", "Rare women's exhibition bouts remain part of some programmes."],
	["era_nerva_96", 96, 3, "imperial", 1, "colosseum", "Nerva Orders Fiscal Restraint", "After Domitian's death, Nerva takes the throne and curtails imperial spending.", "Civic funding and the number of munera dip briefly."],
	["era_trajan_98", 98, 1, "imperial", 1, "colosseum", "Trajan Becomes Emperor", "Trajan succeeds Nerva and restores generous imperial patronage of the munera.", "Civic funding returns to normal levels."],
	["era_dacian_101", 101, 2, "war", 1, "colosseum", "Trajan's First Dacian War", "Trajan's legions cross the Danube and send Dacian prisoners to the slave markets.", "Slaves become cheaper, and more captives enter the ludi."],
	["era_dacian_105", 105, 2, "war", 1, "colosseum", "Trajan's Second Dacian War", "Trajan renews the war against Dacia, bringing another wave of war captives.", "Slave prices fall again and triumphal munera increase."],
	["era_triumph_107", 107, 2, "imperial", 1, "colosseum", "Trajan's Dacian Triumph", "Trajan celebrates his Dacian victory with 123 days of spectacular munera.", "Imperial spoils fund larger munera while Dacian captives fill the markets."],
	["era_parthian_113", 113, 4, "war", 0, "colosseum", "Trajan Marches Against Parthia", "Trajan opens a campaign in the East against the Parthian kingdom.", "Eastern captives add to the supply of slaves."],
	["era_hadrian_117", 117, 3, "imperial", 1, "colosseum", "Hadrian Secures the Frontiers", "Hadrian abandons further conquest and consolidates the Empire's borders.", "Fewer war captives arrive; lanistae sign more free auctorati."],
	["era_hadrian_sale", 119, 1, "economy", 1, "colosseum", "Hadrian Limits Sales to Lanistae", "Hadrian restricts masters from selling their slaves to lanistae without just cause.", "Fewer slaves are supplied, and slave prices rise."],
	["era_bar_kokhba_132", 132, 3, "war", 0, "colosseum", "Revolt in Judaea", "Hadrian sends legions to suppress the Bar Kokhba revolt in Judaea.", "A temporary supply of captives lowers slave prices."],
	["era_antoninus_138", 138, 3, "imperial", 1, "colosseum", "Antoninus Pius and the Long Peace", "Antoninus Pius inherits a peaceful Empire and renovates the Colosseum.", "Peaceful years encourage provincial building and free auctorati."],
	["era_antoninus_149", 149, 2, "culture", 0, "colosseum", "Exotic Beasts in Rome", "Antoninus Pius presents elephants, hyenas, lions, tigers and crocodiles in Rome.", "Spectators increasingly expect rare and exotic animals."],
	["era_marcus_161", 161, 1, "imperial", 1, "colosseum", "Marcus Aurelius Becomes Emperor", "Marcus Aurelius and Lucius Verus take power as war breaks out with Parthia.", "Frontier campaigns bring captives and strain imperial finances."],
	["era_plague_165", 165, 2, "calamity", 1, "colosseum", "The Antonine Plague", "A deadly pestilence spreads through the Empire as soldiers return from the East.", "More fighters die of disease, and cities spend less on munera."],
	["era_marcomannic_166", 166, 2, "war", 1, "carnuntum", "The Marcomannic Wars Begin", "Germanic peoples attack across the Danube, and Rome fights a long northern war.", "Northern captives reach the markets while war drains civic purses."],
	["era_tax_177", 177, 1, "economy", 1, "italica", "Marcus Aurelius Taxes the Lanistae", "Facing war costs, Marcus Aurelius taxes the earnings of gladiator managers and agents.", "Lanistae pay 30% of their assessed profits to the state."],
	["era_price_cap_177", 177, 3, "economy", 1, "italica", "Senate Caps Gladiator Prices", "The Senate replaces the tax with price limits, recorded on bronze at Italica.", "Appearance fees and slave prices are capped for every ludus."],
	["era_plague_end_181", 181, 1, "calamity", 0, "colosseum", "The Great Plague Subsides", "The Antonine plague finally recedes after years of loss across the Empire.", "Disease deaths fall and civic funding recovers."],
	["era_commodus_180", 180, 1, "imperial", 1, "colosseum", "Commodus Becomes Emperor", "Commodus succeeds Marcus Aurelius and makes peace on the northern frontier.", "Lavish Roman munera return to the Colosseum."],
	["era_commodus_185", 185, 4, "culture", 1, "colosseum", "Commodus Fights in the Arena", "Commodus enters the arena himself, styling himself Hercules.", "Rome hosts more munera, and crowds grow less willing to grant missio."],
	["era_severus_193", 193, 2, "imperial", 1, "colosseum", "Septimius Severus Takes Power", "After a year of civil war, Septimius Severus, a devotee of gladiator shows, rules Rome.", "Imperial patronage of the munera continues."],
	["era_women_ban_200", 200, 1, "culture", 1, "colosseum", "Women Banned from the Arena", "Septimius Severus forbids women to fight as gladiators.", "Women's exhibition bouts end throughout the Empire."],
	["era_caracalla_211", 211, 1, "imperial", 0, "colosseum", "Caracalla Becomes Emperor", "Caracalla succeeds his father Septimius Severus.", "The imperial court continues to sponsor munera."],
	["era_macrinus_217", 217, 2, "imperial", 0, "colosseum", "Macrinus Becomes Emperor", "Macrinus takes the throne after the assassination of Caracalla.", "A short and uncertain reign begins."],
	["era_fire_217", 217, 3, "calamity", 1, "colosseum", "Fire Ravages the Colosseum", "Lightning sets the Colosseum's wooden upper seating ablaze and damages the stone below.", "Rome's munera move to other arenas until the Colosseum reopens."],
	["era_reopen_223", 223, 1, "construction", 1, "colosseum", "The Colosseum Reopens", "After repairs under Heliogabalus and Alexander Severus, the Colosseum reopens with celebrations.", "Rome's munera return to the Flavian Amphitheatre."],
	["era_gordian_230", 230, 2, "culture", 0, "el_djem", "Lavish Shows Amid Provincial Decline", "Gordianus stages lavish shows while many provincial towns can no longer afford grand munera.", "Provincial civic funding begins to decline."],
	["era_crisis_235", 235, 2, "war", 1, "trier", "The Third-Century Crisis", "Maximinus Thrax seizes power as invasions and civil wars unsettle the Empire.", "Frontier fighting brings some captives, but provincial funding weakens."],
	["era_cyprian_249", 249, 2, "calamity", 1, "carthage", "Pestilence Returns to the Empire", "A new epidemic spreads through cities already weakened by war.", "Disease deaths rise and civic purses shrink for several years."],
	["era_probus_281", 281, 3, "imperial", 1, "colosseum", "Probus Stages Grand Games", "Emperor Probus turns the Circus Maximus into an artificial forest for a great hunt.", "A brief imperial celebration increases munera in Rome."],
	["era_constantine_306", 306, 3, "imperial", 0, "trier", "Constantine Rises to Power", "Constantine is proclaimed emperor by his troops in the western provinces.", "The balance of imperial power begins to shift."],
	["era_constantine_325", 325, 4, "imperial", 1, "colosseum", "Constantine Restricts Arena Sentences", "Constantine issues an edict against condemning people to fight in the arena.", "Fewer condemned slaves enter the ludi, and fewer schools open."],
	["era_valentinian_367", 367, 1, "imperial", 1, "colosseum", "Christians Spared Arena Sentences", "Valentinian I forbids condemning Christians to the arena.", "The supply of condemned fighters shrinks further."],
	["era_theodosius_393", 393, 1, "culture", 0, "colosseum", "Christianity and the Old Festivals", "Under Theodosius, Christian opposition weakens the old public festivals.", "Cities spend less on gladiatorial munera."],
	["era_honorius_399", 399, 1, "imperial", 1, "colosseum", "Honorius Moves Against Gladiator Schools", "Honorius is said to have banned gladiator schools, reducing the supply of trained fighters.", "Many schools close and new school openings are sharply reduced."],
	["era_telemachus_404", 404, 1, "imperial", 1, "colosseum", "Telemachus and the End of Rome's Games", "The monk Telemachus leaps into the arena to protest; Honorius bans gladiators from Rome.", "The Colosseum stops hosting gladiator munera, and most schools close."]
]

const EMPERORS: Array = [
	[-27, 1, "Augustus"],
	[14, 3, "Tiberius"],
	[37, 1, "Caligula"],
	[41, 1, "Claudius"],
	[54, 4, "Nero"],
	[68, 2, "Galba"],
	[69, 4, "Vespasian"],
	[79, 2, "Titus"],
	[81, 3, "Domitian"],
	[96, 3, "Nerva"],
	[98, 1, "Trajan"],
	[117, 3, "Hadrian"],
	[138, 3, "Antoninus Pius"],
	[161, 1, "Marcus Aurelius"],
	[180, 1, "Commodus"],
	[193, 2, "Septimius Severus"],
	[211, 1, "Caracalla"],
	[217, 2, "Macrinus"],
	[218, 2, "Heliogabalus"],
	[222, 1, "Alexander Severus"],
	[235, 1, "Maximinus Thrax"],
	[238, 2, "Gordian III"],
	[244, 1, "Philip the Arab"],
	[249, 3, "Decius"],
	[251, 2, "Trebonianus Gallus"],
	[253, 3, "Valerian"],
	[260, 2, "Gallienus"],
	[268, 3, "Claudius Gothicus"],
	[270, 2, "Aurelian"],
	[275, 3, "Tacitus"],
	[276, 2, "Probus"],
	[282, 3, "Carus"],
	[283, 3, "Carinus"],
	[284, 4, "Diocletian"],
	[305, 2, "Constantius I"],
	[306, 3, "Constantine"],
	[337, 2, "Constantius II"],
	[361, 4, "Julian"],
	[363, 2, "Jovian"],
	[364, 1, "Valentinian I"],
	[375, 4, "Gratian"],
	[379, 1, "Theodosius I"],
	[395, 1, "Honorius"],
	[423, 3, "Valentinian III"],
	[455, 1, "Petronius Maximus"],
	[455, 3, "Avitus"],
	[457, 1, "Majorian"],
	[461, 4, "Libius Severus"],
	[467, 2, "Anthemius"],
	[472, 3, "Olybrius"],
	[473, 1, "Glycerius"],
	[474, 2, "Julius Nepos"],
	[475, 4, "Romulus Augustulus"],
	[476, 3, "None"]
]

## ASSUMED intensities and quarters. Format: start year, quarter, end year, quarter, intensity, name.
const WARS: Array = [
	[101, 2, 102, 4, 1.0, "First Dacian War"],
	[105, 2, 106, 4, 1.0, "Second Dacian War"],
	[107, 1, 108, 2, 0.85, "Dacian Triumph"],
	[113, 4, 117, 2, 0.45, "Parthian War"],
	[132, 3, 135, 4, 0.4, "Bar Kokhba Revolt"],
	[161, 2, 166, 1, 0.4, "Parthian War"],
	[166, 2, 175, 4, 0.65, "Marcomannic Wars"],
	[177, 1, 180, 1, 0.55, "Marcomannic Wars"],
	[193, 2, 197, 1, 0.35, "Severan Civil Wars"],
	[208, 1, 211, 1, 0.3, "Severan Campaign in Britain"],
	[235, 2, 237, 4, 0.35, "Third-Century Frontier Wars"],
	[250, 1, 253, 4, 0.35, "Gothic Invasions"],
	[260, 1, 262, 4, 0.3, "Third-Century Invasions"],
	[270, 2, 273, 4, 0.35, "Aurelian's Campaigns"]
]

static var _by_year: Dictionary = {}

static func stamp(year: int, quarter: int) -> int:
	return year * 4 + clampi(quarter, 1, 4) - 1


## Historical calendar: 1 BC is followed directly by AD 1; there is no year 0.
static func format_year(year: int, latin: bool = false) -> String:
	if year < 0:
		return ("%d a.C.n." if latin else "%d BC") % absi(year)
	var y := maxi(1, year)
	return ("%d p.C.n." if latin else "AD %d") % y


static func next_quarter(year: int, quarter: int) -> Array[int]:
	if quarter < 4:
		return [year, quarter + 1]
	var y := year + 1
	if y == 0:
		y = 1
	return [y, 1]


static func _index() -> void:
	if not _by_year.is_empty():
		return
	for e in EVENTS:
		var y := int(e[1])
		if not _by_year.has(y):
			_by_year[y] = []
		(_by_year[y] as Array).append(e)


static func unit(key: String) -> float:
	# Mix the bits: the plain name hash changes only slightly between consecutive years.
	var h := RN.stable_hash(key)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	h = (h ^ (h >> 7)) * 668265263
	h = h ^ (h >> 15)
	return float(absi(h) % 10000) / 10000.0


static func english(text: String) -> String:
	var t := Terminology.to_english(text)
	for pair in [
		["Acta Diurna", "Daily News"], ["auctorati", "volunteers"], ["auctoramentum", "volunteer contract"],
		["lanistae", "trainers"], ["Lanistae", "Trainers"], ["ludi", "gladiator schools"],
		["Ludi", "Gladiator schools"], ["sine missione", "no-mercy"], ["Pax Romana", "Roman Peace"],
		["editores", "sponsors"], ["Editor", "Sponsor"]
	]:
		t = t.replace(str(pair[0]), str(pair[1]))
	return t


static func pick(en: String, la: String) -> String:
	return la if Terminology.use_latin() else en


static func event_text(e: Dictionary, field: String) -> String:
	var la := str(e.get(field + "_la", ""))
	return la if Terminology.use_latin() else str(e.get(field + "_en", la))


static func emperor_at(year: int, quarter: int) -> String:
	var now := stamp(year, quarter)
	var name := "Roman Senate (Republic)"
	for e in EMPERORS:
		if stamp(int(e[0]), int(e[1])) <= now:
			name = str(e[2])
		else:
			break
	return name


static func bloodlust_at(year: int, quarter: int) -> float:
	if year < BLOODLUST_START_YEAR:
		return 0.0
	var t := float(stamp(year, quarter) - stamp(BLOODLUST_START_YEAR, 1)) / float((BLOODLUST_PEAK_YEAR - BLOODLUST_START_YEAR) * 4)
	return snappedf(clampf(t, 0.0, 1.0) * BLOODLUST_MAX, 0.0001)


static func ban_stage_at(year: int, quarter: int) -> int:
	var now := stamp(year, quarter)
	if now >= stamp(399, 1):
		return 3
	if now >= stamp(367, 1):
		return 2
	if now >= stamp(325, 4):
		return 1
	return 0


static func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"current_emperor": "Titus",
		"year": 80,
		"quarter": 1,
		"crowd_bloodlust_mod": 0.0,
		"sine_missione_chance": 0.0,
		"war_captive_surge": 0.0,
		"war_name": "",
		"pax_romana_pressure": 0.0,
		"volunteer_trend": 0.0,
		"free_share_mod": 0.0,
		"slave_price_mult": 1.0,
		"fee_inflation": 0.0,
		"price_cap_active": false,
		"lanista_tax_rate": 0.0,
		"tax_collected": 0,
		"plague_severity": 0.0,
		"plague_region": "",
		"arena_disruption": {},
		"late_empire_ban_stage": 0,
		"female_gladiators_allowed": true,
		"female_exhibitions": 0,
		"civic_mult": 1.0,
		"demand_mult": 1.0,
		"skirmish_until": -100000,
		"skirmish_strength": 0.0,
		"fever_until": -100000,
		"fever_region": "",
		"fired": [],
		"pending": [],
		"dismissed": "",
		"last_stamp": -100000,
		"inflation_announced": false,
		"volunteers_announced": false,
		"bloodlust_announced": 0,
		"diverted_munera": 0,
	}


static func _war_at(now: int) -> Array:
	var best: Array = [0.0, ""]
	for w in WARS:
		if now >= stamp(int(w[0]), int(w[1])) and now <= stamp(int(w[2]), int(w[3])):
			if float(w[4]) > float(best[0]):
				best = [float(w[4]), str(w[5])]
	return best


## Backfills new and legacy saves. Legacy saves are brought to their current date
## without replaying past dispatches.
static func ensure(world: Dictionary, year: int, quarter: int = 1, initial: bool = false) -> void:
	var amphs = world.get("amphitheatres", {})
	if world.get("era_state") is Dictionary and int((world["era_state"] as Dictionary).get("version", 0)) == VERSION \
			and world.get("recent_events") is Array and world.get("chronicle_log") is Array:
		var es: Dictionary = world["era_state"]
		if amphs is Dictionary and int(es.get("venue_count", -1)) == (amphs as Dictionary).size():
			return
	var fresh := not (world.get("era_state") is Dictionary)
	var d := defaults()
	if fresh:
		world["era_state"] = d
	else:
		var old: Dictionary = world["era_state"]
		for k in d:
			if not old.has(k):
				old[k] = d[k]
	if not (world.get("recent_events") is Array):
		world["recent_events"] = []
	if not (world.get("chronicle_log") is Array):
		world["chronicle_log"] = []
	var state: Dictionary = world["era_state"]
	var now := stamp(year, quarter)
	if fresh and FE.enabled(world):
		state["full_era"] = true
	if fresh:
		state["year"] = year
		state["quarter"] = quarter
		var fired: Array = []
		var initial_events: Array = EVENTS
		if FE.enabled(world):
			initial_events = FE.EVENTS + EVENTS
		for e in initial_events:
			var t := stamp(int(e[1]), int(e[2]))
			if t < now or (t == now and not initial):
				fired.append(str(e[0]))
		state["fired"] = fired
		# Reconstruct long-running pressures for a later starting era or legacy save.
		if year >= BLOODLUST_START_YEAR:
			var peaceful := 0
			var pax := 0.0
			var trend := 0.0
			for t in range(stamp(BLOODLUST_START_YEAR, 1), now):
				var w := _war_at(t)
				if float(w[0]) >= 0.5:
					pax = maxf(0.0, pax - 0.006)  ## ASSUMED
				else:
					pax = minf(1.0, pax + 0.0045)  ## ASSUMED
					trend = minf(0.08, trend + 0.00025)  ## ASSUMED
					peaceful += 1
			state["pax_romana_pressure"] = pax
			state["volunteer_trend"] = trend
			if year < 177 or (year == 177 and now < stamp(177, 3)):
				state["fee_inflation"] = clampf(float(year - 90) * 0.0035, 0.0, 0.35)  ## ASSUMED
			else:
				state["fee_inflation"] = 0.0
		state["volunteers_announced"] = year >= 140
		state["inflation_announced"] = year >= 150
		state["bloodlust_announced"] = 2 if year >= 210 else (1 if year >= 140 else 0)
		_update_state(state, year, quarter, false)
		if not initial:
			state["last_stamp"] = now
	if amphs is Dictionary:
		for aid in amphs:
			var v = amphs[aid]
			if v is Dictionary:
				seed_venue(v, str(aid), year)
		state["venue_count"] = (amphs as Dictionary).size()
	if fresh and initial:
		_fire_scheduled(world, year, quarter)
		_update_state(state, year, quarter, false)
		finish(world)


static func seed_venue(v: Dictionary, aid: String, year: int) -> void:
	if v.has("structure") and v.has("tier"):
		return
	var data := HistoricalData.get_amphitheatre(aid)
	var built := int(data.get("era_year", 80))
	var structure := "stone"
	if aid == "colosseum":
		structure = "monumental"
	elif aid != "pompeii":
		var was_timber := built > 80 or EARLY_TIMBER.has(aid)
		if was_timber:
			# ASSUMED: a world started or loaded long after a venue's date finds it already rebuilt.
			if year <= 80 or year < maxi(built, 82) + 10:
				structure = "timber"
	var cap := int(v.get("capacity_num", data.get("capacity_num", 0)))
	v["structure"] = structure
	v["tier"] = structure_tier(structure)
	v["base_capacity_num"] = cap
	v["seating_multiplier"] = 1.0
	v["munera_count"] = int(v.get("munera_count", 0))
	v["civic_building_fund"] = 0.0
	v["upgraded_year"] = 0


static func structure_tier(structure: String) -> int:
	match structure:
		"timber":
			return 0
		"monumental":
			return 2
		_:
			return 1


static func emit(world: Dictionary, id: String, year: int, quarter: int, category: String,
		title: String, body: String, effect: String, aid: String = "", important: bool = true) -> void:
	var e := {
		"id": id,
		"year": year,
		"quarter": quarter,
		"category": category,
		"title_en": english(title),
		"title_la": title,
		"body_en": english(body),
		"body_la": body,
		"effect_en": english(effect),
		"effect_la": effect,
		"amphitheatre_id": aid,
		"important": important,
	}
	(world["era_state"]["pending"] as Array).append(e)


static func _fire_scheduled(world: Dictionary, year: int, quarter: int) -> void:
	_index()
	var state: Dictionary = world["era_state"]
	var fired: Array = state["fired"]
	var now := stamp(year, quarter)
	var scheduled: Array = _by_year.get(year, [])
	if bool(state.get("full_era", false)) and year < 80:
		scheduled = scheduled.duplicate()
		for pe in FE.EVENTS:
			if int(pe[1]) == year:
				scheduled.append(pe)
	for e in scheduled:
		var id := str(e[0])
		if int(e[2]) <= quarter and not fired.has(id):
			fired.append(id)
			emit(world, id, year, quarter, str(e[3]), str(e[6]), str(e[7]), str(e[8]), str(e[5]), bool(e[4]))
			if id == "era_domitian_81":
				var amphs: Dictionary = world.get("amphitheatres", {})
				if amphs.has("colosseum"):
					for l in amphs["colosseum"].get("ludi", []):
						if bool(l.get("is_imperial", false)):
							l["treasury"] = int(l.get("treasury", 0)) + 20  ## ASSUMED imperial grant
	# Minor successions are recorded without interrupting the player.
	var previous := str(state.get("current_emperor", ""))
	var current := emperor_at(year, quarter)
	if not bool(state.get("full_era", false)) and current == FE.REPUBLIC:
		current = "Roman Republic"
	if previous != current and int(state.get("last_stamp", -100000)) > -100000:
		var announced := false
		for p in state["pending"]:
			if str(p["category"]) == "imperial" and int(p["year"]) == year:
				announced = true
		if not announced:
			var sid := "era_accession_%d_%d" % [year, quarter]
			if not fired.has(sid):
				fired.append(sid)
				emit(world, sid, year, quarter, "imperial", "%s Becomes Emperor" % current,
					"%s succeeds %s as ruler of Rome." % [current, previous],
					"The imperial court changes hands; the ludi continue their munera.", "colosseum", false)
	state["current_emperor"] = current


static func _update_state(s: Dictionary, year: int, quarter: int, advance: bool) -> void:
	var now := stamp(year, quarter)
	s["year"] = year
	s["quarter"] = quarter
	s["current_emperor"] = emperor_at(year, quarter)
	if not bool(s.get("full_era", false)) and str(s["current_emperor"]) == FE.REPUBLIC:
		s["current_emperor"] = "Roman Republic"  # Preserve legacy pre-AD 80 careers.

	var blood := bloodlust_at(year, quarter)
	if year >= 185 and year <= 192:
		blood += 0.02  ## ASSUMED: Commodus's reign.
	if year >= 325:
		blood = maxf(0.0, blood - 0.03 * float(ban_stage_at(year, quarter)))  ## ASSUMED late decline.
	s["crowd_bloodlust_mod"] = blood
	s["sine_missione_chance"] = snappedf(blood * 0.30, 0.0001)  ## ASSUMED share of no-mercy bouts.

	var w := _war_at(now)
	if bool(s.get("full_era", false)) and year < 80:
		w = FE.war_at(year, quarter)
	var war := float(w[0])
	var war_name := str(w[1])
	if now <= int(s.get("skirmish_until", -100000)) and float(s.get("skirmish_strength", 0.0)) > war:
		war = float(s["skirmish_strength"])
		war_name = "Frontier skirmish"
	s["war_captive_surge"] = war
	s["war_name"] = war_name

	var pax := float(s.get("pax_romana_pressure", 0.0))
	var trend := float(s.get("volunteer_trend", 0.0))
	if advance and year >= 90:
		if float(w[0]) >= 0.5:
			pax = maxf(0.0, pax - 0.006)  ## ASSUMED
		elif war <= 0.0:
			pax = minf(1.0, pax + 0.0045)  ## ASSUMED
			trend = minf(0.08, trend + 0.00025)  ## ASSUMED long-term rise in volunteers.
	s["pax_romana_pressure"] = pax
	s["volunteer_trend"] = trend

	var ban := ban_stage_at(year, quarter)
	s["late_empire_ban_stage"] = ban
	var hadrian := 0.03 if now >= stamp(119, 1) else 0.0  ## ASSUMED
	var ban_free: float = [0.0, 0.05, 0.08, 0.12][ban]  ## ASSUMED
	s["free_share_mod"] = clampf(0.14 * pax + trend + hadrian + ban_free - 0.13 * war, -0.30, 0.40)  ## ASSUMED
	var price := 1.0 + 0.30 * pax + (0.10 if now >= stamp(119, 1) else 0.0) - 0.35 * war  ## ASSUMED
	s["slave_price_mult"] = clampf(price, 0.55, 1.60)

	s["lanista_tax_rate"] = LANISTA_TAX if now >= stamp(177, 1) and now < stamp(177, 3) else 0.0
	s["price_cap_active"] = now >= stamp(177, 3)

	var plague := 0.0
	var region := ""
	if now >= stamp(165, 2) and year <= 180:
		plague = 1.0 if year <= 172 else 0.65  ## ASSUMED
		region = "Empire"
	elif year >= 249 and year <= 262:
		plague = 0.60  ## ASSUMED
		region = "Empire"
	elif now <= int(s.get("fever_until", -100000)):
		plague = 0.50  ## ASSUMED regional fever
		region = str(s.get("fever_region", ""))
	s["plague_severity"] = plague
	s["plague_region"] = region

	if now >= stamp(217, 3) and now < stamp(223, 1):
		# Meijer Ch. 3: closed from August AD 217 until AD 223.
		s["arena_disruption"] = {
			"amphitheatre_id": "colosseum",
			"diverted_to": "capua",
			"quarters_remaining": stamp(223, 1) - now,
			"cause": "fire",
		}
	else:
		s["arena_disruption"] = {}

	s["female_gladiators_allowed"] = year < 200

	var civic := 1.0
	var demand := 1.0
	if now >= stamp(96, 3) and now < stamp(98, 1):
		civic -= 0.08  ## ASSUMED Nerva restraint
		demand -= 0.05
	if year >= 101 and year <= 108 and war > 0.0:
		civic += 0.06 * war  ## ASSUMED Dacian spoils
	demand += 0.06 * war  ## ASSUMED triumphal demand
	if year >= 180 and year <= 192:
		civic += 0.03  ## ASSUMED Commodus patronage
	if year >= 235:
		# Meijer Ch. 8: third-century economic decline, especially in the provinces.
		civic -= minf(0.15, 0.05 + float(year - 235) * 0.001)  ## ASSUMED
		demand -= minf(0.10, 0.03 + float(year - 235) * 0.0007)  ## ASSUMED
	civic -= [0.0, 0.05, 0.10, 0.25][ban]  ## ASSUMED
	demand -= [0.0, 0.08, 0.15, 0.35][ban]  ## ASSUMED
	if bool(s.get("full_era", false)):
		if year < 80:
			# ASSUMED early-era magnitudes; milestones from Meijer Ch. 1.
			demand = FE.curve(FE.ACTIVITY, year, quarter) * (1.0 + 0.04 * war)
			civic = 1.0
			if year >= -122 and year < -22:
				civic += 0.04  ## ASSUMED political competition after Gracchus
			if year == -65 or year == -46:
				demand += 0.10
				civic += 0.08
			if year >= -42:
				civic += 0.03  ## ASSUMED public funding
			if now >= stamp(14, 3) and year < 37:
				civic -= 0.08  ## Tiberius tightened the games budget (Meijer Ch. 1)
				demand -= 0.06
			if year >= 37 and year < 41:
				demand += 0.04
			if year == 44:
				demand += 0.06
			s["female_gladiators_allowed"] = year >= 54  # Meijer: Nero introduced women.
			s["security_cost"] = 0
			if FE.is_revolt(year, quarter) or (year >= -70 and year <= -60):
				s["security_cost"] = 2 if FE.is_revolt(year, quarter) else 1  ## ASSUMED denarii per fighter
			s["imperial_monopoly"] = year >= -22
			if now >= stamp(64, 3) and now < stamp(66, 1):
				s["arena_disruption"] = {
					"amphitheatre_id": "colosseum",
					"diverted_to": "capua",
					"quarters_remaining": stamp(66, 1) - now,
					"cause": "fire",
				}
		else:
			s["security_cost"] = 0
	s["civic_mult"] = civic
	s["demand_mult"] = demand


static func begin(world: Dictionary, year: int, quarter: int) -> Dictionary:
	ensure(world, year, quarter, false)
	var s: Dictionary = world["era_state"]
	var now := stamp(year, quarter)
	world["recent_events"] = []
	s["pending"] = []

	# Occasional minor frontier skirmishes and rare regional fevers. ASSUMED rates.
	if year >= 80 and int(s.get("late_empire_ban_stage", 0)) < 3:
		var major := float(_war_at(now)[0]) > 0.0
		var early := year < 90
		var skirmish := false
		if year == 83 and quarter == 3:
			skirmish = true  # Domitian's campaign against the Chatti (general Roman history).
		elif not early and not major and quarter == 2 and now - int(s.get("skirmish_until", -100000)) >= 12:  ## ASSUMED cooldown
			skirmish = unit("skirmish:%d" % year) < 0.16  ## ASSUMED
		if skirmish and now > int(s.get("skirmish_until", -100000)):
			s["skirmish_until"] = now + 2  ## ASSUMED three quarters
			s["skirmish_strength"] = 0.08 if early else 0.25  ## ASSUMED
			var frontier: Array = ["trier", "carnuntum", "xanten", "budapest"]
			var aid := str(frontier[int(unit("front:%d" % year) * float(frontier.size())) % frontier.size()])
			var place := str(HistoricalData.get_amphitheatre(aid).get("name", aid))
			emit(world, "era_skirmish_%d" % year, year, quarter, "war", "Fighting on the Frontier",
				"Roman troops repel raiders near %s and capture a number of prisoners." % place,
				"A small wave of captives briefly lowers slave prices.", aid, early)

		if not early and quarter == 3 and not (year >= 165 and year <= 180) and not (year >= 249 and year <= 262):
			if now - int(s.get("fever_until", -100000)) >= 32 and unit("fever:%d" % year) < 0.07:  ## ASSUMED rare outbreaks
				var reg := str(REGIONS[int(unit("fever_region:%d" % year) * float(REGIONS.size())) % REGIONS.size()])
				s["fever_until"] = now + 3  ## ASSUMED four quarters
				s["fever_region"] = reg
				emit(world, "era_fever_%d" % year, year, quarter, "calamity", "Fever in %s" % reg,
					"A seasonal fever spreads through the towns and ludi of %s." % reg,
					"Regional mortality rises and local munera funding falls for one year.", "", true)

	_fire_scheduled(world, year, quarter)

	# Organic fee inflation: politicians with surplus wealth bid up renowned ludi.
	if year >= 90:
		var inflation := float(s.get("fee_inflation", 0.0))
		if bool(s.get("price_cap_active", false)) or now >= stamp(177, 3):
			inflation = maxf(0.0, inflation - 0.02)  ## ASSUMED: caps unwind inflated fees.
		else:
			var bidding := bidding_pressure(world)
			inflation = minf(0.40, inflation + 0.00025 + 0.0011 * bidding)  ## ASSUMED
		s["fee_inflation"] = inflation
	_update_state(s, year, quarter, true)

	if not bool(s["inflation_announced"]) and float(s["fee_inflation"]) >= 0.15:
		s["inflation_announced"] = true
		emit(world, "era_inflation_%d" % year, year, quarter, "economy", "Star Gladiators Command Higher Fees",
			"Rival editores outbid one another to hire the most renowned ludi.",
			"Appearance fees rise, especially for star fighters.", "", true)
	if not bool(s["volunteers_announced"]) and float(s["pax_romana_pressure"]) >= 0.45:
		s["volunteers_announced"] = true
		emit(world, "era_volunteers_%d" % year, year, quarter, "culture", "More Free Men Sign as Auctorati",
			"With fewer war captives during the Pax Romana, lanistae turn to free volunteers.",
			"Slaves cost more, and a larger share of recruits are free auctorati.", "", true)
	var blood := float(s["crowd_bloodlust_mod"])
	var announced := int(s["bloodlust_announced"])
	if announced == 0 and blood >= 0.09:
		s["bloodlust_announced"] = 1
		emit(world, "era_bloodlust_1", year, quarter, "culture", "Crowds Grow Less Merciful",
			"Spectators demand greater courage before granting a defeated gladiator missio.",
			"Defeated fighters are more likely to die.", "", true)
	elif announced == 1 and blood >= 0.23:
		s["bloodlust_announced"] = 2
		emit(world, "era_bloodlust_2", year, quarter, "culture", "No-Mercy Bouts Spread",
			"More editores stage sine missione contests in which the loser is not spared.",
			"About half of defeated fighters now face death.", "", true)

	if bool(s["female_gladiators_allowed"]) and year >= 80 and quarter == 4 and unit("women:%d" % year) < 0.25:  ## ASSUMED rare exhibitions
		s["female_exhibitions"] = int(s["female_exhibitions"]) + 1

	s["last_stamp"] = now
	return s


static func bidding_pressure(world: Dictionary) -> float:
	var amphs: Dictionary = world.get("amphitheatres", {})
	var stars := 0
	var schools := 0
	var rich := 0
	var pols := 0
	for aid in amphs:
		var v: Dictionary = amphs[aid]
		for l in v.get("ludi", []):
			schools += 1
			if int(l.get("reputation", 0)) >= 70:  ## ASSUMED renowned ludus
				stars += 1
		for p in v.get("politicians", []):
			pols += 1
			if int(p.get("treasury", 0)) >= 400:  ## ASSUMED wealthy sponsor
				rich += 1
	return clampf(0.5 * float(stars) / float(maxi(1, schools)) + 0.5 * float(rich) / float(maxi(1, pols)), 0.0, 1.0)


## Fees for one bout. Returns [appearance fee per fighter, winner purse].
static func bout_fees(s: Dictionary, v: Dictionary, base_app: int, base_win: int) -> Array:
	var app := base_app
	var win := base_win
	var inflation := float(s.get("fee_inflation", 0.0))
	if inflation > 0.0:
		var star := false
		for l in v.get("ludi", []):
			if int(l.get("reputation", 0)) >= 70:
				star = true
				break
		var mult := 1.0 + inflation * (1.25 if star else 0.75)  ## ASSUMED star premium
		app = int(round(float(base_app) * mult))
	var structure := str(v.get("structure", "stone"))
	if int(v.get("upgraded_year", 0)) != 0:
		win += 2 if structure == "monumental" else 1  ## ASSUMED regional purse increase
	if bool(s.get("price_cap_active", false)):
		app = mini(app, price_cap(base_app))
	return [app, win]


static func price_cap(base_app: int) -> int:
	return base_app + 1  ## ASSUMED game-scale equivalent of the AD 177 price limits.


static func lanista_tax(s: Dictionary, app_fee: int) -> int:
	var rate := float(s.get("lanista_tax_rate", 0.0))
	if rate <= 0.0:
		return 0
	return maxi(0, int(round(float(maxi(0, app_fee - TAX_PROFIT_ALLOWANCE)) * rate)))


static func recruit_cost(s: Dictionary, base: int, is_free: bool) -> int:
	if is_free:
		return base
	var cost := maxi(5, int(round(float(base) * float(s.get("slave_price_mult", 1.0)))))  ## ASSUMED minimum
	if bool(s.get("price_cap_active", false)):
		cost = mini(cost, base + 2)  ## ASSUMED cap on slave purchases
	return cost


static func venue_plague(s: Dictionary, region: String) -> float:
	var p := float(s.get("plague_severity", 0.0))
	if p <= 0.0:
		return 0.0
	var pr := str(s.get("plague_region", ""))
	return p if pr == "Empire" or pr == region else 0.0


static func school_target(s: Dictionary, v: Dictionary, year: int) -> int:
	var base := int(v.get("target_ludi_count", 2))
	var ban := int(s.get("late_empire_ban_stage", 0))
	if ban <= 0:
		return base
	if str(v.get("arena_id", "")) == "colosseum" and year >= 404:
		return 1
	match ban:
		1:
			return maxi(1, base - (1 if base >= 3 else 0))
		2:
			return maxi(1, base - 1)
		_:
			return maxi(1, int(base / 2))


## Records a hosted munus and upgrades at most one amphitheatre per quarter.
static func record_show(world: Dictionary, v: Dictionary, aid: String, year: int, quarter: int) -> void:
	v["munera_count"] = int(v.get("munera_count", 0)) + 1
	var s: Dictionary = world["era_state"]
	var disruption: Dictionary = s.get("arena_disruption", {})
	if not disruption.is_empty() and str(disruption.get("amphitheatre_id", "")) == aid:
		s["diverted_munera"] = int(s.get("diverted_munera", 0)) + 1
		v["last_host_arena"] = str(disruption.get("diverted_to", "capua"))
		var amphs: Dictionary = world.get("amphitheatres", {})
		var host := str(v["last_host_arena"])
		if amphs.has(host):
			amphs[host]["hosted_diverted_munera"] = int(amphs[host].get("hosted_diverted_munera", 0)) + 1
	else:
		v["last_host_arena"] = aid


static func update_construction(world: Dictionary, year: int, quarter: int) -> void:
	var s: Dictionary = world["era_state"]
	var amphs: Dictionary = world.get("amphitheatres", {})
	var ban := int(s.get("late_empire_ban_stage", 0))
	var upgraded := false
	if bool(s.get("full_era", false)) and year < 80:
		_update_early_construction(world, year, quarter)
		return
	for aid in amphs:
		var v: Dictionary = amphs[aid]
		if bool(s.get("full_era", false)) and not FE.is_active(v):
			continue
		if str(aid) == "pompeii" and year >= 79:
			continue
		var structure := str(v.get("structure", "stone"))
		var wealth := 0
		var richest: Dictionary = {}
		for p in v.get("politicians", []):
			wealth += int(p.get("treasury", 0))
			if richest.is_empty() or int(p.get("treasury", 0)) > int(richest.get("treasury", 0)):
				richest = p
		var next := ""
		if structure == "timber":
			next = "stone"
		elif structure == "stone" and int(v.get("size_tier", 0)) >= 1 and year >= 150 and str(aid) != "colosseum":
			next = "monumental"
		if next == "":
			continue
		# ASSUMED civic accumulation from local wealth; plague and late bans slow it.
		var gain := 1.0 + minf(1.0, float(wealth) / 2000.0)
		gain *= 1.0 - 0.5 * venue_plague(s, str(v.get("region", "")))
		if ban > 0:
			gain *= 0.25
		v["civic_building_fund"] = float(v.get("civic_building_fund", 0.0)) + gain
		if upgraded or ban >= 2:
			continue
		var data := HistoricalData.get_amphitheatre(str(aid))
		var built := int(data.get("era_year", 80))
		var earliest := maxi(82, built)
		var need_fund := 12.0  ## ASSUMED
		var need_shows := 4    ## ASSUMED
		if next == "monumental":
			earliest = maxi(150, built + 20)
			need_fund = 160.0 + 40.0 * unit("monument:%s" % str(aid))  ## ASSUMED
			need_shows = 60  ## ASSUMED
		if year < earliest:
			continue
		if float(v["civic_building_fund"]) < need_fund or int(v["munera_count"]) < need_shows:
			continue
		if richest.is_empty() or int(richest.get("treasury", 0)) < CONSTRUCTION_COST + 100:
			continue
		richest["treasury"] = int(richest["treasury"]) - CONSTRUCTION_COST
		v["structure"] = next
		v["tier"] = structure_tier(next)
		v["upgraded_year"] = year
		v["civic_building_fund"] = 0.0
		var base := int(v.get("base_capacity_num", v.get("capacity_num", 0)))
		var mult := 1.0 + (MONUMENTAL_CAPACITY_GAIN if next == "monumental" else STONE_CAPACITY_GAIN)
		v["seating_multiplier"] = mult
		if base > 0:
			v["capacity_num"] = int(round(float(base) * mult))
		var city := str(v.get("city", data.get("name", aid)))
		var seats := "Seating grows to %d" % int(v["capacity_num"]) if base > 0 else "Seating grows by %d%%" % int(round((mult - 1.0) * 100.0))
		var title := "%s Dedicates a Stone Amphitheatre" % city if next == "stone" else "%s Expands Its Amphitheatre" % city
		var body := "%s replaces its timber arena with a permanent stone amphitheatre." % city if next == "stone" else "%s enlarges its stone amphitheatre into a monumental arena." % city
		emit(world, "era_build_%s_%s" % [str(aid), next], year, quarter, "construction", title, body,
			"%s; winner purses rise by %d denarii." % [seats, 2 if next == "monumental" else 1],
			str(aid), next == "stone" and (year < 90 or unit("announce:%s" % str(aid)) < 0.35))
		upgraded = true


## Pre-AD 80 construction: no stone amphitheatre before Pompeii (80 BC).
static func _update_early_construction(world: Dictionary, year: int, quarter: int) -> void:
	if year < -80:
		return
	var amphs: Dictionary = world.get("amphitheatres", {})
	var upgraded := false
	for aid in amphs:
		var v: Dictionary = amphs[aid]
		if not FE.is_active(v) or str(aid) == "colosseum" or str(v.get("structure", "")) != "timber":
			continue
		var sy := FE.stone_year(str(aid))
		if sy >= 80 or year < sy:
			continue
		if upgraded:
			continue
		var richest: Dictionary = {}
		for p in v.get("politicians", []):
			if richest.is_empty() or int(p.get("treasury", 0)) > int(richest.get("treasury", 0)):
				richest = p
		if richest.is_empty() or int(richest.get("treasury", 0)) < CONSTRUCTION_COST + 100:
			continue
		richest["treasury"] = int(richest["treasury"]) - CONSTRUCTION_COST
		FE.set_structure(v, "stone", year)
		var city := str(v.get("city", aid))
		emit(world, "era_build_%s_stone" % str(aid), year, quarter, "construction",
			"%s Dedicates a Stone Amphitheatre" % city,
			"%s replaces its timber arena with a permanent stone amphitheatre." % city,
			"Seating grows to %d; winner purses rise by 1 denarius." % int(v["capacity_num"]) if int(v["capacity_num"]) > 0 else "Winner purses rise by 1 denarius.",
			str(aid), false)
		upgraded = true


static func finish(world: Dictionary) -> void:
	var s: Dictionary = world["era_state"]
	var pending: Array = s.get("pending", [])
	var log: Array = world["chronicle_log"]
	var important: Array = []
	var minor: Array = []
	for e in pending:
		log.append(e)
		if bool(e.get("important", false)):
			important.append(e)
		else:
			minor.append(e)
	while log.size() > MAX_LOG:
		log.remove_at(0)
	var recent: Array = important + minor
	if recent.size() > MAX_RECENT:
		recent = recent.slice(0, MAX_RECENT)
	world["recent_events"] = recent
	s["pending"] = []
	# Fired ids only need to remember historical events; bound the list for long saves.
	var fired: Array = s.get("fired", [])
	if fired.size() > 200:
		s["fired"] = fired.slice(fired.size() - 200)


static func dispatch_key(world: Dictionary) -> String:
	var ids: Array[String] = []
	for e in world.get("recent_events", []):
		if e is Dictionary and bool(e.get("important", false)):
			ids.append(str(e.get("id", "")))
	return ",".join(ids)


static func date_label(year: int, quarter: int, latin: bool = false) -> String:
	return "%s · Q%d" % [format_year(year, latin), quarter]


static func status_line(world: Dictionary, year: int, quarter: int, force_latin: bool = false) -> String:
	var s: Dictionary = world.get("era_state", {})
	if s.is_empty():
		return ""
	var mods: Array[String] = []
	var war := float(s.get("war_captive_surge", 0.0))
	if war > 0.0:
		mods.append("War Captives +%d%%" % int(round(war * 100.0)))
	var pax := float(s.get("pax_romana_pressure", 0.0))
	if pax >= 0.05:
		mods.append("Pax Romana %d%%" % int(round(pax * 100.0)))
	if bool(s.get("price_cap_active", false)):
		mods.append("Price Cap")
	elif float(s.get("fee_inflation", 0.0)) >= 0.05:
		mods.append("Fee Inflation +%d%%" % int(round(float(s["fee_inflation"]) * 100.0)))
	if float(s.get("lanista_tax_rate", 0.0)) > 0.0:
		mods.append("Lanista Tax %d%%" % int(round(float(s["lanista_tax_rate"]) * 100.0)))
	if float(s.get("plague_severity", 0.0)) > 0.0:
		mods.append("Plague (%s)" % str(s.get("plague_region", "")))
	if not (s.get("arena_disruption", {}) as Dictionary).is_empty():
		mods.append("Rome Arena Closed" if year < 80 else "Colosseum Closed")
	if int(s.get("late_empire_ban_stage", 0)) > 0:
		mods.append("Arena Restrictions %d/3" % int(s["late_empire_ban_stage"]))
	var blood := float(s.get("crowd_bloodlust_mod", 0.0))
	mods.append("Crowd Bloodlust %d%%" % int(round((0.21 + blood) * 100.0)))
	var ruler := str(s.get("current_emperor", ""))
	var ruler_label := ruler if ruler == FE.REPUBLIC else "Emperor %s" % ruler
	if bool(s.get("full_era", false)) and FE.is_revolt(year, quarter):
		mods.append("Spartacus Revolt")
	var text := "%s · %s · %s" % [ruler_label, date_label(year, quarter, force_latin), " · ".join(mods)]
	return text if force_latin or Terminology.use_latin() else english(text)

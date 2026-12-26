class_name HistoricalData
extends RefCounted
## Sprint 4 (Job 32): Historical Amphitheatres catalog & Roman Gladiator
## Timeline (264 BC - AD 404).
##
## Every venue dimension, capacity, location, and chronology milestone is
## sourced from Fik Meijer, "The Gladiators: History's Most Deadly Sport"
## (List of Amphitheatres, Chronology, Introduction, Chapters 1 & 3).
## Any figure not explicitly stated in Meijer (such as Capua / Nimes capacity
## or western provincial upper end dates around AD 400) is explicitly marked
## ESTIMATED in comments and labels per truthful-simulation rules.

const DEFAULT_ARENA_ID := "colosseum"

const AMPHITHEATRE_ORDER: Array[String] = [
	"pompeii",
	"capua",
	"puteoli",
	"colosseum",
	"verona",
	"arles",
	"nimes",
	"el_djem",
]

## Visual palette & landmark hints applied by Arena.set_arena(id).
## Colosseum uses Color.WHITE across all layers so the original default look
## is 100% preserved.
const AMPHITHEATRES: Dictionary = {
	"pompeii": {
		"id": "pompeii",
		"name": "Pompeii",
		"latin_name": "Amphitheatrum Pompeianum",
		"location": "Pompeii, Campania, Italy",
		"exterior": "135 x 104 m",
		"arena_floor": "66 x 34 m",
		"dimensions": "Exterior: 135 x 104 m  |  Arena: 66 x 34 m",
		"capacity": "~12,000 spectators",
		"capacity_num": 12000,
		"games_from": "c. 80 BC",
		"games_to": "AD 79",
		"games_period": "c. 80 BC - AD 79",
		"era_year": -80,
		"picture_path": "res://assets/art/amphitheatres/pompeii.png",
		"summary": "The oldest surviving stone Roman amphitheatre, funded by local magistrates. Famous for the AD 59 riot with Nuceria that triggered a ten-year ban, before Vesuvius buried the city in AD 79.",
		"arena_theme": {
			"sky_tint": Color(1.04, 0.99, 0.93),
			"upper_tint": Color(1.05, 0.93, 0.84),
			"velarium_tint": Color(1.08, 0.88, 0.82),
			"stands_tint": Color(1.04, 0.95, 0.88),
			"podium_tint": Color(1.04, 0.94, 0.86),
			"landmark": "vesuvius",
		},
	},
	"capua": {
		"id": "capua",
		"name": "Capua",
		"latin_name": "Amphitheatrum Campanum",
		"location": "Capua, Campania, Italy",
		"exterior": "170 x 140 m",
		"arena_floor": "Not listed in Meijer",
		"dimensions": "Exterior: 170 x 140 m  (2nd largest in Italy)",
		# ESTIMATED: Meijer lists 170 x 140 m exterior (second only to Rome's 188 x 156 m)
		# without stating an exact seat count.
		"capacity": "~40,000 spectators (est.)",
		"capacity_num": 40000,
		"games_from": "c. AD 80",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 80 - c. AD 400 (earlier stone arena from late 2nd c. BC)",
		"era_year": -73,
		"picture_path": "res://assets/art/amphitheatres/capua.png",
		"summary": "Heartland of Campanian gladiator schools and site of Spartacus's 73 BC breakout. Rebuilt in AD 70-80 into Italy's second-largest stone amphitheatre.",
		"arena_theme": {
			"sky_tint": Color(1.05, 1.01, 0.92),
			"upper_tint": Color(1.04, 0.98, 0.88),
			"velarium_tint": Color(0.98, 0.82, 0.82),
			"stands_tint": Color(1.03, 0.98, 0.90),
			"podium_tint": Color(1.05, 0.98, 0.86),
			"landmark": "campania_hills",
		},
	},
	"puteoli": {
		"id": "puteoli",
		"name": "Puteoli (Pozzuoli)",
		"latin_name": "Amphitheatrum Flavium Puteolanum",
		"location": "Pozzuoli (Puteoli), Campania, Italy",
		"exterior": "149 x 116 m",
		"arena_floor": "75 x 42 m",
		"dimensions": "Exterior: 149 x 116 m  |  Arena: 75 x 42 m",
		"capacity": "28,000+ spectators",
		"capacity_num": 28000,
		"games_from": "c. AD 80",
		# ESTIMATED upper bound from western imperial decline.
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 80 - c. AD 400 (earlier arena late 1st c. BC)",
		"era_year": 75,
		"picture_path": "res://assets/art/amphitheatres/puteoli.png",
		"summary": "Funded by wealthy merchant guilds in the port city near Naples. Its intact underground vaults still preserve animal pens and hoisting shafts.",
		"arena_theme": {
			"sky_tint": Color(0.93, 1.03, 1.08),
			"upper_tint": Color(1.04, 1.04, 1.02),
			"velarium_tint": Color(0.76, 0.92, 1.12),
			"stands_tint": Color(1.02, 1.03, 1.02),
			"podium_tint": Color(1.04, 1.02, 0.96),
			"landmark": "coastal_bay",
		},
	},
	"colosseum": {
		"id": "colosseum",
		"name": "Colosseum",
		"latin_name": "Amphitheatrum Flavium",
		"location": "Rome, Italy",
		"exterior": "188 x 156 m",
		"arena_floor": "80 x 54 m",
		"dimensions": "Exterior: 188 x 156 m  |  Arena: 80 x 54 m",
		"capacity": "~50,000 spectators",
		"capacity_num": 50000,
		"games_from": "AD 80",
		"games_to": "AD 404",
		"games_period": "AD 80 - AD 404",
		"era_year": 80,
		"picture_path": "res://assets/art/amphitheatres/colosseum.png",
		"summary": "Rome's monumental Flavian amphitheatre, inaugurated by Titus in AD 80 with 100 days of games. Hosted imperial spectacles until gladiator combat ended in AD 404.",
		"arena_theme": {
			"sky_tint": Color.WHITE,
			"upper_tint": Color.WHITE,
			"velarium_tint": Color.WHITE,
			"stands_tint": Color.WHITE,
			"podium_tint": Color.WHITE,
			"landmark": "none",
		},
	},
	"verona": {
		"id": "verona",
		"name": "Verona",
		"latin_name": "Arena di Verona",
		"location": "Verona, Northern Italy",
		"exterior": "152 x 103 m",
		"arena_floor": "74 x 44 m",
		"dimensions": "Exterior: 152 x 103 m  |  Arena: 74 x 44 m",
		"capacity": "~25,000 spectators",
		"capacity_num": 25000,
		"games_from": "c. AD 80",
		# ESTIMATED upper bound from western imperial decline.
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 80 - c. AD 400",
		"era_year": 80,
		"picture_path": "res://assets/art/amphitheatres/verona.png",
		"summary": "Built in northern Italy with three storeys of pink-tinted limestone arcades, 72 entrances, and 64 flights of steps serving 25,000 visitors.",
		"arena_theme": {
			"sky_tint": Color(0.95, 0.99, 1.06),
			"upper_tint": Color(1.08, 0.92, 0.91),
			"velarium_tint": Color(1.02, 0.80, 0.88),
			"stands_tint": Color(1.06, 0.93, 0.92),
			"podium_tint": Color(1.04, 0.94, 0.92),
			"landmark": "alpine_ridge",
		},
	},
	"arles": {
		"id": "arles",
		"name": "Arles",
		"latin_name": "Arelate",
		"location": "Arles (Arelate), Gallia Narbonensis, France",
		"exterior": "136 x 107 m",
		"arena_floor": "72 x 43 m",
		"dimensions": "Exterior: 136 x 107 m  |  Arena: 72 x 43 m",
		"capacity": "~23,000 spectators",
		"capacity_num": 23000,
		"games_from": "c. AD 80",
		# ESTIMATED upper bound from western imperial decline.
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 80 - c. AD 400",
		"era_year": 82,
		"picture_path": "res://assets/art/amphitheatres/arles.png",
		"summary": "Twin Provencal amphitheatre in Gallia Narbonensis designed by the same architect as Nimes. Part of the old city was cleared to seat 23,000 spectators.",
		"arena_theme": {
			"sky_tint": Color(0.92, 1.01, 1.08),
			"upper_tint": Color(1.07, 1.02, 0.88),
			"velarium_tint": Color(1.10, 0.92, 0.74),
			"stands_tint": Color(1.05, 1.00, 0.88),
			"podium_tint": Color(1.05, 1.00, 0.88),
			"landmark": "provence_cypress",
		},
	},
	"nimes": {
		"id": "nimes",
		"name": "Nimes",
		"latin_name": "Nemausus",
		"location": "Nimes (Nemausus), Gallia Narbonensis, France",
		"exterior": "132 x 101 m",
		"arena_floor": "69 x 38 m",
		"dimensions": "Exterior: 132 x 101 m  |  Arena: 69 x 38 m",
		# ESTIMATED: Meijer Ch. 3 notes Nimes is slightly smaller than Arles (23,000)
		# and designed by the same architect.
		"capacity": "~21,000 spectators (est.)",
		"capacity_num": 21000,
		"games_from": "c. AD 80",
		# ESTIMATED upper bound from western imperial decline.
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 80 - c. AD 400",
		"era_year": 85,
		"picture_path": "res://assets/art/amphitheatres/nimes.png",
		"summary": "Sister venue to Arles and one of the best-preserved Roman amphitheatres, famed for its two-tier arched facade, colonnades, and stairway system.",
		"arena_theme": {
			"sky_tint": Color(0.92, 1.00, 1.07),
			"upper_tint": Color(1.06, 1.05, 1.02),
			"velarium_tint": Color(0.94, 0.80, 1.04),
			"stands_tint": Color(1.05, 1.04, 1.01),
			"podium_tint": Color(1.04, 1.02, 0.98),
			"landmark": "provence_cypress",
		},
	},
	"el_djem": {
		"id": "el_djem",
		"name": "El Djem",
		"latin_name": "Thysdrus",
		"location": "El Djem (Thysdrus), Africa Proconsularis, Tunisia",
		"exterior": "149 x 124 m",
		"arena_floor": "65 m long",
		"dimensions": "Exterior: 149 x 124 m  |  Arena: 65 m long",
		"capacity": "~40,000 spectators",
		"capacity_num": 40000,
		"games_from": "c. AD 230",
		# ESTIMATED upper bound from western imperial decline.
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 230 - c. AD 400",
		"era_year": 230,
		"picture_path": "res://assets/art/amphitheatres/el_djem.png",
		"summary": "Monumental 3rd-century North African amphitheatre built under Gordianus I, seating nearly 40,000 spectators at the height of Thysdrus's prosperity.",
		"arena_theme": {
			"sky_tint": Color(1.16, 0.97, 0.76),
			"upper_tint": Color(1.12, 0.96, 0.74),
			"velarium_tint": Color(1.15, 0.88, 0.66),
			"stands_tint": Color(1.12, 0.96, 0.76),
			"podium_tint": Color(1.14, 0.96, 0.74),
			"landmark": "desert_palms",
		},
	},
}

## Chronological milestones of Roman gladiator games (264 BC - AD 404),
## strictly ordered by numeric year (negative = BC). Sourced from Meijer's Chronology.
const TIMELINE: Array[Dictionary] = [
	{
		"year": -264,
		"date_label": "264 BC",
		"title": "First Roman Funeral Games",
		"summary": "Three pairs of gladiators fight at the Forum Boarium in Rome to honour the late Brutus Pera, launching nearly seven centuries of Roman arena combat.",
		"arena_id": "pompeii",
	},
	{
		"year": -80,
		"date_label": "c. 80 BC",
		"title": "Pompeii Stone Amphitheatre",
		"summary": "Campanian towns pioneer permanent stone venues; Pompeii builds the oldest surviving stone amphitheatre, seating 12,000 spectators.",
		"arena_id": "pompeii",
	},
	{
		"year": -73,
		"date_label": "73-71 BC",
		"title": "Spartacus Revolt at Capua",
		"summary": "Gladiators break out of Lentulus Batiatus's school in Capua, sparking a two-year uprising across Italy before Rome crushes the revolt.",
		"arena_id": "capua",
	},
	{
		"year": -42,
		"date_label": "42 BC",
		"title": "Official State Games",
		"summary": "Gladiator shows shift from private funeral tributes to public spectacles organized directly by Roman authorities.",
		"arena_id": "capua",
	},
	{
		"year": -27,
		"date_label": "27 BC - AD 14",
		"title": "Augustus's Games Calendar",
		"summary": "Emperor Augustus schedules official games in March and December and curbs private senatorial shows, making the arena an imperial institution.",
		"arena_id": "puteoli",
	},
	{
		"year": 80,
		"date_label": "AD 80",
		"title": "Colosseum Inauguration",
		"summary": "Emperor Titus opens Rome's Flavian Amphitheatre with 100 days of games, triggering a building boom from Puteoli and Verona to Arles and Nimes.",
		"arena_id": "colosseum",
	},
	{
		"year": 107,
		"date_label": "AD 107-109",
		"title": "Peak Under Trajan",
		"summary": "Trajan celebrates his Dacian triumph with 123 days of spectacles involving roughly 10,000 gladiators — the all-time height of the games.",
		"arena_id": "colosseum",
	},
	{
		"year": 177,
		"date_label": "AD 177",
		"title": "Marcus Aurelius's Price Decree",
		"summary": "Runaway demand forces Rome to cap gladiator fees across five price tiers so provincial editors can still afford to stage shows.",
		"arena_id": "verona",
	},
	{
		"year": 404,
		"date_label": "AD 399-404",
		"title": "End of the Gladiator Games",
		"summary": "Emperor Honorius is said to close the gladiator schools in AD 399; after the monk Telemachus leaps into the arena in AD 404, gladiator fights vanish from the Colosseum.",
		"arena_id": "el_djem",
	},
]


static func amphitheatre_ids() -> Array[String]:
	return AMPHITHEATRE_ORDER.duplicate()


static func all_amphitheatres() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in AMPHITHEATRE_ORDER:
		out.append(AMPHITHEATRES[id])
	return out


static func has_amphitheatre(id: String) -> bool:
	return AMPHITHEATRES.has(id)


static func get_amphitheatre(id: String) -> Dictionary:
	if AMPHITHEATRES.has(id):
		return AMPHITHEATRES[id]
	return AMPHITHEATRES[DEFAULT_ARENA_ID]


static func arena_title_banner(id: String) -> String:
	var data := get_amphitheatre(id)
	return "%s  |  %s" % [str(data["name"]).to_upper(), str(data["games_period"]).split(" (")[0]]


static func all_timeline() -> Array[Dictionary]:
	return TIMELINE.duplicate()


static func get_milestone(index: int) -> Dictionary:
	var idx := clampi(index, 0, TIMELINE.size() - 1)
	return TIMELINE[idx]


## Maps Career progression (role, bout_number, lanista_wins) to an active
## historical amphitheatre so fighters travel from Campanian schools to imperial
## monuments across the Empire.
static func career_arena_for(role: int, bout_num: int, lanista_wins: int = 0) -> String:
	match role:
		0: # CareerState.Role.SLAVE
			if bout_num <= 2:
				return "pompeii"
			elif bout_num <= 4:
				return "capua"
			else:
				return "puteoli"
		1: # CareerState.Role.FREE_GLADIATOR
			if bout_num <= 2:
				return "verona"
			elif bout_num <= 4:
				return "arles"
			elif bout_num == 5:
				return "nimes"
			else:
				return "colosseum"
		_: # CareerState.Role.LANISTA
			if lanista_wins <= 1:
				return "capua"
			elif lanista_wins <= 3:
				return "verona"
			elif lanista_wins == 4:
				return "nimes"
			elif lanista_wins == 5:
				return "colosseum"
			else:
				return "el_djem" if (lanista_wins % 2 == 0) else "colosseum"


## Maps Career progression to the current historical timeline milestone index
## (0..TIMELINE.size()-1).
static func career_timeline_index_for(role: int, bout_num: int, lanista_wins: int = 0) -> int:
	match role:
		0: # SLAVE: early Republic & Capua era (80 BC -> 42 BC)
			if bout_num <= 2:
				return 1 # c. 80 BC Pompeii
			elif bout_num <= 4:
				return 2 # 73-71 BC Spartacus at Capua
			else:
				return 3 # 42 BC State games
		1: # FREE_GLADIATOR: Augustan -> Flavian -> Trajan peak
			if bout_num <= 2:
				return 4 # 27 BC - AD 14 Augustus
			elif bout_num <= 4:
				return 5 # AD 80 Colosseum & imperial boom
			else:
				return 6 # AD 107-109 Trajan peak
		_: # LANISTA: High Empire -> Late Empire
			if lanista_wins <= 2:
				return 6 # AD 107-109 Trajan peak
			elif lanista_wins <= 5:
				return 7 # AD 177 Marcus Aurelius decree
			else:
				return 8 # AD 399-404 End of the games


## Returns all arena IDs unlocked so far in a career run.
static func unlocked_arena_ids_for_career(role: int, bout_num: int, lanista_wins: int = 0) -> Array[String]:
	var unlocked: Array[String] = []
	if role == 0:
		unlocked.append("pompeii")
		if bout_num >= 3:
			unlocked.append("capua")
		if bout_num >= 5:
			unlocked.append("puteoli")
	elif role == 1:
		unlocked.append_array(["pompeii", "capua", "puteoli", "verona"])
		if bout_num >= 3:
			unlocked.append("arles")
		if bout_num >= 5:
			unlocked.append("nimes")
		if bout_num >= 6:
			unlocked.append("colosseum")
	else:
		unlocked.append_array(["pompeii", "capua", "puteoli", "verona", "arles", "nimes", "colosseum"])
		if lanista_wins >= 6:
			unlocked.append("el_djem")
	return unlocked

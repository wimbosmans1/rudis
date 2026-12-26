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

## Display / Free Play cycle order. The original 8 Sprint 4 venues stay first
## (and keep their IDs) so existing saves and the default cycle are unchanged;
## the remaining venues from Meijer's List of Amphitheatres follow, grouped by region.
const AMPHITHEATRE_ORDER: Array[String] = [
	"pompeii",
	"capua",
	"puteoli",
	"colosseum",
	"verona",
	"arles",
	"nimes",
	"el_djem",
	"albenga",
	"milan",
	"ancona",
	"rimini",
	"lecce",
	"lucera",
	"arezzo",
	"albano_laziale",
	"frascati",
	"sutri",
	"nocera",
	"paestum",
	"puteoli_republican",
	"cagliari",
	"catania",
	"syracuse",
	"frejus",
	"cimiez",
	"lyon",
	"saintes",
	"perigueux",
	"limoges",
	"bordeaux",
	"merida",
	"italica",
	"tarragona",
	"carthage",
	"leptis_magna",
	"augst",
	"avenches",
	"windisch",
	"trier",
	"xanten",
	"carnuntum",
	"budapest",
	"pula",
	"split",
]

## Atlas region groups, in display order.
const REGIONS: Array[String] = [
	"Italy",
	"Sicily & Sardinia",
	"Gaul",
	"Hispania",
	"North Africa",
	"Alps, Rhine & Danube",
	"Istria & Dalmatia",
]

## Every entry in Fik Meijer's "List of Amphitheatres" appendix (45 entries;
## Pozzuoli/Puteoli is listed twice, as two successive buildings).
const MEIJER_APPENDIX_COUNT := 45

## Visual palette & landmark hints applied by Arena.set_arena(id).
## Colosseum uses Color.WHITE across all layers so the original default look
## is 100% preserved.
const AMPHITHEATRES: Dictionary = {
	"pompeii": {
		"id": "pompeii",
		"region": "Italy",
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
		"picture_placeholder": false,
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
		"region": "Italy",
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
		"picture_placeholder": false,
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
		"region": "Italy",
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
		"picture_placeholder": false,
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
		"region": "Italy",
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
		"picture_placeholder": false,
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
		"region": "Italy",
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
		"picture_placeholder": false,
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
		"region": "Gaul",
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
		"picture_placeholder": false,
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
		"region": "Gaul",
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
		"picture_placeholder": false,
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
		"region": "North Africa",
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
		"picture_placeholder": false,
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
	"albenga": {
		"id": "albenga",
		"name": "Albenga",
		"latin_name": "Albingaunum",
		"location": "Albenga, Northern Italy",
		"region": "Italy",
		"exterior": "Unknown",
		"arena_floor": "70 x 50 m",
		"dimensions": "Arena: 70 x 50 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "third century",
		"games_from": "3rd century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "3rd century AD - c. AD 400 (est.)",
		"era_year": 250,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/verona.png",
		"picture_placeholder": true,
		"summary": "A late northern Italian amphitheatre on the Ligurian coast, dated by Meijer to the third century AD, with a listed arena floor of 70 by 50 metres.",
		"arena_theme": {
			"sky_tint": Color(0.95, 0.99, 1.06),
			"upper_tint": Color(1.02, 0.98, 0.94),
			"velarium_tint": Color(0.96, 0.86, 0.86),
			"stands_tint": Color(1.01, 0.98, 0.95),
			"podium_tint": Color(1.00, 0.97, 0.94),
			"landmark": "alpine_ridge",
		},
	},
	"albano_laziale": {
		"id": "albano_laziale",
		"name": "Albano Laziale",
		"latin_name": "Albanum",
		"location": "Albano Laziale, Central Italy",
		"region": "Italy",
		"exterior": "Unknown",
		"arena_floor": "67 x 45 m",
		"dimensions": "Arena: 67 x 45 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 200",
		"games_from": "c. AD 200",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 200 - c. AD 400 (est.)",
		"era_year": 200,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/colosseum.png",
		"picture_placeholder": true,
		"summary": "Built around AD 200 in the Alban Hills near Rome, beside the imperial camp of the Legio II Parthica. Meijer lists its arena floor as 67 by 45 metres.",
		"arena_theme": {
			"sky_tint": Color(1.00, 1.00, 0.98),
			"upper_tint": Color(1.03, 0.99, 0.92),
			"velarium_tint": Color(1.02, 0.84, 0.80),
			"stands_tint": Color(1.02, 0.99, 0.93),
			"podium_tint": Color(1.03, 0.99, 0.92),
			"landmark": "campania_hills",
		},
	},
	"ancona": {
		"id": "ancona",
		"name": "Ancona",
		"latin_name": "Ancona",
		"location": "Ancona, Northeastern Italy",
		"region": "Italy",
		"exterior": "111 x 97 m",
		"arena_floor": "Unknown",
		"dimensions": "Exterior: 111 x 97 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 120",
		"games_from": "c. AD 120",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 120 - c. AD 400 (est.)",
		"era_year": 120,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/verona.png",
		"picture_placeholder": true,
		"summary": "An Adriatic port amphitheatre dated to about AD 120, with outer walls measuring 111 by 97 metres.",
		"arena_theme": {
			"sky_tint": Color(0.90, 1.02, 1.08),
			"upper_tint": Color(1.02, 1.00, 0.94),
			"velarium_tint": Color(0.84, 0.94, 1.08),
			"stands_tint": Color(1.01, 1.00, 0.96),
			"podium_tint": Color(1.02, 1.00, 0.94),
			"landmark": "coastal_bay",
		},
	},
	"arezzo": {
		"id": "arezzo",
		"name": "Arezzo",
		"latin_name": "Arretium",
		"location": "Arezzo, Central Italy",
		"region": "Italy",
		"exterior": "121 x 92 m",
		"arena_floor": "Unknown",
		"dimensions": "Exterior: 121 x 92 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 100",
		"games_from": "c. AD 100",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 100 - c. AD 400 (est.)",
		"era_year": 100,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/capua.png",
		"picture_placeholder": true,
		"summary": "The amphitheatre of ancient Arretium in inland Etruria, dated to about AD 100 and measuring 121 by 92 metres outside.",
		"arena_theme": {
			"sky_tint": Color(1.00, 1.00, 0.98),
			"upper_tint": Color(1.03, 0.99, 0.92),
			"velarium_tint": Color(1.02, 0.84, 0.80),
			"stands_tint": Color(1.02, 0.99, 0.93),
			"podium_tint": Color(1.03, 0.99, 0.92),
			"landmark": "campania_hills",
		},
	},
	"augst": {
		"id": "augst",
		"name": "Augst",
		"latin_name": "Augusta Raurica",
		"location": "Augst (Augusta Raurica), Switzerland",
		"region": "Alps, Rhine & Danube",
		"exterior": "Unknown",
		"arena_floor": "48 x 33 m",
		"dimensions": "Arena: 48 x 33 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 150",
		"games_from": "c. AD 150",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 150 - c. AD 400 (est.)",
		"era_year": 150,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/verona.png",
		"picture_placeholder": true,
		"summary": "A compact amphitheatre of the Roman colony Augusta Raurica on the Rhine near Basel, dated to about AD 150, with an arena of 48 by 33 metres.",
		"arena_theme": {
			"sky_tint": Color(0.92, 0.98, 1.08),
			"upper_tint": Color(0.98, 1.00, 1.00),
			"velarium_tint": Color(0.88, 0.92, 1.06),
			"stands_tint": Color(0.98, 1.00, 1.00),
			"podium_tint": Color(0.98, 0.99, 0.98),
			"landmark": "alpine_ridge",
		},
	},
	"avenches": {
		"id": "avenches",
		"name": "Avenches",
		"latin_name": "Aventicum",
		"location": "Avenches (Aventicum), Switzerland",
		"region": "Alps, Rhine & Danube",
		"exterior": "115 x 87 m",
		"arena_floor": "59 x 37 m",
		"dimensions": "Exterior: 115 x 87 m  |  Arena: 59 x 37 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "late first century AD",
		"games_from": "late 1st century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "late 1st century AD - c. AD 400 (est.)",
		"era_year": 90,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/verona.png",
		"picture_placeholder": true,
		"summary": "The amphitheatre of Aventicum, capital of the Helvetii, built in the late first century AD and measuring 115 by 87 metres outside.",
		"arena_theme": {
			"sky_tint": Color(0.92, 0.98, 1.08),
			"upper_tint": Color(0.98, 1.00, 1.00),
			"velarium_tint": Color(0.88, 0.92, 1.06),
			"stands_tint": Color(0.98, 1.00, 1.00),
			"podium_tint": Color(0.98, 0.99, 0.98),
			"landmark": "alpine_ridge",
		},
	},
	"bordeaux": {
		"id": "bordeaux",
		"name": "Bordeaux",
		"latin_name": "Burdigala",
		"location": "Bordeaux (Burdigala), France",
		"region": "Gaul",
		"exterior": "132 x 110 m",
		"arena_floor": "69 x 46 m",
		"dimensions": "Exterior: 132 x 110 m  |  Arena: 69 x 46 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "third century AD",
		"games_from": "3rd century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "3rd century AD - c. AD 400 (est.)",
		"era_year": 250,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/arles.png",
		"picture_placeholder": true,
		"summary": "The amphitheatre of Burdigala in western Gaul, dated to the third century AD, with outer walls of 132 by 110 metres.",
		"arena_theme": {
			"sky_tint": Color(0.94, 0.99, 1.04),
			"upper_tint": Color(0.98, 1.02, 0.96),
			"velarium_tint": Color(0.90, 0.96, 1.02),
			"stands_tint": Color(0.98, 1.01, 0.96),
			"podium_tint": Color(0.98, 1.00, 0.95),
			"landmark": "provence_cypress",
		},
	},
	"budapest": {
		"id": "budapest",
		"name": "Budapest (Aquincum)",
		"latin_name": "Aquincum",
		"location": "Budapest (Aquincum), Hungary",
		"region": "Alps, Rhine & Danube",
		"exterior": "130 x 107 m",
		"arena_floor": "Unknown",
		"dimensions": "Exterior: 130 x 107 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "mid-second century AD",
		"games_from": "mid-2nd century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "mid-2nd century AD - c. AD 400 (est.)",
		"era_year": 150,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/verona.png",
		"picture_placeholder": true,
		"summary": "The military-town amphitheatre of Aquincum on the Danube frontier, dated to the mid-second century AD and measuring 130 by 107 metres outside.",
		"arena_theme": {
			"sky_tint": Color(0.94, 0.98, 1.04),
			"upper_tint": Color(0.96, 1.00, 0.94),
			"velarium_tint": Color(0.90, 0.94, 1.00),
			"stands_tint": Color(0.97, 1.00, 0.95),
			"podium_tint": Color(0.97, 0.99, 0.94),
			"landmark": "alpine_ridge",
		},
	},
	"cagliari": {
		"id": "cagliari",
		"name": "Cagliari",
		"latin_name": "Caralis",
		"location": "Cagliari (Caralis), Sardinia",
		"region": "Sicily & Sardinia",
		"exterior": "Unknown",
		"arena_floor": "47 x 31 m",
		"dimensions": "Arena: 47 x 31 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "second century AD",
		"games_from": "2nd century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "2nd century AD - c. AD 400 (est.)",
		"era_year": 150,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/puteoli.png",
		"picture_placeholder": true,
		"summary": "A rock-cut amphitheatre in the Sardinian capital Caralis, dated to the second century AD, with an arena floor of 47 by 31 metres.",
		"arena_theme": {
			"sky_tint": Color(0.90, 1.03, 1.10),
			"upper_tint": Color(1.06, 1.00, 0.88),
			"velarium_tint": Color(0.80, 0.96, 1.10),
			"stands_tint": Color(1.04, 1.00, 0.90),
			"podium_tint": Color(1.05, 1.00, 0.88),
			"landmark": "coastal_bay",
		},
	},
	"catania": {
		"id": "catania",
		"name": "Catania",
		"latin_name": "Catana",
		"location": "Catania (Catana), Sicily",
		"region": "Sicily & Sardinia",
		"exterior": "Unknown",
		"arena_floor": "51 m long",
		"dimensions": "Arena: 51 m long",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 240",
		"games_from": "c. AD 240",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 240 - c. AD 400 (est.)",
		"era_year": 240,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/pompeii.png",
		"picture_placeholder": true,
		"summary": "A late Sicilian amphitheatre at Catana, dated to about AD 240; Meijer lists its arena floor as 51 metres long.",
		"arena_theme": {
			"sky_tint": Color(0.90, 1.03, 1.10),
			"upper_tint": Color(1.06, 1.00, 0.88),
			"velarium_tint": Color(0.80, 0.96, 1.10),
			"stands_tint": Color(1.04, 1.00, 0.90),
			"podium_tint": Color(1.05, 1.00, 0.88),
			"landmark": "coastal_bay",
		},
	},
	"carthage": {
		"id": "carthage",
		"name": "Carthage",
		"latin_name": "Carthago",
		"location": "Carthage, Tunisia",
		"region": "North Africa",
		"exterior": "156 x 128 m",
		"arena_floor": "66 x 36 m",
		"dimensions": "Exterior: 156 x 128 m  |  Arena: 66 x 36 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "first and second century AD",
		"games_from": "1st-2nd century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "1st-2nd century AD - c. AD 400 (est.)",
		"era_year": 50,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/el_djem.png",
		"picture_placeholder": true,
		"summary": "The great amphitheatre of Roman Carthage, dated to the first and second centuries AD, measuring 156 by 128 metres outside.",
		"arena_theme": {
			"sky_tint": Color(1.16, 0.97, 0.76),
			"upper_tint": Color(1.12, 0.96, 0.74),
			"velarium_tint": Color(1.15, 0.88, 0.66),
			"stands_tint": Color(1.12, 0.96, 0.76),
			"podium_tint": Color(1.14, 0.96, 0.74),
			"landmark": "desert_palms",
		},
	},
	"cimiez": {
		"id": "cimiez",
		"name": "Cimiez",
		"latin_name": "Cemenelum",
		"location": "Cimiez (Cemenelum), France",
		"region": "Gaul",
		"exterior": "65 x 54 m",
		"arena_floor": "45 x 34 m",
		"dimensions": "Exterior: 65 x 54 m  |  Arena: 45 x 34 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "first quarter of third century AD",
		"games_from": "early 3rd century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "early 3rd century AD - c. AD 400 (est.)",
		"era_year": 215,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/nimes.png",
		"picture_placeholder": true,
		"summary": "A small amphitheatre at Cemenelum above Nice, dated to the first quarter of the third century AD, only 65 by 54 metres outside.",
		"arena_theme": {
			"sky_tint": Color(0.92, 1.01, 1.08),
			"upper_tint": Color(1.06, 1.02, 0.90),
			"velarium_tint": Color(1.08, 0.92, 0.76),
			"stands_tint": Color(1.05, 1.01, 0.90),
			"podium_tint": Color(1.05, 1.00, 0.89),
			"landmark": "provence_cypress",
		},
	},
	"frascati": {
		"id": "frascati",
		"name": "Frascati",
		"latin_name": "Tusculum",
		"location": "Frascati, Central Italy",
		"region": "Italy",
		"exterior": "80 x 53 m",
		"arena_floor": "47 x 29 m",
		"dimensions": "Exterior: 80 x 53 m  |  Arena: 47 x 29 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "mid-second century AD",
		"games_from": "mid-2nd century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "mid-2nd century AD - c. AD 400 (est.)",
		"era_year": 150,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/colosseum.png",
		"picture_placeholder": true,
		"summary": "A modest amphitheatre near ancient Tusculum in the hills south-east of Rome, dated to the mid-second century AD.",
		"arena_theme": {
			"sky_tint": Color(1.00, 1.00, 0.98),
			"upper_tint": Color(1.03, 0.99, 0.92),
			"velarium_tint": Color(1.02, 0.84, 0.80),
			"stands_tint": Color(1.02, 0.99, 0.93),
			"podium_tint": Color(1.03, 0.99, 0.92),
			"landmark": "campania_hills",
		},
	},
	"frejus": {
		"id": "frejus",
		"name": "Frejus",
		"latin_name": "Forum Iulii",
		"location": "Frejus (Forum Iulii), Southern France",
		"region": "Gaul",
		"exterior": "114 x 82 m",
		"arena_floor": "68 x 39 m",
		"dimensions": "Exterior: 114 x 82 m  |  Arena: 68 x 39 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 100",
		"games_from": "c. AD 100",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 100 - c. AD 400 (est.)",
		"era_year": 100,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/arles.png",
		"picture_placeholder": true,
		"summary": "The amphitheatre of the veteran colony Forum Iulii on the Provencal coast, dated to about AD 100.",
		"arena_theme": {
			"sky_tint": Color(0.92, 1.01, 1.08),
			"upper_tint": Color(1.06, 1.02, 0.90),
			"velarium_tint": Color(1.08, 0.92, 0.76),
			"stands_tint": Color(1.05, 1.01, 0.90),
			"podium_tint": Color(1.05, 1.00, 0.89),
			"landmark": "provence_cypress",
		},
	},
	"nocera": {
		"id": "nocera",
		"name": "Nocera (Grotte di Nocera Superiore)",
		"latin_name": "Nuceria Alfaterna",
		"location": "Grotte di Nocera Superiore, Southern Italy",
		"region": "Italy",
		"exterior": "125 x 102 m",
		"arena_floor": "Unknown",
		"dimensions": "Exterior: 125 x 102 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "second half of first century AD",
		"games_from": "late 1st century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "late 1st century AD - c. AD 400 (est.)",
		"era_year": 75,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/capua.png",
		"picture_placeholder": true,
		"summary": "The amphitheatre of Nuceria, the Campanian town whose clash with Pompeii in AD 59 led to a ten-year ban on Pompeian games.",
		"arena_theme": {
			"sky_tint": Color(1.04, 0.99, 0.93),
			"upper_tint": Color(1.05, 0.95, 0.86),
			"velarium_tint": Color(1.06, 0.88, 0.82),
			"stands_tint": Color(1.04, 0.96, 0.89),
			"podium_tint": Color(1.04, 0.95, 0.87),
			"landmark": "campania_hills",
		},
	},
	"italica": {
		"id": "italica",
		"name": "Italica",
		"latin_name": "Italica",
		"location": "Italica, Spain",
		"region": "Hispania",
		"exterior": "156 m long",
		"arena_floor": "71 x 46 m",
		"dimensions": "Exterior: 156 m long  |  Arena: 71 x 46 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 90",
		"games_from": "c. AD 90",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 90 - c. AD 400 (est.)",
		"era_year": 90,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/arles.png",
		"picture_placeholder": true,
		"summary": "One of the largest amphitheatres in Hispania, at Italica near Seville, dated to about AD 90 and 156 metres long outside.",
		"arena_theme": {
			"sky_tint": Color(1.08, 1.00, 0.88),
			"upper_tint": Color(1.08, 0.98, 0.84),
			"velarium_tint": Color(1.10, 0.86, 0.70),
			"stands_tint": Color(1.07, 0.98, 0.86),
			"podium_tint": Color(1.08, 0.98, 0.84),
			"landmark": "campania_hills",
		},
	},
	"leptis_magna": {
		"id": "leptis_magna",
		"name": "Leptis Magna (Lebda)",
		"latin_name": "Lepcis Magna",
		"location": "Lebda (Leptis Magna), Libya",
		"region": "North Africa",
		"exterior": "approximately 100 x 80 m",
		"arena_floor": "Unknown",
		"dimensions": "Exterior: approximately 100 x 80 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 60",
		"games_from": "c. AD 60",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 60 - c. AD 400 (est.)",
		"era_year": 60,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/el_djem.png",
		"picture_placeholder": true,
		"summary": "The amphitheatre of Leptis Magna on the Libyan coast, dated to about AD 60, with outer walls of roughly 100 by 80 metres.",
		"arena_theme": {
			"sky_tint": Color(1.16, 0.97, 0.76),
			"upper_tint": Color(1.12, 0.96, 0.74),
			"velarium_tint": Color(1.15, 0.88, 0.66),
			"stands_tint": Color(1.12, 0.96, 0.76),
			"podium_tint": Color(1.14, 0.96, 0.74),
			"landmark": "desert_palms",
		},
	},
	"lecce": {
		"id": "lecce",
		"name": "Lecce",
		"latin_name": "Lupiae",
		"location": "Lecce, Southern Italy",
		"region": "Italy",
		"exterior": "102 x 83 m",
		"arena_floor": "51 x 38 m",
		"dimensions": "Exterior: 102 x 83 m  |  Arena: 51 x 38 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "first century AD",
		"games_from": "1st century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "1st century AD - c. AD 400 (est.)",
		"era_year": 50,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/pompeii.png",
		"picture_placeholder": true,
		"summary": "The amphitheatre of Lupiae in Apulia, dated to the first century AD, measuring 102 by 83 metres outside.",
		"arena_theme": {
			"sky_tint": Color(0.90, 1.02, 1.08),
			"upper_tint": Color(1.02, 1.00, 0.94),
			"velarium_tint": Color(0.84, 0.94, 1.08),
			"stands_tint": Color(1.01, 1.00, 0.96),
			"podium_tint": Color(1.02, 1.00, 0.94),
			"landmark": "coastal_bay",
		},
	},
	"limoges": {
		"id": "limoges",
		"name": "Limoges",
		"latin_name": "Augustoritum",
		"location": "Limoges (Augustoritum), France",
		"region": "Gaul",
		"exterior": "138 x 116 m",
		"arena_floor": "Unknown",
		"dimensions": "Exterior: 138 x 116 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "early second century AD",
		"games_from": "early 2nd century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "early 2nd century AD - c. AD 400 (est.)",
		"era_year": 115,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/nimes.png",
		"picture_placeholder": true,
		"summary": "A large amphitheatre at Augustoritum in central-western Gaul, dated to the early second century AD, 138 by 116 metres outside.",
		"arena_theme": {
			"sky_tint": Color(0.94, 0.99, 1.04),
			"upper_tint": Color(0.98, 1.02, 0.96),
			"velarium_tint": Color(0.90, 0.96, 1.02),
			"stands_tint": Color(0.98, 1.01, 0.96),
			"podium_tint": Color(0.98, 1.00, 0.95),
			"landmark": "provence_cypress",
		},
	},
	"lucera": {
		"id": "lucera",
		"name": "Lucera",
		"latin_name": "Luceria",
		"location": "Lucera, Southern Italy",
		"region": "Italy",
		"exterior": "133 x 99 m",
		"arena_floor": "75 x 46 m",
		"dimensions": "Exterior: 133 x 99 m  |  Arena: 75 x 46 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 100",
		"games_from": "c. AD 100",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 100 - c. AD 400 (est.)",
		"era_year": 100,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/capua.png",
		"picture_placeholder": true,
		"summary": "The amphitheatre of Luceria in northern Apulia, dated to about AD 100, with a spacious arena floor of 75 by 46 metres.",
		"arena_theme": {
			"sky_tint": Color(0.90, 1.02, 1.08),
			"upper_tint": Color(1.02, 1.00, 0.94),
			"velarium_tint": Color(0.84, 0.94, 1.08),
			"stands_tint": Color(1.01, 1.00, 0.96),
			"podium_tint": Color(1.02, 1.00, 0.94),
			"landmark": "coastal_bay",
		},
	},
	"lyon": {
		"id": "lyon",
		"name": "Lyon",
		"latin_name": "Lugdunum",
		"location": "Lyon (Lugdunum), France",
		"region": "Gaul",
		"exterior": "140 x 117 m",
		"arena_floor": "64 x 41 m",
		"dimensions": "Exterior: 140 x 117 m  |  Arena: 64 x 41 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "19 BC to c. AD 20 and c. AD 80",
		"games_from": "19 BC",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "19 BC - c. AD 400 (est.)",
		"era_year": -19,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/arles.png",
		"picture_placeholder": true,
		"summary": "The federal sanctuary amphitheatre of the Three Gauls at Lugdunum, begun in 19 BC, enlarged around AD 20 and again around AD 80.",
		"arena_theme": {
			"sky_tint": Color(0.94, 0.99, 1.04),
			"upper_tint": Color(0.98, 1.02, 0.96),
			"velarium_tint": Color(0.90, 0.96, 1.02),
			"stands_tint": Color(0.98, 1.01, 0.96),
			"podium_tint": Color(0.98, 1.00, 0.95),
			"landmark": "provence_cypress",
		},
	},
	"merida": {
		"id": "merida",
		"name": "Merida",
		"latin_name": "Emerita Augusta",
		"location": "Merida (Emerita Augusta), Spain",
		"region": "Hispania",
		"exterior": "126 x 102 m",
		"arena_floor": "64 x 41 m",
		"dimensions": "Exterior: 126 x 102 m  |  Arena: 64 x 41 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "8 BC",
		"games_from": "8 BC",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "8 BC - c. AD 400 (est.)",
		"era_year": -8,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/nimes.png",
		"picture_placeholder": true,
		"summary": "Spain's first amphitheatre, built around 8 BC in the inland colony Emerita Augusta, with high raised seating and outer walls of 126 by 102 metres.",
		"arena_theme": {
			"sky_tint": Color(1.08, 1.00, 0.88),
			"upper_tint": Color(1.08, 0.98, 0.84),
			"velarium_tint": Color(1.10, 0.86, 0.70),
			"stands_tint": Color(1.07, 0.98, 0.86),
			"podium_tint": Color(1.08, 0.98, 0.84),
			"landmark": "campania_hills",
		},
	},
	"milan": {
		"id": "milan",
		"name": "Milan",
		"latin_name": "Mediolanum",
		"location": "Milan (Mediolanum), Italy",
		"region": "Italy",
		"exterior": "155 x 125 m",
		"arena_floor": "Unknown",
		"dimensions": "Exterior: 155 x 125 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 80",
		"games_from": "c. AD 80",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 80 - c. AD 400 (est.)",
		"era_year": 80,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/verona.png",
		"picture_placeholder": true,
		"summary": "A very large northern Italian amphitheatre at Mediolanum, dated to about AD 80 and measuring 155 by 125 metres outside.",
		"arena_theme": {
			"sky_tint": Color(0.95, 0.99, 1.06),
			"upper_tint": Color(1.02, 0.98, 0.94),
			"velarium_tint": Color(0.96, 0.86, 0.86),
			"stands_tint": Color(1.01, 0.98, 0.95),
			"podium_tint": Color(1.00, 0.97, 0.94),
			"landmark": "alpine_ridge",
		},
	},
	"paestum": {
		"id": "paestum",
		"name": "Paestum",
		"latin_name": "Paestum",
		"location": "Paestum, Italy",
		"region": "Italy",
		"exterior": "100 x 65 m",
		"arena_floor": "Unknown",
		"dimensions": "Exterior: 100 x 65 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "first half of first century AD",
		"games_from": "early 1st century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "early 1st century AD - c. AD 400 (est.)",
		"era_year": 25,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/pompeii.png",
		"picture_placeholder": true,
		"summary": "An early imperial amphitheatre at Paestum south of Naples, built in the first half of the first century AD, 100 by 65 metres outside.",
		"arena_theme": {
			"sky_tint": Color(1.04, 0.99, 0.93),
			"upper_tint": Color(1.05, 0.95, 0.86),
			"velarium_tint": Color(1.06, 0.88, 0.82),
			"stands_tint": Color(1.04, 0.96, 0.89),
			"podium_tint": Color(1.04, 0.95, 0.87),
			"landmark": "campania_hills",
		},
	},
	"perigueux": {
		"id": "perigueux",
		"name": "Perigueux",
		"latin_name": "Vesunna",
		"location": "Perigueux (Vesunna), France",
		"region": "Gaul",
		"exterior": "Unknown",
		"arena_floor": "65 x 40 m",
		"dimensions": "Arena: 65 x 40 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "early first century AD",
		"games_from": "early 1st century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "early 1st century AD - c. AD 400 (est.)",
		"era_year": 20,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/nimes.png",
		"picture_placeholder": true,
		"summary": "The amphitheatre of Vesunna in south-western Gaul, dated to the early first century AD, with an arena floor of 65 by 40 metres.",
		"arena_theme": {
			"sky_tint": Color(0.94, 0.99, 1.04),
			"upper_tint": Color(0.98, 1.02, 0.96),
			"velarium_tint": Color(0.90, 0.96, 1.02),
			"stands_tint": Color(0.98, 1.01, 0.96),
			"podium_tint": Color(0.98, 1.00, 0.95),
			"landmark": "provence_cypress",
		},
	},
	"carnuntum": {
		"id": "carnuntum",
		"name": "Carnuntum (Petronel)",
		"latin_name": "Carnuntum",
		"location": "Petronel (Carnuntum), Austria",
		"region": "Alps, Rhine & Danube",
		"exterior": "Unknown",
		"arena_floor": "68 x 50 m",
		"dimensions": "Arena: 68 x 50 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 130",
		"games_from": "c. AD 130",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 130 - c. AD 400 (est.)",
		"era_year": 130,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/verona.png",
		"picture_placeholder": true,
		"summary": "The civilian-town amphitheatre of the Danube legionary base Carnuntum, dated to about AD 130, with an arena of 68 by 50 metres.",
		"arena_theme": {
			"sky_tint": Color(0.94, 0.98, 1.04),
			"upper_tint": Color(0.96, 1.00, 0.94),
			"velarium_tint": Color(0.90, 0.94, 1.00),
			"stands_tint": Color(0.97, 1.00, 0.95),
			"podium_tint": Color(0.97, 0.99, 0.94),
			"landmark": "alpine_ridge",
		},
	},
	"puteoli_republican": {
		"id": "puteoli_republican",
		"name": "Puteoli, earlier amphitheatre",
		"latin_name": "Puteoli",
		"location": "Pozzuoli (Puteoli), Campania, Italy",
		"region": "Italy",
		"exterior": "130 x 95 m",
		"arena_floor": "Unknown",
		"dimensions": "Exterior: 130 x 95 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "last quarter of first century BC",
		"games_from": "late 1st century BC",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "late 1st century BC - c. AD 400 (est.)",
		"era_year": -20,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/puteoli.png",
		"picture_placeholder": true,
		"summary": "The earlier stone amphitheatre of Puteoli, built in the last quarter of the first century BC and measuring 130 by 95 metres outside, before the larger Flavian amphitheatre replaced it.",
		"arena_theme": {
			"sky_tint": Color(1.04, 0.99, 0.93),
			"upper_tint": Color(1.05, 0.95, 0.86),
			"velarium_tint": Color(1.06, 0.88, 0.82),
			"stands_tint": Color(1.04, 0.96, 0.89),
			"podium_tint": Color(1.04, 0.95, 0.87),
			"landmark": "campania_hills",
		},
	},
	"pula": {
		"id": "pula",
		"name": "Pula",
		"latin_name": "Pola",
		"location": "Pula, Istria (listed by Meijer under Slovenia)",
		"region": "Istria & Dalmatia",
		"exterior": "132 x 105 m",
		"arena_floor": "68 x 42 m",
		"dimensions": "Exterior: 132 x 105 m  |  Arena: 68 x 42 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "AD 80-100",
		"games_from": "AD 80-100",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "AD 80-100 - c. AD 400 (est.)",
		"era_year": 80,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/nimes.png",
		"picture_placeholder": true,
		"summary": "The seaside amphitheatre of Pola, built in AD 80-100 with double arcades in its outer walls, in the same tradition as Arles and Nimes.",
		"arena_theme": {
			"sky_tint": Color(0.88, 1.02, 1.10),
			"upper_tint": Color(1.06, 1.03, 0.96),
			"velarium_tint": Color(0.82, 0.94, 1.10),
			"stands_tint": Color(1.04, 1.02, 0.96),
			"podium_tint": Color(1.04, 1.02, 0.95),
			"landmark": "coastal_bay",
		},
	},
	"rimini": {
		"id": "rimini",
		"name": "Rimini",
		"latin_name": "Ariminum",
		"location": "Rimini (Ariminum), Italy",
		"region": "Italy",
		"exterior": "118 x 88 m",
		"arena_floor": "74 x 44 m",
		"dimensions": "Exterior: 118 x 88 m  |  Arena: 74 x 44 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "late first century AD",
		"games_from": "late 1st century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "late 1st century AD - c. AD 400 (est.)",
		"era_year": 90,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/verona.png",
		"picture_placeholder": true,
		"summary": "The amphitheatre of Ariminum on the Adriatic, dated to the late first century AD, measuring 118 by 88 metres outside.",
		"arena_theme": {
			"sky_tint": Color(0.90, 1.02, 1.08),
			"upper_tint": Color(1.02, 1.00, 0.94),
			"velarium_tint": Color(0.84, 0.94, 1.08),
			"stands_tint": Color(1.01, 1.00, 0.96),
			"podium_tint": Color(1.02, 1.00, 0.94),
			"landmark": "coastal_bay",
		},
	},
	"saintes": {
		"id": "saintes",
		"name": "Saintes",
		"latin_name": "Mediolanum Santonum",
		"location": "Saintes (Mediolanum Santonum), France",
		"region": "Gaul",
		"exterior": "125 x 102 m",
		"arena_floor": "64 x 39 m",
		"dimensions": "Exterior: 125 x 102 m  |  Arena: 64 x 39 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 60",
		"games_from": "c. AD 60",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 60 - c. AD 400 (est.)",
		"era_year": 60,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/arles.png",
		"picture_placeholder": true,
		"summary": "An early Gallic amphitheatre at Mediolanum Santonum, dated to about AD 60, measuring 125 by 102 metres outside.",
		"arena_theme": {
			"sky_tint": Color(0.94, 0.99, 1.04),
			"upper_tint": Color(0.98, 1.02, 0.96),
			"velarium_tint": Color(0.90, 0.96, 1.02),
			"stands_tint": Color(0.98, 1.01, 0.96),
			"podium_tint": Color(0.98, 1.00, 0.95),
			"landmark": "provence_cypress",
		},
	},
	"split": {
		"id": "split",
		"name": "Split (Salona)",
		"latin_name": "Salona",
		"location": "Split (Salona), Croatia",
		"region": "Istria & Dalmatia",
		"exterior": "110 x 125 m",
		"arena_floor": "64 x 40 m",
		"dimensions": "Exterior: 110 x 125 m  |  Arena: 64 x 40 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 200",
		"games_from": "c. AD 200",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 200 - c. AD 400 (est.)",
		"era_year": 200,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/nimes.png",
		"picture_placeholder": true,
		"summary": "The amphitheatre of Salona, capital of Dalmatia, dated to about AD 200; Meijer lists its outer size as 110 by 125 metres.",
		"arena_theme": {
			"sky_tint": Color(0.88, 1.02, 1.10),
			"upper_tint": Color(1.06, 1.03, 0.96),
			"velarium_tint": Color(0.82, 0.94, 1.10),
			"stands_tint": Color(1.04, 1.02, 0.96),
			"podium_tint": Color(1.04, 1.02, 0.95),
			"landmark": "coastal_bay",
		},
	},
	"sutri": {
		"id": "sutri",
		"name": "Sutri",
		"latin_name": "Sutrium",
		"location": "Sutri, Italy",
		"region": "Italy",
		"exterior": "55 x 45 m",
		"arena_floor": "Unknown",
		"dimensions": "Exterior: 55 x 45 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "53 BC",
		"games_from": "53 BC",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "53 BC - c. AD 400 (est.)",
		"era_year": -53,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/colosseum.png",
		"picture_placeholder": true,
		"summary": "A small amphitheatre at Sutrium north of Rome, dated to 53 BC and cut largely from the local tuff, 55 by 45 metres outside.",
		"arena_theme": {
			"sky_tint": Color(1.00, 1.00, 0.98),
			"upper_tint": Color(1.03, 0.99, 0.92),
			"velarium_tint": Color(1.02, 0.84, 0.80),
			"stands_tint": Color(1.02, 0.99, 0.93),
			"podium_tint": Color(1.03, 0.99, 0.92),
			"landmark": "campania_hills",
		},
	},
	"syracuse": {
		"id": "syracuse",
		"name": "Syracuse",
		"latin_name": "Syracusae",
		"location": "Syracuse, Sicily",
		"region": "Sicily & Sardinia",
		"exterior": "141 x 118 m",
		"arena_floor": "69 x 39 m",
		"dimensions": "Exterior: 141 x 118 m  |  Arena: 69 x 39 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "early third century AD",
		"games_from": "early 3rd century AD",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "early 3rd century AD - c. AD 400 (est.)",
		"era_year": 210,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/pompeii.png",
		"picture_placeholder": true,
		"summary": "A large late amphitheatre at Syracuse, dated to the early third century AD, measuring 141 by 118 metres outside.",
		"arena_theme": {
			"sky_tint": Color(0.90, 1.03, 1.10),
			"upper_tint": Color(1.06, 1.00, 0.88),
			"velarium_tint": Color(0.80, 0.96, 1.10),
			"stands_tint": Color(1.04, 1.00, 0.90),
			"podium_tint": Color(1.05, 1.00, 0.88),
			"landmark": "coastal_bay",
		},
	},
	"tarragona": {
		"id": "tarragona",
		"name": "Tarragona",
		"latin_name": "Tarraco",
		"location": "Tarragona (Tarraco), Spain",
		"region": "Hispania",
		"exterior": "Unknown",
		"arena_floor": "62 x 67 m",
		"dimensions": "Arena: 62 x 67 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "AD 80",
		"games_from": "AD 80",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "AD 80 - c. AD 400 (est.)",
		"era_year": 80,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/arles.png",
		"picture_placeholder": true,
		"summary": "The seaside amphitheatre of Tarraco, capital of Hispania Tarraconensis, dated to AD 80; Meijer lists its arena as 62 by 67 metres.",
		"arena_theme": {
			"sky_tint": Color(1.08, 1.00, 0.88),
			"upper_tint": Color(1.08, 0.98, 0.84),
			"velarium_tint": Color(1.10, 0.86, 0.70),
			"stands_tint": Color(1.07, 0.98, 0.86),
			"podium_tint": Color(1.08, 0.98, 0.84),
			"landmark": "campania_hills",
		},
	},
	"trier": {
		"id": "trier",
		"name": "Trier",
		"latin_name": "Augusta Treverorum",
		"location": "Trier (Augusta Treverorum), Germany",
		"region": "Alps, Rhine & Danube",
		"exterior": "140 x 120 m",
		"arena_floor": "Unknown",
		"dimensions": "Exterior: 140 x 120 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 100",
		"games_from": "c. AD 100",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 100 - c. AD 400 (est.)",
		"era_year": 100,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/verona.png",
		"picture_placeholder": true,
		"summary": "The amphitheatre of Augusta Treverorum on the Moselle, dated to about AD 100, measuring 140 by 120 metres outside.",
		"arena_theme": {
			"sky_tint": Color(0.92, 0.97, 1.02),
			"upper_tint": Color(0.94, 0.98, 0.96),
			"velarium_tint": Color(0.86, 0.92, 1.00),
			"stands_tint": Color(0.95, 0.98, 0.96),
			"podium_tint": Color(0.95, 0.98, 0.95),
			"landmark": "alpine_ridge",
		},
	},
	"windisch": {
		"id": "windisch",
		"name": "Windisch",
		"latin_name": "Vindonissa",
		"location": "Windisch (Vindonissa), Switzerland",
		"region": "Alps, Rhine & Danube",
		"exterior": "112 x 98 m",
		"arena_floor": "Unknown",
		"dimensions": "Exterior: 112 x 98 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 300",
		"games_from": "c. AD 300",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 300 - c. AD 400 (est.)",
		"era_year": 300,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/verona.png",
		"picture_placeholder": true,
		"summary": "A late amphitheatre at the legionary base Vindonissa, dated to about AD 300, measuring 112 by 98 metres outside.",
		"arena_theme": {
			"sky_tint": Color(0.92, 0.98, 1.08),
			"upper_tint": Color(0.98, 1.00, 1.00),
			"velarium_tint": Color(0.88, 0.92, 1.06),
			"stands_tint": Color(0.98, 1.00, 1.00),
			"podium_tint": Color(0.98, 0.99, 0.98),
			"landmark": "alpine_ridge",
		},
	},
	"xanten": {
		"id": "xanten",
		"name": "Xanten",
		"latin_name": "Colonia Ulpia Traiana",
		"location": "Xanten (Colonia Ulpia Traiana), Germany",
		"region": "Alps, Rhine & Danube",
		"exterior": "100 x 87 m",
		"arena_floor": "Unknown",
		"dimensions": "Exterior: 100 x 87 m",
		# Capacity not stated in Meijer for this venue.
		"capacity": "Unknown",
		"capacity_num": 0,
		"meijer_date": "c. AD 100",
		"games_from": "c. AD 100",
		# ESTIMATED upper bound from western imperial decline (AD 399-404).
		"games_to": "c. AD 400 (est.)",
		"games_period": "c. AD 100 - c. AD 400 (est.)",
		"era_year": 100,
		# Bespoke postcard pending (dedicated art); reuses the closest existing regional postcard.
		"picture_path": "res://assets/art/amphitheatres/verona.png",
		"picture_placeholder": true,
		"summary": "The amphitheatre of the Rhine colony Colonia Ulpia Traiana, dated to about AD 100, measuring 100 by 87 metres outside.",
		"arena_theme": {
			"sky_tint": Color(0.92, 0.97, 1.02),
			"upper_tint": Color(0.94, 0.98, 0.96),
			"velarium_tint": Color(0.86, 0.92, 1.00),
			"stands_tint": Color(0.95, 0.98, 0.96),
			"podium_tint": Color(0.95, 0.98, 0.95),
			"landmark": "alpine_ridge",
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
	var unlocked := _base_unlocked_arena_ids_for_career(role, bout_num, lanista_wins)
	for id in _extra_career_unlocks(role, bout_num, lanista_wins):
		if not unlocked.has(id):
			unlocked.append(id)
	return unlocked


## Original Sprint 4 career unlock route (the 8 initial venues).
static func _base_unlocked_arena_ids_for_career(role: int, bout_num: int, lanista_wins: int = 0) -> Array[String]:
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


## Region label for an amphitheatre ("" if unknown).
static func region_of(id: String) -> String:
	return str(get_amphitheatre(id).get("region", ""))


## Amphitheatre IDs in AMPHITHEATRE_ORDER filtered by region ("" or "All" = every venue).
static func amphitheatre_ids_in_region(region: String) -> Array[String]:
	var out: Array[String] = []
	for id in AMPHITHEATRE_ORDER:
		if region.is_empty() or region == "All" or region_of(id) == region:
			out.append(id)
	return out


## Extra venues from the full Meijer roster that a career has travelled past,
## added on top of the original Sprint 4 unlock route (which is unchanged, so
## existing saves keep exactly the same current arena).
static func _extra_career_unlocks(role: int, bout_num: int, lanista_wins: int) -> Array[String]:
	var extra: Array[String] = []
	if role == 0:
		# Slave: Republican & early Campanian / central Italian venues.
		if bout_num >= 3:
			extra.append_array(["sutri", "puteoli_republican"])
		if bout_num >= 5:
			extra.append_array(["paestum", "nocera"])
	elif role == 1:
		# Free gladiator: Augustan Spain & Gaul, then the Flavian building boom.
		extra.append_array(["sutri", "puteoli_republican", "paestum", "nocera", "merida", "lyon"])
		if bout_num >= 3:
			extra.append_array(["saintes", "leptis_magna", "lecce", "perigueux"])
		if bout_num >= 5:
			extra.append_array(["milan", "pula", "tarragona", "frejus", "italica", "rimini", "avenches"])
		if bout_num >= 6:
			extra.append_array(["arezzo", "lucera", "trier", "xanten", "limoges", "ancona", "carnuntum"])
	else:
		# Lanista: high & late empire, provincial and frontier venues.
		extra.append_array([
			"sutri", "puteoli_republican", "paestum", "nocera", "merida", "lyon",
			"saintes", "leptis_magna", "lecce", "perigueux", "milan", "pula",
			"tarragona", "frejus", "italica", "rimini", "avenches", "arezzo",
			"lucera", "trier", "xanten", "limoges", "ancona", "carnuntum",
		])
		if lanista_wins >= 3:
			extra.append_array(["augst", "budapest", "frascati", "cagliari", "carthage"])
		if lanista_wins >= 5:
			extra.append_array(["albano_laziale", "split", "cimiez", "syracuse"])
		if lanista_wins >= 6:
			extra.append_array(["albenga", "bordeaux", "catania"])
		if lanista_wins >= 7:
			extra.append("windisch")
	return extra

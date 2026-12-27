extends RefCounted
## Job 57: full gladiator period, 264 BC - AD 404.
## Only worlds started before AD 80 use this model; default AD 80 worlds are unchanged.
## Milestones: Fik Meijer, The Gladiators (chronology, Ch. 1-3).
## Every gameplay curve, magnitude, and unrecorded opening date is ASSUMED.

const REPUBLIC := "Roman Senate (Republic)"

## ASSUMED opening years of travelling-troupe / forum circuits, except Pompeii
## (after 80 BC, Meijer). Towns whose permanent amphitheatres came later host
## earlier games in temporary venues. Format: venue -> opening year.
const VENUE_OPENINGS := {
	"colosseum": -264, "capua": -264,
	"paestum": -230, "syracuse": -210, "nocera": -190,
	"puteoli_republican": -170, "tarragona": -150,
	"catania": -135, "carthage": -120, "cagliari": -110,
	"italica": -100, "arles": -95, "lucera": -90,
	"pompeii": -80, "nimes": -75, "lecce": -70,
	"sutri": -53, "frejus": -45, "milan": -40,
	"verona": -35, "rimini": -30, "frascati": -28,
	"arezzo": -25, "ancona": -22, "lyon": -19,
	"leptis_magna": -15, "merida": -8, "saintes": -5,
	"perigueux": 5, "puteoli": 10, "albenga": 14,
	"bordeaux": 18, "limoges": 22, "cimiez": 26,
	"augst": 30, "avenches": 34, "split": 38,
	"pula": 42, "el_djem": 46, "carnuntum": 50,
	"xanten": 54, "trier": 58, "windisch": 62,
	"budapest": 66, "albano_laziale": 70,
}

## ASSUMED development of the arena circuit: [year, scale of each established venue].
const SCALE := [
	[-264, 0.12], [-240, 0.16], [-218, 0.21], [-200, 0.27],
	[-174, 0.32], [-150, 0.38], [-145, 0.43], [-122, 0.50],
	[-80, 0.58], [-65, 0.65], [-42, 0.72], [-27, 0.76],
	[1, 0.82], [40, 0.91], [68, 1.0], [80, 1.0],
]

## ASSUMED free-volunteer share. Meijer Ch. 2: the vast majority were prisoners
## of war and slaves in the late Republic; volunteers increased in the 1st century AD.
const FREE := [
	[-264, 0.03], [-200, 0.04], [-150, 0.05], [-100, 0.06],
	[-46, 0.08], [-27, 0.10], [1, 0.13], [30, 0.18],
	[60, 0.23], [80, 0.27],
]

## ASSUMED fight-card participation relative to the imperial circuit.
const ACTIVITY := [
	[-264, 0.42], [-216, 0.46], [-174, 0.52], [-122, 0.58],
	[-80, 0.64], [-65, 0.72], [-42, 0.80], [-27, 0.85],
	[1, 0.90], [40, 0.96], [70, 1.0], [80, 1.0],
]

## ASSUMED intensities and quarters. Wars follow general Roman history.
const WARS := [
	[-264, 1, -241, 4, 0.40, "First Punic War"],
	[-218, 1, -201, 4, 0.85, "Second Punic War"],
	[-200, 1, -197, 4, 0.35, "Second Macedonian War"],
	[-171, 1, -168, 4, 0.45, "Third Macedonian War"],
	[-149, 1, -146, 4, 1.00, "Third Punic War"],
	[-111, 1, -105, 4, 0.30, "Jugurthine War"],
	[-74, 1, -63, 4, 0.35, "Third Mithridatic War"],
	[-58, 1, -50, 4, 0.65, "Caesar's Gallic Wars"],
	[-49, 1, -45, 4, 0.30, "Caesar's Civil War"],
	[43, 2, 47, 4, 0.40, "Roman Invasion of Britain"],
	[66, 1, 70, 4, 0.55, "First Jewish-Roman War"],
]

## Same format as EraTrends.EVENTS. Unrecorded quarters are ASSUMED.
const EVENTS := [
	["era_first_munus_264bc", -264, 1, "culture", 1, "colosseum", "First Funeral Games in Rome", "The sons of Brutus Pera present three pairs of gladiators at the Forum Boarium for their father's funeral, as the First Punic War begins.", "Private funeral munera begin on a small scale; almost all fighters are captives and slaves."],
	["era_first_punic_end", -241, 4, "war", 0, "colosseum", "Rome Wins the First Punic War", "Carthage yields Sicily to Rome after more than twenty years of war.", "Roman influence spreads beyond Italy."],
	["era_second_punic_218bc", -218, 1, "war", 1, "capua", "The Second Punic War Begins", "Hannibal's invasion brings a long war against Carthage to Italy and Hispania.", "A wave of war captives supplies the funeral troupes, and slaves become cheaper."],
	["era_lepidus_216bc", -216, 3, "culture", 1, "colosseum", "Funeral Games for Aemilius Lepidus", "In the year of the defeat at Cannae, the sons of Aemilius Lepidus stage 21 pairs of gladiators in the Forum Romanum.", "Funeral munera move to the larger Forum Romanum and grow in scale."],
	["era_second_punic_end", -201, 4, "war", 0, "colosseum", "The Second Punic War Ends", "Rome defeats Carthage and gains a lasting foothold in Hispania.", "The captive wave subsides as peace returns."],
	["era_lions_186bc", -186, 2, "culture", 0, "colosseum", "Lions and Panthers in Rome", "Fulvius Nobilior stages a hunt with lions and panthers.", "Animal hunts become part of Roman public spectacles."],
	["era_flamininus_174bc", -174, 3, "culture", 1, "colosseum", "Seventy-Four Pairs for Flamininus", "Titus Flamininus honours his father with four days of funeral games and 74 pairs of gladiators.", "Funeral shows escalate rapidly, and dedicated training schools spread."],
	["era_third_punic_149bc", -149, 1, "war", 1, "carthage", "The Third Punic War Begins", "Rome renews its war against Carthage.", "More captives enter the slave markets."],
	["era_carthage_146bc", -146, 2, "war", 1, "capua", "Carthage Falls", "Carthage and Corinth fall to Rome, and great numbers of captives are sold into slavery.", "A massive slave inflow helps the ludi of Capua expand."],
	["era_gracchus_122bc", -122, 3, "culture", 1, "colosseum", "Gaius Gracchus Opens Free Seats", "The tribune Gaius Gracchus has rented stands dismantled so that poorer citizens can watch the gladiators for free.", "Munera become a political tool; sponsors compete for public favour."],
	["era_pompeii_80bc", -80, 1, "construction", 1, "pompeii", "Pompeii Builds a Stone Amphitheatre", "Local magistrates fund a permanent stone amphitheatre at Pompeii, the earliest surviving Roman amphitheatre.", "Pompeii joins the circuit in stone, and other towns begin to replace timber stands."],
	["era_spartacus_73bc", -73, 2, "war", 1, "capua", "Spartacus Leads a Gladiator Revolt", "Spartacus and about eighty gladiators escape from Lentulus's school in Capua and raise a slave army in southern Italy.", "Slaves escape or die in Campania; security costs rise and southern munera decline."],
	["era_spartacus_end_71bc", -71, 4, "war", 1, "capua", "Crassus Defeats Spartacus", "The army of Crassus crushes the slave revolt in southern Italy.", "Southern munera recover, while ludi keep stricter and costlier security."],
	["era_caesar_65bc", -65, 3, "culture", 1, "colosseum", "Caesar's Grand Funeral Games", "Julius Caesar plans hundreds of pairs for his long-dead father; the alarmed Senate limits how many gladiators he may bring to Rome.", "Political rivalry drives larger and more expensive munera."],
	["era_catiline_63bc", -63, 4, "imperial", 0, "colosseum", "Senate Restricts Armed Gladiator Bands", "Fearing that Catiline will use hired gladiators, the Senate moves against private armed units.", "Politicians face closer scrutiny when hiring gladiators."],
	["era_pompey_55bc", -55, 3, "culture", 0, "colosseum", "Pompey's Great Hunt", "Pompey stages a vast wild-animal hunt in the Circus Maximus.", "Sponsors seek ever more lavish spectacles."],
	["era_gaul_58bc", -58, 2, "war", 0, "capua", "Caesar's Wars in Gaul", "Julius Caesar begins his campaigns in Gaul, sending many Gallic captives to the slave markets.", "Captive slaves become more plentiful."],
	["era_caesar_46bc", -46, 3, "culture", 1, "colosseum", "Caesar Stages the First Massed Battles", "Triumphant Caesar fills the Forum Romanum with gladiators and presents the first massed battles.", "The political contest over munera reaches its peak; Roman games increase."],
	["era_state_42bc", -42, 2, "imperial", 1, "colosseum", "The State Organizes Gladiator Games", "During the Cerealia, Rome's aediles organize the first publicly funded gladiator games.", "Public money supplements private funeral sponsorship."],
	["era_taurus_29bc", -29, 2, "construction", 1, "colosseum", "Rome's First Stone Amphitheatre", "Statilius Taurus builds Rome's first stone amphitheatre on the Campus Martius.", "Rome gains a permanent stone arena with more seating."],
	["era_augustus_27bc", -27, 1, "imperial", 1, "colosseum", "Augustus Founds the Roman Empire", "The Senate grants Octavian the name Augustus, ending the Republic's long civil wars.", "Imperial patronage begins to shape the munera."],
	["era_augustus_22bc", -22, 1, "imperial", 1, "colosseum", "Augustus Restricts Senatorial Games", "Augustus limits private shows by senators and fixes annual dates for official gladiator games in Rome.", "Rome's grand munera become an imperial monopoly; gladiator classes and missio customs are standardised."],
	["era_tiberius_14", 14, 3, "imperial", 1, "colosseum", "Tiberius Becomes Emperor", "Tiberius succeeds Augustus and shows little enthusiasm for lavish arena games.", "Imperial funding and the number of munera decrease."],
	["era_fidenae_27", 27, 2, "calamity", 1, "colosseum", "Wooden Amphitheatre Collapses at Fidenae", "A poorly built wooden amphitheatre collapses at Fidenae, killing and injuring many spectators.", "Towns favour safer stone construction."],
	["era_caligula_37", 37, 1, "imperial", 1, "colosseum", "Caligula Becomes Emperor", "Caligula restores lavish gladiator shows in Rome and other Italian cities.", "Munera and their funding increase again."],
	["era_claudius_41", 41, 1, "imperial", 1, "colosseum", "Claudius Becomes Emperor", "Claudius, an enthusiastic spectator, takes the throne.", "Regular imperial patronage continues."],
	["era_britain_44", 44, 2, "culture", 1, "colosseum", "Claudius Re-enacts a British Siege", "On the Campus Martius, Claudius stages the storming of a British town to celebrate his campaign.", "British captives reach the markets, and Rome hosts extra munera."],
	["era_nero_54", 54, 4, "imperial", 1, "colosseum", "Nero Becomes Emperor", "Nero succeeds Claudius and introduces new kinds of arena entertainment.", "Lavish and varied munera continue in Rome."],
	["era_nero_wood_57", 57, 2, "construction", 0, "colosseum", "Nero Builds a Wooden Amphitheatre", "Nero erects a wooden amphitheatre near the Campus Martius.", "Rome gains another arena for Nero's spectacles."],
	["era_pompeii_riot_59", 59, 2, "calamity", 1, "pompeii", "Riot Closes Pompeii's Arena", "A bloody riot between spectators from Pompeii and Nuceria leads the Senate to ban games at Pompeii.", "Pompeii hosts no munera for ten years."],
	["era_fire_64", 64, 3, "calamity", 1, "colosseum", "The Great Fire of Rome", "Fire devastates Rome and completely engulfs Nero's wooden amphitheatre.", "Rome's munera move to Capua while the city rebuilds."],
	["era_rome_reopen_66", 66, 1, "construction", 0, "colosseum", "Gladiator Games Return to Rome", "Rome resumes gladiator games in temporary venues after the Great Fire.", "Roman munera return to the city."],
	["era_vespasian_69", 69, 4, "imperial", 1, "colosseum", "Vespasian Becomes Emperor", "Vespasian ends the civil wars and founds the Flavian dynasty.", "Stability returns to the arena circuit."],
	["era_pompeii_return_70", 70, 1, "culture", 0, "pompeii", "Pompeii's Arena Reopens", "The ten-year ban ends and Pompeii again hosts gladiator games.", "Pompeii's ludi resume their munera."],
	["era_colosseum_build_70", 70, 2, "construction", 1, "colosseum", "Construction of the Colosseum Begins", "Vespasian begins building the Flavian Amphitheatre on the site of Nero's lake.", "Rome prepares for spectacles on an unprecedented scale."],
	["era_titus_79", 79, 2, "imperial", 1, "colosseum", "Titus Becomes Emperor", "Titus succeeds his father Vespasian.", "The new emperor oversees completion of the Colosseum."],
	["era_vesuvius_79", 79, 3, "calamity", 1, "pompeii", "Vesuvius Buries Pompeii", "Mount Vesuvius erupts and buries Pompeii beneath ash and pumice, destroying its amphitheatre.", "Pompeii closes permanently; its surviving ludi are displaced to other Campanian towns."],
]

const SOUTHERN_ITALY := ["capua", "pompeii", "puteoli", "puteoli_republican", "paestum", "nocera", "lecce", "lucera"]


static func ordinal(year: int) -> int:
	return year + 1 if year < 0 else year


static func years_between(a: int, b: int) -> int:
	return ordinal(b) - ordinal(a)


static func enabled(world: Dictionary) -> bool:
	return bool(world.get("full_era", false))


static func curve(points: Array, year: int, quarter: int = 1) -> float:
	var t := float(ordinal(year)) + float(clampi(quarter, 1, 4) - 1) / 4.0
	if t <= float(ordinal(int(points[0][0]))):
		return float(points[0][1])
	for i in range(1, points.size()):
		var a := float(ordinal(int(points[i - 1][0])))
		var b := float(ordinal(int(points[i][0])))
		if t <= b:
			return lerpf(float(points[i - 1][1]), float(points[i][1]), (t - a) / maxf(0.001, b - a))
	return float(points[points.size() - 1][1])


static func opening_year(aid: String) -> int:
	return int(VENUE_OPENINGS.get(aid, 70))


static func stone_year(aid: String) -> int:
	if aid == "pompeii":
		return -80
	if aid == "capua":
		return -60  ## ASSUMED: earlier stone arena from the late Republic; Pompeii remains first.
	if aid == "colosseum":
		return -29
	return int(HistoricalData.get_amphitheatre(aid).get("era_year", 80))


static func venue_scale(aid: String, year: int, quarter: int = 1) -> float:
	if year >= 80:
		return 1.0
	var g := curve(SCALE, year, quarter)
	var opened := opening_year(aid)
	if opened > -264:
		# ASSUMED: a new circuit starts smaller and matures over twenty years.
		var age := float(years_between(opened, year)) + float(quarter - 1) / 4.0
		g *= lerpf(0.45, 1.0, clampf(age / 20.0, 0.0, 1.0))
	# ASSUMED: converge to the established imperial circuit before the Colosseum opens.
	if year >= 70:
		var t := clampf((float(year - 70) + float(quarter - 1) / 4.0) / 9.0, 0.0, 1.0)
		g = lerpf(g, 1.0, t)
	return clampf(g, 0.05, 1.0)


static func schools_for(v: Dictionary, scale: float) -> int:
	var full := int(v.get("era_full_ludi", v.get("target_ludi_count", 2)))
	if scale >= 0.999:
		return full
	return clampi(int(ceil(float(full) * sqrt(scale) - 0.15)), 1, full)  ## ASSUMED


static func politicians_for(v: Dictionary, scale: float) -> int:
	var full := int(v.get("era_full_pols", 1))
	return clampi(int(ceil(float(full) * scale)), 1, full)


static func free_target(year: int, quarter: int, regional_base: float, war: float) -> float:
	var f := curve(FREE, year, quarter)
	f *= clampf(regional_base / 0.27, 0.75, 1.15)  ## ASSUMED regional variation
	f *= 1.0 - 0.35 * war  ## ASSUMED captive supply reduces the volunteer share
	return clampf(f, 0.01, 0.85)


static func is_revolt(year: int, quarter: int) -> bool:
	var now := year * 4 + quarter - 1
	return now >= -73 * 4 + 1 and now <= -71 * 4 + 3


static func war_at(year: int, quarter: int) -> Array:
	var now := year * 4 + clampi(quarter, 1, 4) - 1
	var best: Array = [0.0, ""]
	for w in WARS:
		if now >= int(w[0]) * 4 + int(w[1]) - 1 and now <= int(w[2]) * 4 + int(w[3]) - 1:
			if float(w[4]) > float(best[0]):
				best = [float(w[4]), str(w[5])]
	return best


## Late-Empire closure of smaller provincial circuits. ASSUMED ordering.
static func late_closure_year(aid: String) -> int:
	if aid in ["colosseum", "capua", "verona", "arles", "nimes", "carthage", "trier", "puteoli"]:
		return 404 if aid == "colosseum" else 10000
	var data := HistoricalData.get_amphitheatre(aid)
	var h := 0
	for i in aid.length():
		h = (h * 31 + aid.unicode_at(i)) % 997
	var major := int(data.get("capacity_num", 0)) >= 12000
	if major:
		return 399 if h % 2 == 0 else 10000
	# ASSUMED: some circuits close gradually; a minority survive into the early 5th century.
	if h % 4 == 0:
		return 10000
	if h % 4 == 1:
		return 399
	return 340 + (h % 5) * 12  ## ASSUMED: AD 340, 352, 364, 376 or 388


static func _tier_for(size: int) -> int:
	var tier := 0
	while tier < 3 and RomanUniverse.FACILITY_LUDUS_ROSTER_CAP[tier] < size:
		tier += 1
	return tier


static func set_structure(v: Dictionary, structure: String, year: int) -> void:
	var base := int(v.get("base_capacity_num", v.get("capacity_num", 0)))
	v["structure"] = structure
	v["tier"] = 0 if structure == "timber" else (2 if structure == "monumental" else 1)
	var mult := 1.0
	if structure == "timber":
		mult = 0.25  ## ASSUMED temporary forum stands
	elif structure == "monumental":
		mult = 1.0
	v["seating_multiplier"] = mult
	v["capacity_num"] = int(round(float(base) * mult))
	if structure != "timber":
		v["upgraded_year"] = year


static func rome_name(year: int, quarter: int) -> String:
	if year < -216 or (year == -216 and quarter < 3):
		return "Forum Boarium (Rome)"
	if year < -29 or (year == -29 and quarter < 2):
		return "Forum Romanum (Rome)"
	if year < 64 or (year == 64 and quarter < 3):
		return "Amphitheatre of Statilius Taurus (Rome)"
	if year < 80 or (year == 80 and quarter < 2):
		return "Temporary Arena (Rome)"
	return str(HistoricalData.get_amphitheatre("colosseum").get("name", "Colosseum"))


static func slot_targets(v: Dictionary, scale: float) -> Array[int]:
	var slots: Array = v.get("era_slots", [])
	var out: Array[int] = []
	if slots.is_empty():
		return out
	var n := schools_for(v, scale)
	var total := 0.0
	var chosen := 0.0
	for i in slots.size():
		total += float(slots[i])
		if i < n:
			chosen += float(slots[i])
	for i in slots.size():
		if scale >= 0.999:
			out.append(int(slots[i]))
		elif i < n:
			out.append(clampi(int(round(total * scale * float(slots[i]) / maxf(1.0, chosen))), 4, 72))  ## ASSUMED minimum troupe
		else:
			out.append(maxi(4, int(round(float(slots[i]) * scale))))
	return out


static func apply_scale(v: Dictionary, year: int, quarter: int) -> void:
	var aid := str(v["arena_id"])
	var scale := venue_scale(aid, year, quarter)
	var targets := slot_targets(v, scale)
	var n := schools_for(v, scale)
	# Schools never disappear merely because of rounding; growth only adds schools.
	v["target_ludi_count"] = maxi(n, (v.get("ludi", []) as Array).size()) if year < 80 else n
	v["target_pol_count"] = politicians_for(v, scale)
	v["era_targets"] = targets
	var used := {}
	var ludi: Array = v.get("ludi", [])
	for l in ludi:
		var slot := int(l.get("era_slot", -1))
		if slot < 0 or slot >= targets.size() or used.has(slot):
			slot = -1
			for i in targets.size():
				if not used.has(i):
					# Prefer a slot not already claimed by another school.
					var claimed := false
					for other in ludi:
						if not is_same(other, l) and int(other.get("era_slot", -1)) == i:
							claimed = true
							break
					if not claimed:
						slot = i
						break
		if slot < 0:
			slot = maxi(0, targets.size() - 1)
		l["era_slot"] = slot
		used[slot] = true
		if slot < targets.size():
			var target := int(targets[slot])
			l["target_size"] = target
			var need := _tier_for(target)
			if int(l.get("ludus_tier", 0)) < need:
				l["ludus_tier"] = need
				l["has_ludus"] = need >= 1


static func next_slot(v: Dictionary) -> int:
	var targets: Array = v.get("era_targets", [])
	for i in targets.size():
		var found := false
		for l in v.get("ludi", []):
			if int(l.get("era_slot", -1)) == i:
				found = true
				break
		if not found:
			return i
	return maxi(0, targets.size() - 1)


static func deactivate(v: Dictionary, status: String, year: int) -> void:
	v["active"] = false
	v["era_status"] = status
	v["closed_year"] = year
	v["ludi"] = []
	v["politicians"] = []
	v["target_ludi_count"] = 0
	v["target_pol_count"] = 0
	v.erase("_waiting_fighters")
	v.erase("_folded_targets")
	v.erase("vacant_school_targets")


static func is_active(v: Dictionary) -> bool:
	return bool(v.get("active", true))


## Converts a freshly generated blueprint world into the smaller historical world.
static func initialize(world: Dictionary, year: int, quarter: int, rng: RandomNumberGenerator) -> void:
	world["full_era"] = true
	world["start_year"] = year
	var amphs: Dictionary = world["amphitheatres"]
	var war := float(war_at(year, quarter)[0])
	for aid in amphs:
		var v: Dictionary = amphs[aid]
		var slots: Array = []
		for i in (v["ludi"] as Array).size():
			var l: Dictionary = v["ludi"][i]
			slots.append(int(l["target_size"]))
			l["era_slot"] = i
		v["era_slots"] = slots
		v["era_full_ludi"] = int(v["target_ludi_count"])
		v["era_full_pols"] = int(v["target_pol_count"])
		v["base_capacity_num"] = int(v.get("capacity_num", 0))
		v["munera_count"] = 0
		v["civic_building_fund"] = 0.0
		v["upgraded_year"] = 0
		v["opened_year"] = opening_year(str(aid))
		set_structure(v, "timber", 0)

		var opened := year >= opening_year(str(aid))
		var destroyed := str(aid) == "pompeii" and (year > 79 or (year == 79 and quarter >= 3))
		if not opened or destroyed:
			deactivate(v, "destroyed" if destroyed else "unbuilt", year if destroyed else 0)
			continue
		v["active"] = true
		v["era_status"] = "active"
		var scale := venue_scale(str(aid), year, quarter)
		var n := schools_for(v, scale)
		v["ludi"] = (v["ludi"] as Array).slice(0, n)
		v["politicians"] = (v["politicians"] as Array).slice(0, politicians_for(v, scale))
		apply_scale(v, year, quarter)
		for l in v["ludi"]:
			var target := int(l["target_size"])
			var fs: Array = l["fighters"]
			if fs.size() > target:
				fs = fs.slice(0, target)
			l["fighters"] = fs
			var tier := _tier_for(target)
			if year >= -146 and target >= 18:
				tier = maxi(tier, 1)  ## ASSUMED formal schools spread in the 2nd century BC
			l["ludus_tier"] = tier
			l["has_ludus"] = tier >= 1
			l["infirmary_tier"] = 0 if year < -42 else mini(int(l.get("infirmary_tier", 0)), 1)
			l["has_infirmary"] = int(l["infirmary_tier"]) > 0
			l["armoury_tier"] = 0 if year < -42 else int(l.get("armoury_tier", 0))
			l["training_tools_tier"] = 0 if year < -146 else int(l.get("training_tools_tier", 0))
			l["is_imperial"] = false
			l["treasury"] = 120 + fs.size() * 8  ## ASSUMED initial troupe funds
			l["shows_supplied"] = 0
			for f in fs:
				var base := RomanUniverse._free_share(str(aid))
				var free := rng.randf() < free_target(year, quarter, base, war)
				f["status"] = "free" if free else "slave"
		for p in v["politicians"]:
			if year < -122:
				p["role"] = "Funeral Sponsor"
			elif year < -27 and str(p.get("role", "")) in ["Flamen Augustalis", "Procurator Munerum"]:
				p["role"] = "Senator" if str(aid) == "colosseum" else "Duovir"

		var sy := stone_year(str(aid))
		if year >= sy and sy < 80:
			if str(aid) == "colosseum":
				if (year > -29 or quarter >= 2) and (year < 64 or (year == 64 and quarter < 3)):
					set_structure(v, "stone", -29)
			else:
				set_structure(v, "stone", sy)
		if str(aid) == "colosseum":
			v["name"] = rome_name(year, quarter)

	world["chronicle"] = [{
		"date": "%s · Q%d" % [RomanUniverse.format_year(year), clampi(quarter, 1, 4)],
		"kind": "world",
		"text": "Funeral troupes and local sponsors begin the %s circuit." % ("Middle Republic" if year < -133 else RomanUniverse.era_label_for_year(year)),
	}]


static func _emit(world: Dictionary, id: String, year: int, quarter: int, category: String,
		title: String, body: String, effect: String, aid: String, important: bool = false) -> void:
	RomanUniverse.ET.emit(world, id, year, quarter, category, title, body, effect, aid, important)


static func _release_count(v: Dictionary) -> int:
	var n := 0
	for l in v.get("ludi", []):
		for f in l.get("fighters", []):
			if bool(f.get("alive", true)):
				n += 1
	return n


## Applies openings, historical venue changes, disasters and late closures.
## Called once at the beginning of each living-world quarter.
static func progress(world: Dictionary, year: int, quarter: int, rng: RandomNumberGenerator) -> Dictionary:
	var amphs: Dictionary = world["amphitheatres"]
	var s: Dictionary = world["era_state"]
	var stats := {"escaped": 0, "died": 0, "displaced": 0, "released": 0}
	var now := year * 4 + quarter - 1

	if year < 80 or (year == 80 and quarter <= 2):
		for aid in amphs:
			var v: Dictionary = amphs[aid]
			if not is_active(v):
				if str(v.get("era_status", "")) == "unbuilt" and year >= opening_year(str(aid)):
					v["active"] = true
					v["era_status"] = "active"
					v["opened_year"] = year
					v["closed_year"] = 0
					set_structure(v, "stone" if str(aid) == "pompeii" else "timber", year)
					apply_scale(v, year, quarter)
					var city := str(v.get("city", aid))
					if str(aid) != "pompeii":
						_emit(world, "era_open_%s" % str(aid), year, quarter, "construction",
							"Gladiator Games Come to %s" % city,
							"Travelling troupes begin giving gladiator games in %s, using temporary wooden stands." % city,
							"A new venue opens on the growing circuit.", str(aid), false)
				continue
			if year < 80:
				apply_scale(v, year, quarter)
			elif year == 80 and quarter == 1:
				apply_scale(v, year, quarter)

	if amphs.has("colosseum"):
		var rome: Dictionary = amphs["colosseum"]
		if year < 80 or (year == 80 and quarter <= 2):
			rome["name"] = rome_name(year, quarter)
			if year == -29 and quarter == 2:
				set_structure(rome, "stone", year)
			elif year == 64 and quarter == 3:
				set_structure(rome, "timber", 0)
				rome["upgraded_year"] = 0
			elif year == 80 and quarter == 2:
				set_structure(rome, "monumental", 0)
				rome["upgraded_year"] = 0
				rome["seating_multiplier"] = 1.0
				var imp_names := ["Ludus Magnus", "Ludus Dacicus", "Ludus Matutinus", "Ludus Gallicus"]
				var rl: Array = rome["ludi"]
				for i in mini(4, rl.size()):
					var l: Dictionary = rl[i]
					l["is_imperial"] = true
					l["name"] = imp_names[i]
					for f in l["fighters"]:
						f["ludus"] = imp_names[i]

	# Spartacus revolt: escapes and deaths concentrated in Capua and southern Italy.
	if is_revolt(year, quarter):
		for aid in SOUTHERN_ITALY:
			if not amphs.has(aid) or not is_active(amphs[aid]):
				continue
			var v: Dictionary = amphs[aid]
			var opening: bool = year == -73 and quarter == 2
			for l in v["ludi"]:
				var kept: Array = []
				for f in l["fighters"]:
					if not bool(f.get("alive", true)):
						kept.append(f)
						continue
					var p := 0.0
					if str(f.get("status", "slave")) == "slave":
						if str(aid) == "capua":
							p = 0.30 if opening else 0.035  ## ASSUMED
						else:
							p = 0.10 if opening else 0.020  ## ASSUMED
					var roll := rng.randf()
					if roll < p:
						if roll < p * 0.7:
							stats["escaped"] = int(stats["escaped"]) + 1
						else:
							stats["died"] = int(stats["died"]) + 1
					else:
						kept.append(f)
				l["fighters"] = kept

	# Vesuvius permanently destroys Pompeii and displaces its surviving schools.
	if amphs.has("pompeii") and is_active(amphs["pompeii"]) and now >= 79 * 4 + 2:
		var pom: Dictionary = amphs["pompeii"]
		var survivors: Array = []
		var money := 0
		for l in pom["ludi"]:
			money += int(l.get("treasury", 0))
			for f in l["fighters"]:
				if not bool(f.get("alive", true)):
					continue
				if rng.randf() < 0.30:  ## ASSUMED eruption mortality
					stats["died"] = int(stats["died"]) + 1
				else:
					survivors.append(f)
		var hosts: Array = []
		for host in ["puteoli", "capua", "nocera", "puteoli_republican"]:
			if amphs.has(host) and is_active(amphs[host]):
				for l in amphs[host]["ludi"]:
					hosts.append(l)
		var moved := 0
		for f in survivors:
			var best: Dictionary = {}
			var best_room := -1000
			for l in hosts:
				var cap := int(RomanUniverse.FACILITY_LUDUS_ROSTER_CAP[clampi(int(l.get("ludus_tier", 0)), 0, 3)])
				var room := cap - (l["fighters"] as Array).size()
				var score := int(l.get("target_size", 10)) - (l["fighters"] as Array).size()
				if room > 0 and score > best_room:
					best = l
					best_room = score
			if best.is_empty():
				stats["released"] = int(stats["released"]) + 1
				continue
			f["ludus_id"] = str(best["id"])
			f["ludus"] = str(best["name"])
			f["lanista"] = str(best["lanista"])
			f["arena_id"] = str(best["arena_id"])
			(best["fighters"] as Array).append(f)
			moved += 1
		if not hosts.is_empty():
			hosts[0]["treasury"] = int(hosts[0].get("treasury", 0)) + money
		stats["displaced"] = moved
		deactivate(pom, "destroyed", 79)
		pom["structure"] = "stone"

	# Late-Empire bans close circuits permanently, beginning with smaller towns.
	if year >= 325:
		for aid in amphs:
			var v: Dictionary = amphs[aid]
			if not is_active(v):
				continue
			var close_y := late_closure_year(str(aid))
			if year >= close_y:
				stats["released"] = int(stats["released"]) + _release_count(v)
				deactivate(v, "closed", year)
				var city := str(v.get("city", aid))
				_emit(world, "era_close_%s" % str(aid), year, quarter, "imperial",
					"Gladiator Games End in %s" % city,
					"Under imperial restrictions, the ludi of %s close and its arena stops hosting gladiator munera." % city,
					"The remaining fighters are released.", str(aid), str(aid) == "colosseum")

	for key in stats:
		var total_key := "full_era_" + str(key)
		s[total_key] = int(s.get(total_key, 0)) + int(stats[key])
	return stats



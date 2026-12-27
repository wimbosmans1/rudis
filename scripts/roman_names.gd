extends RefCounted
## Job 47: deterministic Roman names for gladiators, lanistae and ludi.
## Gladiator stage names follow the arena tradition described by Fik Meijer
## (Spiculus, Celadus, Hermes, Pugnax, Ferox, Tigris, Hilarus, Columbus, ...).
## Lanistae use Roman tria nomina. Provincial ludi named after their lanista
## are invented in authentic Roman form; the imperial and Capuan ludi are historical.

const GLADIATORS: Array[String] = [
	"Spiculus", "Celadus", "Crescens", "Flamma", "Priscus", "Verus",
	"Hermes", "Triumphus", "Tigris", "Afer", "Pardus", "Severus",
	"Ferox", "Astacius", "Tetraites", "Petraites", "Columbus", "Beryllus",
	"Pugnax", "Murranus", "Glaucus", "Lycus", "Drusus", "Rutuba",
	"Syrus", "Thrax", "Vindex", "Scorpion", "Lykos", "Calvus",
	"Attalus", "Hilarus", "Victor", "Invictus", "Felix", "Fortis",
	"Castor", "Pollux", "Auctus", "Nasica", "Incitatus", "Asteropaeus",
	"Urbicus", "Eros", "Hyacinthus", "Narcissus", "Serpentius", "Crixus",
	"Bato", "Secundus", "Maximus", "Oenomaus", "Spartacus", "Achilles",
	"Hector", "Aiax", "Hercules", "Perseus", "Theseus", "Meleager",
	"Orpheus", "Phoenix", "Carpophorus", "Amandus", "Audax", "Aquila",
	"Leo", "Ursus", "Lupus", "Taurus", "Aper", "Corax",
	"Nobilior", "Celer", "Velox", "Fidelis", "Constans", "Valens",
	"Potens", "Superbus", "Albanus", "Gallus", "Dacus", "Germanus",
	"Parthus", "Scytha", "Cilix", "Lydus", "Phryx", "Eutyches",
	"Euphrates", "Zmaragdus", "Admetus", "Amor", "Cupido", "Hylas",
	"Linus", "Nereus", "Triton", "Diomedes", "Patroclus",
	"Sarpedon", "Telamon", "Tydeus", "Aeneas", "Turnus", "Pallas",
	"Evander", "Herennius", "Iucundus", "Liberalis", "Martialis", "Mercurius",
	"Optatus", "Primus", "Probus", "Restitutus", "Saturninus", "Successus",
	"Vitalis", "Zethus", "Faustus", "Candidus", "Ingenuus", "Macer",
]

## Overflow distinguishes fighters with Roman epithets, never numbered placeholders.
const EPITHETS: Array[String] = [
	"Maior", "Minor", "Campanus", "Siculus", "Hispanus", "Britannicus",
	"Graecus", "Aegyptius", "Mauretanus", "Dalmaticus", "Illyricus", "Asianus",
	"Thrax", "Syrus", "Gallus", "Dacus", "Afer", "Germanus",
	"Cappadox", "Bithynus", "Pannonius", "Noricus", "Sardus", "Creticus",
]

## [full name, genitive of cognomen, home city, region]
const LANISTAE: Array = [
	["Gnaeus Lentulus Batiatus", "Batiati", "Capua", "Italy"],
	["Marcus Vipsanius Corvus", "Corvi", "Puteoli", "Italy"],
	["Lucius Aurelius Balbus", "Balbi", "Verona", "Italy"],
	["Quintus Petronius Rufus", "Rufi", "Capua", "Italy"],
	["Titus Flavius Sabinus", "Sabini", "Roma", "Italy"],
	["Publius Cornelius Scaurus", "Scauri", "Lugdunum", "Gaul"],
	["Gaius Cassius Varro", "Varronis", "Tarraco", "Hispania"],
	["Decimus Junius Silanus", "Silani", "Roma", "Italy"],
	["Sextus Pompeius Niger", "Nigri", "Nemausus", "Gaul"],
	["Aulus Gabinius Crassus", "Crassi", "Roma", "Italy"],
	["Manius Acilius Glabrio", "Glabrionis", "Roma", "Italy"],
	["Servius Sulpicius Galba", "Galbae", "Arelate", "Gaul"],
	["Numerius Popidius Celsinus", "Celsini", "Pompeii", "Italy"],
	["Spurius Lucretius Tricipitinus", "Tricipitini", "Carthago", "North Africa"],
	["Lucius Caecilius Iucundus", "Iucundi", "Nuceria", "Italy"],
	["Marcus Tullius Laurea", "Laureae", "Syracusae", "Sicily & Sardinia"],
	["Gaius Valerius Fronto", "Frontonis", "Emerita Augusta", "Hispania"],
	["Publius Aelius Naso", "Nasonis", "Salona", "Istria & Dalmatia"],
	["Titus Aurelius Fulvus", "Fulvi", "Augusta Treverorum", "Alps, Rhine & Danube"],
	["Quintus Horatius Flaccus", "Flacci", "Burdigala", "Gaul"],
	["Decimus Laelius Balbinus", "Balbini", "Mediolanum", "Italy"],
	["Sextus Afranius Burrus", "Burri", "Thysdrus", "North Africa"],
	["Aulus Plautius Lateranus", "Laterani", "Roma", "Italy"],
	["Gnaeus Domitius Ahenobarbus", "Ahenobarbi", "Roma", "Italy"],
]

const LEGACY_SCHOOLS := {
	"Ludus Capuanus": 0,
	"Familia Pompeiana": 1,
	"Schola Arelatensis": 2,
	"Ludus Baeticus": 3,
}
const LEGACY_LANISTAE := {
	"Gnaeus Lentulus": "Gnaeus Lentulus Batiatus",
	"Numerius Popidius": "Numerius Popidius Celsinus",
	"Lucius Valerius": "Servius Sulpicius Galba",
	"Quintus Fabius": "Gaius Cassius Varro",
}
## Previous roster names were ordinary citizen praenomina/nomina, not arena stage names.
const LEGACY_ROSTER_NAMES := [
	"Marcus", "Titus", "Cassius", "Valerius", "Quintus",
	"Sextus", "Rufus", "Gaius", "Decimus",
]
const LEGACY_AI_NAMES := ["Nero-Bato", "Marcus-Vero", "Lucian", "Aurelius", "Gnaeus"]

static var _generic_re: RegEx = null


static func stable_hash(key: String) -> int:
	var h := 5381
	for i in key.length():
		h = (h * 33 + key.unicode_at(i)) % 2147483647
	return h


static func clean(value: Variant) -> String:
	if value == null:
		return ""
	if not (value is String or value is StringName):
		return ""
	return str(value).strip_edges()


static func is_generic(value: Variant) -> bool:
	var s := clean(value)
	if s.is_empty():
		return true
	if _generic_re == null:
		_generic_re = RegEx.new()
		_generic_re.compile("(?i)^(ai[ -]?)?(gladiator|fighter|lanista|school|ludus|opponent|rival|enemy|recruit|rookie|slave|player|you|unknown|unnamed|none|null|<null>|placeholder|free agent|capua ludus|your ludus|my ludus|my school|your school)([ _#-]*[0-9]+)?$")
	return _generic_re.search(s) != null


static func contains_name(list: Array, name: String) -> bool:
	var low := name.to_lower()
	for n in list:
		if str(n).to_lower() == low:
			return true
	return false


## Deterministic unique gladiator name. key selects the starting point.
static func gladiator(key: String, used: Array = []) -> String:
	var start := posmod(stable_hash(key), GLADIATORS.size())
	var taken := {}
	for u in used:
		taken[str(u).to_lower()] = true
	var cycle := 0
	while true:
		for i in GLADIATORS.size():
			var base: String = GLADIATORS[(start + i) % GLADIATORS.size()]
			var candidate := base
			if cycle > 0:
				var ep: String = EPITHETS[(cycle - 1) % EPITHETS.size()]
				candidate = base + " " + ep
				var extra := int((cycle - 1) / EPITHETS.size())
				if extra > 0:
					candidate += " " + EPITHETS[(extra - 1) % EPITHETS.size()] + (" Tertius" if extra > EPITHETS.size() else "")
			if not taken.has(candidate.to_lower()):
				return candidate
		cycle += 1
		if cycle > 2000:
			# Practically unreachable; keep returning a Roman-style unique name.
			return GLADIATORS[start] + " " + _latin_ordinal(cycle + taken.size())
	return GLADIATORS[start]


static func _latin_ordinal(n: int) -> String:
	# Only used after an enormous number of fighters; spells the index in Latin letters.
	var letters := "ABCDEFGHILMNOPRSTV"
	var out := ""
	var v := maxi(0, n)
	while true:
		out = letters[v % letters.length()] + out
		v = int(v / letters.length())
		if v == 0:
			break
	return out.capitalize()


static func lanista_entry(full_name: String) -> Array:
	for e in LANISTAE:
		if str(e[0]) == full_name:
			return e
	return []


static func lanista(key: String, used: Array = []) -> String:
	var start := posmod(stable_hash(key), LANISTAE.size())
	for i in LANISTAE.size():
		var n := str(LANISTAE[(start + i) % LANISTAE.size()][0])
		if not contains_name(used, n):
			return n
	# More lanistae than the curated list: combine Roman praenomina, nomina and cognomina.
	var praenomina := ["Marcus", "Lucius", "Gaius", "Quintus", "Titus", "Publius", "Decimus", "Sextus"]
	var nomina := ["Aemilius", "Claudius", "Fabius", "Julius", "Licinius", "Octavius", "Sergius", "Valerius"]
	for cycle in range(1, 100):
		for i in LANISTAE.size():
			var e: Array = LANISTAE[(start + i) % LANISTAE.size()]
			var parts := str(e[0]).split(" ")
			var n := "%s %s %s" % [praenomina[(i + cycle) % praenomina.size()], nomina[(i * 3 + cycle) % nomina.size()], parts[2]]
			if not contains_name(used, n):
				return n
	return str(LANISTAE[start][0])


static func city_for_era(era_id: String, year: int) -> String:
	match era_id:
		"pompeii_55ad":
			return "Pompeii" if year < 80 else "Puteoli"
		"colosseum_80ad":
			return "Roma"
		"decree_177ad":
			return "Verona"
		"twilight_395ad":
			return "Thysdrus"
	return "Capua"


static func school_for_lanista(owner: String, city: String) -> String:
	var e := lanista_entry(owner)
	var genitive := ""
	if not e.is_empty():
		genitive = str(e[1])
	else:
		var parts := owner.split(" ", false)
		var last := str(parts[parts.size() - 1]) if parts.size() > 0 else "Corvus"
		for entry in LANISTAE:
			if str(entry[0]).split(" ")[2] == last:
				genitive = str(entry[1])
				break
		if genitive.is_empty():
			if last.ends_with("ius"):
				genitive = last.substr(0, last.length() - 2) + "i"
			elif last.ends_with("us"):
				genitive = last.substr(0, last.length() - 2) + "i"
			elif last.ends_with("a"):
				genitive = last + "e"
			elif last.ends_with("o"):
				genitive = last + "nis"
			else:
				genitive = last + "is"
	return "Ludus %s — %s" % [genitive, city]


static func school(name: String, owner: String, city: String, region: String) -> Dictionary:
	return {"name": name, "lanista": owner, "city": city, "region": region}


## School and lanista of a Slave or Free Gladiator starting in a given era.
static func employer_school(era_id: String, year: int, free_gladiator: bool) -> Dictionary:
	if year >= 80:
		if era_id == "decree_177ad":
			if free_gladiator:
				return school("Ludus Dacicus", "Decimus Junius Silanus", "Roma", "Italy")
			return school("Ludus Balbi — Verona", "Lucius Aurelius Balbus", "Verona", "Italy")
		if era_id == "twilight_395ad":
			if free_gladiator:
				return school("Ludus Matutinus", "Manius Acilius Glabrio", "Roma", "Italy")
			return school("Ludus Burri — Thysdrus", "Sextus Afranius Burrus", "Thysdrus", "North Africa")
		if free_gladiator:
			return school("Ludus Gallicus", "Aulus Gabinius Crassus", "Roma", "Italy")
		return school("Ludus Magnus", "Titus Flavius Sabinus", "Roma", "Italy")
	if era_id == "pompeii_55ad":
		if free_gladiator:
			return school("Ludus Iulianus — Capua", "Quintus Petronius Rufus", "Capua", "Italy")
		return school("Ludus Pompeiensis — Pompeii", "Numerius Popidius Celsinus", "Pompeii", "Italy")
	if free_gladiator:
		if year >= -49:
			return school("Ludus Iulianus — Capua", "Quintus Petronius Rufus", "Capua", "Italy")
		return school("Ludus Rufi — Capua", "Quintus Petronius Rufus", "Capua", "Italy")
	return school("Ludus Lentuli Batiati — Capua", "Gnaeus Lentulus Batiatus", "Capua", "Italy")


static func _rival(s: Dictionary, index: int) -> Dictionary:
	var renown := [58, 52, 46, 48]
	var funds := [260, 220, 190, 200]
	var shows := [3, 2, 2, 2]
	var i := posmod(index, 4)
	var d := s.duplicate(true)
	d["renown"] = renown[i]
	d["funds"] = funds[i]
	d["shows_supplied"] = shows[i]
	return d


## Four rival ludi (the living-world directory size), chosen for the era.
static func rival_schools(year: int) -> Array:
	var base: Array = []
	if year >= 80:
		base = [
			school("Ludus Magnus", "Titus Flavius Sabinus", "Roma", "Italy"),
			school("Ludus Balbi — Verona", "Lucius Aurelius Balbus", "Verona", "Italy"),
			school("Ludus Scauri — Lugdunum", "Publius Cornelius Scaurus", "Lugdunum", "Gaul"),
			school("Ludus Varronis — Tarraco", "Gaius Cassius Varro", "Tarraco", "Hispania"),
		]
	else:
		base = [
			school("Ludus Iulianus — Capua", "Quintus Petronius Rufus", "Capua", "Italy") if year >= -49 else school("Ludus Lentuli Batiati — Capua", "Gnaeus Lentulus Batiatus", "Capua", "Italy"),
			school("Ludus Pompeiensis — Pompeii", "Numerius Popidius Celsinus", "Pompeii", "Italy"),
			school("Ludus Galbae — Arelate", "Servius Sulpicius Galba", "Arelate", "Gaul"),
			school("Ludus Varronis — Tarraco", "Gaius Cassius Varro", "Tarraco", "Hispania"),
		]
	var out: Array = []
	for i in base.size():
		out.append(_rival(base[i], i))
	return out


## Alternative schools used when a rival would duplicate the player's own school.
static func alternative_schools(year: int) -> Array:
	var out: Array = []
	if year >= 80:
		out.append(school("Ludus Dacicus", "Decimus Junius Silanus", "Roma", "Italy"))
		out.append(school("Ludus Matutinus", "Manius Acilius Glabrio", "Roma", "Italy"))
		out.append(school("Ludus Gallicus", "Aulus Gabinius Crassus", "Roma", "Italy"))
		out.append(school("Ludus Magnus", "Titus Flavius Sabinus", "Roma", "Italy"))
	for e in LANISTAE:
		var city := str(e[2])
		if city == "Pompeii" and year >= 80:
			continue
		if city == "Roma" and year < 80:
			continue
		out.append(school(school_for_lanista(str(e[0]), city), str(e[0]), city, str(e[3])))
	return out


static func alternative_school(year: int, used_schools: Array, used_lanistae: Array, region: String = "") -> Dictionary:
	var alts := alternative_schools(year)
	for pass_i in 2:
		for a in alts:
			if pass_i == 0 and not region.is_empty() and str(a["region"]) != region:
				continue
			if not contains_name(used_schools, str(a["name"])) and not contains_name(used_lanistae, str(a["lanista"])):
				return (a as Dictionary).duplicate(true)
	var owner := lanista("alternative:%d" % used_lanistae.size(), used_lanistae)
	return school(school_for_lanista(owner, "Capua"), owner, "Capua", "Italy")


static func is_generic_school(value: Variant) -> bool:
	var s := clean(value)
	if is_generic(s):
		return true
	return LEGACY_SCHOOLS.has(s) or s.to_lower() in ["your capua ludus", "the capua ludus", "capua gladiator school", "gladiator school", "ai school", "rival ludus"]


static func is_generic_lanista(value: Variant) -> bool:
	var s := clean(value)
	return is_generic(s) or LEGACY_LANISTAE.has(s)


static func is_generic_fighter(value: Variant, legacy: bool = false) -> bool:
	var s := clean(value)
	if is_generic(s):
		return true
	if LEGACY_AI_NAMES.has(s):
		return true
	if legacy and LEGACY_ROSTER_NAMES.has(s):
		return true
	# Old opponent labels such as "Novice Thraex" or a bare gladiator class.
	for cls in ["Murmillo", "Retiarius", "Secutor", "Thraex", "Hoplomachus", "Provocator"]:
		if s == cls:
			# Thrax is the stage name; Thraex is the class.
			return true
		if s.ends_with(" " + cls):
			return true
	return false


## Proper names that the English terminology toggle must leave intact.
static func protected_names() -> Array:
	var out: Array = []
	for n in [
		"Ludus Magnus", "Ludus Dacicus", "Ludus Matutinus", "Ludus Gallicus",
		"Ludus Lentuli Batiati", "Ludus Batiati", "Ludus Iulianus", "Ludus Pompeiensis",
		"Ludus Nigrini",
	]:
		out.append(n)
	for e in LANISTAE:
		out.append("Ludus " + str(e[1]))
		out.append(str(e[0]))
	for n in GLADIATORS:
		out.append(n)
	return out


## Single-pass, whole-word replacement used when migrating older save logs.
static func replace_names(text: String, mapping: Dictionary) -> String:
	if text.is_empty() or mapping.is_empty():
		return text
	var keys: Array = []
	for k in mapping.keys():
		if not str(k).is_empty() and not str(mapping[k]).is_empty():
			keys.append(str(k))
	keys.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var out := ""
	var pos := 0
	while pos < text.length():
		var matched := ""
		for k in keys:
			var key := str(k)
			if text.substr(pos, key.length()) == key:
				var before := text.substr(pos - 1, 1) if pos > 0 else ""
				var end := pos + key.length()
				var after := text.substr(end, 1) if end < text.length() else ""
				if not _letter(before) and not _letter(after):
					matched = key
					break
		if matched.is_empty():
			out += text[pos]
			pos += 1
		else:
			out += str(mapping[matched])
			pos += matched.length()
	return out


static func _letter(c: String) -> bool:
	if c.is_empty():
		return false
	var code := c.unicode_at(0)
	return (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or (code >= 48 and code <= 57)


## Removes the "You - " marker and the class suffix from a HUD name.
static func short_name(display: String) -> String:
	var s := display.trim_prefix("You - ")
	var i := s.find(" (")
	if i >= 0:
		s = s.substr(0, i)
	return s

## Job 49: Roman political & magistrate names (editores, duoviri, aediles, senators).
const POLITICIAN_PRAENOMINA: Array[String] = [
	"Marcus", "Lucius", "Gaius", "Quintus", "Titus", "Publius", "Decimus", "Sextus",
	"Aulus", "Gnaeus", "Spurius", "Manius", "Servius", "Tiberius",
]
const POLITICIAN_NOMINA: Array[String] = [
	"Clodius", "Flavius", "Cornelius", "Valerius", "Fabius", "Aemilius", "Calpurnius",
	"Domitius", "Plinius", "Suetonius", "Tacitus", "Vettius", "Caecilius", "Nonius",
	"Vibius", "Scribonius", "Sempronius", "Postumius", "Manlius", "Sulpicius",
]
const POLITICIAN_COGNOMINA: Array[String] = [
	"Flaccus", "Piso", "Marcellus", "Priscus", "Severus", "Paullus", "Celer",
	"Longinus", "Crispus", "Rufinus", "Messalla", "Nerva", "Agricola", "Frontinus",
	"Bassus", "Capito", "Gallus", "Maximus", "Regulus", "Secundus", "Torquatus", "Varus",
]


static func politician(key: String, used: Array = []) -> String:
	var h := stable_hash(key)
	var taken := {}
	for u in used:
		taken[str(u).to_lower()] = true
	var np := POLITICIAN_PRAENOMINA.size()
	var nn := POLITICIAN_NOMINA.size()
	var nc := POLITICIAN_COGNOMINA.size()
	var total := np * nn * nc
	var start := posmod(h, total)
	for step in mini(total, 1500):
		var idx := (start + step * 17) % total
		var ip := idx % np
		var ino := int(idx / np) % nn
		var ic := int(idx / (np * nn)) % nc
		var candidate := "%s %s %s" % [POLITICIAN_PRAENOMINA[ip], POLITICIAN_NOMINA[ino], POLITICIAN_COGNOMINA[ic]]
		if not taken.has(candidate.to_lower()):
			return candidate
	return "%s %s %s" % [POLITICIAN_PRAENOMINA[h % np], POLITICIAN_NOMINA[h % nn], POLITICIAN_COGNOMINA[h % nc]]


## Unique school name for a lanista in any of the 45 amphitheatre cities.
static func school_for_city(owner: String, city: String, used_schools: Array = []) -> String:
	var taken := {}
	for u in used_schools:
		taken[str(u).to_lower()] = true
	return school_for_city_unique(owner, city, taken)


## Fast O(1) unique gladiator name using a shared lowercase Dictionary (mutates taken).
static func gladiator_unique(key: String, taken: Dictionary) -> String:
	var h := stable_hash(key)
	var ng := GLADIATORS.size()
	var ne := EPITHETS.size()
	var start := posmod(h, ng)
	# Prefer single-word stage name while base pool has room.
	if taken.size() < ng:
		for i in ng:
			var base: String = GLADIATORS[(start + i) % ng]
			var lo := base.to_lower()
			if not taken.has(lo):
				taken[lo] = true
				return base
	# Combine stage name + Roman origin/arena epithet (125 x 24 = 3,000 crisp 2-word names).
	var total := ng * ne
	var combo_start := posmod(h, total)
	var stride := 131  # Coprime with 3000 so every combination is visited cleanly.
	for step in total:
		var idx := (combo_start + step * stride) % total
		var base: String = GLADIATORS[idx % ng]
		var ep: String = EPITHETS[int(idx / ng) % ne]
		if base == ep:
			continue
		var candidate := base + " " + ep
		var lo := candidate.to_lower()
		if not taken.has(lo):
			taken[lo] = true
			return candidate
	# Overflow beyond 3,125 simultaneous fighters: 2 epithets.
	for step in 2000:
		var base: String = GLADIATORS[(start + step) % ng]
		var ep1: String = EPITHETS[(h + step) % ne]
		var ep2: String = EPITHETS[(h + step * 7 + 3) % ne]
		var candidate := "%s %s %s" % [base, ep1, ep2]
		var lo := candidate.to_lower()
		if not taken.has(lo):
			taken[lo] = true
			return candidate
	var fallback := GLADIATORS[start] + " " + _latin_ordinal(taken.size() + 1)
	taken[fallback.to_lower()] = true
	return fallback


## Fast O(1) unique lanista name using a shared lowercase Dictionary (mutates taken).
static func lanista_unique(key: String, taken: Dictionary) -> String:
	var h := stable_hash(key)
	var nl := LANISTAE.size()
	var start := posmod(h, nl)
	if taken.size() < nl:
		for i in nl:
			var n := str(LANISTAE[(start + i) % nl][0])
			var lo := n.to_lower()
			if not taken.has(lo):
				taken[lo] = true
				return n
	var praenomina := ["Marcus", "Lucius", "Gaius", "Quintus", "Titus", "Publius", "Decimus", "Sextus", "Aulus", "Gnaeus", "Spurius", "Servius"]
	var nomina := ["Aemilius", "Claudius", "Fabius", "Julius", "Licinius", "Octavius", "Sergius", "Valerius",
		"Cornelius", "Aurelius", "Petronius", "Cassius", "Domitius", "Pompeius", "Caecilius", "Vipsanius"]
	var np := praenomina.size()
	var nn := nomina.size()
	var total := np * nn * nl
	var cstart := posmod(h, total)
	for step in mini(total, 1200):
		var idx := (cstart + step * 37) % total
		var ip := idx % np
		var ino := int(idx / np) % nn
		var ic := int(idx / (np * nn)) % nl
		var parts := str(LANISTAE[ic][0]).split(" ")
		var n := "%s %s %s" % [praenomina[ip], nomina[ino], parts[2]]
		var lo := n.to_lower()
		if not taken.has(lo):
			taken[lo] = true
			return n
	var fb := str(LANISTAE[start][0])
	taken[fb.to_lower()] = true
	return fb


## Fast O(1) unique politician name using a shared lowercase Dictionary (mutates taken).
static func politician_unique(key: String, taken: Dictionary) -> String:
	var h := stable_hash(key)
	var np := POLITICIAN_PRAENOMINA.size()
	var nn := POLITICIAN_NOMINA.size()
	var nc := POLITICIAN_COGNOMINA.size()
	var total := np * nn * nc
	var start := posmod(h, total)
	for step in mini(total, 1500):
		var idx := (start + step * 17) % total
		var ip := idx % np
		var ino := int(idx / np) % nn
		var ic := int(idx / (np * nn)) % nc
		var candidate := "%s %s %s" % [POLITICIAN_PRAENOMINA[ip], POLITICIAN_NOMINA[ino], POLITICIAN_COGNOMINA[ic]]
		var lo := candidate.to_lower()
		if not taken.has(lo):
			taken[lo] = true
			return candidate
	var fb := "%s %s %s" % [POLITICIAN_PRAENOMINA[h % np], POLITICIAN_NOMINA[h % nn], POLITICIAN_COGNOMINA[h % nc]]
	taken[fb.to_lower()] = true
	return fb


## Fast O(1) unique school name for a lanista in any of the 45 amphitheatre cities (mutates taken).
static func school_for_city_unique(owner: String, city: String, taken: Dictionary) -> String:
	var base := school_for_lanista(owner, city)
	var lo := base.to_lower()
	if not taken.has(lo):
		taken[lo] = true
		return base
	var gen := base.trim_prefix("Ludus ").split(" — ")[0]
	for prefix in ["Familia", "Schola", "Collegium", "Grex", "Ludus Novus", "Ludus Alter"]:
		var candidate := "%s %s — %s" % [prefix, gen, city]
		var clo := candidate.to_lower()
		if not taken.has(clo):
			taken[clo] = true
			return candidate
	var parts := owner.split(" ", false)
	var nomen := str(parts[1]) if parts.size() >= 2 else "Romanus"
	for prefix in ["Ludus", "Familia", "Schola", "Collegium"]:
		var candidate := "%s %s %s — %s" % [prefix, nomen, gen, city]
		var clo := candidate.to_lower()
		if not taken.has(clo):
			taken[clo] = true
			return candidate
	taken[lo] = true
	return base

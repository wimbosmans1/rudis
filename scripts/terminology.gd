class_name Terminology
extends RefCounted
## Job 45: English / Latin terminology toggle.
##
## The game logic keeps writing its original Latin labels. When the player has
## chosen plain English (the default, Settings.use_latin_terms == false), the
## visible Label / Button texts and the drawn scene captions are rewritten with
## plain-English equivalents right before they are shown. Latin mode leaves
## every string exactly as the game wrote it.
##
## Each translated control remembers its Latin source ("terms_src") and the text
## it last displayed ("terms_shown"). If the game writes a new text later, the
## current text differs from "terms_shown" and becomes the new source.

## Latin phrase -> plain English. Longer phrases are replaced first.
const PHRASES: Array = [
	# Sprint 10 (Jobs 50, 51, 64, 68): Per-Role Hubs, Armoury & Empire Map terms
	["VALETUDINARIUM", "INFIRMARY"],
	["Valetudinarium", "Infirmary"],
	["Cenaculum in Insula", "Rented Apartment Room"],
	["Domus Propria", "Private House"],
	["Cubiculum Ludi", "School Barracks Bunk"],
	["Contracted Ludus", "Contracted School"],
	["CONTRACTED LUDUS", "CONTRACTED SCHOOL"],
	["Insula Room", "Rented Apartment"],
	["Domus House", "Private House"],
	["Cella Clausa", "Locked Cell"],
	["Cella Cortis", "Courtyard Cell"],
	["Cella Primoris", "Senior Cell"],
	["SLAVE CELLA", "SLAVE CELL"],
	["Slave Cella", "Slave Cell"],
	# Sprint 8 (Jobs 54, 58, 59, 62, 65): English / Latin terms
	["Lanista assigns your style from your rolled physique & stats", "Trainer assigns your style from your rolled physique & stats"],
	["Favor Populi", "Crowd Favour"],
	["Varietas magistrorum", "Masterful attack variety"],
	["Ars varia", "Varied fighting technique"],
	["Ictus varii", "Mixed attacks"],
	["Ictus proprius finalis", "Signature special finisher"],
	["Scaeva rarus", "Rare Left-Handed (Scaeva)"],
	["[Scaeva]", "[Left-Handed (Scaeva)]"],
	["Velocitas", "Speed"],
	["Duritia", "Toughness"],
	["Audacia", "Bravery"],
	["Statura", "Height"],
	["Pondus", "Weight"],
	["Cursus & Sand Sprints", "Sand Sprints & Footwork"],
	["Indoles", "Potential"],
	["Celeritas", "Quick"],
	["Ingenium", "Combat IQ"],
	["Animus", "Grit"],
	["IUSSU LANISTAE", "LANISTA'S ORDERS"],
	["Iussu Lanistae", "Lanista's Orders"],
	["PULVINAR · EDITOR", "IMPERIAL BOX · SPONSOR"],
	["Pulvinar · Editor", "Imperial Box · Sponsor"],
	["EDICTUM MUNERIS", "ARENA FIGHT POSTER"],
	["Edictum Muneris", "Arena Fight Poster"],
	["CURIA & PULVINAR", "SENATE & IMPERIAL BOX"],
	["Curia & Pulvinar", "Senate & Imperial Box"],
	["LANISTA'S YARD & OFFICE", "TRAINER'S YARD & OFFICE"],
	["Lanista's Yard & Office", "Trainer's Yard & Office"],
	["Lanista's Yard", "Trainer's Yard"],
	["Lanista's Desk", "Accounting Desk"],
	["LANISTA'S DESK", "ACCOUNTING DESK"],
	["LUDUS COURTYARD", "GLADIATOR SCHOOL COURTYARD"],
	["Ludus Courtyard", "Gladiator School Courtyard"],
	["CAPUA LUDUS", "CAPUA GLADIATOR SCHOOL"],
	["CELLA BARRACKS", "GLADIATOR QUARTERS"],
	["Cella Barracks", "Gladiator Quarters"],
	["WALL EDICTUM", "ARENA FIGHT POSTER"],
	["Wall Edictum", "Arena Fight Poster"],
	["Edictum Poster", "Arena Fight Poster"],
	["PALUS POST", "WOODEN TRAINING POST"],
	["Palus Post", "Wooden Training Post"],
	["Palus Drills", "Training-Post Drills"],
	["PALUS", "TRAINING POST"],
	["Palus", "Training Post"],
	["palus", "training post"],
	["Munus Wax Tablet", "Games Schedule"],
	["MUNUS WAX TABLET", "GAMES SCHEDULE"],
	["CENA LIBERA", "PRE-FIGHT FEAST"],
	["Cena Libera", "Pre-Fight Feast"],
	["cena libera", "pre-fight feast"],
	["AUCTORAMENTUM", "FREE FIGHTER CONTRACT"],
	["Auctoramentum", "Free Fighter Contract"],
	["auctoramentum", "free fighter contract"],
	["STANTES MISSI", "BOTH SPARED, STANDING"],
	["Stantes Missi", "Both Spared, Standing"],
	["stantes missi", "both spared, standing"],
	["MISSUS PERIIT", "SPARED, DIED OF WOUNDS"],
	["MISSUM", "SPARED"],
	["Missum", "Spared"],
	["AD DIGITUM", "FINGER RAISED FOR MERCY"],
	["summa rudis", "chief referee"],
	["Summa Rudis", "Chief Referee"],
	["SUMMA RUDIS", "CHIEF REFEREE"],
	["Porta Sanavivaria", "Gate of Life"],
	["PORTA SANAVIVARIA", "GATE OF LIFE"],
	["Porta Libitinensis", "Gate of Death"],
	["PORTA LIBITINENSIS", "GATE OF DEATH"],
	["Sanavivaria", "Gate of Life"],
	["SANAVIVARIA", "GATE OF LIFE"],
	["Libitinensis", "Gate of Death"],
	["LIBITINENSIS", "GATE OF DEATH"],
	["PARMULARII", "SMALL-SHIELD FANS"],
	["Parmularii", "Small-Shield Fans"],
	["parmularii", "small-shield fans"],
	["SCUTARII", "LARGE-SHIELD FANS"],
	["Scutarii", "Large-Shield Fans"],
	["scutarii", "large-shield fans"],
	["PROBATIO ARMORUM", "WEAPON CHECK"],
	["Probatio Armorum", "Weapon Check"],
	["probatio armorum", "weapon check"],
	["PROLUSIO", "WARM-UP BOUT"],
	["Prolusio", "Warm-Up Bout"],
	["prolusio", "warm-up bout"],
	["POMPA", "OPENING PARADE"],
	["Pompa", "Opening Parade"],
	["pompa", "opening parade"],
	["MISSILIA", "GIFT THROW"],
	["Missilia", "Gift Throw"],
	["missilia", "gift throw"],
	["SPONSIO", "ARENA BETTING"],
	["Sponsio", "Arena Betting"],
	["sponsio", "arena betting"],
	["MISSIO", "MERCY"],
	["Missio", "Mercy"],
	["missio", "mercy"],
	["IUGULA", "FINISH HIM"],
	["Iugula", "Finish Him"],
	["iugula", "finish him"],
	["MITTE", "SPARE HIM"],
	["Mitte", "Spare Him"],
	["mitte", "spare him"],
	["MUNERA", "GAMES"],
	["Munera", "Games"],
	["munera", "games"],
	["MUNUS", "GAMES"],
	["Munus", "Games"],
	["munus", "games"],
	["PULVINAR", "IMPERIAL BOX"],
	["Pulvinar", "Imperial Box"],
	["pulvinar", "imperial box"],
	["CURIA", "SENATE HOUSE"],
	["Curia", "Senate House"],
	["curia", "senate house"],
	["EDICTUM", "FIGHT POSTER"],
	["Edictum", "Fight Poster"],
	["edictum", "fight poster"],
	["CELLA", "QUARTERS"],
	["Cella", "Quarters"],
	["cella", "quarters"],
	["LANISTA", "TRAINER"],
	["Lanista", "Trainer"],
	["lanista", "trainer"],
	["EDITOR", "SPONSOR"],
	["Editor", "Sponsor"],
	["editor", "sponsor"],
	["LUDUS", "GLADIATOR SCHOOL"],
	["Ludus", "Gladiator School"],
	["ludus", "gladiator school"],
	["GREGARII", "COMMON FIGHTERS"],
	["Gregarii", "Common Fighters"],
	["gregarii", "common fighters"],
	["PRIMUS PALUS", "TOP-RANKED FIGHTER"],
	["Primus Palus", "Top-Ranked Fighter"],
	["primus palus", "top-ranked fighter"],
	["PECULIUM", "SAVINGS"],
	["Peculium", "Savings"],
	["peculium", "savings"],
	["TIRO", "BEGINNER"],
	["Tiro", "Beginner"],
	["tiro", "beginner"],
	["VETERANUS", "VETERAN"],
	["Veteranus", "Veteran"],
	["veteranus", "veteran"],
	["DENARII", "COINS"],
	["Denarii", "Coins"],
	["denarii", "coins"],
	["Denarius", "Coin"],
	["denarius", "coin"],
	["SESTERTII", "COINS"],
	["Sestertii", "Coins"],
	["sestertii", "coins"],
	[" HS", " coins"],
	["mappae", "white cloths"],
	["Mappae", "White Cloths"],
	["Sacramentum Gladiatorium", "Gladiator's Oath"],
	["Sacramentum", "Gladiator's Oath"],
	["sacramentum", "gladiator's oath"],
	["Damnatus ad Ludum", "Condemned Criminal"],
	["Captivus Belli", "Prisoner of War"],
	["Venalicius", "Slave Market"],
	["Culina", "Kitchen & Diet"],
	["Cellae", "Barracks"],
	["cellae", "barracks"],
	["Armamentarium", "Armoury"],
	["Doctores", "Trainers"],
	["doctores", "trainers"],
	["Hordearii", "Barley-Eaters"],
	["hordearii", "barley-eaters"],
	["Halteres", "Weights"],
	["halteres", "weights"],
	["Cratis", "Wicker Shield"],
	["cratis", "wicker shield"],
]

static var _sorted: Array = []


static func settings() -> Node:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		return (loop as SceneTree).root.get_node_or_null("Settings")
	return null


static func use_latin() -> bool:
	var s := settings()
	if s == null:
		return false
	return bool(s.get("use_latin_terms"))


static func set_use_latin(on: bool) -> void:
	var s := settings()
	if s != null and s.has_method("set_use_latin_terms"):
		s.set_use_latin_terms(on)


static func toggle() -> void:
	set_use_latin(not use_latin())


## Label of the one-tap toggle pill: shows the current mode.
static func toggle_label() -> String:
	return "Terms: Latin" if use_latin() else "Terms: English"


static func _phrases() -> Array:
	if _sorted.is_empty():
		_sorted = PHRASES.duplicate()
		_sorted.sort_custom(func(a: Array, b: Array) -> bool: return str(a[0]).length() > str(b[0]).length())
	return _sorted


static func _is_word_char(c: String) -> bool:
	if c.is_empty():
		return false
	var code := c.unicode_at(0)
	return (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code > 127


## Whole-word replacement (letters on either side block the match).
static func _replace_word(text: String, from: String, to: String) -> String:
	var out := ""
	var pos := 0
	while true:
		var idx := text.find(from, pos)
		if idx < 0:
			out += text.substr(pos)
			break
		var before := text.substr(idx - 1, 1) if idx > 0 else ""
		var after_i := idx + from.length()
		var after := text.substr(after_i, 1) if after_i < text.length() else ""
		out += text.substr(pos, idx - pos)
		if _is_word_char(before) or _is_word_char(after):
			out += from
		else:
			out += to
		pos = after_i
	return out


## Plain-English version of a Latin UI string (independent of the current mode).
static func to_english(text: String) -> String:
	if text.is_empty():
		return text
	# Job 47: proper Roman names stay intact in English. Generic terms around
	# them (Ludus Courtyard, lanista, etc.) are still translated.
	var matches := _proper_regex().search_all(text)
	if matches.is_empty():
		return _translate_plain(text)
	var out := ""
	var pos := 0
	for m in matches:
		var start := m.get_start()
		var end := m.get_end()
		out += _translate_plain(text.substr(pos, start - pos))
		out += text.substr(start, end - start)
		pos = end
	out += _translate_plain(text.substr(pos))
	return out


static var _proper_re: RegEx = null

static func _proper_regex() -> RegEx:
	if _proper_re == null:
		var names: Array = []
		for n in preload("res://scripts/roman_names.gd").protected_names():
			names.append(str(n))
			if str(n).begins_with("Ludus "):
				names.append(str(n).to_upper())
		names.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
		var parts: PackedStringArray = []
		for n in names:
			parts.append(str(n))
		_proper_re = RegEx.new()
		var custom := "(?:Ludus|LUDUS) [A-Z][A-Za-z]*(?: [A-Z][A-Za-z]*)? — [A-Z][A-Za-z]*"
		_proper_re.compile("\\b(?:" + custom + "|" + "|".join(parts) + ")\\b")
	return _proper_re


static func _translate_plain(text: String) -> String:
	var out := text
	for pair in _phrases():
		var from := str(pair[0])
		if out.contains(from):
			out = _replace_word(out, from, str(pair[1]))
	return out


## What the player should read for a Latin UI string in the current mode.
static func display(text: String) -> String:
	return text if use_latin() else to_english(text)


## Job 56: controls with their own plain-English and Roman-terminology texts.
static func set_bilingual(c: Control, latin_text: String, english_text: String) -> void:
	c.set_meta("terms_custom", true)
	c.set_meta("terms_la_custom", latin_text)
	c.set_meta("terms_en_custom", english_text)
	_apply_text_control(c, use_latin())


static func _apply_text_control(c: Control, latin: bool) -> void:
	if c.has_meta("terms_custom"):
		var custom_la := str(c.get_meta("terms_la_custom", ""))
		var custom_shown := custom_la if latin else str(c.get_meta("terms_en_custom", custom_la))
		c.set("text", custom_shown)
		c.set_meta("terms_src", custom_la)
		c.set_meta("terms_shown", custom_shown)
		return
	var current: String = str(c.get("text"))
	var src := current
	if c.has_meta("terms_shown") and str(c.get_meta("terms_shown")) == current and c.has_meta("terms_src"):
		src = str(c.get_meta("terms_src"))
	var shown := src if latin else to_english(src)
	if shown != current:
		c.set("text", shown)
	c.set_meta("terms_src", src)
	c.set_meta("terms_shown", shown)


## Re-applies the current terminology mode to every Label / Button under root.
static func apply_tree(root: Node) -> void:
	if root == null:
		return
	var latin := use_latin()
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			# The About section's Latin vocabulary glossary always keeps its Latin terms.
			if ch is AboutScreen:
				continue
			stack.append(ch)
		if n is Label or n is Button:
			if n.has_meta("terms_toggle"):
				continue
			_apply_text_control(n as Control, latin)


## Latin source text currently remembered for a control (for tests).
static func source_of(c: Control) -> String:
	if c != null and c.has_meta("terms_src"):
		return str(c.get_meta("terms_src"))
	return str(c.get("text")) if c != null else ""


## Builds the one-tap English / Latin pill button.
static func make_toggle_button(min_size: Vector2 = Vector2(190, 48), font_size: int = 18) -> Button:
	var btn := Button.new()
	btn.name = "TermsToggle"
	btn.set_meta("terms_toggle", true)
	btn.custom_minimum_size = min_size
	btn.add_theme_font_size_override("font_size", font_size)
	btn.focus_mode = Control.FOCUS_ALL
	btn.tooltip_text = "Switch between plain English and Latin terms"
	UiArt.style_button(btn, true)
	btn.text = toggle_label()
	btn.pressed.connect(func() -> void: toggle())
	var s := settings()
	if s != null and s.has_signal("terms_changed"):
		s.terms_changed.connect(func(_on: bool) -> void:
			if is_instance_valid(btn):
				btn.text = toggle_label())
	return btn

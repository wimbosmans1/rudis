class_name FactionsRituals
extends RefCounted
## Sprint 3 (Job 31): crowd factions (parmularii vs. scutarii) and the Roman
## arena rituals around each bout.
##
## Grounded in Fik Meijer, "The Gladiators":
##  - "On one side were the parmularii, fans of the fighters who used a small
##    round shield (parma), the most important of which were the thraeces.
##    Against them were the scutarii, supporters of the fighters who used a
##    large elongated shield (scutum), such as the murmillones and the
##    secutores." (the hoplomachus carried a small round bronze shield, so he
##    is counted with the parmularii here; ASSUMED grouping from his shield).
##  - edicta muneris: wall posters used to advertise gladiator shows.
##  - cena libera: free meal the evening before a gladiator show, held for the
##    gladiators by the sponsor; some of the crowd attended.
##  - pompa: opening procession (lictors, trumpeters, the organiser, the
##    gladiators' shields and helmets).
##  - prolusio: warm-up act in which the gladiators used wooden weapons.
##  - probatio armorum: inspection of the weapons (the sharp irons, ferra acuta,
##    carried in and officially tested).
##  - porta Sanavivaria: gate through which the winners and survivors left.
##  - porta Libitinaria: gate through which bodies were carried out (Meijer's
##    spelling; also called Porta Libitinensis).

const SCUTARII := "scutarii"
const PARMULARII := "parmularii"
const UNALIGNED := "unaligned"

# --- ASSUMED gameplay numbers (not given by Fik Meijer) ---------------------
## Crowd split of the day: share of scutarii among the partisan spectators.
const CROWD_SHARE_MIN := 0.35
const CROWD_SHARE_MAX := 0.65
## Missio sentiment: largest edge / penalty from the crowd's faction lean.
const MISSIO_CROWD_EDGE := 0.06
## Missio sentiment: edge per point of career reputation with the leaning faction.
const MISSIO_REP_EDGE_PER_POINT := 0.001
const MISSIO_REP_EDGE_MAX := 0.03
## Retiarius facing a secutor: underdog sympathy share of the crowd.
const RETIARIUS_UNDERDOG_BASE := 0.50
## Faction reputation gained.
const REP_WIN := 2
const REP_WIN_RIVAL := 4
const REP_BRAVE_LOSS := 1
const FAME_WIN_RIVAL := 3
## Cena libera effects (bout-scoped).
const CENA_CALM_FAME := 1
const CENA_LIGHT_ENDURANCE := 0.05
const CENA_CROWD_REP := 3
const CENA_CROWD_FAME := 2
## Ritual beat lengths in seconds (total about 2.1 s).
const RITUAL_POMPA := 0.8
const RITUAL_PROLUSIO := 0.7
const RITUAL_PROBATIO := 0.6
## Seconds a crowd shout stays on screen.
const SHOUT_TIME := 1.4

const CENA_CHOICES := ["calm", "light", "crowd"]


static func faction_of(kind: int) -> String:
	match kind:
		Fighter.GladiatorClass.MURMILLO, Fighter.GladiatorClass.SECUTOR:
			return SCUTARII
		Fighter.GladiatorClass.THRAEX, Fighter.GladiatorClass.HOPLOMACHUS:
			return PARMULARII
		_:
			return UNALIGNED


static func faction_name(faction: String) -> String:
	match faction:
		SCUTARII:
			return "Scutarii"
		PARMULARII:
			return "Parmularii"
		_:
			return "Unaligned"


static func rival_faction(faction: String) -> String:
	if faction == SCUTARII:
		return PARMULARII
	if faction == PARMULARII:
		return SCUTARII
	return UNALIGNED


## Small shield against big shield.
static func is_rivalry(kind_a: int, kind_b: int) -> bool:
	var a := faction_of(kind_a)
	var b := faction_of(kind_b)
	return (a == SCUTARII and b == PARMULARII) or (a == PARMULARII and b == SCUTARII)


## Retiarius against the secutor (contraretiarius): scutarii boos, underdog cheers.
static func is_retiarius_underdog(kind_a: int, kind_b: int) -> bool:
	var r := Fighter.GladiatorClass.RETIARIUS
	var s := Fighter.GladiatorClass.SECUTOR
	return (kind_a == r and kind_b == s) or (kind_a == s and kind_b == r)


static func is_provocator_mirror(kind_a: int, kind_b: int) -> bool:
	return kind_a == Fighter.GladiatorClass.PROVOCATOR and kind_b == Fighter.GladiatorClass.PROVOCATOR


## Short HUD banner for the matchup.
static func matchup_banner(player_kind: int, opponent_kind: int) -> String:
	if is_rivalry(player_kind, opponent_kind):
		return "SCUTARII vs PARMULARII"
	if is_retiarius_underdog(player_kind, opponent_kind):
		return "RETIARIUS vs SECUTOR - UNDERDOG"
	if is_provocator_mirror(player_kind, opponent_kind):
		return "PROVOCATOR MIRROR - JUDGED ON FORM"
	var a := faction_of(player_kind)
	var b := faction_of(opponent_kind)
	if a == b and a != UNALIGNED:
		return "%s MIRROR" % faction_name(a).to_upper()
	if a == UNALIGNED and b == UNALIGNED:
		return "CROWD WILDCARDS"
	var aligned := a if a != UNALIGNED else b
	return "%s vs UNALIGNED" % faction_name(aligned).to_upper()


## Faction buzz line for the edictum poster.
static func faction_buzz(player_kind: int, opponent_kind: int) -> String:
	if is_rivalry(player_kind, opponent_kind):
		return "Faction buzz: parmularii vs. scutarii - small shield against big shield"
	if is_retiarius_underdog(player_kind, opponent_kind):
		return "Faction buzz: the retiarius draws scutarii boos and underdog cheers"
	if is_provocator_mirror(player_kind, opponent_kind):
		return "Faction buzz: provocatores, mirror-matched and judged on pure form"
	var a := faction_of(player_kind)
	var b := faction_of(opponent_kind)
	if a != UNALIGNED and a == b:
		return "Faction buzz: both fighters are favourites of the %s" % faction_name(a).to_lower()
	return "Faction buzz: the crowd weighs %s against %s" % [
		Fighter.class_name_of(player_kind).to_lower(), Fighter.class_name_of(opponent_kind).to_lower()]


## Deterministic crowd split of the day (ASSUMED range), stable for a venue,
## date and bout so reloading a save shows the same crowd.
static func crowd_scutarii_share(arena_id: String, year: int, quarter: int, bout: int) -> float:
	var h: int = absi(hash("%s|%d|%d|%d" % [arena_id, year, quarter, bout]))
	var t := float(h % 1000) / 999.0
	return lerpf(CROWD_SHARE_MIN, CROWD_SHARE_MAX, t)


static func crowd_lean_text(scutarii_share: float) -> String:
	var s := int(round(scutarii_share * 100.0))
	var lead := "evenly split"
	if scutarii_share >= 0.55:
		lead = "scutarii lead"
	elif scutarii_share <= 0.45:
		lead = "parmularii lead"
	return "Crowd: scutarii %d%% / parmularii %d%% (%s)" % [s, 100 - s, lead]


## Share of the crowd that leans toward the player (0..1).
## Provocator mirror: judged on form, so the crowd is neutral (0.5).
static func player_support(player_kind: int, opponent_kind: int, scutarii_share: float) -> float:
	var pf := faction_of(player_kind)
	if pf == SCUTARII:
		return scutarii_share
	if pf == PARMULARII:
		return 1.0 - scutarii_share
	if player_kind == Fighter.GladiatorClass.RETIARIUS:
		if opponent_kind == Fighter.GladiatorClass.SECUTOR:
			# Underdog cheers from the non-scutarii side.
			return clampf(RETIARIUS_UNDERDOG_BASE + (0.5 - scutarii_share) * 0.5, 0.0, 1.0)
		return 0.5
	return 0.5


## Missio sentiment modifier added to the missio chance (ASSUMED scale).
static func missio_sentiment(player_kind: int, opponent_kind: int, scutarii_share: float,
		scutarii_rep: int, parmularii_rep: int, cena_choice: String = "") -> float:
	var support := player_support(player_kind, opponent_kind, scutarii_share)
	var edge := (support - 0.5) * 2.0 * MISSIO_CROWD_EDGE
	var pf := faction_of(player_kind)
	var rep := 0
	if pf == SCUTARII:
		rep = scutarii_rep
	elif pf == PARMULARII:
		rep = parmularii_rep
	elif player_kind == Fighter.GladiatorClass.RETIARIUS:
		rep = 0
	edge += clampf(float(rep) * MISSIO_REP_EDGE_PER_POINT, -MISSIO_REP_EDGE_MAX, MISSIO_REP_EDGE_MAX)
	if cena_choice == "crowd":
		edge += 0.02  # ASSUMED: working the crowd at the cena libera wins a little sympathy.
	return edge


## Crowd reaction text for a combat event.
## event: "hit", "blocked", "ko", "signature". actor_is_player: the fighter who
## acted (attacker / blocker). Returns {"text", "tone"} tone = cheer / boo / neutral.
static func crowd_reaction(event: String, actor_is_player: bool, player_kind: int,
		opponent_kind: int, scutarii_share: float) -> Dictionary:
	var support := player_support(player_kind, opponent_kind, scutarii_share)
	var favoured := support > 0.53
	var opposed := support < 0.47
	var pf := faction_of(player_kind)
	var of := faction_of(opponent_kind)
	var player_side := faction_name(pf).to_upper() if pf != UNALIGNED else "UNDERDOG"
	var opp_side := faction_name(of).to_upper() if of != UNALIGNED else "CROWD"
	if event == "signature" and actor_is_player:
		return {"text": "%s ROAR FOR THE SIGNATURE MOVE!" % player_side if favoured or not opposed else "A fine move - even the rivals applaud", "tone": "cheer"}
	if actor_is_player:
		match event:
			"hit":
				if opposed:
					return {"text": "The rival fans jeer, the rest cheer the blow", "tone": "cheer"}
				return {"text": "%s CHEER! HOC HABET!" % player_side, "tone": "cheer"}
			"blocked":
				return {"text": "%s applaud the parry" % player_side.capitalize(), "tone": "cheer"}
			"ko":
				return {"text": "%s ROAR - VICTORY!" % player_side, "tone": "cheer"}
	else:
		match event:
			"hit":
				if favoured:
					return {"text": "%s groan as their man is hit" % player_side.capitalize(), "tone": "boo"}
				return {"text": "%s CHEER the hit!" % opp_side, "tone": "cheer"}
			"blocked":
				return {"text": "The crowd roars at the block", "tone": "neutral"}
			"ko":
				if favoured:
					return {"text": "%s cry out - their man is down" % player_side.capitalize(), "tone": "boo"}
				return {"text": "%s ROAR - he is down!" % opp_side, "tone": "cheer"}
	return {"text": "", "tone": "neutral"}


## Reputation / fame change after a bout.
## outcome: "win", "missio", "iugula", "draw".
static func bout_reputation_change(player_kind: int, opponent_kind: int, outcome: String,
		bravery: float, cena_choice: String = "") -> Dictionary:
	var pf := faction_of(player_kind)
	var rep := 0
	var fame := 0
	var rival := is_rivalry(player_kind, opponent_kind)
	if outcome == "win":
		rep = REP_WIN_RIVAL if rival else REP_WIN
		if rival:
			fame = FAME_WIN_RIVAL
	elif outcome == "missio" or outcome == "draw":
		if bravery >= 0.5:  # ASSUMED: a brave showing keeps the fans loyal.
			rep = REP_BRAVE_LOSS
	if cena_choice == "crowd":
		rep += CENA_CROWD_REP
		fame += CENA_CROWD_FAME
	elif cena_choice == "calm":
		fame += CENA_CALM_FAME
	return {"faction": pf, "rep": rep, "fame": fame, "rival": rival}


static func cena_label(choice: String) -> String:
	match choice:
		"calm":
			return "Dine calmly"
		"light":
			return "Eat light"
		"crowd":
			return "Work the crowd"
		_:
			return "No cena libera chosen"


static func cena_effect_text(choice: String) -> String:
	match choice:
		"calm":
			return "Balanced: +%d Fame after the bout" % CENA_CALM_FAME
		"light":
			return "+%d%% endurance for this bout" % int(round(CENA_LIGHT_ENDURANCE * 100.0))
		"crowd":
			return "+%d faction reputation and +%d Fame after the bout" % [CENA_CROWD_REP, CENA_CROWD_FAME]
		_:
			return "Skip: no effect"


## Edictum muneris poster text.
static func edictum_text(venue: String, date_label: String, player_name: String, player_kind: int,
		opponent_rank: String, opponent_kind: int, scutarii_share: float,
		editor_name: String = "the sponsor of the munus", opponent_name: String = "",
		houses: String = "") -> String:
	var pairing := "%s (%s) vs. %s %s" % [player_name, Fighter.class_name_of(player_kind), opponent_rank, Fighter.class_name_of(opponent_kind)]
	if not opponent_name.is_empty():
		var left := player_name
		var suffix := " (%s)" % Fighter.class_name_of(player_kind)
		if not left.ends_with(suffix):
			left += suffix
		pairing = "%s vs. %s (%s %s)" % [left, opponent_name, opponent_rank, Fighter.class_name_of(opponent_kind)]
	return "EDICTUM MUNERIS\n" \
		+ "Munus at %s - %s\n" % [venue, date_label] \
		+ "Editor: %s\n" % editor_name \
		+ "Main pairing: %s\n" % pairing \
		+ (("Ludi: %s\n" % houses) if not houses.is_empty() else "") \
		+ faction_buzz(player_kind, opponent_kind) + "\n" \
		+ crowd_lean_text(scutarii_share)


## Ritual beats before "FIGHT!".
static func ritual_steps(editor: String, venue: String, player_name: String, player_kind: int,
		opponent_rank: String, opponent_kind: int, opponent_name: String = "",
		opponent_style: String = "") -> Array[Dictionary]:
	var opposing := "%s %s" % [opponent_rank, Fighter.class_name_of(opponent_kind)]
	if not opponent_name.is_empty():
		opposing = "%s (%s)" % [opponent_name, opposing.strip_edges()]
	var pompa_text := "Lictors, trumpeters and %s lead the procession into the arena.\n%s vs. %s at %s" % [
		editor, player_name, opposing, venue]
	if not opponent_style.is_empty():
		pompa_text += "\nOpponent style: %s" % opponent_style
	return [
		{"id": "pompa", "title": "POMPA", "duration": RITUAL_POMPA,
			"text": pompa_text},
		{"id": "prolusio", "title": "PROLUSIO", "duration": RITUAL_PROLUSIO,
			"text": "Wooden-weapon warm-up: the pairs spar to loosen up and stir the crowd."},
		{"id": "probatio", "title": "PROBATIO ARMORUM", "duration": RITUAL_PROBATIO,
			"text": "The sharp irons (ferra acuta) are carried in; the editor inspects the blades."},
	]


static func ritual_total_time() -> float:
	return RITUAL_POMPA + RITUAL_PROLUSIO + RITUAL_PROBATIO


## Exit gate of the player's fighter.
## outcome: win / freed / free_champion / lanista_milestone / mitte / missio /
## missus_periit / stantes_missi / draw / iugula / dead / fighter_dead.
static func exit_gate(outcome: String) -> Dictionary:
	match outcome:
		"iugula", "dead", "fighter_dead":
			return {"id": "libitinensis", "name": "Porta Libitinensis", "english": "Gate of Libitina",
				"line": "Carried out through the Porta Libitinensis (Gate of Libitina)"}
		"win", "freed", "free_champion", "lanista_milestone":
			return {"id": "sanavivaria", "name": "Porta Sanavivaria", "english": "Gate of Life",
				"line": "Leaves through the Porta Sanavivaria (Gate of Life) to the cheers of the crowd"}
		"mitte", "missio":
			return {"id": "sanavivaria", "name": "Porta Sanavivaria", "english": "Gate of Life",
				"line": "Spared (Mitte), leaves through the Porta Sanavivaria (Gate of Life)"}
		"missus_periit":
			return {"id": "sanavivaria", "name": "Porta Sanavivaria", "english": "Gate of Life",
				"line": "Spared (Mitte), left through the Porta Sanavivaria (Gate of Life), but later died of his wounds"}
		"stantes_missi", "draw":
			return {"id": "sanavivaria", "name": "Porta Sanavivaria", "english": "Gate of Life",
				"line": "Both leave standing through the Porta Sanavivaria (Gate of Life)"}
		_:
			return {}


## Gate line shown in the verdict scene (about the fallen fighter).
static func verdict_gate_line(verdict: String, family_friendly: bool) -> String:
	match verdict:
		"iugula":
			if family_friendly:
				return "The condemned fighter is carried out through the Porta Libitinensis (Gate of Libitina)"
			return "The fallen fighter is carried out through the Porta Libitinensis (Gate of Libitina)"
		"mitte":
			return "Spared: the victor and the spared fighter leave through the Porta Sanavivaria (Gate of Life)"
		"stantes_missi", "draw":
			return "Both leave through the Porta Sanavivaria (Gate of Life)"
		_:
			return ""


## Job 52: verdict on a defeated AI opponent in Career mode.
## Historically the crowd and editor judged the fallen man on how bravely he
## fought, with a modest lean from the partisan crowd. ASSUMED curve, matching
## the Free Play bravery curve (0.30 + 0.45 * bravery) plus faction sentiment.
const OPPONENT_SPARE_BASE := 0.30
const OPPONENT_SPARE_BRAVERY := 0.45
const OPPONENT_SPARE_MIN := 0.15
const OPPONENT_SPARE_MAX := 0.85


## Crowd sentiment toward the defeated opponent (the mirror of the player's
## faction sentiment, without the player's reputation or cena bonuses).
static func opponent_missio_sentiment(player_kind: int, opponent_kind: int, scutarii_share: float) -> float:
	return missio_sentiment(opponent_kind, player_kind, scutarii_share, 0, 0, "")


static func opponent_spare_chance(bravery: float, sentiment_mod: float = 0.0) -> float:
	return clampf(OPPONENT_SPARE_BASE + OPPONENT_SPARE_BRAVERY * clampf(bravery, 0.0, 1.0) + sentiment_mod,
		OPPONENT_SPARE_MIN, OPPONENT_SPARE_MAX)


## "mitte" (spared) or "iugula" (condemned). roll < 0 draws a random roll;
## a supplied roll in [0, 1) makes the outcome deterministic for tests.
static func roll_opponent_verdict(bravery: float, sentiment_mod: float = 0.0, roll: float = -1.0) -> String:
	var r := roll if roll >= 0.0 else randf()
	return "mitte" if r < opponent_spare_chance(bravery, sentiment_mod) else "iugula"


## Exit gate of the fallen fighter for a verdict: spared -> Porta Sanavivaria
## (Gate of Life), condemned -> Porta Libitinensis (Gate of Death).
static func fallen_exit_gate(verdict: String) -> Dictionary:
	if verdict == "iugula":
		return exit_gate("iugula")
	if verdict == "mitte":
		return exit_gate("mitte")
	return exit_gate(verdict)

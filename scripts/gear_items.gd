class_name GearItems
extends RefCounted
## Sprint 2B (Job 37): individual equipment items per slot.
##
## Five slots: helmet, armour (galerus / cardiophylax / padded wrap),
## shield (or the net for the Retiarius), weapon, limbs (greaves + manica).
## Each slot offers the four gear tiers (Worn, Standard, Fine Forged,
## Masterwork). Where it fits, Standard and Fine Forged also come in a Light
## and a Heavy build (weight trade-off).
##
## Every item is described relative to the class's Standard piece, so a
## fighter wearing Standard in every slot fights exactly as before Job 37.
## All prices and stat factors below are ASSUMED game tuning.

const SLOTS: Array[String] = ["helmet", "armour", "shield", "weapon", "limbs"]

const TIER_WORN := 0
const TIER_STANDARD := 1
const TIER_FINE := 2
const TIER_MASTERWORK := 3

const TIER_NAMES := {0: "Worn", 1: "Standard", 2: "Fine Forged", 3: "Masterwork"}

## ASSUMED: denarii to buy one piece of each tier (the old full-set upgrade
## cost 20 / 45 / 85, so five pieces cost a bit more than one set upgrade).
const TIER_PRICES := {0: 0, 1: 8, 2: 18, 3: 34}
## ASSUMED: Light / Heavy builds cost 25% more than the plain piece of their tier.
const BUILD_PRICE_MULT := 1.25

## Quality factors per tier (same numbers as the old set tiers, GEAR_TIER_STATS).
const TIER_QUALITY := {
	0: {"weapon": 0.95, "taken": 1.05, "block": 0.95},
	1: {"weapon": 1.00, "taken": 1.00, "block": 1.00},
	2: {"weapon": 1.06, "taken": 0.95, "block": 1.04},
	3: {"weapon": 1.10, "taken": 0.92, "block": 1.07},
}

## Weight builds. All ASSUMED.
## mass: piece mass multiplier. protect: damage taken through this piece
## (lower = better). block: shield block absorption multiplier.
## damage: weapon damage multiplier. net: Retiarius net hold multiplier.
const BUILDS := {
	"normal": {"mass": 1.00, "protect": 1.00, "block": 1.00, "damage": 1.00, "net": 1.00},
	"light": {"mass": 0.70, "protect": 1.05, "block": 0.95, "damage": 0.95, "net": 0.85},
	"heavy": {"mass": 1.35, "protect": 0.95, "block": 1.05, "damage": 1.06, "net": 1.15},
}

## Slots that offer Light / Heavy builds (the helmet keeps one build per tier).
const BUILD_SLOTS: Array[String] = ["armour", "shield", "weapon", "limbs"]

## ASSUMED: share of the old set's "damage taken" tier effect carried by each
## protective slot, so Worn / Fine / Masterwork in all three slots equals the
## old full-set multiplier (0.45 + 0.30 + 0.25 = 1).
const TAKEN_SHARE := {"helmet": 0.45, "armour": 0.30, "limbs": 0.25}

## ASSUMED: movement speed change per kg of total carried mass away from the
## class's Standard loadout (heavier = slower), clamped to +/-15%.
const SPEED_PER_KG := 0.012
const SPEED_MIN := 0.85
const SPEED_MAX := 1.15

## ASSUMED: acceleration (step build-up) change per kg away from Standard.
const ACCEL_PER_KG := 0.015
const ACCEL_MIN := 0.80
const ACCEL_MAX := 1.20

## ASSUMED: stamina recovery change per kg away from Standard.
const REGEN_PER_KG := 0.010
const REGEN_MIN := 0.85
const REGEN_MAX := 1.15

## GladiatorClass order: MURMILLO, RETIARIUS, SECUTOR, THRAEX, HOPLOMACHUS, PROVOCATOR.
const HELMET_NAMES := ["Galea", "", "Closed Helmet", "Gryphon Helmet", "Brimmed Helmet", "Visored Helmet"]
const ARMOUR_NAMES := ["Padded Wrap", "Galerus", "Padded Wrap", "Padded Wrap", "Padded Wrap", "Cardiophylax"]
const SHIELD_NAMES := ["Scutum", "Net (Rete)", "Scutum", "Parmula", "Round Shield", "Scutum"]
const WEAPON_NAMES := ["Gladius", "Trident", "Gladius", "Sica", "Hasta", "Gladius"]
const LIMB_NAMES := ["Greave & Manica", "Manica", "Greave & Manica", "Greaves & Manica", "Greaves & Manica", "Greave & Manica"]


static func has_helmet(kind: int) -> bool:
	# Retiarius fights bare-headed.
	return kind != 1


static func slot_available(kind: int, slot: String) -> bool:
	if slot == "helmet":
		return has_helmet(kind)
	return slot in SLOTS


static func piece_name(kind: int, slot: String) -> String:
	var k := clampi(kind, 0, 5)
	match slot:
		"helmet":
			return HELMET_NAMES[k] if has_helmet(k) else "No Helmet (bare head)"
		"armour":
			return ARMOUR_NAMES[k]
		"shield":
			return SHIELD_NAMES[k]
		"weapon":
			return WEAPON_NAMES[k]
		"limbs":
			return LIMB_NAMES[k]
	return slot.capitalize()


static func slot_label(slot: String) -> String:
	match slot:
		"helmet":
			return "Helmet"
		"armour":
			return "Armour"
		"shield":
			return "Shield / Net"
		"weapon":
			return "Weapon"
		"limbs":
			return "Limbs"
	return slot.capitalize()


static func make_id(slot: String, tier: int, build: String = "normal") -> String:
	var t := clampi(tier, 0, 3)
	if build == "normal" or build == "":
		return "%s:%d" % [slot, t]
	return "%s:%d:%s" % [slot, t, build]


## Parses an item id. Returns {} when invalid.
static func parse_id(id: String) -> Dictionary:
	var bits := id.split(":")
	if bits.size() < 2 or bits.size() > 3:
		return {}
	var slot := str(bits[0])
	if not slot in SLOTS:
		return {}
	if not str(bits[1]).is_valid_int():
		return {}
	var tier := int(bits[1])
	if tier < 0 or tier > 3:
		return {}
	var build := "normal"
	if bits.size() == 3:
		build = str(bits[2])
		if build != "light" and build != "heavy":
			return {}
		if not slot in BUILD_SLOTS or (tier != TIER_STANDARD and tier != TIER_FINE):
			return {}
	return {"slot": slot, "tier": tier, "build": build}


static func is_valid_for(kind: int, slot: String, id: String) -> bool:
	var p := parse_id(id)
	if p.is_empty():
		return false
	return str(p["slot"]) == slot and slot_available(kind, slot)


## All item ids offered for a slot of this class, in shop order.
static func catalog(kind: int, slot: String) -> Array[String]:
	var out: Array[String] = []
	if not slot_available(kind, slot):
		return out
	for tier in 4:
		out.append(make_id(slot, tier))
		if slot in BUILD_SLOTS and (tier == TIER_STANDARD or tier == TIER_FINE):
			out.append(make_id(slot, tier, "light"))
			out.append(make_id(slot, tier, "heavy"))
	return out


static func price(id: String) -> int:
	var p := parse_id(id)
	if p.is_empty():
		return -1
	var base := int(TIER_PRICES[int(p["tier"])])
	if str(p["build"]) != "normal":
		base = int(ceil(float(base) * BUILD_PRICE_MULT))
	return base


static func item_name(kind: int, id: String) -> String:
	var p := parse_id(id)
	if p.is_empty():
		return "?"
	var tier_name := str(TIER_NAMES[int(p["tier"])])
	var build := str(p["build"])
	var prefix := tier_name
	if build == "light":
		prefix = "Light " + tier_name
	elif build == "heavy":
		prefix = "Heavy " + tier_name
	return "%s %s" % [prefix, piece_name(kind, str(p["slot"]))]


static func tier_of(id: String) -> int:
	var p := parse_id(id)
	return int(p["tier"]) if not p.is_empty() else TIER_STANDARD


static func build_of(id: String) -> String:
	var p := parse_id(id)
	return str(p["build"]) if not p.is_empty() else "normal"


## Baseline mass (kg) of the class's Standard piece in a slot, from the
## fighter's own Layer 2 equipment tables.
static func base_mass(kind: int, slot: String) -> float:
	var lo: Dictionary = Fighter.LOADOUTS[kind]
	match slot:
		"helmet":
			return float(Fighter.HELMETS[lo["helmet"]]["mass_kg"])
		"armour":
			return float(Fighter.ARMOUR[lo["torso"]]["mass_kg"])
		"shield":
			if kind == 1:
				return float(Fighter.SPECIAL_GEAR[lo["special"]]["mass_kg"])
			return float(Fighter.SHIELDS[lo["shield"]]["mass_kg"])
		"weapon":
			return float(Fighter.WEAPONS[lo["primary_weapon"]]["mass_kg"])
		"limbs":
			return float(Fighter.ARMOUR[lo["legs"]]["mass_kg"]) + float(Fighter.ARMOUR[lo["arm"]]["mass_kg"])
	return 0.0


## ASSUMED: a bare-chested class still wears a padded wrap of about 1 kg in the
## armour slot, used only so its Light / Heavy builds change the carried weight
## (the Standard wrap itself adds nothing, keeping the old baseline).
const WRAP_NOMINAL_KG := 1.0


static func item_mass(kind: int, id: String) -> float:
	var p := parse_id(id)
	if p.is_empty():
		return 0.0
	var b: Dictionary = BUILDS[str(p["build"])]
	var slot := str(p["slot"])
	var base := base_mass(kind, slot)
	if slot == "armour" and base <= 0.0:
		return WRAP_NOMINAL_KG * (float(b["mass"]) - 1.0)
	return base * float(b["mass"])


## Starting kit for a career tier: every available slot gets that tier's plain piece.
static func default_equipped(kind: int, tier: int) -> Dictionary:
	var d := {}
	for slot in SLOTS:
		if slot_available(kind, slot):
			d[slot] = make_id(slot, tier)
	return d


static func default_owned(kind: int, tier: int) -> Array:
	var out: Array = []
	for slot in SLOTS:
		if slot_available(kind, slot):
			out.append(make_id(slot, tier))
	return out

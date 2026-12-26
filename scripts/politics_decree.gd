class_name PoliticsDecree
extends RefCounted
## Sprint 5 (Job 33): the AD 177 gladiator price decree of Marcus Aurelius
## (Senatus Consultum de pretiis gladiatorum minuendis, preserved on the bronze
## plate from Italica) and the political roles Editor, Senator and Emperor.
##
## Historical source: Fik Meijer, "The Gladiators: History's Most Deadly Sport",
## chapter "What did it all cost?":
## - "The text mentions five classes of gladiator and four kinds of show,
##   ranging from simple performances to lavish spectacles."
## - "Half his gladiators had to be drawn from the lowest category, the
##   so-called gregarii, who were to cost between 1,000 and 2,000 sestertii.
##   Prices for the top three classes vary between 3,000 and 15,000 sestertii."
## - Meijer's price table (price per gladiator in sestertii by class and cost of
##   show) is reproduced in PRICE_TABLE below.
## - Magerius mosaic: "give them 500 denarii [2,000 sestertii]", so
##   1 denarius = 4 sestertii (used only for the historical denarii display).
## Every gameplay denarii price and balance number is marked ASSUMED.

const DECREE_YEAR := 177  ## AD 177, Marcus Aurelius (Fik Meijer).

## Five price tiers, cheapest first. Tier 0 is the gregarii.
enum Tier { GREGARII, LOWER, THIRD, SECOND, FIRST }

const TIER_COUNT := 5

## Historical sestertii per tier (Fik Meijer). "lower" groups the table's
## "fifth" and "fourth" classes, which Meijer names only by number.
const TIERS := [
	{
		"id": Tier.GREGARII,
		"key": "gregarii",
		"name": "Gregarii",
		"latin": "gregarii",
		"classes": "gregarii (lowest category)",
		"hs_min": 1000,
		"hs_max": 2000,
		"price_denarii": 10,  ## ASSUMED gameplay rental price.
	},
	{
		"id": Tier.LOWER,
		"key": "lower",
		"name": "Fifth & Fourth Class",
		"latin": "palus lower ranks",
		"classes": "fifth and fourth class",
		"hs_min": 5000,
		"hs_max": 7000,
		"price_denarii": 20,  ## ASSUMED gameplay rental price.
	},
	{
		"id": Tier.THIRD,
		"key": "third",
		"name": "Third Class",
		"latin": "tertius palus",
		"classes": "third class",
		"hs_min": 3000,
		"hs_max": 9000,
		"price_denarii": 30,  ## ASSUMED gameplay rental price.
	},
	{
		"id": Tier.SECOND,
		"key": "second",
		"name": "Second Class",
		"latin": "secundus palus",
		"classes": "second class",
		"hs_min": 4000,
		"hs_max": 12000,
		"price_denarii": 40,  ## ASSUMED gameplay rental price.
	},
	{
		"id": Tier.FIRST,
		"key": "first",
		"name": "Primus Palus (First Class)",
		"latin": "primus palus",
		"classes": "first class",
		"hs_min": 5000,
		"hs_max": 15000,
		"price_denarii": 55,  ## ASSUMED gameplay rental price.
	},
]

## Meijer's table: [price per gladiator HS, class, show cost HS min, show cost HS max].
const PRICE_TABLE := [
	[3000, "third", 30000, 40000],
	[4000, "second", 30000, 40000],
	[5000, "first", 30000, 40000],
	[5000, "third", 40000, 100000],
	[6000, "second", 40000, 100000],
	[8000, "first", 40000, 100000],
	[5000, "fifth", 100000, 150000],
	[6000, "fourth", 100000, 150000],
	[8000, "third", 100000, 150000],
	[10000, "second", 100000, 150000],
	[12000, "first", 100000, 150000],
	[6000, "fifth", 150000, 200000],
	[7000, "fourth", 150000, 200000],
	[9000, "third", 150000, 200000],
	[12000, "second", 150000, 200000],
	[15000, "first", 150000, 200000],
]

## Munus budget categories. Meijer: "four kinds of show". The four table bands
## are sourced; the modest band below 30,000 HS is ASSUMED so the game shows
## five categories (the decree text itself is partly missing on the bronze).
const MUNUS_BUDGETS := [
	{"id": 0, "name": "Modest munus", "hs_min": 0, "hs_max": 30000, "assumed": true},
	{"id": 1, "name": "Simple munus", "hs_min": 30000, "hs_max": 40000, "assumed": false},
	{"id": 2, "name": "Ordinary munus", "hs_min": 40000, "hs_max": 100000, "assumed": false},
	{"id": 3, "name": "Grand munus", "hs_min": 100000, "hs_max": 150000, "assumed": false},
	{"id": 4, "name": "Lavish munus", "hs_min": 150000, "hs_max": 200000, "assumed": false},
]

const SESTERTII_PER_DENARIUS := 4  ## Sourced: Meijer, Magerius mosaic (500 denarii = 2,000 sestertii).

## Half-gregarii rule: at least half of the fighters on a card.
const GREGARII_MIN_SHARE := 0.5  ## Sourced: Meijer, "Half his gladiators had to be drawn from the lowest category".

## Default political munus card: 3 pairs (6 fighters), 3 gregarii. ASSUMED size.
const DEFAULT_CARD := [Tier.GREGARII, Tier.THIRD, Tier.GREGARII, Tier.SECOND, Tier.GREGARII, Tier.FIRST]


static func tier_data(tier: int) -> Dictionary:
	return TIERS[clampi(tier, 0, TIER_COUNT - 1)]


static func tier_name(tier: int) -> String:
	return str(tier_data(tier)["name"])


static func tier_price_denarii(tier: int) -> int:
	return int(tier_data(tier)["price_denarii"])


static func tier_sestertii_text(tier: int) -> String:
	var d := tier_data(tier)
	return "%s-%s sestertii" % [_thousands(int(d["hs_min"])), _thousands(int(d["hs_max"]))]


static func tier_tooltip(tier: int) -> String:
	var d := tier_data(tier)
	return "%s (%s): %s historically = %d-%d denarii; gameplay rental %d denarii (ASSUMED)" % [
		str(d["name"]), str(d["classes"]), tier_sestertii_text(tier),
		int(d["hs_min"]) / SESTERTII_PER_DENARIUS, int(d["hs_max"]) / SESTERTII_PER_DENARIUS,
		int(d["price_denarii"])]


static func _thousands(n: int) -> String:
	var s := str(n)
	if s.length() > 3:
		return s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3)
	return s


static func budget_text(budget: Dictionary) -> String:
	var tag := " (ASSUMED)" if bool(budget.get("assumed", false)) else ""
	if int(budget["hs_min"]) <= 0:
		return "%s: under %s HS%s" % [str(budget["name"]), _thousands(int(budget["hs_max"])), tag]
	return "%s: %s-%s HS" % [str(budget["name"]), _thousands(int(budget["hs_min"])), _thousands(int(budget["hs_max"]))]


## True from AD 177 onward (year > 0 = AD).
static func decree_in_force(year: int) -> bool:
	return year >= DECREE_YEAR


static func decree_status_label(year: int) -> String:
	if decree_in_force(year):
		return "AD 177 decree in force: at least half of every munus card must be gregarii."
	return "Before AD 177: the price decree is not yet law. Political munus cards in Rudis still follow its half-gregarii rule (ASSUMED)."


## Validates a munus card (array of tier ids).
## Returns {ok, gregarii_count, total, cost_denarii, reason}.
static func validate_munus_card(tiers: Array) -> Dictionary:
	var total := tiers.size()
	var greg := 0
	var cost := 0
	var bad := false
	for t in tiers:
		var ti := int(t)
		if ti < 0 or ti >= TIER_COUNT:
			bad = true
			continue
		if ti == Tier.GREGARII:
			greg += 1
		cost += tier_price_denarii(ti)
	var ok := total > 0 and not bad and float(greg) >= GREGARII_MIN_SHARE * float(total)
	var reason := ""
	if total <= 0:
		reason = "The munus card is empty: add fighters before hosting."
	elif bad:
		ok = false
		reason = "The munus card lists an unknown gladiator tier."
	elif not ok:
		reason = "AD 177 decree: at least half the fighters must be gregarii (%d of %d are gregarii; need %d)." % [
			greg, total, int(ceil(float(total) * GREGARII_MIN_SHARE))]
	else:
		reason = "Card accepted: %d of %d fighters are gregarii (half-gregarii rule met)." % [greg, total]
	return {
		"ok": ok,
		"gregarii_count": greg,
		"total": total,
		"cost_denarii": cost,
		"reason": reason,
	}


## Budget category index for a historical show cost in sestertii.
static func budget_for_show_cost(hs: int) -> int:
	for b in MUNUS_BUDGETS:
		if hs <= int(b["hs_max"]):
			return int(b["id"])
	return MUNUS_BUDGETS.size() - 1

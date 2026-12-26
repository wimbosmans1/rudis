class_name EconomyModel
extends RefCounted
## Sprint 6 (Job 35): Unified Roman gladiator economic model across all 6 career
## roles (Slave, Free Gladiator, Lanista, Editor, Senator, Emperor).
##
## Historical sources:
## - Fik Meijer, "The Gladiators: History's Most Deadly Sport" (Ch. 1, 2, 4, 7):
##   * 1 denarius = 4 sestertii (Magerius mosaic: 500 denarii = 2,000 HS).
##   * AD 177 Italica bronze plate price decree (5 tiers, half-gregarii rule).
##   * Slave bonus share 20%, free auctoratus bonus share 25% (rest to lanista).
##   * School costs (barracks, canteen, guarded armoury, medici like Galen) borne
##     by the lanista; state/municipal ludi & munera backed by public treasuries.
## - Gaius, Institutes 3.146 (external to Meijer): 20 denarii returned alive vs.
##   1,000 denarii killed/maimed (scaled down as ASSUMED 2x rental in Rudis).
## - Roman arena betting (sponsiones): external to Meijer; odds & caps ASSUMED.
##
## Every gameplay denarii price, upkeep figure, subsidy, and odds parameter is
## marked ASSUMED.

const SESTERTII_PER_DENARIUS := 4  ## Sourced: Meijer Ch. 4 (Magerius mosaic).
const GAIUS_ALIVE_DENARII := 20    ## Sourced (external): Gaius, Institutes 3.146.
const GAIUS_DEAD_DENARII := 1000   ## Sourced (external): Gaius, Institutes 3.146.

## ASSUMED: gameplay death compensation multiple of tier rental fee.
## Tier 0 (Gregarii, 10d) -> 20d; Tier 4 (Primus Palus, 55d) -> 110d.
const DEATH_COMPENSATION_MULT := 2  ## ASSUMED

## ASSUMED: quarterly upkeep costs when resting/advancing a quarter.
const FREE_FOOD_UPKEEP := 2         ## ASSUMED: free gladiator personal food.
const FREE_LODGINGS_UPKEEP := 2     ## ASSUMED: free gladiator quarters & care.
const LANISTA_FOOD_PER_FIGHTER := 2     ## ASSUMED: hordearii barley & beans diet.
const LANISTA_MEDICI_PER_FIGHTER := 1   ## ASSUMED: school physician (medicus).
const LANISTA_GUARDS_PER_FIGHTER := 1   ## ASSUMED: barracks & armoury watchmen.

## ASSUMED: state & municipal subsidies credited upon completing a hosted munus.
const SUBSIDY_EDITOR := 25   ## ASSUMED: municipal decuriones grant.
const SUBSIDY_SENATOR := 55  ## ASSUMED: senatorial aerarium subsidy.
const SUBSIDY_EMPEROR := 110 ## ASSUMED: imperial fiscus grant.

## ASSUMED: arena betting (sponsiones) limits and house edge.
const WAGER_MIN := 5             ## ASSUMED
const WAGER_MAX := 50            ## ASSUMED
const WAGER_HOUSE_MARGIN := 0.08 ## ASSUMED: 8% arena bookmaker margin.
const WAGER_MIN_MULT := 1.25     ## ASSUMED
const WAGER_MAX_MULT := 3.50     ## ASSUMED

const LEDGER_MAX_ENTRIES := 10   ## ASSUMED: rolling ledger history size.


## Returns the 6-row cost-bearer matrix for the given CareerState.Role.
static func cost_bearer_matrix(role: int) -> Array[Dictionary]:
	match role:
		CareerState.Role.SLAVE:
			return [
				{"item": "Armour & Weapons", "bearer": "Lanista", "detail": "Issued from school armoury; upgrades from own peculium (ASSUMED).", "assumed": false},
				{"item": "Food (Hordearii)", "bearer": "Lanista", "detail": "Barley & beans canteen diet covered by the school (0d upkeep).", "assumed": false},
				{"item": "Doctors (Medici)", "bearer": "Lanista", "detail": "Base school care free; extra infirmary treatment 8d (ASSUMED).", "assumed": true},
				{"item": "Guards & Barracks", "bearer": "Lanista", "detail": "3x4m barracks cells & armoury watchmen paid by lanista.", "assumed": false},
				{"item": "Rental Fees", "bearer": "Editor -> Lanista", "detail": "Editor pays lanista; slave keeps 20% prize bonus (Meijer).", "assumed": false},
				{"item": "Death Compensation", "bearer": "Editor -> Lanista", "detail": "Indemnity goes to the lanista if a rented slave falls (Gaius).", "assumed": false},
			]
		CareerState.Role.FREE_GLADIATOR:
			return [
				{"item": "Armour & Weapons", "bearer": "Self / Contract", "detail": "Contract class gear supplied; repairs & upgrades paid by self (ASSUMED).", "assumed": true},
				{"item": "Food (Hordearii)", "bearer": "Self (%dd/rest Q)" % FREE_FOOD_UPKEEP, "detail": "Pays own modest rations when resting a quarter (ASSUMED).", "assumed": true},
				{"item": "Doctors (Medici)", "bearer": "Self (8d)", "detail": "Pays own infirmary fees between bouts (ASSUMED).", "assumed": true},
				{"item": "Guards & Barracks", "bearer": "Self (%dd/rest Q)" % FREE_LODGINGS_UPKEEP, "detail": "Pays own lodgings outside slave cells (ASSUMED).", "assumed": true},
				{"item": "Rental Fees", "bearer": "Contract (25%)", "detail": "Signs auctoramentum for signing fee + 25% prize share (Meijer).", "assumed": false},
				{"item": "Death Compensation", "bearer": "None", "detail": "Free auctoratus fights under own contract risk (ASSUMED).", "assumed": true},
			]
		CareerState.Role.LANISTA:
			return [
				{"item": "Armour & Weapons", "bearer": "Lanista (You)", "detail": "School armoury purchases, repairs & upgrades borne by your house.", "assumed": false},
				{"item": "Food (Hordearii)", "bearer": "Lanista (%dd/fighter)" % LANISTA_FOOD_PER_FIGHTER, "detail": "Barley & beans canteen rations per living fighter on rest quarters (ASSUMED).", "assumed": true},
				{"item": "Doctors (Medici)", "bearer": "Lanista (%dd/fighter)" % LANISTA_MEDICI_PER_FIGHTER, "detail": "Retained school medicus per living fighter (e.g. Galen; cost ASSUMED).", "assumed": true},
				{"item": "Guards & Barracks", "bearer": "Lanista (%dd/fighter)" % LANISTA_GUARDS_PER_FIGHTER, "detail": "Armoury watchmen & barracks upkeep per living fighter (ASSUMED).", "assumed": true},
				{"item": "Rental Fees", "bearer": "Income (from Editor)", "detail": "You collect rental purses & 75-80% of bonus shares (Meijer).", "assumed": false},
				{"item": "Death Compensation", "bearer": "Income (2x rental)", "detail": "Editor pays 2x tier rental if your fighter is killed (Gaius; 2x ASSUMED).", "assumed": true},
			]
		CareerState.Role.EDITOR, CareerState.Role.SENATOR, CareerState.Role.EMPEROR:
			var sub := munus_subsidy(role)
			return [
				{"item": "Armour & Weapons", "bearer": "Lanista (in rental)", "detail": "Supplied by the contracted ludus within the card rental fee (ASSUMED).", "assumed": true},
				{"item": "Food (Hordearii)", "bearer": "Lanista (in rental)", "detail": "Covered by supplying lanista; 0d personal barracks upkeep (ASSUMED).", "assumed": true},
				{"item": "Doctors (Medici)", "bearer": "Lanista (in rental)", "detail": "Base care by lanista; extra infirmary care 8d if ordered (ASSUMED).", "assumed": true},
				{"item": "Guards & Barracks", "bearer": "Civic / State", "detail": "Arena security handled by municipal or imperial guards (ASSUMED).", "assumed": true},
				{"item": "Rental Fees", "bearer": "You (offset +%dd)" % int(sub["amount"]), "detail": "You pay AD 177 card rentals; %s credits +%dd/munus (ASSUMED)." % [str(sub["source"]), int(sub["amount"])], "assumed": true},
				{"item": "Death Compensation", "bearer": "You -> Lanista (2x)", "detail": "Paid to supplying lanista if hired fighter dies (exempt if Emperor fights; ASSUMED).", "assumed": true},
			]
	return []


## Itemized quarterly upkeep breakdown when advancing a rest quarter.
static func quarterly_upkeep_breakdown(role: int, living_fighters: int = 1) -> Dictionary:
	var count := maxi(0, living_fighters)
	if role == CareerState.Role.SLAVE:
		return {
			"role": role,
			"food": 0,
			"medici": 0,
			"guards": 0,
			"lodgings": 0,
			"total": 0,
			"summary": "Base food, barracks, guards & medici borne by your lanista (0d).",
		}
	if role == CareerState.Role.FREE_GLADIATOR:
		var total := FREE_FOOD_UPKEEP + FREE_LODGINGS_UPKEEP
		return {
			"role": role,
			"food": FREE_FOOD_UPKEEP,
			"medici": 0,
			"guards": 0,
			"lodgings": FREE_LODGINGS_UPKEEP,
			"total": total,
			"summary": "Personal upkeep: %dd (Food %dd + Lodgings %dd, ASSUMED)." % [total, FREE_FOOD_UPKEEP, FREE_LODGINGS_UPKEEP],
		}
	if role == CareerState.Role.LANISTA:
		var food := count * LANISTA_FOOD_PER_FIGHTER
		var medici := count * LANISTA_MEDICI_PER_FIGHTER
		var guards := count * LANISTA_GUARDS_PER_FIGHTER
		var total := food + medici + guards
		return {
			"role": role,
			"food": food,
			"medici": medici,
			"guards": guards,
			"lodgings": 0,
			"total": total,
			"summary": "Ludus upkeep (%d fighters): %dd (Food %dd, Medici %dd, Guards %dd, ASSUMED)." % [
				count, total, food, medici, guards],
		}
	return {
		"role": role,
		"food": 0,
		"medici": 0,
		"guards": 0,
		"lodgings": 0,
		"total": 0,
		"summary": "Fighters hired per munus from lanistae (0d barracks upkeep, ASSUMED).",
	}


## State / municipal subsidy credited when a political role completes a hosted munus.
static func munus_subsidy(role: int) -> Dictionary:
	match role:
		CareerState.Role.EDITOR:
			return {
				"amount": SUBSIDY_EDITOR,
				"source": "Municipal decuriones grant",
				"label": "Municipal decuriones grant (+%dd, ASSUMED)" % SUBSIDY_EDITOR,
			}
		CareerState.Role.SENATOR:
			return {
				"amount": SUBSIDY_SENATOR,
				"source": "Senatorial aerarium subsidy",
				"label": "Senatorial aerarium subsidy (+%dd, ASSUMED)" % SUBSIDY_SENATOR,
			}
		CareerState.Role.EMPEROR:
			return {
				"amount": SUBSIDY_EMPEROR,
				"source": "Imperial fiscus grant",
				"label": "Imperial fiscus grant (+%dd, ASSUMED)" % SUBSIDY_EMPEROR,
			}
	return {"amount": 0, "source": "", "label": "No public subsidy"}


## Maps a fighter's LudusRank to an AD 177 PoliticsDecree.Tier for death compensation.
static func tier_for_ludus_rank(rank: int) -> int:
	match rank:
		CareerState.LudusRank.PRIMUS_PALUS:
			return PoliticsDecree.Tier.FIRST
		CareerState.LudusRank.SECUNDUS_PALUS:
			return PoliticsDecree.Tier.THIRD
		CareerState.LudusRank.VETERANUS:
			return PoliticsDecree.Tier.LOWER
		_:
			return PoliticsDecree.Tier.GREGARII


## Death compensation in denarii for a given AD 177 tier (ASSUMED: 2x rental fee).
static func death_compensation_for_tier(tier: int) -> int:
	return PoliticsDecree.tier_price_denarii(tier) * DEATH_COMPENSATION_MULT


## Headline fighter death compensation for a political munus card (highest tier on card).
static func death_compensation_for_card(card_tiers: Array) -> int:
	if card_tiers.is_empty():
		return death_compensation_for_tier(PoliticsDecree.Tier.THIRD)
	var top_tier := PoliticsDecree.Tier.GREGARII
	for t in card_tiers:
		top_tier = maxi(top_tier, clampi(int(t), 0, PoliticsDecree.TIER_COUNT - 1))
	return death_compensation_for_tier(top_tier)


## Computes fair sponsio (betting) odds from fighter power, fame, and crowd faction lean.
## faction_bias > 0 favours the player; < 0 favours the opponent.
static func compute_wager_odds(player_power: float, opponent_power: float, player_fame: int, faction_bias: float = 0.0) -> Dictionary:
	var diff := (player_power - opponent_power) * 1.4 + clampf(float(player_fame) / 400.0, 0.0, 0.25) + clampf(faction_bias, -0.15, 0.15)
	var win_prob := clampf(1.0 / (1.0 + exp(-diff * 2.2)), 0.22, 0.78)
	var opp_prob := 1.0 - win_prob
	var win_mult := clampf((1.0 - WAGER_HOUSE_MARGIN) / win_prob, WAGER_MIN_MULT, WAGER_MAX_MULT)
	var opp_mult := clampf((1.0 - WAGER_HOUSE_MARGIN) / opp_prob, WAGER_MIN_MULT, WAGER_MAX_MULT)
	return {
		"win_prob": snappedf(win_prob, 0.01),
		"win_mult": snappedf(win_mult, 0.05),
		"opponent_mult": snappedf(opp_mult, 0.05),
	}


## Settles an active sponsio wager after a bout ("win", "draw", or "loss").
static func settle_wager(wager: Dictionary, bout_outcome: String) -> Dictionary:
	if wager.is_empty():
		return {"settled": false, "result": "", "stake": 0, "payout": 0, "net": 0, "summary": ""}
	var stake := maxi(0, int(wager.get("stake", 0)))
	if stake <= 0:
		return {"settled": false, "result": "", "stake": 0, "payout": 0, "net": 0, "summary": ""}
	var pick := str(wager.get("pick", "win"))
	var mult := clampf(float(wager.get("multiplier", 1.8)), WAGER_MIN_MULT, WAGER_MAX_MULT)
	if bout_outcome == "draw":
		return {
			"settled": true,
			"result": "refunded",
			"stake": stake,
			"payout": stake,
			"net": 0,
			"summary": "Sponsio refunded (%dd returned on draw)." % stake,
		}
	var won := (pick == "win" and bout_outcome == "win") or (pick == "opponent" and bout_outcome == "loss")
	if won:
		var payout := int(round(float(stake) * mult))
		return {
			"settled": true,
			"result": "won",
			"stake": stake,
			"payout": payout,
			"net": payout - stake,
			"summary": "Sponsio won! Paid %dd (%.2fx on %dd stake)." % [payout, mult, stake],
		}
	return {
		"settled": true,
		"result": "lost",
		"stake": stake,
		"payout": 0,
		"net": -stake,
		"summary": "Sponsio lost (%dd stake forfeited)." % stake,
	}


static func make_ledger_entry(date_label: String, kind: String, delta: int, detail: String) -> Dictionary:
	return {
		"date": date_label,
		"kind": kind,
		"delta": delta,
		"detail": detail,
	}

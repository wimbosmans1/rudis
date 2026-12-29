class_name Fighter
extends Node2D
## One gladiator standing in the arena.
##
## Built in three explicit, inspectable layers (all numbers sourced from
## /workspace/rudis-research/*.md or explicitly marked ASSUMED):
##   Layer 1 — FIGHTER_PROFILES: human physiology & training (equal human HP
##             and stamina pools; realistic conditioning, no fake stamina cliffs).
##   Layer 2 — WEAPONS, SHIELDS, HELMETS, ARMOUR, SPECIAL_GEAR & LOADOUTS:
##             real equipment pieces; gear_mass_kg is computed by summing pieces.
##   Layer 3 — STYLE_DOCTRINES: fighting style & AI tactical doctrine.
##
## The node's position is the point between the fighter's feet, on the sand.

## Sent when this fighter's health reaches zero.
signal died(fighter: Fighter)
## Sent when this fighter starts a swing (used for the "whoosh" sound).
signal attack_started(kind: AttackKind)
## Sent when a blow reaches this fighter. result is "hit" or "blocked".
signal got_hit(result: String)
## A clean, unblocked weapon hit landed on this fighter (job 6, visual only).
## impact is in this fighter's parent space; away is the direction away from the attacker.
signal clean_weapon_hit(impact: Vector2, away: float, damage: float, finishing: bool)
## Job 25 (arena atmosphere, sound and sand only): a swing, thrust, net or
## signature move that touched nobody, or that the opponent rolled away from.
signal attack_missed
## Job 25: the thrown net caught the opponent.
signal net_landed
## Sprint 1: the tangled fighter struck / cut the net (hits_left afterwards).
signal net_cut(hits_left: int)
## Sprint 1: the tangled fighter broke free of the net on the 3rd cut.
signal net_broken

## The gladiator types in this prototype: the six well-attested foot fighters.
enum GladiatorClass { MURMILLO, RETIARIUS, SECUTOR, THRAEX, HOPLOMACHUS, PROVOCATOR }

## Names shown on the type buttons and above the health bars.
const CLASS_NAMES := {
	GladiatorClass.MURMILLO: "Murmillo",
	GladiatorClass.RETIARIUS: "Retiarius",
	GladiatorClass.SECUTOR: "Secutor",
	GladiatorClass.THRAEX: "Thraex",
	GladiatorClass.HOPLOMACHUS: "Hoplomachus",
	GladiatorClass.PROVOCATOR: "Provocator",
}

## The order of the type buttons on the title and result screens.
const CLASS_ORDER := [
	GladiatorClass.MURMILLO, GladiatorClass.RETIARIUS, GladiatorClass.SECUTOR,
	GladiatorClass.THRAEX, GladiatorClass.HOPLOMACHUS, GladiatorClass.PROVOCATOR,
]

## Authoritative realistic Roman arena pairings (Encyclopaedia Romana, Wikipedia,
## Junkelmann; see /workspace/rudis-research/gladiator-types.md and fighting-styles.md).
## Classic pairings: Murmillo vs Thraex, Murmillo vs Hoplomachus, Secutor vs
## Retiarius, Provocator vs Provocator (mirror-only). Also attested: Thraex vs
## Hoplomachus. Only these pairings are allowed in the menu and balance sim.
const REALISTIC_PAIRINGS := {
	GladiatorClass.MURMILLO: [GladiatorClass.THRAEX, GladiatorClass.HOPLOMACHUS],
	GladiatorClass.THRAEX: [GladiatorClass.MURMILLO, GladiatorClass.HOPLOMACHUS],
	GladiatorClass.HOPLOMACHUS: [GladiatorClass.MURMILLO, GladiatorClass.THRAEX],
	GladiatorClass.SECUTOR: [GladiatorClass.RETIARIUS],
	GladiatorClass.RETIARIUS: [GladiatorClass.SECUTOR],
	GladiatorClass.PROVOCATOR: [GladiatorClass.PROVOCATOR],
}


static func class_name_of(kind: int) -> String:
	return CLASS_NAMES.get(kind, "Gladiator")


static func allowed_opponents(kind: int) -> Array:
	return REALISTIC_PAIRINGS.get(kind, [GladiatorClass.THRAEX])


static func is_realistic_pairing(a: int, b: int) -> bool:
	return b in allowed_opponents(a)


static func realistic_pairing_list() -> Array:
	return [
		[GladiatorClass.MURMILLO, GladiatorClass.THRAEX],
		[GladiatorClass.MURMILLO, GladiatorClass.HOPLOMACHUS],
		[GladiatorClass.SECUTOR, GladiatorClass.RETIARIUS],
		[GladiatorClass.PROVOCATOR, GladiatorClass.PROVOCATOR],
		[GladiatorClass.THRAEX, GladiatorClass.HOPLOMACHUS],
	]


## What the fighter is doing right now. Only one state at a time.
enum State { IDLE, WALK, ATTACK, BLOCK, DODGE, HURT, DEAD, SPECIAL }

## Which height an attack aims at.
enum AttackKind { HIGH, LOW }

## Weapon motion styles (job 19).
enum AttackStyle { SWING, THRUST }

## Which signature move each type uses on HIGH + LOW.
enum Signature { CHARGE, NET, CURVED_CUT, SPEAR_THRUST, SHIELD_BASH }

# ---------------------------------------------------------------------------
# Settings you can change per fighter in the Inspector (see scenes/main.tscn)
# ---------------------------------------------------------------------------

@export var display_name := "Spiculus"
@export var gladiator_class: GladiatorClass = GladiatorClass.MURMILLO
## Main colour of the fighter (tunic, crest, shield).
@export var body_color := Color(0.78, 0.16, 0.14)
@export var max_health := 100.0
@export var max_stamina := 100.0
## Walking speed in pixels per second.
@export var move_speed := 220.0
## How far an attack reaches, measured from this fighter's centre to the
## opponent's centre, in pixels.
@export var reach := 120.0
## Multiplies all damage this fighter deals. 1.0 = normal.
@export var damage_multiplier := 1.0
## Part of the damage a high block stops: 0.8 means 80 % is stopped.
@export_range(0.0, 1.0) var block_strength := 0.75
## Primary weapon mass in kilograms. A heavier weapon is slower to swing.
## Murmillo gladius: middle of 1.2-1.6 kg (Wikipedia, Gladius).
@export var weapon_mass_kg := 1.4
## Primary weapon length in metres, from the hand to the tip.
## Murmillo gladius: middle of 64-81 cm (Wikipedia, Murmillo).
@export var weapon_length_m := 0.725
## Body weight of the fighter in kilograms, without gear.
## 80 kg is ASSUMED for all trained adult gladiators (no ancient records).
@export var body_mass_kg := 80.0
## Computed mass of all non-primary-weapon gear (helmet, shield, armour,
## greaves, arm guard, net, backup weapon), in kg. Computed by summing pieces.
@export var gear_mass_kg := 12.1
## Strength as a multiplier of the average shoulder turning force (1.0 = average).
@export var strength := 1.0
## Top movement pace in pixels per second, reached after the step build-up.
@export var speed := 200.0
## How quickly this fighter speeds up, as a multiplier (1.0 = average).
@export var acceleration := 1.0
## Human aerobic endurance (1.0 = baseline trained gladiator).
@export var endurance := 1.0
## Skill (technique), 1.0 = baseline. Lowers stamina cost of combat actions,
## shortens recovery after attacks, and improves blocking slightly.
@export var skill := 1.0
## Job 54: Speed / Explosiveness (1.0 = 100-mean human baseline). Scales walk speed,
## roll/lunge burst & cooldown, and swing snap & recovery speed. ASSUMED.
@export var speed_stat := 1.0
## Job 54: Bravery (1.0 = 100-mean human baseline). Drives crowd favour, missio
## odds, and composure under low-HP pressure. ASSUMED.
@export var bravery := 1.0
## Job 59: Fighter stature in cm (Ephesus bone study mean 168 cm).
@export var height_cm := 168.0
## Job 65: Toughness / Durability (1.0 = 100-mean hordearii build; Meijer Ch. 2).
## Governs max HP, wound damage mitigation, and stagger resistance. ASSUMED.
@export var toughness := 1.0
## Job 65: Left-handed (scaeva, ~10% of fighters; Meijer Ch. 2). Gives a modest
## tactical edge against right-handed opponents, neutralized vs another scaeva.
@export var is_left_handed := false

# ---------------------------------------------------------------------------
# Game rules (the same for every fighter)
# ---------------------------------------------------------------------------

## Base data for high and low attacks. Times come from attack_timing().
const ATTACKS := {
	AttackKind.HIGH: {"damage": 14.0, "stamina": 12.0, "active": 0.10},
	AttackKind.LOW: {"damage": 9.0, "stamina": 8.0, "active": 0.10},
}

# Swing physics. A swing turns the arm and the weapon together.
#   I = arm inertia + weapon_mass * weapon_length^2 / 3
#   time = SWING_PACE * sqrt(2 * angle * I / (SWING_TORQUE_NM * strength))
const ARM_MASS_KG := 3.62       ## Upper arm, forearm and hand together. Average 3.62 kg.
const ARM_LENGTH_M := 0.76      ## Same source, average upper-limb length 76 cm.
const SWING_TORQUE_NM := 48.0   ## Men's shoulder turning force, about 48 N m (Reid et al., 1989).
## Shared pace for every swing (0.85 = 15 % quicker than raw physics, Wim 24 Dec).
const SWING_PACE := 0.85
## Angles come from the drawn weapon poses, in radians.
const HIGH_PULLBACK := 0.845    ## Guard to high wind-up, 48.4 degrees.
const HIGH_STRIKE := 1.871      ## High wind-up to high strike, 107.2 degrees.
const HIGH_RETURN := 1.028      ## High strike back to guard, 58.9 degrees.
const LOW_PULLBACK := 2.327     ## Guard to low wind-up, 133.3 degrees.
const LOW_STRIKE := 2.513       ## Low wind-up to low strike, 144.0 degrees.
const LOW_RETURN := 1.443       ## Low strike back to guard, 82.7 degrees.

# Straight-line thrust model (job 19). All distances & force ASSUMED.
const THRUST_FORCE_N := 117.0          ## ASSUMED straight-line drive of arm and weapon.
const THRUST_HIGH_PULLBACK_M := 0.20   ## ASSUMED: draw the weapon back, high line.
const THRUST_HIGH_STRIKE_M := 0.40     ## ASSUMED: drive it forward, high line.
const THRUST_HIGH_RETURN_M := 0.22     ## ASSUMED: bring it back to guard.
const THRUST_LOW_PULLBACK_M := 0.37    ## ASSUMED: low line, a bit longer travel than high.
const THRUST_LOW_STRIKE_M := 0.74      ## ASSUMED.
const THRUST_LOW_RETURN_M := 0.32      ## ASSUMED.
## How far a thrusting sprite slides forward on the strike, in screen pixels. ASSUMED.
const THRUST_LUNGE_PX := 26.0     ## ASSUMED: Job 86 forward lunge (px) on thrusting attacks at Option 3 scale.
const SWING_LUNGE_PX := 22.0      ## ASSUMED: Job 86 forward lunge (px) on slashing attacks at Option 3 scale.
const SWING_COIL_PX := -12.0      ## ASSUMED: Job 86 wind-up anticipation coil-back (px).
const SWING_COIL_LEAN_RAD := -0.078  ## ASSUMED: Job 86 ~-4.5 deg wind-up lean-back on swings.
const THRUST_COIL_LEAN_RAD := -0.052 ## ASSUMED: Job 86 ~-3.0 deg wind-up lean-back on thrusts.
const SWING_STRIKE_LEAN_RAD := 0.096 ## ASSUMED: Job 86 ~+5.5 deg forward strike lean on swings.
const THRUST_STRIKE_LEAN_RAD := 0.070 ## ASSUMED: Job 86 ~+4.0 deg forward strike lean on thrusts.
const SWING_FOLLOW_HOLD_FRAC := 0.24 ## ASSUMED: Job 86 fraction of recovery holding strike pose for follow-through.
const SWING_FOLLOW_SMEAR_FRAC := 0.36 ## ASSUMED: Job 86 fraction of recovery where weapon smear fades out.
# Job 96 Part 1: shared body-balance recovery & post-block counter-strike (all ASSUMED).
const WHIFF_BALANCE_BASE_S := 0.32    ## ASSUMED: extra recovery (s) to regain stance after a missed lunge.
const WHIFF_WEAPON_MASS_SLOPE := 0.10 ## ASSUMED: extra recovery scaling per kg of weapon mass above 1.2 kg.
const BLOCK_REBOUND_BASE_S := 0.29    ## ASSUMED: extra recovery (s) when a blow rebounds off a solid shield/guard.
const THRUST_REBOUND_SCALE := 0.78    ## ASSUMED: straight-line thrusts glance off shields with less angular rebound than slashes.
const SIG_BALANCE_SCALE := 0.50       ## ASSUMED: fraction of body-balance penalty added to missed/blocked signatures.
const COUNTER_WINDOW_S := 0.42        ## ASSUMED: window (s) after a block/parry for a fast counter-strike.
const COUNTER_PULLBACK_MULT := 0.30   ## ASSUMED: counter-strike keeps 30% of pull-back (skips 70%) so punish lands.
# Job 96 review: readable wind-up tells (all ASSUMED). Pose rises quickly, holds, then releases into the strike.
const TELL_RISE_FRAC := 0.22       ## ASSUMED: fraction of the wind-up used to reach the full tell pose.
const TELL_HOLD_END_FRAC := 0.80   ## ASSUMED: tell pose held until this fraction of the wind-up.
const TELL_HIGH_BACK_PX := 26.0    ## ASSUMED: HIGH wind-up draw-back (px).
const TELL_HIGH_LEAN_RAD := -0.22  ## ASSUMED: HIGH wind-up lean back (~12.6 deg).
const TELL_LOW_BACK_PX := 12.0     ## ASSUMED: LOW wind-up draw-back (px), smaller than HIGH.
const TELL_LOW_LEAN_RAD := 0.045   ## Follow-up: subtle forward LOW wind-up lean (~2.6 deg), within the earlier subtle-lean rule; the drawn crouch carries the tell.
const TELL_SIG_BACK_PX := 30.0     ## ASSUMED: signature wind-up draw-back (px).
const TELL_SIG_LEAN_RAD := -0.12   ## Follow-up: signature wind-up lean back (~7 deg). The earlier -0.30 sheared the whole body, legs included.
const TELL_SIG_CROUCH_SY := 1.0    ## Follow-up: no signature crouch squash; earlier animation rule keeps natural sprite height.
# Job 96 Part 2: clearer attack tells (heavier pull-back & readable wind-up lean/glint; all ASSUMED).
const HITSTOP_CLEAN_HIT := 0.055  ## ASSUMED (Job 95 P3): ~55 ms impact pause on clean weapon hit at closer zoom.
const HITSTOP_BLOCK_HIT := 0.042  ## ASSUMED (Job 95 P3): ~42 ms impact pause on shield block / parry at closer zoom.
const STEP_BOB_PX := 4.0          ## ASSUMED: Job 86 legacy constant (Job 87 replaces upward bob with grounded compression).
const WALK_CYCLE_HZ := 1.15       ## ASSUMED: Job 87 deliberate martial footwork cycle (~0.435 s per stride beat, ~2.3 Hz).
const LOW_ATTACK_LEAN_RAD := 0.04 ## ASSUMED: Job 88 subtle ~2.3 deg follow-through; the redrawn frames contain the crouch.
const HIGH_COIL_LEAN_RAD := -0.11 ## ASSUMED: Job 87 ~-6.3 deg lean-back on HIGH cleave wind-up.
const THRUST_LONG_LUNGE_PX := 34.0 ## ASSUMED: Job 87 long horizontal forward lunge (px) on thrusts.
const THRUST_LONG_LEAN_RAD := 0.122 ## ASSUMED: Job 87 ~+7 deg tight forward lean on thrusts.
const BASH_LUNGE_PX := 26.0       ## ASSUMED: Job 87 shield-first ram lunge (px) on Shield Bash.
const CHARGE_LUNGE_PX := 34.0     ## ASSUMED: Job 87 aggressive sprint forward drive (px) on Charge.
const CHARGE_LEAN_RAD := 0.21     ## ASSUMED: Job 87 ~+12 deg sprint-lean on Charge.
const SHADOW_OUTER_COLOR := Color(0.24, 0.17, 0.10, 0.42) ## ASSUMED: Job 87 sunlit warm-umber outer arena shadow.
const SHADOW_INNER_COLOR := Color(0.14, 0.09, 0.05, 0.62) ## ASSUMED: Job 87 dark inner sole contact occlusion.
const SHADOW_SOLE_COLOR := Color(0.11, 0.07, 0.04, 0.68)  ## ASSUMED: Job 87 tight sandal-press contact anchor.

const DODGE_COST := 14.0          ## Stamina spent on a dodge roll.
const DODGE_TIME := 0.40          ## How long the roll lasts (you cannot be hit).
const DODGE_SPEED := 430.0        ## Roll speed in pixels per second.
const BLOCK_STAMINA_COST := 6.0   ## Stamina lost when you block a hit.
const STAMINA_REGEN := 24.0       ## Stamina regained per second when resting.
const STAMINA_REGEN_DELAY := 0.6  ## Pause after an action before stamina refills.
const HURT_TIME := 0.32           ## How long a fighter staggers after being hit.
const GUARD_BREAK_TIME := 0.7     ## Stagger time when a block runs out of stamina.
## ASSUMED: Job 86 minimum centre-to-centre separation for Option 3 128x128 fighters
## at 2.667x scale (measured opaque front body+shield ~88-96 px per fighter) so torsos
## and shields meet cleanly with zero overlap.
const MIN_GAP := 176.0

# Combat steps.
const STEP_FORWARD_TIME := 0.125
const STEP_FORWARD_PAUSE := 0.0625
const STEP_BACK_TIME := 0.1125
const STEP_BACK_PAUSE := 0.058
const STEP_STAMINA_COST := 1.0
const STEP_FORWARD_LENGTH := 0.15
const STEP_BACK_LENGTH := 0.125
const STEP_BACK_SPEEDUP := 1.22

# Body mass & step build-up reference (Murmillo: 80 + 12.1 + 1.4 = 93.5 kg).
const REFERENCE_TOTAL_MASS_KG := 93.5
const REFERENCE_STRENGTH := 1.18      ## Murmillo human strength, the reference fighter.
const STEP_START_PACE := 0.6          ## ASSUMED.
const STEP_BUILD_RATE := 0.5          ## ASSUMED.
const MIN_DRIVE := 0.5
const MAX_DRIVE := 2.0

# Endurance & gear fatigue. All trained adult gladiators share BASE_STAMINA = 100.
# Stamina differences come from modest human endurance (Layer 1) and real
# equipment mass / closed-helmet breathing drag (Layer 2) — never fake pools.
const BASE_STAMINA := 100.0
const REFERENCE_GEAR_KG := 12.1       ## Murmillo gear mass, the reference fighter.
const GEAR_FATIGUE_PER_KG := 0.015    ## ASSUMED extra stamina cost per kg of gear.
const FLASH_TIME := 0.12

# Signature moves (job 5 & job 14). All numbers ASSUMED.
const SIGNATURE_COST := 16.0
const SIGNATURE_COOLDOWN := 4.0

# Sprint 8 (Jobs 54, 59, 62) combat & physique constants (all ASSUMED unless sourced).
const WALK_GEAR_PENALTY_PER_KG := 4.5    ## ASSUMED walk speed reduction (px/s) per kg above baseline equipment.
const PARRY_WINDOW_BASE := 0.16          ## ASSUMED timed parry window (s) on fresh block, scaled by skill.
const PARRY_STAGGER_TIME := 0.34         ## ASSUMED brief stagger (s) on attacker when cleanly parried.
const SKILL_PRECISION_MULT := 0.28       ## ASSUMED clean-hit precision/vital multiplier per +1.0 skill above baseline.
const SKILL_CLEAN_REFUND := 2.0          ## ASSUMED stamina refunded on clean hit scaled by skill > 1.0.
const BOUT_FATIGUE_PER_STAMINA := 0.0012 ## ASSUMED cumulative fatigue build-up per stamina spent, slowed by endurance.
const BOUT_FATIGUE_MAX := 0.35           ## ASSUMED cap on cumulative bout fatigue penalty to stamina regen.
const LOW_HP_COMPOSURE_RATIO := 0.35     ## ASSUMED low-HP threshold where bravery composure applies.
const HEIGHT_REACH_PX_PER_CM := 0.35     ## ASSUMED subtle reach difference per cm from 168 cm Ephesus mean.
const HEIGHT_MEAN_CM := 168.0            ## Ephesus gladiator cemetery bone study mean adult male stature (cm).
const HEIGHT_MIN_CM := 154.0             ## ASSUMED minimum adult gladiator height (cm).
const HEIGHT_MAX_CM := 188.0             ## ASSUMED maximum adult gladiator height (cm).
const WEIGHT_MEAN_KG := 77.0             ## ASSUMED stocky hordearii mean body mass (kg).
const WEIGHT_MIN_KG := 58.0              ## ASSUMED minimum adult gladiator mass (kg).
const WEIGHT_MAX_KG := 108.0             ## ASSUMED maximum adult gladiator mass (kg).
const TOUGHNESS_HP_SCALE := 0.45         ## ASSUMED max HP multiplier slope per +1.0 toughness delta.
const TOUGHNESS_MITIGATION := 0.25       ## ASSUMED unblocked damage mitigation slope per +1.0 toughness.
const TOUGHNESS_STAGGER_RESIST := 0.20   ## ASSUMED stagger duration reduction per +1.0 toughness.
const SCAEVA_HIT_EDGE := 0.07            ## ASSUMED +7% clean-hit tactical edge vs right-handed opponent.
const SCAEVA_GUARD_EDGE := 0.10          ## ASSUMED +10% guard stamina pressure vs right-handed opponent.
const SCAEVA_PARRY_DISRUPT := 0.78       ## ASSUMED narrows right-hander's parry window vs scaeva.
const CHARGE_WINDUP := 0.26  ## ASSUMED (Job 96 Part 2): clearer signature pull-back (0.25-0.35 s).
const CHARGE_RUSH := 0.26
const CHARGE_RECOVERY := 0.32
const CHARGE_SPEED := 620.0
const CHARGE_DAMAGE := 10.0
const CHARGE_KNOCKBACK := 560.0
const CHARGE_REACH := 32.0            ## ASSUMED: Job 86 scaled past MIN_GAP=176.
const NET_WINDUP := 0.32     ## ASSUMED (Job 96 Part 2): clearer signature pull-back.
const NET_RECOVERY := 0.35
const NET_SPEED := 620.0
const NET_RANGE := 440.0              ## ASSUMED: Job 86 scaled +100 px for Option 3 combat spacing.
const NET_DAMAGE := 2.0
const NET_RETRACT_DURATION := 0.35    ## ASSUMED: visual pull of the net back to the retiarius, seconds.
const KNOCKBACK_DECEL := 1400.0       ## Pixels per second squared; existing knockback decay.
const TANGLE_TIME := 1.3              ## Legacy value (job 22); Sprint 1 replaced the timer with the 3-hit escape.
## Sprint 1: a fighter caught in the net must cut / hit the net this many times to break free.
const NET_ESCAPE_HITS := 3
const NET_CUT_RECOVERY := 0.30        ## ASSUMED: brief swing/cut recovery after each net cut, seconds.
const NET_CUT_STAMINA := 4.0          ## ASSUMED: stamina per net cut (half the cheapest low attack, 8).
const TANGLE_STEP_SLOW := 1.6         ## ASSUMED: tangled steps take 1.6x as long.
const TANGLE_BLOCK_MULT := 0.40       ## ASSUMED: tangled fighter cannot raise a clean full block.

const CUT_WINDUP := 0.28     ## ASSUMED (Job 96 Part 2): clearer signature pull-back.
const CUT_ACTIVE := 0.12
const CUT_RECOVERY := 0.34
const CUT_DAMAGE := 12.0
const CUT_BLOCKED_PART := 0.5
const THRUST_WINDUP := 0.32  ## ASSUMED (Job 96 Part 2): clearer signature pull-back.
const THRUST_ACTIVE := 0.10
const THRUST_RECOVERY := 0.36
const THRUST_DAMAGE := 13.0
const THRUST_EXTRA_REACH := 40.0      ## ASSUMED: Job 86 extra spear-thrust reach at Option 3 scale.
const BASH_WINDUP := 0.25    ## ASSUMED (Job 96 Part 2): clearer signature pull-back (0.25-0.35 s).
const BASH_STEP := 0.12
const BASH_RECOVERY := 0.30
const BASH_SPEED := 380.0
const BASH_DAMAGE := 7.0
const BASH_KNOCKBACK := 420.0
const BASH_REACH := 26.0              ## ASSUMED: Job 86 scaled past MIN_GAP=176.

# Type strengths constants (kept for clarity and tests; all ASSUMED).
const PURSUIT_RUSH := 0.40
const PURSUIT_KNOCKBACK := 300.0
const AROUND_SHIELD_PART := 0.35
const SPEAR_CLOSE_GAP := 218.0        ## ASSUMED: Job 86 matches gladius range so inside-sword spear penalty still holds.
const SPEAR_CLOSE_SCALE := 0.5

# ---------------------------------------------------------------------------
# Job 93 shared moveset rules. Every number here is ASSUMED unless noted.
# ---------------------------------------------------------------------------
## R5: trident damage multiplier inside dagger reach (pugio reach 204 px).
const TRIDENT_CLOSE_GAP := 204.0
const TRIDENT_CLOSE_SCALE := 0.75
## R6: BACK STEP replaces the ground roll for the light types.
const BACK_STEP_COST := 8.0
const BACK_STEP_TIME := 0.34
const BACK_STEP_INVULN := 0.22     ## cannot be hit only during the first 0.22 s
const BACK_STEP_SPEED := 330.0     ## px/s, about 112 px against 172 px for the old roll
## R3: shield strikes (SHIELD PRESS, SHIELD BASH) push and drain the guard by
## attacker shield mass x strength versus the defender's total mass.
const SHIELD_STRIKE_REF := 0.076   ## murmillo scutum 6.0 kg x strength 1.18 / reference mass 93.5 kg
const SHIELD_GUARD_DRAIN := 9.0    ## guard stamina drained at the reference ratio, on top of BLOCK_STAMINA_COST
const SHIELD_PUSH_BLOCKED := 150.0 ## push speed (px/s) against a raised guard, at the reference ratio
const SHIELD_PUSH_OPEN := 300.0    ## push speed (px/s) against an unguarded defender, at the reference ratio
const SHIELD_RATIO_MIN := 0.35
const SHIELD_RATIO_MAX := 1.80
const NO_SHIELD_STAGGER := 1.5     ## stagger multiplier when the defender carries no shield
const PRESS_RUSH := 0.18          ## SHIELD PRESS rush (s), shorter than the old CHARGE rush 0.26
## R4: a net that lands while the target is striking or recovering tangles the weapon arm.
const NET_ESCAPE_HITS_ARM := 4
## R7: timed parry by a shield-and-sword fighter against a long-weapon thrust.
const DISARM_CHANCE := 0.35
const DISARM_TIME := 1.0
const DISARM_STEP_BACK := 220.0    ## push speed (px/s) that makes the disarmed attacker step back

const CLASS_SIGNATURE := {
	GladiatorClass.MURMILLO: Signature.CHARGE,
	GladiatorClass.RETIARIUS: Signature.NET,
	GladiatorClass.SECUTOR: Signature.CHARGE,
	GladiatorClass.THRAEX: Signature.CURVED_CUT,
	GladiatorClass.HOPLOMACHUS: Signature.SPEAR_THRUST,
	GladiatorClass.PROVOCATOR: Signature.SHIELD_BASH,
}

# ===========================================================================
# LAYER 1 — FIGHTER (Human Physiology & Training)
# ===========================================================================
# Every gladiator is a trained adult human fighter: equal human HP (100) and
# equal human stamina pool (100). Survival and fatigue differences come from
# Layer 2 equipment (armour, shield, helmet breathing drag, gear mass) and
# modest, realistic human conditioning (endurance 1.00-1.12).
# Qualitative traits sourced from /workspace/rudis-research/gladiator-types.md;
# exact numeric values ASSUMED.
const FIGHTER_PROFILES := {
	GladiatorClass.MURMILLO: {
		"body_mass_kg": 80.0, "max_health": 100.0, "max_stamina": 100.0,
		"strength": 1.18, "speed": 205.0, "acceleration": 1.00,
		"endurance": 1.15, "skill": 1.00,
	},
	GladiatorClass.RETIARIUS: {
		"body_mass_kg": 80.0, "max_health": 100.0, "max_stamina": 100.0,
		"strength": 0.90, "speed": 275.0, "acceleration": 1.28,
		"endurance": 1.05, "skill": 1.10,
	},
	GladiatorClass.SECUTOR: {
		"body_mass_kg": 80.0, "max_health": 100.0, "max_stamina": 100.0,
		"strength": 1.12, "speed": 218.0, "acceleration": 1.02,  # ASSUMED (Job 95 P4): pursuer closing pace
		"endurance": 1.00, "skill": 1.00,  # ASSUMED (Job 95 P4)
	},
	GladiatorClass.THRAEX: {
		"body_mass_kg": 80.0, "max_health": 100.0, "max_stamina": 100.0,
		"strength": 1.05, "speed": 235.0, "acceleration": 1.05,
		"endurance": 1.02, "skill": 1.10,
	},
	GladiatorClass.HOPLOMACHUS: {
		"body_mass_kg": 80.0, "max_health": 100.0, "max_stamina": 100.0,
		"strength": 1.10, "speed": 190.0, "acceleration": 0.85,
		"endurance": 1.00, "skill": 1.00,
	},
	GladiatorClass.PROVOCATOR: {
		"body_mass_kg": 80.0, "max_health": 100.0, "max_stamina": 100.0,
		"strength": 1.00, "speed": 225.0, "acceleration": 1.00,
		"endurance": 1.00, "skill": 1.05,
	},
}

# ===========================================================================
# LAYER 2 — EQUIPMENT (Weapons, Shields, Helmets, Armour, Special Gear)
# ===========================================================================
# Masses follow /workspace/rudis-research/gladiator-types.md (Wikipedia,
# Encyclopaedia Romana Galea, British Museum helmet, Ancient Empires
# Reproductions ranges); piece splits and game multipliers are ASSUMED.

const WEAPONS := {
	# Gladius: 1.2-1.6 kg, 64-81 cm (Wikipedia Murmillo / Gladius).
	# Quick stab behind a tall shield deals slightly less raw damage (0.88) than
	# a full committed low swing (1.0), ASSUMED.
	"gladius": {
		"mass_kg": 1.4, "length_m": 0.725, "reach": 218.0,  # ASSUMED: Job 86 Option 3 scale
		"style": AttackStyle.THRUST, "damage_scale": 1.0,
		"stab_damage_scale": 0.98,
		"shield_pierce": 0.0, "close_gap": 0.0, "close_scale": 1.0,
	},
	# Trident: "not a strong weapon" (Wikipedia Retiarius). Mass/length/scale ASSUMED.
	"trident": {
		"mass_kg": 1.9, "length_m": 1.31, "reach": 256.0,  # ASSUMED: Job 86 polearm reach advantage
		"style": AttackStyle.THRUST, "damage_scale": 0.75,
		"shield_pierce": 0.0,
		# Job 93 R5: a long trident is awkward inside dagger reach (ASSUMED x0.75).
		"close_gap": TRIDENT_CLOSE_GAP, "close_scale": TRIDENT_CLOSE_SCALE,
	},
	# Pugio (backup dagger): close-range finisher, especially on a tangled foe. ASSUMED.
	"pugio": {
		"mass_kg": 0.40, "length_m": 0.28, "reach": 188.0,  # ASSUMED (Job 95 P4): true dagger reach shorter than gladius/sica
		"style": AttackStyle.THRUST, "damage_scale": 1.20,  # ASSUMED (Job 95 P4): close finisher on tangled foe
		"shield_pierce": 0.0, "close_gap": 0.0, "close_scale": 1.0,
	},
	# Sica: curved short blade that reaches around a tall shield. Mass/length/pierce ASSUMED.
	"sica": {
		"mass_kg": 0.90, "length_m": 0.34, "reach": 204.0,  # ASSUMED: Job 86 Option 3 scale
		"style": AttackStyle.SWING, "damage_scale": 1.0,
		"shield_pierce": AROUND_SHIELD_PART, "close_gap": 0.0, "close_scale": 1.0,
	},
	# Hasta: long spear, clumsy inside sword range. Mass/length/gap/scale ASSUMED.
	"hasta": {
		"mass_kg": 1.60, "length_m": 2.00, "reach": 292.0,  # ASSUMED: Job 86 longest polearm reach
		"style": AttackStyle.THRUST, "damage_scale": 1.0,
		"shield_pierce": 0.0, "close_gap": SPEAR_CLOSE_GAP, "close_scale": SPEAR_CLOSE_SCALE,
		# Extra separation, in pixels, so a spear keeps the opponent nearer spear range.
		"pushback_bonus_px": 28.0,   ## ASSUMED: modest extra push on a clean spear hit (about 20-35 px).
		"block_pushback_px": 18.0,   ## ASSUMED: smaller extra push when the spear meets a block (about 15-25 px).
	},
	# Short sword (hoplomachus backup weapon): no close-range penalty. ASSUMED.
	"short_sword": {
		"mass_kg": 0.80, "length_m": 0.42, "reach": 212.0,  # ASSUMED: Job 86 Option 3 scale
		"style": AttackStyle.THRUST, "damage_scale": 1.0,  # Job 93 R1: backup sword thrusts
		"shield_pierce": 0.0, "close_gap": 0.0, "close_scale": 1.0,
	},
}

const SHIELDS := {
	"scutum_heavy": {
		"mass_kg": 6.0, "block_high": 0.92, "block_low": 0.88, "shield_action": true,
	},
	"scutum_secutor": {
		"mass_kg": 5.8, "block_high": 0.86, "block_low": 0.84, "shield_action": true,
	},
	"scutum_provocator": {
		"mass_kg": 5.5, "block_high": 0.80, "block_low": 0.80, "shield_action": true,
	},
	"parmula": {
		"mass_kg": 3.5, "block_high": 0.55, "block_low": 0.85, "shield_action": false,
	},
	"hoplomachus_shield": {
		"mass_kg": 4.5, "block_high": 0.65, "block_low": 0.80, "shield_action": false,
	},
	"none": {
		"mass_kg": 0.0, "block_high": 0.40, "block_low": 0.40, "shield_action": false,
	},
}

const HELMETS := {
	# Galea: 3.5 kg British Museum to ~4.1 kg Encyclopaedia Romana -> 3.8 kg.
	"murmillo_galea": {
		"mass_kg": 3.8, "high_taken_mult": 1.0, "high_thrust_mult": 1.0, "stamina_regen_mult": 1.0,
	},
	# Smooth closed two-eyehole helmet: deflects trident thrusts & high strikes
	# to the head/face (high_thrust_mult 0.70, high_taken_mult 0.85, ASSUMED)
	# and imposes realistic breathing/heat stamina-regen drag (0.82, ASSUMED).
	"secutor_helmet": {
		"mass_kg": 3.9, "high_taken_mult": 0.88, "high_thrust_mult": 0.75, "stamina_regen_mult": 0.82,  # ASSUMED (Job 95 P4): smooth visor glances thrusts
	},
	"thraex_helmet": {
		"mass_kg": 3.6, "high_taken_mult": 1.0, "high_thrust_mult": 1.0, "stamina_regen_mult": 1.0,
	},
	"hoplomachus_helmet": {
		"mass_kg": 3.8, "high_taken_mult": 1.0, "high_thrust_mult": 1.0, "stamina_regen_mult": 1.0,
	},
	"provocator_helmet": {
		"mass_kg": 3.2, "high_taken_mult": 1.0, "high_thrust_mult": 1.0, "stamina_regen_mult": 1.0,
	},
	# Unhelmeted head (Retiarius): takes extra damage from clean high blows (ASSUMED).
	"none": {
		"mass_kg": 0.0, "high_taken_mult": 1.18, "high_thrust_mult": 1.0, "stamina_regen_mult": 1.0,
	},
}

const ARMOUR := {
	# Torso
	"bare_torso": {"mass_kg": 0.0, "high_taken_mult": 1.0},
	"cardiophylax": {"mass_kg": 2.0, "high_taken_mult": 0.60},  # Provocator breastplate (ASSUMED)
	# Legs
	"bare_legs": {"mass_kg": 0.0, "low_taken_mult": 1.18},      # Unarmoured legs (Retiarius, ASSUMED)
	"short_greave": {"mass_kg": 1.1, "low_taken_mult": 1.0},    # One short greave (Scutarii, ASSUMED)
	"tall_greaves": {"mass_kg": 6.5, "low_taken_mult": 0.60},   # Two tall ocreae (Parmularii, ASSUMED)
	# Arm / shoulder
	"manica": {"mass_kg": 1.2, "taken_mult": 1.0},
	"galerus_manica": {"mass_kg": 1.6, "taken_mult": 1.0},      # Retiarius shoulder guard + manica (ASSUMED)
}

const SPECIAL_GEAR := {
	"none": {"mass_kg": 0.0},
	"rete": {
		"mass_kg": 2.1, "tangle_time": TANGLE_TIME, "tangle_block_mult": TANGLE_BLOCK_MULT,
	},
}

## Equipped loadout per gladiator class. gear_mass_kg is always computed by
## summing the equipped pieces here — never a separate magic number.
const LOADOUTS := {
	GladiatorClass.MURMILLO: {
		"primary_weapon": "gladius", "secondary_weapon": "",
		"shield": "scutum_heavy", "helmet": "murmillo_galea",
		"torso": "bare_torso", "legs": "short_greave", "arm": "manica", "special": "none",
		"attacks": [
			{"label": "STAB", "height": "high", "weapon": "gladius", "style": AttackStyle.THRUST, "damage_scale": 0.98},
			{"label": "LOW THRUST", "height": "low", "weapon": "gladius", "style": AttackStyle.THRUST, "damage_scale": 1.0},
		],
	},
	GladiatorClass.RETIARIUS: {
		"primary_weapon": "trident", "secondary_weapon": "pugio",
		"shield": "none", "helmet": "none",
		"torso": "bare_torso", "legs": "bare_legs", "arm": "galerus_manica", "special": "rete",
		"attacks": [
			{"label": "JAB", "height": "high", "weapon": "trident", "style": AttackStyle.THRUST},
			{"label": "DAGGER", "height": "low", "weapon": "pugio", "style": AttackStyle.THRUST, "close_penalty": false},
		],
	},
	GladiatorClass.SECUTOR: {
		"primary_weapon": "gladius", "secondary_weapon": "",
		"shield": "scutum_secutor", "helmet": "secutor_helmet",
		"torso": "bare_torso", "legs": "short_greave", "arm": "manica", "special": "none",
		"attacks": [
			{"label": "THRUST", "height": "high", "weapon": "gladius", "style": AttackStyle.THRUST, "damage_scale": 0.92},
			{"label": "LOW THRUST", "height": "low", "weapon": "gladius", "style": AttackStyle.THRUST, "damage_scale": 1.0},
		],
	},
	GladiatorClass.THRAEX: {
		"primary_weapon": "sica", "secondary_weapon": "",
		"shield": "parmula", "helmet": "thraex_helmet",
		"torso": "bare_torso", "legs": "tall_greaves", "arm": "manica", "special": "none",
		"attacks": [
			{"label": "HOOK", "height": "high", "weapon": "sica", "style": AttackStyle.SWING, "shield_pierce": AROUND_SHIELD_PART},
			{"label": "LEG CUT", "height": "low", "weapon": "sica", "style": AttackStyle.SWING},
		],
	},
	GladiatorClass.HOPLOMACHUS: {
		"primary_weapon": "hasta", "secondary_weapon": "short_sword",
		"shield": "hoplomachus_shield", "helmet": "hoplomachus_helmet",
		"torso": "bare_torso", "legs": "tall_greaves", "arm": "manica", "special": "none",
		"attacks": [
			{"label": "SPEAR", "height": "high", "weapon": "hasta", "style": AttackStyle.THRUST, "close_penalty": true},
			{"label": "SWORD", "height": "low", "weapon": "short_sword", "style": AttackStyle.THRUST, "close_penalty": false},
		],
	},
	GladiatorClass.PROVOCATOR: {
		"primary_weapon": "gladius", "secondary_weapon": "",
		"shield": "scutum_provocator", "helmet": "provocator_helmet",
		"torso": "cardiophylax", "legs": "short_greave", "arm": "manica", "special": "none",
		"attacks": [
			{"label": "THRUST", "height": "high", "weapon": "gladius", "style": AttackStyle.THRUST, "damage_scale": 0.92},
			{"label": "LOW THRUST", "height": "low", "weapon": "gladius", "style": AttackStyle.THRUST, "damage_scale": 1.0},
		],
	},
}

# ===========================================================================
# LAYER 3 — FIGHTING STYLE & TACTICS (Movement Style & AI Doctrine)
# ===========================================================================
# Explicit per-style movement and AI tactical profiles (all numeric rates ASSUMED,
# grounded in qualitative fighting styles in /workspace/rudis-research/fighting-styles.md).
const STYLE_DOCTRINES := {
	# Disciplined shield-wall fighter.
	GladiatorClass.MURMILLO: {
		"forward_step": 1.0, "back_step": 1.0, "dodge_scale": 1.0,
		"block_chance": 0.50, "dodge_chance": 0.10, "aggression": 0.64,
		"signature_chance": 0.25, "high_attack_bias": 0.50,
		"preferred_min_dist": 0.0, "preferred_max_dist": 218.0,
		"kite_chance": 0.25, "tangle_rush": false, "pursue_when_fresh": false,
	},
	# Net-and-distance fighter: dodges/rolls instead of bare-arm blocking,
	# back-steps to hold trident range (222-256 px, ASSUMED), rushes in with DAGGER when
	# opponent is tangled in the net.
	GladiatorClass.RETIARIUS: {
		"forward_step": 1.0, "back_step": 1.30, "dodge_scale": 1.35,
		"block_chance": 0.10, "dodge_chance": 0.50, "aggression": 0.68,  # ASSUMED (Job 95 P4)
		"signature_chance": 0.48, "high_attack_bias": 0.55,
		"preferred_min_dist": 222.0, "preferred_max_dist": 256.0,
		"kite_chance": 0.58, "tangle_rush": true, "pursue_when_fresh": false,
	},
	# The pursuer: presses forward aggressively behind his scutum while fresh
	# to close distance before his closed helmet's heat/breathing drag wears him down.
	GladiatorClass.SECUTOR: {
		"forward_step": 1.35, "back_step": 1.0, "dodge_scale": 1.0,
		"block_chance": 0.46, "dodge_chance": 0.10, "aggression": 0.72,
		"signature_chance": 0.32, "high_attack_bias": 0.50,
		"preferred_min_dist": 0.0, "preferred_max_dist": 218.0,
		"kite_chance": 0.10, "tangle_rush": false, "pursue_when_fresh": true,
	},
	# Agile curved-blade fighter: works close angles with quick curved HOOK
	# around tall shields.
	GladiatorClass.THRAEX: {
		"forward_step": 1.05, "back_step": 1.05, "dodge_scale": 1.05,
		"block_chance": 0.38, "dodge_chance": 0.22, "aggression": 0.64,
		"signature_chance": 0.28, "high_attack_bias": 0.60,
		"preferred_min_dist": 0.0, "preferred_max_dist": 204.0,
		"kite_chance": 0.22, "tangle_rush": false, "pursue_when_fresh": false,
	},
	# Spear-and-shield fighter: holds spear range, switches to backup SWORD up close.
	GladiatorClass.HOPLOMACHUS: {
		"forward_step": 1.0, "back_step": 1.0, "dodge_scale": 1.0,
		"block_chance": 0.42, "dodge_chance": 0.12, "aggression": 0.58,
		"signature_chance": 0.25, "high_attack_bias": 0.55,
		"preferred_min_dist": 218.0, "preferred_max_dist": 292.0,
		"kite_chance": 0.35, "tangle_rush": false, "pursue_when_fresh": false,
	},
	# Balanced, disciplined shield-wall mirror fighter.
	GladiatorClass.PROVOCATOR: {
		"forward_step": 1.0, "back_step": 1.0, "dodge_scale": 1.0,
		"block_chance": 0.45, "dodge_chance": 0.12, "aggression": 0.60,
		"signature_chance": 0.25, "high_attack_bias": 0.50,
		"preferred_min_dist": 0.0, "preferred_max_dist": 218.0,
		"kite_chance": 0.25, "tangle_rush": false, "pursue_when_fresh": false,
	},
}


## Computes non-primary-weapon gear mass (kg) by summing all equipped Layer 2
## pieces (helmet, shield, torso, legs, arm, special gear, backup weapon).
static func computed_gear_mass_kg(kind: int) -> float:
	var lo: Dictionary = LOADOUTS[kind]
	var total := 0.0
	total += float(HELMETS[lo["helmet"]]["mass_kg"])
	total += float(SHIELDS[lo["shield"]]["mass_kg"])
	total += float(ARMOUR[lo["torso"]]["mass_kg"])
	total += float(ARMOUR[lo["legs"]]["mass_kg"])
	total += float(ARMOUR[lo["arm"]]["mass_kg"])
	total += float(SPECIAL_GEAR[lo["special"]]["mass_kg"])
	var sec: String = str(lo.get("secondary_weapon", ""))
	if sec != "":
		total += float(WEAPONS[sec]["mass_kg"])
	return total


## Computes total equipment mass (kg) including primary weapon + all gear pieces.
static func computed_equipment_mass_kg(kind: int) -> float:
	var lo: Dictionary = LOADOUTS[kind]
	return float(WEAPONS[lo["primary_weapon"]]["mass_kg"]) + computed_gear_mass_kg(kind)


static func style_doctrine(kind: int) -> Dictionary:
	return STYLE_DOCTRINES[kind]

# ---------------------------------------------------------------------------
# Values that change while playing
# ---------------------------------------------------------------------------

var health := 100.0
var stamina := 100.0
var state: State = State.IDLE
## 1 = looking right, -1 = looking left.
var facing := 1
## The other fighter. Set by main.gd.
var opponent: Fighter
## Left and right edges of the arena floor. Set by main.gd.
var arena_left := 60.0
var arena_right := 1220.0
## Job 89: enabled by Main so both fighters always fit in the tracking camera.
var limit_separation := false

## Filled in by the controller every frame.
## -1 = walk left, 0 = stand still, 1 = walk right.
var move_input := 0.0
## True while the controller wants to hold the block.
var wants_block := false
## Height of the block while wants_block is true: HIGH or LOW.
## A block only stops an attack of the same height.
var block_height: AttackKind = AttackKind.HIGH

var _state_time := 0.0
var _current_attack: AttackKind = AttackKind.HIGH
var _attack_has_hit := false
## Job 25: true once this swing's miss has been announced (or it connected).
var _miss_reported := false
var _attack_extra_recovery := 0.0
var _attack_outcome := ""
var _counter_window_timer := 0.0
var _attack_is_counter := false
var _special_miss_reported := false
var _dodge_direction := 1.0
var _dodge_scale_now := 1.0         # dodge_scale captured when a roll starts
var _hurt_duration := HURT_TIME
var _regen_delay := 0.0
var _knockback := 0.0               # horizontal push, pixels per second
var _flash := 0.0                   # >0 while the hit flash is showing
var _spark_time := 0.0              # >0 while a spark is showing
var _spark_position := Vector2.ZERO
var _spark_was_blocked := false

# Combat step in progress.
var _stepping := false
var _step_dir := 0.0
var _step_back := false
var _step_time := 0.0
var _step_duration := 0.0
var _step_distance := 0.0
var _step_done := 0.0
var _step_pause := 0.0
var _step_released := false
var _step_start_x := 0.0
var _chain_dir := 0.0

# Signature moves.
var _signature_cooldown := 0.0
var _special_connected := false
var _tangle := 0.0
## Sprint 1: bout-end poses (set by main.gd, cleared by reset()).
var victory_pose := false
## Sprint 1 bravery statistics for the missio verdict (reset each bout).
var stat_damage_dealt := 0.0
var stat_blocks := 0
var stat_attacks := 0
# Job 62: Attack variety & special-attack finisher tracking (per bout).
var stat_high_hits := 0
var stat_low_hits := 0
var stat_parries := 0
var stat_disarms := 0
var stat_lunges := 0
var stat_special_hits := 0
var last_killing_blow_was_special := false
# Job 54 & 59: live combat/physique runtime state.
var _block_age := 0.0
var _bout_fatigue := 0.0
var _breathe_time := 0.0
var _walk_anim_phase := 0.0
var _walk_anim_dir := 1.0
var _walk_stalled_time := 0.0
## Job 86: crisp impact freeze (hitstop) timer and micro-shake on defender.
var _hitstop_timer := 0.0
var _hitstop_shake_amp := 0.0
var _physique_active := false
var _base_class_strength := 1.0
var _base_class_endurance := 1.0
var _base_class_skill := 1.0
var _base_class_speed := 205.0
var _base_class_equip_kg := 13.5
## Sprint 1: defeated fighter appealing for mercy (ad digitum).
var appeal_pose := false
## Sprint 1: cuts still needed to break free of the net (3 -> 2 -> 1 -> 0 free).
var _net_hits_left := 0
var _net_cut_timer := 0.0             # recovery left after a net cut
var _net_cut_anim := 0.0              # visual tug / slash timer
var _net_break_fx := 0.0              # net-breaking particle timer
var _net_flying := false
var _net_x := 0.0
var _net_dir := 1.0
var _net_travelled := 0.0
var _net_missed := false
var _net_caught := false            # net is lying on a tangled opponent
var _net_retracting := false        # visual pull-back only; does not lock the retiarius
var _net_retract_time := 0.0
var _net_retract_from_x := 0.0
## Job 93 R7: seconds the long weapon stays knocked aside, and which weapon.
var _disarm_timer := 0.0
var _disarmed_weapon := ""
## Job 93: last net tangle needed the 4-cut arm escape.
var last_net_caught_arm := false

## Derived runtime values computed by apply_class() from the 3 layers.
var stamina_regen_scale := 1.0
var helmet_stamina_regen_mult := 1.0
var block_strength_low := 0.75
var damage_scale := 1.0
var taken_scale := 1.0
var high_taken_scale := 1.0
var high_thrust_taken_scale := 1.0
var low_taken_scale := 1.0
var forward_step_scale := 1.0
var back_step_scale := 1.0
var dodge_scale := 1.0
var around_shield := 0.0
var close_gap := 0.0
var close_scale := 1.0

## Step build-up: 0 = standstill pace, 1 = top pace.
var _pace := 0.0
var _step_pace := 1.0


## Switches this fighter to a gladiator type by composing Layer 1 (Fighter),
## Layer 2 (Equipment) and Layer 3 (Style).
func apply_class(kind: GladiatorClass) -> void:
	gladiator_class = kind
	# Job 26: a fresh type starts in Standard-looking gear; career bouts set
	# the visible tier right afterwards in apply_career_modifiers().
	weapon_tier = STANDARD_GEAR_TIER
	armor_tier = STANDARD_GEAR_TIER
	shield_tier = STANDARD_GEAR_TIER
	helmet_tier = -1
	limbs_tier = -1
	gear_slots = {}
	net_hold_mult = 1.0
	gear_reach_mult = 1.0
	# Layer 1: human fighter physiology & training
	var prof: Dictionary = FIGHTER_PROFILES[kind]
	body_mass_kg = float(prof["body_mass_kg"])
	max_health = float(prof["max_health"])
	max_stamina = float(prof["max_stamina"])
	strength = float(prof["strength"])
	speed = float(prof["speed"])
	move_speed = speed
	acceleration = float(prof["acceleration"])
	endurance = float(prof["endurance"])
	skill = float(prof["skill"])
	speed_stat = 1.0
	bravery = 1.0
	height_cm = HEIGHT_MEAN_CM
	toughness = 1.0
	is_left_handed = false
	_physique_active = false
	_base_class_strength = strength
	_base_class_endurance = endurance
	_base_class_skill = skill
	_base_class_speed = speed

	# Layer 2: equipped weaponry, shield, helmet, armour & special gear
	var lo: Dictionary = LOADOUTS[kind]
	var primary: Dictionary = WEAPONS[lo["primary_weapon"]]
	var shield: Dictionary = SHIELDS[lo["shield"]]
	var helmet: Dictionary = HELMETS[lo["helmet"]]
	var torso: Dictionary = ARMOUR[lo["torso"]]
	var legs: Dictionary = ARMOUR[lo["legs"]]
	var arm: Dictionary = ARMOUR[lo["arm"]]

	damage_multiplier = 1.0
	weapon_mass_kg = float(primary["mass_kg"])
	weapon_length_m = float(primary["length_m"])
	reach = float(primary["reach"])
	damage_scale = float(primary["damage_scale"])
	around_shield = float(primary["shield_pierce"])
	close_gap = float(primary["close_gap"])
	close_scale = float(primary["close_scale"])

	gear_mass_kg = computed_gear_mass_kg(kind)
	_base_class_equip_kg = gear_mass_kg + weapon_mass_kg
	block_strength = float(shield["block_high"])
	block_strength_low = float(shield["block_low"])

	taken_scale = float(arm["taken_mult"])
	high_taken_scale = float(helmet["high_taken_mult"]) * float(torso["high_taken_mult"])
	high_thrust_taken_scale = float(helmet["high_thrust_mult"])
	low_taken_scale = float(legs["low_taken_mult"])

	helmet_stamina_regen_mult = float(helmet["stamina_regen_mult"])
	stamina_regen_scale = endurance * helmet_stamina_regen_mult

	# Layer 3: fighting style movement traits
	var style: Dictionary = STYLE_DOCTRINES[kind]
	forward_step_scale = float(style["forward_step"])
	back_step_scale = float(style["back_step"])
	dodge_scale = float(style["dodge_scale"])

	stamina = minf(stamina, max_stamina)
	queue_redraw()


## Applies optional Career Phase 1 modifiers (Job 9 & Job 18) on top of the
## 3-layer model. Never called in Quick Duel, so Quick Duel defaults stay exact.
func apply_career_modifiers(mods: Dictionary) -> void:
	if mods.is_empty():
		return
	# Layer 1: human training deltas (strength, speed, endurance, skill, bravery).
	var end_delta := float(mods.get("endurance_delta", 0.0))
	strength = maxf(0.5, strength + float(mods.get("strength_delta", 0.0)))
	speed_stat = clampf(1.0 + float(mods.get("speed_delta", 0.0)), 0.65, 1.55)
	endurance = maxf(0.5, endurance + end_delta)
	skill = maxf(0.5, skill + float(mods.get("skill_delta", 0.0)))
	bravery = clampf(1.0 + float(mods.get("bravery_delta", 0.0)), 0.60, 1.60)
	var tgh_delta := float(mods.get("toughness_delta", 0.0))
	toughness = clampf(1.0 + tgh_delta, 0.60, 1.60)
	is_left_handed = bool(mods.get("is_left_handed", false))
	if absf(tgh_delta) > 0.0001:
		max_health = snappedf(100.0 * clampf(1.0 + tgh_delta * TOUGHNESS_HP_SCALE, 0.78, 1.40), 0.1)  ## ASSUMED hordearii HP scaling
		health = max_health
	if mods.has("height_cm"):
		height_cm = clampf(float(mods["height_cm"]), HEIGHT_MIN_CM, HEIGHT_MAX_CM)
		_physique_active = true
	if mods.has("weight_kg"):
		body_mass_kg = clampf(float(mods["weight_kg"]), WEIGHT_MIN_KG, WEIGHT_MAX_KG)
		_physique_active = true
	if absf(end_delta) > 0.0001:
		max_stamina = snappedf(BASE_STAMINA * clampf(1.0 + end_delta * 0.50, 0.75, 1.45), 0.1)  ## ASSUMED endurance pool scaling
		stamina = max_stamina
	stamina_regen_scale = endurance * helmet_stamina_regen_mult

	# Layer 2: gear tier and wear durability (Job 18).
	if mods.has("gear_tier") or mods.has("gear_condition"):
		var tier := int(mods.get("gear_tier", CareerState.GearTier.STANDARD))
		var cond := float(mods.get("gear_condition", 100.0))
		var mults := CareerState.gear_multipliers(tier, cond)
		# Job 26: the career gear tier is also shown on the sprite.
		set_gear_tier(tier)
		if mods.has("gear_slots") and mods["gear_slots"] is Dictionary and not (mods["gear_slots"] as Dictionary).is_empty():
			# Sprint 2B: each equipped piece acts on its own.
			_apply_gear_slots(mods["gear_slots"], cond)
		else:
			damage_multiplier *= float(mults["weapon_mult"])
			taken_scale *= float(mults["taken_mult"])
			block_strength = clampf(block_strength * float(mults["block_mult"]), 0.20, 0.96)
			block_strength_low = clampf(block_strength_low * float(mults["block_mult"]), 0.20, 0.96)

	# Job 54: truthfully recompute walk speed from speed_stat & total equipped weight.
	move_speed = effective_walk_speed()
	speed = move_speed
	# Carried-over health from previous bouts in the Capua ludus.
	if mods.has("start_health"):
		health = clampf(float(mods["start_health"]), 1.0, max_health)
	queue_redraw()


## Sprint 2B (Job 37): per-slot equipment effects in the shared combat model.
## slots: slot -> item id. Standard plain pieces in every slot leave every
## combat value exactly as it was before Job 37.
var gear_slots: Dictionary = {}
## Multiplier on how strongly this fighter's net holds a caught opponent.
var net_hold_mult := 1.0
## Reach multiplier from the equipped weapon build.
var gear_reach_mult := 1.0
## Last applied slot effects (tests / debugging).
var gear_effects: Dictionary = {}

## ASSUMED: Light weapons trade 3% reach for speed, Heavy weapons gain 4% reach.
const WEAPON_REACH_LIGHT := 0.97
const WEAPON_REACH_HEAVY := 1.04


static func _slot_item(kind: int, slots: Dictionary, slot: String) -> Dictionary:
	var id := str(slots.get(slot, ""))
	if not GearItems.is_valid_for(kind, slot, id):
		id = GearItems.make_id(slot, GearItems.TIER_STANDARD)
	var p := GearItems.parse_id(id)
	p["id"] = id
	return p


## Combat effect of a set of equipped pieces for a class, as multipliers on the
## class baseline (Standard in every slot = all 1.0, mass_delta 0).
## Shared by apply_career_modifiers and the Ludus gear screen.
static func gear_slot_effects(kind: int, slots: Dictionary, condition: float = 100.0) -> Dictionary:
	var mass_now := 0.0
	var mass_std := 0.0
	var weapon_mult := 1.0
	var reach_mult := 1.0
	var weapon_mass_mult := 1.0
	var block_mult := 1.0
	var net_mult := 1.0
	var tiers := {}
	var helmet_prot := 1.0
	var armour_prot := 1.0
	var limbs_prot := 1.0
	var has_helmet := GearItems.has_helmet(kind)
	for slot in GearItems.SLOTS:
		if not GearItems.slot_available(kind, slot):
			continue
		var it := _slot_item(kind, slots, slot)
		var tier := int(it["tier"])
		var build := str(it["build"])
		var q: Dictionary = GearItems.TIER_QUALITY[tier]
		var b: Dictionary = GearItems.BUILDS[build]
		tiers[slot] = tier
		mass_now += GearItems.item_mass(kind, str(it["id"]))
		mass_std += GearItems.base_mass(kind, slot)
		match slot:
			"weapon":
				weapon_mult = float(q["weapon"]) * float(b["damage"])
				weapon_mass_mult = float(b["mass"])
				if build == "light":
					reach_mult = WEAPON_REACH_LIGHT
				elif build == "heavy":
					reach_mult = WEAPON_REACH_HEAVY
			"shield":
				if kind == GladiatorClass.RETIARIUS:
					# Net: tier and build change how strongly it holds a caught foe.
					net_mult = float(q["block"]) * float(b["net"])
				else:
					block_mult = float(q["block"]) * float(b["block"])
			"helmet":
				# Helmet protects the head: high blows.
				helmet_prot = float(q["taken"]) * float(b["protect"])
			"armour":
				# Torso / shoulder guard (galerus, cardiophylax, padded wrap).
				armour_prot = float(q["taken"]) * float(b["protect"])
			"limbs":
				# Greaves and manica: low blows.
				limbs_prot = float(q["taken"]) * float(b["protect"])
	# Hit-zone mitigation: high blows meet helmet + armour, low blows meet
	# limbs + armour. Each zone takes the geometric mean of its two pieces, so
	# a uniform set reproduces the old full-set "damage taken" multiplier.
	var high_taken := sqrt(helmet_prot * armour_prot) if has_helmet else armour_prot
	var low_taken := sqrt(limbs_prot * armour_prot)
	var body_taken := 1.0
	# Shared gear condition wear (Job 18), unchanged formula.
	var wear := CareerState.gear_multipliers(CareerState.GearTier.STANDARD, condition)
	var dm := mass_now - mass_std
	return {
		"mass_delta_kg": dm,
		"mass_kg": mass_now,
		"weapon_mult": weapon_mult * float(wear["weapon_mult"]),
		"reach_mult": reach_mult,
		"weapon_mass_mult": weapon_mass_mult,
		"block_mult": block_mult * float(wear["block_mult"]),
		"high_taken_mult": high_taken * float(wear["taken_mult"]),
		"low_taken_mult": low_taken * float(wear["taken_mult"]),
		"body_taken_mult": body_taken * float(wear["taken_mult"]),
		"net_mult": net_mult,
		"speed_mult": clampf(1.0 - GearItems.SPEED_PER_KG * dm, GearItems.SPEED_MIN, GearItems.SPEED_MAX),
		"accel_mult": clampf(1.0 - GearItems.ACCEL_PER_KG * dm, GearItems.ACCEL_MIN, GearItems.ACCEL_MAX),
		"regen_mult": clampf(1.0 - GearItems.REGEN_PER_KG * dm, GearItems.REGEN_MIN, GearItems.REGEN_MAX),
		"tiers": tiers,
	}


func _apply_gear_slots(slots: Dictionary, condition: float) -> void:
	var kind := gladiator_class
	var fx := gear_slot_effects(kind, slots, condition)
	gear_slots = slots.duplicate(true)
	gear_effects = fx
	damage_multiplier *= float(fx["weapon_mult"])
	weapon_mass_kg *= float(fx["weapon_mass_mult"])
	gear_reach_mult = float(fx["reach_mult"])
	reach *= gear_reach_mult
	block_strength = clampf(block_strength * float(fx["block_mult"]), 0.20, 0.96)
	block_strength_low = clampf(block_strength_low * float(fx["block_mult"]), 0.20, 0.96)
	high_taken_scale *= float(fx["high_taken_mult"])
	low_taken_scale *= float(fx["low_taken_mult"])
	taken_scale *= float(fx["body_taken_mult"])
	net_hold_mult = float(fx["net_mult"])
	gear_mass_kg = maxf(0.0, gear_mass_kg + float(fx["mass_delta_kg"]) - GearItems.base_mass(kind, "weapon") * (float(fx["weapon_mass_mult"]) - 1.0))
	speed *= float(fx["speed_mult"])
	move_speed = speed
	acceleration *= float(fx["accel_mult"])
	stamina_regen_scale *= float(fx["regen_mult"])
	var tiers: Dictionary = fx["tiers"]
	set_slot_tiers(
		int(tiers.get("helmet", STANDARD_GEAR_TIER)),
		int(tiers.get("armour", STANDARD_GEAR_TIER)),
		int(tiers.get("limbs", STANDARD_GEAR_TIER)),
		int(tiers.get("shield", STANDARD_GEAR_TIER)),
		int(tiers.get("weapon", STANDARD_GEAR_TIER)))


## Sprint 2B: the net that holds a tangled fighter is the opponent's net, so
## its hold depends on the opponent's equipped net (1.0 for a Standard net).
func _net_holder_mult() -> float:
	if opponent != null and is_instance_valid(opponent):
		return opponent.net_hold_mult
	return 1.0


func _tangle_step_slow() -> float:
	return 1.0 + (TANGLE_STEP_SLOW - 1.0) * _net_holder_mult()


func _tangle_block_mult() -> float:
	return clampf(1.0 - (1.0 - TANGLE_BLOCK_MULT) * _net_holder_mult(), 0.05, 1.0)


## Part of a high attack that gets through a matching high block.
func attack_shield_pierce(kind: AttackKind) -> float:
	var spec := attack_spec(kind)
	if spec.has("shield_pierce"):
		return float(spec["shield_pierce"])
	var weapon_id: String = str(spec.get("weapon", LOADOUTS[gladiator_class]["primary_weapon"]))
	var weapon_pierce: float = float(WEAPONS[weapon_id].get("shield_pierce", 0.0))
	return weapon_pierce if kind == AttackKind.HIGH else 0.0


## This type's signature move (see CLASS_SIGNATURE).
func signature_kind() -> Signature:
	return CLASS_SIGNATURE[gladiator_class]


## Per-type controls (per-type 5-button layout).
## Rooted in Layer 2 equipment: the heavy scutum types (shield_action shields:
## Murmillo, Secutor, Provocator) carry a tall, heavy shield plus armour, so a
## roll is unrealistic for them. Light / nimble types keep the roll.
func uses_heavy_scutum() -> bool:
	var shield: Dictionary = SHIELDS[LOADOUTS[gladiator_class]["shield"]]
	return bool(shield.get("shield_action", false))


## False for the heavy scutum types, true for Retiarius, Thraex, Hoplomachus.
func can_roll() -> bool:
	return not uses_heavy_scutum()


## True: separate BLOCK HIGH / BLOCK LOW. False: one PARRY / BLOCK button.
func uses_split_block() -> bool:
	return uses_heavy_scutum()


## Name of this type's signature move on its touch button.
func signature_label() -> String:
	match gladiator_class:
		GladiatorClass.RETIARIUS:
			return "NET"
		GladiatorClass.SECUTOR:
			return "PURSUIT"
		GladiatorClass.THRAEX:
			return "CURVED CUT"
		GladiatorClass.HOPLOMACHUS:
			return "SPEAR THRUST"
		GladiatorClass.PROVOCATOR:
			return "SHIELD BASH"
		_:
			return "SHIELD PRESS"  # Job 93 R3: murmillo shield press


## Name of the single defense button of a light / nimble type.
func defense_label() -> String:
	if gladiator_class == GladiatorClass.RETIARIUS:
		return "PARRY"
	return "BLOCK"


## Does a raised guard meet an incoming blow of this height?
## Heavy scutum types must match the height (BLOCK HIGH vs BLOCK LOW).
## Light / nimble types have one defense button, so their guard meets both
## heights, using their real block_strength_for(kind).
func _guard_meets(kind: AttackKind) -> bool:
	if not uses_split_block():
		return true
	return block_height == kind


func reset(start_x: float, start_facing: int) -> void:
	health = max_health
	stamina = max_stamina
	position.x = start_x
	facing = start_facing
	scale.x = facing
	move_input = 0.0
	wants_block = false
	block_height = AttackKind.HIGH
	_knockback = 0.0
	_flash = 0.0
	_spark_time = 0.0
	_regen_delay = 0.0
	_stepping = false
	_step_pause = 0.0
	_step_released = false
	_pace = 0.0
	_signature_cooldown = 0.0
	_tangle = 0.0
	_net_hits_left = 0
	_net_cut_timer = 0.0
	_net_cut_anim = 0.0
	_net_break_fx = 0.0
	_net_flying = false
	_net_caught = false
	_net_retracting = false
	_net_retract_time = 0.0
	_disarm_timer = 0.0
	_disarmed_weapon = ""
	last_net_caught_arm = false
	victory_pose = false
	appeal_pose = false
	stat_damage_dealt = 0.0
	stat_blocks = 0
	stat_attacks = 0
	stat_high_hits = 0
	stat_low_hits = 0
	stat_parries = 0
	stat_disarms = 0
	stat_lunges = 0
	stat_special_hits = 0
	last_killing_blow_was_special = false
	_block_age = 0.0
	_bout_fatigue = 0.0
	_breathe_time = 0.0
	_walk_anim_phase = 0.0
	_walk_anim_dir = float(facing)
	_walk_stalled_time = 0.0
	_hitstop_timer = 0.0
	_hitstop_shake_amp = 0.0
	_attack_extra_recovery = 0.0
	_attack_outcome = ""
	_counter_window_timer = 0.0
	_attack_is_counter = false
	_enter_state(State.IDLE)


# ---------------------------------------------------------------------------
# Actions a controller can ask for
# ---------------------------------------------------------------------------

## The two normal attacks of this type (job 20), sourced from LOADOUTS + WEAPONS.
func attack_spec(kind: AttackKind) -> Dictionary:
	var attacks: Array = LOADOUTS[gladiator_class]["attacks"]
	return attacks[0] if kind == AttackKind.HIGH else attacks[1]


## Weapon dictionary for this attack slot.
func attack_weapon(kind: AttackKind) -> Dictionary:
	var spec := attack_spec(kind)
	var weapon_id: String = str(spec.get("weapon", LOADOUTS[gladiator_class]["primary_weapon"]))
	return WEAPONS[weapon_id]


## Short uppercase label for the attack button of this slot.
func attack_label(kind: AttackKind) -> String:
	return str(attack_spec(kind)["label"])


## Reach of this slot's weapon, in pixels.
func attack_reach(kind: AttackKind) -> float:
	var spec := attack_spec(kind)
	var base_r := float(spec["reach"]) if spec.has("reach") else float(attack_weapon(kind)["reach"])
	var height_bonus := (height_cm - HEIGHT_MEAN_CM) * HEIGHT_REACH_PX_PER_CM
	return maxf(60.0, base_r * gear_reach_mult + height_bonus)


## How this slot's attack moves: THRUST or SWING.
func attack_style(kind: AttackKind = AttackKind.HIGH) -> AttackStyle:
	var spec := attack_spec(kind)
	if spec.has("style"):
		return spec["style"]
	return attack_weapon(kind)["style"]


## Damage multiplier for this slot's attack (slot override, else weapon table).
func attack_damage_scale(kind: AttackKind) -> float:
	var spec := attack_spec(kind)
	if spec.has("damage_scale"):
		return float(spec["damage_scale"])
	return float(attack_weapon(kind)["damage_scale"])


## Seconds needed to swing the arm and weapon through angle_rad, from rest.
func _swing_time(angle_rad: float, mass_kg: float = -1.0, length_m: float = -1.0) -> float:
	if mass_kg < 0.0:
		mass_kg = weapon_mass_kg
	if length_m < 0.0:
		length_m = weapon_length_m
	var inertia := ARM_MASS_KG * ARM_LENGTH_M * ARM_LENGTH_M / 3.0
	inertia += mass_kg * length_m * length_m / 3.0
	return SWING_PACE * sqrt(2.0 * angle_rad * inertia / (SWING_TORQUE_NM * strength))


## Seconds needed to drive the arm and weapon straight through distance_m, from rest.
func _thrust_time(distance_m: float, mass_kg: float = -1.0) -> float:
	if mass_kg < 0.0:
		mass_kg = weapon_mass_kg
	var mass := ARM_MASS_KG + mass_kg
	return sqrt(2.0 * distance_m * mass / (THRUST_FORCE_N * strength))


## Attack data for this fighter.
func attack_timing(kind: AttackKind) -> Dictionary:
	var data: Dictionary = ATTACKS[kind].duplicate()
	var spec := attack_spec(kind)
	var weapon := attack_weapon(kind)
	var weapon_id: String = str(spec.get("weapon", LOADOUTS[gladiator_class]["primary_weapon"]))
	var is_primary: bool = weapon_id == str(LOADOUTS[gladiator_class]["primary_weapon"])
	var default_mass: float = weapon_mass_kg if is_primary else float(weapon["mass_kg"])
	var default_length: float = weapon_length_m if is_primary else float(weapon["length_m"])
	var mass: float = float(spec.get("weapon_mass_kg", default_mass))
	var length: float = float(spec.get("weapon_length_m", default_length))
	var thrusting := attack_style(kind) == AttackStyle.THRUST
	var high_line := str(spec.get("height", "high" if kind == AttackKind.HIGH else "low")) == "high"
	if high_line:
		if thrusting:
			data["pullback"] = _thrust_time(THRUST_HIGH_PULLBACK_M, mass)
			data["strike"] = _thrust_time(THRUST_HIGH_STRIKE_M, mass)
			data["recovery"] = _thrust_time(THRUST_HIGH_RETURN_M, mass)
		else:
			data["pullback"] = _swing_time(HIGH_PULLBACK, mass, length)
			data["strike"] = _swing_time(HIGH_STRIKE, mass, length)
			data["recovery"] = _swing_time(HIGH_RETURN, mass, length)
	else:
		if thrusting:
			data["pullback"] = _thrust_time(THRUST_LOW_PULLBACK_M, mass)
			data["strike"] = _thrust_time(THRUST_LOW_STRIKE_M, mass)
			data["recovery"] = _thrust_time(THRUST_LOW_RETURN_M, mass)
		else:
			data["pullback"] = _swing_time(LOW_PULLBACK, mass, length)
			data["strike"] = _swing_time(LOW_STRIKE, mass, length)
			data["recovery"] = _swing_time(LOW_RETURN, mass, length)
	var snap_scale := 1.0 / sqrt(clampf(speed_stat, 0.65, 1.55))  ## ASSUMED Speed/Explosiveness swing snap
	# Job 96 review: the extra LOW pull-back multiplier is removed. LOW is the lighter
	# blow (9 damage vs 14 for HIGH); LOW already winds up longer only because its
	# drawn swing arc is larger (LOW_PULLBACK 133 deg vs HIGH_PULLBACK 48 deg).
	data["pullback"] = float(data["pullback"]) * snap_scale
	data["strike"] = float(data["strike"]) * snap_scale
	data["style"] = AttackStyle.THRUST if thrusting else AttackStyle.SWING
	data["windup"] = float(data["pullback"]) + float(data["strike"])
	data["recovery"] = (float(data["recovery"]) * snap_scale) / skill
	data["stamina"] = action_cost(data["stamina"])
	data["weapon_mass_kg"] = mass
	return data


## Job 96 Part 1: live timing for the active attack, including counter pull-back
## skip and outcome-driven body-balance recovery (whiff / blocked rebound).
func current_attack_timing() -> Dictionary:
	var data: Dictionary = attack_timing(_current_attack)
	if state == State.ATTACK:
		if _attack_is_counter:
			data["pullback"] = float(data["pullback"]) * COUNTER_PULLBACK_MULT
			data["windup"] = float(data["pullback"]) + float(data["strike"])
		data["recovery"] = float(data["recovery"]) + _attack_extra_recovery
	return data


func _balance_recovery_extra(w_mass: float, base_s: float) -> float:
	var mass_factor := clampf(total_mass_kg() / REFERENCE_TOTAL_MASS_KG, 0.72, 1.35)
	var weapon_factor := clampf(1.0 + (w_mass - 1.2) * WHIFF_WEAPON_MASS_SLOPE, 0.85, 1.35)
	return (base_s * mass_factor * weapon_factor) / clampf(skill, 0.70, 1.55)


func _apply_whiff_recovery(w_mass: float, scale: float = 1.0) -> void:
	if _attack_outcome != "":
		return
	_attack_outcome = "whiff"
	_attack_extra_recovery = _balance_recovery_extra(w_mass, WHIFF_BALANCE_BASE_S) * scale


## Scales rebound by how much of the blow the defender's guard actually stopped
## and the shield's physical mass, so heavy scutum blocks arrest blows solidly
## while light parmula / no-shield deflections produce a smaller rebound.
func _apply_block_rebound_recovery(defender: Fighter, eff_block: float, w_mass: float, scale: float = 1.0) -> void:
	_attack_outcome = "blocked"
	var stop_frac := clampf(eff_block, 0.0, 1.0)
	var shield_kg := defender.shield_mass_kg() if defender != null else 0.0
	var shield_firm := clampf(0.48 + shield_kg / 12.0, 0.48, 1.00)
	var thrust_mod := THRUST_REBOUND_SCALE if (state == State.ATTACK and attack_style(_current_attack) == AttackStyle.THRUST) else 1.0
	_attack_extra_recovery = _balance_recovery_extra(w_mass, BLOCK_REBOUND_BASE_S) * stop_frac * shield_firm * thrust_mod * scale


func _grant_counter_window() -> void:
	_counter_window_timer = COUNTER_WINDOW_S


func has_counter_window() -> bool:
	return _counter_window_timer > 0.0


func attack_outcome() -> String:
	return _attack_outcome


func is_in_punish_recovery() -> bool:
	if _attack_extra_recovery <= 0.01:
		return false
	if state == State.ATTACK:
		var data := current_attack_timing()
		return _state_time >= float(data["windup"]) + float(data["active"])
	if state == State.SPECIAL:
		return recovery_time_left() > 0.0
	return false


func recovery_time_left() -> float:
	if state == State.ATTACK:
		var data := current_attack_timing()
		var active_end := float(data["windup"]) + float(data["active"])
		if _state_time < active_end:
			return 0.0
		return maxf(active_end + float(data["recovery"]) - _state_time, 0.0)
	if state == State.SPECIAL:
		var sig := signature_kind()
		var active_end := 0.0
		var total := 0.0
		match sig:
			Signature.CHARGE:
				active_end = CHARGE_WINDUP + _charge_rush_time()
				total = active_end + CHARGE_RECOVERY / skill + _attack_extra_recovery
			Signature.NET:
				active_end = NET_WINDUP
				total = active_end + NET_RECOVERY / skill + _attack_extra_recovery
			Signature.CURVED_CUT:
				active_end = CUT_WINDUP + CUT_ACTIVE
				total = active_end + CUT_RECOVERY / skill + _attack_extra_recovery
			Signature.SPEAR_THRUST:
				active_end = THRUST_WINDUP + THRUST_ACTIVE
				total = active_end + THRUST_RECOVERY / skill + _attack_extra_recovery
			Signature.SHIELD_BASH:
				active_end = BASH_WINDUP + BASH_STEP
				total = active_end + BASH_RECOVERY / skill + _attack_extra_recovery
		if _state_time < active_end:
			return 0.0
		return maxf(total - _state_time, 0.0)
	return 0.0


func try_attack(kind: AttackKind) -> bool:
	if is_tangled():
		# Sprint 1: any attack button strikes / cuts the net instead of the opponent.
		return try_cut_net()
	if _weapon_locked(_slot_weapon_id(kind)):
		return false
	if not _can_act():
		return false
	var cost: float = attack_timing(kind)["stamina"]
	if stamina < cost:
		return false
	_spend_stamina(cost)
	_current_attack = kind
	_attack_has_hit = false
	_miss_reported = false
	_attack_extra_recovery = 0.0
	_attack_outcome = ""
	_attack_is_counter = _counter_window_timer > 0.0
	_counter_window_timer = 0.0
	_enter_state(State.ATTACK)
	stat_attacks += 1
	attack_started.emit(kind)
	return true


func try_signature() -> bool:
	if is_tangled():
		return try_cut_net()
	if signature_kind() == Signature.SPEAR_THRUST and _weapon_locked("hasta"):
		return false
	if not _can_act():
		return false
	if _signature_cooldown > 0.0 or stamina < action_cost(SIGNATURE_COST):
		return false
	_spend_stamina(action_cost(SIGNATURE_COST))
	_signature_cooldown = SIGNATURE_COOLDOWN / clampf(speed_stat, 0.75, 1.45)
	_special_connected = false
	_special_miss_reported = false
	_attack_extra_recovery = 0.0
	_attack_outcome = ""
	_attack_is_counter = false
	_counter_window_timer = 0.0
	_enter_state(State.SPECIAL)
	attack_started.emit(_current_attack)
	return true


func change_attack_to_signature() -> bool:
	if state != State.ATTACK or is_tangled():
		return false
	if _signature_cooldown > 0.0:
		return false
	var paid: float = float(attack_timing(_current_attack)["stamina"])
	var extra := maxf(action_cost(SIGNATURE_COST) - paid, 0.0)
	if stamina < extra:
		return false
	_spend_stamina(extra)
	_signature_cooldown = SIGNATURE_COOLDOWN
	_special_connected = false
	_special_miss_reported = false
	_attack_extra_recovery = 0.0
	_attack_outcome = ""
	_attack_is_counter = false
	_enter_state(State.SPECIAL)
	return true


## Job 93 R6: a quick BACK STEP on the feet, always away from the opponent.
## direction is kept for the callers but no longer chooses the direction.
const WALL_BACK_STEP_MARGIN := 12.0  ## ASSUMED (Job 95 P4): pinned to wall behind fighter

func is_backed_to_wall() -> bool:
	var back_dir := -float(facing)
	return (back_dir < 0.0 and position.x <= arena_left + WALL_BACK_STEP_MARGIN) \
		or (back_dir > 0.0 and position.x >= arena_right - WALL_BACK_STEP_MARGIN)

func try_dodge(_direction: float) -> bool:
	if not can_roll():
		return false
	if is_backed_to_wall():
		return false
	if not _can_act() or stamina < action_cost(BACK_STEP_COST):
		return false
	_spend_stamina(action_cost(BACK_STEP_COST))
	_dodge_direction = -float(facing)
	_dodge_scale_now = dodge_scale * clampf(0.85 + 0.15 * speed_stat, 0.75, 1.25)
	stat_lunges += 1
	_enter_state(State.DODGE)
	return true


# ---------------------------------------------------------------------------
# Questions other scripts can ask
# ---------------------------------------------------------------------------

func is_dead() -> bool:
	return state == State.DEAD

func is_attacking() -> bool:
	return state == State.ATTACK

func current_attack() -> AttackKind:
	return _current_attack

func is_blocking() -> bool:
	return state == State.BLOCK

## Job 93 R6: the BACK STEP avoids hits only during its first 0.22 s (ASSUMED).
func is_evading() -> bool:
	return state == State.DODGE and _state_time <= BACK_STEP_INVULN


## Job 93 R2: a tall scutum (shield_action shields) is the shield a curved blade reaches behind.
func has_tall_scutum() -> bool:
	return uses_heavy_scutum()


func shield_mass_kg() -> float:
	return float(SHIELDS[LOADOUTS[gladiator_class]["shield"]]["mass_kg"])


## Job 93 R4: true while this fighter is in the strike or the recovery of an attack
## or a strike signature, so the weapon arm is out and a net can snag it.
func is_in_strike_or_recovery() -> bool:
	if state == State.ATTACK:
		var data: Dictionary = attack_timing(_current_attack)
		return _state_time >= float(data["pullback"])
	if state == State.SPECIAL:
		match signature_kind():
			Signature.CURVED_CUT:
				return _state_time >= CUT_WINDUP * 0.5
			Signature.SPEAR_THRUST:
				return _state_time >= THRUST_WINDUP * 0.5
			_:
				return false
	return false


## Job 93 R7: weapon id of the attack slot, or of the signature.
func _slot_weapon_id(kind: AttackKind) -> String:
	var spec := attack_spec(kind)
	return str(spec.get("weapon", LOADOUTS[gladiator_class]["primary_weapon"]))


func is_disarmed() -> bool:
	return _disarm_timer > 0.0


func _weapon_locked(weapon_id: String) -> bool:
	return _disarm_timer > 0.0 and weapon_id == _disarmed_weapon


## True if this fighter carries a shield and a sword/dagger, so a timed parry can
## knock a long weapon aside (R7). The retiarius has no shield.
func can_disarm_by_parry() -> bool:
	return shield_mass_kg() > 0.0


func is_tangled() -> bool:
	return _tangle > 0.0 and _net_hits_left > 0


## Sprint 1: cuts still needed to break free (0 when not tangled).
func net_hits_left() -> int:
	return _net_hits_left if is_tangled() else 0


## Sprint 1: strike / cut the net once. Needs a free stance (not hurt, rolling
## or mid-swing), the short cut recovery to be over, and enough stamina.
## Returns true when the cut counted.
func try_cut_net() -> bool:
	if not is_tangled() or not _can_act() or _net_cut_timer > 0.0:
		return false
	var cost := action_cost(NET_CUT_STAMINA)
	if stamina < cost:
		return false
	_spend_stamina(cost)
	_net_cut_timer = NET_CUT_RECOVERY
	_net_cut_anim = NET_CUT_RECOVERY
	_net_hits_left -= 1
	attack_started.emit(_current_attack)
	if _net_hits_left <= 0:
		_net_hits_left = 0
		_tangle = 0.0
		_net_break_fx = 0.45
		net_cut.emit(0)
		net_broken.emit()
	else:
		net_cut.emit(_net_hits_left)
	return true

func is_using_signature() -> bool:
	return state == State.SPECIAL

func signature_cooldown_left() -> float:
	return _signature_cooldown

func net_is_flying() -> bool:
	return _net_flying

func is_exhausted() -> bool:
	return stamina <= 0.0

func distance_to_fighter(other: Fighter) -> float:
	return absf(other.position.x - position.x)


# ---------------------------------------------------------------------------
# Main loop: runs 60 times per second
# ---------------------------------------------------------------------------

## Job 86: triggers a brief impact freeze so clean hits and heavy blocks feel physical.
func trigger_hitstop(duration: float, shake_px: float = 0.0) -> void:
	_hitstop_timer = maxf(_hitstop_timer, duration)
	_hitstop_shake_amp = maxf(_hitstop_shake_amp, shake_px)


func hitstop_remaining() -> float:
	return _hitstop_timer


func _physics_process(delta: float) -> void:
	if _get_up_timer > 0.0:
		_get_up_timer = maxf(_get_up_timer - delta, 0.0)
		queue_redraw()
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(_hitstop_timer - delta, 0.0)
		if _hitstop_timer <= 0.0:
			_hitstop_shake_amp = 0.0
		queue_redraw()
		return
	var _walk_prev_x := position.x
	_state_time += delta
	_breathe_time += delta
	if state == State.WALK:
		if absf(move_input) > 0.05:
			_walk_anim_dir = signf(move_input)
		elif absf(_step_dir) > 0.05:
			_walk_anim_dir = signf(_step_dir)
	else:
		_walk_anim_phase = 0.0
	_block_age = (_block_age + delta) if state == State.BLOCK else 0.0
	_flash = maxf(_flash - delta, 0.0)
	_spark_time = maxf(_spark_time - delta, 0.0)

	_signature_cooldown = maxf(_signature_cooldown - delta, 0.0)
	_disarm_timer = maxf(_disarm_timer - delta, 0.0)
	_counter_window_timer = maxf(_counter_window_timer - delta, 0.0)
	# Sprint 1: the net no longer falls off by itself; it holds until cut 3 times
	# (or the bout is reset / a fighter falls).
	_net_cut_timer = maxf(_net_cut_timer - delta, 0.0)
	_net_cut_anim = maxf(_net_cut_anim - delta, 0.0)
	_net_break_fx = maxf(_net_break_fx - delta, 0.0)
	if _tangle > 0.0 and (state == State.DEAD or (opponent != null and opponent.is_dead())):
		_tangle = 0.0
		_net_hits_left = 0
	if _net_flying:
		_update_net(delta)
	_update_net_return(delta)

	if state != State.DEAD:
		_update_stamina(delta)
		match state:
			State.IDLE, State.WALK:
				_update_walking(delta)
			State.BLOCK:
				if not wants_block:
					_enter_state(State.IDLE)
			State.ATTACK:
				_update_attack(delta)
			State.SPECIAL:
				_update_signature(delta)
			State.DODGE:
				position.x += _dodge_direction * BACK_STEP_SPEED * _dodge_scale_now * delta
				var hit_wall := (_dodge_direction < 0.0 and position.x <= arena_left) \
					or (_dodge_direction > 0.0 and position.x >= arena_right)
				if _state_time >= BACK_STEP_TIME or (hit_wall and _state_time >= BACK_STEP_INVULN):
					_enter_state(State.IDLE)
			State.HURT:
				if _state_time >= _hurt_duration:
					_enter_state(State.IDLE)

		position.x += _knockback * delta
		_knockback = move_toward(_knockback, 0.0, KNOCKBACK_DECEL * delta)

		_keep_apart_from_opponent()
		_face_opponent()

	position.x = clampf(position.x, arena_left, arena_right)
	enforce_max_separation()
	if state == State.WALK:
		# Job 97: pause walk cycle when blocked against wall/opponent so feet don't slide in place.
		if absf(position.x - _walk_prev_x) < 0.001 and absf(move_input) > 0.1:
			_walk_stalled_time += delta
		else:
			_walk_stalled_time = 0.0
		if _walk_stalled_time < 0.12:
			_walk_anim_phase = fmod(_walk_anim_phase + delta * WALK_CYCLE_HZ, 1.0)
	queue_redraw()


func _update_walking(delta: float) -> void:
	if wants_block:
		_stepping = false
		_step_pause = 0.0
		_pace = 0.0
		_enter_state(State.BLOCK)
		return
	var wanted := signf(move_input) if absf(move_input) > 0.1 else 0.0
	_step_pause = maxf(_step_pause - delta, 0.0)
	if _step_pause < 0.0001:
		_step_pause = 0.0

	if _stepping:
		if wanted != 0.0 and wanted != _step_dir:
			_pace = 0.0
			_start_step(wanted)
		elif wanted == 0.0:
			_step_released = true
		_advance_step(delta)
	elif wanted != 0.0 and (wanted != _step_dir or _step_pause <= 0.0 or _step_released):
		_start_step(wanted)
		_advance_step(delta)

	if _stepping or wanted != 0.0:
		if state != State.WALK:
			_enter_state(State.WALK)
			# Start the first walking frame in the correct direction.
			_walk_anim_dir = wanted if wanted != 0.0 else signf(_step_dir)
	elif state != State.IDLE:
		_enter_state(State.IDLE)
	if wanted == 0.0 and not _stepping:
		_pace = 0.0


func _advance_step(delta: float) -> void:
	_step_time += delta
	var t := clampf(_step_time / _step_duration, 0.0, 1.0)
	var eased := t * t * (3.0 - 2.0 * t)
	position.x += _step_dir * _step_distance * (eased - _step_done)
	_step_done = eased
	if t >= 1.0:
		_stepping = false
		_step_pause = STEP_BACK_PAUSE if _step_back else STEP_FORWARD_PAUSE
		if absf(position.x - _step_start_x) > 0.5:
			_spend_stamina(STEP_STAMINA_COST * gear_fatigue())
		_pace += _build_rate() * (1.0 - _pace)


func _start_step(direction: float) -> void:
	_stepping = true
	_step_dir = direction
	_step_back = direction != float(facing)
	_step_time = 0.0
	_step_done = 0.0
	_step_released = false
	_step_start_x = position.x
	if direction != _chain_dir:
		_pace = 0.0
	_chain_dir = direction
	_step_pace = lerpf(STEP_START_PACE, 1.0, _pace)
	var cur_speed := effective_walk_speed()
	if is_exhausted():
		cur_speed *= 0.6
	if _step_back:
		_step_duration = STEP_BACK_TIME
		_step_distance = cur_speed * STEP_BACK_SPEEDUP * STEP_BACK_LENGTH * back_step_scale * _step_pace
	else:
		_step_duration = STEP_FORWARD_TIME
		_step_distance = cur_speed * STEP_FORWARD_LENGTH * forward_step_scale * _step_pace
	if is_tangled():
		_step_duration *= _tangle_step_slow()


func _update_signature(delta: float) -> void:
	match signature_kind():
		Signature.CHARGE:
			var rush_end := CHARGE_WINDUP + _charge_rush_time()
			if _state_time >= CHARGE_WINDUP and _state_time < rush_end:
				position.x += facing * CHARGE_SPEED * delta
				if not _special_connected:
					_try_charge_hit()
			elif _state_time >= rush_end:
				_report_special_miss_if_needed()
			if _state_time >= rush_end + CHARGE_RECOVERY / skill + _attack_extra_recovery:
				_enter_state(State.IDLE)
		Signature.NET:
			if _state_time >= NET_WINDUP and not _special_connected:
				_special_connected = true
				_throw_net()
			if _state_time >= NET_WINDUP + NET_RECOVERY / skill + _attack_extra_recovery:
				_enter_state(State.IDLE)
		Signature.CURVED_CUT:
			# Job 93 R2: the curved cut goes round a tall scutum only.
			var round_tall := opponent != null and opponent.has_tall_scutum()
			_update_strike_signature(CUT_WINDUP, CUT_ACTIVE, CUT_RECOVERY,
				reach, CUT_DAMAGE, round_tall, false)
		Signature.SPEAR_THRUST:
			_update_strike_signature(THRUST_WINDUP, THRUST_ACTIVE, THRUST_RECOVERY,
				reach + THRUST_EXTRA_REACH, THRUST_DAMAGE, false, true)
		Signature.SHIELD_BASH:
			var step_end := BASH_WINDUP + BASH_STEP
			if _state_time >= BASH_WINDUP and _state_time < step_end:
				position.x += facing * BASH_SPEED * delta
				if not _special_connected:
					_try_bash_hit()
			elif _state_time >= step_end:
				_report_special_miss_if_needed()
			if _state_time >= step_end + BASH_RECOVERY / skill + _attack_extra_recovery:
				_enter_state(State.IDLE)


func _charge_rush_time() -> float:
	if gladiator_class == GladiatorClass.SECUTOR:
		return PURSUIT_RUSH
	return PRESS_RUSH  # Job 93 R3: murmillo SHIELD PRESS is a shorter rush


func _update_strike_signature(windup: float, active: float, recovery: float,
		strike_reach: float, damage: float, is_around_shield: bool, is_thrust: bool = false) -> void:
	if _state_time >= windup and _state_time < windup + active and not _special_connected:
		if opponent != null and not opponent.is_dead():
			var in_front := signf(opponent.position.x - position.x) == float(facing)
			if in_front and distance_to_fighter(opponent) <= strike_reach:
				_special_connected = true
				if opponent.receive_signature_strike(self, damage * damage_multiplier, is_around_shield, is_thrust) == "dodged":
					_report_special_dodge()

	elif _state_time >= windup + active:
		_report_special_miss_if_needed()
	if _state_time >= windup + active + recovery / skill + _attack_extra_recovery:
		_enter_state(State.IDLE)


func _report_special_dodge() -> void:
	if not _special_miss_reported:
		_special_miss_reported = true
		_apply_whiff_recovery(weapon_mass_kg, SIG_BALANCE_SCALE)
		attack_missed.emit()


## Job 25: a signature rush or strike that touched nobody counts as a miss.
func _report_special_miss_if_needed() -> void:
	if not _special_connected and not _special_miss_reported:
		_special_miss_reported = true
		_apply_whiff_recovery(weapon_mass_kg, SIG_BALANCE_SCALE)
		attack_missed.emit()


## Effective block strength for a given height, accounting for exhaustion and net tangle.
func _effective_block_strength(kind: AttackKind) -> float:
	var s := block_strength_for(kind)
	if is_exhausted():
		s *= 0.5
	if is_tangled():
		s *= _tangle_block_mult()
	return s


func receive_signature_strike(attacker: Fighter, damage: float, is_around_shield: bool, is_thrust: bool = false) -> String:
	if is_evading() or state == State.DEAD:
		return "dodged"
	var push_direction := signf(position.x - attacker.position.x)
	var hit_from_front := signf(attacker.position.x - position.x) == float(facing)
	_spark_position = Vector2(22.0, -125.0)
	_spark_time = 0.15
	if state == State.BLOCK and hit_from_front and _guard_meets(AttackKind.HIGH):
		var eff_block := _effective_block_strength(AttackKind.HIGH)
		var taken := damage * (1.0 - eff_block) * taken_scale
		if is_around_shield:
			taken = maxf(taken, damage * CUT_BLOCKED_PART * taken_scale)
		_take_damage(taken)
		_spend_stamina(action_cost(BLOCK_STAMINA_COST))
		_spark_was_blocked = true
		_knockback = _knockback_with_extra_px(160.0, _spear_pushback_px(attacker, true, true), push_direction, attacker)
		if is_exhausted() and not is_dead():
			_hurt_duration = GUARD_BREAK_TIME
			_enter_state(State.HURT)
		elif not is_dead():
			_grant_counter_window()
		if attacker != null:
			attacker._apply_block_rebound_recovery(self, eff_block, attacker.weapon_mass_kg, SIG_BALANCE_SCALE)
		got_hit.emit("blocked")
		stat_blocks += 1
		return "blocked"
	_spark_was_blocked = false
	_flash = FLASH_TIME
	_knockback = _knockback_with_extra_px(280.0, _spear_pushback_px(attacker, false, true), push_direction, attacker)
	got_hit.emit("hit")
	var sig_scaeva := (1.0 + SCAEVA_HIT_EDGE) if attacker.has_scaeva_edge_against(self) else 1.0
	var dealt_sig := damage * attacker._strength_damage_mult() * attacker._skill_precision_mult() * sig_scaeva * _armour_scale(AttackKind.HIGH, is_thrust) * _toughness_damage_mult()
	_take_damage(dealt_sig)
	attacker.stat_special_hits += 1
	if is_dead():
		attacker.last_killing_blow_was_special = true
	trigger_hitstop(HITSTOP_CLEAN_HIT, 3.5)
	if attacker != null:
		attacker.trigger_hitstop(HITSTOP_CLEAN_HIT, 0.0)
	_report_weapon_hit(push_direction, _spark_position, dealt_sig)
	if not is_dead():
		_hurt_duration = HURT_TIME
		_enter_state(State.HURT)
	return "hit"


func _try_bash_hit() -> void:
	if opponent == null or opponent.is_dead():
		return
	var in_front := signf(opponent.position.x - position.x) == float(facing)
	if in_front and distance_to_fighter(opponent) <= MIN_GAP + BASH_REACH + 6.0:
		_special_connected = true
		if opponent.receive_bash(self, BASH_DAMAGE * damage_multiplier) == "dodged":
			_report_special_dodge()


func receive_bash(attacker: Fighter, damage: float) -> String:
	return receive_shield_strike(attacker, damage)


## Job 93 R3: shared shield-strike rule for SHIELD PRESS (murmillo) and SHIELD BASH
## (provocator). The strike pushes the defender and drains guard stamina in
## proportion to the attacker's shield mass x strength versus the defender's
## total mass. A tall scutum held high mostly gets pushed; a defender with no
## shield staggers longer. All numbers ASSUMED.
func shield_strike_ratio(attacker: Fighter) -> float:
	if attacker == null:
		return 1.0
	var raw := attacker.shield_mass_kg() * attacker.strength / maxf(total_mass_kg(), 1.0)
	return clampf(raw / SHIELD_STRIKE_REF, SHIELD_RATIO_MIN, SHIELD_RATIO_MAX)


func receive_shield_strike(attacker: Fighter, damage: float) -> String:
	if is_evading() or state == State.DEAD:
		return "dodged"
	var push_direction := signf(position.x - attacker.position.x)
	var hit_from_front := signf(attacker.position.x - position.x) == float(facing)
	_spark_position = Vector2(30.0, -105.0)
	_spark_time = 0.15
	var ratio := shield_strike_ratio(attacker)
	if state == State.BLOCK and hit_from_front and _guard_meets(AttackKind.HIGH):
		var eff_block := _effective_block_strength(AttackKind.HIGH)
		_take_damage(damage * (1.0 - eff_block) * taken_scale)
		_spend_stamina(action_cost(BLOCK_STAMINA_COST + SHIELD_GUARD_DRAIN * ratio))
		_spark_was_blocked = true
		_knockback = push_direction * SHIELD_PUSH_BLOCKED * ratio * _knockback_taken(attacker)
		if is_exhausted() and not is_dead():
			_hurt_duration = GUARD_BREAK_TIME
			_enter_state(State.HURT)
		elif not is_dead():
			_grant_counter_window()
		if attacker != null:
			attacker._apply_block_rebound_recovery(self, eff_block, attacker.shield_mass_kg() * 0.35 + attacker.weapon_mass_kg, SIG_BALANCE_SCALE)
		got_hit.emit("blocked")
		stat_blocks += 1
		return "blocked"
	_spark_was_blocked = false
	_flash = FLASH_TIME
	_knockback = push_direction * SHIELD_PUSH_OPEN * ratio * _knockback_taken(attacker)
	got_hit.emit("hit")
	_take_damage(damage * attacker._strength_damage_mult() * _armour_scale(AttackKind.HIGH, false))
	attacker.stat_special_hits += 1
	if is_dead():
		attacker.last_killing_blow_was_special = true
	if not is_dead():
		var stagger := NO_SHIELD_STAGGER if shield_mass_kg() <= 0.0 else 1.0
		_hurt_duration = HURT_TIME * _composure_stagger_mult() * stagger
		_enter_state(State.HURT)
	return "hit"


func _try_charge_hit() -> void:
	if opponent == null or opponent.is_dead():
		return
	var in_front := signf(opponent.position.x - position.x) == float(facing)
	if in_front and distance_to_fighter(opponent) <= MIN_GAP + CHARGE_REACH + 6.0:
		_special_connected = true
		var res := ""
		if gladiator_class == GladiatorClass.SECUTOR:
			res = opponent.receive_charge(self, CHARGE_DAMAGE * damage_multiplier)
		else:
			res = opponent.receive_shield_strike(self, CHARGE_DAMAGE * damage_multiplier)
		if res == "dodged":
			_report_special_dodge()


func receive_charge(attacker: Fighter, damage: float) -> String:
	if is_evading() or state == State.DEAD:
		return "dodged"
	var push_direction := signf(position.x - attacker.position.x)
	var hit_from_front := signf(attacker.position.x - position.x) == float(facing)
	_spark_position = Vector2(30.0, -105.0)
	_spark_time = 0.15
	if state == State.BLOCK and hit_from_front and _guard_meets(AttackKind.HIGH):
		var eff_block := _effective_block_strength(AttackKind.HIGH)
		_take_damage(damage * (1.0 - eff_block) * taken_scale)
		_spend_stamina(action_cost(BLOCK_STAMINA_COST))
		_spark_was_blocked = true
		_knockback = push_direction * 160.0 * _knockback_taken(attacker)
		if is_exhausted() and not is_dead():
			_hurt_duration = GUARD_BREAK_TIME
			_enter_state(State.HURT)
		elif not is_dead():
			_grant_counter_window()
		if attacker != null:
			attacker._apply_block_rebound_recovery(self, eff_block, attacker.shield_mass_kg() * 0.35 + attacker.weapon_mass_kg, SIG_BALANCE_SCALE)
		got_hit.emit("blocked")
		stat_blocks += 1
		return "blocked"
	_spark_was_blocked = false
	_flash = FLASH_TIME
	var push := PURSUIT_KNOCKBACK if attacker.gladiator_class == GladiatorClass.SECUTOR else CHARGE_KNOCKBACK
	_knockback = push_direction * push * _knockback_taken(attacker)
	got_hit.emit("hit")
	_take_damage(damage * attacker._strength_damage_mult() * _armour_scale(AttackKind.HIGH, false))
	attacker.stat_special_hits += 1
	if is_dead():
		attacker.last_killing_blow_was_special = true
	if not is_dead():
		_hurt_duration = HURT_TIME * _composure_stagger_mult()
		_enter_state(State.HURT)
	return "hit"


func _throw_net() -> void:
	_net_flying = true
	_net_caught = false
	_net_retracting = false
	_net_retract_time = 0.0
	_net_dir = float(facing)
	_net_x = position.x + _net_dir * 30.0
	_net_travelled = 0.0
	_net_missed = false


## World x of the hand/hip where the retiarius carries the net.
func _net_hand_x() -> float:
	return position.x - float(facing) * 22.0


## Start the purely visual pull-back from the net's last world x.
func _start_net_retract(from_x: float) -> void:
	_net_flying = false
	_net_caught = false
	_net_retracting = true
	_net_retract_time = 0.0
	_net_retract_from_x = from_x
	_net_x = from_x


## After the tangle ends, or while the net is being pulled back, move the
## drawn net toward the retiarius. Does not change combat state.
func _update_net_return(delta: float) -> void:
	if _net_caught:
		var held := opponent != null and opponent.is_tangled() and not opponent.is_dead()
		if not held:
			var from_x := _net_x
			if opponent != null:
				from_x = opponent.position.x
			_start_net_retract(from_x)
	if not _net_retracting:
		return
	_net_retract_time += delta
	var t := clampf(_net_retract_time / NET_RETRACT_DURATION, 0.0, 1.0)
	var eased := t * t * (3.0 - 2.0 * t)
	_net_x = lerpf(_net_retract_from_x, _net_hand_x(), eased)
	if t >= 1.0:
		_net_retracting = false
		_net_x = _net_hand_x()


func net_is_retracting() -> bool:
	return _net_retracting


func net_is_caught() -> bool:
	return _net_caught


func net_world_x() -> float:
	return _net_x


func _update_net(delta: float) -> void:
	var step := NET_SPEED * delta
	_net_x += _net_dir * step
	_net_travelled += step
	if opponent != null and not opponent.is_dead() and not _net_missed:
		var gap := absf(_net_x - opponent.position.x)
		var passed := (_net_x - opponent.position.x) * _net_dir > 0.0
		if gap <= 44.0 or (passed and gap <= 44.0 + step):
			var net_result := opponent.receive_net(self, NET_DAMAGE * damage_multiplier)
			if net_result == "tangled":
				net_landed.emit()
				_net_flying = false
				_net_caught = true
				_net_x = opponent.position.x
				return
			if net_result == "blocked":
				# Shield turned the net aside: pull it straight back.
				_start_net_retract(_net_x)
				return
			_net_missed = true
			attack_missed.emit()
	if _net_travelled >= NET_RANGE or _net_x < arena_left - 20.0 or _net_x > arena_right + 20.0:
		if not _net_missed and not _net_caught:
			_net_missed = true
			attack_missed.emit()
		_start_net_retract(_net_x)


func receive_net(attacker: Fighter, damage: float) -> String:
	if is_evading() or state == State.DEAD:
		return "dodged"
	var hit_from_front := attacker == null or signf(attacker.position.x - position.x) == float(facing)
	# A raised guard meets the thrown net. Either block height counts: the shield
	# is still between the net and the body (ASSUMED).
	if state == State.BLOCK and hit_from_front:
		_spark_position = Vector2(22.0, -125.0)
		_spark_time = 0.15
		_spark_was_blocked = true
		_spend_stamina(action_cost(BLOCK_STAMINA_COST))
		if is_exhausted() and not is_dead():
			_hurt_duration = GUARD_BREAK_TIME
			_enter_state(State.HURT)
		got_hit.emit("blocked")
		stat_blocks += 1
		return "blocked"
	_tangle = 1.0
	# Job 93 R4: caught mid-strike or in recovery, the weapon arm is tangled too:
	# the attack is stopped (below) and one extra cut is needed (4 instead of 3).
	last_net_caught_arm = is_in_strike_or_recovery()
	_net_hits_left = NET_ESCAPE_HITS_ARM if last_net_caught_arm else NET_ESCAPE_HITS
	_net_cut_timer = 0.0
	_flash = FLASH_TIME
	_take_damage(damage)
	if attacker != null:
		attacker.stat_special_hits += 1
		if is_dead():
			attacker.last_killing_blow_was_special = true
	if state == State.ATTACK or state == State.SPECIAL:
		_enter_state(State.IDLE)
	return "tangled"


func _update_attack(delta: float) -> void:
	var data: Dictionary = current_attack_timing()
	var active_start: float = data["windup"]
	var active_end: float = active_start + data["active"]

	if _state_time >= active_start and _state_time < active_end:
		position.x += facing * 90.0 * delta
		if not _attack_has_hit:
			var slot_scale := attack_damage_scale(_current_attack)
			_try_hit_opponent(data["damage"] * damage_multiplier * slot_scale)
	elif _state_time >= active_end and not _attack_has_hit and not _miss_reported:
		_miss_reported = true
		_apply_whiff_recovery(float(data.get("weapon_mass_kg", weapon_mass_kg)))
		attack_missed.emit()

	var total: float = active_end + float(attack_timing(_current_attack)["recovery"]) + _attack_extra_recovery
	if _state_time >= total:
		_enter_state(State.IDLE)


func _try_hit_opponent(damage: float) -> void:
	if opponent == null or opponent.is_dead():
		return
	var in_front := signf(opponent.position.x - position.x) == float(facing)
	var spec := attack_spec(_current_attack)
	if in_front and distance_to_fighter(opponent) <= attack_reach(_current_attack):
		_attack_has_hit = true
		var penalize: bool = bool(spec.get("close_penalty", true))
		if penalize and close_gap > 0.0 and distance_to_fighter(opponent) <= close_gap:
			damage *= close_scale
		damage *= _strength_damage_mult()
		var res := opponent.receive_hit(self, damage, _current_attack)
		if res == "hit":
			_attack_outcome = "hit"
			_attack_extra_recovery = 0.0
		elif res == "dodged" and not _miss_reported:
			_miss_reported = true
			var w_mass := float(attack_timing(_current_attack).get("weapon_mass_kg", weapon_mass_kg))
			_apply_whiff_recovery(w_mass)
			attack_missed.emit()


func receive_hit(attacker: Fighter, damage: float, kind: AttackKind) -> String:
	if is_evading() or state == State.DEAD:
		return "dodged"

	var push_direction := signf(position.x - attacker.position.x)
	var hit_from_front := signf(attacker.position.x - position.x) == float(facing)
	var spark_height := -125.0 if kind == AttackKind.HIGH else -50.0
	_spark_position = Vector2(22.0, spark_height)
	_spark_time = 0.15

	var right_height := _guard_meets(kind)
	if state == State.BLOCK and hit_from_front and right_height:
		# Job 54 (Skill) & Job 65 (Scaeva): Timed parry on a fresh block; scaeva disrupts right-hander timing.
		var eff_parry_win := parry_window() * (SCAEVA_PARRY_DISRUPT if (attacker != null and attacker.has_scaeva_edge_against(self)) else 1.0)
		if _block_age <= eff_parry_win and attacker != null:
			_spark_was_blocked = true
			_knockback = _knockback_with_extra_px(70.0, 0.0, push_direction, attacker)
			got_hit.emit("blocked")
			stat_blocks += 1
			stat_parries += 1
			_grant_counter_window()
			attacker._apply_parry_stagger()
			_try_parry_disarm(attacker, push_direction)
			trigger_hitstop(HITSTOP_BLOCK_HIT, 2.0)
			attacker.trigger_hitstop(HITSTOP_BLOCK_HIT, 0.0)
			return "parried"
		var eff_block := _effective_block_strength(kind)
		var taken := damage * (1.0 - eff_block) * taken_scale
		var pierce: float = attacker.attack_shield_pierce(attacker._current_attack)
		if kind == AttackKind.HIGH and pierce > 0.0:
			taken = maxf(taken, damage * pierce * taken_scale)
		_take_damage(taken)
		var guard_pressure := clampf(attacker.strength / REFERENCE_STRENGTH, 0.70, 1.55) if attacker != null else 1.0
		if attacker != null and attacker.has_scaeva_edge_against(self):
			guard_pressure *= (1.0 + SCAEVA_GUARD_EDGE)
		_spend_stamina(action_cost(BLOCK_STAMINA_COST * guard_pressure))
		_spark_was_blocked = true
		_knockback = _knockback_with_extra_px(160.0, _spear_pushback_px(attacker, true, false), push_direction, attacker)
		if is_exhausted() and not is_dead():
			_hurt_duration = GUARD_BREAK_TIME * _composure_stagger_mult()
			_enter_state(State.HURT)
		elif not is_dead():
			_grant_counter_window()
		if attacker != null:
			var atk_mass := float(attacker.attack_timing(kind).get("weapon_mass_kg", attacker.weapon_mass_kg))
			attacker._apply_block_rebound_recovery(self, eff_block, atk_mass)
		got_hit.emit("blocked")
		stat_blocks += 1
		trigger_hitstop(HITSTOP_BLOCK_HIT, 2.0)
		if attacker != null:
			attacker.trigger_hitstop(HITSTOP_BLOCK_HIT, 0.0)
		return "blocked"

	_spark_was_blocked = false
	_flash = FLASH_TIME
	_knockback = _knockback_with_extra_px(280.0, _spear_pushback_px(attacker, false, false), push_direction, attacker)
	got_hit.emit("hit")
	var is_thrust := attacker.attack_style(attacker._current_attack) == AttackStyle.THRUST
	var precision := attacker._skill_precision_mult() if attacker != null else 1.0
	if attacker != null and attacker.has_scaeva_edge_against(self):
		precision *= (1.0 + SCAEVA_HIT_EDGE)
	var dealt := damage * precision * _armour_scale(kind, is_thrust) * _toughness_damage_mult()
	_take_damage(dealt)
	if attacker != null:
		if kind == AttackKind.HIGH:
			attacker.stat_high_hits += 1
		else:
			attacker.stat_low_hits += 1
		if attacker.skill > attacker._base_class_skill:
			attacker.stamina = minf(attacker.max_stamina, attacker.stamina + SKILL_CLEAN_REFUND * (attacker.skill - attacker._base_class_skill))
		if is_dead():
			attacker.last_killing_blow_was_special = false
	trigger_hitstop(HITSTOP_CLEAN_HIT, 3.0)
	if attacker != null:
		attacker.trigger_hitstop(HITSTOP_CLEAN_HIT, 0.0)
	_report_weapon_hit(push_direction, _spark_position, dealt)
	if not is_dead():
		_hurt_duration = HURT_TIME * _composure_stagger_mult()
		_enter_state(State.HURT)
	return "hit"


# ---------------------------------------------------------------------------
# Small helpers
# ---------------------------------------------------------------------------

## Job 54: Shared walk speed driven truthfully by Speed/Explosiveness minus
## equipped armour/shield/weapon mass (px/s). Returns exact class baseline when
## speed_stat == 1.0 and standard class equipment mass is worn.
func effective_walk_speed() -> float:
	var equip_delta := (gear_mass_kg + weapon_mass_kg) - _base_class_equip_kg
	var mass_delta := (body_mass_kg - 80.0) * 0.45  ## ASSUMED modest body mass effect on footwork
	var raw := _base_class_speed * clampf(speed_stat, 0.65, 1.55) - equip_delta * WALK_GEAR_PENALTY_PER_KG - mass_delta
	return clampf(raw, 115.0, 390.0)


func parry_window() -> float:
	return PARRY_WINDOW_BASE * clampf(skill, 0.70, 1.55)


func _strength_damage_mult() -> float:
	return clampf(sqrt(strength / maxf(_base_class_strength, 0.5)), 0.75, 1.35)


func _skill_precision_mult() -> float:
	return clampf(1.0 + (skill - _base_class_skill) * SKILL_PRECISION_MULT, 0.85, 1.30)


func has_scaeva_edge_against(other: Fighter) -> bool:
	return is_left_handed and other != null and not other.is_left_handed


func _toughness_damage_mult() -> float:
	return clampf(1.0 - (toughness - 1.0) * TOUGHNESS_MITIGATION, 0.78, 1.22)


func _composure_stagger_mult() -> float:
	var tgh_mult := clampf(1.0 - (toughness - 1.0) * TOUGHNESS_STAGGER_RESIST, 0.80, 1.18)
	if health > max_health * LOW_HP_COMPOSURE_RATIO:
		return tgh_mult
	return clampf(tgh_mult * (1.0 - (bravery - 1.0) * 0.35), 0.65, 1.30)


## Job 93 R7: a timed parry by a shield-and-sword fighter against a thrust from a
## long weapon (trident, spear) can knock that weapon aside: the attacker cannot
## use it for DISARM_TIME and is pushed back. Hoplomachus still has SWORD.
func _try_parry_disarm(attacker: Fighter, push_direction: float) -> void:
	if attacker == null or not can_disarm_by_parry():
		return
	var wid := attacker._slot_weapon_id(attacker._current_attack)
	var w: Dictionary = WEAPONS[wid]
	if float(w.get("length_m", 0.0)) < 1.2:
		return  # only long weapons (hasta 2.0 m, trident 1.31 m)
	if attacker.attack_style(attacker._current_attack) != AttackStyle.THRUST:
		return
	if randf() >= DISARM_CHANCE * clampf(skill / maxf(attacker.skill, 0.5), 0.6, 1.5):
		return
	attacker._disarm_timer = DISARM_TIME
	attacker._disarmed_weapon = wid
	attacker._knockback = -push_direction * DISARM_STEP_BACK * REFERENCE_TOTAL_MASS_KG / attacker.total_mass_kg()
	stat_disarms += 1


func _apply_parry_stagger() -> void:
	if state != State.DEAD:
		_hurt_duration = PARRY_STAGGER_TIME
		_enter_state(State.HURT)


## Job 62: Per-bout attack variety and special-attack finisher summary.
func attack_variety_summary() -> Dictionary:
	var used: Array[String] = []
	if stat_high_hits > 0:
		used.append("high")
	if stat_low_hits > 0:
		used.append("low")
	if stat_parries > 0:
		used.append("parry")
	if stat_lunges > 0:
		used.append("lunge")
	if stat_special_hits > 0:
		used.append("special")
	return {
		"distinct_types": used.size(),
		"used_types": used,
		"high_hits": stat_high_hits,
		"low_hits": stat_low_hits,
		"parries": stat_parries,
		"lunges": stat_lunges,
		"special_hits": stat_special_hits,
		"special_finisher": last_killing_blow_was_special,
	}


## Job 59: Visible pixel-art character physique scale (anchored at feet).
## Reflects height_cm (vertical), weight_kg & strength (shoulder/torso breadth),
## and endurance (lean conditioning). Returns Vector2.ONE when inactive/baseline.
func physique_scale() -> Vector2:
	if not _physique_active:
		return Vector2.ONE
	var h_s := clampf(height_cm / HEIGHT_MEAN_CM, 0.90, 1.13)
	var str_rel := strength - _base_class_strength
	var end_rel := endurance - _base_class_endurance
	var w_s := clampf(1.0 + (body_mass_kg - WEIGHT_MEAN_KG) * 0.0055 + str_rel * 0.24 - end_rel * 0.08, 0.87, 1.18)
	return Vector2(w_s, h_s)


func _physique_fatigue_level() -> float:
	var stam_ratio := clampf(stamina / maxf(max_stamina, 1.0), 0.0, 1.0)
	var low_stam := clampf((0.48 - stam_ratio) / 0.48, 0.0, 1.0)
	var end_cue := clampf((0.94 - endurance) * 2.5, 0.0, 0.5)
	return clampf(maxf(low_stam, _bout_fatigue * 2.2) + end_cue * 0.4, 0.0, 1.0)


func _draw_physique_cues(ps: Vector2) -> void:
	if state == State.DEAD:
		return
	var fat := _physique_fatigue_level()
	if fat < 0.22:
		return
	# Crisp outlined pixel-art sweat droplets near brow/shoulders (readable over bright stands).
	var head_y := -158.0 * ps.y
	var drops := 4 if fat >= 0.60 else 2
	for i in drops:
		var phase := fmod(_breathe_time * (1.9 + float(i) * 0.45) + float(i) * 0.31, 1.0)
		var dx := (14.0 + float(i) * 11.0) * ps.x * (1.0 if i % 2 == 0 else -1.0)
		var dy := head_y + phase * 42.0 * ps.y
		var alpha := clampf((1.0 - phase * 0.85) * fat, 0.0, 0.92)
		var rx := roundf(dx)
		var ry := roundf(dy)
		draw_rect(Rect2(rx - 1.0, ry - 1.0, 7.0, 9.0), Color(0.08, 0.14, 0.22, alpha * 0.85))
		draw_rect(Rect2(rx, ry, 5.0, 7.0), Color(0.76, 0.93, 1.0, alpha))
		draw_rect(Rect2(rx + 1.0, ry + 1.0, 2.0, 2.0), Color(1.0, 1.0, 1.0, alpha))
	# Heavy exhale breath puffs in front of the visor when clearly winded (Job 95).
	if fat >= 0.55 and (state == State.IDLE or state == State.WALK):
		var puff_phase := fmod(_breathe_time * 1.15, 1.0)
		if puff_phase < 0.65:
			var pt := puff_phase / 0.65
			var pa := (1.0 - pt) * clampf((fat - 0.50) * 1.6, 0.0, 0.72)
			var px := roundf((24.0 + pt * 26.0) * ps.x)
			var py := roundf((-140.0 - pt * 12.0) * ps.y)
			var sz := roundf(7.0 + pt * 7.0)
			draw_rect(Rect2(px - 1.0, py - 1.0, sz + 2.0, sz * 0.75 + 2.0), Color(0.18, 0.16, 0.15, pa * 0.45))
			draw_rect(Rect2(px, py, sz, sz * 0.75), Color(0.95, 0.96, 0.98, pa))


## Total mass moved when stepping or pushed: body + gear + primary weapon.
func total_mass_kg() -> float:
	return body_mass_kg + gear_mass_kg + weapon_mass_kg


func _drive() -> float:
	return clampf(acceleration * sqrt(strength / REFERENCE_STRENGTH), MIN_DRIVE, MAX_DRIVE)


func _build_rate() -> float:
	return clampf(STEP_BUILD_RATE * _drive() * REFERENCE_TOTAL_MASS_KG / total_mass_kg(), 0.15, 0.9)


func step_pace() -> float:
	return _pace



## Knockback velocity that travels `extra_px` further than `base_speed`,
## scaled by the same strength/mass factor as the normal push.
func _knockback_with_extra_px(base_speed: float, extra_px: float, push_direction: float, attacker: Fighter) -> float:
	var scale := _knockback_taken(attacker)
	var v := base_speed * scale
	var extra := maxf(extra_px, 0.0) * scale
	var boosted := sqrt(v * v + 2.0 * KNOCKBACK_DECEL * extra)
	return push_direction * boosted


## Layer 2 extra spear push, in pixels. Zero for every other weapon.
func _spear_pushback_px(attacker: Fighter, blocked: bool, signature: bool) -> float:
	if attacker == null:
		return 0.0
	var weapon: Dictionary
	if signature:
		if attacker.signature_kind() != Signature.SPEAR_THRUST:
			return 0.0
		weapon = WEAPONS["hasta"]
	else:
		weapon = attacker.attack_weapon(attacker._current_attack)
	var key := "block_pushback_px" if blocked else "pushback_bonus_px"
	return float(weapon.get(key, 0.0))


func _knockback_taken(attacker: Fighter) -> float:
	var push := 1.0
	if attacker != null:
		push = attacker.strength / REFERENCE_STRENGTH
	return push * REFERENCE_TOTAL_MASS_KG / total_mass_kg()


func gear_fatigue() -> float:
	var extra := GEAR_FATIGUE_PER_KG * (gear_mass_kg - REFERENCE_GEAR_KG)
	if extra > 0.0:
		extra /= endurance
	return maxf(1.0 + extra, 0.5)


func action_cost(base: float) -> float:
	return base * gear_fatigue() / skill


func block_strength_for(kind: AttackKind) -> float:
	var base := block_strength_low if kind == AttackKind.LOW else block_strength
	return clampf(1.0 - (1.0 - base) / skill, 0.0, 1.0)


## Armour multiplier for an unblocked blow, by hit height and whether it is a thrust.
func _armour_scale(kind: AttackKind, is_thrust: bool = false) -> float:
	if kind == AttackKind.LOW:
		return taken_scale * low_taken_scale
	var mult := taken_scale * high_taken_scale
	if is_thrust:
		mult *= high_thrust_taken_scale
	return mult


func _can_act() -> bool:
	return state == State.IDLE or state == State.WALK or state == State.BLOCK


func _enter_state(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	if new_state != State.IDLE and new_state != State.WALK:
		_stepping = false
		_pace = 0.0


## Visual-only notice for the violence setting. Local spark position is
## mirrored by facing (scale.x), so convert it to parent space here.
func _report_weapon_hit(away: float, local_spark: Vector2, dealt: float) -> void:
	var impact := position + Vector2(local_spark.x * float(facing), local_spark.y)
	clean_weapon_hit.emit(impact, away if away != 0.0 else -float(facing), dealt, is_dead())


func _take_damage(amount: float) -> void:
	if opponent != null and amount > 0.0:
		opponent.stat_damage_dealt += minf(amount, health)
	health = maxf(health - amount, 0.0)
	if health <= 0.0 and state != State.DEAD:
		_enter_state(State.DEAD)
		died.emit(self)


func _spend_stamina(amount: float) -> void:
	stamina = maxf(stamina - amount, 0.0)
	_regen_delay = STAMINA_REGEN_DELAY
	if amount > 0.0:
		_bout_fatigue = minf(BOUT_FATIGUE_MAX, _bout_fatigue + amount * BOUT_FATIGUE_PER_STAMINA / maxf(endurance, 0.5))


func _update_stamina(delta: float) -> void:
	if state == State.ATTACK or state == State.DODGE or state == State.SPECIAL:
		return
	if _regen_delay > 0.0:
		_regen_delay -= delta
		return
	var fatigue_mult := maxf(0.65, 1.0 - _bout_fatigue)
	var rate := STAMINA_REGEN * stamina_regen_scale * fatigue_mult
	if state == State.BLOCK:
		rate *= 0.3
	stamina = minf(stamina + rate * delta, max_stamina)


func _face_opponent() -> void:
	if opponent == null or not (_can_act() or state == State.HURT):
		return
	var direction := signf(opponent.position.x - position.x)
	if direction != 0.0:
		facing = int(direction)
		scale.x = facing


## Stops the moving fighter at the maximum camera separation.
func enforce_max_separation() -> void:
	if not limit_separation or opponent == null or not is_instance_valid(opponent):
		return
	var gap := position.x - opponent.position.x
	if absf(gap) > Arena.MAX_FIGHTER_SEPARATION:
		position.x = clampf(opponent.position.x + signf(gap) * Arena.MAX_FIGHTER_SEPARATION, arena_left, arena_right)


func _keep_apart_from_opponent() -> void:
	if opponent == null or state == State.DODGE or opponent.state == State.DODGE:
		return
	if opponent.is_dead():
		return
	var gap := position.x - opponent.position.x
	if absf(gap) < MIN_GAP:
		var side := signf(gap) if gap != 0.0 else -float(facing)
		var deficit := MIN_GAP - absf(gap)
		var half := deficit * 0.5
		var opp_before := opponent.position.x
		opponent.position.x = clampf(opponent.position.x - side * half, opponent.arena_left, opponent.arena_right)
		var opp_moved := absf(opponent.position.x - opp_before)
		var remaining := deficit - opp_moved
		position.x = clampf(position.x + side * remaining, arena_left, arena_right)


# ---------------------------------------------------------------------------
# Drawing. Everything is made of simple shapes for now; pixel art comes later.
# Coordinates: x > 0 is in front of the fighter, y < 0 is above the sand.
# ---------------------------------------------------------------------------

const MURMILLO_SHEET := preload("res://assets/art/murmillo_sheet.png")
const MURMILLO_FRAME_W := 64
const MURMILLO_FRAME_H := 64
const MURMILLO_SCALE := 4.0
const MURMILLO_ANCHOR := Vector2(30.0, 60.0)

static var _murmillo_tex_cache: Dictionary = {}
static var _murmillo_flash_tex: Texture2D = null


func _murmillo_texture_for(color: Color) -> Texture2D:
	var key := color.to_rgba32()
	if _murmillo_tex_cache.has(key):
		return _murmillo_tex_cache[key]
	var img := MURMILLO_SHEET.get_image()
	if img == null:
		return MURMILLO_SHEET
	var copy := img.duplicate() as Image
	# Keep the hand-tuned crimson ramp for the default red player colour;
	# remap the 4 team-colour key tones for any other body_color (e.g. blue).
	var is_default_red := color.r > 0.65 and color.g < 0.30 and color.b < 0.30
	if not is_default_red:
		var hi := color.lightened(0.28)
		var mid := color
		var shd := color.darkened(0.28)
		var drk := color.darkened(0.52)
		for y in copy.get_height():
			for x in copy.get_width():
				var p := copy.get_pixel(x, y)
				if p.a < 0.5:
					continue
				var r := int(round(p.r * 255.0))
				var g := int(round(p.g * 255.0))
				var b := int(round(p.b * 255.0))
				if r == 228 and g == 72 and b == 62:
					copy.set_pixel(x, y, Color(hi.r, hi.g, hi.b, p.a))
				elif r == 194 and g == 42 and b == 36:
					copy.set_pixel(x, y, Color(mid.r, mid.g, mid.b, p.a))
				elif r == 142 and g == 26 and b == 24:
					copy.set_pixel(x, y, Color(shd.r, shd.g, shd.b, p.a))
				elif r == 92 and g == 16 and b == 18:
					copy.set_pixel(x, y, Color(drk.r, drk.g, drk.b, p.a))
	var tex := ImageTexture.create_from_image(copy)
	_murmillo_tex_cache[key] = tex
	return tex


func _murmillo_flash_texture() -> Texture2D:
	if _murmillo_flash_tex != null:
		return _murmillo_flash_tex
	var img := MURMILLO_SHEET.get_image()
	if img == null:
		return MURMILLO_SHEET
	var copy := img.duplicate() as Image
	for y in copy.get_height():
		for x in copy.get_width():
			var p := copy.get_pixel(x, y)
			if p.a > 0.0:
				copy.set_pixel(x, y, Color(1.0, 1.0, 1.0, p.a))
	_murmillo_flash_tex = ImageTexture.create_from_image(copy)
	return _murmillo_flash_tex


func _murmillo_pose_index() -> int:
	match state:
		State.DEAD:
			return 12
		State.DODGE:
			return 10
		State.HURT:
			return 11
		State.SPECIAL:
			return 9
		State.BLOCK:
			return 8 if block_height == AttackKind.LOW else 7
		State.ATTACK:
			var data: Dictionary = attack_timing(_current_attack)
			var windup: float = data["windup"]
			var active_end: float = windup + data["active"]
			var total: float = active_end + data["recovery"]
			if _state_time < windup:
				return 3 if _current_attack == AttackKind.HIGH else 5
			if _state_time < active_end + (total - active_end) * 0.45:
				return 4 if _current_attack == AttackKind.HIGH else 6
			return 0
		_:
			if _stepping:
				var t := clampf(_step_time / maxf(_step_duration, 0.001), 0.0, 1.0)
				if t > 0.1 and t < 0.85:
					return 1 if (_step_dir * float(facing) > 0.0) else 2
			return 0


## Forward slide of a thrusting weapon during the strike, so the jab reads
## as a straight push rather than a swing. Zero for swing weapons.
func _thrust_lunge_px() -> float:
	if state != State.ATTACK or attack_style(_current_attack) != AttackStyle.THRUST:
		return 0.0
	var data: Dictionary = attack_timing(_current_attack)
	var pullback: float = data["pullback"]
	var windup: float = data["windup"]
	var active_end: float = windup + data["active"]
	var total: float = active_end + data["recovery"]
	if _state_time < pullback:
		return 0.0
	if _state_time < windup:
		var u := (_state_time - pullback) / maxf(windup - pullback, 0.001)
		return THRUST_LUNGE_PX * clampf(u, 0.0, 1.0)
	if _state_time < active_end:
		return THRUST_LUNGE_PX
	var back := (_state_time - active_end) / maxf(total - active_end, 0.001)
	return THRUST_LUNGE_PX * (1.0 - clampf(back, 0.0, 1.0))


func _draw_pixel_murmillo() -> void:
	var pose_idx := _murmillo_pose_index()
	var ps := physique_scale()
	var fat := _physique_fatigue_level()
	var breathe_y := 0.0 if state == State.DEAD else roundf(sin(_breathe_time * (6.5 if fat > 0.35 else 2.6)) * (2.5 * fat))
	var sx := MURMILLO_SCALE * ps.x
	var sy := MURMILLO_SCALE * ps.y
	var src := Rect2(pose_idx * MURMILLO_FRAME_W, 0, MURMILLO_FRAME_W, MURMILLO_FRAME_H)
	var dest := Rect2(
		-MURMILLO_ANCHOR.x * sx,
		-MURMILLO_ANCHOR.y * sy + breathe_y,
		MURMILLO_FRAME_W * sx,
		MURMILLO_FRAME_H * sy - breathe_y
	)
	var mod := Color(1.0, 1.0, 1.0, 0.72) if state == State.DODGE else Color.WHITE
	draw_texture_rect_region(_layered_texture_for(GladiatorClass.MURMILLO, body_color), dest, src, mod)
	if _flash > 0.0:
		var flash_alpha := clampf(_flash / FLASH_TIME, 0.0, 1.0)
		draw_texture_rect_region(_layered_flash_texture(GladiatorClass.MURMILLO), dest, src, Color(1.0, 1.0, 1.0, flash_alpha))
	_draw_physique_cues(ps)


## Pixel-art sheets for the other five types (tools/make_type_sheets.py).
## Each sheet has 14 frames of 96x80: the same 13 poses as the murmillo,
## then that type's own signature pose in frame 13. The body sits 16 px
## further right and 16 px lower than in the murmillo frames (headroom for
## raised tridents and spears), so the anchor is (46, 76).
const TYPE_SHEETS := {
	GladiatorClass.RETIARIUS: preload("res://assets/art/retiarius_sheet.png"),
	GladiatorClass.SECUTOR: preload("res://assets/art/secutor_sheet.png"),
	GladiatorClass.THRAEX: preload("res://assets/art/thraex_sheet.png"),
	GladiatorClass.HOPLOMACHUS: preload("res://assets/art/hoplomachus_sheet.png"),
	GladiatorClass.PROVOCATOR: preload("res://assets/art/provocator_sheet.png"),
}
const TYPE_FRAME_W := 96
const TYPE_FRAME_H := 80
const TYPE_ANCHOR := Vector2(46.0, 76.0)
const TYPE_SIGNATURE_FRAME := 13

## Recoloured sheets, keyed by gladiator type and body colour.
static var _type_tex_cache: Dictionary = {}
## White silhouette sheets for the hit flash, keyed by gladiator type.
static var _type_flash_cache: Dictionary = {}


## Same team-colour swap as the murmillo: the four key tones of the sheet
## become shades of this fighter's body colour.
func _type_texture_for(kind: int, color: Color) -> Texture2D:
	var key := "%d:%d" % [kind, color.to_rgba32()]
	if _type_tex_cache.has(key):
		return _type_tex_cache[key]
	var sheet: Texture2D = TYPE_SHEETS[kind]
	var img := sheet.get_image()
	if img == null:
		return sheet
	var copy := img.duplicate() as Image
	var is_default_red := color.r > 0.65 and color.g < 0.30 and color.b < 0.30
	if not is_default_red:
		var hi := color.lightened(0.28)
		var mid := color
		var shd := color.darkened(0.28)
		var drk := color.darkened(0.52)
		for y in copy.get_height():
			for x in copy.get_width():
				var p := copy.get_pixel(x, y)
				if p.a < 0.5:
					continue
				var r := int(round(p.r * 255.0))
				var g := int(round(p.g * 255.0))
				var b := int(round(p.b * 255.0))
				if r == 228 and g == 72 and b == 62:
					copy.set_pixel(x, y, Color(hi.r, hi.g, hi.b, p.a))
				elif r == 194 and g == 42 and b == 36:
					copy.set_pixel(x, y, Color(mid.r, mid.g, mid.b, p.a))
				elif r == 142 and g == 26 and b == 24:
					copy.set_pixel(x, y, Color(shd.r, shd.g, shd.b, p.a))
				elif r == 92 and g == 16 and b == 18:
					copy.set_pixel(x, y, Color(drk.r, drk.g, drk.b, p.a))
	var tex := ImageTexture.create_from_image(copy)
	_type_tex_cache[key] = tex
	return tex


func _type_flash_texture(kind: int) -> Texture2D:
	if _type_flash_cache.has(kind):
		return _type_flash_cache[kind]
	var sheet: Texture2D = TYPE_SHEETS[kind]
	var img := sheet.get_image()
	if img == null:
		return sheet
	var copy := img.duplicate() as Image
	for y in copy.get_height():
		for x in copy.get_width():
			var p := copy.get_pixel(x, y)
			if p.a > 0.0:
				copy.set_pixel(x, y, Color(1.0, 1.0, 1.0, p.a))
	var tex := ImageTexture.create_from_image(copy)
	_type_flash_cache[kind] = tex
	return tex


func _draw_pixel_type() -> void:
	var pose_idx := _murmillo_pose_index()
	if state == State.SPECIAL:
		pose_idx = TYPE_SIGNATURE_FRAME
	var ps := physique_scale()
	var fat := _physique_fatigue_level()
	var breathe_y := 0.0 if state == State.DEAD else roundf(sin(_breathe_time * (6.5 if fat > 0.35 else 2.6)) * (2.5 * fat))
	var sx := MURMILLO_SCALE * ps.x
	var sy := MURMILLO_SCALE * ps.y
	var src := Rect2(pose_idx * TYPE_FRAME_W, 0, TYPE_FRAME_W, TYPE_FRAME_H)
	var dest := Rect2(
		-TYPE_ANCHOR.x * sx + _thrust_lunge_px(),
		-TYPE_ANCHOR.y * sy + breathe_y,
		TYPE_FRAME_W * sx,
		TYPE_FRAME_H * sy - breathe_y
	)
	var mod := Color(1.0, 1.0, 1.0, 0.72) if state == State.DODGE else Color.WHITE
	draw_texture_rect_region(_layered_texture_for(gladiator_class, body_color), dest, src, mod)
	if _flash > 0.0:
		var flash_alpha := clampf(_flash / FLASH_TIME, 0.0, 1.0)
		draw_texture_rect_region(_layered_flash_texture(gladiator_class), dest, src, Color(1.0, 1.0, 1.0, flash_alpha))
	_draw_physique_cues(ps)


# ---------------------------------------------------------------------------
# Job 26: layered gladiator sprites (body / armour / shield / weapon).
# Sheets from tools/make_layered_sprites.py: 4 rows, one per gear tier
# (0 Worn, 1 Standard = the approved art, 2 Fine Forged, 3 Masterwork).
# The layers are stacked in that depth order into one cached sheet per
# (type, team colour, weapon tier, armour tier, shield tier), so frame
# alignment, anchors, scale, facing (scale.x), dodge alpha and the hit
# flash stay exactly as before.
# ---------------------------------------------------------------------------
const GEAR_TIER_COUNT := 4
const STANDARD_GEAR_TIER := 1
const SPRITE_LAYERS := ["body", "armour", "shield", "weapon"]
const LAYER_SHEETS := {
	GladiatorClass.MURMILLO: {
		"body": preload("res://assets/art/layers/murmillo_body.png"),
		"armour": preload("res://assets/art/layers/murmillo_armour.png"),
		"shield": preload("res://assets/art/layers/murmillo_shield.png"),
		"weapon": preload("res://assets/art/layers/murmillo_weapon.png"),
	},
	GladiatorClass.RETIARIUS: {
		"body": preload("res://assets/art/layers/retiarius_body.png"),
		"armour": preload("res://assets/art/layers/retiarius_armour.png"),
		"shield": preload("res://assets/art/layers/retiarius_shield.png"),
		"weapon": preload("res://assets/art/layers/retiarius_weapon.png"),
	},
	GladiatorClass.SECUTOR: {
		"body": preload("res://assets/art/layers/secutor_body.png"),
		"armour": preload("res://assets/art/layers/secutor_armour.png"),
		"shield": preload("res://assets/art/layers/secutor_shield.png"),
		"weapon": preload("res://assets/art/layers/secutor_weapon.png"),
	},
	GladiatorClass.THRAEX: {
		"body": preload("res://assets/art/layers/thraex_body.png"),
		"armour": preload("res://assets/art/layers/thraex_armour.png"),
		"shield": preload("res://assets/art/layers/thraex_shield.png"),
		"weapon": preload("res://assets/art/layers/thraex_weapon.png"),
	},
	GladiatorClass.HOPLOMACHUS: {
		"body": preload("res://assets/art/layers/hoplomachus_body.png"),
		"armour": preload("res://assets/art/layers/hoplomachus_armour.png"),
		"shield": preload("res://assets/art/layers/hoplomachus_shield.png"),
		"weapon": preload("res://assets/art/layers/hoplomachus_weapon.png"),
	},
	GladiatorClass.PROVOCATOR: {
		"body": preload("res://assets/art/layers/provocator_body.png"),
		"armour": preload("res://assets/art/layers/provocator_armour.png"),
		"shield": preload("res://assets/art/layers/provocator_shield.png"),
		"weapon": preload("res://assets/art/layers/provocator_weapon.png"),
	},
}

## Visible gear tiers (look only; combat stats still come from
## apply_career_modifiers). Free Play keeps Standard.
var weapon_tier := STANDARD_GEAR_TIER
var armor_tier := STANDARD_GEAR_TIER
var shield_tier := STANDARD_GEAR_TIER
## Sprint 2B: the armour layer holds helmet, torso/shoulder armour and limbs.
## -1 means "same as armor_tier" (Job 26 behaviour, used by Free Play and old callers).
var helmet_tier := -1
var limbs_tier := -1

static var _layered_cache: Dictionary = {}
static var _layered_flash_cache: Dictionary = {}
static var _layer_image_cache: Dictionary = {}


func _clamp_tier(tier: int) -> int:
	return clampi(tier, 0, GEAR_TIER_COUNT - 1)


## Sets weapon, armour and shield to the same gear tier (0 Worn .. 3 Masterwork).
func set_gear_tier(tier: int) -> void:
	set_equipment(tier, tier, tier)


## Sets the three visible gear pieces independently.
func set_equipment(weapon: int, armor: int, shield: int) -> void:
	weapon_tier = _clamp_tier(weapon)
	armor_tier = _clamp_tier(armor)
	shield_tier = _clamp_tier(shield)
	helmet_tier = -1
	limbs_tier = -1
	queue_redraw()


## Sprint 2B: sets the five visible slots independently (0 Worn .. 3 Masterwork).
func set_slot_tiers(helmet: int, armour: int, limbs: int, shield: int, weapon: int) -> void:
	helmet_tier = _clamp_tier(helmet)
	armor_tier = _clamp_tier(armour)
	limbs_tier = _clamp_tier(limbs)
	shield_tier = _clamp_tier(shield)
	weapon_tier = _clamp_tier(weapon)
	queue_redraw()


func visible_helmet_tier() -> int:
	return armor_tier if helmet_tier < 0 else helmet_tier


func visible_limbs_tier() -> int:
	return armor_tier if limbs_tier < 0 else limbs_tier


func set_weapon_tier(tier: int) -> void:
	weapon_tier = _clamp_tier(tier)
	queue_redraw()


func set_armor_tier(tier: int) -> void:
	armor_tier = _clamp_tier(tier)
	helmet_tier = -1
	limbs_tier = -1
	queue_redraw()


## Sprint 1: victory helmet-off pose layers (tools/make_victory_sprites.py),
## 4 rows = gear tiers, one frame.
const VICTORY_SHEETS := {
	GladiatorClass.MURMILLO: {
		"body": preload("res://assets/art/layers/murmillo_victory_body.png"),
		"armour": preload("res://assets/art/layers/murmillo_victory_armour.png"),
		"shield": preload("res://assets/art/layers/murmillo_victory_shield.png"),
		"weapon": preload("res://assets/art/layers/murmillo_victory_weapon.png"),
	},
	GladiatorClass.RETIARIUS: {
		"body": preload("res://assets/art/layers/retiarius_victory_body.png"),
		"armour": preload("res://assets/art/layers/retiarius_victory_armour.png"),
		"shield": preload("res://assets/art/layers/retiarius_victory_shield.png"),
		"weapon": preload("res://assets/art/layers/retiarius_victory_weapon.png"),
	},
	GladiatorClass.SECUTOR: {
		"body": preload("res://assets/art/layers/secutor_victory_body.png"),
		"armour": preload("res://assets/art/layers/secutor_victory_armour.png"),
		"shield": preload("res://assets/art/layers/secutor_victory_shield.png"),
		"weapon": preload("res://assets/art/layers/secutor_victory_weapon.png"),
	},
	GladiatorClass.THRAEX: {
		"body": preload("res://assets/art/layers/thraex_victory_body.png"),
		"armour": preload("res://assets/art/layers/thraex_victory_armour.png"),
		"shield": preload("res://assets/art/layers/thraex_victory_shield.png"),
		"weapon": preload("res://assets/art/layers/thraex_victory_weapon.png"),
	},
	GladiatorClass.HOPLOMACHUS: {
		"body": preload("res://assets/art/layers/hoplomachus_victory_body.png"),
		"armour": preload("res://assets/art/layers/hoplomachus_victory_armour.png"),
		"shield": preload("res://assets/art/layers/hoplomachus_victory_shield.png"),
		"weapon": preload("res://assets/art/layers/hoplomachus_victory_weapon.png"),
	},
	GladiatorClass.PROVOCATOR: {
		"body": preload("res://assets/art/layers/provocator_victory_body.png"),
		"armour": preload("res://assets/art/layers/provocator_victory_armour.png"),
		"shield": preload("res://assets/art/layers/provocator_victory_shield.png"),
		"weapon": preload("res://assets/art/layers/provocator_victory_weapon.png"),
	},
}
static var _victory_cache: Dictionary = {}


## One victory-pose layer row for a gear tier.
func victory_layer_image(kind: int, layer: String, tier: int) -> Image:
	var sheet: Texture2D = VICTORY_SHEETS[kind][layer]
	var img := sheet.get_image()
	var fh := sprite_frame_size(kind).y
	var row := img.get_region(Rect2i(0, _clamp_tier(tier) * fh, img.get_width(), fh))
	row.convert(Image.FORMAT_RGBA8)
	return row


## Victory pose stacked from its 4 layers with this fighter's gear tiers.
func victory_composite_image(kind: int, color: Color) -> Image:
	var fs := sprite_frame_size(kind)
	var out := Image.create(fs.x, fs.y, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for layer in SPRITE_LAYERS:
		var img := armour_slot_layer_image(kind, true) if layer == "armour" else victory_layer_image(kind, layer, layer_tier(layer))
		var tinted := _team_recolour(img, color)
		out.blend_rect(tinted, Rect2i(0, 0, tinted.get_width(), tinted.get_height()), Vector2i.ZERO)
	return out


func _victory_texture() -> Texture2D:
	var key := "%d:%d:%d:%d:%d:%d:%d" % [gladiator_class, body_color.to_rgba32(), weapon_tier, armor_tier, shield_tier, visible_helmet_tier(), visible_limbs_tier()]
	if _victory_cache.has(key):
		return _victory_cache[key]
	var tex := ImageTexture.create_from_image(victory_composite_image(gladiator_class, body_color))
	_victory_cache[key] = tex
	return tex


## Sprint 1: the defeated fighter lies on the sand and raises a finger
## (ad digitum) to appeal for mercy. Uses the fallen frame of the layered
## sheet plus a raised forearm and index finger.
func _draw_appeal_pose() -> void:
	var fs := sprite_frame_size(gladiator_class)
	var anchor := MURMILLO_ANCHOR if gladiator_class == GladiatorClass.MURMILLO else TYPE_ANCHOR
	var dead_idx := 12
	var src := Rect2(dead_idx * fs.x, 0, fs.x, fs.y)
	var dest := Rect2(-anchor.x * MURMILLO_SCALE, -anchor.y * MURMILLO_SCALE,
		fs.x * MURMILLO_SCALE, fs.y * MURMILLO_SCALE)
	draw_texture_rect_region(_layered_texture_for(gladiator_class, body_color), dest, src, Color.WHITE)
	# Raised forearm from the fallen body, index finger pointing up.
	var base := Vector2(10, -22)
	var elbow := Vector2(16, -58)
	var tip := Vector2(18, -92)
	draw_line(base, elbow, Color(0.85, 0.65, 0.48), 11.0)
	draw_line(elbow, Vector2(18, -78), Color(0.85, 0.65, 0.48), 9.0)
	draw_line(Vector2(18, -78), tip, Color(0.95, 0.78, 0.62), 5.0)
	draw_circle(Vector2(12, -76), 5.0, Color(0.85, 0.65, 0.48))


func _draw_victory_pose() -> void:
	var fs := sprite_frame_size(gladiator_class)
	var anchor := MURMILLO_ANCHOR if gladiator_class == GladiatorClass.MURMILLO else TYPE_ANCHOR
	var dest := Rect2(-anchor.x * MURMILLO_SCALE, -anchor.y * MURMILLO_SCALE,
		fs.x * MURMILLO_SCALE, fs.y * MURMILLO_SCALE)
	draw_texture_rect(_victory_texture(), dest, false)


func set_shield_tier(tier: int) -> void:
	shield_tier = _clamp_tier(tier)
	queue_redraw()


## Gear tier drawn for one sprite layer.
func layer_tier(layer: String) -> int:
	match layer:
		"armour":
			return armor_tier
		"shield":
			return shield_tier
		"weapon":
			return weapon_tier
		_:
			return STANDARD_GEAR_TIER


func layer_sheet(kind: int, layer: String) -> Texture2D:
	if not LAYER_SHEETS.has(kind):
		return null
	return LAYER_SHEETS[kind][layer]


## Frame size of this type's sprite sheet.
func sprite_frame_size(kind: int = -1) -> Vector2i:
	if kind < 0:
		kind = gladiator_class
	if kind == GladiatorClass.MURMILLO:
		return Vector2i(MURMILLO_FRAME_W, MURMILLO_FRAME_H)
	return Vector2i(TYPE_FRAME_W, TYPE_FRAME_H)


## One layer image for a tier, cropped out of its sheet (cached).
func layer_image(kind: int, layer: String, tier: int) -> Image:
	var key := "%d:%s:%d" % [kind, layer, tier]
	if _layer_image_cache.has(key):
		return _layer_image_cache[key]
	var sheet: Texture2D = layer_sheet(kind, layer)
	if sheet == null:
		return null
	var img := sheet.get_image()
	if img == null:
		return null
	var fh := sprite_frame_size(kind).y
	var row := img.get_region(Rect2i(0, _clamp_tier(tier) * fh, img.get_width(), fh))
	row.convert(Image.FORMAT_RGBA8)
	_layer_image_cache[key] = row
	return row


## Same team-colour swap as before, applied to a copy of a layer row.
func _team_recolour(img: Image, color: Color) -> Image:
	var copy := img.duplicate() as Image
	var is_default_red := color.r > 0.65 and color.g < 0.30 and color.b < 0.30
	if is_default_red:
		return copy
	var hi := color.lightened(0.28)
	var mid := color
	var shd := color.darkened(0.28)
	var drk := color.darkened(0.52)
	for y in copy.get_height():
		for x in copy.get_width():
			var p := copy.get_pixel(x, y)
			if p.a < 0.5:
				continue
			var r := int(round(p.r * 255.0))
			var g := int(round(p.g * 255.0))
			var b := int(round(p.b * 255.0))
			if r == 228 and g == 72 and b == 62:
				copy.set_pixel(x, y, Color(hi.r, hi.g, hi.b, p.a))
			elif r == 194 and g == 42 and b == 36:
				copy.set_pixel(x, y, Color(mid.r, mid.g, mid.b, p.a))
			elif r == 142 and g == 26 and b == 24:
				copy.set_pixel(x, y, Color(shd.r, shd.g, shd.b, p.a))
			elif r == 92 and g == 16 and b == 18:
				copy.set_pixel(x, y, Color(drk.r, drk.g, drk.b, p.a))
	return copy


## Stacks body, armour, shield and weapon (in that depth order) for the
## fighter's current gear tiers, with the team colour applied.
func layered_composite_image(kind: int, color: Color) -> Image:
	var body := layer_image(kind, "body", STANDARD_GEAR_TIER)
	if body == null:
		return null
	var out := Image.create(body.get_width(), body.get_height(), false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for layer in SPRITE_LAYERS:
		var img := armour_slot_layer_image(kind, false) if layer == "armour" else layer_image(kind, layer, layer_tier(layer))
		if img == null:
			continue
		var tinted := _team_recolour(img, color)
		out.blend_rect(tinted, Rect2i(0, 0, tinted.get_width(), tinted.get_height()), Vector2i.ZERO)
	return out


func _layered_texture_for(kind: int, color: Color) -> Texture2D:
	var key := "%d:%d:%d:%d:%d:%d:%d" % [kind, color.to_rgba32(), weapon_tier, armor_tier, shield_tier, visible_helmet_tier(), visible_limbs_tier()]
	if _layered_cache.has(key):
		return _layered_cache[key]
	var img := layered_composite_image(kind, color)
	if img == null:
		return MURMILLO_SHEET if kind == GladiatorClass.MURMILLO else TYPE_SHEETS[kind]
	var tex := ImageTexture.create_from_image(img)
	_layered_cache[key] = tex
	return tex


func _layered_flash_texture(kind: int) -> Texture2D:
	var key := "%d:%d:%d:%d:%d:%d" % [kind, weapon_tier, armor_tier, shield_tier, visible_helmet_tier(), visible_limbs_tier()]
	if _layered_flash_cache.has(key):
		return _layered_flash_cache[key]
	var img := layered_composite_image(kind, Color(0.8, 0.1, 0.1))
	if img == null:
		return MURMILLO_SHEET
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.0:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, p.a))
	var tex := ImageTexture.create_from_image(img)
	_layered_flash_cache[key] = tex
	return tex



# ---------------------------------------------------------------------------
# Sprint 12 (Job 72 v2): Option 3 High-Craft 16-Bit Fighter Sprites (128x128)
# 8x4 = 32-frame sheets (1024x512), ground anchor (64, 120), 1:1 native pixel
# scale on the 480x270 Option 3 arena (scale = Arena.ART_SCALE = 8/3).
# ---------------------------------------------------------------------------

const OPT3_FRAME_W := 128
const OPT3_FRAME_H := 128
const OPT3_COLS := 8
const OPT3_ROWS := 4
const OPT3_FRAME_COUNT := OPT3_COLS * OPT3_ROWS
## Job 90: visual in-between timing; combat hit windows themselves are unchanged.
const OPT3_MID_SWING_START := 0.60       ## ASSUMED: fraction of wind-up before the mid-swing frame.
const OPT3_FOLLOW_THROUGH_END := 0.55    ## ASSUMED: fraction of recovery showing the drawn follow-through.
const OPT3_GUARD_BRACE_TIME := 0.06      ## ASSUMED: seconds of guard brace before the full high/low guard.
const OPT3_SIGNATURE_MID_START := 0.50   ## ASSUMED: fraction of signature wind-up before the mid-burst frame.
const OPT3_WALK_FORWARD := [1, 24, 22, 25]
const OPT3_WALK_BACKWARD := [2, 25, 23, 24]
const OPT3_ANCHOR := Vector2(64.0, 120.0)
const OPT3_SCALE := Arena.ART_SCALE

const OPT3_CLASS_SLUGS := {
	GladiatorClass.MURMILLO: "murmillo",
	GladiatorClass.THRAEX: "thraex",
	GladiatorClass.RETIARIUS: "retiarius",
	GladiatorClass.SECUTOR: "secutor",
	GladiatorClass.HOPLOMACHUS: "hoplomachus",
	GladiatorClass.PROVOCATOR: "provocator",
}

## Exact 8 crimson tunic/crest palette entries from Job 72 v2 56-color palette
## (darkest to brightest) remapped to body_color for non-crimson opponents.
const OPT3_CRIMSON_RAMP := [
	Vector3i(0x3d, 0x0e, 0x0d),
	Vector3i(0x57, 0x14, 0x12),
	Vector3i(0x6b, 0x1b, 0x18),
	Vector3i(0x85, 0x22, 0x1d),
	Vector3i(0x9e, 0x2a, 0x24),
	Vector3i(0xb8, 0x38, 0x2e),
	Vector3i(0xcf, 0x4d, 0x3d),
	Vector3i(0xe3, 0x6c, 0x54),
]

var use_option3_sprites := true
## Job 53: true when Violence is set to Family Friendly (loads toy/cardboard sheets).
var family_friendly_sprites := false
## Modular video-animated Murmillo (Free Play prototype).
var use_modular_murmillo := false
var modular_murmillo_config: Dictionary = {}
var _get_up_timer := 0.0
static var _opt3_raw_cache: Dictionary = {}
static var _opt3_tex_cache: Dictionary = {}
static var _opt3_flash_cache: Dictionary = {}


func option3_class_slug(kind: int = -1) -> String:
	var k := gladiator_class if kind < 0 else kind
	return str(OPT3_CLASS_SLUGS.get(k, "murmillo"))


## Height variant selected from the fighter's height_cm stat.
func option3_height_variant() -> String:
	if height_cm < 166.0:
		return "short"
	if height_cm > 178.0:
		return "tall"
	return "average"


## Build variant selected from strength (relative to class baseline) & mass.
func option3_build_variant() -> String:
	var str_rel := strength - _base_class_strength
	if str_rel <= -0.07 or body_mass_kg < 70.0:
		return "lean"
	if str_rel >= 0.07 or body_mass_kg > 86.0:
		return "heavy"
	return "athletic"


func set_family_friendly_sprites(on: bool) -> void:
	if family_friendly_sprites == on:
		return
	family_friendly_sprites = on
	queue_redraw()


## Resolves the exact Option 3 128x128 sprite sheet path for this fighter's
## class, build, and height (or Family-Friendly toy sheet).
## Every selected sheet faces right (+x); scale.x = facing turns the fighter
## toward the opponent. The archived scaeva sheets are mirrored (face left), so
## left-handed fighters use these same right-facing sheets and keep their
## scaeva combat bonuses.
func option3_sheet_path() -> String:
	var slug := option3_class_slug()
	if family_friendly_sprites:
		return "res://assets/art/fighters/family_friendly/sheets/%s_sheet.png" % slug
	var bld := option3_build_variant()
	if bld != "athletic":
		return "res://assets/art/fighters/builds/%s/%s_sheet.png" % [bld, slug]
	var hgt := option3_height_variant()
	if hgt != "average":
		return "res://assets/art/fighters/heights/%s/%s_sheet.png" % [hgt, slug]
	return "res://assets/art/fighters/sheets/%s_sheet.png" % slug


static func _load_opt3_raw(path: String) -> Texture2D:
	if _opt3_raw_cache.has(path):
		return _opt3_raw_cache[path]
	if not ResourceLoader.exists(path):
		_opt3_raw_cache[path] = null
		return null
	var tex := load(path) as Texture2D
	_opt3_raw_cache[path] = tex
	return tex


func _option3_texture_for(path: String, color: Color) -> Texture2D:
	if path.find("/family_friendly/") >= 0:
		return _load_opt3_raw(path)
	var is_default_red := color.r > 0.65 and color.g < 0.30 and color.b < 0.30
	var key := "%s:%d" % [path, 0 if is_default_red else color.to_rgba32()]
	if _opt3_tex_cache.has(key):
		return _opt3_tex_cache[key]
	var raw := _load_opt3_raw(path)
	if raw == null:
		return null
	if is_default_red:
		_opt3_tex_cache[key] = raw
		return raw
	var img := raw.get_image()
	if img == null:
		return raw
	var copy := img.duplicate() as Image
	copy.convert(Image.FORMAT_RGBA8)
	var shades: Array[Color] = [
		color.darkened(0.68),
		color.darkened(0.54),
		color.darkened(0.40),
		color.darkened(0.24),
		color.darkened(0.10),
		color,
		color.lightened(0.18),
		color.lightened(0.34),
	]
	for y in copy.get_height():
		for x in copy.get_width():
			var p := copy.get_pixel(x, y)
			if p.a < 0.5:
				continue
			var r := int(round(p.r * 255.0))
			var g := int(round(p.g * 255.0))
			var b := int(round(p.b * 255.0))
			for i in OPT3_CRIMSON_RAMP.size():
				var c: Vector3i = OPT3_CRIMSON_RAMP[i]
				if r == c.x and g == c.y and b == c.z:
					var sh: Color = shades[i]
					copy.set_pixel(x, y, Color(sh.r, sh.g, sh.b, p.a))
					break
	var tex := ImageTexture.create_from_image(copy)
	_opt3_tex_cache[key] = tex
	return tex


func _option3_flash_texture(path: String) -> Texture2D:
	if _opt3_flash_cache.has(path):
		return _opt3_flash_cache[path]
	var raw := _load_opt3_raw(path)
	if raw == null:
		return null
	var img := raw.get_image()
	if img == null:
		return raw
	var copy := img.duplicate() as Image
	copy.convert(Image.FORMAT_RGBA8)
	for y in copy.get_height():
		for x in copy.get_width():
			var p := copy.get_pixel(x, y)
			if p.a > 0.0:
				copy.set_pixel(x, y, Color(1.0, 1.0, 1.0, p.a))
	var tex := ImageTexture.create_from_image(copy)
	_opt3_flash_cache[path] = tex
	return tex


## Maps live combat state, stepping, and stamina/fatigue onto the 32-frame grid.
func option3_frame_index() -> int:
	if victory_pose and state != State.DEAD:
		return 17
	if appeal_pose:
		return 19
	match state:
		State.DEAD:
			return 12
		State.DODGE:
			return 10
		State.HURT:
			return 20 if _hurt_duration >= PARRY_STAGGER_TIME * 0.9 else 11
		State.SPECIAL:
			var sig := signature_kind()
			if sig == Signature.SHIELD_BASH:
				var bash_end := BASH_WINDUP + BASH_STEP
				if _state_time < BASH_WINDUP * OPT3_SIGNATURE_MID_START:
					return 7
				if _state_time < BASH_WINDUP:
					return 31
				if _state_time < bash_end + 0.06:
					return 7  # Shield-first guard brace ram
				return 14
			if sig == Signature.CHARGE:
				var rush_end := CHARGE_WINDUP + _charge_rush_time()
				if _state_time < CHARGE_WINDUP * OPT3_SIGNATURE_MID_START:
					return 7
				if _state_time < CHARGE_WINDUP:
					return 31
				if _state_time < rush_end:
					return 9
				return 14
			if sig == Signature.NET:
				if _state_time < NET_WINDUP * OPT3_SIGNATURE_MID_START:
					return 3
				if _state_time < NET_WINDUP:
					return 31
				if _state_time < NET_WINDUP + NET_RECOVERY * 0.55:
					return 13
				return 14
			var is_sp := sig == Signature.SPEAR_THRUST
			var w := THRUST_WINDUP if is_sp else CUT_WINDUP
			var a := THRUST_ACTIVE if is_sp else CUT_ACTIVE
			var r := (THRUST_RECOVERY if is_sp else CUT_RECOVERY) / maxf(skill, 0.5)
			var follow_end := w + a + r * SWING_FOLLOW_HOLD_FRAC
			if _state_time < w * OPT3_SIGNATURE_MID_START:
				return 3
			if _state_time < w:
				return 31
			if _state_time < follow_end:
				return 13
			return 14
		State.BLOCK:
			if _block_age < OPT3_GUARD_BRACE_TIME:
				return 30
			return 8 if block_height == AttackKind.LOW else 7
		State.ATTACK:
			var data: Dictionary = current_attack_timing()
			var windup: float = data["windup"]
			var active_end: float = windup + data["active"]
			var rec: float = maxf(float(data["recovery"]), 0.001)
			var punished := _attack_outcome == "whiff" or _attack_outcome == "blocked"
			var follow_frac := 0.42 if punished else OPT3_FOLLOW_THROUGH_END
			var guard_frac := 0.93 if punished else 0.82
			var follow_end: float = active_end + rec * follow_frac
			var return_guard: float = active_end + rec * guard_frac
			var low := _current_attack == AttackKind.LOW
			if _state_time < windup * OPT3_MID_SWING_START:
				return 5 if low else 3
			if _state_time < windup:
				return 28 if low else 26
			if _state_time < active_end:
				return 6 if low else 4
			if _state_time < follow_end:
				return 29 if low else 27
			if _state_time < return_guard:
				return 14
			return 0
		_:
			var fat := _physique_fatigue_level()
			if state == State.WALK:
				# Job 87: calm, deliberate martial footwork cadence (~2.3 Hz stride beats)
				# driven by _walk_anim_phase instead of rapid 0.125s micro-step toggling.
				if fat >= 0.55:
					return 21 if (_walk_anim_phase >= 0.18 and _walk_anim_phase < 0.68) else 15
				var fwd := (_walk_anim_dir * float(facing) > 0.0)
				# Job 90: alternate existing contact poses with the two drawn passing poses.
				var cycle: Array = OPT3_WALK_FORWARD if fwd else OPT3_WALK_BACKWARD
				var step := clampi(int(fposmod(_walk_anim_phase, 1.0) * 4.0), 0, 3)
				return int(cycle[step])
			if fat >= 0.50:
				return 15 if fmod(_breathe_time * 1.8, 2.0) < 1.0 else 16
			return 18 if fmod(_breathe_time * 0.95, 2.0) >= 1.25 else 0


static func option3_frame_rect(idx: int) -> Rect2:
	var clamped := clampi(idx, 0, OPT3_FRAME_COUNT - 1)
	var col := clamped % OPT3_COLS
	var row := int(clamped / OPT3_COLS)
	return Rect2(col * OPT3_FRAME_W, row * OPT3_FRAME_H, OPT3_FRAME_W, OPT3_FRAME_H)


## Job 86 & 87: Computes smooth eased body offset, foot-pivoted torso lean,
## grounded crouch/stretch scale, distinct attack profile & smear band height,
## and boot-level sand scuff alpha. Feet always stay planted at offset_y >= 0.0.
func swing_motion_state() -> Dictionary:
	var phase := "idle"
	var offset_x := 0.0
	var offset_y := 0.0
	var lean_rad := 0.0
	var scale_x := 1.0
	var scale_y := 1.0
	var smear_alpha := 0.0
	var smear_progress := 0.0
	var attack_profile := "none"
	var smear_band_y := -136.0
	var sand_scuff_alpha := 0.0
	var glint_alpha := 0.0
	var glint_pos := Vector2.ZERO
	var glint_kind := "none"

	if state == State.ATTACK:
		var data: Dictionary = current_attack_timing()
		var windup: float = maxf(float(data["windup"]), 0.001)
		var active: float = maxf(float(data["active"]), 0.001)
		var rec: float = maxf(float(data["recovery"]), 0.001)
		var active_end: float = windup + active
		var is_thrust := attack_style(_current_attack) == AttackStyle.THRUST
		var is_low := _current_attack == AttackKind.LOW

		var coil_x := SWING_COIL_PX
		var peak_lunge := SWING_LUNGE_PX
		var coil_lean := SWING_COIL_LEAN_RAD
		var strike_lean := SWING_STRIKE_LEAN_RAD
		var windup_sx := 1.0
		var windup_sy := 1.0
		var strike_sx := 1.0
		var strike_sy := 1.0

		if is_low:
			attack_profile = "low_thrust" if is_thrust else "low_sweep"
			smear_band_y = -72.0 if is_thrust else -66.0  # ASSUMED: bottom ~25-28% of fighter height (shin/knee level)
			coil_x = -TELL_LOW_BACK_PX                    # ASSUMED (Job 96 review): short draw-back while crouching
			peak_lunge = 30.0 if is_thrust else 26.0      # ASSUMED
			coil_lean = TELL_LOW_LEAN_RAD                 # ASSUMED (Job 96 review): forward crouch, opposite to HIGH lean-back
			windup_sy = 1.0                              # Job 87 rule: LOW keeps natural sprite height; the crouch comes from drawn frames 5 -> 6
			strike_lean = LOW_ATTACK_LEAN_RAD
			windup_sx = 1.0
			strike_sx = 1.0
			strike_sy = 1.0
		elif is_thrust:
			attack_profile = "high_thrust"
			smear_band_y = -146.0                         # ASSUMED: ~56% mid-torso horizontal piercing line
			coil_x = -TELL_HIGH_BACK_PX                   # ASSUMED (Job 96 review): readable pull-back on iPhone
			peak_lunge = THRUST_LONG_LUNGE_PX
			coil_lean = TELL_HIGH_LEAN_RAD                # ASSUMED (Job 96 review): lean back, weapon drawn back high
			strike_lean = THRUST_LONG_LEAN_RAD
			# Job 90: drawn in-between frames carry the motion at natural scale.
		else:
			attack_profile = "high_cleave"
			smear_band_y = -204.0                         # ASSUMED: ~78-92% overhead/helmet-to-shoulder cleave
			coil_x = -TELL_HIGH_BACK_PX                   # ASSUMED (Job 96 review): readable pull-back on iPhone
			peak_lunge = 24.0                             # ASSUMED
			coil_lean = TELL_HIGH_LEAN_RAD                # ASSUMED (Job 96 review): lean back, weapon drawn back high
			strike_lean = SWING_STRIKE_LEAN_RAD
			# Job 90: drawn in-between frames carry the motion at natural scale.

		if _state_time < windup:
			phase = "windup"
			var u := clampf(_state_time / windup, 0.0, 1.0)
			if u >= 0.04:
				# Job 96 review: glint stays lit for the whole wind-up (gentle pulse), not a 1-2 frame flash.
				glint_alpha = _tell_glint_alpha(u)
				glint_kind = "low" if is_low else "high"
			if u < TELL_RISE_FRAC:
				var c := u / TELL_RISE_FRAC
				var ease_c := c * c * (3.0 - 2.0 * c)
				offset_x = coil_x * ease_c
				lean_rad = coil_lean * ease_c
				scale_x = lerpf(1.0, windup_sx, ease_c)
				scale_y = lerpf(1.0, windup_sy, ease_c)
			elif u < TELL_HOLD_END_FRAC:
				# Hold the full tell pose through most of the wind-up so it can be read.
				offset_x = coil_x
				lean_rad = coil_lean
				scale_x = windup_sx
				scale_y = windup_sy
			else:
				var s := (u - TELL_HOLD_END_FRAC) / (1.0 - TELL_HOLD_END_FRAC)
				var ease_s := s * s
				offset_x = lerpf(coil_x, -2.0, ease_s)
				lean_rad = lerpf(coil_lean, strike_lean * 0.30, ease_s)
				scale_x = lerpf(windup_sx, strike_sx, ease_s * 0.45)
				scale_y = lerpf(windup_sy, strike_sy, ease_s * 0.45)
				if u >= 0.85:
					smear_alpha = ((u - 0.85) / 0.15) * 0.45
					smear_progress = 0.08 * ((u - 0.85) / 0.15)
		elif _state_time < active_end:
			phase = "active"
			var u := clampf((_state_time - windup) / active, 0.0, 1.0)
			var ease_out := 1.0 - pow(1.0 - u, 3.0)
			offset_x = lerpf(-2.0, peak_lunge, ease_out)
			lean_rad = lerpf(strike_lean * 0.30, strike_lean, ease_out)
			scale_x = lerpf(lerpf(windup_sx, strike_sx, 0.45), strike_sx, ease_out)
			scale_y = lerpf(lerpf(windup_sy, strike_sy, 0.45), strike_sy, ease_out)
			smear_alpha = 1.0
			smear_progress = 0.08 + 0.72 * ease_out
			if is_low:
				sand_scuff_alpha = 1.0
			elif is_thrust:
				sand_scuff_alpha = 0.65 * ease_out
		else:
			var rec_u := clampf((_state_time - active_end) / rec, 0.0, 1.0)
			if rec_u < SWING_FOLLOW_SMEAR_FRAC:
				phase = "follow_through"
				var ft := rec_u / maxf(SWING_FOLLOW_SMEAR_FRAC, 0.001)
				var ease_f := ft * ft * (3.0 - 2.0 * ft)
				if _attack_outcome == "whiff":
					# Missed lunge carries weight forward before the fighter catches balance.
					offset_x = lerpf(peak_lunge, peak_lunge * 1.12, ease_f)
					lean_rad = lerpf(strike_lean, strike_lean * 1.18, ease_f)
				elif _attack_outcome == "blocked":
					# Blow stopped by guard rebounds the attacker back.
					offset_x = lerpf(peak_lunge, -8.0, ease_f)
					lean_rad = lerpf(strike_lean, -0.055, ease_f)
				else:
					offset_x = lerpf(peak_lunge, peak_lunge * 0.58, ease_f)
					lean_rad = lerpf(strike_lean, strike_lean * 0.55, ease_f)
				scale_x = lerpf(strike_sx, lerpf(strike_sx, 1.0, 0.40), ease_f)
				scale_y = lerpf(strike_sy, lerpf(strike_sy, 1.0, 0.40), ease_f)
				smear_alpha = 1.0 - ease_f
				smear_progress = 0.80 + 0.20 * ease_f
				if is_low:
					sand_scuff_alpha = 1.0 - ease_f
				elif is_thrust:
					sand_scuff_alpha = 0.5 * (1.0 - ease_f)
			else:
				phase = "recovery"
				var r := (rec_u - SWING_FOLLOW_SMEAR_FRAC) / maxf(1.0 - SWING_FOLLOW_SMEAR_FRAC, 0.001)
				var ease_r := r * r * (3.0 - 2.0 * r)
				if _attack_outcome == "whiff":
					var settle := sin(r * PI) * 0.025
					offset_x = lerpf(peak_lunge * 1.12, 0.0, ease_r)
					lean_rad = lerpf(strike_lean * 1.18, 0.0, ease_r) + settle
				elif _attack_outcome == "blocked":
					var settle := -sin(r * PI) * 0.020
					offset_x = lerpf(-8.0, 0.0, ease_r)
					lean_rad = lerpf(-0.055, 0.0, ease_r) + settle
				else:
					offset_x = lerpf(peak_lunge * 0.58, 0.0, ease_r)
					lean_rad = lerpf(strike_lean * 0.55, 0.0, ease_r)
				scale_x = lerpf(lerpf(strike_sx, 1.0, 0.40), 1.0, ease_r)
				scale_y = lerpf(lerpf(strike_sy, 1.0, 0.40), 1.0, ease_r)
	elif state == State.SPECIAL:
		var sig := signature_kind()
		if sig == Signature.CURVED_CUT or sig == Signature.SPEAR_THRUST:
			var is_sp := sig == Signature.SPEAR_THRUST
			attack_profile = "spear_thrust" if is_sp else "hook"
			smear_band_y = -148.0 if is_sp else -178.0  # ASSUMED
			var w := THRUST_WINDUP if is_sp else CUT_WINDUP
			var a := THRUST_ACTIVE if is_sp else CUT_ACTIVE
			var r := (THRUST_RECOVERY if is_sp else CUT_RECOVERY) / maxf(skill, 0.5)
			var a_end := w + a
			var peak := 36.0 if is_sp else 26.0         # ASSUMED
			var coil := -TELL_SIG_BACK_PX                       # ASSUMED (Job 96 review): deep signature draw-back
			var s_lean := 0.13 if is_sp else 0.12       # ASSUMED
			if _state_time < w:
				phase = "windup"
				var u := clampf(_state_time / maxf(w, 0.001), 0.0, 1.0)
				var e := _tell_envelope(u)
				offset_x = coil * e
				lean_rad = TELL_SIG_LEAN_RAD * e
				scale_y = lerpf(1.0, TELL_SIG_CROUCH_SY, e)
				if u >= 0.04:
					glint_alpha = _tell_glint_alpha(u)
					glint_kind = "signature"
					glint_pos = Vector2(-16.0, -162.0 if is_sp else -188.0)
			elif _state_time < a_end:
				phase = "active"
				var u := clampf((_state_time - w) / maxf(a, 0.001), 0.0, 1.0)
				var e := 1.0 - pow(1.0 - u, 3.0)
				offset_x = lerpf(-2.0, peak, e)
				lean_rad = lerpf(0.02, s_lean, e)
				scale_y = 1.0
				scale_x = 1.0
				smear_alpha = 1.0
				smear_progress = 0.10 + 0.75 * e
				sand_scuff_alpha = 0.85 * e if is_sp else 0.45 * e
			else:
				var ru := clampf((_state_time - a_end) / maxf(r, 0.001), 0.0, 1.0)
				phase = "follow_through" if ru < SWING_FOLLOW_SMEAR_FRAC else "recovery"
				var e := ru * ru * (3.0 - 2.0 * ru)
				offset_x = lerpf(peak, 0.0, e)
				lean_rad = lerpf(s_lean, 0.0, e)
				scale_y = 1.0
				scale_x = 1.0
				if ru < SWING_FOLLOW_SMEAR_FRAC:
					smear_alpha = 1.0 - (ru / SWING_FOLLOW_SMEAR_FRAC)
					smear_progress = 0.85 + 0.15 * (ru / SWING_FOLLOW_SMEAR_FRAC)
					sand_scuff_alpha = (0.7 if is_sp else 0.35) * smear_alpha
		elif sig == Signature.NET:
			attack_profile = "net_cast"
			smear_band_y = -168.0  # ASSUMED: chest-to-head sweeping cast arc
			if _state_time < NET_WINDUP:
				phase = "windup"
				var u := clampf(_state_time / maxf(NET_WINDUP, 0.001), 0.0, 1.0)
				var e := _tell_envelope(u)
				offset_x = -26.0 * e  # ASSUMED (Job 96 review): wide back-swing, readable on iPhone
				lean_rad = TELL_SIG_LEAN_RAD * e
				scale_y = lerpf(1.0, TELL_SIG_CROUCH_SY, e)
				if u >= 0.04:
					glint_alpha = _tell_glint_alpha(u)
					glint_kind = "signature"
					glint_pos = Vector2(-18.0, -166.0)
			else:
				var ru := clampf((_state_time - NET_WINDUP) / maxf(NET_RECOVERY / maxf(skill, 0.5), 0.001), 0.0, 1.0)
				phase = "follow_through" if ru < 0.45 else "recovery"
				var e := ru * ru * (3.0 - 2.0 * ru)
				offset_x = lerpf(20.0, 0.0, e)
				lean_rad = lerpf(0.11, 0.0, e)
				scale_y = 1.0
				scale_x = 1.0
				if ru < 0.45:
					smear_alpha = 1.0 - (ru / 0.45)
					smear_progress = ru / 0.45
		elif sig == Signature.SHIELD_BASH:
			attack_profile = "shield_bash"
			smear_band_y = -132.0  # ASSUMED: shield-face blunt shockwave height
			var bash_end := BASH_WINDUP + BASH_STEP
			var bash_rec := BASH_RECOVERY / maxf(skill, 0.5)
			if _state_time < BASH_WINDUP:
				phase = "windup"
				var u := clampf(_state_time / maxf(BASH_WINDUP, 0.001), 0.0, 1.0)
				var e := _tell_envelope(u)
				offset_x = -24.0 * e
				lean_rad = TELL_SIG_LEAN_RAD * e
				scale_y = lerpf(1.0, TELL_SIG_CROUCH_SY, e)
				if u >= 0.04:
					glint_alpha = _tell_glint_alpha(u)
					glint_kind = "signature"
					glint_pos = Vector2(18.0, -132.0)
			elif _state_time < bash_end:
				phase = "active"
				var u := clampf((_state_time - BASH_WINDUP) / maxf(BASH_STEP, 0.001), 0.0, 1.0)
				var e := 1.0 - pow(1.0 - u, 3.0)
				offset_x = lerpf(-2.0, BASH_LUNGE_PX, e)
				lean_rad = lerpf(0.02, 0.105, e)
				scale_y = 1.0
				scale_x = 1.0
				smear_alpha = 1.0
				smear_progress = 0.15 + 0.70 * e
				sand_scuff_alpha = 0.85
			else:
				var ru := clampf((_state_time - bash_end) / maxf(bash_rec, 0.001), 0.0, 1.0)
				phase = "follow_through" if ru < 0.35 else "recovery"
				var e := ru * ru * (3.0 - 2.0 * ru)
				offset_x = lerpf(BASH_LUNGE_PX, 0.0, e)
				lean_rad = lerpf(0.105, 0.0, e)
				scale_y = 1.0
				scale_x = 1.0
				if ru < 0.35:
					smear_alpha = 1.0 - (ru / 0.35)
					smear_progress = 0.85 + 0.15 * (ru / 0.35)
					sand_scuff_alpha = 0.7 * smear_alpha
		elif sig == Signature.CHARGE:
			attack_profile = "charge"
			smear_band_y = -126.0  # ASSUMED: aggressive low-mid shoulder ram wake
			var rush_end := CHARGE_WINDUP + _charge_rush_time()
			var c_rec := CHARGE_RECOVERY / maxf(skill, 0.5)
			if _state_time < CHARGE_WINDUP:
				phase = "windup"
				var u := clampf(_state_time / maxf(CHARGE_WINDUP, 0.001), 0.0, 1.0)
				var e := _tell_envelope(u)
				if u >= 0.04:
					glint_alpha = _tell_glint_alpha(u)
					glint_kind = "signature"
					glint_pos = Vector2(18.0, -132.0)
				offset_x = -TELL_SIG_BACK_PX * e   # ASSUMED (Job 96 review): charge coils back like other signatures
				lean_rad = TELL_SIG_LEAN_RAD * e   # ASSUMED (Job 96 review): deep lean back before the charge
				scale_y = lerpf(1.0, TELL_SIG_CROUCH_SY, e)
				scale_x = 1.0
			elif _state_time < rush_end:
				phase = "active"
				var u := clampf((_state_time - CHARGE_WINDUP) / maxf(_charge_rush_time(), 0.001), 0.0, 1.0)
				var e := 1.0 - pow(1.0 - u, 2.0)
				offset_x = lerpf(6.0, CHARGE_LUNGE_PX, e)
				lean_rad = lerpf(0.10, CHARGE_LEAN_RAD, e)
				scale_y = 1.0
				scale_x = 1.0
				smear_alpha = 0.95
				smear_progress = clampf(u, 0.0, 1.0)
				sand_scuff_alpha = 1.0
			else:
				var ru := clampf((_state_time - rush_end) / maxf(c_rec, 0.001), 0.0, 1.0)
				phase = "follow_through" if ru < 0.30 else "recovery"
				var e := ru * ru * (3.0 - 2.0 * ru)
				offset_x = lerpf(CHARGE_LUNGE_PX, 0.0, e)
				lean_rad = lerpf(CHARGE_LEAN_RAD, 0.0, e)
				scale_y = 1.0
				scale_x = 1.0
				if ru < 0.30:
					smear_alpha = 0.8 * (1.0 - ru / 0.30)
					smear_progress = 1.0
					sand_scuff_alpha = 0.85 * (1.0 - ru / 0.30)
	elif state == State.BLOCK:
		phase = "block"
		var b := clampf(_block_age / 0.08, 0.0, 1.0)
		var eb := 1.0 - pow(1.0 - b, 2.0)
		if block_height == AttackKind.LOW:
			# Job 88: Low Guard frame 8 shows the crouched guard without deformation.
			offset_x = -4.0 * eb
			lean_rad = 0.035 * eb
			scale_y = 1.0
			scale_x = 1.0
		else:
			# Job 88: High Guard frame 7 shows the raised guard without deformation.
			offset_x = -6.0 * eb
			lean_rad = -0.045 * eb
			scale_y = 1.0
			scale_x = 1.0
	elif state == State.HURT:
		phase = "hurt"
		var hu := clampf(_state_time / maxf(_hurt_duration, 0.001), 0.0, 1.0)
		var recoil := 1.0 - hu * hu
		offset_x = -9.0 * recoil
		lean_rad = -0.12 * recoil
	elif state == State.WALK:
		# Job 87: calm grounded weight-shift (~2.3 Hz) with zero upward floating hover.
		phase = "step"
		var fwd := 1.0 if (_walk_anim_dir * float(facing) > 0.0) else -1.0
		var beat := absf(sin(_walk_anim_phase * TAU))
		offset_y = 0.0
		scale_y = 1.0 - 0.024 * beat  # ASSUMED: subtle weight-bearing compression into the sand
		scale_x = 1.0 + 0.014 * beat  # ASSUMED
		lean_rad = fwd * 0.032 * sin(_walk_anim_phase * TAU)  # ASSUMED
	elif state == State.IDLE:
		# Job 87: grounded chest breathing via foot-anchored scale_y (zero vertical hover!).
		var fat := _physique_fatigue_level()
		var rate := 3.6 if fat > 0.35 else 1.8
		offset_y = 0.0
		scale_y = 1.0 + sin(_breathe_time * rate) * (0.008 + 0.008 * fat)  # ASSUMED

	if _hitstop_timer > 0.0 and _hitstop_shake_amp > 0.0:
		var pulse := 1.0 if fmod(_hitstop_timer * 120.0, 2.0) < 1.0 else -1.0
		offset_x += pulse * _hitstop_shake_amp

	return {
		"phase": phase,
		"offset_x": offset_x,
		"offset_y": maxf(offset_y, 0.0),
		"lean_rad": lean_rad,
		"scale_x": scale_x,
		"scale_y": scale_y,
		"smear_alpha": clampf(smear_alpha, 0.0, 1.0),
		"smear_progress": clampf(smear_progress, 0.0, 1.0),
		"attack_profile": attack_profile,
		"smear_band_y": smear_band_y,
		"sand_scuff_alpha": clampf(sand_scuff_alpha, 0.0, 1.0),
		"glint_alpha": clampf(glint_alpha, 0.0, 1.0),
		"glint_pos": glint_pos,
		"glint_kind": glint_kind,
		"hitstop": _hitstop_timer,
	}


func weapon_smear_alpha() -> float:
	return float(swing_motion_state()["smear_alpha"])


## Job 87: Crisp pixel-snapped boot-level sand scuff dust puffs right at y = 0
## (FLOOR_Y) during low attacks, charges, shield bashes, and heavy thrust lunges
## so boots visibly grip and kick the arena sand.
func _draw_boot_sand_scuff(motion: Dictionary) -> void:
	var a: float = float(motion["sand_scuff_alpha"])
	if a <= 0.04:
		return
	var ox: float = float(motion["offset_x"])
	var prog: float = float(motion["smear_progress"])
	var px := OPT3_SCALE
	var sand_hi := Color(0.93, 0.84, 0.62, a * 0.82)
	var sand_mid := Color(0.82, 0.69, 0.45, a * 0.72)
	var sand_dark := Color(0.66, 0.52, 0.32, a * 0.58)
	# Rear push-off boot kick-up (behind anchor) + lead boot forward scuff.
	var puffs := [
		{"x": -52.0 + ox * 0.4 - prog * 18.0, "y": -2.0 - prog * 10.0, "w": 3.0, "h": 2.0, "c": sand_mid},
		{"x": -66.0 + ox * 0.3 - prog * 26.0, "y": -6.0 - prog * 16.0, "w": 2.0, "h": 2.0, "c": sand_hi},
		{"x": -40.0 + ox * 0.5 - prog * 10.0, "y": 0.0, "w": 4.0, "h": 1.5, "c": sand_dark},
		{"x": 42.0 + ox * 0.9 + prog * 14.0, "y": -3.0 - prog * 8.0, "w": 3.0, "h": 2.0, "c": sand_hi},
		{"x": 58.0 + ox * 0.95 + prog * 22.0, "y": -1.0 - prog * 5.0, "w": 2.0, "h": 1.5, "c": sand_mid},
	]
	for pf in puffs:
		var sx_p := floorf(float(pf["x"]) / px) * px
		var sy_p := floorf(float(pf["y"]) / px) * px
		draw_rect(Rect2(sx_p, sy_p, float(pf["w"]) * px, float(pf["h"]) * px), pf["c"])


## Job 86 & 87: Crisp 16-bit pixel-snapped weapon motion-blur / smear / shockwave
## tailored to each attack profile (Low Sweep, Low Thrust, High Overhead Cleave,
## Horizontal Thrust, Shield Bash Shockwave, Thraex Hook, Net Cast, Charge Wake).
func _draw_weapon_smear(motion: Dictionary) -> void:
	var alpha: float = float(motion["smear_alpha"])
	if alpha <= 0.02:
		return
	var prog: float = float(motion["smear_progress"])
	var ox: float = float(motion["offset_x"])
	var profile: String = String(motion["attack_profile"])
	var band_y: float = float(motion["smear_band_y"])
	var px := OPT3_SCALE  # 1 native Option 3 pixel = ~2.667 screen px

	var c_lead := Color(0.96, 0.94, 0.88, alpha * 0.92)
	var c_mid := Color(0.90, 0.69, 0.30, alpha * 0.74)
	var c_tail := Color(0.72, 0.42, 0.17, alpha * 0.46)
	if family_friendly_sprites:
		c_lead = Color(0.32, 0.84, 1.0, alpha * 0.92)
		c_mid = Color(1.0, 0.88, 0.28, alpha * 0.80)
		c_tail = Color(1.0, 0.42, 0.55, alpha * 0.54)

	match profile:
		"net_cast":
			# Broad sweeping woven-rope cast arc at chest-to-head height.
			var net_c := Color(0.91, 0.84, 0.66, alpha * 0.86) if not family_friendly_sprites else c_mid
			var knot_c := Color(0.72, 0.60, 0.40, alpha * 0.72) if not family_friendly_sprites else c_lead
			var pivot := Vector2(18.0 + ox, band_y)
			for i in 12:
				var f := float(i) / 11.0
				var ang := lerpf(-2.25, 0.52, f * (0.35 + 0.65 * prog))
				var rad := 82.0 + 22.0 * f
				var p := pivot + Vector2(cos(ang) * rad, sin(ang) * rad * 0.72)
				var sx_p := floorf(p.x / px) * px
				var sy_p := floorf(p.y / px) * px
				draw_rect(Rect2(sx_p, sy_p, px * 2.0, px * 2.0), net_c)
				if i % 2 == 0:
					var p2 := pivot + Vector2(cos(ang) * (rad - 12.0), sin(ang) * (rad - 12.0) * 0.72)
					draw_rect(Rect2(floorf(p2.x / px) * px, floorf(p2.y / px) * px, px * 1.5, px * 1.5), knot_c)
			return

		"shield_bash":
			# Wide blunt curved shockwave + dust burst right in front of the shield rim (NO sword slash!).
			var rim_x := 56.0 + ox + prog * 18.0
			var rim_y := band_y
			var shock_c := Color(0.95, 0.89, 0.74, alpha * 0.90) if not family_friendly_sprites else c_lead
			var dust_c := Color(0.84, 0.72, 0.48, alpha * 0.65) if not family_friendly_sprites else c_mid
			for ring in 2:
				var r_x := 22.0 + float(ring) * 16.0 + prog * 14.0
				var r_y := 54.0 + float(ring) * 10.0
				var col := shock_c if ring == 0 else dust_c
				for i in 11:
					var f := float(i) / 10.0
					var ang := lerpf(-1.05, 1.05, f)
					var p := Vector2(rim_x + cos(ang) * r_x, rim_y + sin(ang) * r_y)
					draw_rect(Rect2(floorf(p.x / px) * px, floorf(p.y / px) * px, px * 2.5, px * 2.5), col)
			# Horizontal blunt impact bursts
			for k in [-26.0, 0.0, 26.0]:
				var bx := floorf((rim_x + 28.0 + prog * 16.0) / px) * px
				var by := floorf((rim_y + k) / px) * px
				draw_rect(Rect2(bx, by, px * 4.0, px * 1.5), dust_c)
			return

		"charge":
			# Forward shoulder-ram air-wake speed lines (blunt forward drive).
			var wake_c := Color(0.92, 0.86, 0.70, alpha * 0.78) if not family_friendly_sprites else c_lead
			var wake_tail := Color(0.82, 0.68, 0.44, alpha * 0.48) if not family_friendly_sprites else c_mid
			for row_i in 4:
				var dy := (float(row_i) - 1.5) * 26.0
				var line_len := (72.0 - absf(dy) * 0.6) * (0.5 + 0.5 * prog)
				var sx_p := floorf((44.0 + ox - line_len) / px) * px
				var sy_p := floorf((band_y + dy) / px) * px
				draw_rect(Rect2(sx_p, sy_p, floorf(line_len / px) * px, px * 1.5), wake_c if row_i == 1 or row_i == 2 else wake_tail)
			return

		"high_thrust", "low_thrust", "spear_thrust":
			# Razor-sharp horizontal piercing speed-streaks & tip flash — zero curved slash arc!
			var base_y := band_y
			var reach_len := 158.0 if profile == "spear_thrust" else (146.0 if (gladiator_class == GladiatorClass.HOPLOMACHUS or gladiator_class == GladiatorClass.RETIARIUS) else 110.0)
			if profile == "low_thrust":
				reach_len = 104.0
			var tip_x := 48.0 + ox + reach_len * (0.35 + 0.65 * prog)
			var streaks := [
				{"dy": -3.0 * px, "len": reach_len * 0.52, "col": c_tail, "h": 1.0},
				{"dy": -1.0 * px, "len": reach_len * 0.84, "col": c_mid, "h": 2.0},
				{"dy": 0.0, "len": reach_len * 1.0, "col": c_lead, "h": 2.0},
				{"dy": 2.0 * px, "len": reach_len * 0.64, "col": c_mid, "h": 1.0},
				{"dy": 4.0 * px, "len": reach_len * 0.38, "col": c_tail, "h": 1.0},
			]
			for st in streaks:
				var w := floorf(float(st["len"]) / px) * px
				var sx_p := floorf((tip_x - w) / px) * px
				var sy_p := floorf((base_y + float(st["dy"])) / px) * px
				draw_rect(Rect2(sx_p, sy_p, w, float(st["h"]) * px), st["col"])
			# Crisp diamond spear/blade tip flash
			var gx := floorf(tip_x / px) * px
			var gy := floorf((base_y - px) / px) * px
			draw_rect(Rect2(gx, gy, 3.5 * px, 3.0 * px), c_lead)
			draw_rect(Rect2(gx + 3.0 * px, floorf(base_y / px) * px, 2.0 * px, px), c_lead)
			return

		"low_sweep":
			# Unmistakable LOW shin/knee-level sweeping crescent right above the sand!
			var pivot := Vector2(18.0 + ox, band_y)
			var a_start := 2.15
			var a_end := -0.24
			var head_ang := lerpf(a_start, a_end, prog)
			var tail_ang := lerpf(a_start, head_ang, 0.24)
			var steps := 15
			for i in steps:
				var t := float(i) / float(steps - 1)
				var ang := lerpf(tail_ang, head_ang, t)
				var rx := 116.0 + sin(t * PI) * 14.0
				var ry := 34.0 + sin(t * PI) * 6.0
				var col := c_lead if t > 0.65 else (c_mid if t > 0.30 else c_tail)
				var thick := 4 if t > 0.65 else (3 if t > 0.30 else 2)
				for band in thick:
					var scale_b := 1.0 - float(band) * 0.09
					var p := pivot + Vector2(cos(ang) * rx * scale_b, sin(ang) * ry * scale_b)
					p.y = minf(p.y, -4.0)  # Skims right above the sand, never below floor
					var sx_p := floorf(p.x / px) * px
					var sy_p := floorf(p.y / px) * px
					var bcol := col if band == 0 else (c_mid if band == 1 else c_tail)
					draw_rect(Rect2(sx_p, sy_p, px * 2.0, px * 2.0), bcol)
			return

		"hook":
			# Thraex sica: tight overhead-and-inward curling sickle arc around opponent's shield edge.
			var pivot := Vector2(22.0 + ox, band_y)
			var a_start := -2.35
			var a_end := 0.42
			var head_ang := lerpf(a_start, a_end, prog)
			var tail_ang := lerpf(a_start, head_ang, 0.26)
			var steps := 15
			for i in steps:
				var t := float(i) / float(steps - 1)
				var ang := lerpf(tail_ang, head_ang, t)
				# Curls sharply inward at the tip like a curved sica hook
				var curl_in := maxf(0.0, (t - 0.60) / 0.40) * 26.0
				var r_outer := 104.0 - curl_in + sin(t * PI) * 10.0
				var col := c_lead if t > 0.65 else (c_mid if t > 0.30 else c_tail)
				var thick := 4 if t > 0.65 else (3 if t > 0.30 else 2)
				for band in thick:
					var rr := r_outer - float(band) * px * 1.4
					var p := pivot + Vector2(cos(ang) * rr - curl_in * 0.45, sin(ang) * rr * 0.86)
					draw_rect(Rect2(floorf(p.x / px) * px, floorf(p.y / px) * px, px * 2.0, px * 2.0), col if band == 0 else (c_mid if band == 1 else c_tail))
			return

		_:
			# "high_cleave": Steep high overhead-to-shoulder diagonal crescent arc!
			var pivot := Vector2(10.0 + ox, -162.0)
			var a_start := -2.28  # High above helmet/crest (~y = -245)
			var a_end := 0.18     # Down across shoulder/chest (~y = -142)
			var head_ang := lerpf(a_start, a_end, prog)
			var tail_ang := lerpf(a_start, head_ang, 0.26)
			var steps := 15
			for i in steps:
				var t := float(i) / float(steps - 1)
				var ang := lerpf(tail_ang, head_ang, t)
				var r_outer := 112.0 + sin(t * PI) * 14.0
				var col := c_lead if t > 0.68 else (c_mid if t > 0.32 else c_tail)
				var thick := 4 if t > 0.68 else (3 if t > 0.32 else 2)
				for band in thick:
					var rr := r_outer - float(band) * px * 1.45
					var p := pivot + Vector2(cos(ang) * rr, sin(ang) * rr * 0.88)
					var sx_p := floorf(p.x / px) * px
					var sy_p := floorf(p.y / px) * px
					var bcol := col if band == 0 else (c_mid if band == 1 else c_tail)
					draw_rect(Rect2(sx_p, sy_p, px * 2.0, px * 2.0), bcol)


func set_modular_murmillo(enabled: bool, cfg: Dictionary = {}) -> void:
	use_modular_murmillo = enabled
	if not cfg.is_empty():
		modular_murmillo_config = cfg.duplicate(true)
	elif enabled and modular_murmillo_config.is_empty():
		modular_murmillo_config = MurmilloModular.default_config()
	queue_redraw()


func play_get_up(duration: float = 0.65) -> void:
	_get_up_timer = maxf(duration, 0.1)
	queue_redraw()


func _effective_modular_murmillo_config() -> Dictionary:
	var cfg := modular_murmillo_config.duplicate(true) if not modular_murmillo_config.is_empty() else MurmilloModular.default_config()
	cfg["team_color"] = body_color
	return cfg


## Job 96 review: tell envelope — rises to the full pose by TELL_RISE_FRAC, holds
## until TELL_HOLD_END_FRAC, then eases back out before the strike.
func _tell_envelope(u: float) -> float:
	if u < TELL_RISE_FRAC:
		var c := u / TELL_RISE_FRAC
		return c * c * (3.0 - 2.0 * c)
	if u < TELL_HOLD_END_FRAC:
		return 1.0
	var s := (u - TELL_HOLD_END_FRAC) / (1.0 - TELL_HOLD_END_FRAC)
	return 1.0 - s * s


## Job 96 review: glint lit for the whole wind-up, with a gentle pulse.
func _tell_glint_alpha(u: float) -> float:
	var fade_in := clampf(u / 0.10, 0.0, 1.0)
	var fade_out := clampf((1.0 - u) / 0.08, 0.0, 1.0)
	var pulse := 0.86 + 0.14 * sin(u * TAU * 2.0)
	return fade_in * fade_out * pulse


## Weapon-tip anchors measured on the actual pixels of each existing sprite frame.
## Frames 3/26: HIGH; 5/28: LOW; 3/7/31: signature. No new art.
const WINDUP_WEAPON_TIPS := {
	"builds/athletic/hoplomachus_sheet.png": {3: Vector2(112, 41), 5: Vector2(12, 108), 7: Vector2(80, 67), 26: Vector2(113, 42), 28: Vector2(104, 103), 31: Vector2(117, 60)},
	"builds/athletic/murmillo_sheet.png": {3: Vector2(37, 21), 5: Vector2(18, 102), 7: Vector2(19, 79), 26: Vector2(108, 27), 28: Vector2(93, 96), 31: Vector2(62, 87)},
	"builds/athletic/provocator_sheet.png": {3: Vector2(106, 19), 5: Vector2(17, 101), 7: Vector2(16, 82), 26: Vector2(105, 26), 28: Vector2(100, 87), 31: Vector2(18, 89)},
	"builds/athletic/retiarius_sheet.png": {3: Vector2(112, 41), 5: Vector2(113, 100), 7: Vector2(17, 25), 26: Vector2(110, 42), 28: Vector2(108, 108), 31: Vector2(64, 97)},
	"builds/athletic/secutor_sheet.png": {3: Vector2(71, 22), 5: Vector2(15, 100), 7: Vector2(20, 81), 26: Vector2(71, 19), 28: Vector2(105, 97), 31: Vector2(73, 83)},
	"builds/athletic/thraex_sheet.png": {3: Vector2(65, 22), 5: Vector2(15, 103), 7: Vector2(19, 72), 26: Vector2(105, 26), 28: Vector2(103, 92), 31: Vector2(101, 61)},
	"builds/heavy/hoplomachus_sheet.png": {3: Vector2(118, 39), 5: Vector2(4, 108), 7: Vector2(82, 66), 26: Vector2(120, 40), 28: Vector2(109, 103), 31: Vector2(124, 59)},
	"builds/heavy/murmillo_sheet.png": {3: Vector2(34, 19), 5: Vector2(12, 102), 7: Vector2(12, 78), 26: Vector2(114, 25), 28: Vector2(97, 95), 31: Vector2(62, 86)},
	"builds/heavy/provocator_sheet.png": {3: Vector2(112, 17), 5: Vector2(10, 101), 7: Vector2(10, 81), 26: Vector2(111, 24), 28: Vector2(105, 86), 31: Vector2(12, 88)},
	"builds/heavy/retiarius_sheet.png": {3: Vector2(119, 39), 5: Vector2(121, 100), 7: Vector2(12, 23), 26: Vector2(116, 40), 28: Vector2(115, 108), 31: Vector2(65, 96)},
	"builds/heavy/secutor_sheet.png": {3: Vector2(72, 20), 5: Vector2(8, 100), 7: Vector2(14, 80), 26: Vector2(73, 17), 28: Vector2(111, 96), 31: Vector2(74, 82)},
	"builds/heavy/thraex_sheet.png": {3: Vector2(65, 20), 5: Vector2(8, 103), 7: Vector2(12, 71), 26: Vector2(111, 24), 28: Vector2(108, 91), 31: Vector2(106, 60)},
	"builds/lean/hoplomachus_sheet.png": {3: Vector2(108, 41), 5: Vector2(16, 108), 7: Vector2(79, 67), 26: Vector2(109, 42), 28: Vector2(100, 103), 31: Vector2(112, 60)},
	"builds/lean/murmillo_sheet.png": {3: Vector2(39, 21), 5: Vector2(22, 102), 7: Vector2(22, 79), 26: Vector2(104, 27), 28: Vector2(91, 96), 31: Vector2(62, 87)},
	"builds/lean/provocator_sheet.png": {3: Vector2(103, 19), 5: Vector2(21, 101), 7: Vector2(20, 82), 26: Vector2(102, 26), 28: Vector2(97, 87), 31: Vector2(22, 89)},
	"builds/lean/retiarius_sheet.png": {3: Vector2(108, 41), 5: Vector2(109, 100), 7: Vector2(21, 25), 26: Vector2(106, 42), 28: Vector2(105, 108), 31: Vector2(64, 97)},
	"builds/lean/secutor_sheet.png": {3: Vector2(70, 22), 5: Vector2(19, 100), 7: Vector2(24, 81), 26: Vector2(71, 19), 28: Vector2(102, 97), 31: Vector2(73, 83)},
	"builds/lean/thraex_sheet.png": {3: Vector2(65, 22), 5: Vector2(19, 103), 7: Vector2(22, 72), 26: Vector2(102, 26), 28: Vector2(100, 92), 31: Vector2(99, 61)},
	"family_friendly/sheets/hoplomachus_sheet.png": {3: Vector2(104, 16), 5: Vector2(16, 109), 7: Vector2(20, 87), 26: Vector2(118, 45), 28: Vector2(107, 102), 31: Vector2(121, 68)},
	"family_friendly/sheets/murmillo_sheet.png": {3: Vector2(50, 17), 5: Vector2(36, 92), 7: Vector2(29, 57), 26: Vector2(97, 34), 28: Vector2(108, 82), 31: Vector2(23, 55)},
	"family_friendly/sheets/provocator_sheet.png": {3: Vector2(50, 12), 5: Vector2(9, 104), 7: Vector2(15, 89), 26: Vector2(106, 20), 28: Vector2(100, 108), 31: Vector2(45, 90)},
	"family_friendly/sheets/retiarius_sheet.png": {3: Vector2(32, 20), 5: Vector2(113, 78), 7: Vector2(29, 31), 26: Vector2(110, 45), 28: Vector2(106, 110), 31: Vector2(62, 99)},
	"family_friendly/sheets/secutor_sheet.png": {3: Vector2(69, 16), 5: Vector2(11, 103), 7: Vector2(17, 86), 26: Vector2(68, 14), 28: Vector2(109, 104), 31: Vector2(58, 85)},
	"family_friendly/sheets/thraex_sheet.png": {3: Vector2(56, 11), 5: Vector2(7, 107), 7: Vector2(21, 59), 26: Vector2(108, 18), 28: Vector2(114, 113), 31: Vector2(68, 26)},
	"heights/average/hoplomachus_sheet.png": {3: Vector2(112, 41), 5: Vector2(12, 108), 7: Vector2(80, 67), 26: Vector2(113, 42), 28: Vector2(104, 103), 31: Vector2(117, 60)},
	"heights/average/murmillo_sheet.png": {3: Vector2(37, 21), 5: Vector2(18, 102), 7: Vector2(19, 79), 26: Vector2(108, 27), 28: Vector2(93, 96), 31: Vector2(62, 87)},
	"heights/average/provocator_sheet.png": {3: Vector2(106, 19), 5: Vector2(17, 101), 7: Vector2(16, 82), 26: Vector2(105, 26), 28: Vector2(100, 87), 31: Vector2(18, 89)},
	"heights/average/retiarius_sheet.png": {3: Vector2(112, 41), 5: Vector2(113, 100), 7: Vector2(17, 25), 26: Vector2(110, 42), 28: Vector2(108, 108), 31: Vector2(64, 97)},
	"heights/average/secutor_sheet.png": {3: Vector2(71, 22), 5: Vector2(15, 100), 7: Vector2(20, 81), 26: Vector2(71, 19), 28: Vector2(105, 97), 31: Vector2(73, 83)},
	"heights/average/thraex_sheet.png": {3: Vector2(65, 22), 5: Vector2(15, 103), 7: Vector2(19, 72), 26: Vector2(105, 26), 28: Vector2(103, 92), 31: Vector2(101, 61)},
	"heights/short/hoplomachus_sheet.png": {3: Vector2(108, 51), 5: Vector2(15, 109), 7: Vector2(79, 73), 26: Vector2(110, 51), 28: Vector2(101, 105), 31: Vector2(114, 67)},
	"heights/short/murmillo_sheet.png": {3: Vector2(39, 33), 5: Vector2(21, 104), 7: Vector2(22, 84), 26: Vector2(106, 38), 28: Vector2(92, 99), 31: Vector2(62, 91)},
	"heights/short/provocator_sheet.png": {3: Vector2(104, 31), 5: Vector2(20, 103), 7: Vector2(20, 87), 26: Vector2(102, 37), 28: Vector2(97, 91), 31: Vector2(22, 92)},
	"heights/short/retiarius_sheet.png": {3: Vector2(109, 51), 5: Vector2(111, 102), 7: Vector2(21, 36), 26: Vector2(106, 51), 28: Vector2(106, 109), 31: Vector2(65, 100)},
	"heights/short/secutor_sheet.png": {3: Vector2(71, 34), 5: Vector2(18, 102), 7: Vector2(23, 86), 26: Vector2(71, 31), 28: Vector2(102, 100), 31: Vector2(73, 88)},
	"heights/short/thraex_sheet.png": {3: Vector2(64, 34), 5: Vector2(18, 105), 7: Vector2(22, 78), 26: Vector2(102, 37), 28: Vector2(100, 95), 31: Vector2(98, 68)},
	"heights/tall/hoplomachus_sheet.png": {3: Vector2(113, 35), 5: Vector2(10, 107), 7: Vector2(80, 63), 26: Vector2(114, 35), 28: Vector2(104, 102), 31: Vector2(118, 55)},
	"heights/tall/murmillo_sheet.png": {3: Vector2(36, 13), 5: Vector2(17, 101), 7: Vector2(18, 76), 26: Vector2(110, 20), 28: Vector2(95, 94), 31: Vector2(61, 84)},
	"heights/tall/provocator_sheet.png": {3: Vector2(108, 11), 5: Vector2(16, 100), 7: Vector2(15, 79), 26: Vector2(106, 18), 28: Vector2(101, 84), 31: Vector2(17, 86)},
	"heights/tall/retiarius_sheet.png": {3: Vector2(113, 35), 5: Vector2(115, 98), 7: Vector2(16, 17), 26: Vector2(111, 36), 28: Vector2(110, 107), 31: Vector2(65, 95)},
	"heights/tall/secutor_sheet.png": {3: Vector2(71, 14), 5: Vector2(14, 99), 7: Vector2(19, 78), 26: Vector2(72, 11), 28: Vector2(106, 95), 31: Vector2(74, 80)},
	"heights/tall/thraex_sheet.png": {3: Vector2(65, 14), 5: Vector2(14, 102), 7: Vector2(18, 68), 26: Vector2(106, 18), 28: Vector2(104, 90), 31: Vector2(102, 56)},
	"sheets/hoplomachus_sheet.png": {3: Vector2(109, 41), 5: Vector2(12, 108), 7: Vector2(80, 67), 26: Vector2(116, 42), 28: Vector2(107, 103), 31: Vector2(118, 60)},
	"sheets/murmillo_sheet.png": {3: Vector2(35, 21), 5: Vector2(18, 102), 7: Vector2(19, 79), 26: Vector2(111, 27), 28: Vector2(90, 96), 31: Vector2(57, 87)},
	"sheets/provocator_sheet.png": {3: Vector2(104, 19), 5: Vector2(17, 101), 7: Vector2(16, 82), 26: Vector2(105, 26), 28: Vector2(98, 87), 31: Vector2(13, 89)},
	"sheets/retiarius_sheet.png": {3: Vector2(110, 41), 5: Vector2(113, 100), 7: Vector2(17, 25), 26: Vector2(114, 42), 28: Vector2(103, 108), 31: Vector2(73, 97)},
	"sheets/secutor_sheet.png": {3: Vector2(69, 22), 5: Vector2(15, 100), 7: Vector2(20, 81), 26: Vector2(67, 19), 28: Vector2(105, 97), 31: Vector2(66, 83)},
	"sheets/thraex_sheet.png": {3: Vector2(63, 22), 5: Vector2(15, 103), 7: Vector2(19, 72), 26: Vector2(109, 26), 28: Vector2(109, 92), 31: Vector2(100, 61)},
}

## Weapon tip of the specified rendered frame, in fighter-local pixels
## (before the swing offset / lean transform). Returns Vector2.INF if unknown.
func _windup_weapon_tip_local(rendered: String = "") -> Vector2:
	var modular := rendered == "modular"
	if rendered == "":
		modular = use_modular_murmillo and gladiator_class == GladiatorClass.MURMILLO and not family_friendly_sprites
	if rendered == "legacy":
		return Vector2.INF
	if modular:
		var cfg := _effective_modular_murmillo_config()
		var midx := MurmilloModular.frame_index_for(self)
		var tip := MurmilloModular.weapon_tip_px(cfg, midx)
		if tip.x < 0.0:
			return Vector2.INF
		var msc := OPT3_SCALE / MurmilloModular.resolution_scale()
		return (tip - MurmilloModular.anchor()) * msc
	var path := option3_sheet_path()
	var key := path.trim_prefix("res://assets/art/fighters/")
	if not WINDUP_WEAPON_TIPS.has(key):
		return Vector2.INF
	var idx := option3_frame_index()
	var per_frame: Dictionary = WINDUP_WEAPON_TIPS[key]
	if not per_frame.has(idx):
		return Vector2.INF
	var t: Vector2 = per_frame[idx]
	var ps := physique_scale()
	var sx := OPT3_SCALE
	var sy := OPT3_SCALE
	if path.find("/builds/") >= 0:
		sy = OPT3_SCALE * ps.y
	elif path.find("/heights/") >= 0:
		sx = OPT3_SCALE * ps.x
	else:
		sx = OPT3_SCALE * ps.x
		sy = OPT3_SCALE * ps.y
	return Vector2((t.x + 0.5 - OPT3_ANCHOR.x) * sx, (t.y + 0.5 - OPT3_ANCHOR.y) * sy)


func _tell_flash_color(motion: Dictionary) -> Color:
	var a: float = float(motion.get("glint_alpha", 0.0))
	match str(motion.get("glint_kind", "none")):
		"low": return Color(1.0, 0.70, 0.26, 0.85 * a)
		"signature": return Color(1.0, 0.85, 0.25, 0.85 * a)
		_: return Color(0.90, 0.95, 1.0, 0.85 * a)


func _px_rect(cx: float, cy: float, w: float, h: float, col: Color, px: float) -> void:
	var x := floorf((cx - w * 0.5) / px) * px
	var y := floorf((cy - h * 0.5) / px) * px
	draw_rect(Rect2(x, y, maxf(px, roundf(w / px) * px), maxf(px, roundf(h / px) * px)), col)


## Job 97: foot-anchored horizontal shear transform.
## Whole-sprite rotation pivots around (ox, 0) and pushes one foot 20-45 px
## below the shadow and sand while lifting the other foot off the floor.
## A horizontal shear anchored at y = 0 keeps every point on the floor line
## strictly at y = oy while preserving the readable upper-body lean.
func _fighter_pose_transform(ox: float, oy: float, lean_rad: float, sx: float, sy: float) -> Transform2D:
	var sh_x := -sin(clampf(lean_rad, -0.45, 0.45)) * sy
	return Transform2D(Vector2(sx, 0.0), Vector2(sh_x, sy), Vector2(ox, oy))


## Job 96 review: larger pixel-art glint anchored on the weapon tip, lit for the
## whole wind-up. HIGH = tall white-steel cross, LOW = wide amber horizontal
## glint, SIGNATURE = golden diamond / X flare. Each shape is distinct.
func _draw_windup_glint(motion: Dictionary, rendered: String = "") -> void:
	var a: float = float(motion.get("glint_alpha", 0.0))
	if a <= 0.02:
		return
	var kind: String = str(motion.get("glint_kind", "none"))
	var tip := _windup_weapon_tip_local(rendered)
	if not tip.is_finite():
		return
	var sx: float = float(motion.get("scale_x", 1.0))
	var sy: float = float(motion.get("scale_y", 1.0))
	var lean: float = float(motion.get("lean_rad", 0.0))
	var pos := _fighter_pose_transform(float(motion.get("offset_x", 0.0)), float(motion.get("offset_y", 0.0)), lean, sx, sy) * tip
	var px := OPT3_SCALE  # one native pixel
	var k := 0.85 + 0.15 * a
	if kind == "low":
		# LOW: wide, flat amber glint along the low weapon.
		var amber := Color(1.0, 0.70, 0.26, 0.95 * a)
		var pale := Color(1.0, 0.93, 0.70, 0.98 * a)
		var white := Color(1.0, 1.0, 0.95, a)
		_px_rect(pos.x, pos.y, 17.0 * px * k, 3.0 * px, amber, px)
		_px_rect(pos.x, pos.y, 11.0 * px * k, 1.0 * px, pale, px)
		_px_rect(pos.x, pos.y, 3.0 * px, 5.0 * px * k, amber, px)
		_px_rect(pos.x, pos.y, 2.0 * px, 2.0 * px, white, px)
	elif kind == "signature":
		# SIGNATURE: golden diamond with diagonal rays (X), clearly not a cross.
		var gold := Color(1.0, 0.78, 0.22, 0.95 * a)
		var pale := Color(1.0, 0.95, 0.66, 0.98 * a)
		var white := Color(1.0, 1.0, 0.92, a)
		var r := 8.0 * px * k
		for i in 13:
			var d := (float(i) - 6.0) * px * 1.0
			var wdt := (7.0 - absf(float(i) - 6.0)) * px * 0.9 * k
			_px_rect(pos.x, pos.y + d, wdt, px, gold, px)
		for i in range(7, 12):
			var d := float(i) * px
			for sgn_x in [-1.0, 1.0]:
				for sgn_y in [-1.0, 1.0]:
					_px_rect(pos.x + sgn_x * d, pos.y + sgn_y * d, px * 1.2, px * 1.2, pale, px)
		_px_rect(pos.x, pos.y, 3.0 * px, 3.0 * px, white, px)
	else:
		# HIGH: tall white-steel cross.
		var steel := Color(0.80, 0.90, 1.0, 0.95 * a)
		var white := Color(1.0, 1.0, 1.0, a)
		_px_rect(pos.x, pos.y, 3.0 * px, 17.0 * px * k, steel, px)
		_px_rect(pos.x, pos.y, 1.0 * px, 11.0 * px * k, white, px)
		_px_rect(pos.x, pos.y, 9.0 * px * k, 3.0 * px, steel, px)
		_px_rect(pos.x, pos.y, 3.0 * px, 3.0 * px, white, px)


func _draw_modular_murmillo() -> bool:
	var cfg := _effective_modular_murmillo_config()
	var idx := MurmilloModular.frame_index_for(self)
	var tex := MurmilloModular.get_frame_texture(cfg, idx)
	if tex == null:
		return false
	var src := MurmilloModular.frame_rect(idx)
	var anc := MurmilloModular.anchor()
	var fsz := MurmilloModular.frame_size()
	# Keep exact same world size regardless of modular atlas resolution (1.5x sharper).
	var sc := OPT3_SCALE / MurmilloModular.resolution_scale()
	var dest := Rect2(-anc.x * sc, -anc.y * sc, fsz.x * sc, fsz.y * sc)
	var mod := Color(1.0, 1.0, 1.0, 0.76) if state == State.DODGE else Color.WHITE
	# P3 (Job 95): clearly readable tired posture using existing frames —
	# pronounced knee-bend slump, forward hunch, deeper slow heave, and dimmed winded tone.
	var motion := swing_motion_state()
	var ox: float = float(motion["offset_x"])
	var oy: float = float(motion["offset_y"])
	var lean: float = float(motion["lean_rad"])
	var pose_sx: float = float(motion["scale_x"])
	var pose_sy: float = float(motion["scale_y"])
	var fat := _physique_fatigue_level()
	var apply_tired := fat > 0.35 and (state == State.IDLE or state == State.WALK) and not victory_pose and not appeal_pose
	if apply_tired:
		var tired_t := clampf((fat - 0.35) / 0.65, 0.0, 1.0)
		var heave := sin(_breathe_time * 2.4) * 0.032 * tired_t
		pose_sy *= 1.0 - 0.115 * tired_t + heave
		pose_sx *= 1.0 + 0.058 * tired_t - heave * 0.5
		lean += 0.145 * tired_t
		ox += 6.0 * tired_t
		mod = mod.lerp(Color(0.84, 0.79, 0.77, mod.a), 0.52 * tired_t)
	draw_set_transform_matrix(_fighter_pose_transform(ox, oy, lean, pose_sx, pose_sy))
	draw_texture_rect_region(tex, dest, src, mod)
	if float(motion.get("glint_alpha", 0.0)) > 0.02 and not _windup_weapon_tip_local("modular").is_finite():
		var weapon_flash := MurmilloModular.get_weapon_tell_texture(cfg, idx)
		if weapon_flash != null:
			draw_texture_rect_region(weapon_flash, dest, src, _tell_flash_color(motion))
	if _flash > 0.0:
		var ftex := MurmilloModular.get_frame_flash_texture(cfg, idx)
		if ftex != null:
			var flash_alpha := clampf(_flash / FLASH_TIME, 0.0, 1.0)
			draw_texture_rect_region(ftex, dest, src, Color(1.0, 1.0, 1.0, flash_alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_boot_sand_scuff(motion)
	_draw_weapon_smear(motion)
	_draw_windup_glint(motion, "modular")
	return true


func _draw_option3_fighter() -> bool:
	if use_modular_murmillo and gladiator_class == GladiatorClass.MURMILLO and not family_friendly_sprites:
		if _draw_modular_murmillo():
			if _physique_fatigue_level() >= 0.45:
				_draw_physique_cues(physique_scale())
			return true
	var path := option3_sheet_path()
	var tex := _option3_texture_for(path, body_color)
	if tex == null:
		return false
	var idx := option3_frame_index()
	var src := option3_frame_rect(idx)
	var ps := physique_scale()
	var sx := OPT3_SCALE
	var sy := OPT3_SCALE
	if path.find("/builds/") >= 0:
		sy = OPT3_SCALE * ps.y
	elif path.find("/heights/") >= 0:
		sx = OPT3_SCALE * ps.x
	else:
		sx = OPT3_SCALE * ps.x
		sy = OPT3_SCALE * ps.y
	var motion := swing_motion_state()
	var ox: float = float(motion["offset_x"])
	var oy: float = float(motion["offset_y"])
	var lean: float = float(motion["lean_rad"])
	var pose_sx: float = float(motion["scale_x"])
	var pose_sy: float = float(motion["scale_y"])
	var dest := Rect2(
		-OPT3_ANCHOR.x * sx,
		-OPT3_ANCHOR.y * sy,
		OPT3_FRAME_W * sx,
		OPT3_FRAME_H * sy
	)
	var mod := Color(1.0, 1.0, 1.0, 0.72) if state == State.DODGE else Color.WHITE
	# Job 97: foot-anchored horizontal shear keeps both soles planted on FLOOR_Y = 661.0 at every lean angle.
	draw_set_transform_matrix(_fighter_pose_transform(ox, oy, lean, pose_sx, pose_sy))
	draw_texture_rect_region(tex, dest, src, mod)
	if _flash > 0.0:
		var ftex := _option3_flash_texture(path)
		if ftex != null:
			var flash_alpha := clampf(_flash / FLASH_TIME, 0.0, 1.0)
			draw_texture_rect_region(ftex, dest, src, Color(1.0, 1.0, 1.0, flash_alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_boot_sand_scuff(motion)
	_draw_weapon_smear(motion)
	_draw_windup_glint(motion, "option3")
	_draw_physique_cues(ps)
	return true

func _draw() -> void:
	_draw_shadow()
	if use_option3_sprites and (gladiator_class == GladiatorClass.MURMILLO or TYPE_SHEETS.has(gladiator_class)):
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if _draw_option3_fighter():
			_draw_spark()
			_draw_flying_net()
			if is_tangled() and state != State.DEAD:
				_draw_tangle_net()
			_draw_net_break_particles()
			return
	if gladiator_class == GladiatorClass.MURMILLO or TYPE_SHEETS.has(gladiator_class):
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if victory_pose and state != State.DEAD:
			_draw_victory_pose()
		elif appeal_pose:
			_draw_appeal_pose()
		elif gladiator_class == GladiatorClass.MURMILLO:
			_draw_pixel_murmillo()
		else:
			_draw_pixel_type()
		_draw_windup_glint(swing_motion_state(), "legacy")
		_draw_spark()
		_draw_flying_net()
		if is_tangled() and state != State.DEAD:
			_draw_tangle_net()
		_draw_net_break_particles()
		return
	if state == State.DEAD:
		# Lying on the sand: turn the whole drawing a quarter turn.
		draw_set_transform(Vector2(0, -18), -PI / 2.0, Vector2.ONE)
	elif state == State.DODGE:
		# Rolling: draw squashed and low.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.15, 0.55))
	_draw_body()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_spark()
	_draw_flying_net()
	if is_tangled() and state != State.DEAD:
		_draw_tangle_net()
	_draw_net_break_particles()


## Colours turn white during the hit flash and see-through while rolling.
func _tint(color: Color) -> Color:
	var c := color.lerp(Color.WHITE, _flash / FLASH_TIME)
	if state == State.DODGE:
		c.a = 0.6
	return c


## Job 25: crisp pixel-art ground shadow (stepped oval made of 4 px rows)
## that follows the fighter: it slides forward with a thrust lunge, spreads
## out low and wide during a roll, and stretches along the body of a fallen
## gladiator. Drawn in local space, so it mirrors with the facing.
## Sprint 1: torn net cords flying off when the 3rd cut breaks the net.
func _draw_net_break_particles() -> void:
	if _net_break_fx <= 0.0:
		return
	var t := 1.0 - _net_break_fx / 0.45
	for i in 8:
		var ang := -PI * 0.9 + float(i) * PI * 0.8 / 7.0
		var dist := 20.0 + t * 70.0
		var pos := Vector2(cos(ang) * dist, -100.0 + sin(ang) * dist + t * t * 60.0)
		draw_line(pos, pos + Vector2(6, -4), Color(0.92, 0.87, 0.7, 1.0 - t), 2.5)


## Job 87: Computes the two-layer sunlit Roman arena contact shadow geometry
## directly beneath the fighter's soles (aligned to Option 3 boot span).
func ground_shadow_spec() -> Dictionary:
	var motion := swing_motion_state()
	var m_ox: float = float(motion["offset_x"])
	var pose_sx: float = float(motion["scale_x"])
	var half_w := 88.0 if use_option3_sprites else 54.0  # ASSUMED: matches ~170-187 px Option 3 boot span
	var half_h := 11.0 if use_option3_sprites else 8.0   # ASSUMED
	var centre := Vector2((-10.0 if use_option3_sprites else 0.0) + m_ox, 2.0)  # Job 97: shadow tracks feet 1:1
	var outer_alpha := SHADOW_OUTER_COLOR.a
	var inner_alpha := SHADOW_INNER_COLOR.a

	if state == State.DODGE:
		half_w = 94.0 if use_option3_sprites else 58.0
		half_h = 8.0
		outer_alpha *= 0.80
		inner_alpha *= 0.72
	elif state == State.DEAD:
		half_w = 116.0 if use_option3_sprites else 84.0
		half_h = 12.0
		centre.x = 22.0
	elif state == State.HURT:
		half_w = 80.0 if use_option3_sprites else 46.0
	else:
		half_w *= pose_sx
		var prof := String(motion["attack_profile"])
		if prof == "low_sweep" or prof == "low_thrust":
			half_w += 10.0  # ASSUMED: wider planted crouch footprint
			half_h += 1.5
		elif prof == "charge" or prof == "shield_bash":
			half_w += 8.0

	return {
		"centre": centre,
		"outer_half_w": half_w,
		"outer_half_h": half_h,
		"inner_half_w": half_w * 0.72,  # ASSUMED
		"inner_half_h": half_h * 0.50,  # ASSUMED
		"outer_alpha": outer_alpha,
		"inner_alpha": inner_alpha,
		"two_layer": true,
	}


func _draw_shadow_oval(centre: Vector2, half_w: float, half_h: float, pixel: float, colour: Color) -> void:
	var rows := maxi(1, int(round(half_h * 2.0 / pixel)))
	for r in rows:
		var y := centre.y - half_h + float(r) * pixel
		var mid := (y - centre.y + pixel * 0.5) / maxf(half_h, 0.001)
		var w := half_w * sqrt(maxf(0.0, 1.0 - mid * mid))
		w = floorf(w / pixel) * pixel
		if w <= 0.0:
			continue
		draw_rect(Rect2(floorf((centre.x - w) / pixel) * pixel, floorf(y / pixel) * pixel, w * 2.0, pixel), colour)


func _draw_shadow() -> void:
	var spec := ground_shadow_spec()
	var centre: Vector2 = spec["centre"]
	var pixel := 4.0
	var outer_col := Color(SHADOW_OUTER_COLOR.r, SHADOW_OUTER_COLOR.g, SHADOW_OUTER_COLOR.b, float(spec["outer_alpha"]))
	var inner_col := Color(SHADOW_INNER_COLOR.r, SHADOW_INNER_COLOR.g, SHADOW_INNER_COLOR.b, float(spec["inner_alpha"]))
	# Layer 1: Wide sunlit warm-umber outer shadow across full stance width.
	_draw_shadow_oval(centre, float(spec["outer_half_w"]), float(spec["outer_half_h"]), pixel, outer_col)
	# Layer 2: Darker inner contact occlusion directly under the soles/sandals.
	var inner_centre := Vector2(centre.x, centre.y - 1.0)
	_draw_shadow_oval(inner_centre, float(spec["inner_half_w"]), float(spec["inner_half_h"]), pixel, inner_col)
	# Twin sandal contact pads when standing/fighting so boots visibly press into the sand.
	if use_option3_sprites and state != State.DEAD and state != State.DODGE:
		var hw: float = float(spec["outer_half_w"])
		var sole_col := SHADOW_SOLE_COLOR
		_draw_shadow_oval(Vector2(centre.x - hw * 0.44, 0.0), 22.0, 3.5, pixel, sole_col)
		_draw_shadow_oval(Vector2(centre.x + hw * 0.40, 0.0), 22.0, 3.5, pixel, sole_col)


## How far the body sits lower in the fighting stance (bent knees).
const STANCE_DROP := 12.0


## True when the fighter is drawn in the fighting stance: always, except when
## lying on the sand or rolling.
func _in_stance() -> bool:
	return state != State.DEAD and state != State.DODGE


## How far the upper body is lowered right now.
func _drop() -> float:
	return STANCE_DROP if _in_stance() else 0.0


func _draw_body() -> void:
	var skin := _tint(Color(0.87, 0.69, 0.53))
	var cloth := _tint(body_color)
	var dark := _tint(body_color.darkened(0.45))
	var d := _drop()

	if _in_stance():
		_draw_stance_legs(skin)
	else:
		draw_rect(Rect2(-18, -62, 14, 62), skin)  # back leg
		draw_rect(Rect2(4, -62, 14, 62), skin)    # front leg
	draw_rect(Rect2(-18, -128 + d, 36, 52), skin) # chest
	draw_rect(Rect2(-22, -80 + d, 44, 26), cloth) # loincloth (subligaculum)
	draw_rect(Rect2(-22, -84 + d, 44, 8), dark)   # belt (balteus)
	draw_circle(Vector2(0, -145 + d), 16, skin)   # head

	match gladiator_class:
		GladiatorClass.MURMILLO:
			_draw_murmillo(cloth, dark)
		GladiatorClass.SECUTOR:
			_draw_murmillo(cloth, dark, true)
		GladiatorClass.THRAEX:
			_draw_thraex(cloth, dark)
		GladiatorClass.HOPLOMACHUS:
			_draw_hoplomachus(cloth, dark)
		GladiatorClass.PROVOCATOR:
			_draw_provocator(cloth, dark)
		_:
			_draw_retiarius(cloth, dark)


## Fighting stance: legs apart, knees bent, one foot in front of the other.
## During a combat step the feet move in turn, so it reads as a step and not
## as a slide. The leading foot moves first, then the other foot follows.
func _draw_stance_legs(skin: Color) -> void:
	var d := STANCE_DROP
	var back_foot := Vector2(-30, -3)
	var front_foot := Vector2(28, -3)
	if _stepping:
		var t := clampf(_step_time / _step_duration, 0.0, 1.0)
		# Towards the opponent in local drawing coordinates (+x is in front).
		var local_dir := _step_dir * float(facing)
		var reach_out := 18.0
		if local_dir > 0.0:
			# Forward step: front foot reaches ahead, back foot follows.
			front_foot.x += reach_out * sin(PI * minf(t * 1.4, 1.0))
			back_foot.x += reach_out * 0.7 * sin(PI * clampf((t - 0.3) / 0.7, 0.0, 1.0))
			front_foot.y -= 5.0 * sin(PI * minf(t * 1.4, 1.0))
		else:
			# Backward step: back foot reaches back, front foot follows.
			back_foot.x -= reach_out * sin(PI * minf(t * 1.4, 1.0))
			front_foot.x -= reach_out * 0.7 * sin(PI * clampf((t - 0.3) / 0.7, 0.0, 1.0))
			back_foot.y -= 5.0 * sin(PI * minf(t * 1.4, 1.0))

	var back_hip := Vector2(-7, -56 + d)
	var front_hip := Vector2(5, -56 + d)
	var back_knee := back_hip.lerp(back_foot, 0.5) + Vector2(-11, -2)
	var front_knee := front_hip.lerp(front_foot, 0.5) + Vector2(11, -2)

	_draw_limb(back_hip, back_knee, 13.0, skin.darkened(0.12))
	_draw_limb(back_knee, back_foot, 11.0, skin.darkened(0.12))
	_draw_limb(back_foot, back_foot + Vector2(-9, 1), 7.0, skin.darkened(0.12))
	_draw_limb(front_hip, front_knee, 13.0, skin)
	_draw_limb(front_knee, front_foot, 11.0, skin)
	_draw_limb(front_foot, front_foot + Vector2(10, 1), 7.0, skin)
	var metal := _tint(Color(0.72, 0.72, 0.74))
	if _has_front_greave():
		# Greave on the front shin.
		_draw_limb(front_knee.lerp(front_foot, 0.15), front_foot.lerp(front_knee, 0.1),
			12.0, metal)
	if _has_two_long_greaves():
		# Two long greaves, from above the knee down to the foot.
		_draw_limb(back_hip.lerp(back_knee, 0.55), back_foot.lerp(back_knee, 0.1), 12.0, metal.darkened(0.12))
		_draw_limb(front_hip.lerp(front_knee, 0.55), front_foot.lerp(front_knee, 0.1), 12.0, metal)


## Murmillo, secutor and provocator wear one short greave on the front leg.
func _has_front_greave() -> bool:
	return gladiator_class in [GladiatorClass.MURMILLO, GladiatorClass.SECUTOR, GladiatorClass.PROVOCATOR]


## Thraex and hoplomachus carry a small shield, so they wear two long greaves.
func _has_two_long_greaves() -> bool:
	return gladiator_class in [GladiatorClass.THRAEX, GladiatorClass.HOPLOMACHUS]


## A thick line with round ends, used for arms and bent legs.
func _draw_limb(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	draw_line(a, b, color, width)
	draw_circle(a, width * 0.5, color)
	draw_circle(b, width * 0.5, color)


## Blend two weapon poses. The weapon turns along the shorter arc, so it
## rotates instead of jumping or shrinking through the middle.
func _blend_pose(from_pose: Dictionary, to_pose: Dictionary, t: float) -> Dictionary:
	t = clampf(t, 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)  # slow at the start and at the end
	var from_dir: Vector2 = from_pose["direction"]
	var to_dir: Vector2 = to_pose["direction"]
	var angle := lerp_angle(from_dir.angle(), to_dir.angle(), t)
	return {
		"hand": (from_pose["hand"] as Vector2).lerp(to_pose["hand"], t),
		"direction": Vector2.from_angle(angle),
	}


## Where the weapon hand is and which way the weapon points, for each pose.
## An attack moves smoothly: guard to the pull-back, pull-back to the strike,
## then back to guard while recovering.
func _weapon_pose() -> Dictionary:
	var guard := {"hand": Vector2(24, -110), "direction": Vector2(0.45, -0.9).normalized()}
	var hand := Vector2(24, -110)          # guard up, ready
	var direction := Vector2(0.45, -0.9)
	match state:
		State.ATTACK:
			var data: Dictionary = attack_timing(_current_attack)
			var pulled: Dictionary
			var struck: Dictionary
			if _current_attack == AttackKind.HIGH:
				pulled = {"hand": Vector2(-6, -142), "direction": Vector2(-0.4, -1.0)}
				struck = {"hand": Vector2(34, -128), "direction": Vector2(1.0, -0.08)}
			else:
				pulled = {"hand": Vector2(-8, -90), "direction": Vector2(-1.0, 0.3)}
				struck = {"hand": Vector2(34, -70), "direction": Vector2(1.0, 0.35)}
			var pullback: float = data["pullback"]
			var windup: float = data["windup"]
			var active_end: float = windup + data["active"]
			var total: float = active_end + data["recovery"]
			var pose: Dictionary
			if _state_time < pullback:
				pose = _blend_pose(guard, pulled, _state_time / maxf(pullback, 0.001))
			elif _state_time < windup:
				pose = _blend_pose(pulled, struck, (_state_time - pullback) / maxf(windup - pullback, 0.001))
			elif _state_time < active_end:
				pose = struck
			else:
				pose = _blend_pose(struck, guard, (_state_time - active_end) / maxf(total - active_end, 0.001))
			hand = pose["hand"]
			direction = pose["direction"]
		State.BLOCK:
			if block_height == AttackKind.LOW:
				hand = Vector2(16, -66)          # weapon held low
				direction = Vector2(1.0, 0.25)
			else:
				hand = Vector2(14, -108)
				direction = Vector2(0.15, -1.0)
		State.HURT:
			hand = Vector2(2, -104)
			direction = Vector2(-0.6, -0.8)
	hand.y += _drop()
	return {"hand": hand, "direction": direction.normalized()}


func _draw_arm_to(hand: Vector2) -> void:
	draw_line(Vector2(8, -122 + _drop()), hand, _tint(Color(0.87, 0.69, 0.53)), 9.0)


## Murmillo: big helmet with a fish crest, large shield, short sword.
## Secutor: the same gear, but a round smooth helmet with two small eye holes
## and no crest, so the net cannot catch on it.
func _draw_murmillo(cloth: Color, dark: Color, secutor := false) -> void:
	var metal := _tint(Color(0.72, 0.72, 0.74))
	var d := _drop()
	if not _in_stance():
		draw_rect(Rect2(4, -40, 14, 40), metal)                   # greave on front leg
	if secutor:
		draw_circle(Vector2(0, -146 + d), 20, metal)              # round smooth helmet
		draw_circle(Vector2(7, -150 + d), 2.6, Color(0.08, 0.06, 0.05))   # small eye holes
		draw_circle(Vector2(14, -149 + d), 2.6, Color(0.08, 0.06, 0.05))
	else:
		draw_circle(Vector2(0, -147 + d), 20, metal)              # helmet
		draw_rect(Rect2(6, -156 + d, 14, 16), metal.darkened(0.35))   # visor grille
		draw_colored_polygon(PackedVector2Array([                 # fish-like crest
			Vector2(-16, -162 + d), Vector2(10, -164 + d), Vector2(-2, -192 + d), Vector2(-26, -180 + d)]), cloth)

	var pose := _weapon_pose()
	var hand: Vector2 = pose["hand"]
	var blade_tip: Vector2 = hand + pose["direction"] * 48.0
	var shield := Rect2(16, -150 + d, 16, 78)  # shield held up in guard, raised 16 px (was -134)
	if state == State.SPECIAL:
		shield = Rect2(34, -154 + d, 18, 92)   # shield charge: shield pushed forward
	if state == State.BLOCK:
		if block_height == AttackKind.LOW:
			shield = Rect2(30, -92 + d, 18, 92)   # shield lowered to cover the legs
		else:
			shield = Rect2(30, -158 + d, 18, 92)  # shield pushed forward and up

	var draw_sword := func() -> void:
		_draw_arm_to(hand)
		draw_line(hand, blade_tip, _tint(Color(0.85, 0.85, 0.9)), 6.0)  # gladius
		draw_line(hand - pose["direction"].orthogonal() * 8.0,
			hand + pose["direction"].orthogonal() * 8.0, dark, 4.0)     # hilt guard
	var draw_shield := func() -> void:
		draw_rect(shield, dark)                                        # scutum
		draw_rect(shield.grow(-3), cloth)
		draw_circle(shield.get_center(), 6, _tint(Color(0.9, 0.75, 0.3))) # metal boss

	# Draw the shield on top while blocking so it is clearly raised.
	if state == State.BLOCK:
		draw_sword.call()
		draw_shield.call()
	else:
		draw_shield.call()
		draw_sword.call()


## Draws a curved blade (the sica) from the hand along a direction.
func _draw_curved_blade(hand: Vector2, direction: Vector2, length: float, color: Color) -> void:
	var side := direction.orthogonal()
	var points := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		# Straight near the hand, bending forward toward the tip.
		points.append(hand + direction * length * t + side * length * 0.45 * t * t)
	draw_polyline(points, color, 5.0)


## Thraex: griffin-crest helmet, small shield, short curved sword, two long greaves.
func _draw_thraex(cloth: Color, dark: Color) -> void:
	var metal := _tint(Color(0.72, 0.72, 0.74))
	var d := _drop()
	if not _in_stance():
		draw_rect(Rect2(-16, -62, 12, 62), metal.darkened(0.12))  # long greaves
		draw_rect(Rect2(5, -62, 12, 62), metal)
	draw_circle(Vector2(0, -147 + d), 20, metal)                  # helmet
	draw_rect(Rect2(-22, -152 + d, 42, 5), metal.darkened(0.2))   # broad brim
	draw_rect(Rect2(6, -150 + d, 13, 14), metal.darkened(0.35))   # visor grille
	draw_colored_polygon(PackedVector2Array([                     # griffin crest, head bent forward
		Vector2(-14, -164 + d), Vector2(4, -166 + d), Vector2(2, -186 + d),
		Vector2(16, -190 + d), Vector2(8, -196 + d), Vector2(-6, -188 + d),
		Vector2(-20, -176 + d)]), cloth)

	var pose := _weapon_pose()
	var hand: Vector2 = pose["hand"]
	var direction: Vector2 = pose["direction"]
	if state == State.SPECIAL:
		# Curved cut: the sica swings out and hooks around.
		var t := clampf(_state_time / (CUT_WINDUP + CUT_ACTIVE), 0.0, 1.0)
		if _state_time < CUT_WINDUP:
			hand = Vector2(-8, -136 + d)
			direction = Vector2(-0.8, -0.6).normalized()
		else:
			hand = Vector2(36, -118 + d)
			direction = Vector2(0.9, 0.45).normalized().rotated(0.6 * (1.0 - t))
	var shield := Rect2(18, -136 + d, 15, 46)  # small parmula
	if state == State.BLOCK:
		shield = Rect2(30, -80 + d, 15, 46) if block_height == AttackKind.LOW else Rect2(30, -146 + d, 15, 46)
	var draw_sword := func() -> void:
		_draw_arm_to(hand)
		_draw_curved_blade(hand, direction, 30.0, _tint(Color(0.85, 0.85, 0.9)))
	var draw_shield := func() -> void:
		draw_rect(shield, dark)
		draw_rect(shield.grow(-3), cloth)
		draw_circle(shield.get_center(), 4, _tint(Color(0.9, 0.75, 0.3)))
	if state == State.BLOCK:
		draw_sword.call()
		draw_shield.call()
	else:
		draw_shield.call()
		draw_sword.call()


## Hoplomachus: plumed helmet, small round shield, spear, two long greaves.
func _draw_hoplomachus(cloth: Color, dark: Color) -> void:
	var metal := _tint(Color(0.72, 0.72, 0.74))
	var d := _drop()
	if not _in_stance():
		draw_rect(Rect2(-16, -62, 12, 62), metal.darkened(0.12))  # long greaves
		draw_rect(Rect2(5, -62, 12, 62), metal)
	draw_circle(Vector2(0, -147 + d), 20, metal)                  # helmet
	draw_rect(Rect2(8, -156 + d, 10, 22), metal.darkened(0.3))    # cheek and nose guard
	draw_colored_polygon(PackedVector2Array([                     # tall plume, falling back
		Vector2(-6, -166 + d), Vector2(6, -166 + d), Vector2(2, -190 + d),
		Vector2(-16, -196 + d), Vector2(-30, -184 + d), Vector2(-18, -180 + d)]), cloth)

	var pose := _weapon_pose()
	var hand: Vector2 = pose["hand"]
	var direction: Vector2 = pose["direction"]
	if state == State.SPECIAL:
		# Spear thrust: pulled back, then level and straight forward.
		if _state_time < THRUST_WINDUP:
			hand = Vector2(4, -104 + d)
		else:
			hand = Vector2(40, -112 + d)
		direction = Vector2(1.0, 0.0)
	var tip := hand + direction * 130.0
	var butt := hand - direction * 45.0

	var shield_centre := Vector2(22, -112 + d)
	if state == State.BLOCK:
		shield_centre = Vector2(34, -66 + d) if block_height == AttackKind.LOW else Vector2(34, -128 + d)
	var draw_spear := func() -> void:
		_draw_arm_to(hand)
		draw_line(butt, tip, _tint(Color(0.55, 0.38, 0.2)), 4.0)
		draw_colored_polygon(PackedVector2Array([
			tip - direction.orthogonal() * 4.0, tip + direction * 14.0,
			tip + direction.orthogonal() * 4.0]), metal)
	var draw_shield := func() -> void:
		draw_circle(shield_centre, 22, dark)
		draw_circle(shield_centre, 19, cloth)
		draw_circle(shield_centre, 5, _tint(Color(0.9, 0.75, 0.3)))
	if state == State.BLOCK:
		draw_spear.call()
		draw_shield.call()
	else:
		draw_shield.call()
		draw_spear.call()


## Provocator: visored helmet without crest, breastplate, tall rectangular
## shield, gladius.
func _draw_provocator(cloth: Color, dark: Color) -> void:
	var metal := _tint(Color(0.72, 0.72, 0.74))
	var d := _drop()
	if not _in_stance():
		draw_rect(Rect2(4, -40, 14, 40), metal)                   # greave on front leg
	draw_rect(Rect2(-17, -126 + d, 34, 34), metal.darkened(0.1))  # breastplate (cardiophylax)
	draw_rect(Rect2(-17, -126 + d, 34, 34), dark, false, 2.0)
	draw_circle(Vector2(0, -147 + d), 20, metal)                  # helmet, no crest
	draw_rect(Rect2(4, -157 + d, 16, 20), metal.darkened(0.35))   # visor
	draw_line(Vector2(6, -150 + d), Vector2(18, -150 + d), metal.lightened(0.2), 2.0)
	draw_line(Vector2(6, -144 + d), Vector2(18, -144 + d), metal.lightened(0.2), 2.0)

	var pose := _weapon_pose()
	var hand: Vector2 = pose["hand"]
	var blade_tip: Vector2 = hand + pose["direction"] * 48.0
	var shield := Rect2(16, -156 + d, 16, 96)  # tall rectangular shield
	if state == State.SPECIAL:
		shield = Rect2(32, -156 + d, 18, 96)   # shield bash: shield pushed forward
	if state == State.BLOCK:
		if block_height == AttackKind.LOW:
			shield = Rect2(30, -100 + d, 18, 96)
		else:
			shield = Rect2(30, -162 + d, 18, 96)
	var draw_sword := func() -> void:
		_draw_arm_to(hand)
		draw_line(hand, blade_tip, _tint(Color(0.85, 0.85, 0.9)), 6.0)
		draw_line(hand - pose["direction"].orthogonal() * 8.0,
			hand + pose["direction"].orthogonal() * 8.0, dark, 4.0)
	var draw_shield := func() -> void:
		draw_rect(shield, dark)
		draw_rect(shield.grow(-3), cloth)
		draw_circle(shield.get_center(), 6, metal)
	if state == State.BLOCK:
		draw_sword.call()
		draw_shield.call()
	else:
		draw_shield.call()
		draw_sword.call()


## Retiarius: no helmet, shoulder guard, long trident, a net at the hip.
func _draw_retiarius(cloth: Color, dark: Color) -> void:
	var metal := _tint(Color(0.72, 0.72, 0.74))
	var hair := _tint(Color(0.3, 0.2, 0.12))
	var d := _drop()
	draw_arc(Vector2(0, -147 + d), 16, PI, TAU, 12, hair, 6.0)    # hair, no helmet
	draw_colored_polygon(PackedVector2Array([                     # galerus (shoulder guard)
		Vector2(-2, -132 + d), Vector2(20, -130 + d), Vector2(22, -112 + d), Vector2(0, -118 + d)]), metal)

	# Net bundle hanging at the back hip (not while it is in the air).
	var net_centre := Vector2(-24, -70 + d)
	if state == State.SPECIAL:
		# Swinging the net back over the shoulder before the throw.
		net_centre = Vector2(-26, -150 + d)
	if not _net_flying and not _net_caught and not _net_retracting:
		draw_circle(net_centre, 12, _tint(Color(0.85, 0.8, 0.65)))
		for offset in [-6.0, 0.0, 6.0]:
			draw_line(net_centre + Vector2(offset, -11), net_centre + Vector2(offset, 11), dark, 1.5)
			draw_line(net_centre + Vector2(-11, offset), net_centre + Vector2(11, offset), dark, 1.5)

	# Trident (fuscina): long shaft and three prongs.
	var pose := _weapon_pose()
	var hand: Vector2 = pose["hand"]
	var direction: Vector2 = pose["direction"]
	var tip := hand + direction * 105.0
	var butt := hand - direction * 35.0
	_draw_arm_to(hand)
	draw_line(butt, tip, _tint(Color(0.55, 0.38, 0.2)), 5.0)
	var side := direction.orthogonal() * 9.0
	draw_line(tip - side, tip + side, metal, 4.0)
	for prong in [-1.0, 0.0, 1.0]:
		var base: Vector2 = tip + side * prong
		draw_line(base, base + direction * 16.0, metal, 3.0)


## Impact flash and rays where a blow lands. Gold-white for a hit, steel-blue for a block.
func _draw_spark() -> void:
	if _spark_time <= 0.0:
		return
	var progress := clampf((0.15 - _spark_time) / 0.15, 0.0, 1.0)
	var fade := clampf(1.0 - progress * 0.65, 0.25, 1.0)
	var color := Color(0.80, 0.93, 1.0, fade) if _spark_was_blocked else Color(1.0, 0.93, 0.48, fade)
	var core_col := Color(1.0, 1.0, 1.0, clampf(1.0 - progress * 1.4, 0.0, 0.95))
	if core_col.a > 0.05:
		var core_r := lerpf(9.0, 3.0, progress)
		draw_circle(_spark_position, core_r, core_col)
	var size := 12.0 + 72.0 * (0.15 - _spark_time)
	var rays := 8
	for i in rays:
		var angle := TAU * float(i) / float(rays) + 0.25
		var direction := Vector2(cos(angle), sin(angle))
		var ray_len := size * (1.0 if i % 2 == 0 else 0.72)
		draw_line(_spark_position + direction * ray_len * 0.32,
			_spark_position + direction * ray_len, color, 3.5)


## Simple net shape: an outline with a few crossing lines.
func _draw_net_shape(centre: Vector2, half: Vector2, color: Color) -> void:
	var corners := PackedVector2Array([
		centre + Vector2(-half.x, -half.y), centre + Vector2(half.x, -half.y),
		centre + Vector2(half.x, half.y), centre + Vector2(-half.x, half.y)])
	draw_polyline(PackedVector2Array([corners[0], corners[1], corners[2], corners[3], corners[0]]), color, 2.0)
	for i in 3:
		var f := (i + 1) / 4.0
		draw_line(centre + Vector2(-half.x + 2.0 * half.x * f, -half.y),
			centre + Vector2(-half.x + 2.0 * half.x * f, half.y), color, 1.5)
		draw_line(centre + Vector2(-half.x, -half.y + 2.0 * half.y * f),
			centre + Vector2(half.x, -half.y + 2.0 * half.y * f), color, 1.5)


## The thrown net flying through the air, or being pulled back (drawn in this
## fighter's local space, which is mirrored by the facing, so convert world x).
func _draw_flying_net() -> void:
	if _net_flying:
		var local_x := (_net_x - position.x) * float(facing)
		_draw_net_shape(Vector2(local_x, -95.0), Vector2(26.0, 34.0), Color(0.9, 0.86, 0.7, 0.95))
		return
	if _net_caught and opponent != null and opponent.is_tangled() and not opponent.is_dead():
		_draw_net_cord(opponent.position.x)
		return
	if not _net_retracting:
		return
	var local_x := (_net_x - position.x) * float(facing)
	# Shrink a little as it comes home, and keep the tether visible.
	var t := clampf(_net_retract_time / NET_RETRACT_DURATION, 0.0, 1.0)
	var half := Vector2(lerpf(26.0, 14.0, t), lerpf(34.0, 16.0, t))
	_draw_net_cord(_net_x)
	_draw_net_shape(Vector2(local_x, lerpf(-90.0, -70.0, t)), half, Color(0.9, 0.86, 0.7, 0.95))


## Tether from the retiarius hip to a world x.
func _draw_net_cord(world_x: float) -> void:
	var hand := Vector2(-22.0, -72.0)
	var local_x := (world_x - position.x) * float(facing)
	draw_line(hand, Vector2(local_x, -88.0), Color(0.78, 0.72, 0.55, 0.9), 1.6)


## The net lying over a tangled fighter. Sprint 1: the net frays as it is cut
## (3 -> 2 -> 1 hits left), tugs on each cut, and shows the cuts still needed.
func _draw_tangle_net() -> void:
	var fade := 1.0
	var left := net_hits_left()
	var fray := float(NET_ESCAPE_HITS - left) / float(NET_ESCAPE_HITS)
	var tug := 0.0
	if _net_cut_anim > 0.0:
		tug = sin(_net_cut_anim / NET_CUT_RECOVERY * PI) * 5.0
	var col := Color(0.9, 0.86, 0.7, 0.85 * fade * (1.0 - 0.35 * fray))
	_draw_net_shape(Vector2(tug * float(facing) * 0.0, -85.0 + _drop() + tug), Vector2(34.0 + fray * 6.0, 78.0 - fray * 10.0), col)
	# Torn strands: gaps cut into the mesh grow with each cut.
	var cuts := NET_ESCAPE_HITS - left
	for i in cuts:
		var y := -120.0 + float(i) * 34.0 + _drop()
		draw_line(Vector2(-30, y), Vector2(30, y + 14.0), Color(0.08, 0.05, 0.03, 0.0), 1.0)
		draw_line(Vector2(-26 + i * 6, y - 6), Vector2(-10 + i * 6, y + 12), Color(0.95, 0.92, 0.8, 0.9), 2.0)
	if _net_cut_anim > 0.0:
		# Slash streak across the net.
		var a := _net_cut_anim / NET_CUT_RECOVERY
		draw_line(Vector2(-34, -120), Vector2(34, -50), Color(1.0, 1.0, 0.9, 0.85 * a), 3.0)
	if left > 0 and state != State.DEAD:
		# Remaining-hits indicator above the head: that many cord marks + number.
		var top := -196.0
		for i in NET_ESCAPE_HITS:
			var x := -24.0 + float(i) * 16.0
			var on := i < left
			draw_rect(Rect2(x, top, 10, 10), Color(0.95, 0.85, 0.45, 0.95) if on else Color(0.3, 0.25, 0.2, 0.7))
		# Keep the text readable when this fighter faces left (mirrored local space).
		var font := ThemeDB.fallback_font
		var mirror := -1.0 if facing < 0 else 1.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(mirror, 1.0))
		draw_string(font, Vector2(-60, top - 6), "NET x%d" % left, HORIZONTAL_ALIGNMENT_CENTER, 120, 22, Color(1.0, 0.92, 0.6))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)




# ---------------------------------------------------------------------------
# Sprint 2B (Job 37): mix-and-match helmet / armour / limbs inside the Job 26
# armour layer. GearParts says which slot painted each armour pixel; each
# pixel is taken from the tier row of its own slot. No new art is drawn.
# ---------------------------------------------------------------------------
static var _slot_part_cache: Dictionary = {}
static var _armour_slot_cache: Dictionary = {}


## Part ('H', 'A' or 'L') of every opaque Standard-tier armour pixel of one
## frame, keyed by pixel index (y * frame width + x).
static func _frame_parts(kind: int, frame: int, victory: bool) -> Dictionary:
	var key := "%d:%d:%s" % [kind, frame, victory]
	if _slot_part_cache.has(key):
		return _slot_part_cache[key]
	var out := {}
	if GearParts.PARTS.has(kind):
		var frames: Array = GearParts.PARTS[kind]
		var idx := frames.size() - 1 if victory else frame
		if idx >= 0 and idx < frames.size():
			for run in str(frames[idx]).split(",", false):
				var bits := run.split("-")
				if bits.size() != 3:
					continue
				var start := int(bits[0])
				var length := int(bits[1])
				for i in length:
					out[start + i] = bits[2]
	_slot_part_cache[key] = out
	return out


## The armour layer row for this fighter, composed from the helmet, armour
## and limbs tiers. Identical to the plain armour row when all three match.
func armour_slot_layer_image(kind: int, victory: bool) -> Image:
	var h := visible_helmet_tier()
	var a := armor_tier
	var l := visible_limbs_tier()
	if h == a and l == a:
		return victory_layer_image(kind, "armour", a) if victory else layer_image(kind, "armour", a)
	var key := "%d:%s:%d:%d:%d" % [kind, victory, h, a, l]
	if _armour_slot_cache.has(key):
		return _armour_slot_cache[key]
	var sheets: Dictionary = VICTORY_SHEETS[kind] if victory else LAYER_SHEETS[kind]
	var sheet: Texture2D = sheets["armour"]
	var full := sheet.get_image()
	full.convert(Image.FORMAT_RGBA8)
	var fs := sprite_frame_size(kind)
	var frames := 1 if victory else full.get_width() / fs.x
	var out := Image.create(full.get_width(), fs.y, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for f in frames:
		var parts := _frame_parts(kind, f, victory)
		for y in fs.y:
			for x in fs.x:
				var gx := f * fs.x + x
				var idx := y * fs.x + x
				var part := str(parts.get(idx, ""))
				var tier := a
				if part == "H":
					tier = h
				elif part == "L":
					tier = l
				elif part == "":
					# Only on the Fine Forged row: grown crest pixels are helmet.
					tier = h
				var p := full.get_pixel(gx, tier * fs.y + y)
				if p.a > 0.0:
					out.set_pixel(gx, y, p)
	_armour_slot_cache[key] = out
	return out

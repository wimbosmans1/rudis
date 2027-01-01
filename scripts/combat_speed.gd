extends RefCounted
## Job 103: CENTRAL COMBAT SPEED CONTROLS.
## Change the values below to retune the pace of the fight. Other scripts only
## read these values. All tuning values are ASSUMED (gameplay tuning).

## ASSUMED: pace above 1.0 = quicker. Speeds up walking (same stride length),
## recovery after attacks and signatures, hurt and get-up for the drawn classes.
## Wind-up lengths of the drawn classes are kept so every attack stays readable.
const GAME_SPEED := 1.10

## ASSUMED: modular Murmillo plays every clip frame at this fixed rate.
## Job 101 authored the clips at 24 fps.
const MURMILLO_CLIP_FPS := 32.0
const MURMILLO_SOURCE_FPS := 24.0  ## authored clip rate; do not tune
const MURMILLO_CLIP_RATE := MURMILLO_CLIP_FPS / MURMILLO_SOURCE_FPS

## ASSUMED: opponents react a touch slower than before Job 101 (0.28 s / 1.00x),
## and keep a slightly longer wind-up so their attacks stay readable.
const AI_REACTION := 0.30                 ## seconds, Free Play
const AI_CAREER_REACTION_SCALE := 1.07    ## multiplies each Career opponent's reaction time
const AI_ATTACK_WINDUP := 1.08            ## multiplies opponent attack wind-up

extends SceneTree
## Targeted check for job 17: each gladiator type plays differently, matching
## what it was historically good at (/workspace/rudis-research/type-strengths.md).
##   godot --headless --path . --fixed-fps 60 --script res://tests/type_strengths_test.gd

var _main: Node2D
var _failures := 0

func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1

func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame

## Sets both types, turns the controllers off, and places the fighters gap apart.
func _setup(player_kind: int, opponent_kind: int, gap: float) -> void:
	_main.menu.show_title()
	_main.start_round()
	_main.player_controller.set_physics_process(false)
	_main.player_controller.enabled = false
	_main.ai_controller.set_physics_process(false)
	_main.ai_controller.enabled = false
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	p.apply_class(player_kind)
	o.apply_class(opponent_kind)
	# Job 85 moved the arena bounds: x=640 is now the left edge, so spawning around 640
	# clamped fighters onto the left wall. Spawn around the world centre instead.
	var centre_x: float = _main.arena.world_center_x()
	p.reset(centre_x - gap / 2.0, 1)
	o.reset(centre_x + gap / 2.0, -1)
	await _wait(3)

## The attacker (player) swings at the defender (opponent). Defender may block.
## Returns the damage the defender took.
func _swing(attacker: int, defender: int, gap: float, kind: int, block: int) -> float:
	await _setup(attacker, defender, gap)
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	if block >= 0:
		o.wants_block = true
		o.block_height = block
		await _wait(2)
	p.try_attack(kind)
	await _wait(90)
	return o.max_health - o.health

## Holds a direction for the given frames and returns the distance moved.
func _walk(kind: int, dir: float, frames: int) -> float:
	await _setup(kind, Fighter.GladiatorClass.MURMILLO, 500.0)
	var p: Fighter = _main.player
	var x0 := p.position.x
	p.move_input = dir  # player faces right, so +1 is forward, -1 is back
	await _wait(frames)
	p.move_input = 0.0
	return absf(p.position.x - x0)

func _roll(kind: int) -> float:
	await _setup(kind, Fighter.GladiatorClass.MURMILLO, 500.0)
	var p: Fighter = _main.player
	var x0 := p.position.x
	p.try_dodge(-1.0)
	await _wait(30)
	return absf(p.position.x - x0)

func _run() -> void:
	await _wait(2)
	var G := Fighter.GladiatorClass
	var H := Fighter.AttackKind.HIGH
	var L := Fighter.AttackKind.LOW
	var NONE := -1

	# ---- Thraex: the curved sica reaches round a high block ----
	var thr_blocked := await _swing(G.THRAEX, G.MURMILLO, 90.0, H, H)
	var mur_blocked := await _swing(G.MURMILLO, G.MURMILLO, 90.0, H, H)
	_check(thr_blocked >= 14.0 * 0.35 - 0.01, "thraex high attack gets through a high block (%.1f damage)" % thr_blocked)
	_check(thr_blocked > mur_blocked * 2.0, "blocked thraex high attack hurts much more than a blocked murmillo one (%.1f vs %.1f)" % [thr_blocked, mur_blocked])
	var thr_low_blocked := await _swing(G.THRAEX, G.MURMILLO, 90.0, L, L)
	_check(thr_low_blocked < 9.0 * 0.2, "thraex low attack is stopped normally by a low block (%.1f)" % thr_low_blocked)
	var thr_open := await _swing(G.THRAEX, G.MURMILLO, 90.0, H, NONE)
	_check(absf(thr_open - 14.0) < 0.01, "unblocked thraex high attack is a normal 14 (%.1f)" % thr_open)

	# ---- Thraex and hoplomachus: armoured legs ----
	var low_on_thraex := await _swing(G.MURMILLO, G.THRAEX, 90.0, L, NONE)
	var low_on_mur := await _swing(G.MURMILLO, G.MURMILLO, 90.0, L, NONE)
	var high_on_thraex := await _swing(G.MURMILLO, G.THRAEX, 90.0, H, NONE)
	var low_on_hopl := await _swing(G.MURMILLO, G.HOPLOMACHUS, 90.0, L, NONE)
	_check(absf(low_on_thraex - low_on_mur * 0.6) < 0.01, "low hit on the thraex does 60 %% (%.1f vs %.1f on murmillo)" % [low_on_thraex, low_on_mur])
	_check(absf(high_on_thraex - 14.0 * 0.98) < 0.01, "high stab on the thraex does full stab damage (%.2f)" % high_on_thraex)
	_check(absf(low_on_hopl - low_on_mur * 0.6) < 0.01, "low hit on the hoplomachus does 60 %% (%.1f)" % low_on_hopl)
	var p: Fighter = _main.player
	p.apply_class(G.THRAEX)
	_check(p.block_strength_for(L) > p.block_strength_for(H) + 0.2, "thraex blocks low much better than high (%.2f vs %.2f)" % [p.block_strength_for(L), p.block_strength_for(H)])

	# ---- Hoplomachus: long spear, clumsy up close ----
	var spear_far := await _swing(G.HOPLOMACHUS, G.MURMILLO, 160.0, H, NONE)
	var spear_close := await _swing(G.HOPLOMACHUS, G.MURMILLO, 100.0, H, NONE)
	_check(spear_far > 0.0, "hoplomachus hits at 160 px, beyond every sword (%.1f)" % spear_far)
	# 160 px is inside SPEAR_CLOSE_GAP (218 px), so compare with a thrust from beyond 218 px.
	var spear_outside := await _swing(G.HOPLOMACHUS, G.MURMILLO, 250.0, H, NONE)
	_check(spear_outside > 0.0 and absf(spear_close - spear_outside * 0.5) < 0.01,
		"up close the spear does half damage (%.1f vs %.1f beyond 218 px)" % [spear_close, spear_outside])

	# ---- Provocator: breastplate ----
	var high_on_prov := await _swing(G.MURMILLO, G.PROVOCATOR, 90.0, H, NONE)
	var low_on_prov := await _swing(G.MURMILLO, G.PROVOCATOR, 90.0, L, NONE)
	var high_on_mur := await _swing(G.MURMILLO, G.MURMILLO, 90.0, H, NONE)
	_check(absf(high_on_prov - high_on_mur * 0.6) < 0.01, "high hit on the provocator does 60 %% (%.1f vs %.1f)" % [high_on_prov, high_on_mur])
	_check(absf(low_on_prov - low_on_mur) < 0.01, "low hit on the provocator is full damage (%.1f)" % low_on_prov)

	# ---- Retiarius: weak hits, takes more damage, fast, agile ----
	var ret_hit := await _swing(G.RETIARIUS, G.MURMILLO, 120.0, H, NONE)
	# Job 93 R5: at 120 px the trident is inside dagger reach, so the close penalty x0.75 applies too.
	_check(absf(ret_hit - 14.0 * 0.75 * Fighter.TRIDENT_CLOSE_SCALE) < 0.01,
		"retiarius high attack does 75 %%, and x0.75 more up close (Job 93 R5) (%.1f)" % ret_hit)
	await _setup(G.RETIARIUS, G.MURMILLO, 250.0)
	var cw: float = _main.arena.world_center_x()
	var ow: Fighter = _main.opponent
	p.position.x = cw - 125.0
	ow.position.x = cw + 125.0
	p.try_attack(H)
	await _wait(90)
	var ret_hit_far := ow.max_health - ow.health
	_check(absf(ret_hit_far - 14.0 * 0.75) < 0.01, "retiarius trident at 250 px does 75 %% (%.1f)" % ret_hit_far)
	var on_ret := await _swing(G.MURMILLO, G.RETIARIUS, 90.0, H, NONE)
	_check(absf(on_ret - 14.0 * 0.98 * 1.18) < 0.01, "unarmoured high hit on the retiarius takes 118 %% (%.2f)" % on_ret)
	var roll_ret := await _roll(G.RETIARIUS)
	var roll_hop := await _roll(G.HOPLOMACHUS)  # murmillo can no longer roll; compare with another light type
	_check(roll_ret > roll_hop * 1.25, "retiarius roll goes further (%.0f vs hoplomachus %.0f px)" % [roll_ret, roll_hop])
	var back_ret := await _walk(G.RETIARIUS, -1.0, 60)
	var back_mur := await _walk(G.MURMILLO, -1.0, 60)
	_check(back_ret > back_mur * 1.4, "retiarius backs away faster (%.0f vs %.0f px in 1 s)" % [back_ret, back_mur])

	# ---- Secutor: pursuit ----
	var fwd_sec := await _walk(G.SECUTOR, 1.0, 60)
	var fwd_mur := await _walk(G.MURMILLO, 1.0, 60)
	_check(fwd_sec > fwd_mur * 1.25, "secutor steps forward further (%.0f vs %.0f px in 1 s)" % [fwd_sec, fwd_mur])
	await _setup(G.SECUTOR, G.MURMILLO, 90.0)
	var o: Fighter = _main.opponent
	p = _main.player
	p.try_signature()
	await _wait(60)
	var push_sec: float = o.position.x - (_main.arena.world_center_x() + 45.0)
	await _setup(G.MURMILLO, G.MURMILLO, 90.0)
	o = _main.opponent
	p = _main.player
	p.try_signature()
	await _wait(60)
	var push_mur: float = o.position.x - (_main.arena.world_center_x() + 45.0)
	# Job 93 R3: the murmillo CHARGE is now SHIELD PRESS, which pushes less so the follow-up
	# STAB stays in reach. Pursuit still uses the smaller pursuit knockback (300 vs old charge 560).
	_check(push_sec > 20.0 and push_mur > 20.0,
		"secutor pursuit and murmillo shield press both push the opponent (pursuit %.0f px, press %.0f px)" % [push_sec, push_mur])
	_check(Fighter.PURSUIT_KNOCKBACK < 560.0, "pursuit knockback stays below the old murmillo charge knockback")
	p.apply_class(G.SECUTOR)
	_check(is_equal_approx(p.max_stamina, 100.0) and p.stamina_regen_scale < 1.0, "secutor tires sooner from closed helmet (stamina %.0f, refill x%.2f)" % [p.max_stamina, p.stamina_regen_scale])

	# ---- Murmillo: strongest block, endurance ----
	p.apply_class(G.MURMILLO)
	var mur_block := p.block_strength
	var strongest := true
	for k in [G.RETIARIUS, G.SECUTOR, G.THRAEX, G.HOPLOMACHUS, G.PROVOCATOR]:
		p.apply_class(k)
		if p.block_strength >= mur_block:
			strongest = false
	_check(strongest, "murmillo has the strongest high block (%.2f)" % mur_block)
	await _setup(G.MURMILLO, G.RETIARIUS, 400.0)
	p = _main.player
	o = _main.opponent
	p.stamina = 40.0
	o.stamina = 40.0
	await _wait(60)
	_check(p.stamina > o.stamina + 1.5, "murmillo recovers stamina faster (%.1f vs retiarius %.1f after 1 s)" % [p.stamina, o.stamina])

	# ---- Shared rules unchanged ----
	_check(is_equal_approx(Fighter.STEP_STAMINA_COST, 1.0) and is_equal_approx(Fighter.STEP_FORWARD_TIME, 0.125), "step timing and step cost unchanged")
	_check(is_equal_approx(Fighter.ATTACKS[H]["stamina"], 12.0) and is_equal_approx(Fighter.DODGE_COST, 14.0), "halved stamina costs unchanged")
	var wrong := await _swing(G.MURMILLO, G.MURMILLO, 90.0, L, H)
	_check(absf(wrong - 9.0) < 0.01, "high block still does not stop a low attack (%.1f)" % wrong)

	print("ALL PASSED" if _failures == 0 else "FAILED: %d" % _failures)
	quit(0 if _failures == 0 else 1)

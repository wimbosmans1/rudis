extends SceneTree
## Job 100/101: modular Murmillo clip-driven 32fps playback, smooth transitions,
## and AI opponent timing verification.
##   godot --headless --path . --fixed-fps 60 --script res://tests/job100_murmillo_playback_test.gd

var _passed := 0
var _failed := 0
var m: Node2D

func _initialize() -> void:
	_run.call_deferred()

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _setup() -> Fighter:
	var settings := root.get_node("Settings")
	settings.persist = false
	settings.set_violence_level(BloodFx.Level.FULL)
	m._apply_violence_level(BloodFx.Level.FULL, false)
	m.menu.show_free_play()
	m.start_round()
	m.player_controller.set_physics_process(false)
	m.player_controller.enabled = false
	m.ai_controller.set_physics_process(false)
	m.ai_controller.enabled = false
	if m.arena_ritual.is_active():
		m.arena_ritual.skip()
	var c: float = m.arena.world_center_x()
	m.player.apply_class(Fighter.GladiatorClass.MURMILLO)
	m.player.set_modular_murmillo(true, MurmilloModular.default_config())
	m.opponent.apply_class(Fighter.GladiatorClass.THRAEX)
	m.opponent.set_modular_murmillo(false)
	m.player.reset(c - 110.0, 1)
	m.opponent.reset(c + 110.0, -1)
	await _frames(10)
	m.player.reset(c - 110.0, 1)
	m.opponent.reset(c + 110.0, -1)
	return m.player

func _run() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame

	MurmilloModular.ensure_loaded()
	var moves: Dictionary = MurmilloModular._meta["moves"]
	var ct: Dictionary = MurmilloModular._meta["clip_timings"]

	# 1. High stab: clip-driven 32fps timing, plays smoothly across all frames, ends on guard.
	var p := await _setup()
	var hs_st: int = int(moves["high_stab"]["start"])
	var hs_cnt: int = int(moves["high_stab"]["count"])
	var hs_wu: int = int(ct["high_stab"]["windup_frames"])
	var seq: Array = []
	var states: Array = []
	var phases: Array = []
	var timing := {}
	for i in 100:
		if i == 10:
			p.try_attack(Fighter.AttackKind.HIGH)
			timing = p.current_attack_timing()
		await physics_frame
		seq.append(MurmilloModular.frame_index_for(p))
		states.append(p.state)
		phases.append(String(p.swing_motion_state()["phase"]))
	var atk: Array = []
	var first_active := -1
	for i in seq.size():
		if states[i] == Fighter.State.ATTACK:
			atk.append(seq[i])
			if phases[i] == "active" and first_active < 0:
				first_active = seq[i]
	_check(is_equal_approx(float(timing["windup"]), float(hs_wu) / 32.0), "high stab windup derived from clip frames (%.3fs)" % float(timing["windup"]))
	_check(atk.size() > 15 and atk[0] == hs_st, "high stab starts from guard frame %d" % hs_st)
	_check(first_active == hs_st + hs_wu, "high stab active starts on clip active frame %d (got %d)" % [hs_st + hs_wu, first_active])
	var missing_hs: Array = []
	for f in range(hs_st, hs_st + hs_cnt):
		if not atk.has(f):
			missing_hs.append(f)
	_check(missing_hs.is_empty(), "high stab plays every strip frame %d..%d (missing %s)" % [hs_st, hs_st + hs_cnt - 1, str(missing_hs)])
	_check(atk[atk.size() - 1] == hs_st + hs_cnt - 1, "high stab recovery ends on guard frame")

	# 2. Low thrust: clip-driven 32fps timing, smooth across all frames.
	p = await _setup()
	var lt_st: int = int(moves["low_thrust"]["start"])
	var lt_cnt: int = int(moves["low_thrust"]["count"])
	var lt_wu: int = int(ct["low_thrust"]["windup_frames"])
	atk.clear()
	first_active = -1
	for i in 100:
		if i == 10:
			p.try_attack(Fighter.AttackKind.LOW)
		await physics_frame
		if p.state == Fighter.State.ATTACK:
			var fi := MurmilloModular.frame_index_for(p)
			atk.append(fi)
			if String(p.swing_motion_state()["phase"]) == "active" and first_active < 0:
				first_active = fi
	_check(atk.size() > 15 and atk[0] == lt_st, "low thrust starts from guard frame %d" % lt_st)
	_check(first_active == lt_st + lt_wu, "low thrust active starts on clip active frame %d (got %d)" % [lt_st + lt_wu, first_active])
	var missing_lt: Array = []
	for f in range(lt_st, lt_st + lt_cnt):
		if not atk.has(f):
			missing_lt.append(f)
	_check(missing_lt.is_empty(), "low thrust plays every strip frame %d..%d (missing %s)" % [lt_st, lt_st + lt_cnt - 1, str(missing_lt)])

	# 3. Shield press: smooth across strip frames.
	p = await _setup()
	var sp_st: int = int(moves["shield_press"]["start"])
	var sp_cnt: int = int(moves["shield_press"]["count"])
	atk.clear()
	for i in 120:
		if i == 10:
			p.try_signature()
		await physics_frame
		if p.state == Fighter.State.SPECIAL:
			atk.append(MurmilloModular.frame_index_for(p))
	_check(atk.size() > 20 and atk[0] == sp_st, "shield press starts from guard frame %d" % sp_st)
	_check(atk[atk.size() - 1] == sp_st + sp_cnt - 1, "shield press ends on guard frame")

	# 4. Block release plays smooth lowering bridge frames, then resumes idle; attack cancels bridge at once.
	p = await _setup()
	var bh_st: int = int(moves["block_high"]["start"])
	var bh_cnt: int = int(moves["block_high"]["count"])
	p.block_height = Fighter.AttackKind.HIGH
	p.wants_block = true
	await _frames(20)
	var blk_f := MurmilloModular.frame_index_for(p)
	_check(blk_f >= bh_st and blk_f < bh_st + bh_cnt, "high block displayed before release (got %d)" % blk_f)
	p.wants_block = false
	var rel: Array = []
	for i in 20:
		await physics_frame
		rel.append(MurmilloModular.frame_index_for(p))
	_check(rel.has(bh_st + bh_cnt - 1), "high block release plays lowering frame %d (got %s)" % [bh_st + bh_cnt - 1, str(rel)])
	var idle_cnt: int = int(moves["idle"]["count"])
	_check(rel[rel.size() - 1] >= 0 and rel[rel.size() - 1] < idle_cnt, "after lowering, idle resumes")

	# 5. Low block release plays lowering frames.
	p = await _setup()
	var bl_st: int = int(moves["block_low"]["start"])
	var bl_cnt: int = int(moves["block_low"]["count"])
	p.block_height = Fighter.AttackKind.LOW
	p.wants_block = true
	await _frames(20)
	var lblk_f := MurmilloModular.frame_index_for(p)
	_check(lblk_f >= bl_st and lblk_f < bl_st + bl_cnt, "low block displayed before release (got %d)" % lblk_f)
	p.wants_block = false
	var lrel: Array = []
	for i in 20:
		await physics_frame
		lrel.append(MurmilloModular.frame_index_for(p))
	_check(lrel.has(bl_st + bl_cnt - 1), "low block release plays lowering frame %d" % (bl_st + bl_cnt - 1))

	# 6. Hurt shows hurt frames immediately without bridge delay.
	var hu_st: int = int(moves["hurt"]["start"])
	var hu_cnt: int = int(moves["hurt"]["count"])
	p._enter_state(Fighter.State.HURT)
	await _frames(2)
	var hf := MurmilloModular.frame_index_for(p)
	_check(hf >= hu_st and hf < hu_st + hu_cnt, "hurt shows hurt frames immediately (got %d)" % hf)

	# 7. Job 103: opponent constants consistent across Free Play and Career.
	_check(is_equal_approx(m.DEFAULT_AI_REACTION, 0.30), "Free Play AI reaction is 0.30s")
	_check(is_equal_approx(m.opponent.ai_windup_mult, 1.08), "AI opponent windup multiplier is 1.08x")
	_check(is_equal_approx(m.player.ai_windup_mult, 1.0), "Player windup multiplier stays 1.0x")
	_check(is_equal_approx(m.ai_controller.reaction_time, 0.30), "Free Play AI uses 0.30s reaction")
	var career := CareerState.new()
	career.start_new(Fighter.GladiatorClass.MURMILLO, 12345)
	var career_spec := career.current_bout_spec()
	_check(is_equal_approx(float(career.opponent_ai_profile()["reaction_time"]), 0.36 * 1.07) and is_equal_approx(float(career_spec["reaction_time"]), 0.36), "Career novice reaction is scaled by 1.07x")
	var own_timing: Dictionary = m.opponent.attack_timing(Fighter.AttackKind.HIGH)
	var own_base: Dictionary
	m.opponent.ai_windup_mult = 1.0
	own_base = m.opponent.attack_timing(Fighter.AttackKind.HIGH)
	m.opponent.ai_windup_mult = 1.08
	_check(is_equal_approx(float(own_timing["windup"]), float(own_base["windup"]) * 1.08), "Opponent attack wind-up uses 1.08x")

	print("JOB100 MURMILLO PLAYBACK: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

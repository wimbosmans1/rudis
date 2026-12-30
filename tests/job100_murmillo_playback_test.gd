extends SceneTree
## Job 100: smoother modular Murmillo attack playback and transitions (visual only).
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

	# 1. High stab: lead-in, cocked pose reached early and held, full extension
	#    when the hit becomes active, every strip frame used, ends on guard.
	var p := await _setup()
	var seq: Array = []
	var states: Array = []
	var phases: Array = []
	var timing := {}
	for i in 90:
		if i == 10:
			p.try_attack(Fighter.AttackKind.HIGH)
			timing = p.current_attack_timing()
		await physics_frame
		seq.append(MurmilloModular.frame_index_for(p))
		states.append(p.state)
		phases.append(String(p.swing_motion_state()["phase"]))
	var atk: Array = []
	var first_active_frame := -1
	var cocked_seen_early := false
	var held := true
	var windup: float = float(timing["windup"])
	var k := 0
	for i in seq.size():
		if states[i] == Fighter.State.ATTACK:
			atk.append(seq[i])
			var st := float(k) / 60.0
			if st <= 0.2 * windup + 0.02 and seq[i] == 34:
				cocked_seen_early = true
			if st > 0.2 * windup and st < MurmilloModular.ATTACK_EXTEND_START * windup - 0.02 and not [34, 35, 36].has(seq[i]):
				held = false
			if phases[i] == "active" and first_active_frame < 0:
				first_active_frame = seq[i]
			k += 1
	print("HIGH ", atk, " active_start=", first_active_frame, " timing=", timing)
	_check(atk.size() > 10 and atk[0] == 32, "high stab starts from the guard frame 32 (lead-in)")
	_check(atk.has(33), "high stab lead-in shows frame 33")
	_check(cocked_seen_early, "high stab reaches the cocked pose 34 early in the pull-back")
	_check(held, "high stab keeps a cocked pose (34-36) through most of the wind-up")
	_check(first_active_frame >= 39 and first_active_frame <= 41, "high stab is fully extended when the hit becomes active (got %d)" % first_active_frame)
	var missing: Array = []
	for f in range(32, 46):
		if not atk.has(f):
			missing.append(f)
	_check(missing.is_empty(), "high stab plays every strip frame 32..45 (missing %s)" % str(missing))
	_check(atk[atk.size() - 1] == 45, "high stab recovery ends on the guard frame 45")
	var mono := true
	for i in range(1, atk.size()):
		if atk[i] < atk[i - 1]:
			mono = false
	_check(mono, "high stab frames never jump backwards")
	var after_i := states.find(Fighter.State.ATTACK) + atk.size()
	_check(states[after_i] == Fighter.State.IDLE and seq[after_i] <= 7, "after the high stab the fighter is idle")
	_check(seq[after_i] == 0, "after the high stab idle resumes on the closest pose (frame 0), got %d" % seq[after_i])

	# 2. Low thrust.
	p = await _setup()
	atk = []
	first_active_frame = -1
	var last_windup := -1
	var fi_end := -1
	for i in 100:
		if i == 10:
			p.try_attack(Fighter.AttackKind.LOW)
		await physics_frame
		if p.state == Fighter.State.ATTACK:
			var fi := MurmilloModular.frame_index_for(p)
			atk.append(fi)
			var ph := String(p.swing_motion_state()["phase"])
			if ph == "windup":
				last_windup = fi
			elif first_active_frame < 0:
				first_active_frame = fi
		elif not atk.is_empty() and fi_end < 0:
			fi_end = MurmilloModular.frame_index_for(p)
	print("LOW ", atk, " last_windup=", last_windup, " active_start=", first_active_frame)
	_check(atk.size() > 10 and atk[0] == 46 and atk.has(47), "low thrust lead-in shows guard 46 and 47")
	_check(atk.has(48) and atk.has(49), "low thrust shows the cocked poses 48 and 49")
	_check(last_windup == 49, "low thrust stays cocked (49) until the hit becomes active")
	_check(first_active_frame == 50, "low thrust is extended (50) when the hit becomes active")
	_check(atk[atk.size() - 1] == 59, "low thrust recovery ends on the guard frame 59")
	_check(p.state == Fighter.State.IDLE and fi_end == 0, "after the low thrust idle resumes on the closest pose (frame 0), got %d" % fi_end)

	# 3. Shield press.
	p = await _setup()
	atk = []
	for i in 110:
		if i == 10:
			p.try_signature()
		await physics_frame
		if p.state == Fighter.State.SPECIAL:
			atk.append(MurmilloModular.frame_index_for(p))
	print("SIG ", atk)
	_check(atk.size() > 10 and atk[0] == 76 and atk.has(77), "shield press lead-in shows 76 and 77")
	_check(atk.has(78) and atk.has(79), "shield press shows cocked 78 and 79")
	missing = []
	for f in range(76, 88):
		if not atk.has(f):
			missing.append(f)
	_check(missing.is_empty(), "shield press plays every strip frame 76..87 (missing %s)" % str(missing))
	_check(atk[atk.size() - 1] == 87, "shield press ends on guard 87")

	# 4. Block release lowers the shield with 66, 67; a new attack cancels it.
	p = await _setup()
	p.wants_block = true
	await _frames(20)
	var held_block := MurmilloModular.frame_index_for(p)
	p.wants_block = false
	await _frames(1)
	var rel: Array = []
	for i in 8:
		await physics_frame
		rel.append(MurmilloModular.frame_index_for(p))
	print("BLOCK ", held_block, " release ", rel, " state=", p.state)
	_check(p.state == Fighter.State.IDLE, "block release returns to idle immediately (combat state not delayed)")
	_check(rel.has(66) and rel.has(67), "block release plays the shield lowering frames 66, 67")
	_check(rel[rel.size() - 1] <= 7, "after lowering, idle resumes")

	p = await _setup()
	p.wants_block = true
	await _frames(20)
	# Headless runs do not draw; sample the displayed pose as the renderer would.
	held_block = MurmilloModular.frame_index_for(p)
	_check(held_block >= 62 and held_block <= 65, "high block is displayed before the interrupted release")
	p.wants_block = false
	await _frames(2)
	var lowering := MurmilloModular.frame_index_for(p)
	p.try_attack(Fighter.AttackKind.HIGH)
	await _frames(1)
	var cancelled := MurmilloModular.frame_index_for(p)
	_check(lowering == 66 or lowering == 67, "lowering is in progress before the cancel (got %d)" % lowering)
	_check(p.state == Fighter.State.ATTACK and cancelled >= 32 and cancelled <= 34, "a new attack cancels the lowering at once (got %d)" % cancelled)

	# 5. Low block release.
	p = await _setup()
	p.wants_block = true
	p.block_height = Fighter.AttackKind.LOW
	await _frames(20)
	held_block = MurmilloModular.frame_index_for(p)
	_check(held_block >= 69 and held_block <= 73, "low block is displayed before release (got %d)" % held_block)
	p.wants_block = false
	rel = []
	for i in 9:
		await physics_frame
		rel.append(MurmilloModular.frame_index_for(p))
	print("LOW BLOCK release ", rel)
	_check(rel.has(74) and rel.has(75), "low block release plays 74, 75")

	# 6. Hurt is never delayed by a transition.
	p = await _setup()
	p.wants_block = true
	await _frames(20)
	p.wants_block = false
	await _frames(2)
	p._enter_state(Fighter.State.HURT)
	await _frames(1)
	var hurt_fi := MurmilloModular.frame_index_for(p)
	_check(hurt_fi >= 98 and hurt_fi <= 100, "hurt shows the hurt frames immediately (got %d)" % hurt_fi)

	print("JOB100 MURMILLO PLAYBACK: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

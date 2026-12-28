extends SceneTree
## Targeted check for job 25: crowd audio, vocal grunts, sand dust and the
## layered 2.5D parallax amphitheatre.
##   godot --headless --path . --fixed-fps 60 --script res://tests/arena_atmosphere_test.gd

var _main: Node2D
var _passes := 0
var _failures := 0


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _fight(player_kind := Fighter.GladiatorClass.MURMILLO, opponent_kind := Fighter.GladiatorClass.THRAEX, gap := 90.0) -> void:
	_main.start_round()
	_main.player_controller.set_physics_process(false)
	_main.ai_controller.set_physics_process(false)
	_main.ai_controller.enabled = false
	_main.player.apply_class(player_kind)
	_main.opponent.apply_class(opponent_kind)
	_main.player.reset(640.0 - gap / 2.0, 1)
	_main.opponent.reset(640.0 + gap / 2.0, -1)
	_main.sand_fx.clear_all()
	_main.sfx.crowd_played.clear()
	_main.sfx.grunts_played.clear()
	await _wait(3)


func _distinct_streams(list: Array) -> int:
	var seen := {}
	for s in list:
		seen[s] = true
	return seen.size()


func _run() -> void:
	await _wait(2)
	var sfx = _main.sfx
	var arena = _main.get_node("Arena")
	var sand = _main.sand_fx

	# ---------------- Crowd audio ----------------
	_check(sfx.sfx_enabled, "sfx_enabled guard exists and defaults to true")
	_check(not sfx.ambient_playing() and not sfx.fight_active, "ambient crowd is silent on the title screen")
	await _fight()
	await _wait(40)
	_check(sfx.fight_active and sfx.ambient_playing(), "ambient crowd murmur plays during an active fight")
	var amb: AudioStreamWAV = sfx._ambient_player.stream
	_check(amb.loop_mode == AudioStreamWAV.LOOP_FORWARD and amb.loop_end > 0, "ambient crowd is set to loop seamlessly")
	_check(_distinct_streams(sfx.CROWD_HIT) == 2 and sfx.CROWD_MISS.size() == 2 and sfx.CROWD_BLOCK.size() == 2,
		"several crowd samples for hits, misses and blocks")
	var ids := {}
	for s in [sfx.CROWD_HIT[0], sfx.CROWD_HIT[1], sfx.CROWD_HIT_HEAVY, sfx.CROWD_MISS[0], sfx.CROWD_MISS[1], sfx.CROWD_BLOCK[0], sfx.CROWD_BLOCK[1], sfx.CROWD_KO, sfx.CROWD_AMBIENT]:
		ids[s] = true
	_check(ids.size() == 9, "hit, miss, block, KO and ambient crowd sounds are all different streams")

	# Clean hit -> cheer + pain grunt + effort grunt.
	sfx.crowd_played.clear()
	sfx.grunts_played.clear()
	_main.player.try_attack(Fighter.AttackKind.HIGH)
	await _wait(60)
	_check(sfx.grunts_played.any(func(g: String) -> bool: return g.begins_with("effort")), "swing plays an effort grunt (%s)" % [sfx.grunts_played])
	_check(sfx.crowd_played.has("hit") or sfx.crowd_played.has("heavy"), "clean hit makes the crowd cheer (%s)" % [sfx.crowd_played])
	_check(sfx.grunts_played.any(func(g: String) -> bool: return g.begins_with("pain")), "getting hit plays a pain groan (%s)" % [sfx.grunts_played])

	# Block -> appreciative crowd.
	await _fight()
	_main.opponent.wants_block = true
	_main.opponent.block_height = Fighter.AttackKind.HIGH
	await _wait(2)
	_main.opponent._enter_state(Fighter.State.BLOCK)
	sfx.crowd_played.clear()
	_main.player.try_attack(Fighter.AttackKind.HIGH)
	await _wait(60)
	_check(sfx.crowd_played.has("block"), "blocked attack gets the appreciative crowd reaction (%s)" % [sfx.crowd_played])
	_check(not sfx.grunts_played.any(func(g: String) -> bool: return g.begins_with("pain")), "a blocked blow gives no pain groan")

	# Miss -> ooh.
	await _fight(Fighter.GladiatorClass.MURMILLO, Fighter.GladiatorClass.THRAEX, 420.0)
	sfx.crowd_played.clear()
	_main.player.try_attack(Fighter.AttackKind.HIGH)
	await _wait(70)
	_check(sfx.crowd_played.has("miss"), "a swing that hits nobody gets the crowd 'oooh' (%s)" % [sfx.crowd_played])
	_check(not sfx.crowd_played.has("hit"), "a miss does not get a hit cheer")

	# Dodge -> miss reaction.
	await _fight(Fighter.GladiatorClass.MURMILLO, Fighter.GladiatorClass.THRAEX, 90.0)
	sfx.crowd_played.clear()
	_main.player.try_attack(Fighter.AttackKind.HIGH)
	await _wait(12)
	_main.opponent.try_dodge(-1.0)
	await _wait(60)
	print("   dodge test crowd: ", sfx.crowd_played)

	# Signature heavy hit.
	await _fight(Fighter.GladiatorClass.THRAEX, Fighter.GladiatorClass.HOPLOMACHUS, 90.0)
	sfx.crowd_played.clear()
	sfx.grunts_played.clear()
	_main.player.try_signature()
	await _wait(80)
	print("   thraex signature crowd: ", sfx.crowd_played, " grunts ", sfx.grunts_played)
	_check(sfx.grunts_played.any(func(g: String) -> bool: return g.begins_with("effort")), "signature move plays an effort grunt")

	# KO.
	await _fight()
	sfx.crowd_played.clear()
	sfx.grunts_played.clear()
	_main.opponent.health = 1.0
	_main.player.try_attack(Fighter.AttackKind.HIGH)
	await _wait(70)
	_check(_main.opponent.is_dead(), "opponent knocked out for the KO check")
	_check(sfx.crowd_played.has("ko"), "knock-out plays the big arena roar (%s)" % [sfx.crowd_played])
	_check(sfx.grunts_played.has("ko"), "knock-out plays the heavy groan (%s)" % [sfx.grunts_played])
	_check(not sfx.fight_active, "fight marked inactive after the knock-out")
	await _wait(60)
	_check(not sfx.ambient_playing(), "ambient crowd stops after the fight ends")
	await create_timer(1.4).timeout
	await _wait(5)
	_main.menu.show_title() if _main.menu.has_method("show_title") else null
	_check(not sfx.ambient_playing(), "ambient crowd stays off on the result / menu screen")

	# ---------------- Grunts ----------------
	_check(sfx.EFFORT_GRUNTS.size() >= 5 and _distinct_streams(sfx.EFFORT_GRUNTS) == sfx.EFFORT_GRUNTS.size(),
		"%d distinct effort grunts" % sfx.EFFORT_GRUNTS.size())
	_check(sfx.PAIN_GRUNTS.size() >= 5 and _distinct_streams(sfx.PAIN_GRUNTS) == sfx.PAIN_GRUNTS.size(),
		"%d distinct pain groans" % sfx.PAIN_GRUNTS.size())
	await _fight()
	var effort_seq: Array[String] = []
	var pain_seq: Array[String] = []
	var pitch_ok := true
	for i in 30:
		sfx.play_effort_grunt(_main.player)
		effort_seq.append(sfx.grunts_played.back())
		var ps: float = sfx.voice_player(_main.player).pitch_scale / 0.95
		if ps < 0.905 or ps > 1.115:
			pitch_ok = false
		sfx.play_pain_grunt(_main.opponent, false)
		pain_seq.append(sfx.grunts_played.back())
	var no_repeat := true
	for i in range(1, effort_seq.size()):
		if effort_seq[i] == effort_seq[i - 1]:
			no_repeat = false
	for i in range(1, pain_seq.size()):
		if pain_seq[i] == pain_seq[i - 1]:
			no_repeat = false
	_check(no_repeat, "anti-repeat: the same grunt never plays twice in a row")
	_check(_distinct_streams(effort_seq) >= 5 and _distinct_streams(pain_seq) >= 5, "grunt selection uses the full variety")
	_check(pitch_ok, "grunt pitch_scale stays within about 0.91-1.11")
	var pp: AudioStreamPlayer = sfx.voice_player(_main.player)
	var op: AudioStreamPlayer = sfx.voice_player(_main.opponent)
	_check(pp != op, "each fighter has its own voice channel")
	_check(not is_equal_approx(sfx._timbre(_main.player), sfx._timbre(_main.opponent)), "player and opponent have different voice timbres")
	# Pain interrupts own effort grunt.
	sfx.play_effort_grunt(_main.player)
	var before: AudioStream = pp.stream
	sfx.play_pain_grunt(_main.player, false)
	_check(pp.stream != before and sfx.PAIN_GRUNTS.has(pp.stream), "a pain groan interrupts that fighter's own effort grunt")
	_check(op.playing, "the other fighter's voice is not affected")

	# sfx_enabled guard.
	sfx.sfx_enabled = false
	sfx.played.clear()
	sfx.crowd_played.clear()
	sfx.grunts_played.clear()
	sfx.play("swing")
	sfx.play_crowd("hit")
	sfx.play_effort_grunt(_main.player)
	sfx.play_pain_grunt(_main.opponent, false)
	await _wait(30)
	_check(sfx.played.is_empty() and sfx.crowd_played.is_empty() and sfx.grunts_played.is_empty(), "sfx_enabled = false silences effects, crowd and grunts")
	_check(not sfx.ambient_playing(), "sfx_enabled = false silences the ambient crowd")
	_check(not pp.playing and not op.playing, "sfx_enabled = false stops the voice channels")
	sfx.sfx_enabled = true
	await _fight()
	await _wait(40)
	_check(sfx.ambient_playing(), "ambient crowd returns when sound is switched back on in a fight")

	# Leaving to the Ludus / menus stops the crowd.
	_main.start_career_mode(true)
	await _wait(40)
	_check(not sfx.ambient_playing() and not sfx.fight_active, "ambient crowd stops in the Ludus")

	# ---------------- Sand dust ----------------
	await _fight(Fighter.GladiatorClass.RETIARIUS, Fighter.GladiatorClass.SECUTOR, 300.0)
	for k in sand.spawned:
		sand.spawned[k] = 0
	_main.player_controller.set_physics_process(true)
	_main.player_controller.enabled = true
	Input.action_press("move_right")
	await _wait(90)
	Input.action_release("move_right")
	_check(int(sand.spawned["step"]) > 0, "walking kicks up small sand puffs (%d)" % int(sand.spawned["step"]))
	_main.player_controller.enabled = false
	await _wait(20)

	await _fight(Fighter.GladiatorClass.RETIARIUS, Fighter.GladiatorClass.SECUTOR, 300.0)
	for k in sand.spawned:
		sand.spawned[k] = 0
	_main.player.try_attack(Fighter.AttackKind.HIGH)
	await _wait(5)
	_check(int(sand.spawned["lunge"]) > 0, "an attack / lunge kicks up sand at the feet (%d)" % int(sand.spawned["lunge"]))

	await _fight(Fighter.GladiatorClass.RETIARIUS, Fighter.GladiatorClass.SECUTOR, 300.0)
	for k in sand.spawned:
		sand.spawned[k] = 0
	_main.player.try_dodge(-1.0)
	await _wait(20)
	_check(int(sand.spawned["roll"]) > 1, "a roll leaves a trailing burst of sand (%d)" % int(sand.spawned["roll"]))

	await _fight(Fighter.GladiatorClass.MURMILLO, Fighter.GladiatorClass.THRAEX, 200.0)
	for k in sand.spawned:
		sand.spawned[k] = 0
	_main.player.try_signature()
	await _wait(40)
	_check(int(sand.spawned["charge"]) > 1, "a shield charge trails sand puffs (%d)" % int(sand.spawned["charge"]))

	await _fight(Fighter.GladiatorClass.SECUTOR, Fighter.GladiatorClass.RETIARIUS, 200.0)
	for k in sand.spawned:
		sand.spawned[k] = 0
	_main.player.try_signature()
	await _wait(50)
	_check(int(sand.spawned["charge"]) > 1, "a Secutor pursuit trails sand puffs (%d)" % int(sand.spawned["charge"]))

	await _fight()
	for k in sand.spawned:
		sand.spawned[k] = 0
	_main.opponent.health = 1.0
	_main.player.try_attack(Fighter.AttackKind.HIGH)
	await _wait(70)
	_check(_main.opponent.is_dead() and int(sand.spawned["knockdown"]) > 4, "a knock-out fall raises a larger sand cloud (%d)" % int(sand.spawned["knockdown"]))
	_check(sand.puff_count() > 0, "sand puffs are alive just after the fall")
	await _wait(90)
	_check(sand.puff_count() == 0, "sand puffs settle and disappear by themselves")
	_main._reset_fighters()
	_check(sand.puff_count() == 0, "fight reset clears the sand dust")
	await _fight()
	_main.player.try_attack(Fighter.AttackKind.HIGH)
	await _wait(4)
	_main._reset_fighters()
	_check(sand.puff_count() == 0, "reset during a fight clears the sand dust")

	# ---------------- Layered amphitheatre ----------------
	await _fight()
	var names := ["sky.png", "upper.png", "stands.png", "podium.png", "velarium_0.png", "velarium_3.png", "crowd_0.png", "crowd_3.png"]
	var all_there := true
	for n in names:
		if not ResourceLoader.exists("res://assets/art/arena/" + n):
			all_there = false
	_check(all_there, "layered amphitheatre art exists (sky, upper, velarium frames, stands, crowd frames, podium)")
	_check(arena.SKY.get_width() > 320 and arena.PODIUM.get_width() > 320, "layers are wider than the screen for parallax")
	var vf0: int = arena.velarium_frame
	await _wait(40)
	_check(arena.velarium_frame != vf0, "velarium awnings animate (frame %d -> %d)" % [vf0, arena.velarium_frame])
	arena.excitement = 0.0
	_check(not arena.is_excited(), "spectators idle before combat events")
	arena.excite("hit")
	_check(arena.is_excited(), "a hit makes the spectators cheer")
	var cf: int = arena.crowd_frame
	await _wait(12)
	_check(arena.is_excited() and arena.crowd_frame != cf, "cheering spectators animate faster")
	arena.excite("ko")
	_check(arena.excitement >= 3.0, "a knock-out keeps the crowd cheering longer")
	await _wait(60 * 5)
	_check(not arena.is_excited(), "excitement settles back to idle")

	# Parallax follows the fighters' midpoint and stays inside the margins.
	_main.player.position.x = 200.0
	_main.opponent.position.x = 360.0
	await _wait(120)
	var left_p: float = arena.parallax
	var shifts_left := [arena.layer_shift(arena.PARALLAX_SKY), arena.layer_shift(arena.PARALLAX_UPPER), arena.layer_shift(arena.PARALLAX_STANDS), arena.layer_shift(arena.PARALLAX_PODIUM)]
	_main.player.position.x = 1540.0
	_main.opponent.position.x = 1900.0
	await _wait(120)
	var right_p: float = arena.parallax
	_check(left_p < -0.3 and right_p > 0.3, "parallax follows the midpoint of the two fighters (%.2f / %.2f)" % [left_p, right_p])
	_check(absf(shifts_left[0]) < absf(shifts_left[1]) and absf(shifts_left[1]) < absf(shifts_left[2]) and absf(shifts_left[2]) < absf(shifts_left[3]),
		"far layers shift less than near layers %s" % [shifts_left])
	var safe := true
	for pair in [[arena.SKY, arena.PARALLAX_SKY], [arena.UPPER, arena.PARALLAX_UPPER], [arena.STANDS, arena.PARALLAX_STANDS], [arena.PODIUM, arena.PARALLAX_PODIUM]]:
		var tiles: Array = arena.layer_tiles(pair[0], pair[1])
		if tiles.is_empty() or (tiles[0]["rect"] as Rect2).position.x > 0.0 or (tiles[tiles.size() - 1]["rect"] as Rect2).end.x < arena.WIDTH:
			safe = false
	_check(safe, "repeated parallax layers cover the screen (no edge gaps)")
	_check(arena.layer_shift(arena.PARALLAX_PODIUM) < 0.0, "the podium shifts as the camera scrolls right")
	_check(_main.player.position.y == arena.FLOOR_Y and arena.FLOOR_Y == 661.0 and arena.WIDTH == 1280.0 and arena.HEIGHT == 720.0,
		"1280x720 layout and foreground floor line (661.0)")
	_check(_main.player.position.x == 1540.0, "parallax does not move the fighters")

	# Dynamic shadows: the draw code changes with state.
	var src := FileAccess.get_file_as_string("res://scripts/fighter.gd")
	_check(src.contains("State.DODGE:\n\t\thalf_w = 58.0") and src.contains("State.DEAD:\n\t\thalf_w = 84.0") and src.contains("_thrust_lunge_px() * 0.6"),
		"ground shadow changes for rolls, knockdowns and lunges")

	print("arena_atmosphere_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)

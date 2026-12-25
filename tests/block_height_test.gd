extends SceneTree
## Targeted check for high and low blocks (job 4). Run from the project folder:
##   godot --headless --fixed-fps 60 --script res://tests/block_height_test.gd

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

func _setup() -> void:
	_main.start_round()
	_main.player_controller.set_physics_process(true)
	_main.player_controller.enabled = true
	_main.ai_controller.set_physics_process(false)
	_main.ai_controller.enabled = false
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	p.reset(600.0, 1)
	o.apply_class(Fighter.GladiatorClass.MURMILLO)
	o.reset(700.0, -1)
	_release_all()
	await _wait(3)

func _release_all() -> void:
	for a in ["block", "block_high", "block_low", "attack_high", "attack_low", "dodge", "move_left", "move_right"]:
		Input.action_release(a)

## Opponent attacks the player, who holds the given block. Returns damage taken.
func _hit_player(attack: int, block: bool, height: int) -> Dictionary:
	await _setup()
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	_main.player_controller.set_physics_process(false)  # test sets the block itself
	if block:
		p.wants_block = true
		p.block_height = height
	await _wait(2)
	var blocking_before := p.is_blocking()
	o.try_attack(attack)
	_main.sfx.played.clear()
	var stamina_before := p.stamina
	await _wait(90)
	return {"damage": p.max_health - p.health, "blocking": blocking_before,
		"clang": _main.sfx.played.has("clang"), "hit": _main.sfx.played.has("hit"),
		"stamina_used": stamina_before - p.stamina}

func _run() -> void:
	await _wait(2)
	var H := Fighter.AttackKind.HIGH
	var L := Fighter.AttackKind.LOW
	var p: Fighter = _main.player

	var clean_high: Dictionary = await _hit_player(H, false, H)
	var clean_low: Dictionary = await _hit_player(L, false, H)
	_check(clean_high["damage"] > 0.0 and clean_low["damage"] > 0.0,
		"clean hits land (high %.1f, low %.1f)" % [clean_high["damage"], clean_low["damage"]])

	var hh: Dictionary = await _hit_player(H, true, H)
	_check(hh["blocking"] and hh["damage"] > 0.0 and hh["damage"] < clean_high["damage"],
		"high block stops high attack (%.1f instead of %.1f)" % [hh["damage"], clean_high["damage"]])
	_check(hh["clang"] and not hh["hit"], "matching high block plays the clang sound")

	var ll: Dictionary = await _hit_player(L, true, L)
	_check(ll["blocking"] and ll["damage"] > 0.0 and ll["damage"] < clean_low["damage"],
		"low block stops low attack (%.1f instead of %.1f)" % [ll["damage"], clean_low["damage"]])
	_check(ll["clang"] and not ll["hit"], "matching low block plays the clang sound")

	var lh: Dictionary = await _hit_player(L, true, H)
	_check(is_equal_approx(lh["damage"], clean_low["damage"]),
		"high block does NOT stop low attack (%.1f, clean %.1f)" % [lh["damage"], clean_low["damage"]])
	_check(lh["hit"] and not lh["clang"], "wrong-height block plays the hit sound, not the clang")

	var hl: Dictionary = await _hit_player(H, true, L)
	_check(is_equal_approx(hl["damage"], clean_high["damage"]),
		"low block does NOT stop high attack (%.1f, clean %.1f)" % [hl["damage"], clean_high["damage"]])

	# Block strength unchanged: 0.75 of the damage stopped on the player? read from scene.
	_check(is_equal_approx(hh["damage"], clean_high["damage"] * (1.0 - p.block_strength)),
		"matching block keeps the old block strength (%.2f)" % p.block_strength)

	# ---------------- player controls ----------------
	await _setup()
	Input.action_press("block")
	await _wait(3)
	_check(p.is_blocking() and p.block_height == H, "BLOCK alone = high block")
	Input.action_press("attack_low")
	await _wait(2)
	_check(p.is_blocking() and p.block_height == L and p.state != Fighter.State.ATTACK,
		"BLOCK + LOW = low block, no attack")
	Input.action_release("attack_low")
	await _wait(3)
	_check(p.is_blocking() and p.block_height == L, "low block stays while BLOCK is held after LOW is let go")
	Input.action_press("attack_high")
	await _wait(2)
	_check(p.is_blocking() and p.block_height == H and p.state != Fighter.State.ATTACK,
		"BLOCK + HIGH = high block, no attack")
	Input.action_release("attack_high")
	Input.action_release("block")
	await _wait(3)
	_check(not p.is_blocking(), "letting go of BLOCK ends the block")
	Input.action_press("attack_low")
	await _wait(1)
	Input.action_release("attack_low")
	await _wait(2)
	_check(p.state == Fighter.State.ATTACK and p.current_attack() == L, "LOW alone still attacks low")
	await _wait(80)

	# LOW pressed a split second before BLOCK
	await _setup()
	p.try_dodge(0.0)  # busy, so the LOW press is buffered instead of attacking
	await _wait(1)
	Input.action_press("attack_low")
	await _wait(1)
	Input.action_release("attack_low")
	Input.action_press("block")
	await _wait(40)
	_check(p.is_blocking() and p.block_height == L, "LOW just before BLOCK becomes a low block")
	Input.action_release("block")

	# LOW held first (low attack), then BLOCK while LOW is still held
	await _setup()
	Input.action_press("attack_low")
	await _wait(4)
	var attacked := p.state == Fighter.State.ATTACK
	Input.action_press("block")
	await _wait(80)
	_check(attacked and p.is_blocking() and p.block_height == L,
		"LOW held first (low attack), then BLOCK while LOW still held = low block")
	_release_all()
	# Same with a high attack: stays high
	await _setup()
	Input.action_press("attack_high")
	await _wait(1)
	Input.action_release("attack_high")
	await _wait(4)
	Input.action_press("block")
	await _wait(80)
	_check(p.is_blocking() and p.block_height == H, "HIGH attack, then BLOCK during it = high block")
	Input.action_release("block")
	_release_all()

	# Keyboard keys: L + Down arrow
	await _setup()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_L
	key.pressed = true
	Input.parse_input_event(key)
	await _wait(3)
	var down := InputEventKey.new()
	down.physical_keycode = KEY_DOWN
	down.pressed = true
	Input.parse_input_event(down)
	await _wait(3)
	_check(p.is_blocking() and p.block_height == L and p.state != Fighter.State.ATTACK, "keyboard L + Down arrow = low block")
	down = InputEventKey.new()
	down.physical_keycode = KEY_DOWN
	down.pressed = false
	Input.parse_input_event(down)
	var up := InputEventKey.new()
	up.physical_keycode = KEY_UP
	up.pressed = true
	Input.parse_input_event(up)
	await _wait(3)
	_check(p.is_blocking() and p.block_height == H, "keyboard L + Up arrow = high block")
	up = InputEventKey.new()
	up.physical_keycode = KEY_UP
	up.pressed = false
	Input.parse_input_event(up)
	key = InputEventKey.new()
	key.physical_keycode = KEY_L
	key.pressed = false
	Input.parse_input_event(key)
	await _wait(3)

	# Touch: separate BLOCK HIGH and BLOCK LOW buttons, one finger each
	var touch: CanvasLayer = _main.touch_controls
	touch.force_touch = true
	_main.apply_layout()
	touch.visible = true
	await _setup()
	touch.visible = true
	var bh: TouchScreenButton = touch.buttons["block_high"]
	var bl: TouchScreenButton = touch.buttons["block_low"]
	var lb: TouchScreenButton = touch.buttons["attack_low"]
	_touch(0, bh.position, true)
	await _wait(3)
	_check(p.is_blocking() and p.block_height == H, "touch BLOCK HIGH (one finger) = high block")
	_touch(0, bh.position, false)
	await _wait(3)
	_check(not p.is_blocking(), "touch BLOCK HIGH let go = block ends")
	_touch(0, bl.position, true)
	await _wait(3)
	_check(p.is_blocking() and p.block_height == L, "touch BLOCK LOW (one finger) = low block")
	# Sliding from BLOCK LOW onto BLOCK HIGH changes the height.
	_touch(0, bl.position, false)
	_touch(0, bh.position, true)
	await _wait(3)
	_check(p.is_blocking() and p.block_height == H, "touch BLOCK HIGH after BLOCK LOW = high block")
	_touch(0, bh.position, false)
	await _wait(3)
	# LOW while holding BLOCK LOW does not attack.
	await _setup()
	touch.visible = true
	_touch(0, bl.position, true)
	await _wait(2)
	_touch(1, lb.position, true)
	await _wait(3)
	_check(p.is_blocking() and p.block_height == L and p.state != Fighter.State.ATTACK,
		"touch LOW while holding BLOCK LOW does not attack")
	_touch(1, lb.position, false)
	_touch(0, bl.position, false)
	await _wait(3)
	_check(not p.is_blocking() and p.state != Fighter.State.ATTACK, "after letting go, no stored LOW attack comes out")
	# LOW on its own still attacks low.
	_touch(0, lb.position, true)
	await _wait(2)
	_touch(0, lb.position, false)
	await _wait(3)
	_check(p.state == Fighter.State.ATTACK and p.current_attack() == L, "touch LOW alone = low attack")
	await _wait(60)
	touch.force_touch = false
	touch.visible = false
	_main.apply_layout()

	# ---------------- AI block heights ----------------
	await _setup()
	var ai: Node = _main.ai_controller
	var o: Fighter = _main.opponent
	var right := 0
	var wrong := 0
	for i in 400:
		var attack := H if i % 2 == 0 else L
		o.wants_block = false
		o.reset(700.0, -1)
		p.reset(600.0, 1)
		p.try_attack(attack)
		await _wait(1)
		ai._block_timer = 0.0
		ai._think_timer = 0.0
		ai.enabled = true
		ai.set_physics_process(true)
		# force the decision path: call decide directly until it blocks
		var tries := 0
		while not o.wants_block and tries < 50:
			ai._decide()
			tries += 1
		ai.set_physics_process(false)
		if o.wants_block:
			if o.block_height == attack:
				right += 1
			else:
				wrong += 1
		await _wait(45)
	var share := float(right) / maxf(1.0, float(right + wrong))
	_check(wrong > 0 and right > wrong and share > 0.7 and share < 0.9,
		"AI picks the matching block height most of the time, sometimes wrong (%d right, %d wrong, %.0f%% right)" % [right, wrong, share * 100.0])

	print("\n%s: %d check(s) failed" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	quit(1 if _failures > 0 else 0)

func _touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = down
	root.push_input(event, true)

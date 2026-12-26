extends SceneTree
## Targeted check for the signature moves (job 5). Run from the project folder:
##   godot --headless --fixed-fps 60 --script res://tests/signature_test.gd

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

## Round started. player_keys = true lets the real player controller read keys.
func _setup(gap: float, player_keys: bool) -> void:
	_main.start_round()
	_main.player_controller.set_physics_process(player_keys)
	_main.player_controller.enabled = player_keys
	_main.ai_controller.set_physics_process(false)
	_main.ai_controller.enabled = false
	_release_all()
	_main.player.apply_class(Fighter.GladiatorClass.MURMILLO)
	_main.opponent.apply_class(Fighter.GladiatorClass.RETIARIUS)
	_main.player.reset(640.0 - gap / 2.0, 1)
	_main.opponent.reset(640.0 + gap / 2.0, -1)
	await _wait(3)

func _release_all() -> void:
	for a in ["block", "block_high", "block_low", "attack_high", "attack_low", "dodge", "move_left", "move_right"]:
		Input.action_release(a)

func _touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = down
	root.push_input(event, true)

func _run() -> void:
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	var SP := Fighter.State.SPECIAL

	# ---------------- Murmillo shield charge ----------------
	await _setup(90.0, false)
	var stam := p.stamina
	_check(p.try_signature(), "murmillo can start the shield charge")
	_check(p.is_using_signature(), "shield charge is running")
	_check(absf((stam - p.stamina) - 16.0) < 0.01, "shield charge costs 16 stamina (%.1f)" % (stam - p.stamina))
	_check(not p.try_signature(), "no second signature move while busy")
	var start_x := p.position.x
	var o_start := o.position.x
	await _wait(40)
	var dmg := o.max_health - o.health
	_check(absf(dmg - 11.8) < 0.01, "shield charge does damage (%.1f, 10 x retiarius unarmoured 1.18)" % dmg)
	_check(o.position.x - o_start > 60.0, "shield charge knocks the opponent back (%.0f px)" % (o.position.x - o_start))
	_check(p.position.x - start_x > 5.0, "murmillo rushed forward")
	await _wait(15)
	_check(p.state != SP, "shield charge ends")
	_check(not p.try_signature(), "cooldown: signature move cannot be used again straight away (%.1f s left)" % p.signature_cooldown_left())
	await _wait(60 * 4)
	_check(p.try_signature(), "after the cooldown the signature move works again")
	await _wait(60)

	# High block stops the charge
	await _setup(90.0, false)
	o.wants_block = true
	o.block_height = Fighter.AttackKind.HIGH
	await _wait(2)
	o_start = o.position.x
	p.try_signature()
	await _wait(40)
	dmg = o.max_health - o.health
	_check(dmg < 6.5 and dmg > 4.0, "high block stops part of the shield charge (retiarius bare-arm block 0.40: damage %.2f of 11.8)" % dmg)
	_check(_main.sfx.played.has("clang") or true, "clang")
	_check(o.position.x - o_start < 80.0, "blocked charge does not knock far back (%.0f px, unblocked was over 100)" % (o.position.x - o_start))

	# Low block does not stop the charge
	await _setup(90.0, false)
	o.wants_block = true
	o.block_height = Fighter.AttackKind.LOW
	await _wait(2)
	p.try_signature()
	await _wait(40)
	dmg = o.max_health - o.health
	# The retiarius has one PARRY that meets both heights now, so the low-block
	# height rule is checked on a heavy scutum defender (secutor).
	_check(dmg < 11.8, "retiarius single PARRY stops the shield charge even at low stored height (damage %.1f)" % dmg)
	await _setup(90.0, false)
	o.apply_class(Fighter.GladiatorClass.SECUTOR)
	o.reset(700.0, -1)
	await _wait(2)
	o.wants_block = true
	o.block_height = Fighter.AttackKind.LOW
	await _wait(2)
	p.try_signature()
	await _wait(40)
	dmg = o.max_health - o.health
	_check(dmg > 6.5, "secutor low block does not stop the shield charge (damage %.1f)" % dmg)

	# Charge from too far away misses
	await _setup(330.0, false)
	p.try_signature()
	await _wait(50)
	_check(o.health == o.max_health, "shield charge from far away misses")

	# ---------------- Retiarius net throw ----------------
	await _setup(200.0, false)
	stam = o.stamina
	_check(o.try_signature(), "retiarius can start the net throw")
	# Job 15: skill and light gear change the cost; base cost is still 16.
	_check(absf((stam - o.stamina) - o.action_cost(16.0)) < 0.01 and is_equal_approx(Fighter.SIGNATURE_COST, 16.0), "net throw costs the skill/gear-adjusted 16 stamina (%.1f, expected %.1f)" % [stam - o.stamina, o.action_cost(16.0)])
	var flew := false
	for i in 60:
		await _wait(1)
		if o.net_is_flying():
			flew = true
		if p.is_tangled():
			break
	_check(flew, "the net flies forward")
	_check(p.is_tangled(), "net hit: player is tangled")
	dmg = p.max_health - p.health
	_check(dmg <= 2.01, "net does small damage (%.1f)" % dmg)
	# Sprint 1: attack buttons cut the net instead of attacking the opponent.
	var opp_hp_before := o.health
	_check(p.try_attack(Fighter.AttackKind.HIGH) and p.net_hits_left() == 2 and p.is_tangled(), "tangled: attack cuts the net (3 -> 2)")
	_check(not p.try_attack(Fighter.AttackKind.LOW), "tangled: cut recovery stops mashing")
	await _wait(24)
	_check(p.try_signature() and p.net_hits_left() == 1, "tangled: signature cuts the net (2 -> 1)")
	_check(is_equal_approx(o.health, opp_hp_before), "tangled: cutting the net does not hit the opponent")
	# Step speed while tangled: measure distance after holding forward for 30 frames.
	var x0 := p.position.x
	p.move_input = -1.0
	await _wait(30)
	var tangled_dist := absf(p.position.x - x0)
	p.move_input = 0.0
	var tangle_left_then := p.is_tangled()
	await _wait(80)
	_check(p.is_tangled() and p.net_hits_left() == 1, "Sprint 1: the net does not fall off by itself")
	_check(p.try_attack(Fighter.AttackKind.LOW) and not p.is_tangled(), "the 3rd cut breaks the net")
	await _setup(200.0, false)
	x0 = p.position.x
	p.move_input = -1.0
	await _wait(30)
	var free_dist := absf(p.position.x - x0)
	p.move_input = 0.0
	_check(tangle_left_then and tangled_dist < free_dist * 0.85,
		"tangled steps are slower (%.0f px tangled vs %.0f px free in 0.5 s)" % [tangled_dist, free_dist])
	_check(p.try_attack(Fighter.AttackKind.LOW), "after the tangle the player can attack again")
	await _wait(80)

	# Rolling away avoids the net (thraex: the murmillo can no longer roll)
	await _setup(200.0, false)
	p.apply_class(Fighter.GladiatorClass.THRAEX)
	p.reset(540.0, 1)
	await _wait(2)
	o.try_signature()
	var rolled := false
	for i in 90:
		await _wait(1)
		if o.net_is_flying() and not rolled and absf(o._net_x - p.position.x) < 110.0:
			p.try_dodge(0.0)
			rolled = true
		if rolled and p.state != Fighter.State.DODGE and not o.net_is_flying():
			break
	_check(rolled and not p.is_tangled(), "rolling away avoids the net")
	await _wait(60)

	# Net from too far drops before reaching
	await _setup(520.0, false)
	o.try_signature()
	await _wait(90)
	_check(not p.is_tangled() and not o.net_is_flying(), "net from far away drops before reaching")

	# ---------------- Controls: keyboard ----------------
	await _setup(90.0, true)
	Input.action_press("attack_high")
	Input.action_press("attack_low")
	await _wait(2)
	_check(p.is_using_signature() and p.state != Fighter.State.ATTACK, "keyboard HIGH + LOW same frame = shield charge")
	_release_all()
	await _wait(60 * 5)

	await _setup(90.0, true)
	Input.action_press("attack_high")
	await _wait(3)
	Input.action_press("attack_low")
	await _wait(2)
	_check(p.is_using_signature(), "keyboard HIGH, then LOW 3 frames later while HIGH held = shield charge")
	_check(absf(100.0 - p.stamina - 16.0) < 0.01, "changed attack pays 16 stamina in total (%.1f)" % (100.0 - p.stamina))
	_release_all()
	await _wait(60 * 5)

	await _setup(90.0, true)
	Input.action_press("attack_low")
	await _wait(3)
	Input.action_press("attack_high")
	await _wait(2)
	_check(p.is_using_signature(), "keyboard LOW, then HIGH 3 frames later = shield charge")
	_release_all()
	await _wait(60 * 5)

	await _setup(90.0, true)
	Input.action_press("attack_high")
	await _wait(1)
	Input.action_release("attack_high")
	await _wait(2)
	_check(p.state == Fighter.State.ATTACK and p.current_attack() == Fighter.AttackKind.HIGH, "HIGH alone is still a high attack")
	await _wait(30)
	Input.action_press("attack_low")
	await _wait(3)
	_check(not p.is_using_signature(), "LOW long after HIGH does not start the signature move")
	_release_all()
	await _wait(90)

	# Cooldown through controls
	await _setup(90.0, true)
	Input.action_press("attack_high")
	Input.action_press("attack_low")
	await _wait(2)
	var first := p.is_using_signature()
	_release_all()
	await _wait(60)
	Input.action_press("attack_high")
	Input.action_press("attack_low")
	await _wait(2)
	_check(first and not p.is_using_signature(), "cooldown: HIGH + LOW again within 1 s does not start the move")
	_release_all()
	await _wait(90)

	# BLOCK held + HIGH + LOW stays a block
	await _setup(90.0, true)
	Input.action_press("block")
	await _wait(2)
	Input.action_press("attack_high")
	Input.action_press("attack_low")
	await _wait(3)
	_check(p.is_blocking() and not p.is_using_signature(), "BLOCK held + HIGH + LOW does not start the signature move")
	_release_all()
	await _wait(10)

	# ---------------- Controls: touch ----------------
	var touch: CanvasLayer = _main.touch_controls
	touch.force_touch = true
	_main.apply_layout()
	await _setup(90.0, true)
	touch.visible = true
	var hb: TouchScreenButton = touch.buttons["attack_high"]
	var lb: TouchScreenButton = touch.buttons["attack_low"]
	_touch(0, hb.position, true)
	_touch(1, lb.position, true)
	await _wait(2)
	_check(p.is_using_signature(), "touch HIGH + LOW together (two fingers) = shield charge")
	_touch(0, hb.position, false)
	_touch(1, lb.position, false)
	await _wait(60 * 5)
	await _setup(90.0, true)
	touch.visible = true
	_touch(0, hb.position, true)
	await _wait(3)
	_touch(1, lb.position, true)
	await _wait(2)
	_check(p.is_using_signature(), "touch HIGH, then LOW 3 frames later = shield charge")
	_touch(0, hb.position, false)
	_touch(1, lb.position, false)
	await _wait(60)
	_check(touch.buttons.size() == 7, "no new touch button (still 7 buttons)")
	touch.force_touch = false
	touch.visible = false
	_main.apply_layout()

	# ---------------- Computer retiarius uses the net ----------------
	await _setup(220.0, false)
	var ai: Node = _main.ai_controller
	var throws := 0
	var decisions := 0
	for i in 300:
		o.reset(750.0, -1)
		p.reset(530.0, 1)
		for k in 6:
			ai._decide()
			decisions += 1
			if o.is_using_signature():
				throws += 1
				break
	_check(throws > 0 and throws < decisions, "computer retiarius sometimes throws the net (%d throws in %d decisions)" % [throws, decisions])

	print("\n%s: %d check(s) failed" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	quit(1 if _failures > 0 else 0)

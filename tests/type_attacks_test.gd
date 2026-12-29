extends SceneTree
## Fast check for job 20 (type-specific attack buttons and actions).
##
##   godot --headless --path . --script res://tests/type_attacks_test.gd

var _main: Node2D
var _failures := 0
var _passes := 0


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


func _choose(player_kind: int, opponent_kind: int) -> void:
	_main.menu._on_type_button("player", player_kind)
	_main.menu._on_type_button("opponent", opponent_kind)


## Player attacks, opponent stands. Returns damage dealt.
func _hit(attacker: int, defender: int, gap: float, kind: int) -> float:
	_choose(attacker, defender)
	_main.start_round()
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	_main.player_controller.enabled = false
	_main.ai_controller.enabled = false
	p.reset(_main.arena.world_center_x() - 140.0, 1)
	o.reset(_main.arena.world_center_x() - 140.0 + gap, -1)
	await physics_frame
	var before := o.health
	p.try_attack(kind)
	for i in 90:
		await physics_frame
		if p.state != Fighter.State.ATTACK and i > 2:
			break
	return before - o.health


func _run() -> void:
	await physics_frame
	await physics_frame
	var p: Fighter = _main.player
	var G := Fighter.GladiatorClass
	var H := Fighter.AttackKind.HIGH
	var L := Fighter.AttackKind.LOW
	var touch: CanvasLayer = _main.touch_controls

	var want := {
		G.MURMILLO: ["STAB", "LOW THRUST"],
		G.RETIARIUS: ["JAB", "DAGGER"],
		G.SECUTOR: ["THRUST", "LOW THRUST"],
		G.THRAEX: ["HOOK", "LEG CUT"],
		G.HOPLOMACHUS: ["SPEAR", "SWORD"],
		G.PROVOCATOR: ["THRUST", "LOW THRUST"],
	}
	for k in Fighter.CLASS_ORDER:
		p.apply_class(k)
		var top := p.attack_label(H)
		var bot := p.attack_label(L)
		_check(top == want[k][0] and bot == want[k][1] and top != bot,
			"%s buttons are %s / %s" % [Fighter.class_name_of(k), top, bot])
		var a: Dictionary = p.attack_spec(H)
		var b: Dictionary = p.attack_spec(L)
		_check(str(a["height"]) == "high" and str(b["height"]) == "low",
			"%s top attack is high and bottom attack is low" % Fighter.class_name_of(k))

	# Touch labels follow the player's type, including a switch.
	for k in Fighter.CLASS_ORDER:
		_choose(k, G.MURMILLO)
		_main.start_round()
		var top_text: String = touch.attack_button_text("attack_high").replace("\n", " ")
		var bot_text: String = touch.attack_button_text("attack_low").replace("\n", " ")
		_check(top_text == want[k][0] and bot_text == want[k][1],
			"touch buttons show %s / %s for %s" % [top_text, bot_text, Fighter.class_name_of(k)])

	# Gladius types: slot 1 thrust, slot 2 swing, readable wind-up.
	for k in [G.MURMILLO, G.SECUTOR, G.PROVOCATOR]:
		p.apply_class(k)
		var wh: float = p.attack_timing(H)["windup"]
		var wl: float = p.attack_timing(L)["windup"]
		_check(p.attack_style(H) == Fighter.AttackStyle.THRUST and p.attack_style(L) == Fighter.AttackStyle.THRUST,
			"%s slot 1 is a thrust and slot 2 is a low thrust" % Fighter.class_name_of(k))
		_check(wh >= 0.28 and wh <= 0.35,
			"%s stab wind-up stays readable (%.3f s)" % [Fighter.class_name_of(k), wh])
		_check(wl >= 0.28,
			"%s low cut wind-up stays readable (%.3f s)" % [Fighter.class_name_of(k), wl])

	p.apply_class(G.THRAEX)
	_check(p.attack_style(H) == Fighter.AttackStyle.SWING and p.attack_style(L) == Fighter.AttackStyle.SWING,
		"thraex hook and leg cut stay swings")
	_check(is_equal_approx(p.attack_shield_pierce(H), 0.35) and is_equal_approx(p.attack_shield_pierce(L), 0.0),
		"thraex hook still pierces 35 % of a high block, leg cut does not")

	# Hoplomachus: spear keeps the close penalty, sword does not.
	var spear_close := await _hit(G.HOPLOMACHUS, G.MURMILLO, 190.0, H)
	var sword_close := await _hit(G.HOPLOMACHUS, G.MURMILLO, 190.0, L)
	var spear_far := await _hit(G.HOPLOMACHUS, G.MURMILLO, 260.0, H)
	_check(spear_close < spear_far - 1.0,
		"hoplomachus spear is weak up close (%.1f close vs %.1f far)" % [spear_close, spear_far])
	_check(sword_close > spear_close + 0.5 and absf(sword_close - 9.0) < 0.2,
		"hoplomachus sword deals full close damage (%.1f) while spear is %.1f" % [sword_close, spear_close])

	# Retiarius: dagger hits harder up close than the weak trident jab.
	var jab_close := await _hit(G.RETIARIUS, G.MURMILLO, 185.0, H)
	var dagger_close := await _hit(G.RETIARIUS, G.MURMILLO, 185.0, L)
	_check(dagger_close > jab_close + 0.5,
		"retiarius dagger hits harder up close than the trident jab (%.1f vs %.1f)" % [dagger_close, jab_close])
	var dagger_far := await _hit(G.RETIARIUS, G.MURMILLO, 235.0, L)
	var jab_far := await _hit(G.RETIARIUS, G.MURMILLO, 235.0, H)
	_check(dagger_far < 0.1 and jab_far > 1.0,
		"dagger does not reach 235 px (%.1f) but the jab does (%.1f)" % [dagger_far, jab_far])

	print("%d passed, %d failed" % [_passes, _failures])
	print("ALL PASSED" if _failures == 0 else "FAILED: %d" % _failures)
	quit(0 if _failures == 0 else 1)

extends SceneTree
## Targeted Sprint 8 test suite covering Jobs 54, 59, 58, 62, and 65.

const SF = preload("res://scripts/style_fit.gd")
const MAIN_SCENE = preload("res://scenes/main.tscn")

var _passed := 0
var _failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS  " + msg)
	else:
		_failed += 1
		print("FAIL  " + msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_job54_speed_and_stats_to_combat()
	_test_job59_height_weight_style_fit_physique()
	_test_job65_toughness_and_scaeva()
	_test_job62_variety_and_special_finisher()
	await _test_job58_lanista_assignment_and_ui()
	_test_job66_correlated_potentials()
	_test_legacy_save_backfill()
	print("SPRINT 8 SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_job54_speed_and_stats_to_combat() -> void:
	print("--- Job 54: Speed/Explosiveness & Direct Stat-to-Combat Link ---")
	var speeds := {}
	for kind in Fighter.CLASS_ORDER:
		var f := Fighter.new()
		f.apply_class(kind)
		speeds[kind] = f.effective_walk_speed()
		f.free()
	print("  Class walk speeds (px/s): Retiarius=%.1f, Thraex=%.1f, Provocator=%.1f, Secutor=%.1f, Murmillo=%.1f, Hoplomachus=%.1f" % [
		speeds[Fighter.GladiatorClass.RETIARIUS],
		speeds[Fighter.GladiatorClass.THRAEX],
		speeds[Fighter.GladiatorClass.PROVOCATOR],
		speeds[Fighter.GladiatorClass.SECUTOR],
		speeds[Fighter.GladiatorClass.MURMILLO],
		speeds[Fighter.GladiatorClass.HOPLOMACHUS],
	])
	_check(float(speeds[Fighter.GladiatorClass.RETIARIUS]) > float(speeds[Fighter.GladiatorClass.MURMILLO]) and float(speeds[Fighter.GladiatorClass.MURMILLO]) > float(speeds[Fighter.GladiatorClass.HOPLOMACHUS]),
		"lightly armoured Retiarius walks faster than Murmillo and Hoplomachus")

	var slow_f := Fighter.new()
	slow_f.apply_class(Fighter.GladiatorClass.MURMILLO)
	slow_f.apply_career_modifiers({"speed_delta": -0.15})
	var fast_f := Fighter.new()
	fast_f.apply_class(Fighter.GladiatorClass.MURMILLO)
	fast_f.apply_career_modifiers({"speed_delta": 0.25})
	_check(fast_f.effective_walk_speed() > slow_f.effective_walk_speed() + 40.0,
		"Speed/Explosiveness directly raises walk speed (%.1f vs %.1f px/s)" % [fast_f.effective_walk_speed(), slow_f.effective_walk_speed()])
	_check(float(fast_f.attack_timing(Fighter.AttackKind.HIGH)["windup"]) < float(slow_f.attack_timing(Fighter.AttackKind.HIGH)["windup"]),
		"higher Speed shortens attack swing snap windup")

	var base_walk := fast_f.effective_walk_speed()
	fast_f.gear_mass_kg += 8.0
	_check(fast_f.effective_walk_speed() < base_walk - 20.0,
		"adding +8 kg gear truthfully reduces walk speed (%.1f -> %.1f px/s)" % [base_walk, fast_f.effective_walk_speed()])
	slow_f.free()
	fast_f.free()

	# Skill timed parry + precision, Strength damage + guard pressure, Endurance pool + fatigue, Bravery composure.
	var atk := Fighter.new()
	var def := Fighter.new()
	atk.apply_class(Fighter.GladiatorClass.MURMILLO)
	def.apply_class(Fighter.GladiatorClass.PROVOCATOR)
	atk.position = Vector2(300, 0)
	def.position = Vector2(390, 0)
	atk.facing = 1
	def.facing = -1
	atk.opponent = def
	def.opponent = atk
	def.apply_career_modifiers({"skill_delta": 0.25, "endurance_delta": 0.25, "bravery_delta": 0.25})
	_check(def.max_stamina > 105.0, "higher Endurance raises Career max stamina pool (%.1f)" % def.max_stamina)
	_check(def.parry_window() > Fighter.PARRY_WINDOW_BASE * 1.15, "higher Skill widens timed parry window (%.3fs)" % def.parry_window())

	# Fresh block within parry window -> clean parry!
	def.state = Fighter.State.BLOCK
	def._block_age = 0.05
	def.block_height = Fighter.AttackKind.HIGH
	var hp_before := def.health
	var res := def.receive_hit(atk, 14.0, Fighter.AttackKind.HIGH)
	_check(res == "parried" and is_equal_approx(def.health, hp_before) and def.stat_parries == 1 and atk.state == Fighter.State.HURT,
		"timed parry takes zero chip damage, staggers attacker, and counts stat_parries")

	# Low HP Bravery composure: brave fighter staggers less than timid fighter.
	var timid := Fighter.new()
	timid.apply_class(Fighter.GladiatorClass.PROVOCATOR)
	timid.apply_career_modifiers({"bravery_delta": -0.25})
	timid.health = 20.0
	def.health = 20.0
	_check(def._composure_stagger_mult() < timid._composure_stagger_mult(),
		"high Bravery reduces low-HP stagger duration (%.2fx vs %.2fx)" % [def._composure_stagger_mult(), timid._composure_stagger_mult()])
	atk.free()
	def.free()
	timid.free()

	# Ludus Speed training.
	var c := CareerState.new()
	c.start_role(CareerState.Role.FREE_GLADIATOR, Fighter.GladiatorClass.MURMILLO, 5401)
	var spd_before := int(c.effective_stats_100()["speed"])
	var tr := c.train("speed")
	_check(bool(tr["ok"]) and int(c.effective_stats_100()["speed"]) > spd_before,
		"Ludus speed training raises 100-mean Speed (%d -> %d)" % [spd_before, int(c.effective_stats_100()["speed"])])


func _test_job59_height_weight_style_fit_physique() -> void:
	print("--- Job 59: Height/Weight, Style-Fit Matrix & Visible Physique ---")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5901
	var ws := RomanUniverse.create_initial_world(80, 1, rng)
	var h_sum := 0.0
	var w_sum := 0.0
	var sp_sum := 0.0
	var tg_sum := 0.0
	var scaeva_cnt := 0
	var total := 0
	var amphs: Dictionary = ws.get("amphitheatres", {})
	for aid in amphs.keys():
		for l in amphs[aid].get("ludi", []):
			for f in l.get("fighters", []):
				h_sum += float(f.get("height_cm", 0))
				w_sum += float(f.get("weight_kg", 0.0))
				sp_sum += float(f.get("speed", 0.0))
				tg_sum += float(f.get("toughness", 0.0))
				if bool(f.get("is_left_handed", false)):
					scaeva_cnt += 1
				total += 1
	var h_mean := h_sum / float(maxi(1, total))
	var w_mean := w_sum / float(maxi(1, total))
	var sp_mean := sp_sum / float(maxi(1, total))
	var tg_mean := tg_sum / float(maxi(1, total))
	var scaeva_pct := 100.0 * float(scaeva_cnt) / float(maxi(1, total))
	print("  Empire (%d fighters across %d amphitheatres): height=%.1f cm, weight=%.1f kg, speed=%.1f, toughness=%.1f, scaeva=%.1f%%" % [
		total, amphs.size(), h_mean, w_mean, sp_mean, tg_mean, scaeva_pct])
	_check(amphs.size() == 45 and total > 200, "all 45 amphitheatres populated with fighters (%d)" % total)
	_check(h_mean >= 165.0 and h_mean <= 171.0, "Empire mean height grounded near Ephesus 168 cm (%.1f cm)" % h_mean)
	_check(w_mean >= 72.0 and w_mean <= 82.0, "Empire mean weight grounded near hordearii 77 kg (%.1f kg)" % w_mean)
	_check(sp_mean >= 92.0 and sp_mean <= 108.0 and tg_mean >= 92.0 and tg_mean <= 108.0,
		"Empire Speed (%.1f) and Toughness (%.1f) centered on 100-mean bell curve" % [sp_mean, tg_mean])
	_check(scaeva_pct >= 5.0 and scaeva_pct <= 16.0, "Empire scaeva left-handed share near ~10%% (%.1f%%)" % scaeva_pct)

	# Style-fit matrix archetypes
	var mur_fit := SF.best_class_for_stats({"height_cm": 179, "weight_kg": 92.0, "strength": 122.0, "speed": 90.0, "endurance": 114.0, "toughness": 120.0, "skill": 98.0, "bravery": 106.0})
	var ret_fit := SF.best_class_for_stats({"height_cm": 177, "weight_kg": 66.0, "strength": 90.0, "speed": 124.0, "endurance": 108.0, "toughness": 92.0, "skill": 116.0, "bravery": 100.0})
	var thr_fit := SF.best_class_for_stats({"height_cm": 159, "weight_kg": 66.0, "strength": 98.0, "speed": 118.0, "endurance": 98.0, "toughness": 94.0, "skill": 120.0, "bravery": 102.0})
	var prv_fit := SF.best_class_for_stats({"height_cm": 168, "weight_kg": 77.0, "strength": 102.0, "speed": 101.0, "endurance": 102.0, "toughness": 105.0, "skill": 106.0, "bravery": 120.0})
	_check(int(mur_fit["kind"]) == Fighter.GladiatorClass.MURMILLO, "tall/heavy/strong/tough archetype -> Murmillo (got %s)" % str(mur_fit["class_name"]))
	_check(int(ret_fit["kind"]) == Fighter.GladiatorClass.RETIARIUS, "tall/lean/fast/skilled archetype -> Retiarius (got %s)" % str(ret_fit["class_name"]))
	_check(int(thr_fit["kind"]) == Fighter.GladiatorClass.THRAEX, "compact/agile/skilled archetype -> Thraex (got %s)" % str(thr_fit["class_name"]))
	_check(int(prv_fit["kind"]) == Fighter.GladiatorClass.PROVOCATOR, "balanced/brave archetype -> Provocator (got %s)" % str(prv_fit["class_name"]))

	# Visible physique scaling on Fighter
	var big := Fighter.new()
	big.apply_class(Fighter.GladiatorClass.MURMILLO)
	big.apply_career_modifiers({"height_cm": 182, "weight_kg": 96.0, "strength_delta": 0.25, "endurance_delta": -0.05})
	var lean := Fighter.new()
	lean.apply_class(Fighter.GladiatorClass.THRAEX)
	lean.apply_career_modifiers({"height_cm": 158, "weight_kg": 63.0, "strength_delta": -0.10, "endurance_delta": 0.25})
	var ps_big := big.physique_scale()
	var ps_lean := lean.physique_scale()
	_check(ps_big.y > ps_lean.y + 0.10 and ps_big.x > ps_lean.x + 0.12,
		"visible physique_scale distinguishes tall/broad (%.2fx%.2f) from compact/lean (%.2fx%.2f)" % [ps_big.x, ps_big.y, ps_lean.x, ps_lean.y])
	big.free()
	lean.free()


func _test_job65_toughness_and_scaeva() -> void:
	print("--- Job 65: Toughness/Durability & Scaeva Left-Handed Trait ---")
	var tough_def := Fighter.new()
	var fragile_def := Fighter.new()
	var atk := Fighter.new()
	atk.apply_class(Fighter.GladiatorClass.PROVOCATOR)
	tough_def.apply_class(Fighter.GladiatorClass.PROVOCATOR)
	fragile_def.apply_class(Fighter.GladiatorClass.PROVOCATOR)
	tough_def.apply_career_modifiers({"toughness_delta": 0.25})
	fragile_def.apply_career_modifiers({"toughness_delta": -0.20})
	_check(tough_def.max_health > 108.0 and fragile_def.max_health < 95.0,
		"Toughness scales max HP (tough %.1f vs fragile %.1f)" % [tough_def.max_health, fragile_def.max_health])

	atk.position = Vector2(300, 0)
	atk.facing = 1
	tough_def.position = Vector2(380, 0)
	tough_def.facing = -1
	fragile_def.position = Vector2(380, 0)
	fragile_def.facing = -1
	var t_hp0 := tough_def.health
	var f_hp0 := fragile_def.health
	tough_def.receive_hit(atk, 20.0, Fighter.AttackKind.HIGH)
	fragile_def.receive_hit(atk, 20.0, Fighter.AttackKind.HIGH)
	var t_dmg := t_hp0 - tough_def.health
	var f_dmg := f_hp0 - fragile_def.health
	_check(t_dmg < f_dmg - 1.0, "Toughness mitigates unblocked wound damage (%.1f vs %.1f)" % [t_dmg, f_dmg])

	# Scaeva edge vs right-hander, neutralized vs another scaeva.
	var scaeva_atk := Fighter.new()
	scaeva_atk.apply_class(Fighter.GladiatorClass.PROVOCATOR)
	scaeva_atk.apply_career_modifiers({"is_left_handed": true})
	scaeva_atk.position = Vector2(300, 0)
	scaeva_atk.facing = 1
	var right_def := Fighter.new()
	right_def.apply_class(Fighter.GladiatorClass.PROVOCATOR)
	right_def.position = Vector2(380, 0)
	right_def.facing = -1
	var left_def := Fighter.new()
	left_def.apply_class(Fighter.GladiatorClass.PROVOCATOR)
	left_def.apply_career_modifiers({"is_left_handed": true})
	left_def.position = Vector2(380, 0)
	left_def.facing = -1
	_check(scaeva_atk.has_scaeva_edge_against(right_def) and not scaeva_atk.has_scaeva_edge_against(left_def),
		"Scaeva edge active vs right-hander and neutralized vs another Scaeva")
	var r0 := right_def.health
	var l0 := left_def.health
	right_def.receive_hit(scaeva_atk, 20.0, Fighter.AttackKind.HIGH)
	left_def.receive_hit(scaeva_atk, 20.0, Fighter.AttackKind.HIGH)
	_check((r0 - right_def.health) > (l0 - left_def.health) + 0.5,
		"Scaeva deals more clean-hit damage vs right-hander (%.2f) than vs another Scaeva (%.2f)" % [r0 - right_def.health, l0 - left_def.health])

	# Ludus toughness training + Terminology English/Latin check.
	var c := CareerState.new()
	c.start_role(CareerState.Role.FREE_GLADIATOR, Fighter.GladiatorClass.MURMILLO, 6501)
	var tgh0 := int(c.effective_stats_100()["toughness"])
	var tr := c.train("toughness")
	_check(bool(tr["ok"]) and int(c.effective_stats_100()["toughness"]) > tgh0,
		"Ludus toughness training raises 100-mean Toughness (%d -> %d)" % [tgh0, int(c.effective_stats_100()["toughness"])])
	_check(Terminology.to_english("Duritia 110 · [Scaeva]") == "Toughness 110 · [Left-Handed (Scaeva)]",
		"Terminology translates Duritia & Scaeva cleanly to English")

	tough_def.free()
	fragile_def.free()
	atk.free()
	scaeva_atk.free()
	right_def.free()
	left_def.free()


func _test_job62_variety_and_special_finisher() -> void:
	print("--- Job 62: Attack Variety & Special-Attack Finisher Popularity ---")
	var spam := CareerState.compute_popularity_bonuses({"distinct_types": 1, "special_finisher": false}, true, 50)
	var varied := CareerState.compute_popularity_bonuses({"distinct_types": 4, "special_finisher": true, "is_left_handed": true}, true, 50)
	_check(int(spam["total_bonus_fame"]) == 0 and int(spam["crowd_purse_bonus"]) == 0,
		"spamming 1 attack type grants 0 variety bonus")
	_check(int(varied["variety_fame"]) == CareerState.VARIETY_FAME_4 and int(varied["finisher_fame"]) == CareerState.SPECIAL_FINISHER_FAME and int(varied["scaeva_fame"]) == CareerState.SCAEVA_CROWD_FAME_BONUS,
		"4+ attack types (+%d) + special finisher (+%d) + scaeva (+%d) = +%d bonus Fame & +%dd purse" % [
			int(varied["variety_fame"]), int(varied["finisher_fame"]), int(varied["scaeva_fame"]),
			int(varied["total_bonus_fame"]), int(varied["crowd_purse_bonus"])])
	_check((varied["lines_en"] as Array).size() == 3 and (varied["lines_la"] as Array).size() == 3,
		"popularity breakdown provides English & Latin lines (%d/%d)" % [(varied["lines_en"] as Array).size(), (varied["lines_la"] as Array).size()])

	# Verify live Fighter tracks variety and special killing blow!
	var p := Fighter.new()
	var o := Fighter.new()
	p.apply_class(Fighter.GladiatorClass.THRAEX)
	o.apply_class(Fighter.GladiatorClass.MURMILLO)
	p.position = Vector2(300, 0)
	o.position = Vector2(380, 0)
	p.facing = 1
	o.facing = -1
	p.opponent = o
	o.opponent = p
	p.reset(300, 1)
	o.reset(380, -1)
	o.receive_hit(p, 10.0, Fighter.AttackKind.HIGH)
	o.receive_hit(p, 10.0, Fighter.AttackKind.LOW)
	p.try_dodge(-1.0)
	p.state = Fighter.State.IDLE
	o.health = 5.0
	o.receive_signature_strike(p, 15.0, true)
	var sum := p.attack_variety_summary()
	_check(int(sum["distinct_types"]) == 4 and bool(sum["special_finisher"]),
		"live Fighter tracks 4 distinct attack types & special-attack killing blow")
	p.free()
	o.free()


func _test_job58_lanista_assignment_and_ui() -> void:
	print("--- Job 58: Lanista Assigns Slave Gladiator Class by Stats ---")
	var assigned_classes := {}
	for sd in range(100, 125):
		var c := CareerState.new()
		c.start_role(CareerState.Role.SLAVE, -1, sd)
		assigned_classes[c.player_kind] = true
		var expected := int(SF.best_class_for_stats(c.effective_stats_100())["kind"])
		if c.player_kind != expected:
			_check(false, "Slave seed %d matched StyleFit (%d vs %d)" % [sd, c.player_kind, expected])
			return
	_check(assigned_classes.size() >= 3,
		"Lanista assigns varied historical classes across seeds (%d distinct classes)" % assigned_classes.size())

	var sample_c := CareerState.new()
	sample_c.start_role(CareerState.Role.SLAVE, -1, 5801)
	_check(not sample_c.lanista_assignment_reason_en.is_empty() and not sample_c.lanista_assignment_reason_la.is_empty(),
		"Lanista provides both EN & LA assignment explanation: %s" % sample_c.lanista_assignment_reason_en)

	# Verify New Career UI hides class picker for Slave, keeps Free Play intact.
	var main := MAIN_SCENE.instantiate()
	root.add_child(main)
	await process_frame
	var m: CanvasLayer = main.menu
	m.show_new_career()
	m.select_role(CareerState.Role.SLAVE)
	_check(not m._career_type_row.visible and m._slave_lanista_assign_label.visible,
		"New Career hides gladiator-type selector for Slave role and shows Lanista note")
	m.show_free_play()
	_check(m.is_free_play_visible(), "Free Play class picker screen remains completely intact")
	main.queue_free()
	await process_frame


func _test_legacy_save_backfill() -> void:
	print("--- Legacy Save Backfill (Speed, Toughness, Height, Weight, Scaeva) ---")
	var path := "user://test_sprint8_legacy.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("career", "active", true)
	cfg.set_value("career", "role", CareerState.Role.SLAVE)
	cfg.set_value("career", "player_kind", Fighter.GladiatorClass.MURMILLO)
	cfg.set_value("career", "player_name", "Spiculus")
	cfg.set_value("career", "strength_bonus", 0.05)
	cfg.set_value("career", "endurance_bonus", 0.05)
	cfg.set_value("career", "skill_bonus", 0.05)
	cfg.set_value("career", "world_state", {
		"stat_scale": 100,
		"ai_gladiators": [{"id": 1, "name": "Crixus", "kind": 0, "skill": 102.0, "strength": 108.0, "endurance": 104.0, "bravery": 100.0, "talent": 1.0, "fame": 20, "wins": 2}],
		"amphitheatres": {},
	})
	cfg.save(path)

	var loaded := CareerState.new()
	var ok := loaded.load_from_disk(path)
	var st := loaded.effective_stats_100()
	var af: Dictionary = loaded.world_state["ai_gladiators"][0]
	_check(ok and int(st["height_cm"]) >= SF.HEIGHT_MIN_CM and float(st["weight_kg"]) >= SF.WEIGHT_MIN_KG,
		"legacy career save backfills player height (%d cm) and weight (%.1f kg)" % [int(st["height_cm"]), float(st["weight_kg"])])
	_check(loaded.player_potentials.has("domains") and loaded.player_potentials.has("strength"),
		"legacy career save backfills correlated 4-domain & 6-stat potentials")
	_check(af.has("speed") and af.has("toughness") and af.has("height_cm") and af.has("weight_kg") and af.has("is_left_handed") and af.has("potentials"),
		"legacy world save backfills speed (%.1f), toughness (%.1f), height (%d), weight (%.1f), scaeva (%s)" % [
			float(af["speed"]), float(af["toughness"]), int(af["height_cm"]), float(af["weight_kg"]), str(af["is_left_handed"])])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _test_job66_correlated_potentials() -> void:
	print("--- Job 66: Divided Correlated Talents & Per-Stat Potential Ceilings ---")
	var rng := RandomNumberGenerator.new()
	rng.seed = 6601
	var big_pow := 0.0
	var small_pow := 0.0
	var lean_qk := 0.0
	var heavy_qk := 0.0
	var big_iq := 0.0
	var small_iq := 0.0
	var big_grit := 0.0
	var small_grit := 0.0
	var explosive_heavy := 0
	const N := 400
	for _i in N:
		var p_big := SF.roll_potentials(rng, 180, 92.0)
		var p_small := SF.roll_potentials(rng, 158, 62.0)
		var p_lean := SF.roll_potentials(rng, 168, 63.0)
		var p_heavy := SF.roll_potentials(rng, 174, 96.0)
		big_pow += (float(p_big["strength"]) + float(p_big["toughness"])) * 0.5
		small_pow += (float(p_small["strength"]) + float(p_small["toughness"])) * 0.5
		lean_qk += (float(p_lean["speed"]) + float(p_lean["endurance"])) * 0.5
		heavy_qk += (float(p_heavy["speed"]) + float(p_heavy["endurance"])) * 0.5
		big_iq += float(p_big["skill"])
		small_iq += float(p_small["skill"])
		big_grit += float(p_big["bravery"])
		small_grit += float(p_small["bravery"])
		if float(p_heavy["speed"]) >= 1.12:
			explosive_heavy += 1
	big_pow /= float(N)
	small_pow /= float(N)
	lean_qk /= float(N)
	heavy_qk /= float(N)
	big_iq /= float(N)
	small_iq /= float(N)
	big_grit /= float(N)
	small_grit /= float(N)
	print("  Correlated potentials (N=%d): Power big=%.3f vs small=%.3f | Quick lean=%.3f vs heavy=%.3f | IQ big=%.3f vs small=%.3f | Grit big=%.3f vs small=%.3f | rare explosive heavyweights=%d" % [
		N, big_pow, small_pow, lean_qk, heavy_qk, big_iq, small_iq, big_grit, small_grit, explosive_heavy])
	_check(big_pow > small_pow + 0.15, "tall/heavy frame correlates with higher Power/Durability potential (%.3f vs %.3f)" % [big_pow, small_pow])
	_check(lean_qk > heavy_qk + 0.12, "lean frame correlates with higher Quickness/Conditioning potential (%.3f vs %.3f)" % [lean_qk, heavy_qk])
	_check(explosive_heavy >= 1, "bell curve still allows rare explosive heavyweights (%d/%d)" % [explosive_heavy, N])
	_check(absf(big_iq - small_iq) < 0.04 and absf(big_grit - small_grit) < 0.04,
		"Combat IQ (diff %.3f) and Grit (diff %.3f) stay independent of body size" % [absf(big_iq - small_iq), absf(big_grit - small_grit)])

	# Player training tapers near personal per-stat ceiling & respects physiological limit.
	var c := CareerState.new()
	c.start_role(CareerState.Role.FREE_GLADIATOR, Fighter.GladiatorClass.MURMILLO, 6602)
	c.player_potentials = {
		"domains": {"power": 1.25, "quickness": 0.75, "combat_iq": 1.05, "grit": 1.00},
		"strength": 1.25, "toughness": 1.22, "speed": 0.75, "endurance": 0.76, "skill": 1.05, "bravery": 1.00, "overall": 1.01,
	}
	c.strength_bonus = -0.15
	c.speed_bonus = -0.15
	var str_ceil := c.stat_ceiling_100("strength")
	var spd_ceil := c.stat_ceiling_100("speed")
	_check(str_ceil > spd_ceil + 30.0, "personal per-stat ceilings diverge by domain (STR %.1f vs SPD %.1f)" % [str_ceil, spd_ceil])

	# Train strength well below ceiling vs near ceiling -> taper shrinks gain!
	c.actions_left = 10
	var r_low := c.train("strength")
	var gain_low := float(r_low["stat_gain"])
	c.strength_bonus = minf(c.train_cap_for_role() - 0.03, (str_ceil - 105.0) / 100.0)
	var r_near := c.train("strength")
	var gain_near := float(r_near["stat_gain"])
	_check(gain_low > gain_near, "training gain tapers as stat nears personal ceiling (%.3f -> %.3f)" % [gain_low, gain_near])

	# Once at personal ceiling, cannot train that stat past physiological limit (while high-ceiling stat still trains).
	c.speed_bonus = (spd_ceil - 100.0) / 100.0 + 0.01
	_check(not c.can_train("speed") and c.can_train("strength"),
		"cannot train Speed past its personal ceiling (%.1f) while Strength (%.1f) remains trainable" % [spd_ceil, str_ceil])

	# Facilities / doctores raise effective ceiling.
	var ceil_before := c.stat_ceiling_100("strength")
	c.ludus_tier = 2
	c.training_tools_tier = 2
	_check(c.stat_ceiling_100("strength") > ceil_before + 5.0,
		"upgrading ludus & training tools raises effective ceiling (%.1f -> %.1f)" % [ceil_before, c.stat_ceiling_100("strength")])

	# English & Latin scouting labels.
	var en_s := SF.potential_summary(c.player_potentials, false)
	var la_s := SF.potential_summary(c.player_potentials, true)
	_check(en_s.contains("Potential:") and en_s.contains("Power 125") and la_s.contains("Indoles:") and la_s.contains("Vis 125"),
		"English & Latin potential scouting summaries render cleanly (%s | %s)" % [en_s, la_s])

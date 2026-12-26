extends SceneTree
## Sprint 2B (Job 37) verification suite:
## 1. Five-slot catalog & historical class rules (Retiarius bare head, net slot).
## 2. Buying / equipping / autosaving individual items in the Ludus equipment screen.
## 3. Backward-compatible migration of old full-set career saves.
## 4. Real per-slot physics / stat differences in the shared combat model.
## 5. Mix-and-match layered sprite parameters (combat + victory helmet-off).
## 6. Ludus UI fit inside 1280x720 and touch-scroll ergonomics, all roles & types.

const G := Fighter.GladiatorClass
const R := CareerState.Role
const TEST_LEGACY := "user://sprint2b_test_legacy.cfg"
const TEST_SLOT := 8
const KINDS := [G.MURMILLO, G.RETIARIUS, G.SECUTOR, G.THRAEX, G.HOPLOMACHUS, G.PROVOCATOR]

var _failures := 0
var _checks := 0
var _main: Node2D


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		printerr("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _wait(frames: int) -> void:
	for _i in frames:
		await physics_frame


func _fighter(kind: int, slots: Dictionary) -> Fighter:
	var f := Fighter.new()
	root.add_child(f)
	f.apply_class(kind)
	f.apply_career_modifiers({"gear_tier": 1, "gear_condition": 100.0, "gear_slots": slots})
	return f


func _with(kind: int, slot: String, id: String) -> Dictionary:
	var d := GearItems.default_equipped(kind, 1)
	d[slot] = id
	return d


func _run() -> void:
	LegacyState.clear_save(TEST_LEGACY)
	CareerState.delete_slot(TEST_SLOT)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _wait(3)
	_main.career.legacy_path = TEST_LEGACY

	# ==================================================================
	# 1. Catalog & class rules
	# ==================================================================
	_check(GearItems.SLOTS.size() == 5 and GearItems.SLOTS == ["helmet", "armour", "shield", "weapon", "limbs"],
		"five equipment slots: helmet, armour, shield/net, weapon, limbs")
	_check(not GearItems.slot_available(G.RETIARIUS, "helmet") and GearItems.catalog(G.RETIARIUS, "helmet").is_empty(),
		"Retiarius has no helmet slot (fights bare-headed)")
	_check(GearItems.piece_name(G.RETIARIUS, "helmet") == "No Helmet (bare head)", "Retiarius helmet slot is marked N/A")
	var helmets_ok := true
	for k in KINDS:
		if k != G.RETIARIUS and GearItems.catalog(k, "helmet").size() != 4:
			helmets_ok = false
	_check(helmets_ok, "helmeted classes offer 4 helmet tiers")
	_check(GearItems.piece_name(G.RETIARIUS, "shield") == "Net (Rete)" and GearItems.piece_name(G.THRAEX, "shield") == "Parmula"
			and GearItems.piece_name(G.HOPLOMACHUS, "weapon") == "Hasta" and GearItems.piece_name(G.THRAEX, "weapon") == "Sica"
			and GearItems.piece_name(G.PROVOCATOR, "armour") == "Cardiophylax" and GearItems.piece_name(G.RETIARIUS, "armour") == "Galerus",
		"slot pieces are named per class (net, parmula, hasta, sica, cardiophylax, galerus)")
	var cat_ok := true
	for k in KINDS:
		for slot in GearItems.SLOTS:
			if not GearItems.slot_available(k, slot):
				continue
			var cat := GearItems.catalog(k, slot)
			var tiers := {}
			for id in cat:
				var p := GearItems.parse_id(id)
				if p.is_empty() or str(p["slot"]) != slot:
					cat_ok = false
				tiers[int(p["tier"])] = true
			if tiers.size() != 4:
				cat_ok = false
	_check(cat_ok, "every available slot of every class offers Worn, Standard, Fine Forged and Masterwork")
	_check(GearItems.catalog(G.MURMILLO, "weapon").has("weapon:1:light") and GearItems.catalog(G.MURMILLO, "weapon").has("weapon:2:heavy"),
		"Light / Heavy builds offered for Standard and Fine Forged pieces")
	_check(GearItems.parse_id("helmet:1:light").is_empty() and GearItems.parse_id("weapon:9").is_empty(),
		"invalid item ids are rejected")

	# ==================================================================
	# 2. Buy / equip / autosave
	# ==================================================================
	var c := CareerState.new()
	c.legacy_path = TEST_LEGACY
	c.start_role(R.FREE_GLADIATOR, G.MURMILLO, 5)
	c.current_slot = TEST_SLOT
	c.denarii = 500
	_check(c.equipped_item("helmet") == "helmet:1" and c.equipped_item("weapon") == "weapon:1",
		"fresh Free Gladiator starts with Standard pieces in every slot")
	var money := c.denarii
	var buy := c.buy_item("weapon:3")
	_check(bool(buy["ok"]) and c.owns_item("weapon:3") and c.denarii == money - GearItems.price("weapon:3"),
		"buying one Masterwork weapon costs its price and adds it to owned items")
	_check(c.equipped_item("weapon") == "weapon:1", "buying does not auto-equip")
	var eq := c.equip_item("weapon:3")
	_check(bool(eq["ok"]) and c.equipped_item("weapon") == "weapon:3" and c.equipped_item("helmet") == "helmet:1",
		"equipping the weapon changes only the weapon slot")
	c.buy_item("limbs:1:light")
	c.equip_item("limbs:1:light")
	_check(c.equipped_item("limbs") == "limbs:1:light", "Light limbs can be bought and equipped independently")
	_check(not bool(c.buy_item("weapon:3")["ok"]), "cannot buy a piece twice")
	_check(not bool(c.equip_item("shield:3")["ok"]), "cannot equip a piece that is not owned")
	c.autosave()
	var c2 := CareerState.new()
	c2.legacy_path = TEST_LEGACY
	_check(c2.load_from_slot(TEST_SLOT) and c2.equipped_item("weapon") == "weapon:3" and c2.equipped_item("limbs") == "limbs:1:light"
			and c2.owns_item("weapon:3") and c2.denarii == c.denarii,
		"individual equipment and owned pieces survive save/load of the career slot")

	var slave := CareerState.new()
	slave.legacy_path = TEST_LEGACY
	slave.start_new(G.THRAEX, 3)
	slave.denarii = 500
	_check(slave.equipped_item("helmet") == "helmet:0", "fresh Slave starts with Worn pieces")
	_check(not slave.can_buy_item("helmet:3"), "Slave cannot buy Masterwork pieces (role cap kept)")

	# Retiarius career cannot buy helmets.
	var ret := CareerState.new()
	ret.legacy_path = TEST_LEGACY
	ret.start_role(R.FREE_GLADIATOR, G.RETIARIUS, 4)
	ret.denarii = 500
	_check(not ret.gear_equipped.has("helmet") and not ret.can_buy_item("helmet:2"), "Retiarius career has no helmet equipped or purchasable")
	_check(ret.buy_item("shield:2")["ok"] and ret.equip_item("shield:2")["ok"] and ret.equipped_item("shield") == "shield:2",
		"Retiarius buys and equips a Fine Forged net in the shield/net slot")

	# Lanista: each roster fighter keeps its own pieces.
	var lan := CareerState.new()
	lan.legacy_path = TEST_LEGACY
	lan.start_role(R.LANISTA, G.SECUTOR, 6)
	lan.denarii = 500
	lan.buy_item("shield:2")
	lan.equip_item("shield:2")
	var first_shield := lan.equipped_item("shield")
	lan.select_fighter(1)
	var second_shield := lan.equipped_item("shield")
	lan.select_fighter(0)
	_check(first_shield == "shield:2" and second_shield != "shield:2" and lan.equipped_item("shield") == "shield:2",
		"Lanista roster fighters keep their own equipped pieces")

	# ==================================================================
	# 3. Old save migration
	# ==================================================================
	var old := CareerState.new()
	old.legacy_path = TEST_LEGACY
	old.start_role(R.FREE_GLADIATOR, G.HOPLOMACHUS, 8)
	old.gear_tier = CareerState.GearTier.FINE_FORGED
	old.wins = 3
	old.fame = 77
	old.current_slot = TEST_SLOT
	old.save_to_slot(TEST_SLOT)
	# Strip the new keys to simulate a pre-Sprint-2B save.
	var cfg := ConfigFile.new()
	cfg.load(CareerState.slot_path(TEST_SLOT))
	cfg.erase_section_key("career", "gear_equipped")
	cfg.erase_section_key("career", "gear_owned")
	cfg.erase_section_key("career", "gear_slots_version")
	cfg.save(CareerState.slot_path(TEST_SLOT))
	var mig := CareerState.new()
	mig.legacy_path = TEST_LEGACY
	var loaded := mig.load_from_slot(TEST_SLOT)
	var all_fine := true
	for slot in GearItems.SLOTS:
		if mig.equipped_item(slot) != GearItems.make_id(slot, CareerState.GearTier.FINE_FORGED):
			all_fine = false
	_check(loaded and all_fine and mig.gear_tier == CareerState.GearTier.FINE_FORGED,
		"old save with only gear_tier migrates: every slot gets that tier")
	_check(mig.wins == 3 and mig.fame == 77 and mig.player_kind == G.HOPLOMACHUS, "migration keeps career progress")

	# Old Lanista save with roster entries lacking per-slot gear.
	var oldl := CareerState.new()
	oldl.legacy_path = TEST_LEGACY
	oldl.start_role(R.LANISTA, G.PROVOCATOR, 9)
	oldl.current_slot = TEST_SLOT
	oldl.save_to_slot(TEST_SLOT)
	cfg = ConfigFile.new()
	cfg.load(CareerState.slot_path(TEST_SLOT))
	cfg.erase_section_key("career", "gear_equipped")
	cfg.erase_section_key("career", "gear_owned")
	var ros: Array = cfg.get_value("career", "roster", [])
	for i in ros.size():
		var rf: Dictionary = ros[i]
		rf.erase("gear_equipped")
		rf.erase("gear_owned")
		ros[i] = rf
	cfg.set_value("career", "roster", ros)
	cfg.save(CareerState.slot_path(TEST_SLOT))
	var migl := CareerState.new()
	migl.legacy_path = TEST_LEGACY
	var ll := migl.load_from_slot(TEST_SLOT)
	var roster_ok := ll and migl.roster.size() >= 2
	for rf in migl.roster:
		var rfd: Dictionary = rf
		if not rfd.has("gear_equipped"):
			roster_ok = false
			continue
		var ge: Dictionary = rfd["gear_equipped"]
		if str(ge.get("weapon", "")) != GearItems.make_id("weapon", int(rfd["gear_tier"])):
			roster_ok = false
	_check(roster_ok, "old Lanista roster entries migrate to per-slot pieces matching their gear_tier")

	# Corrupt / invalid slot data falls back safely.
	var bad := CareerState.new()
	bad.legacy_path = TEST_LEGACY
	bad.start_role(R.FREE_GLADIATOR, G.RETIARIUS, 2)
	bad.current_slot = TEST_SLOT
	bad.save_to_slot(TEST_SLOT)
	cfg = ConfigFile.new()
	cfg.load(CareerState.slot_path(TEST_SLOT))
	cfg.set_value("career", "gear_equipped", {"helmet": "helmet:2", "weapon": "weapon:99", "shield": "net"})
	cfg.set_value("career", "gear_owned", ["junk", "weapon:2"])
	cfg.save(CareerState.slot_path(TEST_SLOT))
	var badl := CareerState.new()
	badl.legacy_path = TEST_LEGACY
	var bl := badl.load_from_slot(TEST_SLOT)
	_check(bl and not badl.gear_equipped.has("helmet") and GearItems.is_valid_for(G.RETIARIUS, "weapon", badl.equipped_item("weapon"))
			and GearItems.is_valid_for(G.RETIARIUS, "shield", badl.equipped_item("shield")) and not badl.gear_owned.has("junk"),
		"invalid saved pieces are replaced by safe defaults (no crash)")

	# ==================================================================
	# 4. Physics / stat impact
	# ==================================================================
	for k in KINDS:
		var base := Fighter.new()
		root.add_child(base)
		base.apply_class(k)
		base.apply_career_modifiers({"gear_tier": 1, "gear_condition": 100.0})
		var std := _fighter(k, GearItems.default_equipped(k, 1))
		var same: bool = is_equal_approx(base.damage_multiplier, std.damage_multiplier) and is_equal_approx(base.taken_scale, std.taken_scale) \
			and is_equal_approx(base.high_taken_scale, std.high_taken_scale) and is_equal_approx(base.low_taken_scale, std.low_taken_scale) \
			and is_equal_approx(base.block_strength, std.block_strength) and is_equal_approx(base.speed, std.speed) \
			and is_equal_approx(base.gear_mass_kg, std.gear_mass_kg) and is_equal_approx(base.weapon_mass_kg, std.weapon_mass_kg) \
			and is_equal_approx(base.stamina_regen_scale, std.stamina_regen_scale)
		_check(same, "%s: Standard pieces in every slot fight exactly like the old Standard set" % Fighter.class_name_of(k))
		base.queue_free()
		std.queue_free()

	var m_std := _fighter(G.MURMILLO, GearItems.default_equipped(G.MURMILLO, 1))
	var m_heavy := _fighter(G.MURMILLO, _with(G.MURMILLO, "shield", "shield:1:heavy"))
	var m_light := _fighter(G.MURMILLO, _with(G.MURMILLO, "shield", "shield:1:light"))
	_check(m_heavy.gear_mass_kg > m_std.gear_mass_kg and m_light.gear_mass_kg < m_std.gear_mass_kg,
		"Heavy shield adds weight, Light shield removes weight")
	_check(m_heavy.speed < m_std.speed and m_light.speed > m_std.speed, "shield weight changes movement speed")
	_check(m_heavy.acceleration < m_std.acceleration and m_light.acceleration > m_std.acceleration, "shield weight changes acceleration")
	_check(m_heavy._build_rate() < m_std._build_rate(), "heavier kit builds up step pace more slowly")
	_check(m_heavy.gear_fatigue() > m_std.gear_fatigue() and m_heavy.action_cost(10.0) > m_std.action_cost(10.0),
		"heavier kit raises stamina drain per action")
	_check(m_heavy.stamina_regen_scale < m_std.stamina_regen_scale and m_light.stamina_regen_scale > m_std.stamina_regen_scale,
		"kit weight changes stamina recovery")
	_check(m_heavy.block_strength > m_std.block_strength and m_light.block_strength < m_std.block_strength,
		"Heavy shield blocks more, Light shield blocks less")

	var m_hw := _fighter(G.MURMILLO, _with(G.MURMILLO, "weapon", "weapon:1:heavy"))
	var m_lw := _fighter(G.MURMILLO, _with(G.MURMILLO, "weapon", "weapon:1:light"))
	var m_mw := _fighter(G.MURMILLO, _with(G.MURMILLO, "weapon", "weapon:3"))
	_check(m_hw.weapon_mass_kg > m_std.weapon_mass_kg and m_lw.weapon_mass_kg < m_std.weapon_mass_kg,
		"weapon build changes swing weight")
	var w_std: float = m_std.attack_timing(Fighter.AttackKind.HIGH)["windup"]
	var w_heavy: float = m_hw.attack_timing(Fighter.AttackKind.HIGH)["windup"]
	var w_light: float = m_lw.attack_timing(Fighter.AttackKind.HIGH)["windup"]
	_check(w_heavy > w_std and w_light < w_std, "Heavy weapon winds up slower, Light weapon quicker (%.3f / %.3f / %.3f s)" % [w_light, w_std, w_heavy])
	var r_std: float = m_std.attack_timing(Fighter.AttackKind.LOW)["recovery"]
	var r_heavy: float = m_hw.attack_timing(Fighter.AttackKind.LOW)["recovery"]
	_check(r_heavy > r_std, "Heavy weapon recovers slower")
	_check(m_hw.damage_multiplier > m_std.damage_multiplier and m_lw.damage_multiplier < m_std.damage_multiplier,
		"Heavy weapon hits harder, Light weapon softer")
	_check(m_hw.attack_reach(Fighter.AttackKind.HIGH) > m_std.attack_reach(Fighter.AttackKind.HIGH)
			and m_lw.attack_reach(Fighter.AttackKind.HIGH) < m_std.attack_reach(Fighter.AttackKind.HIGH), "weapon build changes reach")
	_check(m_mw.damage_multiplier > m_std.damage_multiplier and is_equal_approx(m_mw.weapon_mass_kg, m_std.weapon_mass_kg),
		"Masterwork weapon adds damage without changing weight")

	var m_helm := _fighter(G.MURMILLO, _with(G.MURMILLO, "helmet", "helmet:3"))
	var m_wornhelm := _fighter(G.MURMILLO, _with(G.MURMILLO, "helmet", "helmet:0"))
	_check(m_helm.high_taken_scale < m_std.high_taken_scale and m_wornhelm.high_taken_scale > m_std.high_taken_scale,
		"helmet tier changes damage taken from high blows")
	_check(is_equal_approx(m_helm.low_taken_scale, m_std.low_taken_scale), "helmet does not change low-blow damage")
	var m_limbs := _fighter(G.MURMILLO, _with(G.MURMILLO, "limbs", "limbs:3"))
	_check(m_limbs.low_taken_scale < m_std.low_taken_scale and is_equal_approx(m_limbs.high_taken_scale, m_std.high_taken_scale),
		"Masterwork limbs reduce low-blow damage only")
	var p_arm := _fighter(G.PROVOCATOR, _with(G.PROVOCATOR, "armour", "armour:0"))
	var p_std := _fighter(G.PROVOCATOR, GearItems.default_equipped(G.PROVOCATOR, 1))
	_check(p_arm.high_taken_scale > p_std.high_taken_scale, "Worn cardiophylax lets more damage through")
	var m_worn_all := _fighter(G.MURMILLO, GearItems.default_equipped(G.MURMILLO, 0))
	var m_old_worn := Fighter.new()
	root.add_child(m_old_worn)
	m_old_worn.apply_class(G.MURMILLO)
	m_old_worn.apply_career_modifiers({"gear_tier": 0, "gear_condition": 100.0})
	_check(is_equal_approx(m_worn_all.damage_multiplier, m_old_worn.damage_multiplier)
			and is_equal_approx(m_worn_all.high_taken_scale * m_worn_all.taken_scale, m_old_worn.high_taken_scale * m_old_worn.taken_scale)
			and is_equal_approx(m_worn_all.block_strength, m_old_worn.block_strength),
		"Worn pieces in every slot match the old Worn set multipliers")

	# Net properties (Retiarius).
	var r_net_h := _fighter(G.RETIARIUS, _with(G.RETIARIUS, "shield", "shield:1:heavy"))
	var r_net_l := _fighter(G.RETIARIUS, _with(G.RETIARIUS, "shield", "shield:1:light"))
	_check(r_net_h.net_hold_mult > 1.0 and r_net_l.net_hold_mult < 1.0, "Heavy net holds harder, Light net weaker")
	var victim := Fighter.new()
	root.add_child(victim)
	victim.apply_class(G.SECUTOR)
	victim.opponent = r_net_h
	var slow_h: float = victim._tangle_step_slow()
	victim.opponent = r_net_l
	var slow_l: float = victim._tangle_step_slow()
	_check(slow_h > slow_l, "a fighter caught in a Heavy net is slowed more than in a Light net")

	# ==================================================================
	# 5. Mix-and-match layered sprites
	# ==================================================================
	for k in KINDS:
		var f := Fighter.new()
		root.add_child(f)
		f.apply_class(k)
		f.set_gear_tier(1)
		var plain := f.layered_composite_image(k, f.body_color)
		var plain_v := f.victory_composite_image(k, f.body_color)
		f.set_slot_tiers(1, 1, 1, 1, 1)
		var same_slots := f.layered_composite_image(k, f.body_color)
		_check(plain.get_data() == same_slots.get_data(), "%s: uniform slot tiers reproduce the Job 26 layered sprite" % Fighter.class_name_of(k))
		# Mixed: masterwork helmet, worn limbs, fine armour.
		f.set_slot_tiers(3, 2, 0, 1, 1)
		var mixed := f.layered_composite_image(k, f.body_color)
		var mixed_v := f.victory_composite_image(k, f.body_color)
		if k == G.RETIARIUS:
			_check(mixed.get_data() != plain.get_data(), "%s: mixed armour/limbs tiers change the sprite" % Fighter.class_name_of(k))
		else:
			_check(mixed.get_data() != plain.get_data(), "%s: mixed helmet/armour/limbs tiers change the sprite" % Fighter.class_name_of(k))
		_check(mixed.get_size() == plain.get_size() and mixed_v.get_size() == plain_v.get_size(),
			"%s: mixed layers keep the frame grid (alignment unchanged)" % Fighter.class_name_of(k))
		# Changing only the helmet tier changes only helmet pixels.
		if k != G.RETIARIUS:
			f.set_slot_tiers(0, 1, 1, 1, 1)
			var helm0 := f.armour_slot_layer_image(k, false)
			var std_arm := f.layer_image(k, "armour", 1)
			var changed := 0
			var changed_low := 0
			for y in helm0.get_height():
				for x in helm0.get_width():
					if helm0.get_pixel(x, y) != std_arm.get_pixel(x, y):
						changed += 1
						if y % f.sprite_frame_size(k).y > int(f.sprite_frame_size(k).y * 0.72):
							changed_low += 1
			_check(changed > 0, "%s: helmet tier alone changes helmet pixels (%d)" % [Fighter.class_name_of(k), changed])
			f.set_slot_tiers(1, 1, 0, 1, 1)
			var limb0 := f.armour_slot_layer_image(k, false)
			_check(limb0.get_data() != std_arm.get_data(), "%s: limbs tier alone changes greave/manica pixels" % Fighter.class_name_of(k))
		f.queue_free()

	# Career slots flow to sprite tiers.
	var cs := CareerState.new()
	cs.legacy_path = TEST_LEGACY
	cs.start_role(R.FREE_GLADIATOR, G.SECUTOR, 12)
	cs.denarii = 500
	cs.buy_item("helmet:3")
	cs.equip_item("helmet:3")
	cs.buy_item("limbs:0")
	var pf := Fighter.new()
	root.add_child(pf)
	pf.apply_class(G.SECUTOR)
	pf.apply_career_modifiers(cs.player_modifiers())
	_check(pf.visible_helmet_tier() == 3 and pf.visible_limbs_tier() == 1 and pf.armor_tier == 1,
		"career helmet tier shows on the sprite independently of limbs/armour")

	# ==================================================================
	# 6. Ludus UI & touch scroll
	# ==================================================================
	var ls: LudusScreen = _main.menu.get("_ludus_screen") if _main.menu.get("_ludus_screen") != null else null
	if ls == null:
		for ch in _main.menu.get_children():
			if ch is LudusScreen:
				ls = ch
	for role in [R.SLAVE, R.FREE_GLADIATOR, R.LANISTA]:
		for k in KINDS:
			var cc := CareerState.new()
			cc.legacy_path = TEST_LEGACY
			cc.start_role(role, k, 20)
			cc.current_slot = TEST_SLOT
			cc.denarii = 300
			ls.show_ludus(cc)
			await _wait(2)
			var gb := ls.get_gear_button()
			var gr := gb.get_global_rect()
			var fits := gr.position.x >= 0 and gr.end.x <= 1280 and gr.end.y <= 720
			ls.open_gear(cc)
			await _wait(2)
			var view_ok := ls.is_gear_visible()
			var hb := ls.get_gear_slot_button("helmet")
			var helmet_rule := (hb.disabled and hb.text.contains("N/A")) if k == G.RETIARIUS else not hb.disabled
			var rows_ok := ls.gear_rows().size() > 0
			var inside := true
			for b in [ls.get_gear_close_button(), hb, ls.get_gear_slot_button("weapon")]:
				var rr: Rect2 = (b as Control).get_global_rect()
				if rr.position.x < 0 or rr.position.y < 0 or rr.end.x > 1280.5 or rr.end.y > 720.5:
					inside = false
			var ts := ls.get_gear_touch_scroll()
			var sc := ls.get_gear_scroll()
			var touch_ok := ts != null and not sc.follow_focus
			for row in ls.gear_rows():
				var ab: Button = row.get_meta("action_button")
				if ab.mouse_filter != Control.MOUSE_FILTER_PASS:
					touch_ok = false
			_check(fits and view_ok and helmet_rule and rows_ok and inside and touch_ok,
				"%s %s: Equipment screen opens, fits 1280x720, helmet rule ok, touch-scroll attached" % [CareerState.role_name_of(role), Fighter.class_name_of(k)])
			ls.close_gear()

	# UI buy + equip autosaves into the active slot.
	var ui := CareerState.new()
	ui.legacy_path = TEST_LEGACY
	ui.start_role(R.FREE_GLADIATOR, G.MURMILLO, 21)
	ui.current_slot = TEST_SLOT
	ui.denarii = 300
	_main.career = ui
	ls.show_ludus(ui)
	ls.open_gear(ui)
	ls.select_gear_slot("weapon")
	await _wait(2)
	var target: Button = null
	for row in ls.gear_rows():
		if str(row.get_meta("item_id")) == "weapon:2":
			target = row.get_meta("action_button")
	_check(target != null and target.text.begins_with("Buy"), "Fine Forged weapon row shows a Buy button")
	if target != null:
		target.pressed.emit()
	await _wait(2)
	_check(ui.owns_item("weapon:2"), "tapping Buy purchases the piece")
	for row in ls.gear_rows():
		if str(row.get_meta("item_id")) == "weapon:2":
			target = row.get_meta("action_button")
	_check(target != null and target.text == "Equip", "owned piece row shows an Equip button")
	if target != null:
		target.pressed.emit()
	await _wait(2)
	var saved := ConfigFile.new()
	saved.load(CareerState.slot_path(TEST_SLOT))
	var saved_slots = saved.get_value("career", "gear_equipped", {})
	_check(ui.equipped_item("weapon") == "weapon:2" and saved_slots is Dictionary and str(saved_slots.get("weapon", "")) == "weapon:2",
		"tapping Equip wears the piece and autosaves it into the active slot")
	var txt := ls.gear_item_effect_text(ui, "weapon:2:heavy")
	_check(txt.contains("Weight") and txt.contains("Damage"), "gear rows show beginner-friendly stat effects")

	CareerState.delete_slot(TEST_SLOT)
	LegacyState.clear_save(TEST_LEGACY)
	print("SPRINT 2B GEAR TEST SUMMARY: %d / %d checks passed." % [_checks - _failures, _checks])
	quit(0 if _failures == 0 else 1)

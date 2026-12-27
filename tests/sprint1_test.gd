extends SceneTree
## Sprint 1 (Job 29): automatic career autosave, 3-hit net escape, victory
## helmet-off pose, and the visible missio verdict scene.
##   godot --headless --path . --fixed-fps 60 --script res://tests/sprint1_test.gd

var _main: Node2D
var _passes := 0
var _failures := 0


func _initialize() -> void:
	_clear_storage()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _clear_storage() -> void:
	for i in range(1, CareerState.SLOT_COUNT + 1):
		CareerState.delete_slot(i)
	for path in [CareerState.SAVE_PATH, LegacyState.SAVE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _wait_result(career: bool, limit: int = 900) -> void:
	var frames := 0
	while frames < limit:
		if career and _main.menu.is_career_result_visible():
			return
		if not career and _main.menu.is_result_visible():
			return
		await physics_frame
		frames += 1


func _slot_cfg(slot: int) -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(CareerState.slot_path(slot))
	return cfg


func _run() -> void:
	await _wait(3)
	await _test_autosave()
	await _test_net()
	await _test_victory_pose()
	await _test_missio()
	_clear_storage()
	print("RESULT: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)


# ---------------------------------------------------------------------------
# 1. Autosave
# ---------------------------------------------------------------------------
func _test_autosave() -> void:
	var menu = _main.menu
	_clear_storage()
	_check(CareerState.first_empty_slot() == 1, "first empty slot is 1 when nothing is saved")
	menu.show_title()
	menu.show_new_career()
	await _wait(2)
	var slot_btn: Button = menu.get_new_career_slot_button()
	_check(slot_btn != null and slot_btn.text.contains("Autosave slot: 1"), "New Career setup shows the selected slot, default first empty (%s)" % slot_btn.text)
	_check(slot_btn.size.y >= 48.0 or slot_btn.custom_minimum_size.y >= 48.0, "slot button is tall enough to tap")
	menu.get_start_career_button().pressed.emit()
	await _wait(3)
	_check(_main.career.current_slot == 1 and CareerState.slot_occupied(1), "Start New Career autosaves into slot 1 without a manual save")

	var ludus: LudusScreen = menu.get_ludus_screen()
	var ind: Control = ludus.get_autosave_label()
	_check(ind is Label and (ind as Label).text == "Autosaved · Slot 1", "Ludus shows subtle 'Autosaved · Slot 1' indicator")
	var manual := false
	for b in ludus.get_ludus_root().find_children("*", "Button", true, false):
		if (b as Button).text == "Save Career":
			manual = true
	_check(not manual, "manual Save Career button removed from the Ludus")

	# Purchase / upgrade + ludus actions.
	_main.career.denarii = 500
	_main.career.actions_left = 2
	var tier_before: int = _main.career.gear_tier
	ludus.get_action_button("upgrade").pressed.emit()
	await _wait(2)
	var c1 := _slot_cfg(1)
	_check(_main.career.gear_tier > tier_before and int(c1.get_value("career", "gear_tier", -1)) == _main.career.gear_tier,
		"upgrade / purchase autosaves into the active slot")
	ludus.get_action_button("train_strength").pressed.emit()
	await _wait(2)
	c1 = _slot_cfg(1)
	_check(absf(float(c1.get_value("career", "strength_bonus", -9.0)) - _main.career.strength_bonus) < 0.001,
		"training action autosaves into the active slot")

	# Bout win.
	_main.start_career_bout()
	await _wait(2)
	_main.opponent.health = 0.0
	_main._on_fighter_died(_main.opponent)
	await _wait_result(true)
	c1 = _slot_cfg(1)
	_check(menu.is_career_result_visible() and int(c1.get_value("career", "wins", -1)) == 1,
		"bout win autosaves into the active slot")
	_check(int(c1.get_value("career", "current_slot", 0)) == 1, "slot file keeps its slot link (backward compatible format)")

	# Bout loss with missio.
	menu.get_ludus_screen().get_result_primary_button().pressed.emit()
	await _wait(2)
	_main.career.forced_missio_roll = 0.0
	_main.start_career_bout()
	await _wait(2)
	_main.player.health = 0.0
	_main._on_fighter_died(_main.player)
	await _wait_result(true)
	c1 = _slot_cfg(1)
	_check(int(c1.get_value("career", "missio_count", -1)) == 1 and int(c1.get_value("career", "losses", -1)) == 1,
		"bout loss with missio autosaves into the active slot")

	# Death clears the slot so the finished life cannot be reloaded.
	menu.get_ludus_screen().get_result_primary_button().pressed.emit()
	await _wait(2)
	_main.career.forced_missio_roll = 0.999
	_main.start_career_bout()
	await _wait(2)
	_main.player.health = 0.0
	_main._on_fighter_died(_main.player)
	await _wait_result(true)
	_check(_main.career.status == "dead" and not CareerState.slot_occupied(1),
		"death outcome is autosaved: the ended career's slot is cleared")

	# Retirement (rudis) stays saved and promotion autosaves.
	_clear_storage()
	menu.show_title()
	menu.show_new_career()
	menu.get_start_career_button().pressed.emit()
	await _wait(3)
	_main.career.bout_number = CareerState.TOTAL_BOUTS
	_main.start_career_bout()
	await _wait(2)
	_main.opponent.health = 0.0
	_main._on_fighter_died(_main.opponent)
	await _wait_result(true)
	c1 = _slot_cfg(1)
	_check(_main.career.status == "freed" and CareerState.slot_occupied(1) and str(c1.get_value("career", "status", "")) == "freed",
		"retirement (rudis earned) is autosaved into the slot")
	menu.get_ludus_screen().get_result_primary_button().pressed.emit()
	await _wait(3)
	c1 = _slot_cfg(1)
	_check(_main.career.role == CareerState.Role.FREE_GLADIATOR
		and int(c1.get_value("career", "role", -1)) == CareerState.Role.FREE_GLADIATOR,
		"role promotion autosaves into the active slot")

	# Lanista hiring / roster.
	_main.career.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 7)
	_main.career.current_slot = 1
	_main.career.denarii = 500
	menu.show_ludus(_main.career)
	await _wait(2)
	var before: int = _main.career.roster.size()
	ludus.get_recruit_button().pressed.emit()
	await _wait(2)
	c1 = _slot_cfg(1)
	var saved_roster = c1.get_value("career", "roster", [])
	_check(_main.career.roster.size() == before + 1 and saved_roster is Array and saved_roster.size() == _main.career.roster.size(),
		"hiring a roster gladiator (Lanista) autosaves into the active slot")
	if _main.career.roster.size() > 1:
		ludus.get_roster_button(1).pressed.emit()
		await _wait(2)
		c1 = _slot_cfg(1)
		_check(int(c1.get_value("career", "selected_fighter_index", -1)) == _main.career.selected_fighter_index,
			"managing the roster (selecting a fighter) autosaves")

	# Choosing another slot on the New Career screen.
	_clear_storage()
	var filler := CareerState.new()
	filler.start_new(Fighter.GladiatorClass.MURMILLO, 3)
	filler.save_to_slot(1)
	_check(CareerState.first_empty_slot() == 2, "first empty slot skips occupied slot 1")
	menu.show_title()
	menu.show_new_career()
	await _wait(2)
	_check(slot_btn.text.contains("Autosave slot: 2"), "setup defaults to the first empty slot (2)")
	slot_btn.pressed.emit()
	await _wait(2)
	var slots: SaveSlotsScreen = menu.get_slots_screen()
	_check(menu.is_slots_visible() and slots.mode == SaveSlotsScreen.Mode.PICK, "tapping the slot button opens the slot grid to choose")
	slots.get_slot_button(4).pressed.emit()
	await _wait(2)
	_check(menu.is_new_career_visible() and _main.new_career_slot == 4 and slot_btn.text.contains("slot: 4"),
		"choosing slot 4 returns to setup and shows slot 4")
	menu.get_start_career_button().pressed.emit()
	await _wait(3)
	_check(_main.career.current_slot == 4 and CareerState.slot_occupied(4) and CareerState.slot_occupied(1),
		"new career autosaves into the chosen slot 4 and leaves slot 1 intact")

	# All slots full: Start Career asks for a slot; occupied pick needs 2 taps.
	_clear_storage()
	for i in range(1, 11):
		var f := CareerState.new()
		f.start_new(Fighter.GladiatorClass.MURMILLO, i)
		f.save_to_slot(i)
	menu.show_title()
	menu.show_new_career()
	await _wait(2)
	_check(slot_btn.text.contains("full"), "setup says all 10 slots are full")
	menu.get_start_career_button().pressed.emit()
	await _wait(2)
	_check(menu.is_slots_visible() and slots.mode == SaveSlotsScreen.Mode.PICK and not menu.is_ludus_visible(),
		"all slots full: Start Career opens the slot grid to pick one")
	slots.get_slot_button(6).pressed.emit()
	await _wait(1)
	_check(menu.is_slots_visible() and slots.get_slot_button(6).text.contains("Tap again"),
		"picking an occupied slot asks for a second tap")
	slots.get_slot_button(6).pressed.emit()
	await _wait(3)
	_check(menu.is_ludus_visible() and _main.career.current_slot == 6 and _main.career.week == 1,
		"second tap starts the new career autosaving into slot 6")

	# Load Career still manages the grid; legacy untouched.
	var legacy := LegacyState.new()
	legacy.record_rudis_earned(50)
	legacy.save_to_disk()
	menu.show_title()
	menu.get_load_career_button().pressed.emit()
	await _wait(2)
	_check(menu.is_slots_visible() and slots.mode == SaveSlotsScreen.Mode.LOAD, "Load Career opens the 10-slot grid in Load mode")
	slots.get_clear_button(3).pressed.emit()
	slots.get_clear_button(3).pressed.emit()
	await _wait(1)
	_check(not CareerState.slot_occupied(3), "Load Career 2-tap X clears a slot")
	_check(LegacyState.load_or_default().rudis_earned == 1, "clearing a slot never touches user://legacy.cfg")
	slots.get_slot_button(6).pressed.emit()
	await _wait(3)
	_check(menu.is_ludus_visible() and _main.career.current_slot == 6, "Load Career loads an occupied slot")

	# Backward compatibility: an older slot file without newer keys loads.
	var old := ConfigFile.new()
	old.set_value("career", "active", true)
	old.set_value("career", "role", CareerState.Role.SLAVE)
	old.set_value("career", "week", 2)
	old.save(CareerState.slot_path(8))
	var oldc := CareerState.new()
	_check(oldc.load_from_slot(8) and oldc.week == 2 and oldc.current_slot == 8, "older slot save files still load")
	_clear_storage()


# ---------------------------------------------------------------------------
# 2. 3-hit net escape
# ---------------------------------------------------------------------------
func _catch_player_in_net() -> void:
	_main.start_round()
	_main.player_controller.enabled = false
	_main.player_controller.set_physics_process(false)
	_main.ai_controller.enabled = false
	_main.player.apply_class(Fighter.GladiatorClass.SECUTOR)
	_main.opponent.apply_class(Fighter.GladiatorClass.RETIARIUS)
	_main.player.reset(540.0, 1)
	_main.opponent.reset(740.0, -1)
	await _wait(3)
	_main.opponent.try_signature()
	for i in 90:
		await _wait(1)
		if _main.player.is_tangled():
			break


func _test_net() -> void:
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	await _catch_player_in_net()
	_check(p.is_tangled() and p.net_hits_left() == 3, "net catch: player tangled with 3 hits left")
	var opp_hp := o.health
	# Blocking still works.
	p.wants_block = true
	p.block_height = Fighter.AttackKind.HIGH
	await _wait(2)
	_check(p.is_blocking(), "tangled: defending / blocking still works")
	p.wants_block = false
	await _wait(2)
	_check(p.try_attack(Fighter.AttackKind.HIGH) and p.net_hits_left() == 2, "tangled: high attack cuts the net (3 -> 2)")
	_check(not p.try_attack(Fighter.AttackKind.LOW) and p.net_hits_left() == 2, "cut recovery prevents mashing in the next frames")
	await _wait(24)
	_check(p.try_attack(Fighter.AttackKind.LOW) and p.net_hits_left() == 1, "tangled: low attack cuts the net (2 -> 1)")
	await _wait(24)
	_check(p.is_tangled(), "still tangled after 2 cuts")
	_check(p.try_signature() and not p.is_tangled() and p.net_hits_left() == 0, "3rd cut (signature) frees the player")
	await _wait(30)
	_check(is_equal_approx(o.health, opp_hp), "cutting the net never damages the opponent")
	_check(p.try_attack(Fighter.AttackKind.HIGH), "after breaking free the player can attack again")
	await _wait(60)

	# Stamina: a cut costs stamina, and without stamina no cut.
	await _catch_player_in_net()
	var st := p.stamina
	p.try_attack(Fighter.AttackKind.HIGH)
	_check(p.stamina < st, "a net cut costs stamina (%.1f -> %.1f)" % [st, p.stamina])
	await _wait(24)
	p.stamina = 0.0
	_check(not p.try_cut_net() and p.net_hits_left() == 2, "no stamina: the cut does not count")
	await _wait(120)
	_check(p.is_tangled(), "net does not fall off by waiting (must be cut 3 times)")

	# Reset clears the net.
	p.reset(540.0, 1)
	_check(not p.is_tangled() and p.net_hits_left() == 0, "bout reset clears the net state")

	# AI caught in the net cuts itself free.
	_main.start_round()
	_main.player_controller.enabled = false
	_main.ai_controller.enabled = true
	p.apply_class(Fighter.GladiatorClass.RETIARIUS)
	o.apply_class(Fighter.GladiatorClass.SECUTOR)
	p.reset(540.0, 1)
	o.reset(740.0, -1)
	await _wait(3)
	p.try_signature()
	var caught := false
	for i in 90:
		await _wait(1)
		if o.is_tangled():
			caught = true
			break
	_check(caught and o.net_hits_left() == 3, "AI secutor caught in the player's net")
	var php := p.health
	var freed := false
	var min_left := 3
	for i in 400:
		await _wait(1)
		if o.is_tangled():
			min_left = mini(min_left, o.net_hits_left())
		else:
			freed = true
			break
	_check(freed, "AI fighter cuts the net and breaks free")
	_check(min_left < 3, "AI cut the net progressively (lowest remaining %d)" % min_left)
	_main.ai_controller.enabled = false
	_main.round_active = false


# ---------------------------------------------------------------------------
# 3. Victory helmet-off pose
# ---------------------------------------------------------------------------
func _test_victory_pose() -> void:
	var kinds := [Fighter.GladiatorClass.MURMILLO, Fighter.GladiatorClass.RETIARIUS, Fighter.GladiatorClass.SECUTOR,
		Fighter.GladiatorClass.THRAEX, Fighter.GladiatorClass.HOPLOMACHUS, Fighter.GladiatorClass.PROVOCATOR]
	var f: Fighter = _main.player
	for k in kinds:
		f.apply_class(k)
		var all_layers := true
		var tiers_differ := false
		var base: PackedByteArray = PackedByteArray()
		for tier in 4:
			f.set_armor_tier(tier)
			f.set_weapon_tier(tier)
			f.set_shield_tier(tier)
			for layer in Fighter.SPRITE_LAYERS:
				var img: Image = f.victory_layer_image(k, layer, tier)
				if img == null or img.get_width() != f.sprite_frame_size(k).x:
					all_layers = false
			var comp: Image = f.victory_composite_image(k, f.body_color)
			if comp == null or comp.is_invisible():
				all_layers = false
			if tier == 1:
				base = comp.get_data()
			elif comp.get_data() != base:
				tiers_differ = true
		_check(all_layers, "%s: victory pose has all 4 layers for all 4 gear tiers" % Fighter.class_name_of(k))
		_check(tiers_differ, "%s: victory pose changes with gear tier" % Fighter.class_name_of(k))
		f.set_armor_tier(1)

	# Helmeted types: the armour layer of the victory pose holds the held helmet
	# above the head, and the body layer holds the bare face.
	for k in kinds:
		if k == Fighter.GladiatorClass.RETIARIUS:
			continue
		var armour: Image = f.victory_layer_image(k, "armour", 1)
		var body: Image = f.victory_layer_image(k, "body", 1)
		var top_armour := 0
		var face := 0
		var fh := armour.get_height()
		for y in fh:
			for x in armour.get_width():
				if y < fh * 0.30 and armour.get_pixel(x, y).a > 0.5:
					top_armour += 1
		# Face skin pixels in the head band of the body layer.
		for y in range(int(fh * 0.15), int(fh * 0.56)):
			for x in body.get_width():
				var c := body.get_pixel(x, y)
				if c.a > 0.5 and c.r > 0.6 and c.g > 0.4 and c.b > 0.3 and c.r > c.b:
					face += 1
		_check(top_armour > 20, "%s: victory pose holds the helmet aloft (%d armour px high up)" % [Fighter.class_name_of(k), top_armour])
		var idle_body: Image = f.layer_image(k, "body", 1)
		var idle_face := 0
		var fw := f.sprite_frame_size(k).x
		for y in range(int(fh * 0.15), int(fh * 0.56)):
			for x in fw:
				var c2 := idle_body.get_pixel(x, y)
				if c2.a > 0.5 and c2.r > 0.6 and c2.g > 0.4 and c2.b > 0.3 and c2.r > c2.b:
					idle_face += 1
		_check(face > 20 and face > idle_face + 15, "%s: victory pose shows the bare face (%d skin px vs %d helmeted idle)" % [Fighter.class_name_of(k), face, idle_face])
	var r_weapon: Image = f.victory_layer_image(Fighter.GladiatorClass.RETIARIUS, "weapon", 1)
	var high := 0
	for y in int(r_weapon.get_height() * 0.3):
		for x in r_weapon.get_width():
			if r_weapon.get_pixel(x, y).a > 0.5:
				high += 1
	_check(high > 5, "Retiarius: victory pose raises the trident (%d weapon px high up)" % high)

	# In a Free Play bout the winner takes the victory pose.
	_main.menu.show_title()
	_main.start_round()
	await _wait(2)
	_main.opponent.health = 0.0
	_main._on_fighter_died(_main.opponent)
	var saw := false
	for i in 900:
		await physics_frame
		if _main.player.victory_pose:
			saw = true
		if _main.menu.is_result_visible():
			break
	_check(saw and _main.player.victory_pose, "Free Play win: the victor takes the victory helmet-off pose")
	_check(_main.menu.is_result_visible(), "Free Play result panel appears after the verdict scene")
	_main.player.reset(400.0, 1)
	_check(not _main.player.victory_pose, "reset clears the victory pose")

	# Career win.
	_main.start_career_mode(true)
	await _wait(2)
	_main.start_career_bout()
	await _wait(2)
	_main.opponent.health = 0.0
	_main._on_fighter_died(_main.opponent)
	saw = false
	for i in 900:
		await physics_frame
		if _main.player.victory_pose:
			saw = true
		if _main.menu.is_career_result_visible():
			break
	_check(saw, "Career win: the victor takes the victory helmet-off pose")


# ---------------------------------------------------------------------------
# 4. Missio verdict
# ---------------------------------------------------------------------------
func _test_missio() -> void:
	var c := CareerState.new()
	c.start_new(Fighter.GladiatorClass.MURMILLO, 11)
	c.fame = 0
	var timid := CareerState.bravery_score(5.0, 0, 2, 8.0)
	var brave := CareerState.bravery_score(70.0, 7, 14, 45.0)
	_check(brave > timid and brave <= 1.0 and timid >= 0.0, "bravery grows with damage, blocks, engagement and duration (%.2f < %.2f)" % [timid, brave])
	var low := c.missio_survival_chance(timid)
	var high := c.missio_survival_chance(brave)
	_check(high > low + 0.2, "brave loser is more likely to be spared (%.2f vs %.2f)" % [high, low])
	c.fame = 100
	_check(c.missio_survival_chance(brave) > high, "fame / popularity raises the missio chance")
	c.fame = 20
	c.role = CareerState.Role.SLAVE
	var slave_chance := c.missio_survival_chance(0.5)
	c.role = CareerState.Role.FREE_GLADIATOR
	var free_chance := c.missio_survival_chance(0.5)
	_check(is_equal_approx(slave_chance, free_chance), "free vs slave status does not change missio (%.2f == %.2f)" % [slave_chance, free_chance])

	# missus periit
	_check(is_zero_approx(c.missus_periit_chance(40.0)) and c.missus_periit_chance(5.0) > 0.0
		and c.missus_periit_chance(5.0) < 0.3, "missus periit only after extreme trauma, and rare")
	c.start_new(Fighter.GladiatorClass.MURMILLO, 12)
	c.forced_missio_roll = 0.0
	c.forced_periit_roll = 0.0
	c.last_bout_stats = {"loser_damage": 50.0, "loser_blocks": 5, "loser_attacks": 10, "loser_hp": 0.0, "duration": 30.0}
	var out := c.record_bout_result(false, 0.0)
	_check(str(out["outcome"]) == "missus_periit" and not c.active, "spared loser with extreme trauma can die later of wounds (missus periit)")
	c.start_new(Fighter.GladiatorClass.MURMILLO, 12)
	c.forced_missio_roll = 0.0
	c.forced_periit_roll = 0.99
	c.last_bout_stats = {"loser_damage": 50.0, "loser_blocks": 5, "loser_attacks": 10, "loser_hp": 0.0, "duration": 30.0}
	out = c.record_bout_result(false, 0.0)
	_check(str(out["outcome"]) == "missio" and c.active, "spared loser otherwise survives with missio")

	# Verdict scene in Free Play defeat: appeal, umpire, verdict, skip.
	_main.menu.show_title()
	_main.start_round()
	await _wait(2)
	_main.player.health = 0.0
	_main._on_fighter_died(_main.player)
	var vs: VerdictScene = _main.verdict_scene
	var appeal_seen := false
	for i in 300:
		await physics_frame
		if vs.is_active():
			break
	_check(vs.is_active(), "defeat starts the missio verdict scene in the arena")
	_check(not vs.request_skip(), "cannot skip before the verdict is revealed")
	for i in 60:
		await physics_frame
		if _main.player.appeal_pose:
			appeal_seen = true
	_check(appeal_seen, "defeated fighter raises a finger (ad digitum)")
	_check(vs.verdict == "mitte" or vs.verdict == "iugula", "verdict is MITTE or IUGULA (%s)" % vs.verdict)
	for i in 200:
		await physics_frame
		if vs.verdict_revealed:
			break
	_check(vs.verdict_revealed and (vs.verdict_banner_text() == "MITTE" or vs.verdict_banner_text() == "IUGULA"),
		"crowd and editor reveal the verdict banner (%s)" % vs.verdict_banner_text())
	_check(not _main.menu.is_result_visible(), "result panel waits for the verdict scene")
	_check(vs.request_skip(), "tap skips once the verdict is revealed")
	await _wait_result(false, 120)
	_check(_main.menu.is_result_visible(), "after skipping, the result panel appears promptly")

	# Family-friendly IUGULA is non-graphic.
	vs.start("iugula", _main.player, _main.opponent, BloodFx.Level.FAMILY_FRIENDLY)
	vs.verdict_revealed = true
	_check(vs.family_friendly and vs._subtitle().contains("carried out"), "Family-Friendly Iugula: carried out, never bloody")
	vs.start("iugula", _main.player, _main.opponent, BloodFx.Level.REALISTIC)
	_check(not vs.family_friendly, "Realistic keeps its own verdict wording")
	vs.stop()

	# Career defeat verdict follows the recorded outcome.
	_main.start_career_mode(true)
	await _wait(2)
	_main.career.forced_missio_roll = 0.0
	_main.career.forced_periit_roll = 0.99
	_main.start_career_bout()
	await _wait(2)
	_main.player.health = 0.0
	_main._on_fighter_died(_main.player)
	await _wait_result(true)
	_check(_main.last_verdict == "mitte", "career missio shows MITTE")
	_main.menu.get_ludus_screen().get_result_primary_button().pressed.emit()
	await _wait(2)
	_main.career.forced_missio_roll = 0.999
	_main.start_career_bout()
	await _wait(2)
	_main.player.health = 0.0
	_main._on_fighter_died(_main.player)
	await _wait_result(true)
	_check(_main.last_verdict == "iugula", "career death shows IUGULA")

	# Draw: stantes missi when time expires with both standing.
	_main.menu.show_title()
	_main.start_round()
	await _wait(2)
	_main.player.stat_damage_dealt = 60.0
	_main.player.stat_blocks = 6
	_main.player.stat_attacks = 12
	_main.opponent.stat_damage_dealt = 60.0
	_main.opponent.stat_blocks = 6
	_main.opponent.stat_attacks = 12
	_main.bout_time = Main_limit() - 0.01
	for i in 5:
		await physics_frame
		if not _main.round_active:
			break
	_check(not _main.round_active, "time expiry stops an undecided bout")
	for i in 60:
		await physics_frame
		if vs.is_active():
			break
	_check(vs.is_active() and vs.verdict == "stantes_missi" and vs.verdict_banner_text() == "STANTES MISSI",
		"both standing and brave at time expiry: stantes missi")
	await _wait_result(false)
	# The visible text may already be translated to English (default terminology).
	var draw_text: String = _main.menu.get_result_text()
	_check(_main.menu.is_result_visible() and draw_text == Terminology.display("STANTES MISSI - DRAW")
		or (_main.menu.is_result_visible() and draw_text == "STANTES MISSI - DRAW"),
		"draw result is shown after the verdict scene")

	# Career draw continues without win or loss.
	var d := CareerState.new()
	d.start_new(Fighter.GladiatorClass.MURMILLO, 5)
	var dr := d.record_draw(true)
	_check(str(dr["outcome"]) == "draw" and d.wins == 0 and d.losses == 0 and d.active and d.fame == CareerState.DRAW_FAME,
		"career draw: no win, no loss, career continues")


func Main_limit() -> float:
	return 90.0

extends SceneTree
## Job 24: 3-option Main Menu, 10-slot career save/load, and pixel-art navigation UI.
##   godot --headless --path . --fixed-fps 60 --script res://tests/save_slots_menu_test.gd

const TEST_LEGACY := "user://legacy_save_slots_test.cfg"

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


func _fits(node: Control, label: String) -> void:
	var bounds := Rect2()
	var first := true
	for c in node.find_children("*", "Control", true, false):
		var ctl: Control = c
		if not ctl.is_visible_in_tree() or ctl is ColorRect:
			continue
		if not (ctl is Button or ctl is Label or ctl is TextureRect or ctl is PanelContainer):
			continue
		var cr := ctl.get_global_rect()
		if cr.size.x <= 0.0 or cr.size.y <= 0.0:
			continue
		if first:
			bounds = cr
			first = false
		else:
			bounds = bounds.merge(cr)
	var needed := bounds.size
	var rect := bounds
	var ok := needed.x <= 1280.0 and needed.y <= 720.0 \
		and rect.position.x >= -1.0 and rect.position.y >= -1.0 \
		and rect.end.x <= 1281.0 and rect.end.y <= 721.0
	_check(ok, "%s fits within 1280 x 720 (min %.0f x %.0f, rect %.0f,%.0f-%.0f,%.0f)" % [
		label, needed.x, needed.y, rect.position.x, rect.position.y, rect.end.x, rect.end.y])


func _buttons_inside(buttons: Array, label: String, min_h: float) -> void:
	var inside := true
	var big := true
	var smallest := Vector2(9999, 9999)
	for b in buttons:
		var btn: Button = b
		if not btn.is_visible_in_tree():
			continue
		var r := btn.get_global_rect()
		smallest.x = minf(smallest.x, r.size.x)
		smallest.y = minf(smallest.y, r.size.y)
		if r.position.x < -1.0 or r.position.y < -1.0 or r.end.x > 1281.0 or r.end.y > 721.0:
			inside = false
		if r.size.y < min_h or r.size.x < 64.0:
			big = false
	_check(inside, "%s: every visible button is inside 1280 x 720" % label)
	_check(big, "%s: buttons are touch-sized (smallest %.0f x %.0f)" % [label, smallest.x, smallest.y])


func _no_overlap(buttons: Array, label: String) -> void:
	var rects: Array[Rect2] = []
	for b in buttons:
		var btn: Button = b
		if btn.is_visible_in_tree():
			rects.append(btn.get_global_rect())
	var overlap := false
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if rects[i].grow(-1.0).intersects(rects[j].grow(-1.0)):
				overlap = true
	_check(not overlap, "%s: visible buttons do not overlap (%d buttons)" % [label, rects.size()])


func _run() -> void:
	await _wait(3)
	var G := Fighter.GladiatorClass
	var R := CareerState.Role
	var menu = _main.menu

	# ------------------------------------------------------------------
	# 1. Main Menu: three options + banner art + navigation and Back.
	# ------------------------------------------------------------------
	_check(menu.is_title_visible() and menu.get_page() == menu.Page.MAIN, "Main Menu is showing at start")
	var fp: Button = menu.get_free_play_button()
	var nc: Button = menu.get_career_button()
	var lc: Button = menu.get_load_career_button()
	_check(fp != null and fp.text == "Free Play", "Main Menu has Free Play")
	_check(nc != null and nc.text == "Start New Career", "Main Menu has Start New Career")
	_check(lc != null and lc.text == "Load Career", "Main Menu has Load Career")
	_check(fp.icon != null and nc.icon != null and lc.icon != null, "Main Menu buttons carry pixel-art icons")
	var banner_found := false
	for child in menu._title_screen.find_children("*", "TextureRect", true, false):
		var tr: TextureRect = child
		if tr.texture != null and tr.texture.resource_path == UiArt.BANNER:
			banner_found = true
	_check(banner_found, "Main Menu shows the Rudis banner art")
	# Job 27 + Sprint 4: Main Menu has the three primary buttons plus Amphitheatres and Options.
	_check(menu._title_screen.find_children("*", "Button", true, false).size() == 5,
		"Main Menu itself has the three primary buttons plus Amphitheatres and Options")
	_check(menu.get_options_button() != null and menu.get_options_button().text == "Options"
			and menu.get_options_button().icon != null, "Main Menu has Options with a pixel-art icon")
	await _wait(2)
	_fits(menu._title_screen, "Main Menu")
	_buttons_inside([fp, nc, lc, menu.get_amphitheatres_button(), menu.get_options_button()], "Main Menu", 64.0)
	_no_overlap([fp, nc, lc, menu.get_options_button()], "Main Menu")

	fp.pressed.emit()
	await _wait(2)
	_check(menu.is_free_play_visible() and not menu.is_title_visible(), "Free Play opens the Free Play setup")
	_fits(menu._free_play_screen, "Free Play setup")
	var fp_buttons: Array = []
	for b in menu._free_play_screen.find_children("*", "Button", true, false):
		fp_buttons.append(b)
	_check(fp_buttons.size() == 6 + 6 + 3 + 2, "Free Play setup has You (6), Opponent (6), Arena (<, name = next region, >), Back, Start Fight (%d)" % fp_buttons.size())
	_check(menu.get_start_fight_button().text == "Start Fight", "Free Play setup has Start Fight")
	_buttons_inside(fp_buttons, "Free Play setup", 40.0)
	_no_overlap(fp_buttons, "Free Play setup")
	menu.get_free_play_back_button().pressed.emit()
	await _wait(2)
	_check(menu.is_title_visible() and not menu.is_free_play_visible(), "Back from Free Play returns to Main Menu")

	menu.get_start_fight_button()  # exists
	fp.pressed.emit()
	await _wait(1)
	menu.get_start_fight_button().pressed.emit()
	await _wait(2)
	_check(_main.round_active and not _main.in_career_mode and not menu.is_free_play_visible(),
		"Start Fight launches a Free Play duel")
	_main.round_active = false
	menu.show_title()
	await _wait(1)

	nc.pressed.emit()
	await _wait(2)
	_check(menu.is_new_career_visible() and not menu.is_title_visible(), "Start New Career opens the New Career setup")
	_fits(menu._new_career_screen, "New Career setup")
	var nc_buttons: Array = []
	for b in menu._new_career_screen.find_children("*", "Button", true, false):
		nc_buttons.append(b)
	_check(nc_buttons.size() == 3 + 6 + 2, "New Career setup has Role (3), You (6), Back, Start Career; Violence moved to Options (%d)" % nc_buttons.size())
	_check(menu.get_role_button(R.FREE_GLADIATOR).disabled and menu.get_role_button(R.FREE_GLADIATOR).text.contains("Locked"),
		"New Career setup marks locked roles (Locked)")
	_buttons_inside(nc_buttons, "New Career setup", 40.0)
	_no_overlap(nc_buttons, "New Career setup")
	menu.get_new_career_back_button().pressed.emit()
	await _wait(2)
	_check(menu.is_title_visible() and not menu.is_new_career_visible(), "Back from New Career returns to Main Menu")

	lc.pressed.emit()
	await _wait(2)
	_check(menu.is_slots_visible() and not menu.is_title_visible(), "Load Career opens the 10-slot screen")
	var slots: SaveSlotsScreen = menu.get_slots_screen()
	_check(slots.mode == SaveSlotsScreen.Mode.LOAD and slots.get_title_text() == "LOAD CAREER", "slot screen opens in Load mode")
	var listed := CareerState.list_slots()
	_check(listed.size() == 10, "list_slots returns 10 entries (%d)" % listed.size())
	var all_empty := true
	var empty_disabled := true
	for i in range(1, 11):
		if bool(listed[i - 1]["occupied"]):
			all_empty = false
		var sb: Button = slots.get_slot_button(i)
		if sb == null or not sb.disabled or not sb.text.contains("Empty Slot"):
			empty_disabled = false
	_check(all_empty, "all 10 slots start empty")
	_check(empty_disabled, "empty slots are disabled and labelled Empty Slot in Load mode")
	await _wait(2)
	_fits(slots, "10-slot Load Career screen")
	var load_buttons: Array = [slots.get_back_button()]
	for i in range(1, 11):
		load_buttons.append(slots.get_slot_button(i))
	_buttons_inside(load_buttons, "10-slot Load screen", 80.0)
	_no_overlap(load_buttons, "10-slot Load screen")
	var rows := {}
	for i in range(1, 11):
		rows[int(slots.get_slot_button(i).get_global_rect().position.y)] = true
	_check(rows.size() == 5, "10 slots are laid out as 2 columns x 5 rows (%d rows)" % rows.size())
	slots.get_back_button().pressed.emit()
	await _wait(2)
	_check(menu.is_title_visible() and not menu.is_slots_visible(), "Back from Load Career returns to Main Menu")

	# ------------------------------------------------------------------
	# 2. Save slots: Slave, Free Gladiator, Lanista in different slots.
	# ------------------------------------------------------------------
	var slave := CareerState.new()
	slave.legacy_path = TEST_LEGACY
	slave.start_role(R.SLAVE, G.RETIARIUS, 11)
	slave.week = 3
	slave.bout_number = 3
	slave.denarii = 27
	slave.fame = 14
	slave.health = 63.0
	slave.gear_tier = CareerState.GearTier.STANDARD
	slave.gear_condition = 72.0
	slave.strength_bonus = 0.02
	slave.endurance_bonus = -0.01
	slave.skill_bonus = 0.06
	slave.actions_left = 1
	_check(slave.save_to_slot(2), "Slave career saves to slot 2")
	_check(slave.current_slot == 2, "saving links the career to slot 2")

	var free := CareerState.new()
	free.legacy_path = TEST_LEGACY
	free.start_role(R.FREE_GLADIATOR, G.THRAEX, 22)
	free.week = 4
	free.bout_number = 2
	free.denarii = 91
	free.fame = 77
	free.health = 48.0
	free.gear_tier = CareerState.GearTier.FINE_FORGED
	free.gear_condition = 55.0
	free.skill_bonus = 0.12
	free.select_contract(1)
	_check(free.save_to_slot(5), "Free Gladiator career saves to slot 5")

	var lan := CareerState.new()
	lan.legacy_path = TEST_LEGACY
	lan.start_role(R.LANISTA, G.MURMILLO, 33)
	lan.recruit_gladiator(G.SECUTOR)
	lan.select_fighter(1)
	lan.week = 6
	lan.denarii = 140
	lan.fame = 120
	lan.lanista_wins = 3
	lan.health = 81.0
	_check(lan.save_to_slot(10), "Lanista career saves to slot 10")
	_check(not lan.save_to_slot(0) and not lan.save_to_slot(11), "slots outside 1..10 are rejected")

	listed = CareerState.list_slots()
	var occupied_slots: Array[int] = []
	for e in listed:
		if bool(e["occupied"]):
			occupied_slots.append(int(e["slot"]))
	_check(occupied_slots == [2, 5, 10], "list_slots marks slots 2, 5 and 10 occupied (%s)" % str(occupied_slots))
	var e2: Dictionary = listed[1]
	_check(str(e2["role_name"]) == "Slave" and str(e2["fighter_summary"]) == "Retiarius",
		"slot 2 metadata: Slave · Retiarius (%s · %s)" % [e2["role_name"], e2["fighter_summary"]])
	_check(int(e2["week"]) == 3 and int(e2["bout"]) == 3 and int(e2["denarii"]) == 27 and int(e2["fame"]) == 14,
		"slot 2 metadata: week, bout, denarii, fame")
	_check(str(e2["saved_at"]).length() >= 16, "slot 2 metadata has a readable timestamp (%s)" % str(e2["saved_at"]))
	var e5: Dictionary = listed[4]
	_check(str(e5["role_name"]) == CareerState.role_name_of(R.FREE_GLADIATOR) and str(e5["fighter_summary"]) == "Thraex"
		and int(e5["denarii"]) == 91 and int(e5["fame"]) == 77, "slot 5 metadata: Free Gladiator · Thraex · 91d · Fame 77")
	var e10: Dictionary = listed[9]
	_check(str(e10["role_name"]) == "Lanista" and str(e10["fighter_summary"]).begins_with("Ludus ("),
		"slot 10 metadata: Lanista · %s" % str(e10["fighter_summary"]))
	_check(int(listed[0]["slot"]) == 1 and int(listed[9]["slot"]) == 10, "slot entries are numbered 1..10")

	var l2 := CareerState.new()
	_check(l2.load_from_slot(2), "slot 2 loads")
	_check(l2.role == R.SLAVE and l2.player_kind == G.RETIARIUS and l2.week == 3 and l2.bout_number == 3,
		"slot 2 restores Slave, Retiarius, week 3, bout 3")
	_check(l2.denarii == 27 and l2.fame == 14 and is_equal_approx(l2.health, 63.0), "slot 2 restores denarii, fame, HP")
	_check(l2.gear_tier == CareerState.GearTier.STANDARD and is_equal_approx(l2.gear_condition, 72.0),
		"slot 2 restores gear tier and condition")
	_check(is_equal_approx(l2.strength_bonus, 0.02) and is_equal_approx(l2.endurance_bonus, -0.01)
		and is_equal_approx(l2.skill_bonus, 0.06) and l2.actions_left == 1, "slot 2 restores training stats and actions left")
	_check(l2.opponent_kind == slave.opponent_kind and l2.current_slot == 2, "slot 2 restores opponent and links current slot")

	var l5 := CareerState.new()
	_check(l5.load_from_slot(5), "slot 5 loads")
	_check(l5.role == R.FREE_GLADIATOR and l5.player_kind == G.THRAEX and l5.week == 4 and l5.bout_number == 2,
		"slot 5 restores Free Gladiator, Thraex, week, contract number")
	_check(l5.denarii == 91 and l5.fame == 77 and is_equal_approx(l5.health, 48.0), "slot 5 restores denarii, fame, HP")
	_check(l5.gear_tier == CareerState.GearTier.FINE_FORGED and is_equal_approx(l5.gear_condition, 55.0)
		and is_equal_approx(l5.skill_bonus, 0.12), "slot 5 restores gear and skill")
	_check(l5.contracts.size() == free.contracts.size() and l5.selected_contract_index == 1
		and l5.opponent_kind == free.opponent_kind, "slot 5 restores contracts and selected contract")

	var l10 := CareerState.new()
	_check(l10.load_from_slot(10), "slot 10 loads")
	_check(l10.role == R.LANISTA and l10.roster.size() == lan.roster.size() and l10.selected_fighter_index == 1,
		"slot 10 restores Lanista roster and active fighter")
	var roster_same := l10.roster.size() == lan.roster.size()
	for i in lan.roster.size():
		if i < l10.roster.size():
			for key in ["name", "kind", "alive", "gear_tier"]:
				if str(l10.roster[i].get(key)) != str(lan.roster[i].get(key)):
					roster_same = false
	_check(roster_same, "slot 10 restores every roster fighter")
	_check(l10.week == 6 and l10.denarii == 140 and l10.fame == 120 and l10.lanista_wins == 3
		and is_equal_approx(l10.health, 81.0), "slot 10 restores week, denarii, fame, wins, HP")
	_check(not CareerState.new().load_from_slot(1), "loading an empty slot fails safely")

	# Overwrite slot 2 with the Free Gladiator career.
	_check(free.save_to_slot(2), "slot 2 can be overwritten")
	var o2 := CareerState.new()
	o2.load_from_slot(2)
	_check(o2.role == R.FREE_GLADIATOR and o2.denarii == 91, "overwritten slot 2 now holds the Free Gladiator career")
	_check(CareerState.slot_occupied(5) and CareerState.slot_occupied(10), "overwriting slot 2 leaves other slots intact")

	# Legacy survives slot deletes.
	var legacy := LegacyState.new()
	legacy.record_run_started(R.SLAVE)
	legacy.record_rudis_earned(80)
	legacy.save_to_disk()
	CareerState.delete_slot(2)
	CareerState.delete_slot(5)
	_check(not CareerState.slot_occupied(2) and not CareerState.slot_occupied(5), "delete_slot clears slots 2 and 5")
	_check(CareerState.slot_occupied(10), "delete_slot leaves slot 10 intact")
	var legacy_after := LegacyState.load_or_default()
	_check(legacy_after.rudis_earned == 1 and legacy_after.is_role_unlocked(R.FREE_GLADIATOR),
		"LegacyState is preserved after deleting slots")

	# ------------------------------------------------------------------
	# 3. UI flow: new career -> Ludus -> Save Career -> slots.
	# ------------------------------------------------------------------
	menu.show_title()
	menu.show_new_career()
	menu.get_start_career_button().pressed.emit()
	await _wait(3)
	_check(menu.is_ludus_visible() and _main.in_career_mode, "Start Career opens the Ludus")
	var ludus: LudusScreen = menu.get_ludus_screen()
	var save_btn: Button = ludus.get_save_career_button()
	_check(save_btn != null and save_btn.text == "Save Career" and save_btn.icon != null,
		"Ludus has a Save Career button with the wax-tablet icon")
	await _wait(2)
	_fits(ludus.get_ludus_root(), "Slave Ludus with Save Career")
	var ludus_buttons: Array = []
	for b in ludus.get_ludus_root().find_children("*", "Button", true, false):
		ludus_buttons.append(b)
	_buttons_inside(ludus_buttons, "Slave Ludus", 40.0)
	_no_overlap(ludus_buttons, "Slave Ludus")

	save_btn.pressed.emit()
	await _wait(2)
	_check(menu.is_slots_visible() and not menu.is_ludus_visible(), "Save Career opens the 10-slot screen")
	_check(slots.mode == SaveSlotsScreen.Mode.SAVE and slots.get_title_text() == "SAVE CAREER", "slot screen opens in Save mode")
	_check(slots.get_back_button().text == "Back to Ludus", "Save mode offers Back to Ludus")
	_check(not slots.get_slot_button(1).disabled and slots.get_slot_button(1).text.contains("Empty Slot"),
		"empty slots are tappable in Save mode")
	_check(not slots.get_clear_button(10).visible, "Save mode hides the Clear buttons")
	await _wait(2)
	_fits(slots, "10-slot Save Career screen")
	var save_buttons: Array = [slots.get_back_button()]
	for i in range(1, 11):
		save_buttons.append(slots.get_slot_button(i))
	_buttons_inside(save_buttons, "10-slot Save screen", 80.0)
	_no_overlap(save_buttons, "10-slot Save screen")

	slots.get_slot_button(1).pressed.emit()
	await _wait(1)
	_check(CareerState.slot_occupied(1) and slots.get_status_text() == "Saved to Slot 1", "tapping empty Slot 1 saves and confirms")
	_check(slots.get_slot_button(1).text.contains("Slave") and _main.career.current_slot == 1,
		"Slot 1 card updates and the career links to Slot 1")
	# Slot 10 holds the other Lanista career: first tap asks, second tap overwrites.
	slots.get_slot_button(10).pressed.emit()
	await _wait(1)
	var still_lan := CareerState.new()
	still_lan.load_from_slot(10)
	_check(slots.get_slot_button(10).text.contains("Tap again to overwrite Slot 10") and still_lan.role == R.LANISTA,
		"first tap on an occupied slot asks to overwrite and does not overwrite yet")
	slots.get_slot_button(10).pressed.emit()
	await _wait(1)
	var over := CareerState.new()
	over.load_from_slot(10)
	_check(over.role == R.SLAVE and slots.get_status_text() == "Saved to Slot 10" and _main.career.current_slot == 10,
		"second tap overwrites Slot 10 and confirms")
	slots.get_back_button().pressed.emit()
	await _wait(2)
	_check(menu.is_ludus_visible() and not menu.is_slots_visible(), "Back to Ludus returns to the Ludus")

	# Load from Main Menu.
	menu.career_title_pressed.emit()
	await _wait(2)
	menu.get_load_career_button().pressed.emit()
	await _wait(2)
	_check(not slots.get_slot_button(1).disabled and slots.get_slot_button(1).text.contains("Slave"),
		"Load mode shows the saved Slave career in Slot 1")
	_check(slots.get_clear_button(1).visible and not slots.get_clear_button(1).disabled, "occupied slots show a Clear button")
	_check(slots.get_clear_button(3).disabled, "empty slots have no active Clear button")
	await _wait(1)
	var load_clear: Array = []
	for i in range(1, 11):
		load_clear.append(slots.get_slot_button(i))
		load_clear.append(slots.get_clear_button(i))
	load_clear.append(slots.get_back_button())
	_buttons_inside(load_clear, "10-slot Load screen with Clear buttons", 80.0)
	_no_overlap(load_clear, "10-slot Load screen with Clear buttons")
	_fits(slots, "10-slot Load screen with saved careers")

	slots.get_clear_button(1).pressed.emit()
	await _wait(1)
	_check(CareerState.slot_occupied(1) and slots.get_clear_button(1).text == "Sure?",
		"first tap on Clear asks for confirmation and keeps the slot")
	slots.get_clear_button(1).pressed.emit()
	await _wait(1)
	_check(not CareerState.slot_occupied(1) and slots.get_slot_button(1).disabled, "second tap on Clear deletes Slot 1")

	slots.get_slot_button(10).pressed.emit()
	await _wait(3)
	_check(menu.is_ludus_visible() and _main.in_career_mode and _main.career.current_slot == 10
		and _main.career.role == R.SLAVE, "tapping an occupied slot loads that career into the Ludus")

	# ------------------------------------------------------------------
	# 4. Free Gladiator and Lanista Ludus screens with Save Career.
	# ------------------------------------------------------------------
	_main.career.start_role(R.FREE_GLADIATOR, G.HOPLOMACHUS, 44)
	menu.show_ludus(_main.career)
	await _wait(2)
	_fits(ludus.get_ludus_root(), "Free Gladiator Ludus with Save Career")
	_main.career.start_role(R.LANISTA, G.PROVOCATOR, 55)
	menu.show_ludus(_main.career)
	await _wait(2)
	_fits(ludus.get_ludus_root(), "Lanista Ludus with Save Career")
	var lan_buttons: Array = []
	for b in ludus.get_ludus_root().find_children("*", "Button", true, false):
		lan_buttons.append(b)
	_no_overlap(lan_buttons, "Lanista Ludus")

	menu.show_career_result(_main.career, {"outcome": "win", "opponent_name": "Novice Provocator", "purse": 10, "fame_gain": 5})
	await _wait(2)
	_fits(ludus.get_result_root(), "Career result screen")
	_main.in_career_mode = false
	menu.show_result(true)
	await _wait(2)
	_fits(menu._result_screen, "Quick Duel result screen")

	# ------------------------------------------------------------------
	# 5. Pixel-art navigation textures.
	# ------------------------------------------------------------------
	var expected := {
		UiArt.BANNER: Vector2i(112, 40),
		UiArt.ICON_FREE_PLAY: Vector2i(32, 32),
		UiArt.ICON_NEW_CAREER: Vector2i(32, 32),
		UiArt.ICON_LOAD_CAREER: Vector2i(32, 32),
		UiArt.ICON_SAVE: Vector2i(32, 32),
		UiArt.ICON_BACK: Vector2i(32, 32),
		UiArt.ICON_OPTIONS: Vector2i(32, 32),
		UiArt.ICON_ARENAS: Vector2i(32, 32),
		UiArt.PANEL: Vector2i(48, 48),
		UiArt.BUTTON_NORMAL: Vector2i(32, 32),
		UiArt.BUTTON_HOVER: Vector2i(32, 32),
		UiArt.BUTTON_PRESSED: Vector2i(32, 32),
	}
	for path in UiArt.ALL_TEXTURES:
		var tex: Texture2D = UiArt.tex(path)
		var want: Vector2i = expected[path]
		_check(tex != null and tex.get_width() == want.x and tex.get_height() == want.y,
			"%s loads at %dx%d" % [path.get_file(), want.x, want.y])
	var styled := fp.get_theme_stylebox("normal")
	_check(styled is StyleBoxTexture and (styled as StyleBoxTexture).texture != null,
		"Main Menu buttons use the pixel-art 9-slice button frame")

	_clear_storage()
	print("RESULT: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

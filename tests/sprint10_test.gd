extends SceneTree
## Sprint 10 (Jobs 68, 64, 51, 50) automated test suite:
##   - Job 68: Training menu & TrainingMinigameOverlay viewport safety (1280x720 & 1566x720),
##             zero LudusScreen resize, always-reachable Cancel/Back (>= 96px), clean finish & cancel.
##   - Job 64: Zero duplicated gear repair/upgrade controls in Quarters; all 5 slots + repair/upgrade in Armoury.
##   - Job 51: Slave Cella home hub, Free Gladiator housing (bunk/insula/domus) + Ludus commute,
##             Lanista 5-facility compound strip, English & Latin nameplates, legacy save compatibility.
##   - Job 50: 45-amphitheatre interactive Roman Empire map, AD 80 active filtering, region filters,
##             and 1-tap Inspect Venue jump to Atlas.

const LT = preload("res://scripts/ludus_training.gd")
const EmpireMapScript = preload("res://scripts/empire_map_view.gd")

var _main: Node2D
var _passes := 0
var _failures := 0


func _initialize() -> void:
	CareerState.summons_test_default = 0  # Regression suite: random summons are tested in sprint11_polish_test.
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _check(ok: bool, msg: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + msg)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int) -> void:
	for _i in frames:
		await process_frame


func _collect_buttons(node: Node, out: Array[Button]) -> void:
	if node is Button:
		out.append(node as Button)
	for child in node.get_children():
		_collect_buttons(child, out)


func _run() -> void:
	await _wait(3)
	var menu = _main.menu
	var ludus: LudusScreen = menu.get_ludus_screen()

	# =========================================================================
	# 1. JOB 68 — Training Menu Resize & Soft-Lock Regression (1280x720 & 1566x720)
	# =========================================================================
	var c68 := CareerState.new()
	c68.start_role(CareerState.Role.FREE_GLADIATOR, Fighter.GladiatorClass.MURMILLO, 1001)
	c68.owned_by_real_ludus = true
	c68.ludus_tier = 2
	_main.career = c68
	menu.show_ludus(c68)
	await _wait(2)

	for vp_sz in [Vector2(1280, 720), Vector2(1566, 720)]:
		root.size = Vector2i(int(vp_sz.x), int(vp_sz.y))
		ludus.size = vp_sz
		await _wait(2)
		var vp_rect := Rect2(Vector2.ZERO, vp_sz)

		ludus.open_hub_panel("training")
		await _wait(2)
		var min_sz := ludus.get_combined_minimum_size()
		_check(min_sz.x <= vp_sz.x and min_sz.y <= vp_sz.y,
			"Job 68 (%dx%d): opening training panel never grows LudusScreen min size past viewport (%s)" % [int(vp_sz.x), int(vp_sz.y), str(min_sz)])
		var close_btn: Button = ludus.get_hub_panel_close_button()
		var close_r := close_btn.get_global_rect()
		_check(close_btn.is_visible_in_tree() and vp_rect.encloses(close_r),
			"Job 68 (%dx%d): Back to Scene button stays strictly inside viewport (%s)" % [int(vp_sz.x), int(vp_sz.y), str(close_r)])

		var overlay: TrainingMinigameOverlay = ludus.get_minigame_overlay() as TrainingMinigameOverlay
		for did in ["palus", "conditioning", "sparring"]:
			overlay.start_drill(did, 777)
			await _wait(2)
			var min_drill := ludus.get_combined_minimum_size()
			var cbtn: Button = overlay.get_cancel_button()
			var cr := cbtn.get_global_rect()
			var card_r := overlay.get_card().get_global_rect()
			_check(min_drill.x <= vp_sz.x and min_drill.y <= vp_sz.y,
				"Job 68 (%dx%d %s): drill overlay never resizes LudusScreen past viewport (%s)" % [int(vp_sz.x), int(vp_sz.y), did, str(min_drill)])
			_check(cbtn.is_visible_in_tree() and cr.size.x >= 96.0 and cr.size.y >= 96.0 and vp_rect.encloses(cr),
				"Job 68 (%dx%d %s): Cancel/Back button is >= 96x96 and strictly inside viewport (%s)" % [int(vp_sz.x), int(vp_sz.y), did, str(cr)])
			_check(vp_rect.encloses(card_r),
				"Job 68 (%dx%d %s): overlay card stays strictly inside viewport (%s)" % [int(vp_sz.x), int(vp_sz.y), did, str(card_r)])
			cbtn.pressed.emit()
			await _wait(1)
			_check(not overlay.is_drill_active() and not overlay.visible,
				"Job 68 (%dx%d %s): cancelling drill hides overlay and returns control cleanly" % [int(vp_sz.x), int(vp_sz.y), did])

		# Complete a full 5-round Palus drill and confirm clean close + career update
		var hrs_before := c68.quarter_hours_left
		overlay.start_drill("palus", 888)
		await _wait(1)
		for _r in TrainingMinigameOverlay.TOTAL_ROUNDS:
			overlay.get_action_button().button_down.emit()
			await _wait(1)
		_check(not overlay.is_drill_active() and not overlay.visible,
			"Job 68 (%dx%d): completing 5-round Palus drill closes overlay cleanly" % [int(vp_sz.x), int(vp_sz.y)])
		_check(c68.quarter_hours_left < hrs_before,
			"Job 68 (%dx%d): completed drill deducts workout hours (%d -> %d)" % [int(vp_sz.x), int(vp_sz.y), hrs_before, c68.quarter_hours_left])
		ludus.close_hub_panel()
		await _wait(1)

	# Restore standard 1280x720 viewport
	root.size = Vector2i(1280, 720)
	ludus.size = Vector2(1280, 720)
	await _wait(2)

	# =========================================================================
	# 2. JOB 64 — Zero Overlap Between Quarters & Equipment Hub (Armoury)
	# =========================================================================
	var cella_sec: Control = ludus.get_cella_section()
	var gear_view: Control = ludus.get_gear_view()
	var cella_btns: Array[Button] = []
	_collect_buttons(cella_sec, cella_btns)
	var dup_gear_in_cella := false
	for b in cella_btns:
		var t := b.text.to_lower()
		if t.contains("repair gear") or t.contains("upgrade gear"):
			dup_gear_in_cella = true
	_check(not dup_gear_in_cella, "Job 64: zero duplicated Repair/Upgrade Gear buttons inside Gladiator Quarters")
	var rep_btn: Button = ludus._action_buttons.get("repair")
	var upg_btn: Button = ludus._action_buttons.get("upgrade")
	_check(rep_btn != null and upg_btn != null and not cella_sec.is_ancestor_of(rep_btn) and not cella_sec.is_ancestor_of(upg_btn),
		"Job 64: repair & upgrade buttons are NOT descendants of Quarters")
	_check(gear_view != null and gear_view.is_ancestor_of(rep_btn) and gear_view.is_ancestor_of(upg_btn),
		"Job 64: repair & upgrade buttons live exclusively inside Equipment Hub / Armoury")
	_check(ludus._gear_slot_buttons.size() == GearItems.SLOTS.size() and GearItems.SLOTS.size() == 5,
		"Job 64: all 5 gear slots live in Equipment Hub / Armoury")

	# =========================================================================
	# 3. JOB 51 — Per-Role Home Hubs & Free Gladiator Housing
	# =========================================================================
	# 3a. Slave Cella Home Hub
	var sl := CareerState.new()
	sl.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.THRAEX, 1002)
	_main.career = sl
	menu.show_ludus(sl)
	await _wait(2)
	_check(sl.slave_cell_status_label(false).contains("Locked Stone Cell"),
		"Job 51: Tiro Slave starts in a Locked Stone Cell (%s)" % sl.slave_cell_status_label(false))
	sl.wins = 3
	sl.strength_bonus = 0.15
	sl.skill_bonus = 0.15
	_check(sl.slave_cell_status_label(false).contains("Courtyard Cell"),
		"Job 51: Veteranus Slave earns freer Courtyard Cell (%s)" % sl.slave_cell_status_label(false))
	var sl_vis: Dictionary = ludus.get_hub_scene().get_visible_hotspot_rects()
	_check(sl_vis.size() == 4 and sl_vis.has("slave_cella/cella_rest") and sl_vis.has("slave_cella/palus_training") and sl_vis.has("slave_cella/edictum_bout") and sl_vis.has("slave_cella/career_info")
			and not sl_vis.has("ludus_courtyard/valetudinarium_door") and not sl_vis.has("ludus_courtyard/armoury_door"),
		"Job 51/77: Slave Cella hub exposes Cella, Training, Edictum & Career only (got %d: %s)" % [sl_vis.size(), str(sl_vis.keys())])

	# Check English & Latin readable nameplates on Slave hub
	Terminology.set_use_latin(false)
	ludus.refresh(sl)
	await _wait(1)
	var sl_en_ok := true
	for id in sl_vis.keys():
		if ludus.get_hub_hotspot(id).text.strip_edges().is_empty() or ludus.get_hub_scene().get_hotspot_subtitle(id).strip_edges().is_empty():
			sl_en_ok = false
	_check(sl_en_ok, "Job 51: every Slave hub hotspot has readable English nameplate & caption")
	Terminology.set_use_latin(true)
	ludus.refresh(sl)
	await _wait(1)
	var sl_la_ok := true
	for id in sl_vis.keys():
		if ludus.get_hub_hotspot(id).text.strip_edges().is_empty() or ludus.get_hub_scene().get_hotspot_subtitle(id).strip_edges().is_empty():
			sl_la_ok = false
	_check(sl_la_ok, "Job 51: every Slave hub hotspot has readable Latin nameplate & caption")
	Terminology.set_use_latin(false)

	# 3b. Free Gladiator Housing (bunk -> insula -> quarterly rent -> broke fallback -> buy domus)
	var fg := CareerState.new()
	fg.start_role(CareerState.Role.FREE_GLADIATOR, Fighter.GladiatorClass.MURMILLO, 1003)
	_check(fg.free_housing == "bunk", "Job 51: Free Gladiator starts in ludus barracks bunk fallback")
	fg.denarii = 40
	var r_ins := fg.rent_insula()
	_check(bool(r_ins["ok"]) and fg.free_housing == "insula" and fg.denarii == 40 - LT.INSULA_RENT_QUARTERLY,
		"Job 51: Free Gladiator can rent an insula room (-%dd)" % LT.INSULA_RENT_QUARTERLY)
	var d_before_q := fg.denarii
	fg.fatigue = 40.0
	fg.advance_quarter()
	var rent_ok := fg.denarii == d_before_q - LT.INSULA_RENT_QUARTERLY and fg.fatigue == 40.0
	fg.recover_in_ludus()
	_check(rent_ok and fg.fatigue < 40.0,
		"Job 51/82: insula deducts quarterly rent and home fatigue recovery happens in bed")
	# Broke fallback to bunk
	fg.denarii = 2
	fg.advance_quarter()
	_check(fg.free_housing == "bunk", "Job 51: unable to pay insula rent falls back cleanly to barracks bunk")
	# Buy Domus
	fg.denarii = 150
	var r_dom := fg.buy_domus()
	_check(bool(r_dom["ok"]) and fg.free_housing == "domus" and fg.denarii == 150 - LT.DOMUS_BUY_COST,
		"Job 51: Free Gladiator can buy a private domus house (-%dd)" % LT.DOMUS_BUY_COST)
	var d_dom_before := fg.denarii
	fg.advance_quarter()
	_check(fg.denarii == d_dom_before, "Job 51: owned domus has 0 quarterly rent")

	# Legacy save compatibility (missing free_housing key defaults cleanly to "bunk")
	var legacy_path := "user://sprint10_legacy_test.cfg"
	fg.save_to_disk(legacy_path)
	var cfg := ConfigFile.new()
	cfg.load(legacy_path)
	cfg.erase_section_key("career", "free_housing")
	cfg.save(legacy_path)
	var loaded := CareerState.new()
	_check(loaded.load_from_disk(legacy_path) and loaded.free_housing == "bunk",
		"Job 51: legacy save without free_housing loads cleanly defaulting to 'bunk'")
	if FileAccess.file_exists(legacy_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_path))

	# Free Gladiator hub shows Contracted Ludus commute subtitles
	_main.career = fg
	menu.show_ludus(fg)
	await _wait(2)
	_check(ludus.get_hub_scene().get_hotspot_subtitle("free_house/ludus_commute").contains("Contracted"),
		"Job 51: Free Gladiator hub frames Palus as commuting to Contracted Ludus")
	ludus.navigate_hub(true)
	_check(ludus.get_hub_scene().get_hotspot_subtitle("ludus_courtyard/valetudinarium_door").contains("Contracted"),
		"Job 51: Free Gladiator hub frames Infirmary as commuting to Contracted Ludus")
	ludus.navigate_hub(false)

	# 3c. Lanista Compound 5-Facility Live Strip
	var lan := CareerState.new()
	lan.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 1004)
	_main.career = lan
	menu.show_ludus(lan)
	await _wait(2)
	var strip: HBoxContainer = ludus.get_lanista_facility_strip()
	_check(strip != null and strip.visible and strip.get_child_count() == 5,
		"Job 51: Lanista compound hub displays all 5 live facility hotspots (count=%d)" % (strip.get_child_count() if strip else 0))

	# =========================================================================
	# 4. JOB 50 — Interactive 45-Amphitheatre Roman Empire Map
	# =========================================================================
	menu.show_amphitheatres(null)
	await _wait(2)
	var amph_scr: AmphitheatresScreen = menu.get_amphitheatres_screen()
	amph_scr.show_tab(AmphitheatresScreen.Tab.MAP)
	await _wait(2)
	var map_view = amph_scr.get_map_view()
	_check(map_view != null and map_view.visible, "Job 50: Empire Map tab opens cleanly")
	var pins: Dictionary = map_view.get_pin_buttons()
	_check(pins.size() == 45, "Job 50: all 45 historical amphitheatres plotted as clickable pins (got %d)" % pins.size())

	var canvas_rect := Rect2(Vector2.ZERO, map_view.get_map_canvas().size)
	var all_pins_inside := true
	for id in HistoricalData.AMPHITHEATRE_ORDER:
		var pb: Button = pins[id]
		if not canvas_rect.encloses(Rect2(pb.position, pb.size)):
			all_pins_inside = false
	_check(all_pins_inside, "Job 50: all 45 venue pins lie strictly inside map canvas bounds")

	# AD 80 active filtering
	_check(EmpireMapScript.is_venue_active_in_year("colosseum", 80), "Job 50: Colosseum is active in AD 80")
	_check(not EmpireMapScript.is_venue_active_in_year("pompeii", 80), "Job 50: Pompeii is inactive in AD 80 (buried AD 79)")
	_check(not EmpireMapScript.is_venue_active_in_year("el_djem", 80), "Job 50: El Djem is not yet built in AD 80")

	# Region filtering
	for reg in ["Italy", "Gaul", "North Africa"]:
		map_view.set_region_filter(reg)
		await _wait(1)
		var expected := HistoricalData.amphitheatre_ids_in_region(reg).size()
		var got: int = map_view.get_visible_pin_ids().size()
		_check(got == expected, "Job 50: region filter '%s' shows exact %d venues (got %d)" % [reg, expected, got])
	map_view.set_region_filter("All")
	await _wait(1)
	_check(map_view.get_visible_pin_ids().size() == 45, "Job 50: 'All' filter restores all 45 venues")

	# Tap a pin & 1-tap Inspect Venue jump to Atlas
	pins["verona"].pressed.emit()
	await _wait(1)
	_check(map_view.get_selected_venue_id() == "verona", "Job 50: tapping Verona pin selects Verona")
	var insp_btn: Button = map_view.get_inspect_button()
	_check(insp_btn.get_global_rect().size.y >= 96.0, "Job 50: Inspect Venue button is >= 96px tall for touch")
	insp_btn.pressed.emit()
	await _wait(1)
	_check(amph_scr.get_active_tab() == AmphitheatresScreen.Tab.ATLAS and amph_scr.get_selected_amphitheatre_id() == "verona",
		"Job 50: 1-tap Inspect Venue jumps straight to Verona in Atlas")

	# =========================================================================
	# JOB 63 — Approved Armoury v3 art and fitted hotspots
	# =========================================================================
	var armoury_path := "res://assets/art/scenes/armoury_room.png"
	var armoury_exists := ResourceLoader.exists(armoury_path)
	_check(armoury_exists, "Job 63: approved Armoury v3 artwork exists")
	var armoury_texture: Texture2D = load(armoury_path) as Texture2D if armoury_exists else null
	_check(armoury_texture != null and armoury_texture.get_width() == 480 and armoury_texture.get_height() == 270,
		"Job 63: Armoury artwork loads at native 480x270")

	var ca := CareerState.new()
	ca.start_role(CareerState.Role.FREE_GLADIATOR, Fighter.GladiatorClass.MURMILLO, 1063)
	ca.denarii = 300
	ca.gear_condition = 60.0
	_main.career = ca
	menu.show_ludus(ca)
	await _wait(2)

	var expected_hotspots := {
	"helmets": [Rect2(239, 48, 90, 103), Rect2(0, 33, 76, 95), Rect2(381, 25, 99, 51)],
	"armour": [Rect2(371, 82, 109, 29), Rect2(371, 111, 59, 34), Rect2(365, 159, 68, 39), Rect2(338, 198, 95, 59), Rect2(4, 184, 80, 65), Rect2(84, 212, 7, 37)],
	"shields": [Rect2(3, 132, 81, 52), Rect2(84, 145, 33, 67), Rect2(433, 164, 47, 96)],
	"weapons": [Rect2(329, 25, 52, 57), Rect2(329, 82, 42, 77), Rect2(77, 39, 18, 93), Rect2(204, 80, 35, 68), Rect2(430, 111, 50, 48)],
	"maintenance_bench": [Rect2(209, 151, 120, 87), Rect2(329, 169, 36, 29), Rect2(329, 198, 9, 28)],
	"exit": [Rect2(117, 68, 68, 125), Rect2(99, 68, 18, 77)],
	}
	var expected_slots := {"helmets": "helmet", "armour": "armour", "shields": "shield", "weapons": "weapon"}
	var av: Control = ludus.get_gear_view()
	var abg: TextureRect = ludus.get_armoury_background()
	_check(abg != null and abg.texture != null and abg.texture.resource_path == armoury_path,
		"Job 63: Armoury backdrop uses the approved artwork")
	_check(abg != null and abg.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,
		"Job 63: Armoury backdrop uses nearest-neighbor filtering")

	var previous_aspect := root.content_scale_aspect
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	for asz in [Vector2(1280, 720), Vector2(1566, 720), Vector2(1024, 768)]:
		root.size = Vector2i(int(asz.x), int(asz.y))
		ludus.size = asz
		ludus.open_gear(ca)
		await _wait(3)
		var tag := "%dx%d" % [int(asz.x), int(asz.y)]
		var bounds := Rect2(Vector2.ZERO, asz).grow(0.5)
		_check(ludus.is_gear_visible() and not ludus.is_armoury_panel_visible() and av.clip_contents,
			"Job 63 (%s): Armoury opens on the clipped artwork scene" % tag)

		var img: Rect2 = ludus.get_armoury_image_rect()
		var fit := minf(av.size.x / 480.0, av.size.y / 270.0)
		var expected_img := Rect2((av.size - Vector2(480, 270) * fit) * 0.5, Vector2(480, 270) * fit)
		_check(img.position.distance_to(expected_img.position) < 0.5 and img.size.distance_to(expected_img.size) < 0.5,
			"Job 63 (%s): displayed backdrop preserves the full 16:9 image (%s)" % [tag, str(img)])

		for hid in expected_hotspots.keys():
			var buttons: Array = ludus.get_armoury_hotspots(str(hid))
			var rects: Array = expected_hotspots[hid]
			var valid := buttons.size() == rects.size()
			if valid:
				for i in range(rects.size()):
					var hb := buttons[i] as Button
					var nr: Rect2 = rects[i]
					var want := Rect2(img.position + nr.position * fit, nr.size * fit)
					if hb == null or not hb.is_visible_in_tree() or hb.pressed.get_connections().is_empty():
						valid = false
						break
					if hb.position.distance_to(want.position) > 0.6 or hb.size.distance_to(want.size) > 0.6:
						valid = false
						print("  mismatch ", hid, " ", i, " got ", Rect2(hb.position, hb.size), " want ", want)
					if not Rect2(Vector2.ZERO, Vector2(480, 270)).encloses(nr):
						valid = false
			_check(valid, "Job 63 (%s): %s hotspot regions match the artwork and are wired" % [tag, str(hid)])

		var scene_close := ludus.get_gear_close_button()
		_check(scene_close.is_visible_in_tree() and scene_close.size.x >= 96 and scene_close.size.y >= 96
			and bounds.encloses(Rect2(scene_close.global_position - ludus.global_position, scene_close.size)),
			"Job 63 (%s): scene Back button is a reachable 96px touch target" % tag)

		var money_before := ca.denarii
		var condition_before := ca.gear_condition
		for hid in expected_hotspots.keys():
			var buttons: Array = ludus.get_armoury_hotspots(str(hid))
			var action_ok := not buttons.is_empty()
			for i in range(buttons.size()):
				if not ludus.is_gear_visible():
					ludus.open_gear(ca)
				ludus.show_armoury_scene()
				await _wait(1)
				var hb := buttons[i] as Button
				# Use real pointer events to ensure no overlay blocks the hotspot.
				await _click_at(hb.get_global_transform_with_canvas() * (hb.size * 0.5))
				if hid == "exit":
					if ludus.is_gear_visible():
						action_ok = false
				else:
					if not ludus.is_gear_visible() or not ludus.is_armoury_panel_visible():
						action_ok = false
					if expected_slots.has(hid):
						var slot := str(expected_slots[hid])
						if ludus.current_gear_slot() != slot:
							action_ok = false
						for row in ludus.gear_rows():
							if not row.is_queued_for_deletion() and str(GearItems.parse_id(str(row.get_meta("item_id")))["slot"]) != slot:
								action_ok = false
					elif hid == "maintenance_bench":
						var repair: Button = ludus._action_buttons["repair"]
						var upgrade: Button = ludus._action_buttons["upgrade"]
						if not repair.is_visible_in_tree() or not upgrade.is_visible_in_tree():
							action_ok = false
						if ludus._armoury_focus != "maintenance_bench":
							action_ok = false
				if not action_ok:
					print("  hotspot action failed: ", hid, " region ", i)
					break
			_check(action_ok, "Job 63 (%s): clicking every %s region triggers its Armoury action" % [tag, str(hid)])
		_check(ca.denarii == money_before and is_equal_approx(ca.gear_condition, condition_before),
			"Job 63 (%s): opening maintenance does not spend money or repair automatically" % tag)

		ludus.open_gear(ca)
		ludus.activate_armoury_hotspot("weapons")
		await _wait(3)
		var controls: Array[Button] = [ludus.get_gear_close_button(), ludus._armoury_back_scene,
			ludus._action_buttons["repair"], ludus._action_buttons["upgrade"]]
		for slot in GearItems.SLOTS:
			controls.append(ludus.get_gear_slot_button(slot))
		var panel_ok := true
		for b in controls:
			var br := Rect2(b.global_position - ludus.global_position, b.size)
			if not b.is_visible_in_tree() or b.size.x < 96 or b.size.y < 96 or not bounds.encloses(br):
				panel_ok = false
				print("  bad panel control: ", b.text, " ", br, " visible=", b.is_visible_in_tree())
		for row in ludus.gear_rows():
			if row.is_queued_for_deletion():
				continue
			var rb: Button = row.get_meta("action_button")
			if rb.size.x < 96 or rb.size.y < 96:
				panel_ok = false
				print("  bad row control: ", rb.text, " ", rb.size)
		_check(panel_ok, "Job 64 (%s): Armoury panel controls are >= 96px and stay inside the viewport" % tag)
		var amin := ludus.get_combined_minimum_size()
		_check(amin.x <= asz.x and amin.y <= asz.y and av.size.distance_to(asz) < 1.0
			and ludus.get_gear_scroll().size.y >= 96.0 and ludus.get_gear_touch_scroll() != null,
			"Job 68 (%s): Armoury panel does not resize the screen and keeps a usable scroll list (view %s, list %s)" % [
				tag, str(av.size), str(ludus.get_gear_scroll().size)])
		ludus._armoury_back_scene.pressed.emit()
		await _wait(1)
		_check(ludus.is_gear_visible() and not ludus.is_armoury_panel_visible(),
			"Job 63 (%s): Back to Armoury returns to the scene" % tag)
		ludus.close_gear()

	# Retiarius remains bare-headed; language toggle updates scene captions.
	root.content_scale_aspect = previous_aspect
	root.size = Vector2i(1280, 720)
	ludus.size = Vector2(1280, 720)
	await _wait(2)
	var cr := CareerState.new()
	cr.start_role(CareerState.Role.FREE_GLADIATOR, Fighter.GladiatorClass.RETIARIUS, 1064)
	_main.career = cr
	menu.show_ludus(cr)
	ludus.open_gear(cr)
	ludus.activate_armoury_hotspot("helmets")
	_check(ludus.current_gear_slot() != "helmet" and ludus.get_gear_slot_button("helmet").disabled,
		"Job 63: helmet hotspot respects the bare-headed Retiarius rule")
	ludus.show_armoury_scene()
	var was_latin := Terminology.use_latin()
	Terminology.set_use_latin(true)
	ludus._on_terms_changed(true)
	var latin_ok: bool = (ludus._armoury_labels["helmets"] as Label).text.begins_with("Galeae")
	Terminology.set_use_latin(false)
	ludus._on_terms_changed(false)
	var english_ok: bool = (ludus._armoury_labels["helmets"] as Label).text.begins_with("Helmets")
	Terminology.set_use_latin(was_latin)
	ludus._on_terms_changed(was_latin)
	_check(latin_ok and english_ok, "Job 63: Armoury captions support English and Latin")
	ludus.close_gear()

	# =========================================================================
	# JOB 77 — Slave Hub Menu Leak (Infirmary / Armoury / Ledger stay lanista-controlled)
	# =========================================================================
	var s77 := CareerState.new()
	s77.start_role(CareerState.Role.SLAVE, Fighter.GladiatorClass.THRAEX, 1077)
	_main.career = s77
	menu.show_ludus(s77)
	await _wait(2)
	var s77_vis: Dictionary = ludus.get_hub_scene().get_visible_hotspot_rects()
	_check(not s77_vis.has("hospital") and not s77_vis.has("armoury") and not s77_vis.has("milestone") and not s77_vis.has("recruiting"),
		"Job 77: Slave hub has no Infirmary, Armoury, World or Market hotspot (%s)" % str(s77_vis.keys()))
	ludus.navigate_hub(true)
	var s77_court: Dictionary = ludus.get_hub_scene().get_visible_hotspot_rects()
	_check(s77_vis.has("slave_cella/cella_rest") and s77_vis.has("slave_cella/palus_training") and s77_vis.has("slave_cella/edictum_bout")
			and not s77_court.has("ludus_courtyard/arena_gate") and s77_court.has("ludus_courtyard/palus_training")
			and not s77_court.has("ludus_courtyard/valetudinarium_door") and not s77_court.has("ludus_courtyard/armoury_door"),
		"Job 77/81: Slave keeps Cella, Palus and Edictum, with no arena gate")
	ludus.navigate_hub(false)
	var s77_sub := ludus.get_hub_scene().get_scene_subtitle()
	_check(not s77_sub.contains("Valetudinarium") and not s77_sub.contains("Armamentarium"),
		"Job 77: Slave hub caption does not advertise Infirmary or Armoury (%s)" % s77_sub)

	ludus.get_hub_hotspot("hospital").pressed.emit()
	await _wait(1)
	_check(not ludus.is_hub_panel_visible("hospital") and not ludus.is_hub_panel_visible(),
		"Job 77: pressing the hidden Infirmary hotspot as a Slave does not open the Infirmary")
	ludus.open_hub_panel("hospital")
	await _wait(1)
	_check(not ludus.is_hub_panel_visible("hospital"),
		"Job 77: open_hub_panel('hospital') is blocked for a Slave")
	var _n77 := ludus.get_hub_scene().get_scene_subtitle().to_lower()
	_check(_n77.contains("lanista") or _n77.contains("trainer"),
		"Job 77: blocked Infirmary shows the lanista-controlled note")

	ludus.get_hub_hotspot("armoury").pressed.emit()
	await _wait(1)
	_check(not ludus.is_gear_visible(), "Job 77: pressing the hidden Armoury hotspot as a Slave does not open Equipment")
	ludus.open_gear(s77)
	await _wait(1)
	_check(not ludus.is_gear_visible(), "Job 77: open_gear() is blocked for a Slave")

	ludus.open_hub_panel("cella")
	await _wait(2)
	_check(ludus.is_hub_panel_visible("cella"), "Job 77: Slave can still open Cella status")
	var s77_cella_btns: Array[Button] = []
	_collect_buttons(ludus.get_cella_section(), s77_cella_btns)
	var leak := false
	for b in s77_cella_btns:
		var bt := b.text.to_lower()
		if b.is_visible_in_tree() and (bt.contains("armamentarium") or bt.contains("infirmary") or bt.contains("equipment") or bt.contains("repair") or bt.contains("upgrade gear")):
			leak = true
	_check(not leak, "Job 77: Slave Cella shows no Armamentarium / Infirmary / equipment buttons")
	ludus._cella_gear_btn.pressed.emit()
	await _wait(1)
	_check(not ludus.is_gear_visible(), "Job 77: Cella Armamentarium shortcut cannot open Equipment for a Slave")
	ludus.close_hub_panel()
	ludus.open_hub_panel("cella")
	ludus._cella_rest_btn.pressed.emit()
	await _wait(1)
	_check(not ludus.is_hub_panel_visible("hospital"), "Job 77: Cella Infirmary shortcut cannot open the Infirmary for a Slave")
	ludus.close_hub_panel()

	ludus.open_hub_panel("edictum")
	await _wait(1)
	_check(ludus.is_hub_panel_visible("edictum"), "Job 77: Slave can still read the Wall Edictum")
	_check(ludus._edict_ledger_btn != null and not ludus._edict_ledger_btn.visible,
		"Job 77: Slave Edictum hides Ledger & Sponsio bets")
	ludus.open_ledger(s77)
	await _wait(1)
	_check(not ludus.is_ledger_visible(), "Job 77: open_ledger() is blocked for a Slave")
	ludus.close_hub_panel()

	ludus.open_world(s77)
	await _wait(1)
	_check(ludus.is_hub_panel_visible("slave_career") and not ludus.is_world_visible(),
		"Job 77/80: Slave Career access is limited to the past-fights log")
	ludus.set_world_chronicle_tab(false)
	await _wait(1)
	_check(ludus.is_hub_panel_visible("slave_career") and not ludus.is_world_visible(),
		"Job 77/80: Slave cannot switch the Career log to the World directory / market")
	ludus.close_hub_panel()
	ludus.close_world()

	# Free Gladiator keeps Infirmary, Armoury and housing.
	var f77 := CareerState.new()
	f77.start_role(CareerState.Role.FREE_GLADIATOR, Fighter.GladiatorClass.MURMILLO, 1078)
	_main.career = f77
	menu.show_ludus(f77)
	await _wait(2)
	var f77_vis: Dictionary = ludus.get_hub_scene().get_visible_hotspot_rects()
	ludus.navigate_hub(true)
	var f77_court: Dictionary = ludus.get_hub_scene().get_visible_hotspot_rects()
	_check(f77_court.has("ludus_courtyard/valetudinarium_door") and f77_vis.has("free_house/armoury_gear") and f77_vis.has("free_house/housing_desk"),
		"Job 77: Free Gladiator still sees Infirmary, Armoury and housing (%s)" % str(f77_vis.keys()))
	ludus.navigate_hub(false)
	ludus.open_hub_panel("hospital")
	await _wait(1)
	_check(ludus.is_hub_panel_visible("hospital"), "Job 77: Free Gladiator can still open the Infirmary")
	ludus.close_hub_panel()
	ludus.open_gear(f77)
	await _wait(1)
	_check(ludus.is_gear_visible(), "Job 77: Free Gladiator can still open the Armoury")
	ludus.close_gear()
	ludus.open_hub_panel("cella")
	await _wait(1)
	_check(ludus._cella_gear_btn.visible and ludus._cella_rest_btn.visible and ludus._free_housing_row.visible,
		"Job 77: Free Gladiator Cella keeps Armamentarium, Infirmary and housing controls")
	ludus.close_hub_panel()
	ludus.open_ledger(f77)
	await _wait(1)
	_check(ludus.is_ledger_visible() and ludus._edict_ledger_btn.visible, "Job 77: Free Gladiator can still open the Ledger")
	ludus.close_ledger()

	var l77 := CareerState.new()
	l77.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 1079)
	_main.career = l77
	menu.show_ludus(l77)
	await _wait(2)
	ludus.open_gear(l77)
	await _wait(1)
	_check(ludus.is_gear_visible(), "Job 77: Lanista can still open the Armoury")
	ludus.close_gear()
	ludus.open_hub_panel("hospital")
	await _wait(1)
	_check(ludus.is_hub_panel_visible("hospital"), "Job 77: Lanista can still open the Infirmary")
	ludus.close_hub_panel()

	await _test_job78_training_input(ludus)

	print("SPRINT10_RESULT passes=%d failures=%d" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

func _click_at(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.position = pos
	down.global_position = pos
	down.pressed = true
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(down, true)
	await process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = pos
	up.global_position = pos
	up.pressed = false
	root.push_input(up, true)
	await process_frame

# ===========================================================================
# JOB 78 — Real layout and pointer input for Training and its mini-games
# ===========================================================================
func _j78_center(c: Control) -> Vector2:
	return c.get_global_transform_with_canvas() * (c.size * 0.5)


func _j78_hover(c: Control) -> bool:
	var motion := InputEventMouseMotion.new()
	motion.position = _j78_center(c)
	motion.global_position = motion.position
	root.push_input(motion, true)
	await process_frame
	var h := root.gui_get_hovered_control()
	return h != null and (h == c or c.is_ancestor_of(h))


func _j78_pointer(c: Control, down: bool, mode: String) -> void:
	var pos := _j78_center(c)
	if mode != "mouse":
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = pos
		t.pressed = down
		root.push_input(t, true)
	if mode != "touch":
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.position = pos
		m.global_position = pos
		m.pressed = down
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		if mode == "touch_emulated":
			m.device = InputEvent.DEVICE_ID_EMULATION
		root.push_input(m, true)


func _j78_press(c: Control, mode: String = "touch_emulated") -> void:
	if mode == "mouse":
		await _j78_hover(c)
	_j78_pointer(c, true, mode)
	await _wait(2)
	_j78_pointer(c, false, mode)
	await _wait(2)


func _j78_on_screen(c: Control, bounds: Rect2) -> bool:
	if c == null or not c.is_visible_in_tree():
		return false
	var r := c.get_global_rect()
	return r.size.x > 1.0 and r.size.y > 1.0 and bounds.grow(1.0).encloses(r)


func _j78_open(ludus: LudusScreen, role: int, mode: String, tag: String) -> void:
	if role == CareerState.Role.LANISTA:
		ludus.navigate_hub(false)
		await _wait(2)
		await _j78_press(ludus.get_hub_hotspot("private_quarters"), mode)
		_check(ludus.is_hub_panel_visible("cella"), tag + ": Lanista opens Yard Roster")
		var train_btn := ludus._cella_gear_btn.get_parent().get_child(1) as Button
		ludus._hub_panel_scroll.ensure_control_visible(train_btn)
		await _wait(2)
		await _j78_press(train_btn, mode)
	else:
		if ludus.get_active_hub_scene_name() != "ludus_courtyard":
			var door := "palus_training" if role == CareerState.Role.SLAVE else "ludus_commute"
			await _j78_press(ludus.get_hub_hotspot(door), mode)
			_check(ludus.get_active_hub_scene_name() == "ludus_courtyard", tag + ": pointer walks from home to Ludus Courtyard")
		var parts := ludus.get_hub_scene().get_fitted_hotspot_buttons("ludus_courtyard/palus_training")
		await _j78_press(parts[parts.size() - 1] as Button, mode)
	await _wait(2)
	_check(ludus.is_hub_panel_visible("training"), tag + ": pointer opens Training (" + mode + ")")


func _j78_career(role: int, unlocked: bool) -> CareerState:
	var c := CareerState.new()
	c.start_role(role, Fighter.GladiatorClass.MURMILLO, 1078)
	c.sacramentum_taken = true
	if role == CareerState.Role.LANISTA:
		c.roster.append(c._make_roster_fighter("Marcus Testus", Fighter.GladiatorClass.MURMILLO, 1, 0.0, 0.0, 0.0))
		c.selected_fighter_index = 0
		c._sync_from_selected_fighter()
	if unlocked:
		c.owned_by_real_ludus = true
		c.ludus_tier = 2
		c.training_tools_tier = 1
	return c


func _j78_layout(ludus: LudusScreen, c: CareerState, vp: Vector2, tag: String) -> void:
	var bounds := Rect2(Vector2.ZERO, vp)
	var overlay := ludus._hub_panel_overlay
	var card := ludus._hub_panel_card
	var scroll := ludus._hub_panel_scroll
	var body := scroll.get_child(0) as Control
	var sec := ludus._hub_panel_sections["training"] as Control
	var margin := card.get_parent() as Control
	var parts := {"overlay": overlay, "margin": margin, "card": card, "scroll": scroll, "body": body, "training": sec}
	for key in parts.keys():
		var part := parts[key] as Control
		_check(_j78_on_screen(part, bounds), "%s: %s has non-zero on-screen layout %s" % [tag, key, str(part.get_global_rect())])
	_check(overlay.get_global_rect().size.is_equal_approx(vp), tag + ": training overlay fills the screen")
	_check(ludus.size.is_equal_approx(vp), tag + ": LudusScreen keeps its size " + str(ludus.size))

	var scrolls := 0
	var n: Node = sec
	while n != null and n != overlay:
		if n is ScrollContainer:
			scrolls += 1
		n = n.get_parent()
	_check(scrolls == 1 and sec.find_children("*", "ScrollContainer", true, false).is_empty(),
		tag + ": training uses a single, non-nested ScrollContainer")
	_check(scroll.get_node_or_null("TouchScroll") == ludus._hub_panel_touch, tag + ": TouchScroll is attached to training scroll")

	_check(ludus._train_grid.visible, tag + ": single-stat training grid is shown for every role")
	var expected: Array[Button] = []
	for did in ["palus", "conditioning", "sparring"]:
		var b := ludus._drill_buttons[did] as Button
		if c.training_available_at_ludus(did):
			expected.append(b)
		else:
			_check(not b.is_visible_in_tree(), tag + ": unavailable " + did + " is hidden")
		_check(b.disabled == not bool(c.can_run_drill(did)["ok"]), tag + ": " + did + " enabled state matches drill rules")
	for id in ["palus_train", "train_strength", "train_speed", "train_endurance", "train_toughness", "train_skill"]:
		var sb := ludus._action_buttons[id] as Button
		if c.training_available_at_ludus(id):
			expected.append(sb)
		else:
			_check(not sb.is_visible_in_tree(), tag + ": unavailable " + id + " is hidden")
	var visible_buttons: Array[Button] = []
	_collect_buttons(sec, visible_buttons)
	var shown := 0
	for b in visible_buttons:
		if b.is_visible_in_tree():
			shown += 1
	_check(shown == expected.size(), "%s: all %d expected training buttons are shown (%d)" % [tag, expected.size(), shown])

	for i in expected.size():
		var b := expected[i]
		var label := b.text.split("\n")[0]
		_check(_j78_on_screen(b, bounds) and scroll.get_global_rect().grow(1.0).encloses(b.get_global_rect()),
			"%s: '%s' is visible and on-screen %s" % [tag, label, str(b.get_global_rect())])
		_check(b.mouse_filter == Control.MOUSE_FILTER_PASS and b.pressed.get_connections().size() > 0,
			tag + ": '" + label + "' passes scroll input and has a pressed callback")
		var hit := await _j78_hover(b)
		_check(hit, tag + ": '" + label + "' receives pointer input without an overlay blocking it")
		for j in range(i + 1, expected.size()):
			var other := expected[j]
			if b.get_global_rect().grow(-1.0).intersects(other.get_global_rect().grow(-1.0)):
				_check(false, tag + ": training buttons overlap: " + label + " / " + other.text.split("\n")[0])


func _j78_check_drill(ludus: LudusScreen, vp: Vector2, tag: String) -> void:
	var ov := ludus.get_minigame_overlay() as TrainingMinigameOverlay
	var bounds := Rect2(Vector2.ZERO, vp)
	_check(_j78_on_screen(ov, bounds) and ov.get_global_rect().size.is_equal_approx(vp),
		"%s: mini-game overlay fills the screen %s" % [tag, str(ov.get_global_rect())])
	_check(_j78_on_screen(ov.get_card(), bounds) and ov.get_global_rect().grow(1.0).encloses(ov.get_card().get_global_rect()),
		tag + ": mini-game card is inside the clipping overlay")
	_check(ov.get_card().get_global_rect().get_center().distance_to(bounds.get_center()) < 2.0,
		tag + ": mini-game card is centered")
	var controls: Array[Button] = [ov.get_cancel_button()]
	if ov._drill_id == "sparring":
		controls.append_array(ov.get_sparring_buttons())
	else:
		controls.append(ov.get_action_button())
	for b in controls:
		_check(_j78_on_screen(b, ov.get_global_rect()) and b.size.x >= 96.0 and b.size.y >= 96.0,
			"%s: mini-game '%s' is on-screen and touch-sized %s" % [tag, b.text, str(b.get_global_rect())])
		var hit := await _j78_hover(b)
		_check(hit, tag + ": mini-game '" + b.text + "' receives pointer input")
	_check(ludus.size.is_equal_approx(vp), tag + ": mini-game does not resize LudusScreen")


func _j78_reset_budget(ludus: LudusScreen, c: CareerState) -> void:
	c.actions_left = 2
	c.fatigue = 0.0
	c.quarter_hours_left = c.quarter_hours_max
	ludus.refresh(c)
	await _wait(2)


func _test_job78_training_input(ludus: LudusScreen) -> void:
	var menu = _main.menu
	var ov := ludus.get_minigame_overlay() as TrainingMinigameOverlay
	var original_scale := root.content_scale_size
	var roles := [CareerState.Role.SLAVE, CareerState.Role.FREE_GLADIATOR, CareerState.Role.LANISTA]
	var role_names := ["Slave", "Free Gladiator", "Lanista"]
	var modes := ["touch", "touch_emulated", "mouse"]

	for vp in [Vector2(1280, 720), Vector2(1566, 720)]:
		root.size = Vector2i(vp)
		root.content_scale_size = Vector2i(vp)
		ludus.size = vp
		await _wait(3)
		for ri in roles.size():
			var role: int = roles[ri]
			var tag := "Job 78 (%dx%d %s)" % [int(vp.x), int(vp.y), role_names[ri]]
			ludus.close_hub_panel()
			var c := _j78_career(role, true)
			_main.career = c
			menu.show_ludus(c)
			ludus.size = vp
			await _wait(3)

			await _j78_open(ludus, role, "touch_emulated", tag)
			await _j78_layout(ludus, c, vp, tag)

			# Every interactive drill launches on the first tap/click and cancels cleanly.
			for di in 3:
				var did: String = ["palus", "conditioning", "sparring"][di]
				var mode: String = modes[di]
				var b := ludus._drill_buttons[did] as Button
				_check(not b.disabled, tag + ": " + did + " is enabled for an equipped school")
				var hours := c.quarter_hours_left
				await _j78_press(b, mode)
				_check(ov.is_drill_active() and ov._drill_id == did, tag + ": " + mode + " launches " + did)
				if ov.is_drill_active():
					await _j78_check_drill(ludus, vp, tag + " " + did)
					await _j78_press(ov.get_cancel_button(), mode)
				_check(not ov.is_drill_active() and not ov.visible and ludus.is_hub_panel_visible("training"),
					tag + ": cancelling " + did + " returns to Training")
				_check(c.quarter_hours_left == hours, tag + ": cancelling " + did + " spends no workout hours")
				if ov.visible:
					ov.get_cancel_button().pressed.emit()

			# Complete every drill type through actual pointer events.
			for di in 3:
				var did: String = ["palus", "conditioning", "sparring"][di]
				var mode: String = modes[(di + 1) % 3]
				await _j78_reset_budget(ludus, c)
				var hours := c.quarter_hours_left
				await _j78_press(ludus._drill_buttons[did] as Button, mode)
				for _round in TrainingMinigameOverlay.TOTAL_ROUNDS:
					if not ov.is_drill_active():
						break
					if did == "sparring":
						await _j78_press(ov.get_sparring_buttons()[ov._expected_counter], mode)
					else:
						await _j78_press(ov.get_action_button(), mode)
				_check(not ov.is_drill_active() and not ov.visible and ludus.is_hub_panel_visible("training"),
					tag + ": completing " + did + " with " + mode + " returns to Training")
				_check(c.quarter_hours_left == hours - int(LT.DRILL_SPECS[did]["hours"]),
					"%s: completed %s deducts its workout hours once (%d -> %d)" % [tag, did, hours, c.quarter_hours_left])
				if ov.visible:
					ov.get_cancel_button().pressed.emit()

			# Recovery and single-stat buttons.
			await _j78_reset_budget(ludus, c)
			c.fatigue = 30.0
			ludus.refresh(c)
			await _wait(2)
			var before_recovery := c.quarter_hours_left
			ludus.open_hub_panel("cella")
			await _wait(2)
			await _j78_press(ludus._slave_rest_button, "mouse")
			_check(c.quarter_hours_left < before_recovery and c.fatigue < 30.0, tag + ": Bed rest runs recovery")
			ludus.open_hub_panel("training")
			await _wait(2)

			if role != CareerState.Role.SLAVE:
				var actions: Array[String] = []
				var listener := func(id: String) -> void: actions.append(id)
				ludus.action_requested.connect(listener)
				var ids := ["palus_train", "train_strength", "train_speed", "train_endurance", "train_toughness", "train_skill"]
				for i in ids.size():
					var id: String = ids[i]
					await _j78_reset_budget(ludus, c)
					var b := ludus._action_buttons[id] as Button
					actions.clear()
					if b.disabled:
						_check(false, tag + ": " + id + " should be enabled")
						continue
					await _j78_press(b, modes[i % 3])
					_check(actions.size() == 1 and actions[0] == id and c.actions_left == 1,
						tag + ": " + modes[i % 3] + " runs " + id + " exactly once")
				ludus.action_requested.disconnect(listener)

			# Exhausted budget disables drills; tapping them must not launch anything.
			c.quarter_hours_left = 0
			ludus.refresh(c)
			await _wait(2)
			await _j78_press(ludus._drill_buttons["palus"] as Button, "touch")
			_check((ludus._drill_buttons["palus"] as Button).disabled and not ov.is_drill_active(),
				tag + ": exhausted workout budget blocks the drill")
			await _j78_reset_budget(ludus, c)

			# Close and reopen repeatedly.
			for cycle in 2:
				var mode: String = modes[cycle]
				await _j78_press(ludus.get_hub_panel_close_button(), mode)
				_check(not ludus.is_hub_panel_visible(), tag + ": Back to Scene closes Training (cycle %d)" % (cycle + 1))
				await _j78_open(ludus, role, mode, tag + " reopen %d" % (cycle + 1))
				var sec := ludus._hub_panel_sections["training"] as Control
				_check(_j78_on_screen(sec, Rect2(Vector2.ZERO, vp)) and ludus._hub_panel_scroll.scroll_vertical == 0,
					tag + ": reopened Training is visible at the top")
				await _j78_press(ludus._drill_buttons["palus"] as Button, mode)
				_check(ov.is_drill_active() and _j78_on_screen(ov, Rect2(Vector2.ZERO, vp)),
					tag + ": reopened Training launches a visible drill")
				if ov.is_drill_active():
					await _j78_press(ov.get_cancel_button(), mode)
				_check(not ov.visible, tag + ": reopened drill cancels")
			await _j78_press(ludus.get_hub_panel_close_button(), "mouse")

		# Starting Slave keeps the intended facility locks.
		var fresh := _j78_career(CareerState.Role.SLAVE, false)
		_main.career = fresh
		menu.show_ludus(fresh)
		ludus.size = vp
		await _wait(3)
		var fresh_tag := "Job 78 (%dx%d starting Slave)" % [int(vp.x), int(vp.y)]
		await _j78_open(ludus, CareerState.Role.SLAVE, "mouse", fresh_tag)
		await _j78_layout(ludus, fresh, vp, fresh_tag)
		var hidden_drill := ludus._drill_buttons["conditioning"] as Button
		hidden_drill.pressed.emit()
		await _wait(2)
		_check(not hidden_drill.is_visible_in_tree() and not ov.is_drill_active(), fresh_tag + ": unavailable drill is hidden and does not launch")
		await _j78_press(ludus.get_hub_panel_close_button(), "touch")

	# Resizing while a drill is open keeps the overlay fitted.
	var resize_c := _j78_career(CareerState.Role.FREE_GLADIATOR, true)
	_main.career = resize_c
	menu.show_ludus(resize_c)
	ludus.open_hub_panel("training")
	await _wait(2)
	ov.start_drill("palus", 78)
	await _wait(2)
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	ludus.size = Vector2(1280, 720)
	await _wait(3)
	await _j78_check_drill(ludus, Vector2(1280, 720), "Job 78 (resize during drill)")
	await _j78_press(ov.get_cancel_button(), "mouse")
	ludus.close_hub_panel()
	root.content_scale_size = original_scale
	root.size = Vector2i(1280, 720)
	ludus.size = Vector2(1280, 720)
	await _wait(2)

extends SceneTree
## Sprint 11 (Jobs 69, 70, 71): approved Option 3 scenes, fitted hotspots and navigation.
##   godot --headless --path . --fixed-fps 60 --script res://tests/sprint11_test.gd

# Independent copy of the approved normalized hotspot coordinates.
const APPROVED := {
 "entry_forum": {
  "career": [[0.183333, 0.466667, 0.183333, 0.481481]],
  "free_play": [[0.383333, 0.318519, 0.2625, 0.251852]],
  "load_career": [
   [0.654167, 0.496296, 0.1875, 0.459259],
   [0.589583, 0.703704, 0.064583, 0.177778]
  ],
  "options": [[0.875, 0.47037, 0.125, 0.362963]],
  "about": [[0.0, 0.47037, 0.158333, 0.362963]]
 },
 "slave_cella": {
  "cella_rest": [
   [
    0.00625,
    0.614815,
    0.495833,
    0.362963
   ]
  ],
  "palus_training": [
   [
    0.56875,
    0.066667,
    0.2875,
    0.807407
   ]
  ],
  "edictum_bout": [
   [
    0.875,
    0.192593,
    0.1125,
    0.325926
   ]
  ],
  "career_info": [
   [
    0.404167,
    0.2,
    0.129167,
    0.244444
   ]
  ]
 },
 "free_house": {
  "housing_desk": [
   [
    0.00625,
    0.577778,
    0.304167,
    0.411111
   ]
  ],
  "ludus_commute": [
   [
    0.791667,
    0.1,
    0.183333,
    0.681481
   ]
  ],
  "armoury_gear": [
   [
    0.679167,
    0.488889,
    0.110417,
    0.314815
   ],
   [
    0.577083,
    0.566667,
    0.102083,
    0.181481
   ]
  ],
  "edictum_bout": [
   [
    0.560417,
    0.144444,
    0.204167,
    0.233333
   ]
  ],
  "world_travel": [
   [
    0.020833,
    0.02963,
    0.270833,
    0.548148
   ]
  ]
 },
 "ludus_courtyard": {
  "palus_training": [
   [
    0.529167,
    0.414815,
    0.075,
    0.014815
   ],
   [
    0.529167,
    0.42963,
    0.1,
    0.2
   ],
   [
    0.529167,
    0.62963,
    0.135417,
    0.222222
   ]
  ],
  "cella_door": [
   [
    0.033333,
    0.292593,
    0.083333,
    0.422222
   ],
   [
    0.116667,
    0.359259,
    0.039583,
    0.081481
   ]
  ],
  "valetudinarium_door": [
   [
    0.275,
    0.3,
    0.075,
    0.311111
   ],
   [
    0.358333,
    0.459259,
    0.033333,
    0.159259
   ],
   [
    0.41875,
    0.348148,
    0.0375,
    0.111111
   ],
   [
    0.416667,
    0.514815,
    0.06875,
    0.088889
   ]
  ],
  "armoury_door": [
   [
    0.814583,
    0.292593,
    0.097917,
    0.344444
   ],
   [
    0.9125,
    0.344444,
    0.05625,
    0.118519
   ],
   [
    0.9125,
    0.474074,
    0.054167,
    0.177778
   ]
  ],
  "edictum_board": [
   [
    0.197917,
    0.425926,
    0.072917,
    0.196296
   ]
  ],
  "arena_gate": [
   [
    0.589583,
    0.225926,
    0.125,
    0.188889
   ],
   [
    0.63125,
    0.414815,
    0.083333,
    0.177778
   ]
  ]
 },
 "lanista_yard": {
  "lanista_desk": [
   [
    0.29375,
    0.477778,
    0.083333,
    0.040741
   ],
   [
    0.19375,
    0.518519,
    0.245833,
    0.037037
   ],
   [
    0.125,
    0.555556,
    0.3375,
    0.025926
   ],
   [
    0.075,
    0.581481,
    0.3875,
    0.062963
   ],
   [
    0.075,
    0.644444,
    0.285417,
    0.355556
   ],
   [
    0.360417,
    0.644444,
    0.141667,
    0.311111
   ]
  ],
  "private_quarters": [
   [
    0.0125,
    0.107407,
    0.154167,
    0.448148
   ],
   [
    0.0125,
    0.555556,
    0.1125,
    0.025926
   ]
  ],
  "ludus_yard": [
   [
    0.683333,
    0.277778,
    0.058333,
    0.12963
   ],
   [
    0.625,
    0.407407,
    0.260417,
    0.122222
   ],
   [
    0.658333,
    0.52963,
    0.258333,
    0.051852
   ],
   [
    0.708333,
    0.581481,
    0.135417,
    0.048148
   ]
  ],
  "stair_down": [
   [
    0.847917,
    0.596296,
    0.077083,
    0.055556
   ],
   [
    0.827083,
    0.651852,
    0.1125,
    0.07037
   ],
   [
    0.791667,
    0.722222,
    0.164583,
    0.092593
   ],
   [
    0.745833,
    0.814815,
    0.229167,
    0.092593
   ],
   [
    0.702083,
    0.907407,
    0.297917,
    0.092593
   ]
  ],
  "edictum_scrolls": [
   [
    0.1875,
    0.196296,
    0.145833,
    0.137037
   ]
  ]
 },
 "valetudinarium": {
  "treatment_table": [
   [
    0.395833,
    0.492593,
    0.389583,
    0.188889
   ],
   [
    0.458333,
    0.681481,
    0.327083,
    0.085185
   ],
   [
    0.554167,
    0.766667,
    0.23125,
    0.12963
   ],
   [
    0.785417,
    0.766667,
    0.085417,
    0.177778
   ],
   [
    0.785417,
    0.681481,
    0.010417,
    0.085185
   ]
  ],
  "recovery_cot": [
   [
    0.229167,
    0.7,
    0.145833,
    0.040741
   ],
   [
    0.133333,
    0.740741,
    0.283333,
    0.025926
   ],
   [
    0.133333,
    0.766667,
    0.325,
    0.040741
   ],
   [
    0.133333,
    0.807407,
    0.3875,
    0.051852
   ],
   [
    0.133333,
    0.859259,
    0.420833,
    0.140741
   ]
  ],
  "exit_door": [
   [
    0.204167,
    0.092593,
    0.18125,
    0.585185
   ]
  ]
 },
 "curia_pulvinar": {
  "edicts": [
   [
    0.179167,
    0.362963,
    0.077083,
    0.140741
   ],
   [
    0.166667,
    0.503704,
    0.089583,
    0.011111
   ],
   [
    0.166667,
    0.514815,
    0.104167,
    0.292593
   ]
  ],
  "games_sponsor": [
   [
    0.327083,
    0.548148,
    0.160417,
    0.185185
   ]
  ],
  "senate_politics": [
   [
    0.65625,
    0.644444,
    0.245833,
    0.355556
   ]
  ],
  "world_map": [
   [
    0.416667,
    0.733333,
    0.208333,
    0.196296
   ],
   [
    0.4875,
    0.7,
    0.1375,
    0.033333
   ]
  ],
  "exit": [
   [
    0.25625,
    0.207407,
    0.09375,
    0.307407
   ]
  ]
 }
}

var _main: Node2D
var _menu
var _ludus: LudusScreen
var _passes := 0
var _failures := 0
var _actions: Array[String] = []
var _arena_entries := 0


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _check(ok: bool, msg: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + msg)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int = 2) -> void:
	for _i in frames:
		await process_frame


func _tap(c: Control) -> void:
	var pos := c.get_global_transform_with_canvas() * (c.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)
	await process_frame
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = pos
	t.pressed = true
	root.push_input(t, true)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.position = pos
	down.global_position = pos
	down.pressed = true
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.device = InputEvent.DEVICE_ID_EMULATION
	root.push_input(down, true)
	await _wait(2)
	var tu := InputEventScreenTouch.new()
	tu.index = 0
	tu.position = pos
	tu.pressed = false
	root.push_input(tu, true)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = pos
	up.global_position = pos
	up.pressed = false
	up.device = InputEvent.DEVICE_ID_EMULATION
	root.push_input(up, true)
	await _wait(2)


func _largest(view: SceneHotspotView, key: String) -> Button:
	var best: Button = null
	for b in view.get_fitted_hotspot_buttons(key):
		var btn := b as Button
		if best == null or btn.size.x * btn.size.y > best.size.x * best.size.y:
			best = btn
	return best


func _tap_hub(id: String) -> void:
	var key := _ludus.get_active_hub_scene_name() + "/" + id
	var b := _largest(_ludus.get_hub_scene(), key)
	_check(b != null and b.is_visible_in_tree(), "Hotspot is available: " + key)
	if b != null:
		await _tap(b)


func _tap_inf(id: String) -> void:
	var b := _largest(_ludus.get_infirmary_scene(), id)
	_check(b != null and b.is_visible_in_tree(), "Infirmary hotspot is available: " + id)
	if b != null:
		await _tap(b)


func _career(role: int) -> CareerState:
	var c := CareerState.new()
	c.start_role(role, Fighter.GladiatorClass.MURMILLO, 1100 + role)
	c.sacramentum_taken = true
	c.owned_by_real_ludus = true
	c.ludus_tier = 2
	if role == CareerState.Role.LANISTA:
		c.roster.append(c._make_roster_fighter("Marcus Testus", Fighter.GladiatorClass.MURMILLO, 1, 0.0, 0.0, 0.0))
		c.selected_fighter_index = 0
		c._sync_from_selected_fighter()
	c.summons_forced = 0  # Navigation regression test; summons are covered by sprint11_polish_test.
	_main.career = c
	_menu.show_ludus(c)
	return c


func _resize(vp: Vector2i) -> void:
	root.size = vp
	root.content_scale_size = vp
	_ludus.size = Vector2(vp)
	await _wait(3)


func _check_view(view: SceneHotspotView, scene: String, tag: String, hidden: Array = []) -> void:
	var path := "res://assets/art/scenes/%s.png" % scene
	var tex := view.get_background_texture()
	_check(tex != null and tex.resource_path == path, "%s: shows %s" % [tag, scene])
	_check(view.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "%s: %s uses nearest filtering" % [tag, scene])
	var expected: Dictionary = APPROVED[scene]
	var visible := view.get_visible_hotspot_rects()
	var seen: Array = []
	var exact := true
	var bounds_ok := true
	var overlap := false
	var detail := ""
	var parts: Array[Rect2] = []
	var bg := view.get_background_rect()
	var local_view := Rect2(Vector2.ZERO, view.size).grow(0.75)
	for key in visible.keys():
		var id := view.get_fitted_hotspot_id(str(key))
		seen.append(id)
		if not expected.has(id):
			exact = false
			detail += " [unexpected %s]" % key
			continue
		var rects: Array = expected[id]
		var buttons := view.get_fitted_hotspot_buttons(str(key))
		if buttons.size() != rects.size():
			exact = false
			detail += " [%s region count %d != %d]" % [id, buttons.size(), rects.size()]
		for i in mini(buttons.size(), rects.size()):
			var b := buttons[i] as Button
			var a: Array = rects[i]
			var want := Rect2(bg.position + Vector2(a[0], a[1]) * bg.size, Vector2(a[2], a[3]) * bg.size)
			var got := Rect2(b.position, b.size)
			if not b.visible or got.position.distance_to(want.position) > 0.75 or got.size.distance_to(want.size) > 0.75:
				exact = false
				detail += " [%s[%d] got %s want %s]" % [id, i, str(got), str(want)]
			if got.size.x <= 0.0 or got.size.y <= 0.0 or not local_view.encloses(got):
				bounds_ok = false
				detail += " [%s[%d] out of bounds]" % [id, i]
			for other in parts:
				var inter := other.intersection(got)
				if inter.size.x > 0.5 and inter.size.y > 0.5:
					overlap = true
					detail += " [%s[%d] overlaps]" % [id, i]
			parts.append(got)
	var want_ids: Array = []
	for id in expected.keys():
		if not hidden.has(id):
			want_ids.append(id)
	seen.sort()
	want_ids.sort()
	_check(seen == want_ids, "%s: %s hotspots %s (expected %s)" % [tag, scene, str(seen), str(want_ids)])
	_check(exact, "%s: %s uses exact approved hotspot coordinates%s" % [tag, scene, detail])
	_check(bounds_ok and not overlap, "%s: %s hotspot regions are in bounds and non-overlapping%s" % [tag, scene, detail])
	var captions_ok := true
	var plaques := view.get_visible_plaque_rects()
	var pk := plaques.keys()
	for i in pk.size():
		if not view.hotspot_plaque_fits(str(pk[i])):
			captions_ok = false
		for j in range(i + 1, pk.size()):
			if (plaques[pk[i]] as Rect2).intersects(plaques[pk[j]]):
				captions_ok = false
				print("  caption overlap: ", scene, " ", pk[i], " / ", pk[j])
	_check(captions_ok, "%s: %s captions fit and do not overlap each other" % [tag, scene])


func _close_all() -> void:
	_ludus.close_hub_panel()
	_ludus.close_world()
	_ludus.close_ledger()
	_ludus.close_politics()
	_ludus.close_gear()


func _run() -> void:
	await _wait(3)
	_menu = _main.menu
	_ludus = _menu.get_ludus_screen()
	Terminology.set_use_latin(false)
	_ludus.action_requested.connect(func(id: String) -> void: _actions.append(id))

	var armoury_cfg := ConfigFile.new()
	armoury_cfg.load("res://assets/art/scenes/armoury_room.png.import")
	for scene in APPROVED.keys():
		var path := "res://assets/art/scenes/%s.png" % scene
		var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
		_check(tex != null and tex.get_width() == 480 and tex.get_height() == 270, "%s loads at native 480x270" % scene)
		var cfg := ConfigFile.new()
		var err := cfg.load(path + ".import")
		var same := err == OK
		if same:
			for k in armoury_cfg.get_section_keys("params"):
				if cfg.get_value("params", k, null) != armoury_cfg.get_value("params", k):
					same = false
		_check(same and cfg.get_value("params", "mipmaps/generate", true) == false and cfg.get_value("params", "compress/mode", -1) == 0,
			"%s import settings match Armoury v3 (lossless, no mipmaps)" % scene)

	var original_scale := root.content_scale_size
	for vp in [Vector2i(1280, 720), Vector2i(1566, 720)]:
		await _resize(vp)
		var tag := "%dx%d" % [vp.x, vp.y]

		# Entry / title
		_menu.show_title()
		await _wait(3)
		var entry: SceneHotspotView = _menu.get_entry_scene()
		_check_view(entry, "entry_forum", tag)
		var load_btn: Button = _menu.get_load_career_button()
		_check(load_btn.is_visible_in_tree(), tag + ": Load Career remains available on the title screen")
		var load_clear: bool = entry.get_hotspot_button("wax_tablets") == load_btn
		for key in entry.get_visible_hotspot_rects().keys():
			if str(key) == "wax_tablets":
				continue
			for b in entry.get_fitted_hotspot_buttons(str(key)):
				for own in entry.get_fitted_hotspot_buttons("wax_tablets"):
					if (b as Button).visible and (own as Button).get_global_rect().intersects((b as Button).get_global_rect()):
						load_clear = false
		_check(load_clear, tag + ": Load Career does not overlap title hotspots")
		var entry_routes := {
			"recruitment_notice": 2,
			"arena_arch": 1,
			"wax_tablets": 3,
			"tuning_lyre": 5,
			"scholars_column": 8,
		}
		for key in entry_routes.keys():
			_menu.show_title()
			await _wait(2)
			await _tap(_largest(entry, str(key)))
			_check(int(_menu.get_page()) == int(entry_routes[key]), "%s: title %s opens page %d (got %d)" % [tag, key, entry_routes[key], int(_menu.get_page())])
		_menu.show_title()
		await _wait(2)
		await _tap(load_btn)
		_check(int(_menu.get_page()) == 3, tag + ": Load Career opens save slots")

		# Every role, home and courtyard
		for role in [CareerState.Role.SLAVE, CareerState.Role.FREE_GLADIATOR, CareerState.Role.LANISTA,
				CareerState.Role.EDITOR, CareerState.Role.SENATOR, CareerState.Role.EMPEROR]:
			var c := _career(role)
			await _resize(vp)
			var home := "lanista_yard"
			if role == CareerState.Role.SLAVE:
				home = "slave_cella"
			elif role == CareerState.Role.FREE_GLADIATOR:
				home = "free_house"
			elif c.is_political_role():
				home = "curia_pulvinar"
			var rt := "%s %s" % [tag, c.role_name()]
			_check(_ludus.get_active_hub_scene_name() == home, rt + ": starts at " + home)
			_check_view(_ludus.get_hub_scene(), home, rt)
			var door := "palus_training"
			if role == CareerState.Role.FREE_GLADIATOR:
				door = "ludus_commute"
			elif role == CareerState.Role.LANISTA:
				door = "ludus_yard"
			elif c.is_political_role():
				door = "exit"
			await _tap_hub(door)
			_check(_ludus.get_active_hub_scene_name() == "ludus_courtyard", rt + ": home hotspot leads to Ludus Courtyard")
			var hidden: Array = ["valetudinarium_door", "armoury_door", "arena_gate"] if role == CareerState.Role.SLAVE else []
			_check_view(_ludus.get_hub_scene(), "ludus_courtyard", rt, hidden)

			await _tap_hub("palus_training")
			_check(_ludus.is_hub_panel_visible("training"), rt + ": courtyard Palus opens Training")
			var ov := _ludus.get_minigame_overlay() as TrainingMinigameOverlay
			ov.start_drill("palus", 111)
			await _wait(2)
			_check(ov.is_drill_active() and ov.size.x > 0.0 and ov.size.y > 0.0 and ov.get_cancel_button().is_visible_in_tree(),
				rt + ": Job 78 training drill opens at full size")
			ov.get_cancel_button().pressed.emit()
			await _wait(2)
			_ludus.close_hub_panel()

			if role == CareerState.Role.SLAVE:
				_ludus.activate_sprint11_hotspot("ludus_courtyard", "valetudinarium_door")
				_ludus.activate_sprint11_hotspot("ludus_courtyard", "armoury_door")
				_ludus.activate_infirmary_hotspot("treatment_table")
				_ludus.activate_infirmary_hotspot("recovery_cot")
				_ludus._infirmary_action("rest")
				_ludus.open_hub_panel("hospital")
				await _wait(2)
				_check(not _ludus.is_hub_panel_visible() and not _ludus.is_infirmary_scene_visible() and not _ludus.is_gear_visible(),
					rt + ": Job 77 Slave cannot open Infirmary or Armoury through new hotspots")
				for key in ["ludus_courtyard/valetudinarium_door", "ludus_courtyard/armoury_door", "free_house/armoury_gear"]:
					var any_visible := false
					for b in _ludus.get_hub_scene().get_fitted_hotspot_buttons(key):
						if (b as Button).is_visible_in_tree():
							any_visible = true
					_check(not any_visible, rt + ": hidden restricted hotspot and all its regions: " + key)
			else:
				await _tap_hub("armoury_door")
				_check(_ludus.is_gear_visible() and _ludus.get_armoury_background().texture.resource_path == "res://assets/art/scenes/armoury_room.png",
					rt + ": courtyard Armoury opens the unchanged Armoury v3")
				_ludus.close_gear()
				await _wait(2)
				await _tap_hub("valetudinarium_door")
				_check(_ludus.is_infirmary_scene_visible(), rt + ": courtyard Infirmary door opens Valetudinarium")
				var inf := _ludus.get_infirmary_scene()
				_check_view(inf, "valetudinarium", rt)
				var inf_buttons := 0
				var herbs := false
				for node in _ludus._infirmary_view.find_children("*", "BaseButton", true, false):
					inf_buttons += 1
					if str(node.name).to_lower().contains("herb"):
						herbs = true
				var expected_regions := 0
				for id in APPROVED["valetudinarium"].keys():
					expected_regions += (APPROVED["valetudinarium"][id] as Array).size()
				_check(inf.get_hotspot_ids() == ["treatment_table", "recovery_cot", "exit_door"] and not herbs and inf_buttons == expected_regions,
					rt + ": Infirmary has only treatment table, recovery cot and exit; herbs are decorative")

				_actions.clear()
				await _tap_inf("treatment_table")
				_check(_ludus.is_hub_panel_visible("hospital") and not _ludus.is_infirmary_scene_visible()
					and (_ludus._action_buttons["rest"] as Button).is_visible_in_tree()
					and not (_ludus._action_buttons["rest_quarter"] as Button).is_visible_in_tree()
					and _actions.is_empty(), rt + ": Treatment table offers medical care without spending an action")
				_ludus.get_hub_panel_close_button().pressed.emit()
				await _wait(2)
				_check(_ludus.is_infirmary_scene_visible(), rt + ": Back from treatment returns to Infirmary")

				await _tap_inf("recovery_cot")
				_check(_ludus.is_hub_panel_visible("hospital") and _ludus._infirmary_recover_button.is_visible_in_tree()
					and (_ludus._action_buttons["rest_quarter"] as Button).is_visible_in_tree()
					and not (_ludus._action_buttons["rest"] as Button).is_visible_in_tree(),
					rt + ": Recovery cot offers rest and fatigue recovery")
				_ludus.get_hub_panel_close_button().pressed.emit()
				await _wait(2)
				await _tap_inf("exit_door")
				_check(not _ludus.is_hub_panel_visible() and not _ludus.is_infirmary_scene_visible()
					and _ludus.get_active_hub_scene_name() == "ludus_courtyard", rt + ": Infirmary exit returns to the hub")

			await _tap_hub("edictum_board")
			_check(_ludus.is_hub_panel_visible("edictum"), rt + ": courtyard Edictum opens bout schedule")
			_ludus.close_hub_panel()
			await _tap_hub("cella_door")
			_check(_ludus.get_active_hub_scene_name() == home, rt + ": courtyard door returns home")

			# Home-specific actions
			match role:
				CareerState.Role.SLAVE:
					await _tap_hub("cella_rest")
					_check(_ludus.is_hub_panel_visible("cella") and _ludus._slave_rest_button.is_visible_in_tree(), rt + ": Cella cot opens rest and status")
					_ludus.close_hub_panel()
					await _tap_hub("edictum_bout")
					_check(_ludus.is_hub_panel_visible("edictum"), rt + ": Cella notice opens next bout")
					_ludus.close_hub_panel()
					await _tap_hub("career_info")
					_check(_ludus.is_hub_panel_visible("slave_career") and not _ludus.is_world_visible(), rt + ": Career opens the past-fights log")
					_ludus.close_hub_panel()
				CareerState.Role.FREE_GLADIATOR:
					await _tap_hub("housing_desk")
					_check(_ludus.is_hub_panel_visible("cella") and _ludus._free_housing_row.is_visible_in_tree(), rt + ": Housing desk opens housing")
					_ludus.close_hub_panel()
					await _tap_hub("armoury_gear")
					_check(_ludus.is_gear_visible(), rt + ": Home equipment opens Armoury")
					_ludus.close_gear()
					await _tap_hub("edictum_bout")
					_check(_ludus.is_hub_panel_visible("edictum"), rt + ": Contract opens bout schedule")
					_ludus.close_hub_panel()
					await _tap_hub("world_travel")
					_check(_ludus.is_world_visible(), rt + ": Window opens World")
					_ludus.close_world()
				CareerState.Role.LANISTA:
					await _tap_hub("lanista_desk")
					_check(_ludus.is_ledger_visible(), rt + ": Desk opens Ledger")
					_ludus.close_ledger()
					await _tap_hub("private_quarters")
					_check(_ludus.is_hub_panel_visible("cella"), rt + ": Private quarters opens roster and facilities")
					_ludus.close_hub_panel()
					await _tap_hub("stair_down")
					_check(_ludus.is_world_visible(), rt + ": Stairs open recruiting market and World")
					_ludus.close_world()
					await _tap_hub("edictum_scrolls")
					_check(_ludus.is_hub_panel_visible("edictum"), rt + ": Scrolls open Edictum")
					_ludus.close_hub_panel()
				_:
					await _tap_hub("edicts")
					_check(_ludus.is_hub_panel_visible("edictum"), rt + ": Edicts open bout schedule")
					_ludus.close_hub_panel()
					await _tap_hub("games_sponsor")
					_check(_ludus.is_politics_visible(), rt + ": Sponsor games opens Curia politics")
					_ludus.close_politics()
					await _tap_hub("senate_politics")
					_check(_ludus.is_hub_panel_visible("balcony"), rt + ": Senate bench opens Senate panel")
					_check(_ludus._s11_imperial_button.is_visible_in_tree() == (role == CareerState.Role.EMPEROR), rt + ": Imperial Stand control only for Emperor")
					_ludus.close_hub_panel()
					await _tap_hub("world_map")
					_check(int(_menu.get_page()) == 6, rt + ": Empire map opens")
					_menu.show_ludus(c)
					await _wait(2)
			_close_all()

	# Actual infirmary actions change the career through the existing game rules.
	await _resize(Vector2i(1280, 720))
	var patient := _career(CareerState.Role.FREE_GLADIATOR)
	patient.health = 40.0
	patient.fatigue = 60.0
	patient.denarii = 100
	_ludus.refresh(patient)
	_ludus.open_hub_panel("hospital")
	await _wait(2)
	await _tap_inf("treatment_table")
	await _tap(_ludus._action_buttons["rest"] as Button)
	_check(patient.health > 40.0, "Infirmary medical care restores health (%d)" % int(patient.health))
	_ludus.get_hub_panel_close_button().pressed.emit()
	await _wait(2)
	await _tap_inf("recovery_cot")
	var fatigue_before := patient.fatigue
	await _tap(_ludus._infirmary_recover_button)
	_check(patient.fatigue < fatigue_before, "Infirmary recovery cot reduces fatigue (%d -> %d)" % [int(fatigue_before), int(patient.fatigue)])

	# Switching to a Slave career closes an open Infirmary.
	_ludus.open_hub_panel("hospital")
	var slave := _career(CareerState.Role.SLAVE)
	await _wait(2)
	_check(slave.role == CareerState.Role.SLAVE and not _ludus.is_infirmary_scene_visible() and not _ludus.is_hub_panel_visible("hospital"),
		"Switching to a Slave career closes the Infirmary")

	root.content_scale_size = original_scale
	root.size = Vector2i(1280, 720)
	print("SPRINT11_RESULT passes=%d failures=%d" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

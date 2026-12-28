extends SceneTree
## Job 43 (Sprint 2B): Main Menu About section with the Amphitheatres Atlas &
## Timeline and an illustrated, scrollable Latin Vocabulary glossary.
##   godot --headless --path . --fixed-fps 60 --script res://tests/about_section_test.gd

var _passes := 0
var _failures := 0


func _initialize() -> void:
	CareerState.summons_test_default = 0  # Regression suite: random summons are tested in sprint11_polish_test.
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _spawn() -> Node2D:
	var main: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _wait(3)
	return main


func _inside_viewport(c: Control) -> bool:
	var r := c.get_global_rect()
	var vp := Rect2(Vector2.ZERO, Vector2(1280, 720))
	return vp.encloses(r)


func _run() -> void:
	var main := await _spawn()
	var menu: CanvasLayer = main.menu

	# 1. Main Menu has an About button and no separate Amphitheatres button.
	var about_btn: Button = menu.get_about_button()
	_check(about_btn != null and about_btn.is_visible_in_tree() and about_btn.text == "About",
		"Main Menu displays the About button")
	var menu_texts: Array[String] = []
	for b in menu.get_main_menu_screen().find_children("*", "Button", true, false):
		menu_texts.append((b as Button).text)
	_check(not menu_texts.has("Amphitheatres"), "Main Menu no longer shows a separate Amphitheatres button (%s)" % str(menu_texts))
	# Job 45 adds the English / Latin terminology pill beside the five hotspots.
	# The Retiarius Load Career hotspot has a second, unlabelled hit region.
	var load_parts: Array = menu.get_entry_scene().get_fitted_hotspot_buttons("wax_tablets")
	var primary: Button = menu.get_entry_scene().get_hotspot_button("wax_tablets")
	for part in load_parts:
		if part != primary and (part as Button).text == "":
			menu_texts.erase("")
	_check(menu_texts.size() == 6 and menu_texts.has("Terms: English"),
		"Main Menu keeps five hotspots plus the Job 45 Terms pill (got %d: %s)" % [menu_texts.size(), str(menu_texts)])
	_check(menu.get_about_screen() == null, "About screen is not built at startup (lazy)")
	_check(about_btn.custom_minimum_size.y >= 56.0 and _inside_viewport(about_btn),
		"About button is a comfortable touch target inside 1280x720")

	# 2. About opens on the Amphitheatres view with all 45 venues.
	about_btn.pressed.emit()
	await _wait(3)
	var about: AboutScreen = menu.get_about_screen()
	_check(about != null and menu.is_about_visible() and menu.get_page() == menu.Page.ABOUT,
		"Tapping About opens the About section")
	var atlas: AmphitheatresScreen = menu.get_amphitheatres_screen()
	_check(about.get_active_tab() == AboutScreen.Tab.AMPHITHEATRES and atlas.visible and menu.is_amphitheatres_visible(),
		"About opens on the Amphitheatres view")
	_check(atlas.visible_list_count() == 45, "Amphitheatres view lists all 45 venues (got %d)" % atlas.visible_list_count())
	_check(not about.is_glossary_built(), "Glossary ScrollContainer is not built until Latin Vocabulary is opened")
	_check(not atlas.get_back_button().visible, "Atlas Back button hidden inside About (About Back leaves the section)")
	_check(atlas.offset_top >= about.get_top_bar().get_global_rect().end.y - 1.0,
		"Atlas sits below the About tab bar (offset %.0f)" % atlas.offset_top)
	_check(_inside_viewport(atlas.get_timeline_tab_button()) and _inside_viewport(about.get_back_button()),
		"About tab bar and atlas controls fit inside 1280x720")
	_check(not about.get_top_bar().get_global_rect().intersects(atlas.get_timeline_tab_button().get_global_rect()),
		"About tab bar does not overlap the atlas tabs")
	atlas.get_list_button("colosseum").pressed.emit()
	await _wait(1)
	_check(atlas.get_selected_id() == "colosseum" and atlas.get_picture_rect().texture != null,
		"Selecting a venue inside About still shows its picture and details")
	atlas.get_timeline_tab_button().pressed.emit()
	await _wait(2)
	_check(atlas.get_active_tab() == AmphitheatresScreen.Tab.TIMELINE and atlas.get_timeline_row_count() > 0,
		"Timeline tab still works inside About (%d milestones)" % atlas.get_timeline_row_count())
	atlas.get_atlas_tab_button().pressed.emit()
	await _wait(1)

	# 3. Switch to Latin Vocabulary.
	about.get_vocabulary_tab_button().pressed.emit()
	await _wait(3)
	_check(about.get_active_tab() == AboutScreen.Tab.VOCABULARY and about.is_glossary_built(),
		"Latin Vocabulary tab opens the glossary")
	_check(not atlas.visible, "Amphitheatres view is hidden while the glossary is shown")
	var scroll := about.get_glossary_scroll()
	_check(scroll != null and scroll.is_visible_in_tree(), "Glossary has a visible ScrollContainer")
	var ts := about.get_glossary_touch_scroll()
	_check(ts != null and ts.get_scroll_container() == scroll, "TouchScroll is wired on the glossary ScrollContainer")
	_check(scroll.get_v_scroll_bar().max_value > scroll.size.y, "Glossary content is taller than the view (scrollable)")

	var entries := LatinGlossary.entries()
	_check(entries.size() >= 40, "Glossary has at least 40 Latin terms (got %d)" % entries.size())
	_check(about.glossary_row_count() == entries.size(), "All category shows every entry (%d rows)" % about.glossary_row_count())
	var required := ["ad digitum", "auctoramentum", "balteus", "cena libera", "doctor", "editor", "galerus",
		"gladius", "harena", "hoplomachus", "hypogeum", "iugula", "lanista", "ludus", "manica", "mappa",
		"missio", "mitte", "munus", "murmillo", "ocrea", "palus", "parmularii", "parmula", "peculium",
		"pompa", "primus palus", "prolusio", "provocator", "pulvinar", "rete", "retiarius", "rudis",
		"sacramentum gladiatorium", "scutarii", "scutum", "secutor", "sica", "spoliarium", "stantes missi",
		"subligaculum", "summa rudis", "thraex", "tiro", "tridens", "velarium", "veteranus"]
	var have := {}
	var non_empty := true
	var sorted_ok := true
	var prev := ""
	for e in entries:
		have[str(e["latin"])] = true
		if str(e["latin"]).strip_edges().is_empty() or str(e["english"]).strip_edges().is_empty():
			non_empty = false
		if not prev.is_empty() and prev.naturalnocasecmp_to(str(e["latin"])) > 0:
			sorted_ok = false
		prev = str(e["latin"])
	var missing: Array[String] = []
	for r in required:
		if not have.has(r):
			missing.append(r)
	_check(missing.is_empty(), "All required Rudis Latin terms are present (missing %s)" % str(missing))
	_check(non_empty, "Every entry has a non-empty Latin term and English explanation")
	_check(sorted_ok, "Entries are alphabetical")

	# Illustrated rows: valid textures, nearest-neighbour filtering; text-only rows have no picture.
	var pictured := 0
	var pics_ok := true
	var text_only_clean := true
	var rows_fit := true
	for row in about.get_glossary_rows():
		var pics := row.find_children("*", "TextureRect", true, false)
		var latin := str(row.get_meta("latin"))
		var wants := false
		for e in entries:
			if str(e["latin"]) == latin and e.has("art"):
				wants = true
		if wants:
			pictured += 1
			if pics.size() != 1:
				pics_ok = false
			else:
				var tr := pics[0] as TextureRect
				if tr.texture == null or tr.texture.get_width() <= 0 or tr.texture.get_height() <= 0:
					pics_ok = false
				if tr.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
					pics_ok = false
		elif not pics.is_empty():
			text_only_clean = false
		var labels := row.find_children("*", "Label", true, false)
		if labels.size() != 2:
			rows_fit = false
		for l in labels:
			var lab := l as Label
			if lab.get_visible_line_count() < lab.get_line_count():
				rows_fit = false
	_check(pictured >= 15, "Glossary illustrates entries with existing art (%d pictured)" % pictured)
	_check(pics_ok, "Illustrated entries have valid non-null textures with nearest-neighbour filtering")
	_check(text_only_clean, "Entries without a picture are clean text-only rows (no placeholder)")
	_check(rows_fit, "Glossary rows show Latin + English with no clipped text")
	for key in ["summa rudis", "editor", "murmillo", "retiarius", "velarium", "harena"]:
		var found := false
		for e in entries:
			if str(e["latin"]) == key and e.has("art") and LatinGlossary.make_texture(e["art"]) != null:
				found = true
		_check(found, "'%s' has an existing-art picture" % key)

	# 4. Category filter.
	var cats := LatinGlossary.CATEGORIES
	_check(cats.size() == 6 and about.get_category_button("Gear") != null, "Category filter bar has All + 5 categories")
	var sum := 0
	for cat in cats:
		if cat == "All":
			continue
		about.get_category_button(cat).pressed.emit()
		await _wait(2)
		var expected := LatinGlossary.entries_in_category(cat).size()
		sum += expected
		var only := true
		for row in about.get_glossary_rows():
			if str(row.get_meta("category")) != cat:
				only = false
		_check(about.get_category() == cat and about.glossary_row_count() == expected and expected > 0 and only,
			"Filter '%s' shows only its %d terms (got %d)" % [cat, expected, about.glossary_row_count()])
		_check(_inside_viewport(about.get_category_button(cat)) and about.get_category_button(cat).size.y >= 48.0,
			"Filter '%s' is a touch-friendly button inside 1280x720" % cat)
	_check(sum == entries.size(), "Categories together cover every entry (%d of %d)" % [sum, entries.size()])
	about.get_category_button("All").pressed.emit()
	await _wait(2)
	_check(about.get_category() == "All" and about.glossary_row_count() == entries.size(), "Filter All restores every term")
	_check(_inside_viewport(scroll), "Glossary scroll area fits inside 1280x720")

	# 5. Open Arenas from About, return to About, then Back to the Main Menu.
	about.get_amphitheatres_tab_button().pressed.emit()
	await _wait(3)
	_check(menu.get_page() == menu.Page.AMPHITHEATRES and atlas.visible and atlas.visible_list_count() == 45,
		"About Arenas button opens the 45-venue atlas")
	atlas.get_back_button().pressed.emit()
	await _wait(3)
	_check(menu.is_about_visible() and about.get_active_tab() == AboutScreen.Tab.AMPHITHEATRES and atlas.visible,
		"Atlas Back returns to About")
	about.get_back_button().pressed.emit()
	await _wait(3)
	_check(not menu.is_about_visible() and not atlas.visible and menu.get_page() == menu.Page.MAIN
		and menu.is_title_visible(), "About Back returns to the Main Menu")
	_check(atlas.offset_top == 0.0, "Atlas returns to full-screen layout after leaving About")

	# 6. Backwards compatibility: open_amphitheatres() and the Ludus Arenas route.
	menu.open_amphitheatres()
	await _wait(2)
	_check(menu.is_amphitheatres_visible() and not menu.is_about_visible() and atlas.get_back_button().visible,
		"open_amphitheatres() still opens the standalone atlas with its own Back")
	atlas.get_back_button().pressed.emit()
	await _wait(2)
	_check(not menu.is_amphitheatres_visible() and menu.get_page() == menu.Page.MAIN,
		"Standalone atlas Back returns to the Main Menu")
	main.start_career_mode(true)
	await _wait(2)
	menu._ludus_screen.amphitheatres_pressed.emit()
	await _wait(2)
	_check(menu.is_amphitheatres_visible() and atlas.offset_top == 0.0 and atlas.get_back_button().visible,
		"Ludus Arenas button still opens the full-screen atlas")
	atlas.get_back_button().pressed.emit()
	await _wait(2)
	_check(not menu.is_amphitheatres_visible() and menu._ludus_screen.visible,
		"Back from the Ludus atlas still returns to the Ludus")

	main.queue_free()
	await _wait(2)
	print("SUMMARY: %d passed, %d failed" % [_passes, _failures])
	quit(0 if _failures == 0 else 1)

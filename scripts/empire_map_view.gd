class_name EmpireMapView
extends VBoxContainer
## Sprint 10 (Job 50): Interactive Roman Empire Amphitheatres Map showing all
## 45 historical venues from Fik Meijer's List of Amphitheatres.
## Custom _draw() parchment/terracotta/Mediterranean-blue map with clickable
## pins, career-year active filtering (default AD 80), region filters, live
## venue callout, and 1-tap "Inspect Venue" jump into the Atlas plate.

signal inspect_venue_requested(arena_id: String)

## Map projection bounds (longitude -9.0..22.0 E, latitude 31.0..53.0 N).
const LON_MIN := -9.0
const LON_MAX := 22.0
const LAT_MIN := 31.0
const LAT_MAX := 53.0

## Historical lat/lon coordinates [lat, lon] for all 45 venues in HistoricalData.AMPHITHEATRE_ORDER.
const VENUE_COORDS := {
	"pompeii": Vector2(40.75, 14.49),
	"capua": Vector2(41.08, 14.25),
	"puteoli": Vector2(40.82, 14.12),
	"colosseum": Vector2(41.89, 12.49),
	"verona": Vector2(45.44, 10.99),
	"arles": Vector2(43.68, 4.63),
	"nimes": Vector2(43.83, 4.36),
	"el_djem": Vector2(35.30, 10.71),
	"albenga": Vector2(44.05, 8.21),
	"milan": Vector2(45.46, 9.18),
	"ancona": Vector2(43.62, 13.51),
	"rimini": Vector2(44.06, 12.57),
	"lecce": Vector2(40.35, 18.17),
	"lucera": Vector2(41.51, 15.34),
	"arezzo": Vector2(43.46, 11.88),
	"albano_laziale": Vector2(41.73, 12.66),
	"frascati": Vector2(41.81, 12.68),
	"sutri": Vector2(42.24, 12.23),
	"nocera": Vector2(40.74, 14.66),
	"paestum": Vector2(40.42, 15.01),
	"puteoli_republican": Vector2(40.83, 14.13),
	"cagliari": Vector2(39.22, 9.11),
	"catania": Vector2(37.51, 15.08),
	"syracuse": Vector2(37.07, 15.28),
	"frejus": Vector2(43.43, 6.73),
	"cimiez": Vector2(43.72, 7.27),
	"lyon": Vector2(45.77, 4.83),
	"saintes": Vector2(45.74, -0.64),
	"perigueux": Vector2(45.18, 0.71),
	"limoges": Vector2(45.83, 1.25),
	"bordeaux": Vector2(44.85, -0.58),
	"merida": Vector2(38.92, -6.34),
	"italica": Vector2(37.44, -6.05),
	"tarragona": Vector2(41.11, 1.26),
	"carthage": Vector2(36.86, 10.31),
	"leptis_magna": Vector2(32.63, 14.30),
	"augst": Vector2(47.53, 7.72),
	"avenches": Vector2(46.88, 7.04),
	"windisch": Vector2(47.48, 8.21),
	"trier": Vector2(49.75, 6.65),
	"xanten": Vector2(51.67, 6.45),
	"carnuntum": Vector2(48.11, 16.86),
	"budapest": Vector2(47.56, 19.05),
	"pula": Vector2(44.87, 13.85),
	"split": Vector2(43.54, 16.48),
}

## Deterministic pixel nudge offsets for tightly packed clusters (Campania & Latium)
## so every pin stays individually clickable without overlapping its neighbor.
const CLUSTER_NUDGE := {
	"puteoli": Vector2(-12, 4),
	"puteoli_republican": Vector2(-14, -12),
	"capua": Vector2(-2, -14),
	"pompeii": Vector2(6, 8),
	"nocera": Vector2(18, 2),
	"paestum": Vector2(12, 16),
	"colosseum": Vector2(-10, -8),
	"frascati": Vector2(10, -6),
	"albano_laziale": Vector2(8, 10),
	"sutri": Vector2(-8, -18),
	"arles": Vector2(8, 6),
	"nimes": Vector2(-10, -6),
	"augst": Vector2(-2, -10),
	"windisch": Vector2(12, -2),
	"avenches": Vector2(-10, 10),
}

var _current_year: int = 80
var _region_filter: String = "All"
var _selected_id: String = HistoricalData.DEFAULT_ARENA_ID
var _career_active_id: String = ""

var _filter_buttons: Dictionary = {}  # region -> Button
var _map_canvas: Control
var _pin_buttons: Dictionary = {}     # arena_id -> Button
var _legend_label: Label
var _callout_title: Label
var _callout_meta: Label
var _callout_status: Label
var _inspect_btn: Button


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)


func _ready() -> void:
	_build_ui()
	select_venue(_selected_id)


static func venue_active_range(id: String) -> Vector2i:
	var data := HistoricalData.get_amphitheatre(id)
	var start_y := int(data.get("era_year", 80))
	var end_y := 404
	if id == "pompeii":
		end_y = 79
	elif str(data.get("games_to", "")).contains("400"):
		end_y = 400
	return Vector2i(start_y, end_y)


static func is_venue_active_in_year(id: String, year: int) -> bool:
	var rng := venue_active_range(id)
	return year >= rng.x and year <= rng.y


static func format_year(year: int) -> String:
	return "%d BC" % absi(year) if year < 0 else "AD %d" % year


func _build_ui() -> void:
	# Region filter strip
	var filter_scroll := ScrollContainer.new()
	filter_scroll.custom_minimum_size = Vector2(0, 48)
	filter_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(filter_scroll)

	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 6)
	filter_scroll.add_child(filter_row)

	var regions: Array[String] = ["All"]
	for r in HistoricalData.REGIONS:
		regions.append(r)
	for r in regions:
		var reg_key := str(r)
		var b := UiArt.make_button(reg_key, Vector2(0, 42), 14)
		b.pressed.connect(func() -> void: set_region_filter(reg_key))
		_filter_buttons[reg_key] = b
		filter_row.add_child(b)

	# Interactive map canvas (custom _draw + 45 clickable pins)
	var map_panel := UiArt.make_panel(6)
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(map_panel)

	_map_canvas = _EmpireMapCanvas.new(self)
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_canvas.custom_minimum_size = Vector2(640, 290)
	_map_canvas.clip_contents = true
	_map_canvas.resized.connect(_layout_pins)
	map_panel.add_child(_map_canvas)

	# Create 45 clickable pin buttons
	for id in HistoricalData.AMPHITHEATRE_ORDER:
		var aid := str(id)
		var data := HistoricalData.get_amphitheatre(aid)
		var btn := Button.new()
		btn.text = ""
		btn.tooltip_text = "%s (%s)" % [str(data["name"]), str(data["region"])]
		btn.custom_minimum_size = Vector2(22, 22)
		btn.size = Vector2(22, 22)
		btn.focus_mode = Control.FOCUS_ALL
		btn.pressed.connect(func() -> void: select_venue(aid))
		_map_canvas.add_child(btn)
		_pin_buttons[aid] = btn

	# Bottom callout bar with live venue info + 1-tap Inspect Venue button (>= 96px touch target)
	var callout_panel := UiArt.make_panel(10)
	add_child(callout_panel)
	var callout_row := HBoxContainer.new()
	callout_row.add_theme_constant_override("separation", 14)
	callout_panel.add_child(callout_row)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 3)
	callout_row.add_child(info_col)

	_legend_label = Label.new()
	_legend_label.add_theme_font_size_override("font_size", 13)
	_legend_label.add_theme_color_override("font_color", Color(0.86, 0.80, 0.64))
	info_col.add_child(_legend_label)

	_callout_title = Label.new()
	_callout_title.add_theme_font_size_override("font_size", 21)
	_callout_title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.44))
	info_col.add_child(_callout_title)

	_callout_meta = Label.new()
	_callout_meta.add_theme_font_size_override("font_size", 15)
	_callout_meta.add_theme_color_override("font_color", Color(0.92, 0.88, 0.78))
	_callout_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_col.add_child(_callout_meta)

	_callout_status = Label.new()
	_callout_status.add_theme_font_size_override("font_size", 15)
	info_col.add_child(_callout_status)

	_inspect_btn = UiArt.make_button("Inspect Venue", Vector2(210, 96), 20, "", true)
	_inspect_btn.pressed.connect(func() -> void: inspect_venue_requested.emit(_selected_id))
	callout_row.add_child(_inspect_btn)

	_refresh_filter_styles()
	_layout_pins.call_deferred()


func set_career_context(year: int, active_arena_id: String = "") -> void:
	_current_year = year
	_career_active_id = active_arena_id
	if not active_arena_id.is_empty() and HistoricalData.has_amphitheatre(active_arena_id):
		_selected_id = active_arena_id
	_refresh_pins()
	_refresh_callout()


func set_region_filter(region: String) -> void:
	_region_filter = region
	_refresh_filter_styles()
	_refresh_pins()
	# If selected venue is filtered out, select first visible venue
	if _region_filter != "All" and HistoricalData.region_of(_selected_id) != _region_filter:
		var ids := HistoricalData.amphitheatre_ids_in_region(_region_filter)
		if not ids.is_empty():
			_selected_id = ids[0]
	_refresh_callout()


func get_region_filter() -> String:
	return _region_filter


func get_selected_venue_id() -> String:
	return _selected_id


func get_pin_buttons() -> Dictionary:
	return _pin_buttons


func get_visible_pin_ids() -> Array[String]:
	var out: Array[String] = []
	for id in HistoricalData.AMPHITHEATRE_ORDER:
		var b: Button = _pin_buttons.get(id)
		if b != null and b.visible:
			out.append(id)
	return out


func get_inspect_button() -> Button:
	return _inspect_btn


func get_map_canvas() -> Control:
	return _map_canvas


func select_venue(arena_id: String) -> void:
	if not HistoricalData.has_amphitheatre(arena_id):
		return
	_selected_id = arena_id
	_refresh_pins()
	_refresh_callout()
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func project_lat_lon(lat: float, lon: float, map_size: Vector2) -> Vector2:
	var pad_x := 24.0
	var pad_y := 18.0
	var usable_w := maxf(100.0, map_size.x - pad_x * 2.0)
	var usable_h := maxf(100.0, map_size.y - pad_y * 2.0)
	var nx := clampf((lon - LON_MIN) / (LON_MAX - LON_MIN), 0.0, 1.0)
	var ny := clampf(1.0 - (lat - LAT_MIN) / (LAT_MAX - LAT_MIN), 0.0, 1.0)
	return Vector2(pad_x + nx * usable_w, pad_y + ny * usable_h)


func _layout_pins() -> void:
	if _map_canvas == null:
		return
	var sz := _map_canvas.size
	if sz.x < 40.0 or sz.y < 40.0:
		sz = Vector2(1180.0, 360.0)
	for id in HistoricalData.AMPHITHEATRE_ORDER:
		var b: Button = _pin_buttons.get(id)
		if b == null:
			continue
		var ll: Vector2 = VENUE_COORDS.get(id, Vector2(41.89, 12.49))
		var pt := project_lat_lon(ll.x, ll.y, sz)
		if CLUSTER_NUDGE.has(id):
			pt += CLUSTER_NUDGE[id]
		var pin_sz := Vector2(24.0, 24.0) if id == _selected_id else Vector2(18.0, 18.0)
		b.custom_minimum_size = pin_sz
		b.size = pin_sz
		var pos := pt - pin_sz * 0.5
		pos.x = clampf(pos.x, 4.0, maxf(4.0, sz.x - pin_sz.x - 4.0))
		pos.y = clampf(pos.y, 4.0, maxf(4.0, sz.y - pin_sz.y - 4.0))
		b.position = pos
	_map_canvas.queue_redraw()


func _refresh_filter_styles() -> void:
	for reg in _filter_buttons.keys():
		var b: Button = _filter_buttons[reg]
		var active: bool = (str(reg) == _region_filter)
		b.modulate = Color(1.0, 0.88, 0.42) if active else Color(0.78, 0.78, 0.82)


func _refresh_pins() -> void:
	var active_count := 0
	var visible_count := 0
	for id in HistoricalData.AMPHITHEATRE_ORDER:
		var b: Button = _pin_buttons.get(id)
		if b == null:
			continue
		var in_region := (_region_filter == "All" or HistoricalData.region_of(id) == _region_filter)
		b.visible = in_region
		if not in_region:
			continue
		visible_count += 1
		var is_act := is_venue_active_in_year(id, _current_year)
		if is_act:
			active_count += 1
		var is_sel := (id == _selected_id)
		var is_cur := (id == _career_active_id)
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(12)
		if is_sel:
			sb.bg_color = Color(0.24, 0.82, 0.44, 1.0)
			sb.border_color = Color(1.0, 0.96, 0.76, 1.0)
			sb.set_border_width_all(3)
		elif is_cur:
			sb.bg_color = Color(0.98, 0.34, 0.24, 1.0)
			sb.border_color = Color(1.0, 0.92, 0.48, 1.0)
			sb.set_border_width_all(2)
		elif is_act:
			sb.bg_color = Color(0.94, 0.72, 0.22, 0.96)
			sb.border_color = Color(0.28, 0.14, 0.06, 1.0)
			sb.set_border_width_all(2)
		else:
			sb.bg_color = Color(0.46, 0.46, 0.50, 0.86)
			sb.border_color = Color(0.20, 0.20, 0.24, 0.95)
			sb.set_border_width_all(1)
		b.add_theme_stylebox_override("normal", sb)
		var hov := sb.duplicate()
		hov.border_color = Color(1.0, 1.0, 0.82, 1.0)
		hov.set_border_width_all(3)
		b.add_theme_stylebox_override("hover", hov)
		b.add_theme_stylebox_override("focus", hov)
		b.add_theme_stylebox_override("pressed", hov)
	if _legend_label != null:
		_legend_label.text = "Year: %s  ·  Showing %d venues (%d active in %s)  ·  [Gold = Active]  [Grey = Built Later / Inactive]  [Green = Selected]" % [
			format_year(_current_year), visible_count, active_count, format_year(_current_year)]
	_layout_pins()


func _refresh_callout() -> void:
	if _callout_title == null:
		return
	var data := HistoricalData.get_amphitheatre(_selected_id)
	var is_act := is_venue_active_in_year(_selected_id, _current_year)
	var rng := venue_active_range(_selected_id)
	_callout_title.text = "%s  —  %s" % [str(data["name"]), str(data["latin_name"])]
	_callout_meta.text = "%s (%s)  ·  Capacity: %s  ·  Period: %s" % [
		str(data["location"]), str(data["region"]), str(data["capacity"]), str(data["games_period"])]
	if is_act:
		_callout_status.text = "ACTIVE IN %s (built %s)" % [format_year(_current_year), format_year(rng.x)]
		_callout_status.add_theme_color_override("font_color", Color(0.54, 0.92, 0.56))
	elif _current_year < rng.x:
		_callout_status.text = "BUILT LATER — opens %s (not yet standing in %s)" % [format_year(rng.x), format_year(_current_year)]
		_callout_status.add_theme_color_override("font_color", Color(0.84, 0.78, 0.62))
	else:
		_callout_status.text = "INACTIVE IN %s (ended %s)" % [format_year(_current_year), format_year(rng.y)]
		_callout_status.add_theme_color_override("font_color", Color(0.92, 0.56, 0.46))


class _EmpireMapCanvas extends Control:
	var _owner_map: EmpireMapView

	func _init(owner_map: EmpireMapView) -> void:
		_owner_map = owner_map
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _p(lat: float, lon: float) -> Vector2:
		return _owner_map.project_lat_lon(lat, lon, size)

	func _poly(coords: Array) -> PackedVector2Array:
		var arr := PackedVector2Array()
		for pair in coords:
			arr.append(_p(float(pair[0]), float(pair[1])))
		return arr

	func _draw() -> void:
		var sz := size
		if sz.x <= 10.0 or sz.y <= 10.0:
			return
		# Mediterranean Sea backdrop (warm 16-bit cartographic sea blue)
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.11, 0.24, 0.34, 1.0), true)

		# Subtle cartographic graticule
		var grid_col := Color(0.20, 0.36, 0.48, 0.35)
		for lon in [-5, 0, 5, 10, 15, 20]:
			draw_line(_p(LAT_MIN, float(lon)), _p(LAT_MAX, float(lon)), grid_col, 1.0)
		for lat in [35, 40, 45, 50]:
			draw_line(_p(float(lat), LON_MIN), _p(float(lat), LON_MAX), grid_col, 1.0)

		var land := Color(0.76, 0.67, 0.50, 1.0)
		var coast := Color(0.36, 0.25, 0.14, 0.92)

		# Stylized Roman Empire landmass polygons (lat, lon)
		var landmasses := [
			# Iberia + Gaul + Rhine/Danube Europe + Italy + Balkans
			[
				[36.0, -9.0], [43.5, -9.0], [43.3, -1.8], [48.5, -4.5], [51.0, 2.0],
				[52.8, 5.0], [52.8, 22.0], [40.0, 22.0], [40.5, 19.5], [43.5, 16.2],
				[45.6, 13.8], [44.5, 12.3], [41.9, 16.2], [40.0, 18.5], [38.0, 15.8],
				[40.6, 14.2], [42.0, 11.8], [44.4, 8.9], [43.2, 5.4], [42.4, 3.2],
				[38.5, -0.4], [36.0, -5.6],
			],
			# Sicily
			[[38.2, 15.6], [37.9, 12.4], [36.7, 15.1]],
			# Sardinia
			[[41.2, 9.4], [40.9, 8.2], [38.9, 8.4], [39.1, 9.6]],
			# Corsica
			[[43.0, 9.4], [42.5, 8.6], [41.4, 9.1], [41.8, 9.5]],
			# North Africa (Mauretania -> Africa Proconsularis -> Tripolitania)
			[
				[31.0, -9.0], [35.8, -5.5], [36.8, 3.0], [37.2, 10.3], [35.0, 11.1],
				[32.9, 11.6], [32.4, 15.2], [31.0, 19.0], [31.0, 22.0], [31.0, -9.0],
			],
		]
		for poly_coords in landmasses:
			var pts := _poly(poly_coords)
			draw_colored_polygon(pts, land)
			var closed := pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, coast, 2.0)

		# Province labels
		var font := ThemeDB.fallback_font
		var provs := [
			["HISPANIA", 40.3, -4.2],
			["GALLIA", 46.8, 2.2],
			["GERMANIA / DANUBIUS", 49.4, 11.6],
			["ITALIA", 43.2, 11.2],
			["DALMATIA", 44.5, 16.3],
			["AFRICA", 33.4, 6.2],
			["MARE NOSTRUM", 38.6, 5.2],
		]
		for pr in provs:
			var pos := _p(float(pr[1]), float(pr[2]))
			var is_sea := str(pr[0]) == "MARE NOSTRUM"
			var col := Color(0.70, 0.84, 0.94, 0.72) if is_sea else Color(0.30, 0.19, 0.10, 0.82)
			draw_string(font, pos, str(pr[0]), HORIZONTAL_ALIGNMENT_CENTER, -1, 13, col)

		# Selected venue crisp callout tag on the map
		var sel_id := _owner_map.get_selected_venue_id()
		if _owner_map.get_pin_buttons().has(sel_id):
			var sb: Button = _owner_map.get_pin_buttons()[sel_id]
			if sb.visible:
				var d := HistoricalData.get_amphitheatre(sel_id)
				var lbl := str(d["name"])
				var tw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 14.0
				var bx := clampf(sb.position.x + sb.size.x + 6.0, 6.0, maxf(6.0, sz.x - tw - 6.0))
				var by := clampf(sb.position.y - 2.0, 6.0, maxf(6.0, sz.y - 26.0))
				var tag_r := Rect2(bx, by, tw, 22.0)
				draw_rect(tag_r, Color(0.06, 0.04, 0.02, 0.92), true)
				draw_rect(tag_r, Color(0.92, 0.76, 0.34, 0.96), false, 1.5)
				draw_string(font, Vector2(bx + 7.0, by + 16.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.95, 0.78))

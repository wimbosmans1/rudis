class_name SceneHotspotView
extends Control
## Job 44: Reusable 1280x720 clickable Roman scene & hotspot canvas.
##
## Displays an atmospheric Roman architectural scene (using existing Rudis art
## plates + layered architectural framing, or an optional Phase 2 drop-in
## background texture) with spatially placed clickable Button hotspots.
## Every hotspot is a real Button (>= 60 px tall, zero pairwise overlap) so
## touch, mouse, keyboard, controller, and automated tests all work natively.

const SKY_TEX := "res://assets/art/arena/sky.png"
const UPPER_TEX := "res://assets/art/arena/upper.png"
const STANDS_TEX := "res://assets/art/arena/stands.png"
const PODIUM_TEX := "res://assets/art/arena/podium.png"

var scene_kind: String = "entry"
var background_path: String = ""
## Optional pixel-art background; alias for the existing background_path slot.
var background_texture_path: String:
	get:
		return background_path
	set(value):
		background_path = value
		_reload_custom_bg()
		_apply_all_hotspot_styles()
		_layout_image_hotspots()
		queue_redraw()
var scene_title: String = ""
var scene_subtitle: String = ""

var _hotspots: Dictionary = {}  # id -> { button, rect, subtitle, motif, accent }
var _hotspot_order: Array[String] = []
var _custom_bg: Texture2D = null
var _sky_tex: Texture2D = null
var _upper_tex: Texture2D = null
var _stands_tex: Texture2D = null
var _podium_tex: Texture2D = null
var _hovered_id: String = ""
var fitted_scene: bool = false

## Job 52: high-contrast caption plaque colours (dark Roman stone backing).
const PLAQUE_BG := Color(0.05, 0.03, 0.02, 0.94)
const PLAQUE_BORDER := Color(0.86, 0.70, 0.38, 0.95)
const PLAQUE_TEXT := Color(1.0, 0.95, 0.78)
const PLAQUE_FONT := 17
const PLAQUE_H := 28.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	resized.connect(_on_scene_resized)


func _on_scene_resized() -> void:
	_layout_image_hotspots()
	queue_redraw()


## Aspect-preserving cover rectangle. On wide hub canvases, crop a little more
## of the foreground than of the sky so the distant buildings stay intact.
func get_background_rect() -> Rect2:
	var canvas := Vector2(size.x if size.x > 0.0 else 1280.0, size.y if size.y > 0.0 else 720.0)
	if _custom_bg == null:
		return Rect2(Vector2.ZERO, canvas)
	var ts := _custom_bg.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0:
		return Rect2(Vector2.ZERO, canvas)
	if fitted_scene:
		# Sprint 11, as in Armoury v3: show the whole approved composition.
		var fit := minf(canvas.x / ts.x, canvas.y / ts.y)
		var whole := ts * fit
		return Rect2((canvas - whole) * 0.5, whole)
	var factor := maxf(canvas.x / ts.x, canvas.y / ts.y)
	var drawn := ts * factor
	return Rect2((canvas - drawn) * Vector2(0.5, 0.35), drawn)


func get_background_texture() -> Texture2D:
	return _custom_bg


## Rectangle from normalized image edges (left, top, right, bottom).
static func image_bounds(left: float, top: float, right: float, bottom: float) -> Rect2:
	return Rect2(left, top, right - left, bottom - top)


func image_to_local(n: Rect2) -> Rect2:
	var bg := get_background_rect()
	return Rect2(bg.position + n.position * bg.size, n.size * bg.size)


func anchor_hotspot_to_image(id: String, normalized: Rect2) -> void:
	if not _hotspots.has(id):
		return
	_hotspots[id]["image_rect"] = normalized
	_place_image_hotspot(id)
	queue_redraw()


## Sprint 11: bind a button to every approved region of one painted object.
## Captions are drawn separately so text never changes the fitted hit areas.
func show_fitted_hotspot(id: String, scene: String, hotspot: String, subtitle: String = "", label_en: String = "", label_la: String = "") -> void:
	if not _hotspots.has(id):
		return
	var spec: Dictionary = Sprint11Scenes.SCENES[scene]["hotspots"][hotspot]
	var entry: Dictionary = _hotspots[id]
	var btn: Button = entry["button"]
	var rects: Array = spec["rects"]
	entry["fitted_spec"] = spec
	entry["fitted_id"] = hotspot
	entry["fitted_scene"] = scene
	entry["label_en"] = label_en if not label_en.is_empty() else str(spec["en"])
	entry["label_la"] = label_la if not label_la.is_empty() else str(spec["la"])
	entry["subtitle"] = subtitle
	btn.visible = true
	btn.icon = null
	btn.clip_text = true
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_fitted_style(btn)
	var secondary: Array = entry.get("secondary", [])
	while secondary.size() < rects.size() - 1:
		var sb := Button.new()
		sb.name = "Secondary_%s_%d" % [id.replace("/", "_"), secondary.size() + 1]
		sb.clip_text = true
		sb.focus_mode = Control.FOCUS_NONE
		sb.mouse_filter = Control.MOUSE_FILTER_STOP
		sb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		sb.set_meta("secondary_of", id)
		_apply_fitted_style(sb)
		sb.pressed.connect(_forward_secondary.bind(id))
		sb.mouse_entered.connect(_on_hotspot_hover.bind(id, true))
		sb.mouse_exited.connect(_on_hotspot_hover.bind(id, false))
		add_child(sb)
		secondary.append(sb)
	entry["secondary"] = secondary
	if not entry.has("fitted_connected"):
		entry["fitted_connected"] = true
		btn.visibility_changed.connect(_sync_fitted.bind(id))
	btn.text = str(entry["label_la"])
	Terminology.set_bilingual(btn, str(entry["label_la"]), str(entry["label_en"]))
	anchor_hotspot_to_image(id, rects[0])


func _apply_fitted_style(btn: Button) -> void:
	btn.flat = true
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0, 0, 0, 0)
		box.set_content_margin_all(0)
		if state in ["hover", "pressed", "hover_pressed", "focus"]:
			box.bg_color = Color(1.0, 0.85, 0.45, 0.12)
		btn.add_theme_stylebox_override(state, box)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color", "font_outline_color"]:
		btn.add_theme_color_override(color_name, Color(0, 0, 0, 0))
	btn.add_theme_constant_override("outline_size", 0)
	btn.add_theme_font_size_override("font_size", 1)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _forward_secondary(id: String) -> void:
	var btn := get_hotspot_button(id)
	if btn != null and btn.visible and not btn.disabled:
		btn.pressed.emit()


func _sync_fitted(id: String) -> void:
	if not _hotspots.has(id):
		return
	var entry: Dictionary = _hotspots[id]
	var btn: Button = entry["button"]
	if not is_instance_valid(btn):
		return
	var count := 0
	if entry.has("fitted_spec"):
		count = (entry["fitted_spec"]["rects"] as Array).size() - 1
	var secondary: Array = entry.get("secondary", [])
	for i in secondary.size():
		var sb: Button = secondary[i]
		if is_instance_valid(sb):
			sb.visible = btn.visible and i < count
			sb.disabled = btn.disabled
			sb.tooltip_text = btn.tooltip_text


func get_fitted_hotspot_buttons(id: String) -> Array:
	if not _hotspots.has(id):
		return []
	var entry: Dictionary = _hotspots[id]
	var out: Array = [entry["button"]]
	out.append_array(entry.get("secondary", []))
	return out


func get_fitted_hotspot_id(id: String) -> String:
	if not _hotspots.has(id):
		return ""
	return str(_hotspots[id].get("fitted_id", ""))


func update_image_hotspot(id: String, normalized: Rect2, subtitle: String = "", motif: String = "", visible_flag: bool = true) -> void:
	update_hotspot(id, image_to_local(normalized), subtitle, motif, visible_flag)
	anchor_hotspot_to_image(id, normalized)


func _place_image_hotspot(id: String) -> void:
	var entry: Dictionary = _hotspots[id]
	if not entry.has("image_rect"):
		return
	var r := image_to_local(entry["image_rect"])
	var btn: Button = entry["button"]
	entry["rect"] = r
	btn.position = r.position
	btn.custom_minimum_size = r.size
	btn.size = r.size
	if entry.has("fitted_spec"):
		var spec: Dictionary = entry["fitted_spec"]
		var rects: Array = spec["rects"]
		var secondary: Array = entry.get("secondary", [])
		for i in secondary.size():
			var sb: Button = secondary[i]
			var sr := image_to_local(rects[i + 1])
			sb.position = sr.position
			sb.custom_minimum_size = sr.size
			sb.size = sr.size
		_sync_fitted(id)
	_fit_button_text(btn)


func _layout_image_hotspots() -> void:
	for id in _hotspot_order:
		_place_image_hotspot(id)


func _ready() -> void:
	var terms_settings := get_node_or_null("/root/Settings")
	if terms_settings != null and terms_settings.has_signal("terms_changed"):
		terms_settings.terms_changed.connect(func(_l: bool) -> void: queue_redraw())
	_sky_tex = _load_tex(SKY_TEX)
	_upper_tex = _load_tex(UPPER_TEX)
	_stands_tex = _load_tex(STANDS_TEX)
	_podium_tex = _load_tex(PODIUM_TEX)
	_reload_custom_bg()
	_apply_all_hotspot_styles()
	_layout_image_hotspots()
	var fit_settings := get_node_or_null("/root/Settings")
	if fit_settings != null and fit_settings.has_signal("terms_changed"):
		fit_settings.terms_changed.connect(func(_l: bool) -> void: _refit_all_labels.call_deferred())
	queue_redraw()


func _refit_all_labels() -> void:
	for id in _hotspot_order:
		_fit_button_text(_hotspots[id]["button"])


static func _load_tex(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func set_scene(kind: String, bg_path: String = "", title: String = "", subtitle: String = "") -> void:
	scene_kind = kind
	background_path = bg_path
	scene_title = title
	scene_subtitle = subtitle
	_reload_custom_bg()
	_apply_all_hotspot_styles()
	_layout_image_hotspots()
	queue_redraw()


func _apply_all_hotspot_styles() -> void:
	for id in _hotspot_order:
		_apply_hotspot_style(id)


## Over real artwork the hit area stays almost transparent so the landmark
## remains visible; only the outlined action word and a light frame mark it.
func _apply_hotspot_style(id: String) -> void:
	var entry: Dictionary = _hotspots[id]
	var btn: Button = entry["button"]
	if entry.has("fitted_spec"):
		_apply_fitted_style(btn)
		return
	var art := _custom_bg != null
	if entry.has("styled_art") and bool(entry["styled_art"]) == art:
		return
	entry["styled_art"] = art
	if not art:
		UiArt.style_button(btn, bool(entry.get("accent", false)))
		if entry.has("icon_max_width"):
			btn.add_theme_constant_override("icon_max_width", int(entry["icon_max_width"]))
		return
	if not entry.has("icon_max_width") and btn.icon != null:
		entry["icon_max_width"] = btn.get_theme_constant("icon_max_width")
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.05, 0.03, 0.02, 0.0)
		if state == "hover" or state == "pressed" or state == "hover_pressed":
			box.bg_color = Color(1.0, 0.85, 0.45, 0.12)
		box.set_content_margin_all(4.0)
		btn.add_theme_stylebox_override(state, box)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.01, 1.0))
	btn.add_theme_constant_override("outline_size", 6)
	if btn.icon != null:
		# Keep the navigation icon, but smaller so it covers less of the landmark.
		btn.add_theme_constant_override("icon_max_width", 36)


func _reload_custom_bg() -> void:
	_custom_bg = _load_tex(background_path)


## Registers a real Button as a spatial hotspot at exact local scene coordinates.
func register_hotspot(id: String, btn: Button, rect: Rect2, subtitle: String = "", motif: String = "", accent: bool = false) -> void:
	if btn == null:
		return
	if btn.get_parent() != self:
		if btn.get_parent() != null:
			btn.get_parent().remove_child(btn)
		add_child(btn)
	btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	btn.position = rect.position
	btn.custom_minimum_size = rect.size
	btn.size = rect.size
	btn.clip_text = true
	btn.focus_mode = Control.FOCUS_ALL
	UiArt.style_button(btn, accent)
	if not btn.has_meta("hotspot_base_font"):
		btn.set_meta("hotspot_base_font", btn.get_theme_font_size("font_size"))
	_fit_button_text(btn)
	if not btn.has_meta("hotspot_connected"):
		btn.set_meta("hotspot_connected", true)
		btn.mouse_entered.connect(_on_hotspot_hover.bind(id, true))
		btn.mouse_exited.connect(_on_hotspot_hover.bind(id, false))
		btn.focus_entered.connect(_on_hotspot_hover.bind(id, true))
		btn.focus_exited.connect(_on_hotspot_hover.bind(id, false))
	_hotspots[id] = {
		"button": btn,
		"rect": rect,
		"subtitle": subtitle,
		"motif": motif,
		"accent": accent,
	}
	if not _hotspot_order.has(id):
		_hotspot_order.append(id)
	_apply_hotspot_style(id)
	_fit_button_text(btn)
	if not btn.has_meta("hotspot_press_connected"):
		btn.set_meta("hotspot_press_connected", true)
		btn.button_down.connect(queue_redraw)
		btn.button_up.connect(queue_redraw)
	queue_redraw()


func _on_hotspot_hover(id: String, entered: bool) -> void:
	if entered:
		_hovered_id = id
	elif _hovered_id == id:
		_hovered_id = ""
	queue_redraw()


func update_hotspot(id: String, rect: Rect2, subtitle: String = "", motif: String = "", visible_flag: bool = true) -> void:
	if not _hotspots.has(id):
		return
	var entry: Dictionary = _hotspots[id]
	var btn: Button = entry["button"]
	entry.erase("image_rect")
	entry.erase("caption_above")
	entry.erase("caption_min_width")
	entry["rect"] = rect
	if not subtitle.is_empty():
		entry["subtitle"] = subtitle
	if not motif.is_empty():
		entry["motif"] = motif
	btn.position = rect.position
	btn.custom_minimum_size = rect.size
	btn.size = rect.size
	btn.visible = visible_flag
	_fit_button_text(btn)
	queue_redraw()


func set_hotspot_visible(id: String, visible_flag: bool) -> void:
	if not _hotspots.has(id):
		return
	var btn: Button = _hotspots[id]["button"]
	btn.visible = visible_flag
	_sync_fitted(id)
	queue_redraw()


## Detach a former hotspot so its button can be used as a standalone control.
func unregister_hotspot(id: String) -> void:
	if not _hotspots.has(id):
		return
	var btn: Button = _hotspots[id]["button"]
	if btn.get_parent() == self:
		remove_child(btn)
	_hotspots.erase(id)
	_hotspot_order.erase(id)
	queue_redraw()


func set_hotspot_subtitle(id: String, subtitle: String) -> void:
	if not _hotspots.has(id):
		return
	_hotspots[id]["subtitle"] = subtitle
	queue_redraw()


func get_hotspot_button(id: String) -> Button:
	if not _hotspots.has(id):
		return null
	return _hotspots[id]["button"] as Button


func get_hotspot_ids() -> Array[String]:
	return _hotspot_order.duplicate()


## Returns { id: Rect2 } in global viewport coordinates for all currently visible hotspots.
func get_visible_hotspot_rects() -> Dictionary:
	var out := {}
	for id in _hotspot_order:
		var btn: Button = _hotspots[id]["button"]
		if btn != null and btn.visible:
			out[id] = btn.get_global_rect()
	return out


func _draw() -> void:
	var w := size.x if size.x > 0.0 else 1280.0
	var h := size.y if size.y > 0.0 else 720.0
	var full := Rect2(Vector2.ZERO, Vector2(w, h))

	if _custom_bg != null:
		if fitted_scene:
			draw_rect(full, Color(0.04, 0.025, 0.015, 1.0))
		draw_texture_rect(_custom_bg, get_background_rect(), false)
	else:
		_draw_architectural_backdrop(w, h)

	# Draw diegetic Roman object silhouettes & frames around each visible hotspot.
	var font := ThemeDB.fallback_font
	for id in _hotspot_order:
		var entry: Dictionary = _hotspots[id]
		var btn: Button = entry["button"]
		if btn == null or not btn.visible:
			continue
		_fit_button_text(btn)  # Job 52: keep long / translated labels unclipped.
		var r := Rect2(btn.position, btn.size)
		var hovered := (_hovered_id == id) or btn.has_focus()
		if entry.has("fitted_spec"):
			_sync_fitted(id)
			if hovered or btn.is_pressed():
				for hb in get_fitted_hotspot_buttons(id):
					var b := hb as Button
					if b.visible:
						draw_rect(Rect2(b.position, b.size), Color(1.0, 0.86, 0.48, 0.85), false, 2.0)
			continue
		var accent := bool(entry.get("accent", false))
		if _custom_bg != null:
			var active := hovered or btn.is_pressed()
			if active:
				draw_rect(r.grow(1.0), Color(0.06, 0.03, 0.02, 0.65), false, 5.0)
				draw_rect(r.grow(1.0), Color(1.0, 0.86, 0.42, 1.0), false, 3.0)
			else:
				draw_rect(r, Color(1.0, 0.94, 0.76, 0.45 if accent else 0.36), false, 1.0)
			continue
		_draw_hotspot_motif(str(entry.get("motif", "")), r, hovered, accent)

		# Subtle diegetic glow/frame around the plaque.
		var frame_col := Color(1.0, 0.88, 0.48, 0.95) if hovered else (
			Color(0.92, 0.62, 0.34, 0.72) if accent else Color(0.70, 0.56, 0.34, 0.55))
		draw_rect(r.grow(3.0), Color(0.06, 0.03, 0.02, 0.55))
		draw_rect(r.grow(3.0), frame_col, false, 3.0 if hovered else 2.0)

	# Job 52: caption plaques are drawn LAST, on top of every motif, so the
	# motif of a hotspot below can never cover the words of the one above.
	for id in _hotspot_order:
		var entry2: Dictionary = _hotspots[id]
		var btn2: Button = entry2["button"]
		if btn2 == null or not btn2.visible:
			continue
		if entry2.has("fitted_spec"):
			_draw_fitted_caption(id)
			continue
		var sub := Terminology.display(str(entry2.get("subtitle", "")))
		if sub.is_empty():
			continue
		var pill := _plaque_rect(id)
		draw_rect(pill.grow(2.0), Color(0.0, 0.0, 0.0, 0.55))
		draw_rect(pill, PLAQUE_BG)
		draw_rect(pill, PLAQUE_BORDER, false, 2.0)
		var fs := _fit_font_size(font, sub, pill.size.x - 10.0, PLAQUE_FONT, 12)
		var base_y := pill.position.y + (pill.size.y + font.get_ascent(fs) - font.get_descent(fs)) * 0.5
		draw_string_outline(font, Vector2(pill.position.x + 5.0, base_y), sub,
			HORIZONTAL_ALIGNMENT_CENTER, pill.size.x - 10.0, fs, 4, Color(0.0, 0.0, 0.0, 0.95))
		draw_string(font, Vector2(pill.position.x + 5.0, base_y), sub,
			HORIZONTAL_ALIGNMENT_CENTER, pill.size.x - 10.0, fs, PLAQUE_TEXT)

	if not scene_subtitle.is_empty():
		# Job 52: full-width bar and fitted text so the hint is never cut off.
		var hint := Terminology.display(scene_subtitle)
		var bar := Rect2(8.0, h - 34.0, w - 16.0, 28.0)
		draw_rect(bar, Color(0.04, 0.02, 0.02, 0.88))
		var hfs := _fit_font_size(font, hint, bar.size.x - 16.0, 16, 11)
		draw_string(font, Vector2(bar.position.x + 8.0, bar.position.y + 20.0), hint,
			HORIZONTAL_ALIGNMENT_CENTER, bar.size.x - 16.0, hfs, Color(0.97, 0.91, 0.74))


func _draw_architectural_backdrop(w: float, h: float) -> void:
	var full := Rect2(Vector2.ZERO, Vector2(w, h))
	# Base warm Roman sky & stone wash from existing arena layers.
	var sky_tint := Color(0.88, 0.80, 0.70, 1.0)
	var ground_col := Color(0.58, 0.46, 0.30, 1.0)
	var wall_col := Color(0.42, 0.33, 0.24, 1.0)
	var trim_col := Color(0.68, 0.55, 0.38, 1.0)
	match scene_kind:
		"entry":
			sky_tint = Color(0.96, 0.88, 0.76, 1.0)
			ground_col = Color(0.54, 0.44, 0.32, 1.0)
			wall_col = Color(0.46, 0.36, 0.26, 1.0)
		"ludus":
			sky_tint = Color(0.92, 0.84, 0.70, 1.0)
			ground_col = Color(0.66, 0.54, 0.36, 1.0)  # sunlit Capua training sand
			wall_col = Color(0.48, 0.35, 0.24, 1.0)    # terracotta & tuff courtyard wall
		"lanista":
			sky_tint = Color(0.84, 0.76, 0.66, 1.0)
			ground_col = Color(0.50, 0.41, 0.30, 1.0)  # paved peristyle yard
			wall_col = Color(0.38, 0.28, 0.20, 1.0)    # timber colonnade & office
		"curia":
			sky_tint = Color(0.78, 0.72, 0.74, 1.0)
			ground_col = Color(0.44, 0.38, 0.36, 1.0)  # veined marble floor
			wall_col = Color(0.34, 0.24, 0.26, 1.0)    # crimson & marble Curia colonnade
			trim_col = Color(0.82, 0.68, 0.38, 1.0)

	draw_rect(full, Color(0.14, 0.10, 0.08, 1.0))
	if _sky_tex != null:
		draw_texture_rect(_sky_tex, Rect2(0, 0, w, h * 0.65), false, sky_tint)
	if _upper_tex != null:
		draw_texture_rect(_upper_tex, Rect2(0, 0, w, h * 0.72), false, sky_tint * Color(0.92, 0.88, 0.84, 0.85))
	if scene_kind == "entry" and _stands_tex != null:
		draw_texture_rect(_stands_tex, Rect2(0, h * 0.10, w, h * 0.68), false, Color(0.75, 0.68, 0.60, 0.55))

	# Midground Roman wall / arcade across the courtyard.
	var horizon := h * 0.50
	draw_rect(Rect2(0, horizon - 110.0, w, 120.0), wall_col)
	draw_rect(Rect2(0, horizon - 114.0, w, 10.0), trim_col)
	# Repeating Roman arches along the back wall.
	var arch_count := 7
	var arch_step := w / float(arch_count)
	for i in arch_count:
		var ax := float(i) * arch_step + arch_step * 0.20
		var aw := arch_step * 0.60
		var ah := 82.0
		var arch_dark := Color(0.12, 0.08, 0.06, 0.72) if scene_kind != "curia" else Color(0.22, 0.10, 0.12, 0.78)
		draw_rect(Rect2(ax, horizon - ah + 14.0, aw, ah - 14.0), arch_dark)
		draw_circle(Vector2(ax + aw * 0.5, horizon - ah + 16.0), aw * 0.5, arch_dark)
		draw_rect(Rect2(ax - 6.0, horizon - ah - 6.0, aw + 12.0, 6.0), trim_col)

	# Courtyard / Forum / Curia floor plane with perspective paving lines.
	draw_rect(Rect2(0, horizon, w, h - horizon), ground_col)
	draw_line(Vector2(0, horizon), Vector2(w, horizon), trim_col, 4.0)
	for row in 4:
		var py := horizon + 44.0 + float(row) * 68.0
		draw_line(Vector2(0, py), Vector2(w, py), Color(0.22, 0.16, 0.12, 0.26), 2.0)
	for col in 9:
		var bx := float(col) * (w / 8.0)
		var tx := w * 0.5 + (bx - w * 0.5) * 0.48
		draw_line(Vector2(tx, horizon), Vector2(bx, h), Color(0.22, 0.16, 0.12, 0.22), 2.0)

	# Soft vignette framing for crisp readability of Roman plaques on iPhone.
	draw_rect(Rect2(0, 0, w, 46.0), Color(0.05, 0.03, 0.02, 0.35))
	draw_rect(Rect2(0, h - 38.0, w, 38.0), Color(0.05, 0.03, 0.02, 0.38))


func _draw_hotspot_motif(motif: String, r: Rect2, hovered: bool, accent: bool) -> void:
	var cx := r.position.x + r.size.x * 0.5
	var top := r.position.y - 8.0
	var stone := Color(0.76, 0.66, 0.50, 0.92) if hovered else Color(0.62, 0.52, 0.38, 0.85)
	var wood := Color(0.56, 0.36, 0.20, 0.95) if hovered else Color(0.42, 0.26, 0.14, 0.88)
	var gold := Color(0.98, 0.84, 0.42, 0.96) if hovered or accent else Color(0.80, 0.66, 0.36, 0.85)
	match motif:
		"arch", "gate":
			# Stone Roman archway / iron arena gate above the plaque.
			draw_rect(Rect2(cx - 56, top - 44, 16, 44), stone)
			draw_rect(Rect2(cx + 40, top - 44, 16, 44), stone)
			draw_rect(Rect2(cx - 60, top - 52, 120, 12), stone)
			draw_rect(Rect2(cx - 40, top - 40, 80, 40), Color(0.10, 0.06, 0.05, 0.82))
			for bx in [-24, -8, 8, 24]:
				draw_line(Vector2(cx + bx, top - 40), Vector2(cx + bx, top), Color(0.32, 0.28, 0.26, 0.9), 3.0)
		"notice", "edictum":
			# Red-ochre painted wall edictum / recruitment notice.
			draw_rect(Rect2(cx - 44, top - 40, 88, 38), Color(0.92, 0.85, 0.68, 0.92))
			draw_rect(Rect2(cx - 44, top - 40, 88, 38), Color(0.56, 0.18, 0.10, 0.95), false, 3.0)
			draw_line(Vector2(cx - 32, top - 28), Vector2(cx + 32, top - 28), Color(0.58, 0.14, 0.08), 3.0)
			draw_line(Vector2(cx - 26, top - 16), Vector2(cx + 26, top - 16), Color(0.42, 0.18, 0.12), 2.0)
		"tablets", "munus":
			# Roman wax-tablet archive / diptych.
			draw_rect(Rect2(cx - 42, top - 36, 38, 34), wood)
			draw_rect(Rect2(cx + 4, top - 36, 38, 34), wood)
			draw_rect(Rect2(cx - 36, top - 30, 26, 22), Color(0.24, 0.18, 0.12, 0.95))
			draw_rect(Rect2(cx + 10, top - 30, 26, 22), Color(0.24, 0.18, 0.12, 0.95))
		"column", "milestone":
			# Roman marble column / milestone marker.
			draw_rect(Rect2(cx - 18, top - 44, 36, 44), stone)
			draw_rect(Rect2(cx - 24, top - 50, 48, 8), gold)
			draw_rect(Rect2(cx - 22, top - 6, 44, 6), stone)
		"lyre":
			# Roman bronze lyre.
			draw_rect(Rect2(cx - 18, top - 16, 36, 14), gold)
			draw_line(Vector2(cx - 14, top - 16), Vector2(cx - 18, top - 40), gold, 4.0)
			draw_line(Vector2(cx + 14, top - 16), Vector2(cx + 18, top - 40), gold, 4.0)
			draw_line(Vector2(cx - 20, top - 40), Vector2(cx + 20, top - 40), gold, 4.0)
		"palus":
			# Wooden palus training post planted in the sand.
			draw_rect(Rect2(cx - 9, top - 48, 18, 48), wood)
			draw_line(Vector2(cx - 28, top - 32), Vector2(cx + 28, top - 32), wood, 5.0)
			draw_rect(Rect2(cx - 22, top - 6, 44, 6), Color(0.74, 0.62, 0.40, 0.9))
		"armoury", "imperial_stand":
			# Timber armour rack with helmet & shield silhouette.
			draw_rect(Rect2(cx - 38, top - 42, 76, 8), wood)
			draw_rect(Rect2(cx - 34, top - 42, 8, 42), wood)
			draw_rect(Rect2(cx + 26, top - 42, 8, 42), wood)
			draw_circle(Vector2(cx - 10, top - 22), 12, gold)
			draw_rect(Rect2(cx + 6, top - 30, 16, 24), Color(0.66, 0.22, 0.16, 0.92))
		"hospital":
			# Infirmary arched doorway with mortar/bowl sign.
			draw_rect(Rect2(cx - 28, top - 44, 56, 44), stone)
			draw_rect(Rect2(cx - 16, top - 34, 32, 34), Color(0.18, 0.24, 0.18, 0.92))
			draw_rect(Rect2(cx - 4, top - 26, 8, 18), Color(0.86, 0.92, 0.80, 0.92))
			draw_rect(Rect2(cx - 9, top - 21, 18, 8), Color(0.86, 0.92, 0.80, 0.92))
		"cella", "roster":
			# Barracks door / yard roster banner.
			draw_rect(Rect2(cx - 34, top - 42, 68, 42), stone)
			draw_rect(Rect2(cx - 20, top - 34, 40, 34), wood)
			draw_line(Vector2(cx, top - 34), Vector2(cx, top), Color(0.20, 0.12, 0.08), 3.0)
		"desk", "treasury":
			# Lanista's desk / bronze treasury chest.
			draw_rect(Rect2(cx - 36, top - 32, 72, 32), wood)
			draw_rect(Rect2(cx - 38, top - 34, 76, 8), gold)
			draw_rect(Rect2(cx - 6, top - 22, 12, 10), gold)
		"balcony":
			# Senate balcony / pulvinar marble balustrade.
			draw_rect(Rect2(cx - 46, top - 36, 92, 10), Color(0.66, 0.16, 0.18, 0.95))
			draw_rect(Rect2(cx - 48, top - 26, 96, 26), stone)
			for px in [-32, -16, 0, 16, 32]:
				draw_rect(Rect2(cx + px - 3, top - 24, 6, 22), gold)


## Job 45: subtitle of a hotspot as the player currently reads it.
func get_hotspot_subtitle(id: String) -> String:
	if not _hotspots.has(id):
		return ""
	return Terminology.display(str(_hotspots[id]["subtitle"]))


func get_scene_subtitle() -> String:
	return Terminology.display(scene_subtitle)


## Job 52: largest font size (<= start) at which text fits max_w, down to min_size.
static func _fit_font_size(font: Font, text: String, max_w: float, start: int, min_size: int) -> int:
	var fs := start
	while fs > min_size and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
		fs -= 1
	return fs


## Job 52: shrink a hotspot button's label so the whole action word stays visible
## (e.g. the Emperor's "ASSEMBLE GAMES CARD (SENATE)" no longer ends in "...").
func _fit_button_text(btn: Button) -> void:
	if btn == null:
		return
	for id in _hotspot_order:
		var e: Dictionary = _hotspots[id]
		if e.has("fitted_spec") and e["button"] == btn:
			btn.autowrap_mode = TextServer.AUTOWRAP_OFF
			if btn.get_theme_font_size("font_size") != 1:
				btn.add_theme_font_size_override("font_size", 1)
			return
	var base := int(btn.get_meta("hotspot_base_font", btn.get_theme_font_size("font_size")))
	var font := btn.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	var avail := btn.size.x - 24.0
	if btn.icon != null:
		var icon_w := float(btn.get_theme_constant("icon_max_width"))
		if icon_w <= 0.0:
			icon_w = btn.icon.get_width()
		avail -= icon_w + float(btn.get_theme_constant("h_separation"))
	var fs := _fit_font_size(font, btn.text, maxf(avail, 20.0), base, 12)
	var wrap := false
	if _custom_bg != null and fs < mini(base, 16) and btn.icon == null and btn.text.contains(" ") and btn.size.y >= 60.0:
		# Narrow landmarks: use two or three readable lines without changing the label.
		for candidate in range(mini(base, 18), fs, -1):
			var lines := _wrapped_lines(font, btn.text, maxf(avail, 20.0), candidate)
			var fits := lines.size() <= 3 and lines.size() * font.get_height(candidate) <= btn.size.y - 8.0
			for line in lines:
				if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, candidate).x > maxf(avail, 20.0):
					fits = false
			if fits:
				fs = candidate
				wrap = true
				break
	var mode := TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	if btn.autowrap_mode != mode:
		btn.autowrap_mode = mode
	if btn.get_theme_font_size("font_size") != fs:
		btn.add_theme_font_size_override("font_size", fs)
	if not btn.has_meta("hotspot_fit_connected"):
		btn.set_meta("hotspot_fit_connected", true)
		btn.resized.connect(_fit_button_text.bind(btn))


static func _wrapped_lines(font: Font, text: String, max_w: float, fs: int) -> Array[String]:
	var lines: Array[String] = []
	var current := ""
	for word in text.split(" ", false):
		var trial := word if current.is_empty() else current + " " + word
		if not current.is_empty() and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
			lines.append(current)
			current = word
		else:
			current = trial
	if not current.is_empty():
		lines.append(current)
	return lines


## Optional caption placement for narrow landmarks in pixel-art scenes.
func configure_art_caption(id: String, above: bool = false, min_width: float = 0.0) -> void:
	if _hotspots.has(id):
		_hotspots[id]["caption_above"] = above
		_hotspots[id]["caption_min_width"] = min_width
		queue_redraw()


## Job 52: caption plaque rect of a hotspot in local scene coordinates.
func _fitted_caption_lines(id: String) -> Array[String]:
	var entry: Dictionary = _hotspots[id]
	var lines: Array[String] = []
	lines.append(str(entry["label_la"]) if Terminology.use_latin() else str(entry["label_en"]))
	var sub := Terminology.display(str(entry.get("subtitle", "")))
	if not sub.is_empty():
		lines.append(sub)
	return lines


func _fitted_plaque_rect(id: String) -> Rect2:
	var entry: Dictionary = _hotspots[id]
	var img := get_background_rect()
	var scale_f := clampf(img.size.x / 1280.0, 0.72, 1.25)
	var font := ThemeDB.fallback_font
	var lines := _fitted_caption_lines(id)
	var fs := maxi(12, int(round(17.0 * scale_f)))
	var sub_fs := maxi(11, fs - 3)
	var width := 0.0
	for i in lines.size():
		width = maxf(width, font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs if i == 0 else sub_fs).x)
	width = minf(width + 16.0, minf(img.size.x, 250.0 * scale_f))
	var height := (46.0 if lines.size() > 1 else 28.0) * scale_f
	var c: Vector2 = entry["fitted_spec"]["caption"]
	var centre := img.position + c / Vector2(480, 270) * img.size
	var pos := centre - Vector2(width, height) * 0.5
	pos.x = clampf(pos.x, img.position.x + 2.0, maxf(img.position.x + 2.0, img.end.x - width - 2.0))
	var bottom := img.end.y - 2.0
	if not scene_subtitle.is_empty():
		bottom = minf(bottom, size.y - 36.0)
	pos.y = clampf(pos.y, img.position.y + 2.0, maxf(img.position.y + 2.0, bottom - height))
	return Rect2(pos, Vector2(width, height))


func _draw_fitted_caption(id: String) -> void:
	var entry: Dictionary = _hotspots[id]
	var btn: Button = entry["button"]
	var pill := _fitted_plaque_rect(id)
	var lines := _fitted_caption_lines(id)
	var font := ThemeDB.fallback_font
	var img := get_background_rect()
	var scale_f := clampf(img.size.x / 1280.0, 0.72, 1.25)
	var active := _hovered_id == id or btn.has_focus()
	draw_rect(pill.grow(2.0), Color(0.0, 0.0, 0.0, 0.55))
	draw_rect(pill, PLAQUE_BG)
	draw_rect(pill, Color(1.0, 0.92, 0.45) if active else PLAQUE_BORDER, false, 2.0 if active else 1.0)
	var line_h := pill.size.y / float(lines.size())
	for i in lines.size():
		var start := maxi(12, int(round(17.0 * scale_f))) - (0 if i == 0 else 3)
		var fs := _fit_font_size(font, lines[i], pill.size.x - 10.0, start, 10)
		var base_y := pill.position.y + line_h * float(i) + (line_h + font.get_ascent(fs) - font.get_descent(fs)) * 0.5
		var col := PLAQUE_TEXT if not btn.disabled else Color(0.72, 0.68, 0.60)
		draw_string(font, Vector2(pill.position.x + 5.0, base_y), lines[i],
			HORIZONTAL_ALIGNMENT_CENTER, pill.size.x - 10.0, fs, col)


func _plaque_rect(id: String) -> Rect2:
	var entry: Dictionary = _hotspots[id]
	if entry.has("fitted_spec"):
		return _fitted_plaque_rect(id)
	var btn: Button = entry["button"]
	var r := Rect2(btn.position, btn.size)
	var pill := Rect2(r.position.x + 4.0, r.end.y + 5.0, r.size.x - 8.0, PLAQUE_H)
	if _custom_bg != null:
		var min_w := float(entry.get("caption_min_width", 0.0))
		if min_w > pill.size.x:
			pill.size.x = min_w
			pill.position.x = r.position.x
		if bool(entry.get("caption_above", false)):
			pill.position.y = r.position.y - PLAQUE_H - 5.0
		var w := size.x if size.x > 0.0 else 1280.0
		var h := size.y if size.y > 0.0 else 720.0
		pill.position.x = clampf(pill.position.x, 3.0, maxf(3.0, w - pill.size.x - 3.0))
		var bottom := h - (36.0 if not scene_subtitle.is_empty() else 3.0)
		pill.position.y = clampf(pill.position.y, 3.0, maxf(3.0, bottom - PLAQUE_H))
	return pill


## Job 52: caption plaque rects { id: Rect2 } in global coordinates (visible only).
func get_visible_plaque_rects() -> Dictionary:
	var out := {}
	for id in _hotspot_order:
		var btn: Button = _hotspots[id]["button"]
		if btn != null and btn.visible and not Terminology.display(str(_hotspots[id]["subtitle"])).is_empty():
			var pr := _plaque_rect(id)
			out[id] = Rect2(pr.position + get_global_rect().position, pr.size)
	return out


## Job 52: backing alpha of the caption plaques (readability contract).
func get_plaque_backing_alpha() -> float:
	return PLAQUE_BG.a


## Job 52: true when the hotspot button label fits inside the button at its
## current (auto-fitted) font size, i.e. nothing is clipped with "...".
func hotspot_label_fits(id: String) -> bool:
	if not _hotspots.has(id):
		return false
	if _hotspots[id].has("fitted_spec"):
		return _fitted_caption_fits(id)
	var btn: Button = _hotspots[id]["button"]
	var font := btn.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	var avail := btn.size.x - 24.0
	if btn.icon != null:
		var icon_w := float(btn.get_theme_constant("icon_max_width"))
		if icon_w <= 0.0:
			icon_w = btn.icon.get_width()
		avail -= icon_w + float(btn.get_theme_constant("h_separation"))
	var fs := btn.get_theme_font_size("font_size")
	if btn.autowrap_mode != TextServer.AUTOWRAP_OFF:
		var lines := _wrapped_lines(font, btn.text, maxf(avail, 20.0), fs)
		for line in lines:
			if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > maxf(avail, 20.0) + 0.5:
				return false
		return lines.size() * font.get_height(fs) <= btn.size.y
	return font.get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= maxf(avail, 20.0) + 0.5


## Job 52: true when the caption plaque text fits inside its plaque.
func hotspot_plaque_fits(id: String) -> bool:
	if not _hotspots.has(id):
		return false
	if _hotspots[id].has("fitted_spec"):
		return _fitted_caption_fits(id)
	var sub := Terminology.display(str(_hotspots[id]["subtitle"]))
	var pill := _plaque_rect(id)
	var font := ThemeDB.fallback_font
	var fs := _fit_font_size(font, sub, pill.size.x - 10.0, PLAQUE_FONT, 12)
	return font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= pill.size.x - 10.0 + 0.5


func _fitted_caption_fits(id: String) -> bool:
	var pill := _fitted_plaque_rect(id)
	var font := ThemeDB.fallback_font
	var scale_f := clampf(get_background_rect().size.x / 1280.0, 0.72, 1.25)
	var lines := _fitted_caption_lines(id)
	for i in lines.size():
		var start := maxi(12, int(round(17.0 * scale_f))) - (0 if i == 0 else 3)
		var fs := _fit_font_size(font, lines[i], pill.size.x - 10.0, start, 10)
		if font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > pill.size.x - 10.0 + 0.5:
			return false
	return true

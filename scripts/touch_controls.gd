extends CanvasLayer
## Big on-screen buttons for phones and tablets (for example an iPhone).
##
## They only appear on devices with a touch screen. The buttons always sit
## OUTSIDE the arena, so your thumbs never cover the fight. There are two
## layouts, and the game picks the one that leaves the bigger arena:
##
## The right thumb gets four separate buttons in a square, plus ROLL under
## it across both columns:
##
##   [BLOCK HIGH] [HIGH]
##   [BLOCK LOW]  [LOW]
##   [    ROLL     ]
##
## BLOCK HIGH holds a high block, BLOCK LOW holds a low block; HIGH and LOW
## attack. (These block buttons press their own actions, block_high and
## block_low, which have no key.)
##
## Phone sideways (landscape): the buttons go in the dark edges left and
## right of the arena, and the arena uses (almost) the full screen height.
## The right edge is two buttons wide, so the arena is moved to the left and
## the left edge (with < and >) is narrower than the right one:
##
##   +----+--------------------------+-------------+
##   |[<] |                          |[BLK HI][HI] |
##   |    |      the arena (fight)   |[BLK LO][LO] |
##   |[>] |                          |[   ROLL   ] |
##   +----+--------------------------+-------------+
##
## Phone upright (portrait) and iPad: the buttons get a strip under the arena:
##
##   +--------------------------------------+
##   |            the arena (fight)         |
##   +--------------------------------------+
##   | [<] [>]          [BLOCK HIGH] [HIGH] |
##   |                  [BLOCK LOW]  [LOW]  |
##   |                  [      ROLL       ] |
##
## Each button "presses" the same input action as the keyboard (see the Input
## Map), so the player controller does not need to know whether you use keys
## or a finger. TouchScreenButton supports several fingers at once, so you
## can walk and attack at the same time.

## Button sizes in "points". A point is the unit iPhones use for sizes:
## Apple advises at least 44 points for anything you tap; these buttons are
## about twice that, so they are easy to hit with a thumb without looking.
const BUTTON_HEIGHT_PT := 84.0
const MOVE_WIDTH_PT := 104.0     ## Width of the < and > buttons.
const ACTION_WIDTH_PT := 92.0    ## Width of HIGH, LOW, BLOCK and ROLL.
const GAP_PT := 12.0             ## Space between two buttons.
const CLUSTER_GAP_PT := 28.0     ## Minimum space between the two thumb groups.
const EDGE_PT := 12.0            ## Space to the left / right / top of the strip.
const BOTTOM_PT := 18.0          ## Space at the bottom (the iPhone "home bar").
## The button strip never takes more than this part of the screen height.
const MAX_STRIP_SHARE := 0.42

## Side layout (phone sideways). Sizes in points.
const SIDE_EDGE_PT := 10.0       ## Space between a button and the screen edge.
const SIDE_INNER_PT := 8.0       ## Space between a button and the arena.
const SIDE_TOP_PT := 8.0         ## Space above the top button.
const SIDE_BOTTOM_PT := 12.0     ## Space below the bottom button (home bar).
const SIDE_GAP_PT := 12.0        ## Preferred space between two buttons...
const SIDE_MIN_GAP_PT := 6.0     ## ...made smaller (to this) on short screens.
const SIDE_MIN_WIDTH_PT := 76.0  ## The side buttons are at least this wide...
const SIDE_MAX_WIDTH_PT := 120.0 ## ...and at most this wide.
const SIDE_MAX_HEIGHT_PT := 110.0 ## HIGH / LOW / BLOCK / ROLL at most this tall.
## Buttons should be at least this big (Apple's minimum is 44 points).
const MIN_BUTTON_PT := 60.0

## The size of the arena drawing (the game's "virtual screen").
const ARENA_SIZE := Vector2(1280, 720)

const MOVE_ACTIONS := ["move_left", "move_right"]
## The square, in reading order, then ROLL under it.
const ACTION_BUTTONS := [
	{"action": "block_high", "text": "BLOCK\nHIGH"},
	{"action": "attack_high", "text": "HIGH"},
	{"action": "block_low", "text": "BLOCK\nLOW"},
	{"action": "attack_low", "text": "LOW"},
	{"action": "dodge", "text": "ROLL"},
]
## Where each action button sits in the square: [column, row].
const SQUARE_SPOTS := {
	"block_high": Vector2i(0, 0),
	"attack_high": Vector2i(1, 0),
	"block_low": Vector2i(0, 1),
	"attack_low": Vector2i(1, 1),
}

const IDLE_COLOR := Color(1, 1, 1, 0.16)
const PRESSED_COLOR := Color(1.0, 0.85, 0.4, 0.55)
const BORDER_COLOR := Color(1, 1, 1, 0.55)

## Tests can switch this on to get the phone layout on a PC.
var force_touch := false

## action name -> the TouchScreenButton for it
var buttons := {}
## The area of the screen the arena is drawn in (set by update_layout()).
var arena_rect := Rect2(Vector2.ZERO, ARENA_SIZE)
## The player's fighter, for the signature cooldown shading (set by configure_for_fighter).
var _fighter: Node = null


func _ready() -> void:
	layer = 5
	for action in MOVE_ACTIONS:
		_add_button(action, "")
	for info in ACTION_BUTTONS:
		_add_button(info["action"], info["text"])
	visible = false  # main.gd shows the buttons during a fight


func _process(_delta: float) -> void:
	if _fighter == null or not is_instance_valid(_fighter):
		return
	var cooling: bool = float(_fighter.signature_cooldown_left()) > 0.0
	for slot in buttons:
		var button: TouchScreenButton = buttons[slot]
		var face: ButtonFace = button.get_child(0)
		var want: bool = cooling and button.action == "signature"
		if face.cooling != want:
			face.cooling = want
			face.queue_redraw()


## True on phones / tablets, false on a normal PC.
func is_wanted() -> bool:
	return force_touch or DisplayServer.is_touchscreen_available()


## Works out where the arena and every button go for the current screen
## size, moves the buttons there and returns the arena area.
## main.gd calls this at the start and whenever the screen turns or resizes.
func update_layout() -> Rect2:
	if not is_wanted():
		arena_rect = Rect2(Vector2.ZERO, ARENA_SIZE)
		return arena_rect
	var view := get_viewport().get_visible_rect().size
	var layout := compute_layout(view, _pixels_per_point(view))
	arena_rect = layout["arena"]
	for action in buttons:
		_place_button(buttons[action], layout["buttons"][action])
	return arena_rect


## The layout maths, separate so the automatic test can try many screens.
## view: screen size in game pixels. px_per_pt: game pixels per iPhone point.
## Tries both layouts and keeps the one with the bigger arena (as long as its
## buttons are still big enough).
## Returns {"arena": Rect2, "buttons": {action name: Rect2}, "columns": int,
## "mode": "side" or "strip"}.
static func compute_layout(view: Vector2, px_per_pt: float) -> Dictionary:
	var strip := _strip_layout(view, px_per_pt)
	var side := _side_layout(view, px_per_pt)
	if not side.is_empty() and side["arena"].get_area() > strip["arena"].get_area():
		return side
	return strip


## Phone sideways: < and > on the left, the square of BLOCK HIGH / HIGH /
## BLOCK LOW / LOW with ROLL under it on the right, the arena in between at
## (almost) full height. The arena is moved left so the left edge only needs
## room for one button and the right edge can hold two columns.
## Returns {} if the buttons would get too small on this screen.
static func _side_layout(view: Vector2, px_per_pt: float) -> Dictionary:
	var normal := _side_layout_with(view, px_per_pt, SIDE_EDGE_PT, SIDE_INNER_PT, false)
	if normal.is_empty() or normal["arena"].size.y >= 0.9 * view.y:
		return normal
	# Narrow screens (for example an iPhone SE sideways): with the normal
	# spacing the arena would drop below 90% of the screen height. Try again
	# with smaller spaces around the buttons, so the buttons stay 60 pt.
	var compact := _side_layout_with(view, px_per_pt, SIDE_COMPACT_EDGE_PT, SIDE_COMPACT_INNER_PT, true)
	if not compact.is_empty() and compact["arena"].get_area() > normal["arena"].get_area():
		return compact
	return normal


## Smaller spaces used only on narrow screens (see _side_layout).
const SIDE_COMPACT_EDGE_PT := 6.0
const SIDE_COMPACT_INNER_PT := 4.0


static func _side_layout_with(view: Vector2, px_per_pt: float, edge_pt: float, inner_pt: float,
		compact: bool) -> Dictionary:
	var u := px_per_pt
	var view_pt := view / u
	# Height of the three rows on the right, with smaller gaps if needed.
	var free_pt := view_pt.y - SIDE_TOP_PT - SIDE_BOTTOM_PT
	var gap_pt := SIDE_GAP_PT
	if compact or (free_pt - 2.0 * gap_pt) / 3.0 < MIN_BUTTON_PT:
		gap_pt = maxf(SIDE_MIN_GAP_PT, (free_pt - 3.0 * MIN_BUTTON_PT) / 2.0) if not compact else SIDE_MIN_GAP_PT
	var action_h_pt := minf(SIDE_MAX_HEIGHT_PT, (free_pt - 2.0 * gap_pt) / 3.0)
	if action_h_pt < MIN_BUTTON_PT:
		return {}
	var col_gap_pt := SIDE_MIN_GAP_PT if compact else minf(SIDE_GAP_PT, maxf(SIDE_MIN_GAP_PT, gap_pt))
	# Narrowest edges that still fit 60 pt buttons.
	var left_min_pt := edge_pt + MIN_BUTTON_PT + inner_pt
	var right_min_pt := edge_pt + 2.0 * MIN_BUTTON_PT + col_gap_pt + inner_pt
	# The arena: as tall as the screen, unless both edges together would then
	# be too narrow for the buttons.
	var scale := minf(view.y / ARENA_SIZE.y, (view_pt.x - left_min_pt - right_min_pt) * u / ARENA_SIZE.x)
	if scale <= 0.0:
		return {}
	var arena_size := ARENA_SIZE * scale
	# Move the arena left: the left edge gets just what < and > need (plus a
	# share of spare room on wide screens), the right edge the rest.
	var spare_pt := view_pt.x - arena_size.x / u - left_min_pt - right_min_pt
	var left_pt := left_min_pt + maxf(0.0, spare_pt) * left_min_pt / (left_min_pt + right_min_pt)
	var arena := Rect2(Vector2(left_pt * u, (view.y - arena_size.y) / 2.0), arena_size)

	var rects := {}
	var gap := gap_pt * u
	var top := SIDE_TOP_PT * u
	var bottom := view.y - SIDE_BOTTOM_PT * u
	# Left edge: < on top, > below it, each half of the height. The buttons
	# hug the screen edge, where the thumb is.
	var left_x := edge_pt * u
	var left_w := minf(SIDE_MAX_WIDTH_PT * u, arena.position.x - (edge_pt + inner_pt) * u)
	var move_h := (bottom - top - gap) / 2.0
	rects["move_left"] = Rect2(left_x, top, left_w, move_h)
	rects["move_right"] = Rect2(left_x, top + move_h + gap, left_w, move_h)

	# Right edge: the square, then ROLL across both columns.
	var right_space := view.x - arena.end.x - (edge_pt + inner_pt) * u
	var col_gap := col_gap_pt * u
	var w := minf(SIDE_MAX_WIDTH_PT * u, (right_space - col_gap) / 2.0)
	var square_w := 2.0 * w + col_gap
	var right_x := view.x - edge_pt * u - square_w
	var h := action_h_pt * u
	var block_h := 3.0 * h + 2.0 * gap
	var y := top + (bottom - top - block_h) / 2.0
	for action in SQUARE_SPOTS:
		var spot: Vector2i = SQUARE_SPOTS[action]
		rects[action] = Rect2(right_x + spot.x * (w + col_gap), y + spot.y * (h + gap), w, h)
	rects["dodge"] = Rect2(right_x, y + 2.0 * (h + gap), square_w, h)
	return {"arena": arena, "buttons": rects, "columns": 2, "mode": "side"}


## Phone upright / iPad: a strip with all buttons under the arena.
## Right thumb: the square with ROLL under it (3 rows, 2 columns).
static func _strip_layout(view: Vector2, px_per_pt: float) -> Dictionary:
	var available_pt := view.x / px_per_pt
	var columns := 2
	var rows := 3
	# Shrink everything a little if it does not fit the screen width.
	var shrink := minf(1.0, available_pt / _row_width_pt(columns))
	var strip_pt := EDGE_PT + rows * BUTTON_HEIGHT_PT + (rows - 1) * GAP_PT + BOTTOM_PT
	shrink = minf(shrink, MAX_STRIP_SHARE * view.y / px_per_pt / strip_pt)
	var u := px_per_pt * shrink  # game pixels per (shrunk) point

	var strip_top := view.y - strip_pt * u
	# The arena: as big as possible above the strip, centred left-right and
	# sitting right on top of the buttons.
	var scale := minf(view.x / ARENA_SIZE.x, strip_top / ARENA_SIZE.y)
	var arena_size := ARENA_SIZE * scale
	var arena := Rect2(Vector2((view.x - arena_size.x) / 2.0, strip_top - arena_size.y), arena_size)

	var rects := {}
	var h := BUTTON_HEIGHT_PT * u
	var gap := GAP_PT * u
	var bottom := view.y - BOTTOM_PT * u
	var block_top := bottom - rows * h - (rows - 1) * gap
	# Left thumb: < and >, as tall as the whole right-hand block.
	var move_w := MOVE_WIDTH_PT * u
	var x := EDGE_PT * u
	for action in MOVE_ACTIONS:
		rects[action] = Rect2(x, block_top, move_w, bottom - block_top)
		x += move_w + gap
	# Right thumb: [BLOCK HIGH][HIGH] / [BLOCK LOW][LOW] / [ROLL].
	var action_w := ACTION_WIDTH_PT * u
	var right_start := view.x - EDGE_PT * u - columns * action_w - (columns - 1) * gap
	for action in SQUARE_SPOTS:
		var spot: Vector2i = SQUARE_SPOTS[action]
		rects[action] = Rect2(right_start + spot.x * (action_w + gap),
			block_top + spot.y * (h + gap), action_w, h)
	rects["dodge"] = Rect2(right_start, block_top + 2.0 * (h + gap), 2.0 * action_w + gap, h)
	return {"arena": arena, "buttons": rects, "columns": columns, "mode": "strip"}


static func _row_width_pt(columns: int) -> float:
	return (2.0 * EDGE_PT + 2.0 * MOVE_WIDTH_PT + GAP_PT + CLUSTER_GAP_PT
		+ columns * ACTION_WIDTH_PT + (columns - 1) * GAP_PT)


## How many game pixels make one point on this screen.
func _pixels_per_point(view: Vector2) -> float:
	if OS.has_feature("web"):
		# In a browser, window.innerWidth is the page width in points.
		var css_width = JavaScriptBridge.eval("window.innerWidth", true)
		if (css_width is int or css_width is float) and css_width > 0:
			return view.x / float(css_width)
	var window_size := Vector2(get_window().size)
	if window_size.x <= 0.0:
		return 1.0
	return view.x / window_size.x * DisplayServer.screen_get_scale()


## Puts this gladiator's two attack names on the top and bottom attack buttons
## (job 20). A two-word name is split onto two lines so it fits the button.
func set_attack_labels(high_label: String, low_label: String) -> void:
	_set_button_text("attack_high", high_label)
	_set_button_text("attack_low", low_label)


## Tailors the same 5 right-hand slots to the player's gladiator type.
## Heavy scutum types: BLOCK HIGH | attack, BLOCK LOW | attack, wide SIGNATURE.
## Light / nimble types: PARRY or BLOCK | attack, SIGNATURE | attack, wide ROLL.
## The slots keep their place names ("block_high", "block_low", "dodge") as
## keys in buttons; only the action each slot presses and its label change.
func configure_for_fighter(fighter: Node) -> void:
	_fighter = fighter
	var split: bool = fighter.uses_split_block()
	_set_slot("block_high", "block_high", "BLOCK\nHIGH" if split else str(fighter.defense_label()))
	_set_slot("attack_high", "attack_high", str(fighter.attack_label(0)))
	if split:
		_set_slot("block_low", "block_low", "BLOCK\nLOW")
		_set_slot("dodge", "signature", str(fighter.signature_label()))
	else:
		_set_slot("block_low", "signature", str(fighter.signature_label()))
		_set_slot("dodge", "dodge", "BACK STEP")  # Job 93 R6
	_set_slot("attack_low", "attack_low", str(fighter.attack_label(1)))


## The input action a right-hand slot currently presses.
func slot_action(slot: String) -> String:
	if not buttons.has(slot):
		return ""
	return buttons[slot].action


## The label shown on a right-hand slot.
func slot_text(slot: String) -> String:
	return attack_button_text(slot)


func _set_slot(slot: String, action: String, label: String) -> void:
	if not buttons.has(slot):
		return
	var button: TouchScreenButton = buttons[slot]
	button.action = action
	_set_button_text(slot, label)


func attack_button_text(action: String) -> String:
	if not buttons.has(action):
		return ""
	var face: ButtonFace = buttons[action].get_child(0)
	return face.text


func _set_button_text(action: String, label: String) -> void:
	if not buttons.has(action):
		return
	var face: ButtonFace = buttons[action].get_child(0)
	face.text = label.strip_edges().replace(" ", "\n")
	face.queue_redraw()


func _add_button(action: String, text: String) -> void:
	var button := TouchScreenButton.new()
	button.action = action
	button.shape = RectangleShape2D.new()
	# Lets a finger slide from one button onto another (handy for walking).
	button.passby_press = action in MOVE_ACTIONS
	add_child(button)

	var face := ButtonFace.new()
	face.text = text
	face.arrow = -1 if action == "move_left" else (1 if action == "move_right" else 0)
	button.add_child(face)
	# Lights up and sinks in a little while a finger is on it.
	button.pressed.connect(func() -> void: face.set_pressed(true))
	button.released.connect(func() -> void: face.set_pressed(false))
	buttons[action] = button
	_place_button(button, Rect2(0, 0, 100, 100))


func _place_button(button: TouchScreenButton, rect: Rect2) -> void:
	# The button sits at the middle of its rectangle; its shape is centred on it.
	button.position = rect.get_center()
	(button.shape as RectangleShape2D).size = rect.size
	var face: ButtonFace = button.get_child(0)
	face.button_size = rect.size
	face.queue_redraw()


## Draws one button: a rounded see-through box with a label or an arrow.
class ButtonFace extends Node2D:
	var text := ""
	var arrow := 0  # -1 = arrow left, 1 = arrow right, 0 = text
	var button_size := Vector2(100, 100)
	var is_pressed := false
	var cooling := false  # signature button while the signature is cooling down

	func set_pressed(on: bool) -> void:
		is_pressed = on
		scale = Vector2.ONE * (0.93 if on else 1.0)
		queue_redraw()

	func _draw() -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = PRESSED_COLOR if is_pressed else IDLE_COLOR
		box.border_color = BORDER_COLOR
		if cooling and not is_pressed:
			box.bg_color = Color(1, 1, 1, 0.06)
			box.border_color = Color(1, 1, 1, 0.25)
		box.set_border_width_all(maxi(2, int(button_size.y * 0.03)))
		box.set_corner_radius_all(int(minf(button_size.x, button_size.y) * 0.22))
		draw_style_box(box, Rect2(-button_size / 2.0, button_size))
		var ink := Color(1, 1, 1, 0.95)
		if cooling:
			ink = Color(1, 1, 1, 0.4)
		if arrow != 0:
			var r := minf(button_size.x, button_size.y) * 0.26
			draw_colored_polygon(PackedVector2Array([
				Vector2(arrow * r, 0), Vector2(-arrow * r * 0.7, -r), Vector2(-arrow * r * 0.7, r)]), ink)
			return
		var font := ThemeDB.fallback_font
		var lines := text.split("\n")
		var font_size := int(button_size.y * (0.27 if lines.size() == 1 else 0.22))
		for line in lines:
			var lw := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			if lw > button_size.x * 0.86:  # make long words fit
				font_size = int(font_size * button_size.x * 0.86 / lw)
		var line_h := font.get_height(font_size)
		var total_h := line_h * lines.size()
		for i in lines.size():
			var line: String = lines[i]
			var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var baseline := -total_h / 2.0 + line_h * i + font.get_ascent(font_size)
			draw_string(font, Vector2(-width / 2.0, baseline), line,
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)

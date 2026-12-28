class_name Arena
extends Node2D
## Draws the background: a layered 2.5D parallax pixel-art Roman amphitheatre
## (job 25, Option A). Decoration only; no collisions.
##
## Layers, back to front (assets/art/arena/, made by tools/make_arena_art.py):
##  1. sky, distant hills and a hazy Roman skyline (slowest parallax);
##  2. upper amphitheatre arches, with swaying velarium awnings and banners;
##  3. stone seating tiers with pixel spectators that bob gently and jump /
##     wave their arms while the crowd is excited (hits, blocks, knock-outs);
##  4. podium wall, imperial pulvinar box, barred gates and the raked sand.
##
## The parallax is a small horizontal shift driven by the midpoint of the two
## fighters. Every layer is wider than the screen, and the shift is clamped,
## so no edge gap can appear and gameplay coordinates never move.

## Arena native Option 3 canvas (Job 73): 552x270 layers with 480x270 visible
## area and 36 native px (96 screen px) spare parallax margin on each side.
const WIDTH := 1280.0
const HEIGHT := 720.0
const ART_NATIVE_W := 480.0
const ART_NATIVE_H := 270.0
const ART_SCALE := HEIGHT / ART_NATIVE_H
const ART_MARGIN := 36.0
## Podium wall meets the sand at native y = 225 (screen y = 600).
const PODIUM_WALL_NATIVE_Y := 225.0
const PODIUM_WALL_Y := 600.0
## Foreground fighter baseline (Wim, 28 Dec 2026): brought forward onto the lower
## foreground sand at native y = 248 (screen y = 661, ~91.8% of 720p height) so
## the larger Job 72 v2 Option 3 fighters read at heroic scale against the podium
## wall (61 px ahead of the wall, 59 px above the bottom edge of the arena).
const FLOOR_NATIVE_Y := 248.0
const FLOOR_Y := 661.0
## Largest shift of the far layer, in screen pixels (well inside the margin).
const PARALLAX_MAX := 40.0
const PARALLAX_SKY := 1.0
const PARALLAX_UPPER := 0.65
const PARALLAX_STANDS := 0.35
const PARALLAX_PODIUM := 0.0

const SKY := preload("res://assets/art/arena/sky.png")
const UPPER := preload("res://assets/art/arena/upper.png")
const STANDS := preload("res://assets/art/arena/stands.png")
const PODIUM := preload("res://assets/art/arena/podium.png")
const VELARIUM := [
	preload("res://assets/art/arena/velarium_0.png"), preload("res://assets/art/arena/velarium_1.png"),
	preload("res://assets/art/arena/velarium_2.png"), preload("res://assets/art/arena/velarium_3.png"),
]
const CROWD_IDLE := [preload("res://assets/art/arena/crowd_0.png"), preload("res://assets/art/arena/crowd_1.png")]
const CROWD_CHEER := [preload("res://assets/art/arena/crowd_2.png"), preload("res://assets/art/arena/crowd_3.png")]

const VELARIUM_FRAME_TIME := 0.45
const IDLE_FRAME_TIME := 0.7
const CHEER_FRAME_TIME := 0.16
## Seconds the spectators keep cheering after a crowd-exciting moment.
const EXCITEMENT_TIME := {"hit": 1.2, "heavy": 1.8, "block": 0.8, "miss": 0.6, "ko": 4.0}

var fighters: Array[Fighter] = []
## Current parallax offset in [-1, 1] (0 = both fighters centred).
var parallax := 0.0
var excitement := 0.0
var velarium_frame := 0
var crowd_frame := 0

var arena_id: String = HistoricalData.DEFAULT_ARENA_ID
var _theme: Dictionary = {}
var _time := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_arena(arena_id)


## Switches the visual atmosphere & distant landmarks to a historical venue.
func set_arena(id: String) -> void:
	var data := HistoricalData.get_amphitheatre(id)
	arena_id = str(data["id"])
	_theme = data.get("arena_theme", {})
	queue_redraw()


func get_arena_theme() -> Dictionary:
	return _theme


func setup(list: Array) -> void:
	fighters.clear()
	for f in list:
		fighters.append(f)
		f.got_hit.connect(func(result: String) -> void:
			excite("block" if result == "blocked" else "hit"))
		f.attack_missed.connect(func() -> void: excite("miss"))
		f.net_landed.connect(func() -> void: excite("hit"))
		f.died.connect(func(_f: Fighter) -> void: excite("ko"))


func excite(kind: String) -> void:
	excitement = maxf(excitement, float(EXCITEMENT_TIME.get(kind, 1.0)))


func is_excited() -> bool:
	return excitement > 0.0


func _process(delta: float) -> void:
	_time += delta
	excitement = maxf(excitement - delta, 0.0)
	velarium_frame = int(_time / VELARIUM_FRAME_TIME) % VELARIUM.size()
	if is_excited():
		crowd_frame = int(_time / CHEER_FRAME_TIME) % CROWD_CHEER.size()
	else:
		crowd_frame = int(_time / IDLE_FRAME_TIME) % CROWD_IDLE.size()
	var target := 0.0
	if fighters.size() == 2 and is_instance_valid(fighters[0]) and is_instance_valid(fighters[1]):
		var mid := (fighters[0].position.x + fighters[1].position.x) * 0.5
		target = clampf((mid - WIDTH * 0.5) / (WIDTH * 0.5), -1.0, 1.0)
	parallax = lerpf(parallax, target, clampf(delta * 3.0, 0.0, 1.0))
	queue_redraw()


## Horizontal shift of a layer with the given parallax factor, in screen px.
func layer_shift(factor: float) -> float:
	var limit := minf(PARALLAX_MAX, ART_MARGIN * ART_SCALE)
	return clampf(-parallax * PARALLAX_MAX * factor, -limit, limit)


func _draw_layer(tex: Texture2D, factor: float, tint: Color = Color.WHITE) -> void:
	var size := Vector2(tex.get_width(), tex.get_height()) * ART_SCALE
	var x := -ART_MARGIN * ART_SCALE + layer_shift(factor)
	draw_texture_rect(tex, Rect2(Vector2(x, 0.0), size), false, tint)


func _draw_landmark(landmark: String) -> void:
	var shift := layer_shift(PARALLAX_SKY * 0.9)
	match landmark:
		"vesuvius":
			# Smoking Mount Vesuvius silhouette behind Pompeii's upper arches
			var peak := Vector2(960.0 + shift, 54.0)
			draw_colored_polygon(PackedVector2Array([
				Vector2(700.0 + shift, 220.0),
				Vector2(920.0 + shift, 58.0),
				Vector2(960.0 + shift, 74.0),
				Vector2(996.0 + shift, 58.0),
				Vector2(1240.0 + shift, 220.0),
			]), Color(0.36, 0.32, 0.40, 0.55))
			# Subtle drifting smoke plume
			draw_circle(peak + Vector2(28.0, -14.0), 18.0, Color(0.84, 0.82, 0.84, 0.28))
			draw_circle(peak + Vector2(62.0, -24.0), 24.0, Color(0.86, 0.84, 0.86, 0.22))
			draw_circle(peak + Vector2(104.0, -30.0), 28.0, Color(0.88, 0.86, 0.88, 0.16))
		"coastal_bay":
			# Sunlit Bay of Pozzuoli shimmer strip on the horizon
			draw_rect(Rect2(Vector2(-40.0 + shift, 148.0), Vector2(WIDTH + 80.0, 44.0)), Color(0.24, 0.52, 0.74, 0.38))
			draw_rect(Rect2(Vector2(180.0 + shift, 160.0), Vector2(260.0, 6.0)), Color(0.85, 0.94, 1.0, 0.30))
			draw_rect(Rect2(Vector2(760.0 + shift, 168.0), Vector2(220.0, 6.0)), Color(0.85, 0.94, 1.0, 0.28))
		"alpine_ridge":
			# Cool northern Alpine foothills behind Verona
			draw_colored_polygon(PackedVector2Array([
				Vector2(-40.0 + shift, 210.0),
				Vector2(180.0 + shift, 88.0),
				Vector2(390.0 + shift, 142.0),
				Vector2(660.0 + shift, 76.0),
				Vector2(920.0 + shift, 134.0),
				Vector2(1140.0 + shift, 84.0),
				Vector2(1340.0 + shift, 210.0),
			]), Color(0.46, 0.52, 0.64, 0.42))
		"desert_palms":
			# Warm North African haze & distant oasis palms at El Djem
			draw_rect(Rect2(Vector2(-40.0 + shift, 0.0), Vector2(WIDTH + 80.0, 190.0)), Color(0.95, 0.66, 0.28, 0.14))
			for px in [160.0, 230.0, 1060.0, 1130.0]:
				var bx: float = px + shift
				draw_rect(Rect2(Vector2(bx - 4.0, 128.0), Vector2(8.0, 64.0)), Color(0.44, 0.30, 0.16, 0.65))
				draw_circle(Vector2(bx, 124.0), 18.0, Color(0.28, 0.44, 0.20, 0.58))
		"provence_cypress":
			# Tall Provencal cypress silhouettes for Arles & Nimes
			for px in [140.0, 190.0, 1090.0, 1140.0]:
				var bx: float = px + shift
				draw_colored_polygon(PackedVector2Array([
					Vector2(bx - 12.0, 194.0),
					Vector2(bx, 104.0),
					Vector2(bx + 12.0, 194.0),
				]), Color(0.20, 0.36, 0.22, 0.58))
		"campania_hills":
			# Soft rolling Campanian hills behind Capua
			draw_colored_polygon(PackedVector2Array([
				Vector2(-40.0 + shift, 210.0),
				Vector2(280.0 + shift, 128.0),
				Vector2(640.0 + shift, 148.0),
				Vector2(980.0 + shift, 120.0),
				Vector2(1340.0 + shift, 210.0),
			]), Color(0.42, 0.46, 0.36, 0.36))


func _draw() -> void:
	var sky_tint: Color = _theme.get("sky_tint", Color.WHITE)
	var upper_tint: Color = _theme.get("upper_tint", Color.WHITE)
	var velarium_tint: Color = _theme.get("velarium_tint", Color.WHITE)
	var stands_tint: Color = _theme.get("stands_tint", Color.WHITE)
	var podium_tint: Color = _theme.get("podium_tint", Color.WHITE)
	var landmark: String = str(_theme.get("landmark", "none"))

	_draw_layer(SKY, PARALLAX_SKY, sky_tint)
	if landmark != "none":
		_draw_landmark(landmark)
	_draw_layer(UPPER, PARALLAX_UPPER, upper_tint)
	_draw_layer(VELARIUM[velarium_frame], PARALLAX_UPPER, velarium_tint)
	_draw_layer(STANDS, PARALLAX_STANDS, stands_tint)
	_draw_layer(CROWD_CHEER[crowd_frame] if is_excited() else CROWD_IDLE[crowd_frame], PARALLAX_STANDS, Color.WHITE)
	_draw_layer(PODIUM, PARALLAX_PODIUM, podium_tint)

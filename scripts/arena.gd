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

## Height (y) of the sand surface. The fighters stand on this line.
const FLOOR_Y := 600.0
const WIDTH := 1280.0
const HEIGHT := 720.0

## The layers are 368x180 source pixels, drawn at 4x; the screen shows the
## middle 320 px, leaving 24 source px (96 screen px) spare on each side.
const ART_SCALE := 4.0
const ART_MARGIN := 24.0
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

var _time := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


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


func _draw_layer(tex: Texture2D, factor: float) -> void:
	var size := Vector2(tex.get_width(), tex.get_height()) * ART_SCALE
	var x := -ART_MARGIN * ART_SCALE + layer_shift(factor)
	draw_texture_rect(tex, Rect2(Vector2(x, 0.0), size), false)


func _draw() -> void:
	_draw_layer(SKY, PARALLAX_SKY)
	_draw_layer(UPPER, PARALLAX_UPPER)
	_draw_layer(VELARIUM[velarium_frame], PARALLAX_UPPER)
	_draw_layer(STANDS, PARALLAX_STANDS)
	_draw_layer(CROWD_CHEER[crowd_frame] if is_excited() else CROWD_IDLE[crowd_frame], PARALLAX_STANDS)
	_draw_layer(PODIUM, PARALLAX_PODIUM)

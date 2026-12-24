class_name Arena
extends Node2D
## Draws the background: pixel-art Roman amphitheatre (sky, stands, podium wall,
## iron-barred carceres gates and sunlit sand). Decoration only; no collisions.

## Height (y) of the sand surface. The fighters stand on this line.
const FLOOR_Y := 600.0
const WIDTH := 1280.0
const HEIGHT := 720.0

const ARENA_TEXTURE := preload("res://assets/art/arena.png")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	draw_texture_rect(ARENA_TEXTURE, Rect2(0, 0, WIDTH, HEIGHT), false)

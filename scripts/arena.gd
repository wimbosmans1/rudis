class_name Arena
extends Node2D
const Arena3DCatalogRef := preload("res://scripts/arena_3d_catalog.gd")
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
## Job 89: a smooth camera follows the midpoint of the two fighters across a
## wide world. Every layer is mirrored and repeated beyond the visible screen,
## so no edge gap can appear. Arena itself draws in screen space.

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
## Job 89: wide scrollable world (ASSUMED). WIDTH and HEIGHT remain the
## reference viewport used by the HUD and phone layout.
const WORLD_WIDTH := 2160.0
const WORLD_CENTER_X := 1080.0
const WORLD_LEFT := 140.0
const WORLD_RIGHT := 2020.0
const MAX_FIGHTER_SEPARATION := 980.0
const SPAWN_OFFSET := 210.0

const ZOOM_CLOSE := 1.05
const ZOOM_MID := 1.0
const ZOOM_WIDE := 0.92
const CAMERA_FOLLOW_RATE := 5.5
const CAMERA_ZOOM_RATE := 3.2
const FRAME_MARGIN := 110.0
## Extra background drawn beyond the visible viewport on each side (ASSUMED).
const OVERSCAN := 640.0
const DETAIL_PIXEL := ART_SCALE
## First native row of podium.png that is entirely sand.
const SAND_NATIVE_Y := 230.0

## Fraction of the camera's horizontal movement applied to each depth layer.
const PARALLAX_SAND := 1.0
const PARALLAX_PODIUM := 0.78
const PARALLAX_DUST := 0.62
const PARALLAX_STANDS := 0.48
const PARALLAX_UPPER := 0.26
const PARALLAX_SKY := 0.10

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

## Job 91: single-oval panoramas. Other venues retain the original layered
## backdrop until Job 85 supplies their own panoramas.
const SINGLE_OVAL_ARENAS := {
 "colosseum": {
  "path": "res://assets/art/arena/colosseum/",
  "native_width": 3000.0,
  "native_height": 849.0,
  "floor_native_y": 827.0,
  "tile_width": 1000.0,
  "fighter_left": 640.0,
  "fighter_right": 7360.0,
  "pulvinar": [
   1354.0,
   536.0,
   292.0,
   116.0
  ],
  "left_gate": [
   76.0,
   575.0,
   124.0,
   261.0
  ],
  "right_gate": [
   2800.0,
   575.0,
   124.0,
   261.0
  ],
  "layers": [
   {
    "name": "01_sky",
    "y": 0,
    "tiles": [
     "res://assets/art/arena/colosseum/01_sky_0.png",
     "res://assets/art/arena/colosseum/01_sky_1.png",
     "res://assets/art/arena/colosseum/01_sky_2.png"
    ]
   },
   {
    "name": "02_upper_cavea_velarium",
    "y": 0,
    "tiles": [
     "res://assets/art/arena/colosseum/02_upper_cavea_velarium_0.png",
     "res://assets/art/arena/colosseum/02_upper_cavea_velarium_1.png",
     "res://assets/art/arena/colosseum/02_upper_cavea_velarium_2.png"
    ]
   },
   {
    "name": "03_podium_crowd_gates",
    "y": 364,
    "tiles": [
     "res://assets/art/arena/colosseum/03_podium_crowd_gates_0.png",
     "res://assets/art/arena/colosseum/03_podium_crowd_gates_1.png",
     "res://assets/art/arena/colosseum/03_podium_crowd_gates_2.png"
    ]
   },
   {
    "name": "04_sand",
    "y": 760,
    "tiles": [
     "res://assets/art/arena/colosseum/04_sand_0.png",
     "res://assets/art/arena/colosseum/04_sand_1.png",
     "res://assets/art/arena/colosseum/04_sand_2.png"
    ]
   },
   {
    "name": "05_foreground",
    "y": 827,
    "tiles": [
     "res://assets/art/arena/colosseum/05_foreground_0.png",
     "res://assets/art/arena/colosseum/05_foreground_1.png",
     "res://assets/art/arena/colosseum/05_foreground_2.png"
    ]
   }
  ]
 }
}
## ASSUMED (Job 95 P1): dynamic combat zoom for Live-3D / oval arenas so
## 1.72 m fighters fill ~44% of screen height up close and both stay fully on
## screen at maximum separation (980 px).
const OVAL_ZOOM_CLOSE := 1.12
const OVAL_ZOOM_WIDE := 0.92
const PHONE_ZOOM_BOOST_MAX := 1.18  ## ASSUMED (Job 95 P2): cap extra phone zoom so fighters stay clear of side buttons.
const OVAL_HUD_BOTTOM := 98.0
## Job 91 Live-3D (HD-2D) prototype: baked low-poly GLB backdrops (reusable for Job 85).
const LIVE_3D_ARENAS := {
	"colosseum": "res://assets/art/arena/colosseum_3d/colosseum.glb",
}
## ASSUMED: only the distant sky moves more slowly than the arena.
const OVAL_SKY_PARALLAX := 0.35
const OVAL_EDGE_COLOR := Color(0.30, 0.24, 0.18)

var fighters: Array[Fighter] = []
## Current parallax offset in [-1, 1] (0 = both fighters centred).
var parallax := 0.0
var excitement := 0.0
var velarium_frame := 0
var crowd_frame := 0

var arena_id: String = HistoricalData.DEFAULT_ARENA_ID
var _theme: Dictionary = {}
var _time := 0.0
var _cam_x := WORLD_CENTER_X
var _cam_zoom := ZOOM_MID
var _phone_zoom_boost := 1.0
var combat_world: Node2D = null
var _sand_details: Array[Dictionary] = []
var _oval: Dictionary = {}
var _oval_textures: Array = []
var _live3d_cfg: Dictionary = {}
var use_live_3d: bool = true
var _backdrop_3d: Arena3DBackdrop = null
var _murmillo_3d: Murmillo3DView = null
var arena_camera_x: float:
	get:
		return _cam_x
var arena_camera_zoom: float:
	get:
		return _cam_zoom


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_priority = 10
	_build_sand_details()
	set_arena(arena_id)


func _build_sand_details() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 89
	_sand_details.clear()
	for i in 150:
		var x := rng.randf_range(-1600.0, WORLD_WIDTH + 1600.0)
		var depth := rng.randf_range(0.0, 1.0)
		_sand_details.append({
			"x": _snap(x),
			"y": _snap(lerpf(SAND_NATIVE_Y * ART_SCALE + 5.0, HEIGHT - 5.0, depth)),
			"kind": i % 5,
			"size": 1 + int(depth * 1.6),
		})


static func _snap(v: float) -> float:
	return roundf(v / DETAIL_PIXEL) * DETAIL_PIXEL


## Switches the visual atmosphere & distant landmarks to a historical venue.
## When load_live_3d_now is false (e.g. browsing menus), metadata & bounds update
## immediately without downloading external GLBs, freeing any previous 3D arena.
func set_arena(id: String, load_live_3d_now: bool = true) -> void:
	var data := HistoricalData.get_amphitheatre(id)
	var previous := arena_id
	var was_oval := is_single_oval()
	var was_live_cfg := is_live_3d_arena()
	arena_id = str(data["id"])
	_theme = data.get("arena_theme", {})
	_live3d_cfg = Arena3DCatalogRef.get_arena(arena_id)
	if previous != arena_id or (SINGLE_OVAL_ARENAS.has(arena_id) and not was_oval):
		_load_single_oval(load_live_3d_now)
	else:
		_load_live_3d(load_live_3d_now)
	if previous != arena_id or was_oval != is_single_oval() or was_live_cfg != is_live_3d_arena():
		reset_camera()
	queue_redraw()


func _load_single_oval(load_live_3d_now: bool = true) -> void:
	_oval = {}
	_oval_textures = []
	if not SINGLE_OVAL_ARENAS.has(arena_id):
		_load_live_3d(load_live_3d_now)
		return
	var cfg: Dictionary = SINGLE_OVAL_ARENAS[arena_id]
	var loaded: Array = []
	for layer in cfg["layers"]:
		var tiles: Array[Texture2D] = []
		for path in layer["tiles"]:
			if not ResourceLoader.exists(str(path)):
				return
			var tex := load(str(path)) as Texture2D
			if tex == null:
				return
			tiles.append(tex)
		loaded.append(tiles)
	_oval = cfg
	_oval_textures = loaded
	_load_live_3d(load_live_3d_now)


func _ensure_backdrop_3d() -> void:
	if _backdrop_3d != null:
		return
	_backdrop_3d = Arena3DBackdrop.new()
	_backdrop_3d.name = "Arena3DBackdrop"
	add_child(_backdrop_3d)
	_backdrop_3d.arena_load_finished.connect(_on_backdrop_3d_load_finished)


func _load_live_3d(load_now: bool = true) -> void:
	if not use_live_3d or _live3d_cfg.is_empty() or not load_now:
		if _backdrop_3d != null:
			_backdrop_3d.cancel_load()
			_backdrop_3d.clear_arena()
		return
	_ensure_backdrop_3d()
	_backdrop_3d.request_arena(arena_id, _live3d_cfg)
	if _backdrop_3d.is_loaded:
		_backdrop_3d.sync_camera(_cam_x, _cam_zoom, world_center_x(), visible_view_rect())


func _on_backdrop_3d_load_finished(loaded_id: String, ok: bool) -> void:
	if ok and loaded_id == arena_id and _backdrop_3d != null and _backdrop_3d.is_loaded:
		_backdrop_3d.sync_camera(_cam_x, _cam_zoom, world_center_x(), visible_view_rect())
	queue_redraw()


func unload_live_3d() -> void:
	if _backdrop_3d != null:
		_backdrop_3d.cancel_load()
		_backdrop_3d.clear_arena()
	queue_redraw()


func is_live_3d_arena() -> bool:
	return use_live_3d and not _live3d_cfg.is_empty()


func is_live_3d() -> bool:
	return use_live_3d and _backdrop_3d != null and _backdrop_3d.is_loaded


func is_loading_live_3d() -> bool:
	return use_live_3d and _backdrop_3d != null and _backdrop_3d.is_loading


func live_3d_config() -> Dictionary:
	return _live3d_cfg


func set_use_live_3d(enabled: bool) -> void:
	use_live_3d = enabled
	_load_live_3d(true)
	reset_camera()
	queue_redraw()


func is_single_oval() -> bool:
	return not _oval.is_empty()


func world_width() -> float:
	if is_single_oval():
		return float(_oval["native_width"]) * ART_SCALE
	if is_live_3d_arena():
		var play_half := float(_live3d_cfg.get("playable_half_width_m", 20.0)) * Arena3DBackdrop.SCREEN_PX_PER_M
		var cam_max := float(_live3d_cfg.get("camera_max_x_m", 15.0)) * Arena3DBackdrop.SCREEN_PX_PER_M
		return maxf(play_half, cam_max + WIDTH * 0.5 / OVAL_ZOOM_WIDE) * 2.0 + 600.0
	return WORLD_WIDTH


func world_center_x() -> float:
	if is_single_oval() or is_live_3d_arena():
		return world_width() * 0.5
	return WORLD_CENTER_X


func set_phone_zoom_boost(boost: float) -> void:
	var next := clampf(boost, 1.0, PHONE_ZOOM_BOOST_MAX)
	if not is_equal_approx(_phone_zoom_boost, next):
		_phone_zoom_boost = next
		reset_camera()


func phone_zoom_boost() -> float:
	return _phone_zoom_boost


func fighter_bounds() -> Vector2:
	if is_single_oval():
		return Vector2(float(_oval["fighter_left"]), float(_oval["fighter_right"]))
	if is_live_3d_arena():
		var play_half := float(_live3d_cfg.get("playable_half_width_m", 20.0)) * Arena3DBackdrop.SCREEN_PX_PER_M
		var cam_max := float(_live3d_cfg.get("camera_max_x_m", 15.0)) * Arena3DBackdrop.SCREEN_PX_PER_M
		# Keep fighters inside the physical arena walls/gates AND inside the ellipse-bounded 3D camera frame.
		var max_reach := (WIDTH * 0.5 - FRAME_MARGIN) / (OVAL_ZOOM_CLOSE * _phone_zoom_boost)
		var half := minf(play_half, cam_max + max_reach)
		var c := world_center_x()
		return Vector2(c - half, c + half)
	return Vector2(WORLD_LEFT, WORLD_RIGHT)


func active_camera_bounds(z: float) -> Vector2:
	if not is_single_oval() and is_live_3d_arena():
		var cam_max := float(_live3d_cfg.get("camera_max_x_m", 15.0)) * Arena3DBackdrop.SCREEN_PX_PER_M
		var c := world_center_x()
		return Vector2(c - cam_max, c + cam_max)
	var half := WIDTH * 0.5 / z
	return Vector2(half, world_width() - half)


func active_target_zoom(dist: float) -> float:
	if is_single_oval() or is_live_3d_arena():
		var u := clampf((dist - 320.0) / 640.0, 0.0, 1.0)
		return lerpf(OVAL_ZOOM_CLOSE, OVAL_ZOOM_WIDE, u * u * (3.0 - 2.0 * u)) * _phone_zoom_boost
	return target_zoom_for_distance(dist) * _phone_zoom_boost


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
	update_camera(delta)
	_sync_3d_fighters(delta)
	queue_redraw()


static func target_zoom_for_distance(dist: float) -> float:
	if dist <= 260.0:
		return ZOOM_CLOSE
	if dist <= 520.0:
		return lerpf(ZOOM_CLOSE, ZOOM_MID, (dist - 260.0) / 260.0)
	if dist < 860.0:
		return lerpf(ZOOM_MID, ZOOM_WIDE, (dist - 520.0) / 340.0)
	return ZOOM_WIDE


static func camera_bounds(z: float) -> Vector2:
	var half := WIDTH * 0.5 / z
	return Vector2(half, WORLD_WIDTH - half)


func _has_fighters() -> bool:
	return fighters.size() == 2 and is_instance_valid(fighters[0]) and is_instance_valid(fighters[1])


func update_camera(delta: float) -> void:
	if _has_fighters():
		var mid := (fighters[0].position.x + fighters[1].position.x) * 0.5
		var dist := absf(fighters[0].position.x - fighters[1].position.x)
		var use_oval_zoom := is_single_oval() or is_live_3d_arena()
		var min_zoom := (OVAL_ZOOM_WIDE if use_oval_zoom else ZOOM_WIDE) * _phone_zoom_boost
		var max_zoom := (OVAL_ZOOM_CLOSE if use_oval_zoom else ZOOM_CLOSE) * _phone_zoom_boost
		_cam_zoom = clampf(lerpf(_cam_zoom, active_target_zoom(dist), clampf(delta * CAMERA_ZOOM_RATE, 0.0, 1.0)), min_zoom, max_zoom)
		var bounds := active_camera_bounds(_cam_zoom)
		var target := clampf(mid, bounds.x, bounds.y)
		_cam_x = lerpf(_cam_x, target, clampf(delta * CAMERA_FOLLOW_RATE, 0.0, 1.0))
		# Safety framing: even during a fast roll or knockback, keep both fighters
		# inside the view with room behind them.
		var reach := (WIDTH * 0.5 - FRAME_MARGIN) / _cam_zoom
		var lo := maxf(fighters[0].position.x, fighters[1].position.x) - reach
		var hi := minf(fighters[0].position.x, fighters[1].position.x) + reach
		if lo <= hi:
			_cam_x = clampf(_cam_x, lo, hi)
		_cam_x = clampf(_cam_x, bounds.x, bounds.y)
	_apply_camera()


## Snaps the camera to the fighters at the start of a bout.
func reset_camera() -> void:
	if _has_fighters():
		var mid := (fighters[0].position.x + fighters[1].position.x) * 0.5
		var dist := absf(fighters[0].position.x - fighters[1].position.x)
		_cam_zoom = active_target_zoom(dist)
		var bounds := active_camera_bounds(_cam_zoom)
		_cam_x = clampf(mid, bounds.x, bounds.y)
	else:
		_cam_x = world_center_x()
		_cam_zoom = (OVAL_ZOOM_CLOSE if (is_single_oval() or is_live_3d_arena()) else ZOOM_MID) * _phone_zoom_boost
	_apply_camera()
	queue_redraw()


func _apply_camera() -> void:
	parallax = clampf((_cam_x - world_center_x()) / maxf(world_center_x() - WIDTH * 0.5, 1.0), -1.0, 1.0)
	if combat_world != null and is_instance_valid(combat_world):
		combat_world.transform = world_to_screen_transform()
	if is_live_3d():
		_backdrop_3d.sync_camera(_cam_x, _cam_zoom, world_center_x(), visible_view_rect())


## Job 102: mount & drive the real-time 3D Murmillo inside Arena3DBackdrop's SubViewport.
func _sync_3d_fighters(delta: float) -> void:
	var target_3d: Fighter = null
	for f in fighters:
		if is_instance_valid(f) and f.use_3d_murmillo:
			target_3d = f
			break
	if target_3d == null or not is_live_3d():
		if _murmillo_3d != null and is_instance_valid(_murmillo_3d):
			_murmillo_3d.visible = false
		return
	if _murmillo_3d == null or not is_instance_valid(_murmillo_3d):
		_murmillo_3d = Murmillo3DView.new()
		_murmillo_3d.name = "Murmillo3DView"
		_backdrop_3d.world_root.add_child(_murmillo_3d)
	_murmillo_3d.visible = true
	_murmillo_3d.sync_from_fighter(target_3d, world_center_x(), delta)


func get_murmillo_3d_view() -> Murmillo3DView:
	return _murmillo_3d


func camera_state() -> Dictionary:
	return {
		"x": _cam_x,
		"zoom": _cam_zoom,
		"floor_y": FLOOR_Y,
		"bounds": active_camera_bounds(_cam_zoom),
	}


## World coordinates -> the 1280x720 arena view. Zoom pivots on FLOOR_Y.
func world_to_screen_transform() -> Transform2D:
	return Transform2D(
		Vector2(_cam_zoom, 0.0), Vector2(0.0, _cam_zoom),
		Vector2(WIDTH * 0.5 - _cam_x * _cam_zoom, FLOOR_Y * (1.0 - _cam_zoom)))


func world_to_screen(p: Vector2) -> Vector2:
	return world_to_screen_transform() * p


func screen_to_world(p: Vector2) -> Vector2:
	return world_to_screen_transform().affine_inverse() * p


## Horizontal shift of a layer with the given parallax factor, before zoom.
func layer_shift(factor: float) -> float:
	if is_single_oval():
		return -(_cam_x - world_center_x()) * (OVAL_SKY_PARALLAX if is_equal_approx(factor, PARALLAX_SKY) else 1.0)
	return -(_cam_x - WORLD_CENTER_X) * factor


## Maps the original centred artwork coordinates of a layer into the view.
## For a single oval, layer coordinates are world coordinates.
func layer_transform(factor: float) -> Transform2D:
	if is_single_oval():
		if is_equal_approx(factor, PARALLAX_SKY):
			return Transform2D(Vector2(_cam_zoom, 0.0), Vector2(0.0, _cam_zoom),
				Vector2(_oval_origin_x(0), FLOOR_Y * (1.0 - _cam_zoom)))
		return world_to_screen_transform()
	return Transform2D(
		Vector2(_cam_zoom, 0.0), Vector2(0.0, _cam_zoom),
		Vector2(WIDTH * 0.5 + (-WIDTH * 0.5 + layer_shift(factor)) * _cam_zoom, FLOOR_Y * (1.0 - _cam_zoom)))


## The whole device viewport in Main's coordinates. On phones this includes the
## areas beside or below the 16:9 fighting view where the touch buttons sit.
func visible_view_rect() -> Rect2:
	var view := Rect2(Vector2.ZERO, Vector2(WIDTH, HEIGHT))
	if is_inside_tree():
		var parent := get_parent() as Node2D
		if parent != null:
			var vp := get_viewport().get_visible_rect()
			var inv := parent.get_global_transform().affine_inverse()
			var a := inv * vp.position
			var b := inv * vp.end
			if b.x > a.x and b.y > a.y:
				view = view.merge(Rect2(a, b - a))
	return view


## Screen-space tiles covering the view, with alternating mirrored copies.
func layer_tiles(tex: Texture2D, factor: float) -> Array[Dictionary]:
	var tiles: Array[Dictionary] = []
	if is_single_oval():
		# A single oval never mirrors or repeats its backdrop.
		for i in _oval_textures.size():
			var layer_tiles_i: Array = _oval_textures[i]
			for k in layer_tiles_i.size():
				if layer_tiles_i[k] == tex:
					tiles.append(single_oval_tile(i, k))
		if tiles.is_empty():
			var t0 := world_to_screen_transform()
			var size0 := Vector2(tex.get_width(), tex.get_height()) * ART_SCALE
			tiles.append({"index": 0, "local_x": 0.0, "mirrored": false,
				"rect": Rect2(t0 * Vector2.ZERO, size0 * _cam_zoom)})
		return tiles
	var size := Vector2(tex.get_width(), tex.get_height()) * ART_SCALE
	var t := layer_transform(factor)
	var view := visible_view_rect().grow(OVERSCAN)
	var inv := t.affine_inverse()
	var left := (inv * view.position).x
	var right := (inv * view.end).x
	var origin := -ART_MARGIN * ART_SCALE
	var first := int(floorf((left - origin) / size.x))
	var last := int(floorf((right - origin) / size.x))
	for k in range(first, last + 1):
		var x := origin + float(k) * size.x
		var p0 := t * Vector2(x, 0.0)
		var p1 := t * Vector2(x + size.x, size.y)
		tiles.append({
			"index": k,
			"local_x": x,
			"mirrored": posmod(k, 2) == 1,
			"rect": Rect2(p0, p1 - p0),
		})
	return tiles


func _draw_layer_seamless(tex: Texture2D, factor: float, tint: Color = Color.WHITE, from_native_y: float = 0.0) -> void:
	var t := layer_transform(factor)
	var w := float(tex.get_width()) * ART_SCALE
	var h := float(tex.get_height()) * ART_SCALE
	var y := from_native_y * ART_SCALE
	for tile in layer_tiles(tex, factor):
		var x: float = tile["local_x"]
		if bool(tile["mirrored"]):
			var mirror := Transform2D(Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(x + w, 0.0))
			draw_set_transform_matrix(t * mirror)
		else:
			draw_set_transform_matrix(t * Transform2D(Vector2.RIGHT, Vector2.DOWN, Vector2(x, 0.0)))
		if from_native_y <= 0.0:
			draw_texture_rect(tex, Rect2(0.0, 0.0, w, h), false, tint)
		else:
			draw_texture_rect_region(tex, Rect2(0.0, y, w, h - y),
				Rect2(0.0, from_native_y, float(tex.get_width()), float(tex.get_height()) - from_native_y), tint)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Fills the strips revealed above and below the artwork when zooming out, and
## the rest of a portrait phone, by mirroring the sky and the sand vertically.
func _draw_vertical_extensions(sky_tint: Color, podium_tint: Color) -> void:
	var view := visible_view_rect().grow(8.0)
	var t := layer_transform(PARALLAX_SKY)
	var top := (t * Vector2(0.0, 0.0)).y
	var bottom := (t * Vector2(0.0, HEIGHT)).y
	if view.position.y < top:
		_draw_vertical_strip(SKY, PARALLAX_SKY, sky_tint, 0.0, 33.0, top, view.position.y, true)
	if view.end.y > bottom:
		_draw_vertical_strip(PODIUM, PARALLAX_SAND, podium_tint, SAND_NATIVE_Y, float(PODIUM.get_height()) - SAND_NATIVE_Y, bottom, view.end.y, false)
	# Portrait screens have large areas above and below the fighting view.
	# Fade repeated artwork there into calm sky and sand tones.
	var sky_col := Color(0.58, 0.72, 0.82) * sky_tint
	sky_col.a = 1.0
	var sand_col := Color(0.76, 0.59, 0.36) * podium_tint
	sand_col.a = 1.0
	if view.position.y < -120.0:
		_draw_vertical_fade(view, 0.0, -240.0, sky_col)
	if view.end.y > HEIGHT + 120.0:
		_draw_vertical_fade(view, HEIGHT, HEIGHT + 160.0, sand_col)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_vertical_fade(view: Rect2, start_y: float, end_y: float, col: Color) -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var clear := Color(col.r, col.g, col.b, 0.0)
	var x0 := view.position.x
	var x1 := view.end.x
	draw_polygon(PackedVector2Array([Vector2(x0, start_y), Vector2(x1, start_y), Vector2(x1, end_y), Vector2(x0, end_y)]),
		PackedColorArray([clear, clear, col, col]))
	if end_y < start_y and view.position.y < end_y:
		draw_rect(Rect2(x0, view.position.y, view.size.x, end_y - view.position.y), col)
	elif end_y > start_y and view.end.y > end_y:
		draw_rect(Rect2(x0, end_y, view.size.x, view.end.y - end_y), col)


func _draw_vertical_strip(tex: Texture2D, factor: float, tint: Color, src_y: float, src_h: float, edge: float, limit: float, upward: bool) -> void:
	var h := src_h * ART_SCALE * _cam_zoom
	var count := int(ceilf(absf(limit - edge) / h))
	for tile in layer_tiles(tex, factor):
		var r: Rect2 = tile["rect"]
		var mirrored: bool = tile["mirrored"]
		for k in count:
			var flip := k % 2 == 0
			var y0 := edge - float(k + 1) * h if upward else edge + float(k) * h
			var sx := -1.0 if mirrored else 1.0
			var sy := -1.0 if flip else 1.0
			var origin := Vector2(r.end.x if mirrored else r.position.x, y0 + h if flip else y0)
			draw_set_transform_matrix(Transform2D(Vector2(sx, 0.0), Vector2(0.0, sy), origin))
			draw_texture_rect_region(tex, Rect2(0.0, 0.0, r.size.x, h),
				Rect2(0.0, src_y, float(tex.get_width()), src_h), tint)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Screen rectangle of the visible pulvinar nearest the centre of the view.
func oval_native_to_world(p: Vector2) -> Vector2:
	return Vector2(p.x * ART_SCALE, FLOOR_Y + (p.y - float(_oval.get("floor_native_y", 827.0))) * ART_SCALE)


func oval_native_rect_to_screen(values: Array) -> Rect2:
	var p := oval_native_to_world(Vector2(float(values[0]), float(values[1])))
	var size := Vector2(float(values[2]), float(values[3])) * ART_SCALE
	return Rect2(world_to_screen(p), size * _cam_zoom)


func _oval_origin_x(layer: int) -> float:
	var base := WIDTH * 0.5 - _cam_x * _cam_zoom
	if layer != 0:
		return base
	var sky_cam := world_center_x() + (_cam_x - world_center_x()) * OVAL_SKY_PARALLAX
	var x := WIDTH * 0.5 - sky_cam * _cam_zoom
	var view := visible_view_rect()
	var w := world_width() * _cam_zoom
	# Keep the sky within the same single panorama; never repeat it.
	var left_limit := maxf(view.position.x, base)
	var right_limit := minf(view.end.x, base + w)
	return clampf(x, right_limit - w, left_limit)


func single_oval_tile(layer: int, k: int) -> Dictionary:
	var tex: Texture2D = _oval_textures[layer][k]
	var x := float(k) * float(_oval["tile_width"]) * ART_SCALE
	var y := oval_native_to_world(Vector2(0.0, float(_oval["layers"][layer]["y"]))).y
	var origin := Vector2(_oval_origin_x(layer) + x * _cam_zoom,
		FLOOR_Y + (y - FLOOR_Y) * _cam_zoom)
	var size := Vector2(tex.get_width(), tex.get_height()) * ART_SCALE * _cam_zoom
	return {"index": k, "local_x": x, "mirrored": false, "rect": Rect2(origin, size)}


func _draw_live_3d() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var view3d := visible_view_rect()
	if _backdrop_3d.current_view_rect() != view3d:
		_backdrop_3d.sync_camera(_cam_x, _cam_zoom, world_center_x(), view3d)
	var vp_tex := _backdrop_3d.get_texture()
	if vp_tex != null:
		draw_texture_rect(vp_tex, view3d, false)


func _draw_live3d_loading_badge() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var font := ThemeDB.fallback_font
	if font == null:
		return
	var venue_name := str(HistoricalData.get_amphitheatre(arena_id).get("name", arena_id.capitalize()))
	var pct := int(roundf(_backdrop_3d.get_load_progress() * 100.0))
	var label := "Loading %s... %d%%" % [venue_name, pct] if pct > 0 else "Loading %s..." % venue_name
	var font_size := 15
	var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pad_x := 16.0
	var box_w := maxf(text_size.x + pad_x * 2.0, 170.0)
	var box_h := 32.0
	var box := Rect2((WIDTH - box_w) * 0.5, OVAL_HUD_BOTTOM + 10.0, box_w, box_h)
	draw_rect(box, Color(0.10, 0.08, 0.06, 0.78), true)
	draw_rect(box, Color(0.84, 0.69, 0.42, 0.72), false, 1.5)
	var prog := clampf(_backdrop_3d.get_load_progress(), 0.0, 1.0)
	if prog > 0.0:
		draw_rect(Rect2(box.position.x + 2.0, box.end.y - 3.5, (box.size.x - 4.0) * prog, 2.5), Color(0.90, 0.74, 0.40, 0.90), true)
	var baseline_y := box.position.y + (box_h + font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5 - 1.0
	draw_string(font, Vector2(box.position.x + (box_w - text_size.x) * 0.5, baseline_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.96, 0.91, 0.80, 0.95))


func _draw_single_oval() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if is_live_3d():
		_draw_live_3d()
		return
	var view := visible_view_rect().grow(8.0)
	draw_rect(view, OVAL_EDGE_COLOR)
	var left := WIDTH * 0.5 - _cam_x * _cam_zoom
	var right := left + world_width() * _cam_zoom
	var top := world_to_screen(oval_native_to_world(Vector2.ZERO)).y
	var bottom := world_to_screen(oval_native_to_world(Vector2(0.0, float(_oval["native_height"])))).y
	if view.position.y < top:
		draw_rect(Rect2(left, view.position.y, right - left, top - view.position.y), Color(0.30, 0.52, 0.75))
	if view.end.y > bottom:
		# Continue the sand below the reduced-height view without repeating the arena.
		draw_rect(Rect2(left, bottom - 1.0, right - left, view.end.y - bottom + 1.0), Color(0.84, 0.66, 0.41))
		var sand_tiles: Array = _oval_textures[3]
		for k in sand_tiles.size():
			var tex: Texture2D = sand_tiles[k]
			var r: Rect2 = single_oval_tile(3, k)["rect"]
			if r.end.x < view.position.x or r.position.x > view.end.x:
				continue
			var strip_h := minf(16.0, float(tex.get_height()))
			var draw_h := strip_h * ART_SCALE * _cam_zoom
			var y := bottom
			var flip := true
			while y < view.end.y:
				# Mirror only the sand texture vertically; architecture is never repeated.
				if flip:
					draw_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2(0, -1), Vector2(r.position.x, y + draw_h)))
				else:
					draw_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2.DOWN, Vector2(r.position.x, y)))
				var src_y := float(tex.get_height()) - strip_h
				draw_texture_rect_region(tex, Rect2(0, 0, r.size.x, draw_h),
					Rect2(0, src_y, float(tex.get_width()), strip_h))
				y += draw_h
				flip = not flip
			draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in _oval_textures.size():
		for k in (_oval_textures[i] as Array).size():
			var tile := single_oval_tile(i, k)
			var r: Rect2 = tile["rect"]
			if r.intersects(view):
				# A tiny overlap prevents hairline gaps between adjacent mobile tiles.
				if k < (_oval_textures[i] as Array).size() - 1:
					r.size.x += 0.5
				draw_texture_rect(_oval_textures[i][k] as Texture2D, r, false)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func pulvinar_screen_rect(base: Rect2) -> Rect2:
	if is_single_oval():
		return oval_native_rect_to_screen(_oval["pulvinar"])
	var t := layer_transform(PARALLAX_PODIUM)
	var w := float(PODIUM.get_width()) * ART_SCALE
	var best := Rect2(t * base.position, base.size * _cam_zoom)
	var best_d := INF
	for k in range(-3, 4):
		var r := Rect2(base.position + Vector2(float(k) * w, 0.0), base.size)
		var sr := Rect2(t * r.position, r.size * _cam_zoom)
		var d := absf(sr.get_center().x - WIDTH * 0.5)
		if d < best_d:
			best_d = d
			best = sr
	return best


func _draw_landmark(landmark: String) -> void:
	var shift := 0.0
	draw_set_transform_matrix(layer_transform(PARALLAX_SKY))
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
			draw_rect(Rect2(Vector2(-4000.0 + shift, 148.0), Vector2(WIDTH + 8000.0, 44.0)), Color(0.24, 0.52, 0.74, 0.38))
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
			draw_rect(Rect2(Vector2(-4000.0 + shift, 0.0), Vector2(WIDTH + 8000.0, 190.0)), Color(0.95, 0.66, 0.28, 0.14))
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
	if is_live_3d():
		_draw_live_3d()
		return
	if is_single_oval():
		_draw_single_oval()
		return
	var sky_tint: Color = _theme.get("sky_tint", Color.WHITE)
	var upper_tint: Color = _theme.get("upper_tint", Color.WHITE)
	var velarium_tint: Color = _theme.get("velarium_tint", Color.WHITE)
	var stands_tint: Color = _theme.get("stands_tint", Color.WHITE)
	var podium_tint: Color = _theme.get("podium_tint", Color.WHITE)
	var landmark: String = str(_theme.get("landmark", "none"))

	_draw_vertical_extensions(sky_tint, podium_tint)
	_draw_layer_seamless(SKY, PARALLAX_SKY, sky_tint)
	if landmark != "none":
		_draw_landmark(landmark)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_layer_seamless(UPPER, PARALLAX_UPPER, upper_tint)
	_draw_layer_seamless(VELARIUM[velarium_frame], PARALLAX_UPPER, velarium_tint)
	_draw_layer_seamless(STANDS, PARALLAX_STANDS, stands_tint)
	_draw_layer_seamless(CROWD_CHEER[crowd_frame] if is_excited() else CROWD_IDLE[crowd_frame], PARALLAX_STANDS, Color.WHITE)
	_draw_haze()
	_draw_layer_seamless(PODIUM, PARALLAX_PODIUM, podium_tint)
	# The foreground sand scrolls with the fighters; the podium wall above it
	# moves more slowly.
	_draw_layer_seamless(PODIUM, PARALLAX_SAND, podium_tint, SAND_NATIVE_Y)
	_draw_sand_details()
	_draw_sunlight_and_dust()
	if is_loading_live_3d():
		_draw_live3d_loading_badge()
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_haze() -> void:
	var view := visible_view_rect().grow(OVERSCAN)
	var t := layer_transform(PARALLAX_STANDS)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var bands := 12
	for i in bands:
		var u := float(i) / float(bands - 1)
		var y0 := lerpf(440.0, 604.0, float(i) / float(bands))
		var y1 := lerpf(440.0, 604.0, float(i + 1) / float(bands))
		var a := 0.16 * sin(u * PI * 0.85 + 0.15)
		var sy0 := (t * Vector2(0.0, y0)).y
		var sy1 := (t * Vector2(0.0, y1)).y
		draw_rect(Rect2(view.position.x, sy0, view.size.x, sy1 - sy0), Color(1.0, 0.86, 0.62, maxf(a, 0.0)))


func _pixel_rect(x: float, y: float, w: float, h: float, col: Color) -> void:
	draw_rect(Rect2(_snap(x), _snap(y), w * DETAIL_PIXEL, h * DETAIL_PIXEL), col)


func _draw_sand_details() -> void:
	var t := world_to_screen_transform()
	draw_set_transform_matrix(t)
	var view := visible_view_rect()
	var left := (t.affine_inverse() * view.position).x - 500.0
	var right := (t.affine_inverse() * view.end).x + 500.0
	var dark := Color(0.55, 0.40, 0.22, 0.20)
	var light := Color(1.0, 0.91, 0.69, 0.25)
	var chalk := Color(1.0, 0.95, 0.80, 0.20)

	# Faint curved rake marks, fixed in world space across the fighting floor.
	var spacing := 470.0
	var first := int(floorf((left - WORLD_LEFT) / spacing)) - 1
	var last := int(ceilf((right - WORLD_LEFT) / spacing)) + 1
	for k in range(first, last + 1):
		var cx := WORLD_LEFT + (float(k) + 0.5) * spacing
		for ring in 3:
			var rx := 150.0 + float(ring) * 55.0
			var ry := 13.0 + float(ring) * 9.0
			var cy := 657.0
			for j in 48:
				var angle := TAU * float(j) / 48.0
				var x := cx + cos(angle) * rx
				var y := cy + sin(angle) * ry
				if y < SAND_NATIVE_Y * ART_SCALE + 4.0 or y > HEIGHT - 3.0:
					continue
				_pixel_rect(x, y, 5.0, 1.0, chalk if ring == 1 else dark)

	# Short perspective furrows spreading toward the foreground.
	for d in _sand_details:
		var x: float = d["x"]
		if x < left or x > right:
			continue
		var y: float = d["y"]
		var kind: int = d["kind"]
		var n := float(d["size"])
		match kind:
			0, 1:
				var slope := (x - WORLD_CENTER_X) / WORLD_WIDTH
				for j in 4:
					_pixel_rect(x + float(j) * (4.0 + slope * 5.0) * DETAIL_PIXEL, y + float(j) * DETAIL_PIXEL * 0.5, 4.0, 1.0, dark if kind == 0 else light)
			2, 3:
				_pixel_rect(x, y, n + 1.0, 1.0, Color(0.48, 0.34, 0.19, 0.38))
				_pixel_rect(x, y - DETAIL_PIXEL, n, 1.0, Color(0.96, 0.84, 0.59, 0.48))
			4:
				var tuft := Color(0.62, 0.49, 0.25, 0.42)
				_pixel_rect(x, y, 1.0, 1.0, tuft)
				_pixel_rect(x - DETAIL_PIXEL, y - DETAIL_PIXEL, 1.0, 1.0, tuft)
				_pixel_rect(x + DETAIL_PIXEL, y - 2.0 * DETAIL_PIXEL, 1.0, 2.0, tuft)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_sunlight_and_dust() -> void:
	var t := layer_transform(PARALLAX_DUST)
	draw_set_transform_matrix(t)
	var view := visible_view_rect()
	var inv := t.affine_inverse()
	var left := (inv * view.position).x - 700.0
	var right := (inv * view.end).x + 700.0

	# Soft diagonal sunbeams, each made of nested translucent strips.
	for i in range(-3, 6):
		var x := float(i) * 430.0 + 120.0
		if x < left - 500.0 or x > right + 500.0:
			continue
		var pulse := 0.85 + 0.15 * sin(_time * 0.45 + float(i) * 1.7)
		for layer in 3:
			var spread := 1.0 - float(layer) * 0.28
			var w0 := 95.0 * spread
			var w1 := 230.0 * spread
			var pts := PackedVector2Array([
				Vector2(x - w0 * 0.5, 0.0),
				Vector2(x + w0 * 0.5, 0.0),
				Vector2(x + 300.0 + w1 * 0.5, FLOOR_Y),
				Vector2(x + 300.0 - w1 * 0.5, FLOOR_Y),
			])
			var top_col := Color(1.0, 0.91, 0.66, 0.045 * pulse)
			var bot_col := Color(1.0, 0.91, 0.66, 0.008 * pulse)
			draw_polygon(pts, PackedColorArray([top_col, top_col, bot_col, bot_col]))

	for i in 90:
		var base_x := float((i * 397) % 3000) - 700.0
		var base_y := 90.0 + float((i * 173) % 550)
		var x := base_x + sin(_time * 0.23 + float(i) * 1.31) * 38.0 + cos(_time * 0.17 + float(i)) * 30.0
		var y := base_y + cos(_time * 0.31 + float(i) * 0.77) * 18.0
		if x < left or x > right:
			continue
		var alpha := 0.22 + 0.20 * (0.5 + 0.5 * sin(_time * 1.1 + float(i) * 2.1))
		_pixel_rect(x, y, 1.0, 1.0, Color(1.0, 0.87, 0.55, alpha))
	draw_set_transform_matrix(Transform2D.IDENTITY)

class_name Arena3DBackdrop
extends Node
## Job 91 Live-3D (HD-2D) arena backdrop controller.
##
## Renders a baked 1:1 low-poly Roman amphitheatre GLB inside a crisp pixel-art
## SubViewport (gl_compatibility / WebGL2 safe) using Wim's chosen cinematic
## camera: 1.4 m height, 50 mm full-frame lens, +12 deg upward pitch, with
## exact vertical frustum shift so Z = 0 on the 3D sand floor locks to
## Arena.FLOOR_Y (661.0) at every zoom and horizontal position.

## ASSUMED: 640x360 SubViewport upscaled 2x with TEXTURE_FILTER_NEAREST gives
## crisp HD-2D Option 3 pixel edges while keeping far arches & 1:1 crowd readable.
const VIEWPORT_SIZE := Vector2i(640, 360)

## Wim's chosen cinematic camera (28 Dec 2026): 1.4 m height, 50 mm lens, +12 deg up.
const CAMERA_HEIGHT_M := 1.4
const CAMERA_LENS_MM := 50.0
const CAMERA_TILT_DEG := 12.0
const SENSOR_WIDTH_MM := 36.0
const SENSOR_HEIGHT_16_9_MM := 20.25
## ASSUMED: 1:1 fighter metric scale on the fighting line (1.72 m = 249.4 px at zoom 1.0).
const SCREEN_PX_PER_M := 145.0
## ASSUMED: subtle physical Z-dolly as fighters separate from close to wide framing.
const DOLLY_EXTRA_M := 0.85
## ASSUMED: camera near/far planes sized for 50x48 m Colosseum + Rome skyline (~260 m).
const CAMERA_NEAR_M := 0.5
const CAMERA_FAR_M := 360.0
## ASSUMED: clamp camera X comfortably inside Porta Sanavivaria / Porta Libitinaria.
const CAMERA_MAX_X_M := 22.0

var viewport: SubViewport = null
var world_root: Node3D = null
var camera: Camera3D = null
var world_env: WorldEnvironment = null
var arena_instance: Node3D = null
var glb_path: String = ""
var is_loaded: bool = false

var _last_cam_x_m: float = 0.0
var _last_cam_zoom: float = 0.72
var _last_floor_screen_y: float = Arena.FLOOR_Y


func _ready() -> void:
	_ensure_rig()


func _ensure_rig() -> void:
	if viewport != null:
		return
	viewport = SubViewport.new()
	viewport.name = "Arena3DViewport"
	viewport.size = VIEWPORT_SIZE
	viewport.own_world_3d = true
	viewport.transparent_bg = false
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.use_hdr_2d = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	world_root = Node3D.new()
	world_root.name = "WorldRoot"
	viewport.add_child(world_root)

	# Warm Mediterranean sky (gl_compatibility / WebGL2 safe — no SSAO/SSR/glow).
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.24, 0.47, 0.76, 1.0)
	sky_mat.sky_horizon_color = Color(0.76, 0.84, 0.90, 1.0)
	sky_mat.sky_curve = 0.22
	sky_mat.ground_bottom_color = Color(0.72, 0.56, 0.35, 1.0)
	sky_mat.ground_horizon_color = Color(0.84, 0.72, 0.52, 1.0)
	sky_mat.sun_angle_max = 18.0

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world_env = WorldEnvironment.new()
	world_env.name = "MediterraneanEnv"
	world_env.environment = env
	world_root.add_child(world_env)

	camera = Camera3D.new()
	camera.name = "ArenaCamera3D"
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.current = true
	world_root.add_child(camera)


func load_arena_glb(path: String) -> bool:
	_ensure_rig()
	clear_arena()
	glb_path = path
	if path.is_empty() or not ResourceLoader.exists(path):
		return false
	var res := load(path)
	if res == null:
		return false
	if not (res is PackedScene):
		return false
	var inst: Node = (res as PackedScene).instantiate()
	if inst == null or not (inst is Node3D):
		if inst != null:
			inst.queue_free()
		return false
	arena_instance = inst as Node3D
	arena_instance.name = "ArenaMeshRoot"
	world_root.add_child(arena_instance)
	is_loaded = true
	sync_camera(0.0, 0.72, 0.0)
	return true


func clear_arena() -> void:
	is_loaded = false
	glb_path = ""
	if arena_instance != null and is_instance_valid(arena_instance):
		arena_instance.queue_free()
	arena_instance = null


func get_texture() -> ViewportTexture:
	if viewport == null or not is_loaded:
		return null
	return viewport.get_texture()


## Exact 3D camera distance along +Z so 1 m on the fighting line (Z = 0)
## maps to exactly SCREEN_PX_PER_M * cam_zoom screen pixels with +12 deg tilt.
static func compute_camera_distance_m(cam_zoom: float) -> float:
	var tilt_rad := deg_to_rad(CAMERA_TILT_DEG)
	var base_depth := (CAMERA_LENS_MM / SENSOR_WIDTH_MM * Arena.WIDTH) / SCREEN_PX_PER_M
	# Subtle physical Z-dolly when widening from close (0.72) to wide (0.70)
	var wide_t := clampf((Arena.OVAL_ZOOM_CLOSE - cam_zoom) / maxf(Arena.OVAL_ZOOM_CLOSE - Arena.OVAL_ZOOM_WIDE, 0.001), 0.0, 1.0)
	var depth := base_depth + DOLLY_EXTRA_M * wide_t
	return (depth + CAMERA_HEIGHT_M * sin(tilt_rad)) / cos(tilt_rad)


## Syncs the 3D camera to Arena's 2D camera state.
## cam_x_world: Arena._cam_x in 2D world pixels
## cam_zoom: Arena._cam_zoom (0.70..0.72 in single-oval mode)
## world_center_x: Arena.world_center_x() in 2D world pixels (4000.0 for Colosseum)
func sync_camera(cam_x_world: float, cam_zoom: float, world_center_x: float) -> void:
	if camera == null:
		return
	var safe_zoom := maxf(cam_zoom, 0.25)
	var cam_x_m := clampf((cam_x_world - world_center_x) / SCREEN_PX_PER_M, -CAMERA_MAX_X_M, CAMERA_MAX_X_M)
	var cam_z_m := compute_camera_distance_m(safe_zoom)
	var tilt_rad := deg_to_rad(CAMERA_TILT_DEG)

	camera.position = Vector3(cam_x_m, CAMERA_HEIGHT_M, cam_z_m)
	camera.rotation = Vector3(tilt_rad, 0.0, 0.0)

	# Forward depth d and vertical offset y_c of the fighting-line point (cam_x_m, 0, 0)
	# in camera local coordinates (camera pitched UP by +CAMERA_TILT_DEG from -Z).
	var d := cam_z_m * cos(tilt_rad) - CAMERA_HEIGHT_M * sin(tilt_rad)
	var y_c := -CAMERA_HEIGHT_M * cos(tilt_rad) - cam_z_m * sin(tilt_rad)

	# Match 1 m at Z = 0 to exactly SCREEN_PX_PER_M * safe_zoom screen pixels
	# even with subtle physical Z-dolly: scale frustum height inversely with d/base_depth.
	var base_depth := (CAMERA_LENS_MM / SENSOR_WIDTH_MM * Arena.WIDTH) / SCREEN_PX_PER_M
	var tan_half_vfov := (SENSOR_HEIGHT_16_9_MM * 0.5 / CAMERA_LENS_MM) / safe_zoom * (base_depth / maxf(d, 0.1))
	var frustum_size := 2.0 * CAMERA_NEAR_M * tan_half_vfov

	# Vertical lens shift (identical to Blender's shift_y) so (cam_x_m, 0, 0)
	# lands at exactly Arena.FLOOR_Y (661.0 / 720.0) on screen.
	var y_ndc_target := 1.0 - 2.0 * (Arena.FLOOR_Y / Arena.HEIGHT)
	var frustum_offset_y := (y_c / maxf(d, 0.1)) * CAMERA_NEAR_M - y_ndc_target * (frustum_size * 0.5)

	camera.set_frustum(frustum_size, Vector2(0.0, frustum_offset_y), CAMERA_NEAR_M, CAMERA_FAR_M)

	_last_cam_x_m = cam_x_m
	_last_cam_zoom = safe_zoom
	_last_floor_screen_y = projected_floor_screen_y()


## Projects the fighting-line point directly in front of the camera to 1280x720 screen Y.
func projected_floor_screen_y() -> float:
	if camera == null or viewport == null:
		return Arena.FLOOR_Y
	var p := camera.unproject_position(Vector3(_last_cam_x_m, 0.0, 0.0))
	return p.y * (Arena.HEIGHT / float(VIEWPORT_SIZE.y))


## Projects a 1 m horizontal segment on the fighting line (Z = 0) to 1280x720 screen pixels.
func projected_px_per_m() -> float:
	if camera == null or viewport == null:
		return SCREEN_PX_PER_M * _last_cam_zoom
	var p0 := camera.unproject_position(Vector3(_last_cam_x_m, 0.0, 0.0))
	var p1 := camera.unproject_position(Vector3(_last_cam_x_m + 1.0, 0.0, 0.0))
	return absf(p1.x - p0.x) * (Arena.WIDTH / float(VIEWPORT_SIZE.x))


func camera_x_meters() -> float:
	return _last_cam_x_m

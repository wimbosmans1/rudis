class_name Arena3DBackdrop
extends Node
## Job 91 Live-3D (HD-2D) arena backdrop controller.
##
## Renders a baked 1:1 Roman amphitheatre GLB inside a crisp HD-2D pixel-art
## SubViewport (gl_compatibility / WebGL2 safe) using Wim's chosen cinematic
## camera: 1.4 m height, 50 mm full-frame lens, +12 deg upward pitch, with
## exact asymmetric frustum shift so the 3D arena fills the entire visible
## device screen (including iPhone 17 Pro 19.5:9 landscape behind touch strips)
## while Z = 0 on the 3D sand floor stays locked to Arena.FLOOR_Y (661.0).

## 960x540 base 16:9 SubViewport (expands dynamically to ~1174x540 on iPhone 17 Pro
## landscape) with TEXTURE_FILTER_NEAREST: 2.25x sharper masonry, reliefs, crowd &
## sand detail while preserving crisp HD-2D pixel-art edges on mobile WebGL2.
const VIEWPORT_SIZE := Vector2i(960, 540)

## Wim's chosen cinematic camera (28 Dec 2026): 1.4 m height, 50 mm lens, +12 deg up.
const CAMERA_HEIGHT_M := 1.4
const CAMERA_LENS_MM := 50.0
const CAMERA_TILT_DEG := 12.0
const SENSOR_WIDTH_MM := 36.0
const SENSOR_HEIGHT_16_9_MM := 20.25
## 1:1 fighter metric scale on the fighting line (1.72 m = 249.4 px at zoom 1.0).
const SCREEN_PX_PER_M := 145.0
## Subtle physical Z-dolly as fighters separate from close to wide framing.
const DOLLY_EXTRA_M := 0.85
## Camera near/far planes sized for 50x48 m Colosseum + Rome skyline (~260 m).
const CAMERA_NEAR_M := 0.45
const CAMERA_FAR_M := 360.0
## Keep camera strictly inside the 50x48 m near ellipse wall (y_wall=14.66 m > z_cam).
const CAMERA_MAX_X_M := 19.8

const SAND_DETAIL_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D macro_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D detail_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float detail_strength : hint_range(0.0, 0.6) = 0.38;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 macro = texture(macro_tex, UV).rgb;
	// Dual-octave rotated world-space sampling eliminates visible tiling while
	// giving crisp perspective-accurate sand grain, rake furrows & micro-pebbles.
	vec2 p = v_world_pos.xz;
	vec2 uv1 = p * 0.44;
	vec2 uv2 = vec2(p.x * 0.21 - p.y * 0.14, p.x * 0.14 + p.y * 0.21);
	float d1 = texture(detail_tex, uv1).r - 0.5;
	float d2 = texture(detail_tex, uv2).g - 0.5;
	float peb = texture(detail_tex, uv1 * 1.35 + vec2(0.37, 0.19)).b - 0.5;

	// Fade high-frequency grain gently with distance from camera to avoid moire.
	float dist = length(v_world_pos - CAMERA_POSITION_WORLD);
	float fade = clamp(1.18 - dist / 46.0, 0.18, 1.0);
	float grain = (d1 * 0.58 + d2 * 0.42 + peb * 0.36) * detail_strength * fade;

	// Subtle warm sunlit highlights & cool-ochre micro-shadows in grain crevices.
	vec3 col = macro * (1.0 + grain);
	col.r += max(grain, 0.0) * 0.06;
	col.b -= max(-grain, 0.0) * 0.04;
	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
}
"""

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
var _last_view_rect: Rect2 = Rect2(0.0, 0.0, Arena.WIDTH, Arena.HEIGHT)
static var _sand_detail_tex: ImageTexture = null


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


static func _get_sand_detail_texture() -> ImageTexture:
	if _sand_detail_tex != null:
		return _sand_detail_tex
	var size := 512
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91042
	# Build seamless periodic fine grain (R), raked/trampled waves (G), and micro-pebbles (B)
	var raw_r := PackedFloat32Array()
	var raw_b := PackedFloat32Array()
	raw_r.resize(size * size)
	raw_b.resize(size * size)
	for i in range(size * size):
		raw_r[i] = rng.randf_range(-1.0, 1.0)
		var roll := rng.randf()
		if roll < 0.018:
			raw_b[i] = -1.0   # dark micro-pebble
		elif roll > 0.985:
			raw_b[i] = 0.95   # pale quartz/travertine speck
		else:
			raw_b[i] = rng.randf_range(-0.12, 0.12)

	for y in range(size):
		var fy := float(y) / float(size)
		var ym := (y - 1 + size) % size
		var yp := (y + 1) % size
		for x in range(size):
			var fx := float(x) / float(size)
			var xm := (x - 1 + size) % size
			var xp := (x + 1) % size
			var idx := y * size + x
			# Crisp fine grain with slight 3x3 tactile coherence
			var g_val := 0.52 * raw_r[idx] + 0.12 * (raw_r[y * size + xm] + raw_r[y * size + xp] + raw_r[ym * size + x] + raw_r[yp * size + x])
			# Seamless raked furrows + organic trampled ripples
			var rake := 0.34 * sin(TAU * (fy * 6.0 + 0.18 * sin(TAU * fx * 2.0))) + 0.22 * sin(TAU * (fx * 3.0 + fy * 2.0))
			var peb := 0.65 * raw_b[idx] + 0.0875 * (raw_b[y * size + xm] + raw_b[y * size + xp] + raw_b[ym * size + x] + raw_b[yp * size + x])
			var r := clampf(0.5 + g_val * 0.48, 0.0, 1.0)
			var g := clampf(0.5 + rake * 0.48 + g_val * 0.16, 0.0, 1.0)
			var b := clampf(0.5 + peb * 0.48, 0.0, 1.0)
			img.set_pixel(x, y, Color(r, g, b))
	img.generate_mipmaps()
	_sand_detail_tex = ImageTexture.create_from_image(img)
	return _sand_detail_tex


func _apply_sand_detail_shader(root_node: Node) -> void:
	if root_node is MeshInstance3D:
		var mi := root_node as MeshInstance3D
		if "sand" in mi.name.to_lower() and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var orig_mat := mi.get_active_material(0)
			var macro_tex: Texture2D = null
			if orig_mat is BaseMaterial3D:
				macro_tex = (orig_mat as BaseMaterial3D).albedo_texture
			if macro_tex != null:
				var sh := Shader.new()
				sh.code = SAND_DETAIL_SHADER_CODE
				var smat := ShaderMaterial.new()
				smat.shader = sh
				smat.set_shader_parameter("macro_tex", macro_tex)
				smat.set_shader_parameter("detail_tex", _get_sand_detail_texture())
				smat.set_shader_parameter("detail_strength", 0.38)
				mi.set_surface_override_material(0, smat)
	for child in root_node.get_children():
		_apply_sand_detail_shader(child)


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
	_apply_sand_detail_shader(arena_instance)
	is_loaded = true
	sync_camera(0.0, 0.72, 0.0, Rect2(0.0, 0.0, Arena.WIDTH, Arena.HEIGHT))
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


## Syncs the 3D camera & SubViewport aspect to Arena's 2D camera state and full
## visible device rect (filling iPhone 17 Pro 19.5:9 landscape edge-to-edge while
## keeping Z = 0 locked to Arena.FLOOR_Y and X = cam_x locked to Arena.WIDTH * 0.5).
func sync_camera(cam_x_world: float, cam_zoom: float, world_center_x: float, view_rect: Rect2 = Rect2(0.0, 0.0, Arena.WIDTH, Arena.HEIGHT)) -> void:
	if camera == null or viewport == null:
		return
	var safe_zoom := maxf(cam_zoom, 0.25)
	var vr := view_rect
	if vr.size.x < 10.0 or vr.size.y < 10.0:
		vr = Rect2(0.0, 0.0, Arena.WIDTH, Arena.HEIGHT)
	_last_view_rect = vr

	# Dynamically size SubViewport to match visible screen aspect at crisp 540p density
	var target_h := clampi(int(roundf(float(VIEWPORT_SIZE.y) * (vr.size.y / Arena.HEIGHT))), 360, 810)
	var target_w := clampi(int(roundf(float(target_h) * (vr.size.x / vr.size.y))), 640, 1600)
	if viewport.size.x != target_w or viewport.size.y != target_h:
		viewport.size = Vector2i(target_w, target_h)

	var cam_x_m := clampf((cam_x_world - world_center_x) / SCREEN_PX_PER_M, -CAMERA_MAX_X_M, CAMERA_MAX_X_M)
	var cam_z_m := compute_camera_distance_m(safe_zoom)
	var tilt_rad := deg_to_rad(CAMERA_TILT_DEG)

	camera.position = Vector3(cam_x_m, CAMERA_HEIGHT_M, cam_z_m)
	camera.rotation = Vector3(tilt_rad, 0.0, 0.0)

	# Forward depth d and vertical offset y_c of the fighting-line point (cam_x_m, 0, 0)
	# in camera local coordinates (camera pitched UP by +CAMERA_TILT_DEG from -Z).
	var d := cam_z_m * cos(tilt_rad) - CAMERA_HEIGHT_M * sin(tilt_rad)
	var y_c := -CAMERA_HEIGHT_M * cos(tilt_rad) - cam_z_m * sin(tilt_rad)

	# Match 1 m at Z = 0 to exactly SCREEN_PX_PER_M * safe_zoom pixels in Main space,
	# scaled vertically to span vr.size.y instead of only Arena.HEIGHT.
	var base_depth := (CAMERA_LENS_MM / SENSOR_WIDTH_MM * Arena.WIDTH) / SCREEN_PX_PER_M
	var tan_half_vfov := (SENSOR_HEIGHT_16_9_MM * 0.5 / CAMERA_LENS_MM) / safe_zoom * (base_depth / maxf(d, 0.1))
	var frustum_size := 2.0 * CAMERA_NEAR_M * tan_half_vfov * (vr.size.y / Arena.HEIGHT)

	# Asymmetric frustum shifts so (cam_x_m, 0, 0) lands at exactly
	# (Arena.WIDTH * 0.5, Arena.FLOOR_Y) inside vr, even with asymmetric phone strips.
	var x_ndc_target := 2.0 * ((Arena.WIDTH * 0.5 - vr.position.x) / vr.size.x) - 1.0
	var aspect := float(viewport.size.x) / float(viewport.size.y)
	var frustum_offset_x := -x_ndc_target * (frustum_size * aspect * 0.5)

	var y_ndc_target := 1.0 - 2.0 * ((Arena.FLOOR_Y - vr.position.y) / vr.size.y)
	var frustum_offset_y := (y_c / maxf(d, 0.1)) * CAMERA_NEAR_M - y_ndc_target * (frustum_size * 0.5)

	camera.set_frustum(frustum_size, Vector2(frustum_offset_x, frustum_offset_y), CAMERA_NEAR_M, CAMERA_FAR_M)

	_last_cam_x_m = cam_x_m
	_last_cam_zoom = safe_zoom
	_last_floor_screen_y = projected_floor_screen_y()


## Projects the fighting-line point directly in front of the camera to Main-space Y.
func projected_floor_screen_y() -> float:
	if camera == null or viewport == null:
		return Arena.FLOOR_Y
	var p := camera.unproject_position(Vector3(_last_cam_x_m, 0.0, 0.0))
	return _last_view_rect.position.y + p.y * (_last_view_rect.size.y / float(viewport.size.y))


## Projects a 1 m horizontal segment on the fighting line (Z = 0) to Main-space pixels.
func projected_px_per_m() -> float:
	if camera == null or viewport == null:
		return SCREEN_PX_PER_M * _last_cam_zoom
	var p0 := camera.unproject_position(Vector3(_last_cam_x_m, 0.0, 0.0))
	var p1 := camera.unproject_position(Vector3(_last_cam_x_m + 1.0, 0.0, 0.0))
	return absf(p1.x - p0.x) * (_last_view_rect.size.x / float(viewport.size.x))


func camera_x_meters() -> float:
	return _last_cam_x_m


func current_view_rect() -> Rect2:
	return _last_view_rect

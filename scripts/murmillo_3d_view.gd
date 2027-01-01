class_name Murmillo3DView
extends Node3D
## Job 102: Real-time 3D Murmillo fighter rendered inside Arena3DBackdrop's
## Live-3D SubViewport (gl_compatibility / WebGL2 safe).
##
## Driven directly by the existing 2D Fighter's combat state (position, facing,
## attacks, blocks, hurt, fall, get-up, verdict poses) at exact 1:1 metric
## scale (145 px/m on Z = 0, Y = 0 on the 3D arena sand).

const GLB_PATH := "res://assets/3d/murmillo_3d.glb"
const BLEND_TIME := 0.12
const STRIDE_ADVANCE_M := 1.10
const STRIDE_RETREAT_M := 1.00
const WALK_ANIM_DUR_S := 0.72

## Option 3 Painterly Toon / Cel shader (gl_compatibility / WebGL2 safe).
## Warm Mediterranean sunlight, terracotta-umber shadows, crisp bronze glints,
## and subtle rim light so the 3D Murmillo blends naturally into the Option 3
## amphitheatres without raw plastic 3D shading.
const PAINTERLY_TOON_SHADER := """
shader_type spatial;
render_mode cull_back, ambient_light_disabled;

uniform vec4 base_color : source_color = vec4(0.64, 0.39, 0.24, 1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform bool use_albedo_tex = false;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.65;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 col = base_color.rgb;
	if (use_albedo_tex) {
		col = texture(albedo_tex, UV).rgb;
	} else {
		// Deepen sRGB-to-linear warmth so skin, bronze, and crimson match Option 3 saturation
		col = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(1.22));
	}
	// Subtle dark-umber silhouette ink edge matching Option 3 pixel-art outlines
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float ink = smoothstep(0.26, 0.08, ndv);
	col = mix(col, vec3(0.11, 0.07, 0.05), ink * 0.72);
	col = mix(col, vec3(1.0, 0.96, 0.88), hit_flash * 0.82);
	ALBEDO = col;
	METALLIC = metallic_val;
	ROUGHNESS = roughness_val;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// 3-step painterly Option 3 ramp: deep terracotta shadow -> warm midtone -> golden sun highlight
	float band1 = smoothstep(-0.10, 0.06, ndl);
	float band2 = smoothstep(0.42, 0.56, ndl);
	float lit = mix(0.24, mix(0.62, 0.98, band2), band1);
	vec3 shadow_tint = vec3(0.68, 0.50, 0.44);
	vec3 sun_tint = vec3(1.02, 0.95, 0.84);
	vec3 tint = mix(shadow_tint, sun_tint, band1);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * lit * tint * 0.76;

	// Crisp bronze/steel specular glint
	vec3 half_v = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_v), 0.0);
	float spec_pow = mix(16.0, 64.0, 1.0 - roughness_val);
	float spec = smoothstep(0.48, 0.65, pow(ndh, spec_pow));
	float spec_strength = mix(0.05, 0.52, metallic_val);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec * spec_strength;
}
"""

const SHADOW_DISC_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float r = length(d);
	float a = smoothstep(1.0, 0.22, r) * 0.58;
	ALBEDO = vec3(0.14, 0.09, 0.05);
	ALPHA = a;
}
"""

var model_root: Node3D = null
var anim_player: AnimationPlayer = null
var _sun_light: DirectionalLight3D = null
var _fill_light: DirectionalLight3D = null
var _shadow_disc: MeshInstance3D = null
var _shader_mats: Array[ShaderMaterial] = []
var _is_loaded: bool = false
var _current_anim: String = ""
var _prev_x_m: float = 0.0
var _has_prev_x: bool = false
var _last_state: int = -1
var _last_attack_id: int = -1


func _ready() -> void:
	_ensure_loaded()


func is_loaded() -> bool:
	return _is_loaded


func _ensure_loaded() -> void:
	if _is_loaded:
		return
	if not ResourceLoader.exists(GLB_PATH):
		push_warning("Murmillo3DView: missing GLB at %s" % GLB_PATH)
		return
	var packed := load(GLB_PATH) as PackedScene
	if packed == null:
		push_warning("Murmillo3DView: failed to load PackedScene %s" % GLB_PATH)
		return
	var inst := packed.instantiate()
	if inst == null or not (inst is Node3D):
		if inst != null:
			inst.queue_free()
		return

	model_root = inst as Node3D
	model_root.name = "Murmillo3DModel"
	add_child(model_root)

	anim_player = _find_animation_player(model_root)
	if anim_player != null:
		_configure_loops()

	_apply_painterly_toon_materials(model_root)
	_build_lights()
	_build_shadow_disc()
	_is_loaded = true
	_play_anim("idle", 0.0)


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for c in node.get_children():
		var found := _find_animation_player(c)
		if found != null:
			return found
	return null


func _configure_loops() -> void:
	if anim_player == null:
		return
	for loop_name in ["idle", "advance", "retreat"]:
		if anim_player.has_animation(loop_name):
			var anim := anim_player.get_animation(loop_name)
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR
	for once_name in ["high_stab", "low_thrust", "shield_press", "block_high", "block_low", "hurt", "fall", "get_up", "victory", "appeal"]:
		if anim_player.has_animation(once_name):
			var anim := anim_player.get_animation(once_name)
			if anim != null:
				anim.loop_mode = Animation.LOOP_NONE


func _apply_painterly_toon_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var toon_shader := Shader.new()
			toon_shader.code = PAINTERLY_TOON_SHADER
			for surf_i in range(mi.mesh.get_surface_count()):
				var orig := mi.get_active_material(surf_i)
				var smat := ShaderMaterial.new()
				smat.shader = toon_shader
				var base_col := Color(0.72, 0.50, 0.34, 1.0)
				var met := 0.0
				var rough := 0.65
				var tex: Texture2D = null
				if orig is BaseMaterial3D:
					var bm := orig as BaseMaterial3D
					base_col = bm.albedo_color
					met = bm.metallic
					rough = bm.roughness
					tex = bm.albedo_texture
				smat.set_shader_parameter("base_color", base_col)
				smat.set_shader_parameter("metallic_val", met)
				smat.set_shader_parameter("roughness_val", rough)
				smat.set_shader_parameter("hit_flash", 0.0)
				if tex != null:
					smat.set_shader_parameter("albedo_tex", tex)
					smat.set_shader_parameter("use_albedo_tex", true)
				else:
					smat.set_shader_parameter("use_albedo_tex", false)
				mi.set_surface_override_material(surf_i, smat)
				_shader_mats.append(smat)
	for c in node.get_children():
		_apply_painterly_toon_materials(c)


func _build_lights() -> void:
	# Warm Mediterranean sun light angled from high front-left + cool sky bounce.
	# Baked amphitheatre arenas use unshaded materials, so these lights illuminate
	# only the real-time 3D fighter without altering arena look.
	_sun_light = DirectionalLight3D.new()
	_sun_light.name = "FighterSunLight"
	_sun_light.light_color = Color(1.0, 0.94, 0.82)
	_sun_light.light_energy = 1.05
	_sun_light.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
	add_child(_sun_light)

	_fill_light = DirectionalLight3D.new()
	_fill_light.name = "FighterSkyFill"
	_fill_light.light_color = Color(0.76, 0.84, 0.96)
	_fill_light.light_energy = 0.24
	_fill_light.rotation_degrees = Vector3(-25.0, -140.0, 0.0)
	add_child(_fill_light)


func _build_shadow_disc() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.25, 0.95)
	_shadow_disc = MeshInstance3D.new()
	_shadow_disc.name = "FighterShadowDisc"
	_shadow_disc.mesh = plane
	_shadow_disc.position = Vector3(0.0, 0.005, 0.0)
	var sh := Shader.new()
	sh.code = SHADOW_DISC_SHADER
	var smat := ShaderMaterial.new()
	smat.shader = sh
	_shadow_disc.material_override = smat
	add_child(_shadow_disc)


func _play_anim(anim_name: String, blend: float = BLEND_TIME, force_restart: bool = false, speed: float = 1.0) -> void:
	if anim_player == null or not anim_player.has_animation(anim_name):
		return
	anim_player.speed_scale = speed
	if _current_anim == anim_name and not force_restart:
		return
	_current_anim = anim_name
	anim_player.play(anim_name, blend)


func current_animation_name() -> String:
	return _current_anim


func sync_from_fighter(fighter: Fighter, world_center_x: float, delta: float) -> void:
	_ensure_loaded()
	if not _is_loaded or fighter == null:
		return

	# 1:1 metric placement on Z = 0 fighting line, Y = 0 sand floor.
	var x_m := (fighter.position.x - world_center_x) / Arena3DBackdrop.SCREEN_PX_PER_M
	position = Vector3(x_m, 0.0, 0.0)

	# Facing: Blender front (-Y) exports to glTF +Z.
	# +PI/2 turns +Z to +X (facing right); -PI/2 turns +Z to -X (facing left).
	if model_root != null:
		model_root.rotation.y = (PI * 0.5) if fighter.facing >= 0 else (-PI * 0.5)
		var h_scale := clampf(fighter.height_cm / 172.0, 0.88, 1.14)
		var w_scale := clampf(sqrt(fighter.body_mass_kg / 80.0), 0.90, 1.12)
		model_root.scale = Vector3(w_scale, h_scale, w_scale)

	# Shadow disc widens slightly when fallen on the sand.
	if _shadow_disc != null:
		if fighter.state == Fighter.State.DEAD and not fighter.appeal_pose:
			_shadow_disc.scale = Vector3(1.55, 1.0, 1.15)
		else:
			_shadow_disc.scale = Vector3.ONE

	# Hit flash shader parameter.
	var flash_v := clampf(fighter._flash / Fighter.FLASH_TIME, 0.0, 1.0)
	for smat in _shader_mats:
		smat.set_shader_parameter("hit_flash", flash_v)

	# Compute actual horizontal speed for exact zero-slide walk playback.
	var dx_m := 0.0
	if _has_prev_x:
		dx_m = x_m - _prev_x_m
	_prev_x_m = x_m
	_has_prev_x = true
	var speed_m_s := absf(dx_m) / maxf(delta, 0.001)

	# Map Fighter combat state -> 3D animation.
	var target_anim := "idle"
	var target_speed := 1.0
	var force_restart := false
	var blend := BLEND_TIME

	if fighter.victory_pose and fighter.state != Fighter.State.DEAD:
		target_anim = "victory"
		blend = 0.16
	elif fighter.appeal_pose:
		target_anim = "appeal"
		blend = 0.16
	elif fighter.state == Fighter.State.DEAD:
		target_anim = "fall"
		blend = 0.10
		if _last_state != Fighter.State.DEAD:
			force_restart = true
	elif fighter._get_up_timer > 0.0:
		target_anim = "get_up"
		blend = 0.12
	elif fighter.state == Fighter.State.HURT:
		target_anim = "hurt"
		blend = 0.06
		if _last_state != Fighter.State.HURT:
			force_restart = true
	elif fighter.state == Fighter.State.BLOCK:
		target_anim = "block_low" if fighter.block_height == Fighter.AttackKind.LOW else "block_high"
		blend = 0.08
	elif fighter.state == Fighter.State.SPECIAL:
		target_anim = "shield_press"
		blend = 0.08
		if _last_state != Fighter.State.SPECIAL:
			force_restart = true
	elif fighter.state == Fighter.State.ATTACK:
		target_anim = "low_thrust" if fighter._current_attack == Fighter.AttackKind.LOW else "high_stab"
		blend = 0.07
		# Match animation speed to fighter's combat attack duration so thrust peaks on active frame.
		var timing := fighter.attack_timing(fighter._current_attack)
		var total_t := float(timing.get("windup", 0.25)) + float(timing.get("active", 0.10)) + float(timing.get("recovery", 0.15))
		if anim_player != null and anim_player.has_animation(target_anim):
			var clip_len := anim_player.get_animation(target_anim).length
			if total_t > 0.05 and clip_len > 0.05:
				target_speed = clampf(clip_len / total_t, 0.75, 1.55)
		if _last_state != Fighter.State.ATTACK or _last_attack_id != int(fighter._current_attack):
			force_restart = true
	elif fighter.state == Fighter.State.WALK or fighter._stepping or absf(fighter.move_input) > 0.15:
		var move_dir := fighter._step_dir if fighter._stepping else fighter.move_input
		var moving_forward := (move_dir * float(fighter.facing)) >= 0.0
		target_anim = "advance" if moving_forward else "retreat"
		var stride_m := STRIDE_ADVANCE_M if moving_forward else STRIDE_RETREAT_M
		var base_speed_m_s := stride_m / WALK_ANIM_DUR_S
		if speed_m_s > 0.05:
			target_speed = clampf(speed_m_s / base_speed_m_s, 0.35, 2.2)
		else:
			target_speed = clampf((fighter.effective_walk_speed() / Arena3DBackdrop.SCREEN_PX_PER_M) / base_speed_m_s, 0.5, 1.8)
		blend = 0.12
	else:
		target_anim = "idle"
		blend = 0.14

	_play_anim(target_anim, blend, force_restart, target_speed)
	_last_state = int(fighter.state)
	_last_attack_id = int(fighter._current_attack)

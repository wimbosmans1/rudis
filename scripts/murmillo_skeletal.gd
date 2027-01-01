class_name MurmilloSkeletal
extends Node2D
## Job 105: Real Godot 4 Skeleton2D + Bone2D Murmillo prototype rendered onto
## the Option 3 1.5x pixel grid (240x216 SubViewport, nearest-neighbour).
## Hand-keyframed moves with analytical 2-bone leg IK and world-space foot locking.

const PARTS_DIR := "res://assets/art/fighters/skeletal_murmillo/"
const VIEW_W := 240
const VIEW_H := 216
const ANCHOR := Vector2(120.0, 201.0)
const GROUND_Y := 201.0
const RESOLUTION_SCALE := 1.5

## Anatomical segment lengths in 1.5x canvas pixels (matching extracted parts).
const THIGH_LEN := 41.0
const SHIN_LEN := 41.0
const FOOT_SOLE_H := 4.0
const HEIGHT_LIFT := 7.0  ## Ankle center to sole bottom (foot sprite pivot y=16, sole at y=18..19)
const WALK_STRIDE_PX := 46.0  ## One half-stride in 1.5x canvas pixels

var _vp: SubViewport = null
var _root_node: Node2D = null
var _skeleton: Skeleton2D = null

## Bone2D hierarchy
var _b_pelvis: Bone2D = null
var _b_torso: Bone2D = null
var _b_head: Bone2D = null
var _b_uarm_l: Bone2D = null
var _b_farm_l: Bone2D = null
var _b_scutum: Bone2D = null
var _b_uarm_r: Bone2D = null
var _b_farm_r: Bone2D = null
var _b_gladius: Bone2D = null
var _b_thigh_l: Bone2D = null
var _b_shin_l: Bone2D = null
var _b_foot_l: Bone2D = null
var _b_thigh_r: Bone2D = null
var _b_shin_r: Bone2D = null
var _b_foot_r: Bone2D = null

var _textures: Dictionary = {}
var _sprites: Dictionary = {}

## Smoothed pose state (for seamless transitions between moves)
var _cur_pose: Dictionary = {}
var _has_pose := false
var _last_move := "idle"
var _last_world_x := 0.0
var _walk_dist_px := 0.0
var _walk_phase := 0.0
var _idle_t := 0.0
var _head_lag := 0.0
var _skirt_lag := 0.0
var _prev_pelvis_x := 110.0

## Foot-lock telemetry (world & canvas space) for testing and verification
var last_foot_l_y := GROUND_Y
var last_foot_r_y := GROUND_Y
var last_foot_l_x := 136.0
var last_foot_r_x := 84.0
var last_planted_foot := "both"
var last_move_name := "idle"

## Neutral guard pose (every move starts and ends here!)
const GUARD_POSE := {
	"pelvis_x": 110.0,
	"pelvis_y": 128.0,
	"pelvis_rot": 0.0,
	"torso_rot": 5.0,
	"head_rot": 3.0,
	"uarm_r": 16.0,
	"farm_r": 10.0,
	"gladius_rot": -2.0,
	"uarm_l": -10.0,
	"farm_l": -8.0,
	"scutum_rot": 3.0,
	"foot_l_x": 152.0,
	"foot_l_y": GROUND_Y,
	"foot_l_rot": 0.0,
	"foot_r_x": 68.0,
	"foot_r_y": GROUND_Y,
	"foot_r_rot": 0.0,
}

func _ready() -> void:
	_build_rig()

func ensure_built() -> void:
	if _vp == null:
		_build_rig()

func get_viewport_texture() -> Texture2D:
	ensure_built()
	return _vp.get_texture()

func _load_tex(part_name: String) -> Texture2D:
	if _textures.has(part_name):
		return _textures[part_name]
	var path := PARTS_DIR + part_name + ".png"
	var tex: Texture2D = null
	# Load the PNG directly so replaced part art is not hidden by a stale import cache.
	var img := Image.new()
	var abs_path := ProjectSettings.globalize_path(path)
	if img.load(abs_path) == OK:
		tex = ImageTexture.create_from_image(img)
	elif ResourceLoader.exists(path):
		tex = load(path)
	_textures[part_name] = tex
	return tex

func _make_bone(bname: String, parent: Node, pos: Vector2, length: float = 16.0) -> Bone2D:
	var b := Bone2D.new()
	b.name = bname
	b.position = pos
	b.rest = Transform2D(0.0, pos)
	b.set_length(length)
	b.set_autocalculate_length_and_angle(false)
	parent.add_child(b)
	return b

func _attach_part(bone: Bone2D, part_name: String, pivot: Vector2, z_ord: int) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.name = "Spr_" + part_name
	sp.texture = _load_tex(part_name)
	sp.centered = false
	sp.offset = -pivot
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.z_index = z_ord
	bone.add_child(sp)
	_sprites[part_name] = sp
	return sp

func _build_rig() -> void:
	_vp = SubViewport.new()
	_vp.name = "SkeletalPixelViewport"
	_vp.size = Vector2i(VIEW_W, VIEW_H)
	_vp.transparent_bg = true
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.disable_3d = true
	add_child(_vp)

	_root_node = Node2D.new()
	_root_node.name = "RigRoot"
	_vp.add_child(_root_node)

	_skeleton = Skeleton2D.new()
	_skeleton.name = "MurmilloSkeleton2D"
	_root_node.add_child(_skeleton)

	# Build Bone2D hierarchy
	_b_pelvis = _make_bone("Pelvis", _skeleton, Vector2(110.0, 128.0), 16.0)
	_b_torso = _make_bone("Torso", _b_pelvis, Vector2(1.0, -6.0), 40.0)
	_b_head = _make_bone("Head", _b_torso, Vector2(5.0, -38.0), 28.0)

	# Left (far/shield) arm
	_b_uarm_l = _make_bone("UpperArmL", _b_torso, Vector2(14.0, -32.0), 24.0)
	_b_farm_l = _make_bone("ForearmL", _b_uarm_l, Vector2(0.0, 23.0), 24.0)
	_b_scutum = _make_bone("Scutum", _b_farm_l, Vector2(22.0, 2.0), 40.0)

	# Right (near/sword) arm
	_b_uarm_r = _make_bone("UpperArmR", _b_torso, Vector2(-14.0, -30.0), 24.0)
	_b_farm_r = _make_bone("ForearmR", _b_uarm_r, Vector2(0.0, 23.0), 25.0)
	_b_gladius = _make_bone("Gladius", _b_farm_r, Vector2(26.0, 1.0), 48.0)

	# Legs (driven by analytical 2-bone IK from Pelvis hips to foot targets)
	_b_thigh_l = _make_bone("ThighL", _b_pelvis, Vector2(8.0, 4.0), THIGH_LEN)
	_b_shin_l = _make_bone("ShinL", _b_thigh_l, Vector2(0.0, THIGH_LEN), SHIN_LEN)
	_b_foot_l = _make_bone("FootL", _b_shin_l, Vector2(0.0, SHIN_LEN), 18.0)

	_b_thigh_r = _make_bone("ThighR", _b_pelvis, Vector2(-8.0, 4.0), THIGH_LEN)
	_b_shin_r = _make_bone("ShinR", _b_thigh_r, Vector2(0.0, THIGH_LEN), SHIN_LEN)
	_b_foot_r = _make_bone("FootR", _b_shin_r, Vector2(0.0, SHIN_LEN), 18.0)

	# Attach pixel-art parts with exact pivots and draw order (back -> front)
	_attach_part(_b_uarm_l, "upper_arm_l", Vector2(6.5, 7.0), 1)
	_attach_part(_b_farm_l, "forearm_l", Vector2(5.0, 6.5), 2)

	_attach_part(_b_thigh_l, "thigh_l", Vector2(10.0, 7.0), 3)
	_attach_part(_b_shin_l, "shin_l", Vector2(10.0, 13.0), 4)
	_attach_part(_b_foot_l, "foot_l", Vector2(8.0, 19.0), 5)

	_attach_part(_b_thigh_r, "thigh_r", Vector2(10.0, 7.0), 8)
	_attach_part(_b_shin_r, "shin_r", Vector2(9.0, 13.0), 6)
	_attach_part(_b_foot_r, "foot_r", Vector2(8.0, 19.0), 7)

	_attach_part(_b_pelvis, "pelvis", Vector2(25.5, 8.0), 7)
	# Stylised pass: skirt split into four strips that swing with their own lag.
	for i in 4:
		_attach_part(_b_pelvis, "skirt_%d" % i, Vector2(25.5, 8.0), 7)
	_attach_part(_b_torso, "torso", Vector2(18.0, 48.0), 8)
	_attach_part(_b_head, "helmet", Vector2(24.5, 46.0), 9)

	_attach_part(_b_scutum, "scutum", Vector2(18.0, 40.0), 11)

	_attach_part(_b_uarm_r, "upper_arm_r", Vector2(7.0, 7.0), 12)
	_attach_part(_b_gladius, "gladius", Vector2(12.0, 9.0), 13)
	_attach_part(_b_farm_r, "forearm_r", Vector2(5.0, 6.5), 14)

	_cur_pose = GUARD_POSE.duplicate()
	_has_pose = true
	_apply_pose(_cur_pose)

func reset_pose(world_x: float) -> void:
	ensure_built()
	_last_world_x = world_x
	_walk_dist_px = 0.0
	_walk_phase = 0.0
	_idle_t = 0.0
	_cur_pose = GUARD_POSE.duplicate()
	_has_pose = true
	_apply_pose(_cur_pose)

func apply_tier_tint(tier: int) -> void:
	# Demonstrate clean modular gear tinting on the skeletal rig!
	var bronze_tint := Color.WHITE
	match clampi(tier, 0, 3):
		0: bronze_tint = Color(0.84, 0.80, 0.76, 1.0) # Worn
		1: bronze_tint = Color.WHITE                  # Standard
		2: bronze_tint = Color(1.06, 1.02, 0.94, 1.0) # Fine Forged
		3: bronze_tint = Color(1.12, 1.06, 0.88, 1.0) # Masterwork
	for k in ["helmet", "scutum", "upper_arm_r", "forearm_r", "shin_l"]:
		if _sprites.has(k):
			_sprites[k].modulate = bronze_tint

## Analytical 2-bone leg IK: keeps hip->knee->ankle connected and knee bending forward (+X).
func _solve_leg_ik(hip_pos: Vector2, ankle_target: Vector2, thigh_bone: Bone2D, shin_bone: Bone2D, foot_bone: Bone2D, foot_world_rot_deg: float) -> Vector2:
	var diff := ankle_target - hip_pos
	var dist := diff.length()
	var max_reach := (THIGH_LEN + SHIN_LEN) * 0.992
	var min_reach := absf(THIGH_LEN - SHIN_LEN) + 4.0
	if dist > max_reach:
		diff = diff.normalized() * max_reach
		dist = max_reach
	elif dist < min_reach:
		diff = Vector2(0.0, 1.0) * min_reach
		dist = min_reach

	var base_ang := atan2(diff.y, diff.x)
	var cos_a := clampf((THIGH_LEN * THIGH_LEN + dist * dist - SHIN_LEN * SHIN_LEN) / (2.0 * THIGH_LEN * dist), -1.0, 1.0)
	var ang_a := acos(cos_a)
	# Knee bends forward (+X): in Godot (+X right, +Y down), down is +PI/2.
	# Thigh pointing forward-down has smaller angle than base_ang (base_ang - ang_a).
	var thigh_world_ang := base_ang - ang_a
	var knee_pos := hip_pos + Vector2(cos(thigh_world_ang), sin(thigh_world_ang)) * THIGH_LEN
	var shin_vec := (hip_pos + diff) - knee_pos
	var shin_world_ang := atan2(shin_vec.y, shin_vec.x)

	# Bone2D sprites hang vertically downward (+Y = +PI/2), so rotation 0 = +PI/2 world angle
	var pelvis_rot := _b_pelvis.rotation
	thigh_bone.rotation = (thigh_world_ang - PI * 0.5) - pelvis_rot
	shin_bone.rotation = (shin_world_ang - thigh_world_ang)
	# Keep foot sole flat on sand (world angle = foot_world_rot_deg)
	var foot_world_rad := deg_to_rad(foot_world_rot_deg)
	foot_bone.rotation = foot_world_rad - (shin_world_ang - PI * 0.5)

	return hip_pos + diff

func _apply_pose(p: Dictionary) -> void:
	var px: float = float(p.get("pelvis_x", 110.0))
	var py: float = float(p.get("pelvis_y", 128.0))
	var prot: float = deg_to_rad(float(p.get("pelvis_rot", 0.0)))
	# Job 105 polish: stand the rig ~7 canvas px taller so the crest matches the live Murmillo.
	# Longer leg bones keep the soles on the sand line through IK.
	py -= HEIGHT_LIFT
	_b_pelvis.position = Vector2(px, py)
	_b_pelvis.rotation = prot

	_b_torso.rotation = deg_to_rad(float(p.get("torso_rot", 5.0)))
	var head_target := float(p.get("head_rot", 3.0))
	# Plume/helmet follow-through: the head trails the torso by a few degrees.
	_head_lag = lerpf(_head_lag, head_target, 0.35)
	_b_head.rotation = deg_to_rad(_head_lag)
	var px_now := float(p.get("pelvis_x", 110.0))
	var sway := clampf((px_now - _prev_pelvis_x) * 1.4, -6.0, 6.0)
	_prev_pelvis_x = px_now
	_skirt_lag = lerpf(_skirt_lag, sway, 0.28)
	if _sprites.has("pelvis"):
		_sprites["pelvis"].rotation = deg_to_rad(_skirt_lag * 0.35)
	for i in 4:
		var sk := "skirt_%d" % i
		if _sprites.has(sk):
			# Outer strips trail further than the middle ones.
			var amp := 1.6 if (i == 0 or i == 3) else 1.0
			_sprites[sk].rotation = deg_to_rad(_skirt_lag * amp)

	# Arms (angles in degrees relative to parent bone; scutum & gladius use clean world-space target angles)
	var torso_world := prot + _b_torso.rotation
	_b_uarm_r.rotation = deg_to_rad(float(p.get("uarm_r", 16.0)))
	_b_farm_r.rotation = deg_to_rad(float(p.get("farm_r", 10.0)))
	var farm_r_world := torso_world + _b_uarm_r.rotation + _b_farm_r.rotation
	_b_gladius.rotation = deg_to_rad(float(p.get("gladius_rot", -8.0))) - farm_r_world

	_b_uarm_l.rotation = deg_to_rad(float(p.get("uarm_l", -34.0)))
	_b_farm_l.rotation = deg_to_rad(float(p.get("farm_l", -18.0)))
	var farm_l_world := torso_world + _b_uarm_l.rotation + _b_farm_l.rotation
	_b_scutum.rotation = deg_to_rad(float(p.get("scutum_rot", 3.0))) - farm_l_world

	# Strictly clamp feet so soles NEVER go below GROUND_Y!
	var fl_x: float = float(p.get("foot_l_x", 138.0))
	var fl_y: float = minf(float(p.get("foot_l_y", GROUND_Y)), GROUND_Y)
	var fr_x: float = float(p.get("foot_r_x", 82.0))
	var fr_y: float = minf(float(p.get("foot_r_y", GROUND_Y)), GROUND_Y)

	# Compute hip world positions in viewport space
	var hip_l := _b_pelvis.position + Vector2(8.0, 4.0).rotated(prot)
	var hip_r := _b_pelvis.position + Vector2(-8.0, 4.0).rotated(prot)

	# If pelvis is too high for both legs to reach GROUND_Y, lower pelvis cleanly so feet stay planted
	var max_leg := (THIGH_LEN + SHIN_LEN) * 0.975
	var need_l := (Vector2(fl_x, fl_y - FOOT_SOLE_H) - hip_l).length()
	var need_r := (Vector2(fr_x, fr_y - FOOT_SOLE_H) - hip_r).length()
	var worst := maxf(need_l, need_r)
	if worst > max_leg and float(p.get("pelvis_rot", 0.0)) < 35.0:
		var drop := worst - max_leg + 1.0
		_b_pelvis.position.y = minf(_b_pelvis.position.y + drop, GROUND_Y - 12.0)
		hip_l = _b_pelvis.position + Vector2(8.0, 4.0).rotated(prot)
		hip_r = _b_pelvis.position + Vector2(-8.0, 4.0).rotated(prot)

	var ankle_l := _solve_leg_ik(hip_l, Vector2(fl_x, fl_y - FOOT_SOLE_H), _b_thigh_l, _b_shin_l, _b_foot_l, float(p.get("foot_l_rot", 0.0)))
	var ankle_r := _solve_leg_ik(hip_r, Vector2(fr_x, fr_y - FOOT_SOLE_H), _b_thigh_r, _b_shin_r, _b_foot_r, float(p.get("foot_r_rot", 0.0)))

	last_foot_l_x = ankle_l.x
	last_foot_l_y = minf(ankle_l.y + FOOT_SOLE_H, GROUND_Y)
	last_foot_r_x = ankle_r.x
	last_foot_r_y = minf(ankle_r.y + FOOT_SOLE_H, GROUND_Y)

func _lerp_pose(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var res := {}
	var ct := clampf(t, 0.0, 1.0)
	for k in GUARD_POSE.keys():
		res[k] = lerpf(float(a.get(k, GUARD_POSE[k])), float(b.get(k, GUARD_POSE[k])), ct)
	return res

func _pose_with(overrides: Dictionary) -> Dictionary:
	var p := GUARD_POSE.duplicate()
	for k in overrides.keys():
		p[k] = overrides[k]
	return p

func _eval_keyframes(keys: Array, t: float) -> Dictionary:
	# keys: Array of [time_frac, pose_dict]
	var ct := clampf(t, 0.0, 1.0)
	if keys.size() == 0:
		return GUARD_POSE.duplicate()
	if ct <= float(keys[0][0]):
		return keys[0][1]
	for i in range(keys.size() - 1):
		var t0: float = float(keys[i][0])
		var t1: float = float(keys[i + 1][0])
		if ct <= t1:
			var seg_t := 0.0 if t1 <= t0 else (ct - t0) / (t1 - t0)
			# Smoothstep for natural human acceleration/deceleration
			var st := seg_t * seg_t * (3.0 - 2.0 * seg_t)
			return _lerp_pose(keys[i][1], keys[i + 1][1], st)
	return keys[keys.size() - 1][1]

## Distance-driven walk cycle: planted foot slides backward in local space at the EXACT
## rate the Fighter moves forward in world space -> ZERO sliding on the sand!
func _walk_pose(delta_local_px: float, moving_forward: bool) -> Dictionary:
	_walk_dist_px += delta_local_px
	# One full gait cycle = 2 half-strides (left stance + right stance)
	var cycle_px := WALK_STRIDE_PX * 2.0
	var phase := fposmod(_walk_dist_px / cycle_px, 1.0)
	_walk_phase = phase

	var stride := WALK_STRIDE_PX * 0.56  # half-amplitude of foot travel around center
	var fl_x := 138.0
	var fl_y := GROUND_Y
	var fl_rot := 0.0
	var fr_x := 82.0
	var fr_y := GROUND_Y
	var fr_rot := 0.0
	var bob := 0.0

	if phase < 0.5:
		# First half: Left foot planted on sand (moves from +stride to -stride as body moves forward),
		# Right foot swings forward through the air in a clean arc!
		var u := phase * 2.0  # 0..1
		last_planted_foot = "left"
		fl_x = lerpf(138.0 + stride * 0.45, 138.0 - stride * 1.15, u)
		fl_y = GROUND_Y
		fl_rot = 0.0
		var su := u * u * (3.0 - 2.0 * u)
		fr_x = lerpf(82.0 - stride * 0.55, 82.0 + stride * 1.05, su)
		fr_y = GROUND_Y - sin(u * PI) * 14.0
		fr_rot = -sin(u * PI) * 12.0 if moving_forward else sin(u * PI) * 10.0
		bob = -sin(u * PI) * 3.5
	else:
		# Second half: Right foot planted on sand, Left foot swings forward!
		var u := (phase - 0.5) * 2.0
		last_planted_foot = "right"
		fr_x = lerpf(82.0 + stride * 1.05, 82.0 - stride * 0.55, u)
		fr_y = GROUND_Y
		fr_rot = 0.0
		var su := u * u * (3.0 - 2.0 * u)
		fl_x = lerpf(138.0 - stride * 1.15, 138.0 + stride * 0.45, su)
		fl_y = GROUND_Y - sin(u * PI) * 14.0
		fl_rot = -sin(u * PI) * 12.0 if moving_forward else sin(u * PI) * 10.0
		bob = -sin(u * PI) * 3.5

	var lean := 8.0 if moving_forward else -2.0
	var arm_sw := sin(phase * TAU) * 8.0
	return _pose_with({
		"pelvis_x": 110.0 + (2.0 if moving_forward else -2.0),
		"pelvis_y": 129.0 + bob,
		"torso_rot": lean + sin(phase * TAU) * 2.0,
		"head_rot": 2.0 - lean * 0.25,
		"uarm_r": 18.0 - arm_sw,
		"farm_r": 8.0 + arm_sw * 0.4,
		"gladius_rot": -16.0,
		"uarm_l": -36.0 + arm_sw * 0.5,
		"farm_l": -18.0,
		"scutum_rot": 4.0,
		"foot_l_x": fl_x,
		"foot_l_y": fl_y,
		"foot_l_rot": fl_rot,
		"foot_r_x": fr_x,
		"foot_r_y": fr_y,
		"foot_r_rot": fr_rot,
	})

## Compute the target pose for Fighter's exact combat state & progress.
func update_from_fighter(f: Node, delta: float) -> void:
	ensure_built()
	_idle_t += delta
	var world_dx: float = (f.position.x - _last_world_x) * float(f.facing)
	_last_world_x = f.position.x
	# Convert world px displacement to 1.5x canvas px
	var world_scale: float = maxf(0.1, float(f.OPT3_SCALE) / RESOLUTION_SCALE)
	var local_dx_px: float = world_dx / world_scale

	var target := GUARD_POSE.duplicate()
	var move := "idle"
	var blend_speed := 18.0

	if f.victory_pose:
		move = "victory"
		last_planted_foot = "both"
		target = _pose_with({
			"pelvis_y": 124.0,
			"torso_rot": -4.0,
			"head_rot": -6.0,
			"uarm_r": -118.0,
			"farm_r": -22.0,
			"gladius_rot": -28.0,
			"uarm_l": -24.0,
			"farm_l": -12.0,
			"scutum_rot": -8.0,
			"foot_l_x": 140.0,
			"foot_r_x": 80.0,
		})
		blend_speed = 10.0
	elif f.appeal_pose:
		# Authentic Roman missio kneeling appeal: left knee & right foot on sand, raised right hand!
		move = "appeal"
		last_planted_foot = "both"
		target = _pose_with({
			"pelvis_x": 106.0,
			"pelvis_y": 156.0,
			"pelvis_rot": 8.0,
			"torso_rot": -4.0,
			"head_rot": -10.0,
			"uarm_r": -105.0,
			"farm_r": -32.0,
			"gladius_rot": 65.0, # lowered / relaxed
			"uarm_l": -16.0,
			"farm_l": 18.0,
			"scutum_rot": 18.0,
			"foot_l_x": 134.0,
			"foot_l_y": GROUND_Y,
			"foot_r_x": 74.0,
			"foot_r_y": GROUND_Y,
			"foot_r_rot": 28.0,
		})
		blend_speed = 10.0
	elif f.state == Fighter.State.DEAD:
		move = "fall"
		last_planted_foot = "both"
		var ft := clampf(f._state_time / 0.55, 0.0, 1.0)
		target = _eval_keyframes([
			[0.0, GUARD_POSE],
			[0.32, _pose_with({"pelvis_x": 100.0, "pelvis_y": 146.0, "pelvis_rot": -18.0, "torso_rot": -22.0, "uarm_r": 40.0, "uarm_l": -10.0, "foot_l_x": 136.0, "foot_r_x": 82.0})],
			[0.68, _pose_with({"pelvis_x": 86.0, "pelvis_y": 176.0, "pelvis_rot": -58.0, "torso_rot": -24.0, "uarm_r": 65.0, "farm_r": 25.0, "uarm_l": 12.0, "scutum_rot": 52.0, "foot_l_x": 134.0, "foot_r_x": 92.0, "foot_r_rot": -25.0})],
			[1.0,  _pose_with({"pelvis_x": 86.0, "pelvis_y": 184.0, "pelvis_rot": -78.0, "torso_rot": -4.0, "head_rot": 12.0, "uarm_r": 55.0, "farm_r": 10.0, "gladius_rot": 6.0, "uarm_l": 18.0, "farm_l": 14.0, "scutum_rot": 82.0, "foot_l_x": 146.0, "foot_l_y": GROUND_Y, "foot_l_rot": -28.0, "foot_r_x": 120.0, "foot_r_y": GROUND_Y, "foot_r_rot": -32.0})],
		], ft)
		blend_speed = 24.0
	elif f._get_up_timer > 0.0:
		move = "get_up"
		last_planted_foot = "both"
		var gdur := 0.65
		var gt := clampf(1.0 - (f._get_up_timer / gdur), 0.0, 1.0)
		target = _eval_keyframes([
			[0.0, _pose_with({"pelvis_x": 78.0, "pelvis_y": 188.0, "pelvis_rot": -78.0, "torso_rot": -4.0, "uarm_r": 76.0, "uarm_l": 20.0, "scutum_rot": 70.0, "foot_l_x": 140.0, "foot_r_x": 110.0})],
			[0.45, _pose_with({"pelvis_x": 98.0, "pelvis_y": 158.0, "pelvis_rot": 14.0, "torso_rot": 18.0, "uarm_r": 32.0, "uarm_l": -18.0, "scutum_rot": 18.0, "foot_l_x": 136.0, "foot_r_x": 80.0})],
			[1.0, GUARD_POSE],
		], gt)
		blend_speed = 20.0
	elif f.state == Fighter.State.HURT:
		move = "hurt"
		last_planted_foot = "both"
		var ht := clampf(f._state_time / maxf(0.18, float(f._hurt_duration)), 0.0, 1.0)
		target = _eval_keyframes([
			[0.0, GUARD_POSE],
			[0.28, _pose_with({"pelvis_x": 98.0, "pelvis_y": 132.0, "pelvis_rot": -10.0, "torso_rot": -18.0, "head_rot": -14.0, "uarm_r": 38.0, "farm_r": 22.0, "uarm_l": -10.0, "farm_l": 12.0, "scutum_rot": -18.0, "foot_l_x": 136.0, "foot_r_x": 78.0})],
			[0.65, _pose_with({"pelvis_x": 103.0, "pelvis_y": 130.0, "pelvis_rot": -4.0, "torso_rot": -8.0, "head_rot": -6.0, "uarm_r": 26.0, "uarm_l": -22.0, "scutum_rot": -8.0, "foot_l_x": 138.0, "foot_r_x": 80.0})],
			[1.0, GUARD_POSE],
		], ht)
		blend_speed = 32.0
	elif f.state == Fighter.State.BLOCK:
		last_planted_foot = "both"
		var is_low: bool = (f.block_height == Fighter.AttackKind.LOW)
		move = "block_low" if is_low else "block_high"
		if is_low:
			target = _pose_with({
				"pelvis_x": 104.0,
				"pelvis_y": 140.0,
				"torso_rot": 14.0,
				"head_rot": -2.0,
				"uarm_r": 28.0,
				"farm_r": 16.0,
				"gladius_rot": -8.0,
				"uarm_l": -20.0,
				"farm_l": 16.0,
				"scutum_rot": 14.0,
				"foot_l_x": 142.0,
				"foot_r_x": 76.0,
			})
		else:
			target = _pose_with({
				"pelvis_x": 104.0,
				"pelvis_y": 131.0,
				"torso_rot": -2.0,
				"head_rot": 6.0,
				"uarm_r": 24.0,
				"farm_r": 14.0,
				"gladius_rot": -12.0,
				"uarm_l": -62.0,
				"farm_l": -44.0,
				"scutum_rot": -6.0,
				"foot_l_x": 140.0,
				"foot_r_x": 78.0,
			})
		blend_speed = 26.0
	elif f.state == Fighter.State.DODGE:
		move = "back_step"
		last_planted_foot = "right"
		var dt := clampf(f._state_time / maxf(0.18, float(f.BACK_STEP_TIME)), 0.0, 1.0)
		target = _eval_keyframes([
			[0.0, GUARD_POSE],
			[0.35, _pose_with({"pelvis_x": 100.0, "pelvis_y": 124.0, "torso_rot": -6.0, "uarm_l": -46.0, "farm_l": -26.0, "foot_l_x": 126.0, "foot_l_y": GROUND_Y - 12.0, "foot_r_x": 78.0, "foot_r_y": GROUND_Y - 4.0})],
			[0.75, _pose_with({"pelvis_x": 105.0, "pelvis_y": 132.0, "torso_rot": 4.0, "foot_l_x": 136.0, "foot_r_x": 80.0})],
			[1.0, GUARD_POSE],
		], dt)
		blend_speed = 26.0
	elif f.state == Fighter.State.SPECIAL:
		# Shield press: heavy brace wind-up -> committed forward drive -> weighted recovery
		move = "shield_press"
		last_planted_foot = "right"
		var total_s := float(f._charge_windup_time() + f.CHARGE_RUSH + f._charge_recovery_time())
		var st := clampf(f._state_time / maxf(0.3, total_s), 0.0, 1.0)
		target = _eval_keyframes([
			[0.0, GUARD_POSE],
			[0.24, _pose_with({"pelvis_x": 98.0, "pelvis_y": 138.0, "torso_rot": -8.0, "uarm_l": -40.0, "farm_l": -24.0, "scutum_rot": -8.0, "uarm_r": 34.0, "foot_l_x": 136.0, "foot_r_x": 76.0})],
			[0.44, _pose_with({"pelvis_x": 122.0, "pelvis_y": 134.0, "torso_rot": 22.0, "head_rot": -8.0, "uarm_l": -72.0, "farm_l": -12.0, "scutum_rot": 14.0, "uarm_r": 42.0, "farm_r": 20.0, "foot_l_x": 152.0, "foot_r_x": 76.0})],
			[0.68, _pose_with({"pelvis_x": 120.0, "pelvis_y": 135.0, "torso_rot": 18.0, "uarm_l": -68.0, "farm_l": -14.0, "scutum_rot": 10.0, "foot_l_x": 146.0, "foot_r_x": 78.0})],
			[1.0, GUARD_POSE],
		], st)
		blend_speed = 28.0
	elif f.state == Fighter.State.ATTACK:
		last_planted_foot = "right" # rear foot stays planted while front lunges cleanly
		var is_low: bool = (f._current_attack == Fighter.AttackKind.LOW)
		var atk_t: Dictionary = f.current_attack_timing()
		var windup := float(atk_t.get("windup", 0.28))
		var active := float(atk_t.get("active", 0.12))
		var recov := float(atk_t.get("recovery", 0.24))
		var total_a := maxf(0.25, windup + active + recov)
		var at := clampf(f._state_time / total_a, 0.0, 1.0)
		var w_end := windup / total_a
		var a_end := (windup + active) / total_a

		if is_low:
			move = "low_thrust"
			target = _eval_keyframes([
				[0.0, GUARD_POSE],
				# Readable low wind-up: drop hips, coil gladius low and back under shield
				[w_end * 0.45, _pose_with({"pelvis_x": 100.0, "pelvis_y": 140.0, "torso_rot": 14.0, "head_rot": -4.0, "uarm_r": 46.0, "farm_r": 28.0, "gladius_rot": 12.0, "uarm_l": -44.0, "farm_l": -26.0, "foot_l_x": 138.0, "foot_r_x": 78.0})],
				[w_end,        _pose_with({"pelvis_x": 98.0,  "pelvis_y": 142.0, "torso_rot": 16.0, "head_rot": -4.0, "uarm_r": 50.0, "farm_r": 30.0, "gladius_rot": 14.0, "uarm_l": -46.0, "farm_l": -28.0, "foot_l_x": 138.0, "foot_r_x": 78.0})],
				# Fast committed low lunge thrust!
				[w_end + (a_end - w_end) * 0.45, _pose_with({"pelvis_x": 126.0, "pelvis_y": 144.0, "torso_rot": 26.0, "head_rot": -10.0, "uarm_r": -52.0, "farm_r": 12.0, "gladius_rot": 8.0, "uarm_l": -26.0, "farm_l": -28.0, "scutum_rot": -10.0, "foot_l_x": 154.0, "foot_r_x": 78.0})],
				[a_end,        _pose_with({"pelvis_x": 124.0, "pelvis_y": 143.0, "torso_rot": 24.0, "head_rot": -8.0,  "uarm_r": -48.0, "farm_r": 14.0, "gladius_rot": 6.0, "uarm_l": -28.0, "farm_l": -24.0, "foot_l_x": 152.0, "foot_r_x": 78.0})],
				# Weighted recovery back to guard
				[1.0, GUARD_POSE],
			], at)
		else:
			move = "high_stab"
			target = _eval_keyframes([
				[0.0, GUARD_POSE],
				# Readable high wind-up: torso coils back, sword arm draws high & back clearly!
				[w_end * 0.45, _pose_with({"pelvis_x": 100.0, "pelvis_y": 129.0, "torso_rot": -10.0, "head_rot": 8.0, "uarm_r": 58.0, "farm_r": -52.0, "gladius_rot": -28.0, "uarm_l": -48.0, "farm_l": -30.0, "scutum_rot": -6.0, "foot_l_x": 138.0, "foot_r_x": 78.0})],
				[w_end,        _pose_with({"pelvis_x": 99.0,  "pelvis_y": 130.0, "torso_rot": -12.0, "head_rot": 9.0, "uarm_r": 62.0, "farm_r": -56.0, "gladius_rot": -30.0, "uarm_l": -50.0, "farm_l": -32.0, "scutum_rot": -6.0, "foot_l_x": 138.0, "foot_r_x": 78.0})],
				# Fast committed high stab!
				[w_end + (a_end - w_end) * 0.42, _pose_with({"pelvis_x": 126.0, "pelvis_y": 132.0, "torso_rot": 18.0, "head_rot": -6.0, "uarm_r": -86.0, "farm_r": -4.0, "gladius_rot": -4.0, "uarm_l": -22.0, "farm_l": -24.0, "scutum_rot": -14.0, "foot_l_x": 154.0, "foot_r_x": 78.0})],
				[a_end,        _pose_with({"pelvis_x": 123.0, "pelvis_y": 132.0, "torso_rot": 15.0, "head_rot": -5.0, "uarm_r": -80.0, "farm_r": -2.0, "gladius_rot": -6.0, "uarm_l": -26.0, "farm_l": -22.0, "foot_l_x": 152.0, "foot_r_x": 78.0})],
				# Weighted recovery back to guard
				[1.0, GUARD_POSE],
			], at)
		blend_speed = 36.0
	elif f.state == Fighter.State.WALK and absf(f.move_input) > 0.05:
		var moving_fwd: bool = (f.move_input * float(f.facing)) > 0.0
		move = "advance" if moving_fwd else "retreat"
		# Drive gait directly from real displacement so planted foot never slides!
		var step_dx := local_dx_px
		if absf(step_dx) < 0.01:
			step_dx = f.move_input * float(f.facing) * 180.0 * delta / world_scale
		target = _walk_pose(step_dx, moving_fwd)
		blend_speed = 24.0
	else:
		# Neutral idle guard with subtle breathing, both feet 100% locked on sand!
		move = "idle"
		last_planted_foot = "both"
		var b := sin(_idle_t * 3.1)
		target = _pose_with({
			"pelvis_y": 128.0 + b * 1.6,
			"torso_rot": 5.0 + b * 1.2,
			"head_rot": 3.0 - b * 0.8,
			"uarm_r": 16.0 - b * 1.5,
			"farm_r": 10.0 + b * 1.0,
			"uarm_l": -34.0 + b * 1.2,
			"scutum_rot": 3.0 + b * 0.8,
		})
		blend_speed = 12.0

	last_move_name = move
	if not _has_pose:
		_cur_pose = target
		_has_pose = true
	else:
		var alpha := 1.0 - exp(-blend_speed * maxf(delta, 0.001))
		_cur_pose = _lerp_pose(_cur_pose, target, alpha)

	_apply_pose(_cur_pose)
	_update_painted(f)


## Painted 16-bit poses for the fall, the kneeling appeal and the get-up start.
## Hard swap: the cutout rig is hidden on the same frame the painted pose appears.
var _painted: Dictionary = {}
var _painted_sprite: Sprite2D = null
var painted_pose_name := ""

func _ensure_painted() -> void:
	if _painted_sprite != null:
		return
	_painted_sprite = Sprite2D.new()
	_painted_sprite.name = "PaintedPose"
	_painted_sprite.centered = false
	_painted_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_painted_sprite.z_index = 20
	_painted_sprite.visible = false
	_root_node.add_child(_painted_sprite)

func _painted_tex(pose_name: String) -> Texture2D:
	if _painted.has(pose_name):
		return _painted[pose_name]
	var path := PARTS_DIR + "painted/pose_" + pose_name + "_game.png"
	var img := Image.new()
	var tex: Texture2D = null
	if img.load(ProjectSettings.globalize_path(path)) == OK:
		tex = ImageTexture.create_from_image(img)
	_painted[pose_name] = tex
	return tex

func _set_rig_visible(v: bool) -> void:
	for k in _sprites.keys():
		_sprites[k].visible = v

func _show_painted(pose_name: String) -> void:
	_ensure_painted()
	var tex := _painted_tex(pose_name)
	if tex == null:
		_hide_painted()
		return
	_painted_sprite.texture = tex
	# Bottom of the painted body sits on the sand line. Centre it on the rig anchor.
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	_painted_sprite.position = Vector2(roundf(ANCHOR.x - w * 0.5), roundf(GROUND_Y - h + 1.0))
	_painted_sprite.visible = true
	_set_rig_visible(false)
	painted_pose_name = pose_name

func _hide_painted() -> void:
	if _painted_sprite != null:
		_painted_sprite.visible = false
	_set_rig_visible(true)
	painted_pose_name = ""

func _update_painted(f: Node) -> void:
	_ensure_painted()
	if f.appeal_pose:
		_show_painted("appeal")
		return
	if f.state == Fighter.State.DEAD:
		var ft := clampf(f._state_time / 0.55, 0.0, 1.0)
		if ft < 0.34:
			_hide_painted()
		elif ft < 0.62:
			_show_painted("fall1")
		elif ft < 0.86:
			_show_painted("fall2")
		else:
			_show_painted("lying")
		return
	if f._get_up_timer > 0.0:
		var gdur := 0.65
		var gt := clampf(1.0 - (f._get_up_timer / gdur), 0.0, 1.0)
		if gt < 0.38:
			_show_painted("getup")
		else:
			_hide_painted()
		return
	_hide_painted()

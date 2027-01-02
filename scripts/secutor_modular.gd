class_name SecutorModular
extends RefCounted
const CombatSpeed = preload("res://scripts/combat_speed.gd")

## Job 106: video-to-pixel Secutor. Baked 240x216 cells (same cell, anchor and
## 1.5x resolution scale as the modular Murmillo), so the drawn size and the
## ground line match the live Murmillo. Playback follows the fighter's own
## state timers, so combat timing (combat_speed.gd) is unchanged.

const ATLAS_PATH := "res://assets/art/fighters/modular/secutor_clips_atlas.png"
const META_PATH := "res://assets/art/fighters/modular/secutor_clips_meta.json"

static var _loaded := false
static var _atlas_img: Image = null
static var _atlas_tex: Texture2D = null
static var _meta: Dictionary = {}
static var _cache: Dictionary = {}
static var _flash_cache: Dictionary = {}
static var _vis: Dictionary = {}

## One combat stride in screen px (same assumption as the modular Murmillo).
const WALK_CYCLE_PX := 96.0
const IDLE_LOOP_S := 1.6  ## ASSUMED: one calm breath of the 16-frame idle loop.


static func ensure_loaded() -> bool:
	if _loaded:
		return _atlas_img != null and not _meta.is_empty()
	_loaded = true
	if not FileAccess.file_exists(META_PATH):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	_meta = parsed
	var tex := load(ATLAS_PATH) as Texture2D
	if tex == null:
		return false
	_atlas_img = tex.get_image()
	if _atlas_img == null:
		return false
	if _atlas_img.is_compressed():
		_atlas_img.decompress()
	if _atlas_img.get_format() != Image.FORMAT_RGBA8:
		_atlas_img.convert(Image.FORMAT_RGBA8)
	_atlas_tex = tex
	return true


static func resolution_scale() -> float:
	return float(_meta.get("resolution_scale", 1.5)) if ensure_loaded() else 1.5


static func anchor() -> Vector2:
	if not ensure_loaded():
		return Vector2(120.0, 201.0)
	var a: Array = _meta["anchor"]
	return Vector2(float(a[0]), float(a[1]))


static func frame_size() -> Vector2:
	if not ensure_loaded():
		return Vector2(240.0, 216.0)
	return Vector2(float(_meta["frame_w"]), float(_meta["frame_h"]))


static func frame_rect(frame_idx: int) -> Rect2:
	if not ensure_loaded():
		return Rect2(0, 0, 240, 216)
	var frames: Array = _meta["frames"]
	var p: Array = frames[clampi(frame_idx, 0, frames.size() - 1)]["pack"]
	return Rect2(float(p[0]), float(p[1]), float(p[2]), float(p[3]))


static func frame_count() -> int:
	return (_meta["frames"] as Array).size() if ensure_loaded() else 0


static func move_range(move_name: String) -> Vector2i:
	if not ensure_loaded():
		return Vector2i.ZERO
	var moves: Dictionary = _meta["moves"]
	if not moves.has(move_name):
		return Vector2i.ZERO
	var md: Dictionary = moves[move_name]
	return Vector2i(int(md["start"]), int(md["count"]))


static func move_frame(move_name: String, t: float, loop := false) -> int:
	var mr := move_range(move_name)
	if mr.y <= 1:
		return mr.x
	if loop:
		return mr.x + clampi(int(floor(fposmod(t, 1.0) * float(mr.y))), 0, mr.y - 1)
	return mr.x + clampi(int(round(clampf(t, 0.0, 1.0) * float(mr.y - 1))), 0, mr.y - 1)


## Gear tiers (career): the old layered sprites drew a tier row per gear slot.
## Here the bronze (helmet, greaves, manica), the blade and the parmula shift
## tone per tier: 0 worn/dark, 1 standard (as painted), 2 polished, 3 masterwork.
const TIER_BRONZE_SHIFT := [-0.22, 0.0, 0.10, 0.20]
const TIER_STEEL_SHIFT := [-0.18, 0.0, 0.08, 0.16]
const TIER_SHIELD_SHIFT := [-0.16, 0.0, 0.07, 0.12]


static func _config_key(cfg: Dictionary) -> String:
	var col: Color = cfg.get("team_color", Color(0.78, 0.16, 0.14))
	return "%d:%d:%d:%d" % [col.to_rgba32(), int(cfg.get("armor_tier", 1)), int(cfg.get("weapon_tier", 1)), int(cfg.get("shield_tier", 1))]


static func _is_cloth(r: int, g: int, b: int) -> bool:
	return g * 10 <= r * 4 and b * 10 <= r * 4 and r <= 150 and g <= 40


static func _recolour(cfg: Dictionary) -> Image:
	var img := _atlas_img.duplicate() as Image
	var col: Color = cfg.get("team_color", Color(0.78, 0.16, 0.14))
	var default_red := col.r > 0.65 and col.g < 0.30 and col.b < 0.30
	var bt := clampf(float(TIER_BRONZE_SHIFT[clampi(int(cfg.get("armor_tier", 1)), 0, 3)]), -1.0, 1.0)
	var wt := clampf(float(TIER_STEEL_SHIFT[clampi(int(cfg.get("weapon_tier", 1)), 0, 3)]), -1.0, 1.0)
	if default_red and bt == 0.0 and wt == 0.0:
		return img
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			var p := img.get_pixel(x, y)
			if p.a < 0.5:
				continue
			var r := int(round(p.r * 255.0))
			var g := int(round(p.g * 255.0))
			var b := int(round(p.b * 255.0))
			if r == 27 and g == 20 and b == 16:
				continue
			if _is_cloth(r, g, b):
				if not default_red:
					var lum := (0.3 * r + 0.59 * g + 0.11 * b) / 40.0
					var c := col.darkened(clampf(1.0 - lum, 0.0, 0.8)) if lum < 1.0 else col.lightened(clampf((lum - 1.0) * 0.6, 0.0, 0.5))
					img.set_pixel(x, y, Color(c.r, c.g, c.b, p.a))
				continue
			# Steel blade: pale, low saturation, green close to red.
			if wt != 0.0 and r > 120 and g > 110 and b > 70 and absi(r - g) < 30 and g > b + 20:
				var q := p.lightened(wt) if wt > 0.0 else p.darkened(-wt)
				img.set_pixel(x, y, Color(q.r, q.g, q.b, p.a))
				continue
			# Bronze: warm yellow-brown metal.
			if bt != 0.0 and r > g and g > b and (g - b) > 20 and r < 250:
				var z := p.lightened(bt) if bt > 0.0 else p.darkened(-bt)
				img.set_pixel(x, y, Color(z.r, z.g, z.b, p.a))
	return img


static func get_atlas_texture(cfg: Dictionary) -> Texture2D:
	if not ensure_loaded():
		return null
	var key := _config_key(cfg)
	if _cache.has(key):
		return _cache[key]
	var img := _recolour(cfg)
	var tex: Texture2D = ImageTexture.create_from_image(img)
	if _cache.size() > 12:
		_cache.clear()
		_flash_cache.clear()
	_cache[key] = tex
	return tex


static func get_flash_texture(cfg: Dictionary) -> Texture2D:
	var base := get_atlas_texture(cfg)
	if base == null:
		return null
	var key := _config_key(cfg)
	if _flash_cache.has(key):
		return _flash_cache[key]
	var img := base.get_image()
	if img.is_compressed():
		img.decompress()
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.0:
				img.set_pixel(x, y, Color(1, 1, 1, p.a))
	_flash_cache[key] = ImageTexture.create_from_image(img)
	return _flash_cache[key]


static func _walk_forward(fighter: Fighter) -> bool:
	return fighter._walk_anim_dir * float(fighter.facing) > 0.0


static func _vis_for(fighter: Fighter) -> Dictionary:
	var id := fighter.get_instance_id()
	if not _vis.has(id):
		if _vis.size() > 64:
			_vis.clear()
		_vis[id] = {"walk_x": fighter.position.x, "walk_phase": 0.0, "walk_dir": 0, "last_state": -1, "release": -1.0, "release_from": 0, "last_pf": -1, "dt": 0.0, "tangled": false, "escape": -1.0, "caught_t": 0.0}
	return _vis[id]


static func _walk_phase(fighter: Fighter, v: Dictionary) -> float:
	var x := fighter.position.x
	var dx := absf(x - float(v["walk_x"]))
	v["walk_x"] = x
	if fighter.state == Fighter.State.WALK and dx < 60.0:
		v["walk_phase"] = fposmod(float(v["walk_phase"]) + dx / WALK_CYCLE_PX, 1.0)
	return float(v["walk_phase"])


## Frame for the fighter's current state. Every attack, block, hurt and
## pursuit starts on the guard frame and ends back on it.
## Net: while tangled the net-caught clip plays once and then holds its
## struggling tail; each cut replays the struggle. When the third cut breaks
## the net (_net_break_fx starts at 0.45) the net-escape clip plays.
const NET_CAUGHT_IN := 0.55   ## seconds for the net to drop and settle
const NET_ESCAPE_S := 0.45   ## matches the net-break effect timer

static func frame_index_for(fighter: Fighter) -> int:
	if not ensure_loaded():
		return 0
	var v := _vis_for(fighter)
	var pf := Engine.get_physics_frames()
	if pf != int(v["last_pf"]):
		v["dt"] = 0.0 if int(v["last_pf"]) < 0 else float(pf - int(v["last_pf"])) / float(Engine.physics_ticks_per_second)
		v["last_pf"] = pf
		v["advanced"] = false
	if fighter.state == Fighter.State.DEAD:
		var fall_dur := 0.9 / CombatSpeed.GAME_SPEED
		v["last_state"] = fighter.state
		v["tangled"] = false
		v["escape"] = -1.0
		return move_frame("fall", clampf(fighter._state_time / fall_dur, 0.0, 1.0))
	if fighter.appeal_pose:
		return move_range("appeal").x

	var tangled: bool = fighter.is_tangled()
	if tangled:
		if not bool(v.get("tangled", false)):
			v["caught_t"] = 0.0
		v["tangled"] = true
		v["escape"] = -1.0
		var mr := move_range("net_caught")
		var ct := float(v.get("caught_t", 0.0))
		var out_n: int
		if fighter._net_cut_anim > 0.0 and ct >= NET_CAUGHT_IN:
			# A cut: struggle through the tail of the caught clip.
			var u := 1.0 - clampf(fighter._net_cut_anim / maxf(Fighter.NET_CUT_RECOVERY, 0.05), 0.0, 1.0)
			var tail := maxi(mr.y / 3, 2)
			out_n = mr.x + mr.y - tail + clampi(int(floor(u * float(tail))), 0, tail - 1)
		else:
			out_n = mr.x + clampi(int(floor(clampf(ct / NET_CAUGHT_IN, 0.0, 1.0) * float(mr.y - 1))), 0, mr.y - 1)
		if not bool(v.get("advanced", false)):
			v["caught_t"] = ct + float(v["dt"])
			v["advanced"] = true
		v["last_state"] = fighter.state
		return out_n
	if bool(v.get("tangled", false)):
		v["tangled"] = false
		if float(fighter._net_break_fx) > 0.0:
			v["escape"] = 0.0
	if float(v.get("escape", -1.0)) >= 0.0:
		var et := float(v["escape"])
		var mr_e := move_range("net_escape")
		var out_e := mr_e.x + clampi(int(floor(clampf(et / NET_ESCAPE_S, 0.0, 1.0) * float(mr_e.y - 1))), 0, mr_e.y - 1)
		if not bool(v.get("advanced", false)):
			v["escape"] = et + float(v["dt"])
			v["advanced"] = true
		if et >= NET_ESCAPE_S:
			v["escape"] = -1.0
		v["last_state"] = fighter.state
		return out_e

	var out := 0
	match fighter.state:
		Fighter.State.DODGE:
			# Heavy scutum types have no back step; hold the guard.
			out = move_range("idle").x
		Fighter.State.HURT:
			out = move_frame("hurt", clampf(fighter._state_time / maxf(fighter._hurt_duration, 0.05), 0.0, 1.0))
		Fighter.State.SPECIAL:
			var total := Fighter.CHARGE_WINDUP + Fighter.CHARGE_RUSH + Fighter.CHARGE_RECOVERY + fighter._attack_extra_recovery
			out = move_frame("pursuit", clampf(fighter._state_time / maxf(total, 0.1), 0.0, 1.0))
		Fighter.State.ATTACK:
			var data: Dictionary = fighter.current_attack_timing()
			var total_atk: float = maxf(float(data["windup"]) + float(data["active"]) + float(data["recovery"]), 0.1)
			var mv := "low_thrust" if fighter._current_attack == Fighter.AttackKind.LOW else "thrust"
			out = move_frame(mv, clampf(fighter._state_time / total_atk, 0.0, 1.0))
		Fighter.State.BLOCK:
			var bmv := "block_low" if fighter.block_height == Fighter.AttackKind.LOW else "block_high"
			v["block_move"] = bmv
			var mr := move_range(bmv)
			# Raise over the first frames, hold the shield-in-front pose; the
			# release (below) lowers back through the clip's own return frames.
			var raise_n := 5
			var hold_end := mr.y - 6
			var raise_s := 0.10
			var k: int
			if fighter._block_age < raise_s:
				k = clampi(int(floor(fighter._block_age / raise_s * float(raise_n))), 0, raise_n - 1)
			else:
				k = raise_n + int(floor(fposmod((fighter._block_age - raise_s) * 3.0, float(maxi(hold_end - raise_n, 1)))))
			out = mr.x + clampi(k, 0, mr.y - 1)
		Fighter.State.WALK:
			var fwd := _walk_forward(fighter)
			if int(v["walk_dir"]) != (1 if fwd else -1):
				v["walk_dir"] = 1 if fwd else -1
			out = move_frame("advance" if fwd else "retreat", _walk_phase(fighter, v), true)
		_:
			out = move_frame("idle", fighter._breathe_time / IDLE_LOOP_S, true)
	if fighter.state != Fighter.State.WALK:
		v["walk_x"] = fighter.position.x
	# Block release: lower the scutum through the block's own return frames.
	var prev: int = int(v["last_state"])
	if prev == Fighter.State.BLOCK and fighter.state != Fighter.State.BLOCK:
		v["release"] = 0.0
	if fighter.state == Fighter.State.BLOCK:
		v["release"] = -1.0
	elif float(v["release"]) >= 0.0:
		if fighter.state == Fighter.State.IDLE or fighter.state == Fighter.State.WALK:
			var rt := float(v["release"])
			var mr2 := move_range(str(v.get("block_move", "block_high")))
			var steps := 5
			var idx := int(floor(rt / 0.10 * float(steps)))
			if idx < steps:
				out = mr2.x + mr2.y - 1 - idx
				if not bool(v.get("advanced", false)):
					v["release"] = rt + float(v["dt"])
					v["advanced"] = true
			else:
				v["release"] = -1.0
		else:
			v["release"] = -1.0
	out = _apply_walk_settle(fighter, v, out)
	v["last_state"] = fighter.state
	return out


## Job 106 cleanup: stopping mid-stride used to snap straight to guard.
## Finish the stride through the walk frames that lead back into guard, like the Murmillo.
const SETTLE_NEAR_GUARD := 1800
const SETTLE_FRAME_S := 1.0 / 24.0
static var _guard_dist_cache: Dictionary = {}

static func _frame_mask(frame: int) -> PackedByteArray:
	var out := PackedByteArray()
	if _atlas_img == null:
		return out
	var frames_arr: Array = _meta["frames"]
	if frame < 0 or frame >= frames_arr.size():
		return out
	var fw: int = int(_meta["frame_w"])
	var fh: int = int(_meta["frame_h"])
	var fm: Dictionary = frames_arr[frame]
	var px0 := 0
	var py0 := 0
	var pw := fw
	var ph := fh
	var pox := 0
	var poy := 0
	if fm.has("pack"):
		var pk: Array = fm["pack"]
		px0 = int(pk[0]); py0 = int(pk[1]); pw = int(pk[2]); ph = int(pk[3]); pox = int(pk[4]); poy = int(pk[5])
	out.resize(fw * fh)
	for y in ph:
		for x in pw:
			var al := _atlas_img.get_pixel(px0 + x, py0 + y).a
			out[(poy + y) * fw + pox + x] = 1 if al > 0.5 else 0
	return out

static func _guard_distance(frame: int) -> int:
	if _guard_dist_cache.has(frame):
		return int(_guard_dist_cache[frame])
	var a := _frame_mask(frame)
	var g := _frame_mask(0)
	var d := 99999
	if a.size() == g.size() and a.size() > 0:
		d = 0
		for i in a.size():
			if a[i] != g[i]:
				d += 1
	_guard_dist_cache[frame] = d
	return d

static func _walk_settle_frames(prev: int) -> Array:
	if not ensure_loaded():
		return []
	var moves: Dictionary = _meta.get("moves", {})
	for mv in ["advance", "retreat"]:
		if not moves.has(mv):
			continue
		var st: int = int(moves[mv]["start"])
		var cnt: int = int(moves[mv]["count"])
		if prev >= st and prev < st + cnt:
			var out: Array = []
			var f := prev + 1
			while f < st + cnt and out.size() < 8:
				out.append(f)
				if _guard_distance(f) <= SETTLE_NEAR_GUARD:
					break
				f += 1
			if f >= st + cnt and (out.is_empty() or _guard_distance(int(out[out.size() - 1])) > SETTLE_NEAR_GUARD):
				return []
			if _guard_distance(prev) <= SETTLE_NEAR_GUARD:
				return []
			return out
	return []

static func _apply_walk_settle(fighter: Fighter, v: Dictionary, out: int) -> int:
	var prev_state: int = int(v.get("last_state", -1))
	var prev_shown: int = int(v.get("shown", out))
	if fighter.state != Fighter.State.IDLE:
		v["settle"] = []
	elif prev_state == Fighter.State.WALK and (v.get("settle", []) as Array).is_empty() and float(v.get("release", -1.0)) < 0.0:
		var seq := _walk_settle_frames(prev_shown)
		v["settle"] = seq
		v["settle_t"] = 0.0
	var settle: Array = v.get("settle", [])
	if not settle.is_empty() and fighter.state == Fighter.State.IDLE:
		var si := int(floor(float(v.get("settle_t", 0.0)) / SETTLE_FRAME_S))
		if si < settle.size():
			out = int(settle[si])
			if not bool(v.get("advanced", false)):
				v["settle_t"] = float(v.get("settle_t", 0.0)) + float(v.get("dt", 0.0))
				v["advanced"] = true
		else:
			v["settle"] = []
	v["shown"] = out
	return out

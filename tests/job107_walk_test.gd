extends SceneTree
## Job 107: natural walk for all six classes.
## 1) Advance and retreat frames stay grounded on the class idle sole row.
## 2) Stride/travel match: the planted feet's backward travel through one walk cycle,
##    measured relative to the torso and converted to screen px, is compared with the
##    distance the playback advances per cycle (WALK_CYCLE_PX, 96).
##   godot --headless --path . --script res://tests/job107_walk_test.gd

var _passed := 0
var _failed := 0
const SCREEN_PER_ATLAS := (720.0 / 270.0) / 1.5
const CYCLE_PX := 96.0
const STRIDE_TOL := 0.25

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)

func _cell(img: Image, p: Array) -> Image:
	return img.get_region(Rect2i(int(p[0]), int(p[1]), int(p[2]), int(p[3])))

func _lowest(c: Image) -> int:
	var low := -1
	for y in c.get_height():
		for x in c.get_width():
			if c.get_pixel(x, y).a > 0.5:
				low = y
	return low

func _torso_x(c: Image) -> float:
	var top := -1
	var bot := -1
	for y in c.get_height():
		for x in c.get_width():
			if c.get_pixel(x, y).a > 0.5:
				if top < 0:
					top = y
				bot = y
				break
	var h := bot - top
	var y0 := top + int(h * 0.28)
	var y1 := top + int(h * 0.50)
	var sum := 0.0
	var n := 0
	for y in range(y0, y1):
		for x in c.get_width():
			if c.get_pixel(x, y).a > 0.5:
				sum += x
				n += 1
	return sum / maxf(n, 1)

func _feet_rel(c: Image) -> Array:
	var w := c.get_width()
	var bots: Array = []
	bots.resize(w)
	var low := -1
	for x in w:
		var b := -1
		for y in c.get_height():
			if c.get_pixel(x, y).a > 0.5:
				b = y
		bots[x] = b
		if b > low:
			low = b
	var cols: Array = []
	for x in w:
		if int(bots[x]) >= low - 4:
			cols.append(x)
	var groups: Array = []
	if not cols.is_empty():
		var cur: Array = [cols[0]]
		for i in range(1, cols.size()):
			if int(cols[i]) - int(cur[cur.size() - 1]) <= 3:
				cur.append(cols[i])
			else:
				groups.append(cur)
				cur = [cols[i]]
		groups.append(cur)
	var tx := _torso_x(c)
	var feet: Array = []
	for g in groups:
		if g.size() >= 4:
			var s := 0.0
			for x in g:
				s += float(x)
			feet.append(s / g.size() - tx)
	return feet

func _stance_back(seq: Array, retreat: bool) -> float:
	var back := 0.0
	for j in seq.size():
		var a: Array = seq[j]
		var b: Array = seq[(j + 1) % seq.size()]
		var used := {}
		for x in a:
			var best := -1
			for k in b.size():
				if used.has(k):
					continue
				if best < 0 or absf(float(b[k]) - float(x)) < absf(float(b[best]) - float(x)):
					best = k
			if best < 0 or absf(float(b[best]) - float(x)) > 18.0:
				continue
			used[best] = true
			var d := float(b[best]) - float(x)
			if not retreat and d < -0.4:
				back += -d
			if retreat and d > 0.4:
				back += d
	return back

func _initialize() -> void:
	var classes := ["murmillo", "thraex", "secutor", "retiarius", "hoplomachus", "provocator"]
	for cls in classes:
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/fighters/modular/%s_clips_meta.json" % cls))
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/art/fighters/modular/%s_clips_atlas.png" % cls))
		_check(img != null and not meta.is_empty(), cls + " atlas and meta load")
		if img == null:
			continue
		var frames: Array = meta["frames"]
		var idle_low := _lowest(_cell(img, frames[0]["pack"]))
		for mv in ["advance", "retreat"]:
			var md: Dictionary = meta["moves"][mv]
			var st := int(md["start"])
			var cnt := int(md["count"])
			var bad := 0
			var seq: Array = []
			for i in range(st, st + cnt):
				var c := _cell(img, frames[i]["pack"])
				var low := _lowest(c)
				if low > idle_low or low < idle_low - 1:
					bad += 1
					print(cls, " ", mv, " frame ", i, " low ", low, " idle ", idle_low)
				seq.append(_feet_rel(c))
			_check(bad == 0, "%s %s: %d frames grounded on idle sole row %d (bad %d)" % [cls, mv, cnt, idle_low, bad])
			var stride := _stance_back(seq, mv == "retreat") * SCREEN_PER_ATLAS
			var err := absf(stride - CYCLE_PX) / CYCLE_PX
			_check(err <= STRIDE_TOL, "%s %s: stride %.1f screen px vs cycle travel %.1f px (off by %.0f%%)" % [cls, mv, stride, CYCLE_PX, err * 100.0])
	print("JOB107 WALK: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

extends SceneTree
## Job 104: touch buttons stay inside the iPhone safe area and never overlap,
## on landscape phones (thumb-corner layout) and on the portrait / iPad strip.

const TouchScript = preload("res://scripts/touch_controls.gd")
var passed := 0
var failed := 0

func _check(ok: bool, msg: String) -> void:
	if ok:
		passed += 1
		print("PASS  ", msg)
	else:
		failed += 1
		print("FAIL  ", msg)

func _initialize() -> void:
	var screens := {
		"iPhone 17 Pro landscape": [Vector2(1565, 720), 1565.0 / 874.0],
		"iPhone 17 Pro landscape, Safari": [Vector2(1790, 720), 1790.0 / 874.0],
		"iPhone 14 landscape": [Vector2(1787, 720), 1787.0 / 844.0],
		"iPhone SE landscape": [Vector2(1720, 720), 1720.0 / 667.0],
		"iPhone 14 portrait": [Vector2(1280, 2400), 1280.0 / 390.0],
		"iPad landscape": [Vector2(1280, 960), 1280.0 / 1024.0],
	}
	for screen_name in screens:
		var view: Vector2 = screens[screen_name][0]
		var u: float = screens[screen_name][1]
		var layout: Dictionary = TouchScript.compute_layout(view, u)
		var safe: Vector4 = layout.get("safe", TouchScript.safe_insets_pt(view, u))
		var safe_rect := Rect2(safe.x * u, safe.y * u, view.x - (safe.x + safe.z) * u, view.y - (safe.y + safe.w) * u)
		var rects: Dictionary = layout["buttons"]
		var keys: Array = rects.keys()
		var inside := keys.size() == 7
		var no_overlap := true
		var smallest := INF
		for i in keys.size():
			var r: Rect2 = rects[keys[i]]
			inside = inside and safe_rect.grow(0.5).encloses(r)
			smallest = minf(smallest, minf(r.size.x, r.size.y) / u)
			for j in range(i + 1, keys.size()):
				if r.intersects(rects[keys[j]]):
					no_overlap = false
		_check(inside, "%s (%s): all %d buttons inside the safe area %s" % [screen_name, layout["mode"], keys.size(), str(safe)])
		_check(no_overlap, "%s: no two buttons overlap" % screen_name)
		_check(smallest >= 44.0, "%s: smallest button side %.0f pt (>= 44 pt)" % [screen_name, smallest])
		if layout["mode"] == "side":
			var ml: Rect2 = rects["move_left"]
			var mr: Rect2 = rects["move_right"]
			var grouped: bool = ml.end.x <= mr.position.x and is_equal_approx(ml.position.y, mr.position.y)
			for slot in ["block_high", "block_low", "attack_high", "attack_low", "dodge"]:
				grouped = grouped and (rects[slot] as Rect2).position.x > view.x * 0.5
			grouped = grouped and mr.end.x < view.x * 0.5
			_check(grouped, "%s: < > side by side on the left, the five action buttons on the right" % screen_name)
			var low: Rect2 = rects["attack_low"]
			_check(low.end.y >= (rects["dodge"] as Rect2).end.y and low.end.y >= (rects["attack_high"] as Rect2).end.y,
				"%s: the low attack sits in the bottom row, nearest the resting thumb" % screen_name)
	# Explicit browser insets are honoured too.
	var custom: Dictionary = TouchScript.compute_layout(Vector2(1565, 720), 1565.0 / 874.0, Vector4(62, 0, 62, 24))
	var u2 := 1565.0 / 874.0
	var ok_custom := true
	for k in custom["buttons"]:
		var r: Rect2 = custom["buttons"][k]
		ok_custom = ok_custom and r.position.x >= 62 * u2 - 0.5 and r.end.x <= 1565 - 62 * u2 + 0.5 and r.end.y <= 720 - 24 * u2 + 0.5
	_check(ok_custom, "browser safe-area insets (62 / 62 / 24 pt) are respected")
	# Keyboard actions are unchanged.
	var keys_ok := true
	for action in ["move_left", "move_right", "attack_high", "attack_low", "block", "dodge", "signature"]:
		keys_ok = keys_ok and InputMap.has_action(action) and not InputMap.action_get_events(action).is_empty()
	_check(keys_ok, "keyboard actions still mapped")
	print("job104_touch_layout_test: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

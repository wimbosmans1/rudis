extends SceneTree
## Targeted check for job 26: layered gladiator sprites (body / armour /
## shield / weapon) and visible gear tiers (Worn .. Masterwork).
##   godot --headless --path . --fixed-fps 60 --script res://tests/layered_sprites_test.gd

var _main: Node2D
var _passes := 0
var _failures := 0

const TYPE_NAMES := ["MURMILLO", "RETIARIUS", "SECUTOR", "THRAEX", "HOPLOMACHUS", "PROVOCATOR"]


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		_passes += 1
	else:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _opaque_count(img: Image) -> int:
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				n += 1
	return n


## Compares visible pixels only (Godot's import bleeds colour into fully
## transparent pixels, which is never drawn).
func _differs(a: Image, b: Image) -> bool:
	if a.get_size() != b.get_size():
		return true
	for y in a.get_height():
		for x in a.get_width():
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			if ca.a == 0.0 and cb.a == 0.0:
				continue
			if ca != cb:
				return true
	return false


func _run() -> void:
	await _wait(2)
	var G := Fighter.GladiatorClass
	var p: Fighter = _main.player
	var o: Fighter = _main.opponent
	var red := Color(0.76, 0.16, 0.14)

	# ---- 1. All 6 types load all 4 layers, aligned, nearest-neighbour ----
	for kind in [G.MURMILLO, G.RETIARIUS, G.SECUTOR, G.THRAEX, G.HOPLOMACHUS, G.PROVOCATOR]:
		p.apply_class(kind)
		var tname: String = TYPE_NAMES[kind]
		var fs: Vector2i = p.sprite_frame_size(kind)
		var frames := 13 if kind == G.MURMILLO else 14
		var all_ok := true
		var dims_ok := true
		var tiers_ok := true
		for layer in Fighter.SPRITE_LAYERS:
			var sheet: Texture2D = p.layer_sheet(kind, layer)
			if sheet == null:
				all_ok = false
				continue
			if sheet.get_width() != fs.x * frames or sheet.get_height() != fs.y * 4:
				dims_ok = false
			for tier in 4:
				var img: Image = p.layer_image(kind, layer, tier)
				if img == null or img.get_width() != fs.x * frames or img.get_height() != fs.y:
					tiers_ok = false
				elif layer != "weapon" and _opaque_count(img) == 0:
					tiers_ok = false
		_check(all_ok, "%s loads body, armour, shield and weapon layers" % tname)
		_check(dims_ok, "%s layer sheets share the frame grid (%dx%d x %d frames, 4 tier rows)" % [tname, fs.x, fs.y, frames])
		_check(tiers_ok, "%s every layer has all 4 gear tiers at matching frame size" % tname)

		# Standard tier stacked = the approved single sheet, pixel for pixel.
		p.set_gear_tier(1)
		var comp: Image = p.layered_composite_image(kind, red)
		var ref_tex: Texture2D = Fighter.MURMILLO_SHEET if kind == G.MURMILLO else Fighter.TYPE_SHEETS[kind]
		var ref := ref_tex.get_image()
		ref.convert(Image.FORMAT_RGBA8)
		comp.convert(Image.FORMAT_RGBA8)
		var same := comp.get_width() == ref.get_width() and comp.get_height() == ref.get_height()
		if same:
			var worst := 0.0
			for y in ref.get_height():
				for x in ref.get_width():
					var a := comp.get_pixel(x, y)
					var b := ref.get_pixel(x, y)
					if a.a == 0.0 and b.a == 0.0:
						continue
					worst = maxf(worst, maxf(maxf(absf(a.r - b.r), absf(a.g - b.g)), maxf(absf(a.b - b.b), absf(a.a - b.a))))
			same = worst < 0.01
		_check(same, "%s Standard layers stack back into the approved sprite sheet exactly" % tname)
	_check(p.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "fighters render with nearest-neighbour filtering")

	# ---- 2. Independent and combined tier changes ----
	p.apply_class(G.MURMILLO)
	p.set_gear_tier(1)
	var base_layers := {}
	for layer in Fighter.SPRITE_LAYERS:
		base_layers[layer] = p.layer_image(G.MURMILLO, layer, p.layer_tier(layer))
	var reach_before := p.reach
	var state_before: int = p.state
	var facing_before := p.facing
	var scale_before := p.scale

	p.set_weapon_tier(3)
	_check(p.weapon_tier == 3 and p.armor_tier == 1 and p.shield_tier == 1, "set_weapon_tier changes only the weapon tier")
	_check(p.layer_tier("weapon") == 3 and p.layer_tier("armour") == 1 and p.layer_tier("shield") == 1,
		"weapon tier selects the weapon layer row only")
	_check(_differs(p.layer_image(G.MURMILLO, "weapon", 3), base_layers["weapon"]), "Masterwork weapon layer looks different from Standard")

	p.set_armor_tier(0)
	_check(p.armor_tier == 0 and p.weapon_tier == 3 and p.shield_tier == 1, "set_armor_tier changes only the armour tier")
	_check(_differs(p.layer_image(G.MURMILLO, "armour", 0), base_layers["armour"]), "Worn armour layer looks different from Standard")

	p.set_shield_tier(2)
	_check(p.shield_tier == 2 and p.armor_tier == 0 and p.weapon_tier == 3, "set_shield_tier changes only the shield tier")
	_check(_differs(p.layer_image(G.MURMILLO, "shield", 2), base_layers["shield"]), "Fine Forged shield layer looks different from Standard")

	var mixed: Image = p.layered_composite_image(G.MURMILLO, red)
	p.set_equipment(0, 3, 1)
	_check(p.weapon_tier == 0 and p.armor_tier == 3 and p.shield_tier == 1, "set_equipment sets weapon, armour and shield tiers together")
	_check(_differs(p.layered_composite_image(G.MURMILLO, red), mixed), "changing equipment changes the composed sprite")
	p.set_gear_tier(2)
	_check(p.weapon_tier == 2 and p.armor_tier == 2 and p.shield_tier == 2, "set_gear_tier sets all three pieces to one tier")
	p.set_gear_tier(9)
	_check(p.weapon_tier == 3, "gear tiers are clamped to Masterwork")
	p.set_gear_tier(-4)
	_check(p.armor_tier == 0, "gear tiers are clamped to Worn")

	# Every tier pair is visibly distinct on each gear layer, for every type.
	for kind in [G.MURMILLO, G.RETIARIUS, G.SECUTOR, G.THRAEX, G.HOPLOMACHUS, G.PROVOCATOR]:
		var distinct := true
		for layer in ["armour", "shield", "weapon"]:
			for a in 4:
				for b in range(a + 1, 4):
					if not _differs(p.layer_image(kind, layer, a), p.layer_image(kind, layer, b)):
						distinct = false
		_check(distinct, "%s: Worn, Standard, Fine Forged and Masterwork all look different on armour, shield and weapon" % TYPE_NAMES[kind])
		var body_same := true
		for tier in 4:
			if _differs(p.layer_image(kind, "body", tier), p.layer_image(kind, "body", 1)):
				body_same = false
		_check(body_same, "%s: the body layer stays the same across gear tiers" % TYPE_NAMES[kind])

	_check(p.reach == reach_before and p.state == state_before and p.facing == facing_before and p.scale == scale_before,
		"changing gear tiers leaves reach, animation state, facing and scale unchanged")
	var src := FileAccess.get_file_as_string("res://scripts/fighter.gd")
	_check(src.contains("scale.x = facing"), "facing still mirrors the whole layered sprite through scale.x")

	# Combat is untouched: a Standard and a Masterwork murmillo deal the same damage numbers.
	p.apply_class(G.MURMILLO)
	var dmg_std := p.damage_multiplier
	p.apply_class(G.MURMILLO)
	p.set_gear_tier(3)
	_check(is_equal_approx(p.damage_multiplier, dmg_std), "visual gear tier alone does not change combat damage")

	# ---- 3. Career gear flows into the arena ----
	var career: CareerState = _main.career
	for role in [CareerState.Role.SLAVE, CareerState.Role.FREE_GLADIATOR, CareerState.Role.LANISTA]:
		career.start_role(role, G.MURMILLO)
		for tier in 4:
			career.gear_tier = tier
			if role == CareerState.Role.LANISTA:
				# The lanista fights with the selected roster gladiator's own gear.
				career.roster[career.selected_fighter_index]["gear_tier"] = tier
			_main.start_career_bout()
			await _wait(2)
			var spec: Dictionary = career.current_bout_spec()
			var opp_tier := int(spec["gear_tier"])
			_check(p.weapon_tier == tier and p.armor_tier == tier and p.shield_tier == tier,
				"%s career: player gear tier %d shows on the player sprite" % [CareerState.Role.keys()[role], tier])
			_check(o.weapon_tier == opp_tier and o.armor_tier == opp_tier and o.shield_tier == opp_tier,
				"%s career: opponent bout gear tier %d shows on the opponent sprite" % [CareerState.Role.keys()[role], opp_tier])

	# Lanista roster: selecting another roster fighter shows that fighter's own gear.
	career.start_role(CareerState.Role.LANISTA, G.THRAEX)
	if career.roster.size() >= 2:
		career.roster[1]["gear_tier"] = CareerState.GearTier.MASTERWORK
		career.select_fighter(1)
		_main.start_career_bout()
		await _wait(2)
		_check(p.armor_tier == CareerState.GearTier.MASTERWORK and p.gladiator_class == int(career.roster[1]["kind"]),
			"Lanista roster fighter brings its own Masterwork gear into the arena")
	else:
		_check(false, "Lanista roster has at least two fighters")

	# Free Play returns to Standard gear.
	_main.start_round()
	await _wait(2)
	_check(p.weapon_tier == 1 and p.armor_tier == 1 and p.shield_tier == 1 and o.armor_tier == 1,
		"Free Play fighters show Standard gear after a career bout")

	print("layered_sprites_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)

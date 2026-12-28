class_name LatinGlossary
extends RefCounted
## Job 43 (Sprint 2B): Latin-to-English vocabulary used throughout Rudis.
## Definitions are grounded in Fik Meijer, "The Gladiators" (glossary and text),
## using the meanings the game itself gives each term (e.g. the summa rudis is
## the arena umpire with his wooden staff).
##
## Pictures reuse ONLY existing in-game art (assets/art/): verdict plates and
## sprite, arena layers, amphitheatre plates, and the layered gladiator sprites
## (body / armour / shield / weapon, Standard gear row). Nothing new is drawn.
## "layers" stacks existing layer frames into one composite fighter picture;
## "region" crops an existing texture. Entries without "art" are text-only.

const CATEGORY_ALL := "All"
const CATEGORIES: Array[String] = [
	"All", "Arena & Verdict", "Ludus & Career", "Gladiators", "Gear", "Rituals & Crowd",
]

const ARENA := "Arena & Verdict"
const LUDUS := "Ludus & Career"
const TYPES := "Gladiators"
const GEAR := "Gear"
const RITUAL := "Rituals & Crowd"

const LAYERS_DIR := "res://assets/art/layers/"
const SHEETS_DIR := "res://assets/art/"


## Composite of the existing layered sprite frames of one gladiator type
## (Standard gear tier = row 1). Frame sizes match scripts/fighter.gd.
static func fighter_art(kind: String, parts: Array = ["body", "armour", "shield", "weapon"]) -> Dictionary:
	var fw := 64 if kind == "murmillo" else 96
	var fh := 64 if kind == "murmillo" else 80
	var paths: Array[String] = []
	for p in parts:
		paths.append(LAYERS_DIR + kind + "_" + str(p) + ".png")
	return {"layers": paths, "region": Rect2(0, fh, fw, fh)}


## One existing gear layer (shield, weapon, armour) of a gladiator type.
static func gear_art(kind: String, part: String) -> Dictionary:
	var fw := 64 if kind == "murmillo" else 96
	var fh := 64 if kind == "murmillo" else 80
	return {"path": LAYERS_DIR + kind + "_" + part + ".png", "region": Rect2(0, fh, fw, fh)}


static func entries() -> Array[Dictionary]:
	var list: Array[Dictionary] = [
		{"latin": "ad digitum", "category": ARENA,
			"english": "\"To the finger\": the beaten gladiator raised a finger to ask the editor and crowd for mercy."},
		{"latin": "auctoramentum", "category": LUDUS,
			"english": "The contract a free man signed with a lanista to fight as a gladiator for a set time, pay and number of bouts. A signer was an auctoratus."},
		{"latin": "balteus", "category": GEAR,
			"english": "The broad belt worn over the loincloth; it held the subligaculum in place."},
		{"latin": "cena libera", "category": RITUAL,
			"english": "The \"free meal\": a public banquet given by the sponsor for the gladiators on the evening before the games.",
			"art": {"path": "res://assets/art/arena/crowd_0.png", "region": Rect2(225, 75, 105, 87)}},
		{"latin": "doctor", "category": LUDUS,
			"english": "A trainer in the ludus, often a retired gladiator, who taught fighting technique."},
		{"latin": "editor", "category": ARENA,
			"english": "The giver of the games: the man who paid for and presided over a munus and gave the final verdict on a beaten gladiator.",
			"art": {"path": "res://assets/art/verdict/editor_mitte.png"}},
		{"latin": "galerus", "category": GEAR,
			"english": "The metal shoulder guard on the left shoulder of the retiarius, protecting his otherwise bare head and shoulder.",
			"art": gear_art("retiarius", "armour")},
		{"latin": "gladius", "category": GEAR,
			"english": "The short, straight Roman sword, about 64-81 cm long, carried by the murmillo, secutor and provocator.",
			"art": gear_art("murmillo", "weapon")},
		{"latin": "harena", "category": ARENA,
			"english": "The sand of the arena floor, and by extension the arena itself where the gladiators fought.",
			"art": {"path": "res://assets/art/amphitheatres/colosseum.png"}},
		{"latin": "hoplomachus", "category": TYPES,
			"english": "A heavily armoured gladiator who fought mainly with a lance (hasta) and a small round shield, with a helmet, greaves and arm guard.",
			"art": fighter_art("hoplomachus")},
		{"latin": "hypogeum", "category": ARENA,
			"english": "The passageways, pens and cells under the arena floor, used to hold gladiators, animals and stage machinery."},
		{"latin": "iugula", "category": ARENA,
			"english": "\"Slit his throat!\" The crowd's cry demanding the death of a beaten gladiator.",
			"art": {"path": "res://assets/art/verdict/editor_iugula.png"}},
		{"latin": "lanista", "category": LUDUS,
			"english": "The gladiator manager: owner or trainer of a troupe, who hired gladiators out to the editors of games."},
		{"latin": "ludus", "category": LUDUS,
			"english": "The gladiator school where fighters lived and trained, such as the great imperial ludi in Rome."},
		{"latin": "manica", "category": GEAR,
			"english": "The padded or segmented arm guard protecting the sword arm.",
			"art": fighter_art("retiarius", ["body", "armour"])},
		{"latin": "mappa", "category": ARENA,
			"english": "The cloth or napkin dropped by the presiding official to signal the start of the games."},
		{"latin": "missio", "category": ARENA,
			"english": "Mercy: a defeated gladiator was allowed to leave the arena alive (missus, \"sent away\").",
			"art": {"path": "res://assets/art/verdict/editor_mitte.png"}},
		{"latin": "mitte", "category": ARENA,
			"english": "\"Let him go!\" The call to spare a beaten gladiator.",
			"art": {"path": "res://assets/art/verdict/editor_mitte.png"}},
		{"latin": "munus", "category": ARENA,
			"english": "A gladiator show (plural munera), originally a duty owed to an important person who had died.",
			"art": {"path": "res://assets/art/amphitheatres/pompeii.png"}},
		{"latin": "murmillo", "category": TYPES,
			"english": "A gladiator with a large oblong shield (scutum), a crested helmet with a fish emblem and a gladius, often matched against a thraex or retiarius.",
			"art": fighter_art("murmillo")},
		{"latin": "ocrea", "category": GEAR,
			"english": "A greave: metal leg armour on the shin. The murmillo wore one short greave, the thraex and hoplomachus tall greaves on both legs.",
			"art": fighter_art("thraex", ["body", "armour"])},
		{"latin": "palus", "category": LUDUS,
			"english": "The wooden training post that gladiators struck with wooden weapons during practice."},
		{"latin": "parmularii", "category": RITUAL,
			"english": "Fans of the gladiators who fought with a small shield (parma or parmula), above all the thraeces.",
			"art": {"path": "res://assets/art/arena/crowd_1.png", "region": Rect2(225, 75, 105, 87)}},
		{"latin": "parmula", "category": GEAR,
			"english": "The small, nearly square shield of the thraex.",
			"art": gear_art("thraex", "shield")},
		{"latin": "peculium", "category": LUDUS,
			"english": "Personal savings a slave was allowed to hold, for example from arena prize money."},
		{"latin": "pompa", "category": RITUAL,
			"english": "The opening procession of the games, when the gladiators paraded into the arena.",
			"art": {"path": "res://assets/art/amphitheatres/capua.png"}},
		{"latin": "primus palus", "category": LUDUS,
			"english": "\"First post\": the highest rank of gladiator. Below it came secundus palus, tertius palus and so on."},
		{"latin": "prolusio", "category": RITUAL,
			"english": "The warm-up before the serious fighting, in which the gladiators sparred with wooden weapons."},
		{"latin": "provocator", "category": TYPES,
			"english": "The \"challenger\": a gladiator with a rectangular shield, gladius, helmet and a breastplate (cardiophylax), usually fighting another provocator.",
			"art": fighter_art("provocator")},
		{"latin": "pulvinar", "category": ARENA,
			"english": "The imperial box in the middle of one long side of the arena, the best seat, reserved for the emperor.",
			"art": {"path": "res://assets/art/verdict/editor_mitte.png"}},
		{"latin": "rete", "category": GEAR,
			"english": "The weighted net of the retiarius, thrown to entangle an opponent.",
			"art": gear_art("retiarius", "shield")},
		{"latin": "retiarius", "category": TYPES,
			"english": "The \"net man\": a lightly equipped gladiator with net, trident and dagger, a shoulder guard (galerus) and no helmet.",
			"art": fighter_art("retiarius")},
		{"latin": "rudis", "category": LUDUS,
			"english": "The wooden sword. It was used for training, and a freed gladiator received one as the sign of his discharge."},
		{"latin": "sacramentum gladiatorium", "category": LUDUS,
			"english": "The gladiator's oath, swearing to endure burning, chains, beating and death by the sword."},
		{"latin": "scutarii", "category": RITUAL,
			"english": "Fans of the gladiators who fought with the large shield (scutum), such as the murmillones and secutores.",
			"art": {"path": "res://assets/art/arena/crowd_2.png", "region": Rect2(225, 75, 105, 87)}},
		{"latin": "scutum", "category": GEAR,
			"english": "The large, tall oblong shield carried by the murmillo, secutor and provocator.",
			"art": gear_art("murmillo", "shield")},
		{"latin": "secutor", "category": TYPES,
			"english": "The \"pursuer\": a heavily armed gladiator with a smooth, round helmet, scutum and gladius, usually matched against a retiarius.",
			"art": fighter_art("secutor")},
		{"latin": "sica", "category": GEAR,
			"english": "The short curved sword of the thraex, able to reach around an opponent's shield.",
			"art": gear_art("thraex", "weapon")},
		{"latin": "spoliarium", "category": ARENA,
			"english": "The room beside the arena where the equipment was stripped from dead gladiators."},
		{"latin": "stantes missi", "category": ARENA,
			"english": "\"Sent away standing\": an undecided fight in which both gladiators left the arena alive and unbowed."},
		{"latin": "subligaculum", "category": GEAR,
			"english": "The loincloth worn by gladiators, held by the balteus.",
			"art": fighter_art("murmillo", ["body"])},
		{"latin": "summa rudis", "category": ARENA,
			"english": "The chief umpire of the bout, who carried a long wooden staff, separated the fighters and stopped the fight for the verdict.",
			"art": {"path": "res://assets/art/verdict/summa_rudis_sprite.png"}},
		{"latin": "thraex", "category": TYPES,
			"english": "The \"Thracian\": a gladiator with a curved sword (sica), a small shield (parmula), a griffin-crested helmet and high greaves.",
			"art": fighter_art("thraex")},
		{"latin": "tiro", "category": LUDUS,
			"english": "A recruit: a gladiator who had not yet fought in the arena."},
		{"latin": "tridens", "category": GEAR,
			"english": "The trident, the three-pronged spear of the retiarius.",
			"art": gear_art("retiarius", "weapon")},
		{"latin": "velarium", "category": ARENA,
			"english": "The great awning stretched over the amphitheatre to shade the spectators from the sun.",
			"art": {"path": "res://assets/art/arena/velarium_0.png", "region": Rect2(180, 0, 192, 48)}},
		{"latin": "veteranus", "category": LUDUS,
			"english": "A veteran: a gladiator who had survived his first fight and gone on to gain experience."},
	]
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["latin"]).naturalnocasecmp_to(str(b["latin"])) < 0)
	return list


static func entries_in_category(category: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in entries():
		if category == CATEGORY_ALL or category.is_empty() or str(e["category"]) == category:
			out.append(e)
	return out


## Builds the picture for an entry from existing art, or null when it has none.
static func make_texture(art: Dictionary) -> Texture2D:
	if art.is_empty():
		return null
	var region: Rect2 = art.get("region", Rect2())
	if art.has("layers"):
		var composite: Image = null
		for p in art["layers"]:
			var path := str(p)
			if not ResourceLoader.exists(path):
				continue
			var tex := load(path) as Texture2D
			if tex == null:
				continue
			var img := tex.get_image()
			if img == null:
				continue
			img = img.duplicate()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			if region.size.x > 0:
				img = img.get_region(Rect2i(region))
			if composite == null:
				composite = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
			composite.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
		if composite == null:
			return null
		return _cropped(composite)
	var single := str(art.get("path", ""))
	if single.is_empty() or not ResourceLoader.exists(single):
		return null
	var base := load(single) as Texture2D
	if base == null:
		return null
	if region.size.x <= 0:
		return base
	var at := AtlasTexture.new()
	at.atlas = base
	at.region = region
	at.filter_clip = true
	# Trim transparent margins so the subject fills the thumbnail.
	var src := base.get_image()
	if src != null:
		src = src.duplicate()
		if src.is_compressed():
			src.decompress()
		src.convert(Image.FORMAT_RGBA8)
		return _cropped(src.get_region(Rect2i(region)))
	return at


static func _cropped(img: Image) -> Texture2D:
	var used := img.get_used_rect()
	if used.size.x > 0 and used.size.y > 0:
		img = img.get_region(used)
	return ImageTexture.create_from_image(img)

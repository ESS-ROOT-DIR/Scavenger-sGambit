extends RefCounted
## The vessel and the mantle (Micheal, 2026-12-18: "I'm some
## dude on a farm but suddenly these gods in matches. As long
## as it's smart and sexy, fill that plot hole anyway you see
## fit."). The fill: nobody in a match is a god. Atlas,
## Lilith, Hyperion are MANTLES, borrowed aspects the old
## powers lend to mortal scavengers who take the gambit.
## You are the Scavenger, the person you made, on your farm
## in your own clothes. A match lends you a mantle: your
## face, your body, your hair stay yours, the outfit and
## signature become the god's. Rivals are the same deal,
## people with names wearing borrowed mantles, which is why
## cards and matches name the person (Nyx), never the mantle
## she happened to wear, and heads carry HP bars, no tags.
##
## Pure data over character creator dictionaries. Identity
## sections (body, skin, face, hair) belong to the person;
## outfit and accessory belong to the mantle.

const Creator := preload(
	"res://addons/character_creator/character_creator.gd")
const ActorSkin := preload("res://game/actor_skin.gd")

const IDENTITY_SECTIONS := ["body", "skin", "face", "hair"]
const LORE_TITLE := "You are not a god."
const LORE := "You are the Scavenger. The gods do not enter " \
	+ "the gambit, they lend their mantles to mortals bold " \
	+ "enough to wear them. On the farm you are yourself, " \
	+ "in your own clothes. In a match your face stays " \
	+ "yours and the mantle does the rest. Nyx is a person. " \
	+ "Lilith is just what she was wearing."

## The person before any making: the scavenger preset, so a
## fresh save already has a body that is theirs to change.
static func default_vessel() -> Dictionary:
	var d := Creator.preset_data("scavenger")
	d["name"] = "Scavenger"
	return Creator.normalize(d)

## Starting looks (Micheal 2026-12-18): a male and a female
## preset, plus a few curated looks each, colour and style
## together, so nobody starts from a blank slider wall.
## A look is a whole person; applying one keeps your name.
const LOOKS := [
	["male", "Male"], ["female", "Female"],
	["male_farmer", "M Farmer"], ["female_farmer", "F Farmer"],
	["male_hunter", "M Hunter"],
	["female_huntress", "F Huntress"],
	["male_smith", "M Smith"], ["female_weaver", "F Weaver"],
	["male_elder", "M Elder"], ["female_elder", "F Elder"],
]

static func look_data(look_id: String) -> Dictionary:
	var d := Creator.default_data()
	var female := look_id.begins_with("female")
	if female:
		d["body"].merge({"build": 0.92, "shoulder": 0.92,
			"hip": 1.12, "jaw": 0.85, "height": 0.98}, true)
		d["hair"].merge({"style": "long", "color": "4a2c17",
			"facial": "none"}, true)
		d["outfit"].merge({"top": "jacket",
			"bottom": "leggings", "shoes": "boots",
			"primary": "6b3a5c", "secondary": "3a2e3a",
			"trim": "c9a44a"}, true)
	else:
		d["body"].merge({"build": 1.05, "shoulder": 1.12,
			"hip": 0.95, "jaw": 1.12, "height": 1.0}, true)
		d["hair"].merge({"style": "crop", "color": "2e1d12",
			"facial": "stubble",
			"facial_color": "2e1d12"}, true)
		d["outfit"].merge({"top": "tunic", "bottom": "pants",
			"shoes": "boots", "primary": "46543a",
			"secondary": "5a4632", "trim": "96683a"}, true)
	match look_id:
		"male_farmer":
			d["skin"]["tone"] = "b9835a"
			d["hair"].merge({"style": "curly",
				"color": "6e4423", "facial": "beard",
				"facial_color": "6e4423"}, true)
			d["outfit"].merge({"hat": "cap",
				"pattern": "stripes", "primary": "6e5636",
				"secondary": "46543a", "trim": "c94f2e",
				"backpack": true}, true)
			d["accessory"]["scarf"] = true
		"female_farmer":
			d["skin"]["tone"] = "d19a6b"
			d["face"]["eye_color"] = "2e5c3a"
			d["hair"].merge({"style": "braid",
				"color": "96683a"}, true)
			d["outfit"].merge({"top": "tunic",
				"bottom": "pants", "hat": "bandana",
				"pattern": "plaid", "primary": "a85a2e",
				"secondary": "5a4632", "trim": "ece5d4",
				"backpack": true}, true)
		"male_hunter":
			d["body"].merge({"build": 0.95, "limb": 1.08},
				true)
			d["skin"]["tone"] = "9c6642"
			d["hair"].merge({"style": "ponytail",
				"color": "17120e", "facial": "goatee",
				"facial_color": "17120e"}, true)
			d["outfit"].merge({"top": "jacket", "hat": "hood",
				"gloves": true, "primary": "3d5c3a",
				"secondary": "2e3a2a", "trim": "96683a"},
				true)
		"female_huntress":
			d["body"].merge({"build": 0.88, "limb": 1.1},
				true)
			d["skin"]["tone"] = "f0c8a0"
			d["face"]["eye_color"] = "2e5c3a"
			d["hair"].merge({"style": "ponytail",
				"color": "8a4a26"}, true)
			d["outfit"].merge({"top": "vest",
				"bottom": "leggings", "hat": "hood",
				"gloves": true, "primary": "4a6a52",
				"secondary": "2e4a34", "trim": "c0c8c0"},
				true)
			d["accessory"]["earrings"] = true
		"male_smith":
			d["body"].merge({"build": 1.3, "shoulder": 1.24,
				"jaw": 1.25}, true)
			d["skin"]["tone"] = "7a4b2a"
			d["hair"].merge({"style": "bald",
				"facial": "full_beard",
				"facial_color": "3a2a1e"}, true)
			d["outfit"].merge({"top": "vest", "gloves": true,
				"pattern": "chevrons", "primary": "5a3a26",
				"secondary": "2e2e36", "trim": "e07830"},
				true)
		"female_weaver":
			d["skin"]["tone"] = "e3b184"
			d["face"]["eye_color"] = "2e4a7a"
			d["hair"].merge({"style": "bun",
				"color": "17120e"}, true)
			d["outfit"].merge({"top": "dress",
				"bottom": "skirt", "shoes": "sandals",
				"pattern": "diamonds", "primary": "4a2e7a",
				"secondary": "2e1e4a", "trim": "e3c98f"},
				true)
			d["accessory"].merge({"earrings": true,
				"necklace": true}, true)
		"male_elder":
			d["body"].merge({"build": 0.9, "height": 0.96,
				"jaw": 0.95}, true)
			d["skin"]["tone"] = "e3b184"
			d["face"]["brow"] = 1.3
			d["hair"].merge({"style": "long",
				"color": "b8b8bc", "facial": "full_beard",
				"facial_color": "b8b8bc"}, true)
			d["outfit"].merge({"top": "robe", "cape": true,
				"pattern": "stars", "primary": "3a4a6a",
				"secondary": "24304a", "trim": "b8b8bc"},
				true)
			d["accessory"]["glasses"] = true
		"female_elder":
			d["body"].merge({"build": 0.88, "height": 0.94},
				true)
			d["skin"]["tone"] = "f0c8a0"
			d["face"]["eye_color"] = "5c7a99"
			d["hair"].merge({"style": "bob",
				"color": "eceae4"}, true)
			d["outfit"].merge({"top": "robe",
				"bottom": "skirt", "shoes": "shoes",
				"pattern": "dots", "primary": "7a3d5c",
				"secondary": "4a2e3a", "trim": "ece5d4"},
				true)
			d["accessory"].merge({"necklace": true,
				"glasses": true}, true)
	d["accessory"]["signature"] = "none"
	return Creator.normalize(d)

## Saved vessel or the default, always complete and buildable.
static func vessel_of(raw: Variant) -> Dictionary:
	if raw is Dictionary and not (raw as Dictionary).is_empty():
		return Creator.normalize(raw)
	return default_vessel()

static func display_name(raw: Variant) -> String:
	var n := str(vessel_of(raw).get("name", "")).strip_edges()
	return n if n != "" else "Scavenger"

## Farm body: the person as made, own outfit, no mantle.
static func farm_data(raw: Variant) -> Dictionary:
	return vessel_of(raw)

## Match body: mantle outfit and signature over the person's
## own identity. Unknown archetype wears no mantle and stays
## themselves, which is the honest fallback, never a god suit
## with somebody else's face.
static func mantle_data(raw: Variant, archetype: String) -> Dictionary:
	var vessel := vessel_of(raw)
	var preset := ActorSkin.preset_for(archetype)
	if preset == "":
		return vessel
	var out := Creator.preset_data(preset)
	for sec in IDENTITY_SECTIONS:
		out[sec] = (vessel[sec] as Dictionary).duplicate(true)
	out["name"] = vessel["name"]
	out["seed"] = vessel["seed"]
	return Creator.normalize(out)

## A rival is a person too: deterministic identity seeded by
## their normalized name, so Nyx has one face across runs and
## difficulties while the mantle she wears can change with
## the roster. Signature props stay the mantle's.
static func rival_vessel(rival_name: String) -> Dictionary:
	var d := Creator.random_data(
		abs(hash("vessel:" + rival_name)) % 1000003)
	d["name"] = rival_name
	# A person, not a costume: no god signature of their own.
	d["accessory"]["signature"] = "none"
	return Creator.normalize(d)

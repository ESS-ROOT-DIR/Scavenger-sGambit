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

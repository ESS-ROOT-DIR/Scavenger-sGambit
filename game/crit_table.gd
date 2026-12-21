extends RefCounted
## Crit table, single source. Base 10% chance, 2.0x damage.
## Dagger +5% chance for whoever holds it. Rivals crit +10
## points over their class (NPCs crit more, capped 35).
## Creatures low, turrets never.

const BASE_CHANCE := 0.10
const BASE_MULT := 2.0
const DAGGER_BONUS := 0.05
const RIVAL_BONUS := 0.10
const RIVAL_CAP := 0.35

const CLASS_BONUS := {
	"archer": 0.15, "phantom": 0.10, "climber": 0.05,
	"monk": 0.05, "starfall": 0.05,
}
const CLASS_MULT := {
	"archer": 2.5, "phantom": 2.5, "climber": 2.25,
	"monk": 2.25,
}
const CREATURE := {
	"beast": {"chance": 0.15, "mult": 1.5},
	"bat": {"chance": 0.10, "mult": 1.5},
	"critter": {"chance": 0.05, "mult": 1.5},
	"grunt": {"chance": 0.10, "mult": 1.5},
	"turret": {"chance": 0.0, "mult": 1.0},
}

## Dagger family, not one exact title: shipped daggers are
## Stone Dagger / Iron Dagger / Mithril Double Daggers, and
## keying the bonus to "Dagger" alone meant no shipped
## dagger ever crit-bonused (SG1-126). Single source for
## every dagger-family check.
static func is_dagger_title(title: String) -> bool:
	return "dagger" in title.to_lower()

## kind: player, rival, creature. id: class or creature skin.
static func row(kind: String, id: String,
		weapon_title: String = "") -> Dictionary:
	var dagger := DAGGER_BONUS if is_dagger_title(weapon_title) else 0.0
	if kind == "creature":
		var entry: Dictionary = CREATURE.get(id,
			{"chance": BASE_CHANCE, "mult": 1.5})
		return {"chance": float(entry["chance"]) + dagger,
			"mult": float(entry["mult"])}
	# Vulcan never crits (Micheal 2026-12-21 10:47
	# EST): base damage, blast resistance only.
	if id == "bomber":
		return {"chance": 0.0, "mult": 1.0}
	var chance := BASE_CHANCE + float(CLASS_BONUS.get(id, 0.0))
	if kind == "rival":
		chance = minf(chance + RIVAL_BONUS, RIVAL_CAP)
	return {"chance": chance + dagger,
		"mult": float(CLASS_MULT.get(id, BASE_MULT))}

static func table() -> Array:
	var out: Array = []
	for id in ["shield", "archer", "climber", "bomber", "mage",
			"healer", "phantom", "monk", "starfall"]:
		out.append({"kind": "player", "id": id,
			"row": row("player", id)})
		out.append({"kind": "rival", "id": id,
			"row": row("rival", id)})
	for id in CREATURE:
		out.append({"kind": "creature", "id": id,
			"row": row("creature", id)})
	return out

extends RefCounted
## Rival roster by difficulty (Micheal, 2026-12-18): Normal
## rivals are Atlas, Artemis, and Zephyr, the only ones you can
## run into. Hard adds Vulcan and Merlin to the roster. Hell
## adds Vesta and Lilith. Nightmare adds Wukong and Hyperion.
## The roster IS the rival count: 3 / 5 / 7 / 9 rivals, every
## pantheon class in the match at Nightmare. Pure data; main.gd
## builds the bodies, rival.gd wears the skin.
##
## Names keep the existing name-to-class pairs (Iris is Atlas,
## Mara Artemis, Vex Zephyr, Bram Vulcan, Koda Merlin, Sable
## Vesta). Nyx, Jin, and Sol are new match names for Lilith,
## Wukong, and Hyperion, flagged for Micheal. Orin the grunt
## retires from matches; he stays a farm neighbour in
## rival_state, which is a separate seven-name farm roster.

const ENTRIES := [
	{"archetype": "shield", "title": "Atlas", "name": "Iris",
		"hp": 140.0, "min_difficulty": 0},
	{"archetype": "archer", "title": "Artemis", "name": "Mara",
		"hp": 80.0, "min_difficulty": 0},
	{"archetype": "climber", "title": "Zephyr", "name": "Vex",
		"hp": 80.0, "min_difficulty": 0},
	{"archetype": "bomber", "title": "Vulcan", "name": "Bram",
		"hp": 110.0, "min_difficulty": 1},
	{"archetype": "mage", "title": "Merlin", "name": "Koda",
		"hp": 70.0, "min_difficulty": 1},
	{"archetype": "healer", "title": "Vesta", "name": "Sable",
		"hp": 95.0, "min_difficulty": 2},
	{"archetype": "phantom", "title": "Lilith", "name": "Nyx",
		"hp": 60.0, "min_difficulty": 2},
	{"archetype": "monk", "title": "Wukong", "name": "Jin",
		"hp": 90.0, "min_difficulty": 3},
	{"archetype": "starfall", "title": "Hyperion", "name": "Sol",
		"hp": 85.0, "min_difficulty": 3},
]

## Roster entries live at a difficulty tier, introduction order.
static func roster_for(difficulty: int) -> Array:
	var d := clampi(difficulty, 0, 3)
	var out: Array = []
	for entry in ENTRIES:
		if int(entry["min_difficulty"]) <= d:
			out.append(entry)
	return out

static func count_for(difficulty: int) -> int:
	return roster_for(difficulty).size()

static func archetypes_for(difficulty: int) -> Array:
	var out: Array = []
	for entry in roster_for(difficulty):
		out.append(str(entry["archetype"]))
	return out

static func titles_for(difficulty: int) -> Array:
	var out: Array = []
	for entry in roster_for(difficulty):
		out.append(str(entry["title"]))
	return out

## Titles that join the roster AT this tier, for select screens.
static func added_at(difficulty: int) -> Array:
	var d := clampi(difficulty, 0, 3)
	var out: Array = []
	for entry in ENTRIES:
		if int(entry["min_difficulty"]) == d:
			out.append(str(entry["title"]))
	return out

static func entry_for(archetype: String) -> Dictionary:
	for entry in ENTRIES:
		if str(entry["archetype"]) == archetype:
			return entry
	return {}

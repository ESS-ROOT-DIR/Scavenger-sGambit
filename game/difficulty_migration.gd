extends RefCounted
## Old order Normal Hard Nightmare Hell -> new Normal Hard Hell Nightmare.
## Pure, caller applies in meta load. Idempotent via marker.
const MARKER := "difficulty_order_v2"
static func map_index(old: int) -> int:
	match clampi(old, 0, 3):
		2: return 3
		3: return 2
		_: return clampi(old, 0, 3)
static func migrate(save: Dictionary) -> Dictionary:
	var out := save.duplicate(true)
	if bool(out.get(MARKER, false)):
		return out
	out["difficulty"] = map_index(int(out.get("difficulty", 0)))
	out["difficulty_unlocked_max"] = map_index(int(out.get("difficulty_unlocked_max", 0)))
	var wins: Dictionary = out.get("victories_by_difficulty", {})
	var swapped := {}
	for key in wins:
		swapped[str(map_index(int(key)))] = int(wins[key])
	out["victories_by_difficulty"] = swapped
	out[MARKER] = true
	return out

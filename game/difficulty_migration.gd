extends RefCounted
## Old order Normal Hard Nightmare Hell -> new Normal Hard Hell Nightmare.
## Pure, caller applies in meta load. Idempotent via marker.
const MARKER := "difficulty_order_v2"
static func map_index(old: int) -> int:
	match clampi(old, 0, 3):
		2: return 3
		3: return 2
		_: return clampi(old, 0, 3)
static func _num(value: Variant) -> int:
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] \
			and not is_nan(float(value)):
		return int(value)
	return 0

static func migrate(save: Dictionary) -> Dictionary:
	var out := save.duplicate(true)
	if bool(out.get(MARKER, false)):
		return out
	out["difficulty"] = map_index(_num(out.get("difficulty", 0)))
	out["difficulty_unlocked_max"] = map_index(
		_num(out.get("difficulty_unlocked_max", 0)))
	# Wins arrive as dict {tier: wins} or prestige array
	# [normal, hard, nightmare, hell]; both swap 2<->3.
	# Anything else passes through for apply_parsed to clean.
	var wins: Variant = out.get("victories_by_difficulty", {})
	if wins is Dictionary:
		var swapped := {}
		for key in wins:
			var tier := _num(key) if typeof(key) != TYPE_STRING \
				else int(key) if str(key).is_valid_int() else -1
			if tier >= 0 and tier < 4:
				swapped[str(map_index(tier))] = maxi(0,
					_num(wins[key]))
		out["victories_by_difficulty"] = swapped
	elif wins is Array and wins.size() > 3:
		var swapped_arr: Array = wins.duplicate()
		swapped_arr[2] = wins[3]
		swapped_arr[3] = wins[2]
		out["victories_by_difficulty"] = swapped_arr
	out[MARKER] = true
	return out

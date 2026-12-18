extends Node
## Skill points, prerequisites, and effect totals. The game decides
## how points are earned (here: one per level-up) and applies the
## effects. load_skills() accumulates: loading again keeps old
## skills, and a duplicate id replaces the earlier skill. An
## unlocked id that is no longer loaded crashes can_unlock(),
## effect_total(), and unlocked_skills().

signal unlocked(skill: Resource)
signal points_changed(points: int)

var points := 0
var _skills := {}   # id -> Skill
var _unlocked: Array[String] = []

func load_skills(list: Array) -> void:
	for s in list:
		_skills[s.id] = s

func skill(id: String) -> Resource:
	return _skills.get(id)

func all_skills() -> Array:
	return _skills.values()

func skill_count() -> int:
	return _skills.size()

func is_unlocked(id: String) -> bool:
	return id in _unlocked

func can_unlock(s: Resource) -> bool:
	if s == null or is_unlocked(s.id):
		return false
	if str(s.get("pool")) != "tree":
		return false
	if points < s.cost:
		return false
	for p in s.prereqs:
		if not is_unlocked(p):
			return false
	if str(s.get("exclusive_group")) != "":
		for id in _unlocked:
			if str(_skills[id].get("exclusive_group")) == str(s.get("exclusive_group")):
				return false
	return true

func unlock(s: Resource) -> bool:
	if not can_unlock(s):
		return false
	points -= s.cost
	_unlocked.append(s.id)
	unlocked.emit(s)
	points_changed.emit(points)
	return true

## Shrine path: take a loaded relic for free. Ignores cost and prereqs, but
## never an id that is already unlocked or was not loaded.
func grant(s: Resource) -> bool:
	if s == null or is_unlocked(s.id) or not _skills.has(s.id):
		return false
	_unlocked.append(s.id)
	unlocked.emit(s)
	return true

## Remove one granted skill without touching points or other skills.
## Class relic swaps use this so another class's relics go inactive.
func revoke(id: String) -> bool:
	if id not in _unlocked: return false
	_unlocked.erase(id)
	return true

func add_points(n: int) -> void:
	points += n
	points_changed.emit(points)

func effect_total(stat: String) -> float:
	var total := 0.0
	for id in _unlocked:
		total += float(_skills[id].effects.get(stat, 0.0))
	return total

func available() -> Array:
	var out := []
	for s in _skills.values():
		if can_unlock(s):
			out.append(s)
	return out

func unlocked_skills() -> Array:
	var out := []
	for id in _unlocked:
		out.append(_skills[id])
	return out

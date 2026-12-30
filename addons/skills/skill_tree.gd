extends Node
## Skill points, prerequisites, and effect totals. The game decides
## how points are earned (here: one per level-up) and applies the
## effects. load_skills() accumulates: loading again keeps old
## skills, and a duplicate id replaces the earlier skill.
##
## Junk cannot mint points or void the tree: null, blank-id, and
## non-skill rows are skipped on load (the rest still load), only
## the exact loaded skill can unlock or be granted (an unloaded
## or impostor resource with a known id is refused), a negative
## cost reads 0, negative point grants are inert, and junk or
## non-finite effect values read 0. An unlocked id that is no
## longer loaded is skipped by every read, never a crash.

signal unlocked(skill: Resource)
signal points_changed(points: int)

var points := 0
var _skills := {}   # id -> Skill
var _unlocked: Array[String] = []


static func _clean_id(v: Variant) -> String:
	if v is String and v.strip_edges() != "":
		return v
	return ""


static func _skill_id(s: Resource) -> String:
	if s == null or not is_instance_valid(s):
		return ""
	return _clean_id(s.get("id"))


## A skill row must carry the skill shape; a bare resource with
## only an id is junk, however it was loaded.
static func _is_skill(s: Resource) -> bool:
	return _skill_id(s) != "" and s.get("effects") is Dictionary \
		and s.get("prereqs") is Array


static func _cost(s: Resource) -> int:
	var v: Variant = s.get("cost")
	if typeof(v) == TYPE_INT:
		return clampi(v, 0, 1000000000)
	if typeof(v) == TYPE_FLOAT and is_finite(v):
		return clampi(int(v), 0, 1000000000)
	return 0


static func _clean_text(v: Variant) -> String:
	return v if v is String else ""


func _points() -> int:
	return clampi(points, 0, 1000000000)


func _is_loaded(s: Resource) -> bool:
	var id := _skill_id(s)
	return id != "" and _is_skill(s) and _skills.get(id) == s


func load_skills(list: Array) -> void:
	for s in list:
		if s is Resource and _is_skill(s):
			_skills[_skill_id(s)] = s


func skill(id: String) -> Resource:
	var clean := _clean_id(id)
	if clean == "":
		return null
	var s: Variant = _skills.get(clean)
	return s if s is Resource and _skill_id(s) == clean else null


func all_skills() -> Array:
	var out := []
	for id in _skills:
		var s: Variant = _skills[id]
		if s is Resource and _skill_id(s) == id:
			out.append(s)
	return out


func skill_count() -> int:
	return all_skills().size()


func is_unlocked(id: String) -> bool:
	return _clean_id(id) != "" and id in _unlocked


func can_unlock(s: Resource) -> bool:
	if not _is_loaded(s) or is_unlocked(_skill_id(s)):
		return false
	if _clean_text(s.get("pool")) != "tree":
		return false
	if _points() < _cost(s):
		return false
	for p in s.get("prereqs"):
		if not p is String or not is_unlocked(p):
			return false
	var group := _clean_text(s.get("exclusive_group"))
	if group != "":
		for id in _unlocked:
			var other: Variant = _skills.get(id)
			if other is Resource \
					and _clean_text(other.get("exclusive_group")) == group:
				return false
	return true


func unlock(s: Resource) -> bool:
	if not can_unlock(s):
		return false
	points = _points() - _cost(s)
	_unlocked.append(_skill_id(s))
	unlocked.emit(s)
	points_changed.emit(points)
	return true


## Shrine path: take a loaded relic for free. Ignores cost and prereqs, but
## never an id that is already unlocked or was not loaded.
func grant(s: Resource) -> bool:
	if not _is_loaded(s) or is_unlocked(_skill_id(s)):
		return false
	_unlocked.append(_skill_id(s))
	unlocked.emit(s)
	return true


## Remove one granted skill without touching points
## or other skills. Swap and respec callers use this;
## any points refund is the caller's law, not baked
## in here. False when the id was not unlocked.
func revoke(id: String) -> bool:
	if not is_unlocked(id):
		return false
	while id in _unlocked:
		_unlocked.erase(id)
	return true


## Negative grants are inert; stored negative points self-heal.
func add_points(n: int) -> void:
	if n <= 0:
		return
	points = clampi(_points() + n, 0, 1000000000)
	points_changed.emit(points)


func effect_total(stat: String) -> float:
	if stat.strip_edges() == "":
		return 0.0
	var total := 0.0
	var seen := {}
	for id in _unlocked:
		if seen.has(id):
			continue
		seen[id] = true
		var s: Variant = _skills.get(id)
		if not s is Resource:
			continue
		var effects: Variant = s.get("effects")
		if not effects is Dictionary:
			continue
		var v: Variant = effects.get(stat, 0.0)
		if (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT) \
				and is_finite(float(v)):
			total += float(v)
	if not is_finite(total):
		return clampf(total, -1.0e15, 1.0e15) if not is_nan(total) else 0.0
	return clampf(total, -1.0e15, 1.0e15)


func available() -> Array:
	var out := []
	for s in all_skills():
		if can_unlock(s):
			out.append(s)
	return out


func unlocked_skills() -> Array:
	var out := []
	var seen := {}
	for id in _unlocked:
		if seen.has(id):
			continue
		seen[id] = true
		var s: Variant = _skills.get(id)
		if s is Resource and _skill_id(s) == id:
			out.append(s)
	return out

extends Node
## A local leaderboard, with a backend seam. submit() keeps the top
## 10 scores per board (top() returns 5 by default) and persists to
## user://leaderboard.json. The file loads in _ready(), and also
## lazily on first use, so a submit before _ready() merges with
## the persisted boards instead of overwriting them. Set `backend`
## to a Play Games plugin later and submits forward to it too. The
## backend only needs submit_score(board, score).
##
## Junk cannot wedge a board: a hand-edited save (board not an
## array, entries that are not dicts, missing scores; string scores land, round 163) loads
## as the clean subset, sorted and capped, instead of
## script-erroring best()/top()/submit(). An empty board name
## submits nowhere, an empty player name reads "You", a negative
## top(n) reads empty, and a freed backend forwards nowhere.

const AtomicJson := preload("res://addons/atomic_json/atomic_json.gd")
const PATH := "user://leaderboard.json"
const KEEP := 10

var backend: Variant = null
var _boards := {}  # board -> Array of {"score": int, "name": String}
var _loaded := false

## Round 202: containers land beside bare values.
## Padded/cased wrapper keys land exact-first.
static func _key_name(k: Variant) -> String:
	if k is String or k is StringName:
		return String(k).strip_edges().to_lower() \
			.substr(0, 200)
	return ""


static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == _key_name(key):
			return true
	return false


static func _lookup_key(d: Variant, key: String,
		fallback: Variant = null) -> Variant:
	if d is Dictionary:
		if d.has(key):
			return d[key]
		for k in d:
			if _key_name(k) == _key_name(key):
				return d[k]
	return fallback


## Generic wrappers land beside the caller's own
## keys: value/data/state/record/payload/args/params.
static func _unwrap(v: Variant, keys: Array,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	var wraps: Array = keys + ["value", "data",
		"state", "record", "payload", "args",
		"params"]
	if v is PackedStringArray and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if (v is PackedInt32Array
			or v is PackedInt64Array
			or v is PackedFloat32Array
			or v is PackedFloat64Array
			or v is PackedByteArray) and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if v is Array and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) in wraps:
		return _unwrap(v[1], keys, depth + 1)
	if v is Dictionary:
		for key in wraps:
			if _has_key(v, key):
				return _unwrap(_lookup_key(v, key),
					keys, depth + 1)
	return v

static func _clean_text(value: Variant) -> String:
	value = _unwrap(value, ["board", "name",
		"player", "id", "title"])
	if typeof(value) == TYPE_STRING \
			or typeof(value) == TYPE_STRING_NAME:
		return String(value).strip_edges().substr(0, 500)
	return ""


## Round 163: junk values are inert. Variant entry points
## and caller vars, StringName/padded boards land, string
## scores and top counts land, bool is not a number,
## numeric boards refused, single/array rows land.
## Cap before int(): a huge float must clamp, never overflow.
static func _clean_score(value: Variant) -> Variant:
	var n: Variant = _unwrap(value, ["score",
		"count", "amount", "n", "limit"])
	if n is String or n is StringName:
		var text := String(n).strip_edges()
		if not text.is_valid_float():
			return null
		n = text.to_float()
	if typeof(n) == TYPE_INT:
		return clampi(n, -1000000000000, 1000000000000)
	if typeof(n) == TYPE_FLOAT and is_finite(n):
		return int(clampf(n,
			-1000000000000.0, 1000000000000.0))
	return null


## Board rows: a list, one row dict, or nothing.
static func _rows_list(raw: Variant) -> Array:
	raw = _unwrap(raw, ["rows", "entries",
		"scores", "list"])
	if raw is Array:
		return raw
	if raw is Dictionary:
		return [raw]
	return []

## Arity-checked seam: a backend/bag with the wrong method
## shape forwards nowhere instead of script-erroring inside.
static func _method_accepts(obj: Variant, method: String,
		argc: int) -> bool:
	if obj == null or typeof(obj) != TYPE_OBJECT \
			or not is_instance_valid(obj) \
			or not obj.has_method(method):
		return false
	for m in obj.get_method_list():
		if str(m.get("name", "")) == method:
			var total: int = (m.get("args", []) as Array).size()
			var defaults: int = (m.get("default_args", [])
				as Array).size()
			return total - defaults <= argc and argc <= total
	return false
func submit(board: Variant, score: Variant,
		player_name: Variant = "You") -> void:
	var clean_board := _clean_text(board)
	var clean_score: Variant = _clean_score(score)
	if clean_board == "" or clean_score == null:
		return
	_ensure_loaded()
	var entries := _entries(clean_board)
	var clean_name := _clean_text(player_name)
	entries.append({"score": clean_score,
		"name": clean_name if clean_name != "" else "You"})
	entries.sort_custom(func(a, b): return a["score"] > b["score"])
	_boards[clean_board] = entries.slice(0, KEEP)
	_save()
	var seam: Variant = _unwrap(backend, ["backend"])
	if _method_accepts(seam, "submit_score", 2):
		seam.submit_score(clean_board, clean_score)


func top(board: Variant, n: Variant = 5) -> Array:
	_ensure_loaded()
	var count := 5
	var parsed: Variant = _clean_score(n)
	if parsed != null:
		count = clampi(int(parsed), -1000, 1000)
	return _entries(_clean_text(board)).slice(
		0, clampi(count, 0, KEEP))


func best(board: Variant) -> int:
	_ensure_loaded()
	var entries := _entries(_clean_text(board))
	return int(entries[0]["score"]) if not entries.is_empty() else 0


func _entries(board: Variant) -> Array:
	var raw: Variant = []
	if _boards is Dictionary:
		if _boards.has(board):
			raw = _boards[board]
		elif _clean_text(board) != "":
			for k in _boards:
				if _clean_text(k) == _clean_text(board):
					raw = _boards[k]
					break
	var out: Array = []
	for entry in _rows_list(raw):
		var row: Variant = entry
		if row is Dictionary \
				and not _has_key(row, "score") \
				and not _has_key(row, "name"):
			row = _unwrap(row, ["entry", "row"])
		if entry is Array and entry.size() >= 1:
			row = {"score": entry[0],
				"name": entry[1] if entry.size() > 1 else "You"}
		if not (row is Dictionary):
			continue
		var score: Variant = _clean_score(
			_lookup_key(row, "score"))
		if score == null:
			continue
		var entry_name := _clean_text(
			_lookup_key(row, "name", "You"))
		out.append({"score": score,
			"name": entry_name if entry_name != "" else "You"})
	out.sort_custom(func(a, b): return a["score"] > b["score"])
	return out.slice(0, KEEP)


func _ensure_loaded() -> void:
	if not _loaded:
		_load()

func _load() -> void:
	_loaded = true
	if not FileAccess.file_exists(PATH):
		return
	var data := AtomicJson.read(PATH)
	var boards: Variant = _lookup_key(data, "boards", {})
	if boards is Dictionary:
		boards = _unwrap(boards, ["boards"])
	_boards = {}
	if boards is Dictionary:
		for board in boards:
			var clean := _clean_text(board)
			if clean == "":
				continue
			var rows: Variant = boards[board]
			if _boards.has(clean):
				_boards[clean] = _rows_list(_boards[clean]) \
					+ _rows_list(rows)
			else:
				_boards[clean] = rows
	for board in _boards.keys():
		_boards[board] = _entries(board)


func _save() -> void:
	var clean_boards := {}
	if _boards is Dictionary:
		for board in _boards:
			var clean := _clean_text(board)
			if clean != "":
				clean_boards[clean] = _entries(clean) \
					if clean == board else _entries(board)
	AtomicJson.write(PATH, {"boards": clean_boards})


func _ready() -> void:
	_load()

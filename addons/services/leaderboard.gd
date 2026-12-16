extends Node
## A local leaderboard, with a backend seam. submit() keeps the top
## 10 scores per board (top() returns 5 by default) and persists to
## user://leaderboard.json. The file loads in _ready(), so a submit
## before that overwrites the persisted boards. Set `backend` to a
## Play Games plugin later and submits forward to it too. The
## backend only needs submit_score(board, score).

const AtomicJson := preload("res://addons/save/atomic_json.gd")
const PATH := "user://leaderboard.json"
const KEEP := 10

var backend: Object = null
var _boards := {}  # board -> Array of {"score": int, "name": String}

func submit(board: String, score: int, player_name := "You") -> void:
	var entries: Array = _boards.get(board, [])
	entries.append({"score": score, "name": player_name})
	entries.sort_custom(func(a, b): return a["score"] > b["score"])
	_boards[board] = entries.slice(0, KEEP)
	_save()
	if backend != null and backend.has_method("submit_score"):
		backend.submit_score(board, score)

func top(board: String, n := 5) -> Array:
	return _boards.get(board, []).slice(0, n)

func best(board: String) -> int:
	var entries: Array = _boards.get(board, [])
	return int(entries[0]["score"]) if not entries.is_empty() else 0

func _load() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var data := AtomicJson.read(PATH)
	_boards = data.get("boards", {}) if data.get("boards", {}) is Dictionary else {}

func _save() -> void:
	AtomicJson.write(PATH, {"boards": _boards})

func _ready() -> void:
	_load()

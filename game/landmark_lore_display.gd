extends RefCounted
## Landmark lore display state, pure: given player position and
## landmark rows, decide what lore line shows, when it clears.
## Caller renders; this owns show/hide/once-per-act logic.
##
## Wire packet (main.gd, read-only verified 2026-12-16):
## _show_toast at line 591, _toast_left tick line 1605,
## _process line 1548, _build_structures call line 838,
## terrain.build line 824. In build_act after structures:
##   _landmarks = WorldLandmarks.landmarks(run_seed, act)
##   _lore_display = LandmarkLoreDisplay.new()
##   _lore_display.reset(_landmarks)
## In _process near toast tick:
##   var ev = _lore_display.update(player_xz)
##   if ev.action == "show": _show_toast(ev.text)
##   elif ev.action == "hide": _toast_left = 0.0

const LandmarkLore := preload("res://game/landmark_lore.gd")

const SHOW_RANGE := 6.0
const HIDE_RANGE := 9.0 ## hysteresis, no flicker at edge

var _rows: Array = []
var _shown_key := ""
var _seen: Dictionary = {}

func reset(rows: Array) -> void:
	_rows = rows
	_shown_key = ""
	_seen = {}

## Returns {action: show|hide|none, text, lore_key}.
func update(player_xz: Vector2) -> Dictionary:
	var nearest: Dictionary = {}
	var nearest_d := INF
	for row in _rows:
		var d := player_xz.distance_to(row["position"])
		if d < nearest_d:
			nearest_d = d
			nearest = row
	if _shown_key != "":
		var shown_d := INF
		for row in _rows:
			if row["lore_key"] == _shown_key:
				shown_d = player_xz.distance_to(row["position"])
		if shown_d > HIDE_RANGE:
			var key := _shown_key
			_shown_key = ""
			return {"action": "hide", "text": "", "lore_key": key}
		return {"action": "none", "text": "", "lore_key": _shown_key}
	if not nearest.is_empty() and nearest_d <= SHOW_RANGE \
			and not _seen.has(nearest["lore_key"]):
		_shown_key = nearest["lore_key"]
		_seen[_shown_key] = true
		return {"action": "show",
			"text": LandmarkLore.line(_shown_key),
			"lore_key": _shown_key}
	return {"action": "none", "text": "", "lore_key": ""}

func is_showing() -> bool:
	return _shown_key != ""

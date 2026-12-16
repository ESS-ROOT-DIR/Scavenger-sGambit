extends Node
## Death/victory summary reveal timeline, as data.
## Scene wiring in main.gd _end_run:
##   var timeline := SummaryTimeline.new(); add_child(timeline)
##   timeline.step_revealed.connect(func(id): rows[id].visible = true)
##   timeline.start(victory)
##   # per frame: for id in rows: rows[id].modulate.a = timeline.alpha(id)
##   # tap anywhere: timeline.skip()
## Buttons reveal last and stay disabled until then, so a stray tap
## cannot restart before the player sees what they earned.

signal step_revealed(id: String)
signal finished

## id -> [delay_seconds, duration_seconds]
const STEPS := {
	"title": [0.0, 0.35],
	"acts": [0.35, 0.3],
	"kills": [0.55, 0.3],
	"crafted": [0.75, 0.3],
	"farmed": [0.95, 0.3],
	"shards": [1.2, 0.6],
	"brought_home": [1.7, 0.35],
	"time_seed": [1.95, 0.3],
	"buttons": [2.3, 0.3],
}
const ORDER := ["title", "acts", "kills", "crafted", "farmed",
	"shards", "brought_home", "time_seed", "buttons"]

var reduced_motion := false
var victory := false
var _elapsed := -1.0
var _revealed := {}
var _stats := {"starts": 0, "skips": 0, "finishes": 0, "reveals": 0}

func stats() -> Dictionary:
	var out := _stats.duplicate()
	out["elapsed"] = _elapsed
	out["revealed"] = _revealed.size()
	out["done"] = done()
	return out

static func total_duration() -> float:
	var total := 0.0
	for id in ORDER:
		var entry: Array = STEPS[id]
		total = maxf(total, float(entry[0]) + float(entry[1]))
	return total

func start(is_victory: bool) -> void:
	victory = is_victory
	_elapsed = 0.0
	_revealed.clear()
	_stats["starts"] += 1
	if reduced_motion:
		skip()
	else:
		tick(0.0)

func running() -> bool:
	return _elapsed >= 0.0 and not done()

func done() -> bool:
	return _elapsed >= total_duration()

func skip() -> void:
	if _elapsed < 0.0 or done():
		return
	_stats["skips"] += 1
	_elapsed = total_duration()
	_reveal_due()
	_finish()

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	if _elapsed < 0.0 or done():
		return
	_elapsed = minf(_elapsed + delta, total_duration())
	_reveal_due()
	if done():
		_finish()

func _reveal_due() -> void:
	for id in ORDER:
		if not _revealed.has(id) and _elapsed >= float(STEPS[id][0]):
			_revealed[id] = true
			_stats["reveals"] += 1
			step_revealed.emit(id)

func _finish() -> void:
	_stats["finishes"] += 1
	finished.emit()

func is_revealed(id: String) -> bool:
	return _revealed.has(id)

## 0..1 fade/slide progress for one step.
func alpha(id: String) -> float:
	if _elapsed < 0.0 or not STEPS.has(id):
		return 0.0
	var entry: Array = STEPS[id]
	var t := clampf((_elapsed - float(entry[0])) / float(entry[1]), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

## Count-up value for numeric rows, eased with the step.
func count_up(id: String, target: int) -> int:
	return int(round(float(target) * alpha(id)))

## Buttons only accept input once revealed.
func buttons_ready() -> bool:
	return is_revealed("buttons")

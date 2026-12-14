extends RefCounted
## "Why did it do that?" for one Brain: a bounded list of decision
## lines. The Brain calls note() on state changes and discrete
## events, not every frame, e.g.
##   trace.note("flee", "HP low, no heal", {"hp": 0.22, "ammo": 0})
## Same goal and reason in a row collapses into one line with a
## count, which matters for direct callers that note repeatedly.
## Feed `clock` from the Brain's own delta (sim time, not wall
## time) so it stays correct under pause and replays. Nothing
## outside the Brain currently reads this buffer back.

## Line cap. Enforced by dropping one oldest line per append, so
## shrinking it below the current size does not trim at once.
var capacity := 64
## When false, note() records nothing.
var enabled := true
## Sim clock the caller feeds; stamps new and repeated lines.
var clock := 0.0

var _lines: Array = []

func note(goal: String, reason: String, facts := {}) -> void:
	if not enabled:
		return
	if not _lines.is_empty():
		var last: Dictionary = _lines[-1]
		if last["goal"] == goal and last["reason"] == reason:
			last["repeat"] = int(last["repeat"]) + 1
			last["until"] = clock
			last["facts"] = facts
			return
	_lines.append({"t": clock, "until": clock, "goal": goal, "reason": reason, "facts": facts, "repeat": 1})
	if _lines.size() > capacity:
		_lines.pop_front()

func size() -> int:
	return _lines.size()

## A deep copy of the lines. Plain data only when the facts the
## caller passed are plain; node references in facts would ride
## along as-is.
func to_array() -> Array:
	return _lines.duplicate(true)

func last_goal() -> String:
	return "" if _lines.is_empty() else str(_lines[-1]["goal"])

## The newest n lines, oldest first, fact keys sorted:
## "[12.4s] flee: HP low, no heal (ammo=0, hp=0.22) x3 until 13.1s"
func text(n := 8) -> String:
	var out := PackedStringArray()
	for line in _lines.slice(maxi(_lines.size() - n, 0)):
		var bits := PackedStringArray()
		var keys: Array = line["facts"].keys()
		keys.sort()
		for k in keys:
			var v = line["facts"][k]
			bits.append("%s=%s" % [k, snappedf(v, 0.01) if v is float else str(v)])
		var s := "[%.1fs] %s: %s" % [line["t"], line["goal"], line["reason"]]
		if not bits.is_empty():
			s += " (%s)" % ", ".join(bits)
		if int(line["repeat"]) > 1:
			s += " x%d until %.1fs" % [line["repeat"], line["until"]]
		out.append(s)
	return "\n".join(out)

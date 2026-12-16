extends RefCounted
## Modal menu stack, pure: no rendering, no nodes. Panels are
## data, the scene paints the top one and applies visibility().
##
## The modal rule already in the game, as data: while any panel
## is open the world pauses, touch buttons stay visible, and only
## the hotbar hides. The same button that opened a panel toggles
## it closed. Back pops one panel; close_all empties the stack.
## Opening a panel already in the stack pops back to it instead
## of duplicating it. Locked panels (class select, summary)
## cannot be backed out of or toggled over; the scene closes
## them explicitly when the flow moves on.
##
## Focus lives per stack entry, so backing out of Bag returns
## Pause focus where it was. Keys reuse backpack_grid's ESDF
## mapping so the two never diverge.

const BackpackGrid := preload("res://game/backpack_grid.gd")

const PANELS := {
	"pause": {"title": "Paused", "toggle_button": "pause"},
	"bag": {"title": "Bag", "toggle_button": "bag"},
	"craft": {"title": "Craft", "toggle_button": "craft"},
	"skills": {"title": "Skills", "toggle_button": "skills"},
	"shards": {"title": "Store - Soul Shards", "toggle_button": "shards"},
	"shrine": {"title": "Shrine draft", "toggle_button": "shards"},
	"class": {"title": "Classes", "toggle_button": "", "locked": true},
	"summary": {"title": "Summary", "toggle_button": "", "locked": true},
}
## Every panel follows the modal rule unless its spec overrides.
const DEFAULT_SPEC := {"hides_hotbar": true, "keeps_buttons": true,
	"pauses": true, "locked": false}

var _stack: Array = []  # entries: {id, item_count, focus}
var _custom := {}  # registered panel specs beyond PANELS

static func spec(panel_id: String) -> Dictionary:
	var out := DEFAULT_SPEC.duplicate()
	out.merge(PANELS.get(panel_id, {}), true)
	return out

func register_panel(panel_id: String, panel_spec: Dictionary) -> void:
	_custom[panel_id] = panel_spec

func _spec(panel_id: String) -> Dictionary:
	var out := spec(panel_id)
	out.merge(_custom.get(panel_id, {}), true)
	return out

func is_known(panel_id: String) -> bool:
	return PANELS.has(panel_id) or _custom.has(panel_id)

func depth() -> int:
	return _stack.size()

func top_id() -> String:
	return str(_stack[-1]["id"]) if not _stack.is_empty() else ""

func is_open(panel_id: String) -> bool:
	for entry in _stack:
		if entry["id"] == panel_id:
			return true
	return false

func stack_ids() -> Array:
	var out: Array = []
	for entry in _stack:
		out.append(entry["id"])
	return out

## What the scene applies after every operation: hotbar hides
## while a hiding panel is anywhere in the stack, buttons stay,
## world pauses while a pausing panel is open.
func visibility() -> Dictionary:
	var hotbar_visible := true
	var buttons_visible := true
	var paused := false
	for entry in _stack:
		var panel_spec := _spec(str(entry["id"]))
		if bool(panel_spec["hides_hotbar"]):
			hotbar_visible = false
		if not bool(panel_spec["keeps_buttons"]):
			buttons_visible = false
		if bool(panel_spec["pauses"]):
			paused = true
	return {"hotbar_visible": hotbar_visible,
		"buttons_visible": buttons_visible, "paused": paused,
		"modal": not _stack.is_empty(), "top": top_id(),
		"depth": depth()}

func _outcome(ok: bool, action: String, panel_id: String,
		reason: String = "", feedback: String = "") -> Dictionary:
	return {"ok": ok, "action": action, "panel": panel_id,
		"reason": reason, "feedback": feedback,
		"stack": stack_ids(), "visibility": visibility()}

func _index_of(panel_id: String) -> int:
	for i in _stack.size():
		if _stack[i]["id"] == panel_id:
			return i
	return -1

## Open a panel on top. Already in the stack: pop back to it,
## never duplicate. A locked top refuses new panels over it.
func open(panel_id: String, item_count: int = 0) -> Dictionary:
	if not is_known(panel_id):
		return _outcome(false, "", panel_id, "unknown_panel",
			"Unknown panel: %s" % panel_id)
	var at := _index_of(panel_id)
	if at >= 0:
		var popped := _stack.size() - 1 - at
		_stack.resize(at + 1)
		if item_count > 0:
			_stack[at]["item_count"] = item_count
			_stack[at]["focus"] = clampi(int(_stack[at]["focus"]),
				0, maxi(0, item_count - 1))
		return _outcome(true, "popped_to" if popped > 0 else "already_open",
			panel_id)
	if not _stack.is_empty() and bool(_spec(top_id())["locked"]):
		return _outcome(false, "", panel_id, "locked_top",
			"%s must finish first." % _spec(top_id()).get("title", top_id()))
	_stack.append({"id": panel_id, "item_count": maxi(0, item_count),
		"focus": 0})
	return _outcome(true, "opened", panel_id)

## The modal toggle rule: same button opens, same button closes.
## Toggling a panel buried in the stack pops back to it.
func toggle(panel_id: String, item_count: int = 0) -> Dictionary:
	if top_id() == panel_id:
		return back()
	return open(panel_id, item_count)

## Back pops exactly one panel. Locked top refuses; empty stack
## is a clean no-op the scene can ignore (or quit on).
func back() -> Dictionary:
	if _stack.is_empty():
		return _outcome(false, "", "", "empty_stack", "No menu open.")
	if bool(_spec(top_id())["locked"]):
		return _outcome(false, "", top_id(), "locked_top",
			"%s must finish first." % _spec(top_id()).get("title", top_id()))
	var closed := top_id()
	_stack.pop_back()
	return _outcome(true, "closed", closed)

## Close a named panel and everything above it.
func close(panel_id: String) -> Dictionary:
	var at := _index_of(panel_id)
	if at < 0:
		return _outcome(false, "", panel_id, "not_open",
			"%s is not open." % panel_id)
	_stack.resize(at)
	return _outcome(true, "closed", panel_id)

func close_all() -> Dictionary:
	var was := depth()
	_stack.clear()
	return _outcome(true, "closed_all", "", "",
		"Closed %d panels." % was)

## Scene tells the stack how many focusable rows the top panel
## (or a named open panel) currently has.
func set_item_count(panel_id: String, item_count: int) -> bool:
	var at := _index_of(panel_id)
	if at < 0:
		return false
	_stack[at]["item_count"] = maxi(0, item_count)
	_stack[at]["focus"] = clampi(int(_stack[at]["focus"]),
		0, maxi(0, item_count - 1))
	return true

func focus() -> int:
	return int(_stack[-1]["focus"]) if not _stack.is_empty() else -1

func set_focus(index: int) -> int:
	if _stack.is_empty():
		return -1
	var n := int(_stack[-1]["item_count"])
	_stack[-1]["focus"] = clampi(index, 0, maxi(0, n - 1)) if n > 0 else 0
	return focus()

## Focus movement within the top panel's item count. Panels are
## lists: up/down step one row, left/right step one row too
## (single column), everything wraps.
func move(dir: Vector2i) -> int:
	if _stack.is_empty():
		return -1
	var n := int(_stack[-1]["item_count"])
	if n <= 0:
		return focus()
	var step := dir.y + dir.x
	if step != 0:
		_stack[-1]["focus"] = (focus() + step + n) % n
	return focus()

func move_key(key: String) -> bool:
	var dir := BackpackGrid.key_direction(key)
	if dir == Vector2i.ZERO:
		return false
	move(dir)
	return true

func to_dict() -> Dictionary:
	var entries: Array = []
	for entry in _stack:
		entries.append(entry.duplicate())
	return {"stack": entries}

## Load a saved stack, sanitizing: unknown panels drop,
## duplicates keep the first, focus clamps to item count.
func from_dict(data: Variant) -> void:
	_stack.clear()
	if not (data is Dictionary):
		return
	var raw: Variant = data.get("stack", [])
	if not (raw is Array):
		return
	for entry in raw:
		if not (entry is Dictionary):
			continue
		var panel_id := str(entry.get("id", ""))
		if not is_known(panel_id) or is_open(panel_id):
			continue
		var item_count := maxi(0, int(entry.get("item_count", 0)))
		_stack.append({"id": panel_id, "item_count": item_count,
			"focus": clampi(int(entry.get("focus", 0)),
				0, maxi(0, item_count - 1))})

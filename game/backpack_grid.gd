extends RefCounted
## Backpack grid UI state, pure: no rendering, no nodes. Sits over
## bag_state entries and owns what the panel needs before paint:
## layout math for a viewport, focus movement (touch + ESDF/WASD),
## sort/filter/search state feeding bag.entries, and assign mode
## that ends in a bag.assign_to_hotbar outcome the scene applies
## to farm_hotbar_state.
##
## Keys: ESDF is primary (E up, S left, D down, F right, Micheal's
## layout), WASD is fallback only where it does not collide (W up,
## A left; S and D already mean left/down in ESDF), arrows always
## work. Focus wraps: left/right across the whole grid, up/down
## within the column, partial last rows clamp to the last cell.

const SORTS := ["catalog", "name", "count_desc", "count_asc"]
const CATEGORIES := ["", "seed", "tool", "food", "potion", "material", "bait", "fish"]
const GAP := 10.0
const HEADER_H := 64.0
const MIN_CELL := 56.0
const MAX_CELL := 112.0

var bag: RefCounted  # bag_state instance, set via set_bag
var sort := "catalog"
var category := ""
var include_empty := false
var query := ""
var focus_index := 0
var viewport_size := Vector2(1280, 720)
var scroll_row := 0
var assign_active := false
var assign_item := ""
var assign_slot := 0

func set_bag(new_bag: RefCounted) -> void:
	bag = new_bag
	_clamp_focus()

func set_viewport(size: Vector2) -> void:
	viewport_size = size
	_ensure_visible()

## Current grid entries from the bag under sort/filter/search.
func entries() -> Array:
	if bag == null:
		return []
	return bag.entries(sort, category, include_empty, query)

func focused_entry() -> Dictionary:
	var list := entries()
	if list.is_empty():
		return {}
	return list[clampi(focus_index, 0, list.size() - 1)]

func focused_id() -> String:
	return str(focused_entry().get("id", ""))

## Layout math for a viewport and entry count. Portrait gets 4
## columns, landscape 6 (the bag grid rule); cells shrink to fit
## the panel, rows beyond the panel height scroll.
static func layout_for(viewport: Vector2, entry_count: int) -> Dictionary:
	var columns := 6 if viewport.x >= viewport.y else 4
	var panel_w := minf(viewport.x * 0.92, columns * MAX_CELL + (columns + 1) * GAP)
	var cell := floorf((panel_w - (columns + 1) * GAP) / columns)
	cell = clampf(cell, MIN_CELL, MAX_CELL)
	panel_w = columns * cell + (columns + 1) * GAP
	var rows := ceili(float(maxi(entry_count, 1)) / columns)
	var max_panel_h := viewport.y * 0.92
	var visible_rows := maxi(1, int((max_panel_h - HEADER_H - GAP) / (cell + GAP)))
	visible_rows = mini(visible_rows, rows)
	var panel_h := HEADER_H + visible_rows * cell + (visible_rows + 1) * GAP
	var origin := (viewport - Vector2(panel_w, panel_h)) * 0.5
	return {"columns": columns, "rows": rows, "visible_rows": visible_rows,
		"cell_size": cell, "gap": GAP, "header_h": HEADER_H,
		"panel_rect": Rect2(origin, Vector2(panel_w, panel_h)),
		"origin": origin}

func layout() -> Dictionary:
	return layout_for(viewport_size, entries().size())

## Rect of one cell in viewport coordinates, honoring scroll.
func cell_rect(index: int) -> Rect2:
	var lay := layout()
	var columns := int(lay["columns"])
	var cell := float(lay["cell_size"])
	var col := index % columns
	var row := index / columns - scroll_row
	var origin: Vector2 = lay["origin"]
	var pos := origin + Vector2(GAP + col * (cell + GAP),
		HEADER_H + GAP + row * (cell + GAP))
	return Rect2(pos, Vector2(cell, cell))

func _clamp_focus() -> void:
	var n := entries().size()
	focus_index = clampi(focus_index, 0, maxi(0, n - 1))
	_ensure_visible()

func _ensure_visible() -> void:
	var lay := layout()
	var columns := int(lay["columns"])
	var visible := int(lay["visible_rows"])
	var focus_row := focus_index / columns
	if focus_row < scroll_row:
		scroll_row = focus_row
	elif focus_row >= scroll_row + visible:
		scroll_row = focus_row - visible + 1
	scroll_row = clampi(scroll_row, 0, maxi(0, int(lay["rows"]) - visible))

## Keep focus on the same item across a view change when it is
## still visible; otherwise clamp into range.
func _refocus(keep_id: String) -> void:
	var list := entries()
	for i in list.size():
		if str(list[i]["id"]) == keep_id:
			focus_index = i
			_ensure_visible()
			return
	_clamp_focus()

func set_sort(new_sort: String) -> bool:
	if new_sort not in SORTS:
		return false
	var keep := focused_id()
	sort = new_sort
	_refocus(keep)
	return true

func cycle_sort() -> String:
	set_sort(SORTS[(SORTS.find(sort) + 1) % SORTS.size()])
	return sort

func set_category(new_category: String) -> bool:
	if new_category not in CATEGORIES:
		return false
	var keep := focused_id()
	category = new_category
	_refocus(keep)
	return true

func cycle_category() -> String:
	set_category(CATEGORIES[(CATEGORIES.find(category) + 1) % CATEGORIES.size()])
	return category

func set_query(new_query: String) -> void:
	var keep := focused_id()
	query = new_query
	_refocus(keep)

func set_include_empty(on: bool) -> void:
	var keep := focused_id()
	include_empty = on
	_refocus(keep)

## Direction for a key name, ESDF primary. "" means not a move key.
static func key_direction(key: String) -> Vector2i:
	match key.to_lower():
		"e", "w", "up":
			return Vector2i(0, -1)
		"s", "a", "left":
			return Vector2i(-1, 0)
		"d", "down":
			return Vector2i(0, 1)
		"f", "right":
			return Vector2i(1, 0)
	return Vector2i.ZERO

## Move focus by a grid direction, wrapping. In assign mode,
## left/right move the hotbar slot choice instead.
func move(dir: Vector2i) -> int:
	if assign_active:
		if dir.x != 0:
			assign_slot = (assign_slot + dir.x + 3) % 3
		return assign_slot
	var n := entries().size()
	if n == 0:
		return focus_index
	var columns := int(layout()["columns"])
	if dir.x != 0:
		focus_index = (focus_index + dir.x + n) % n
	elif dir.y != 0:
		var col := focus_index % columns
		var row := focus_index / columns
		var rows := ceili(float(n) / columns)
		row = (row + dir.y + rows) % rows
		focus_index = mini(row * columns + col, n - 1)
	_ensure_visible()
	return focus_index

func move_key(key: String) -> bool:
	var dir := key_direction(key)
	if dir == Vector2i.ZERO:
		return false
	move(dir)
	return true

## Touch: tap a cell index, or a viewport point hit-tested
## against cell rects. Returns the focused index, -1 on a miss.
func tap_cell(index: int) -> int:
	if index < 0 or index >= entries().size():
		return -1
	focus_index = index
	_ensure_visible()
	return focus_index

func tap_at(point: Vector2) -> int:
	for i in entries().size():
		if cell_rect(i).has_point(point):
			return tap_cell(i)
	return -1

## Confirm on the focused cell: enter assign mode when the item
## can go on the hotbar, explain when it cannot.
func press_focused() -> Dictionary:
	var entry := focused_entry()
	if entry.is_empty():
		return {"ok": false, "reason": "empty_grid",
			"feedback": "Nothing in the bag matches."}
	if not bool(entry["assignable"]):
		return {"ok": false, "reason": "not_assignable",
			"feedback": "%s stays in the bag. Seed, water, meal, and potion go on the bar." % entry["label"]}
	assign_active = true
	assign_item = str(entry["id"])
	assign_slot = 0
	return {"ok": true, "reason": "", "item": assign_item,
		"feedback": "Pick a hotbar slot for %s." % entry["label"]}

## Finish assign mode: the bag's assign_to_hotbar outcome, ready
## for farm_hotbar_state.assign(outcome.slot, outcome.item).
## Success exits assign mode; failure stays in it.
func confirm_assign() -> Dictionary:
	if not assign_active or bag == null:
		return {"ok": false, "action": "", "reason": "not_assigning",
			"feedback": "Tap a bag item first."}
	var outcome: Dictionary = bag.assign_to_hotbar(assign_item, assign_slot)
	if outcome.ok:
		assign_active = false
		assign_item = ""
	return outcome

func cancel_assign() -> void:
	assign_active = false
	assign_item = ""

## One-tap assign of the focused item to a slot, no mode.
func quick_assign(slot: int) -> Dictionary:
	var entry := focused_entry()
	if entry.is_empty() or bag == null:
		return {"ok": false, "action": "", "reason": "empty_grid",
			"feedback": "Nothing in the bag matches."}
	return bag.assign_to_hotbar(str(entry["id"]), slot)

func to_dict() -> Dictionary:
	return {"sort": sort, "category": category, "query": query,
		"include_empty": include_empty, "focus_id": focused_id()}

func from_dict(data: Variant) -> void:
	if not (data is Dictionary):
		return
	sort = str(data.get("sort", "catalog")) if str(data.get("sort", "")) in SORTS else "catalog"
	category = str(data.get("category", "")) if str(data.get("category", "")) in CATEGORIES else ""
	query = str(data.get("query", ""))
	include_empty = bool(data.get("include_empty", false))
	_refocus(str(data.get("focus_id", "")))

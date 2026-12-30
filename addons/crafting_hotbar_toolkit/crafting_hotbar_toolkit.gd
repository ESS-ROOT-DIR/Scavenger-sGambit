class_name CraftingHotbarToolkit
extends RefCounted
## Crafting/hotbar panels toolkit: caller-applies.
## Data in, render out. This owns the bag display
## lines and the craft (backpack) and bag panel
## bodies that feed hotbar consumable slots. The
## caller owns panel open/close state, inventory
## mutation, collection ownership, and healing;
## hotbar construction itself is the caller's HUD.
##
## The item table, empty text, collection label,
## and font size are caller vars with shipped
## defaults. Junk rows and junk titles clean to
## safe values instead of crashing.
## Junk is inert, never a dump: junk bag counts
## (dict/NAN/string) list nothing, huge counts cap,
## junk table ids/names and junk lines/titles are
## skipped (numbers still stringify), blank empty
## text reads shipped, blank collection label adds
## no prefix, font size clamps, and wrong-arity
## bag/factory seams are inert.
## Round 146: entry points and caller vars take
## Variant (typed args script-errored on junk and
## aborted the caller, bool font read 1), padded/
## StringName row ids, names, lines and titles
## land, junk table/texts/font read shipped or
## inert, wrong-arity bag count seam inert.
## Round 185: string/container bag counts and font
## land; wrapped/dict/comma rows, wrapped/keyed
## table, bag, box, factory, texts, and line
## entries land; bool is not a number, lone string
## lines/titles/table stay junk, junk still shipped.
## Install: one preload line; delete to uninstall.

## Bag display names: raw materials found this run only
## never recipes). Crafted recipe outputs, bandage/cooked
## meat, seeds, bait, and fertilizer never list here:
## consumables live on the hotbar, recipes in Backpack,
## farm stock on the farm. Proper names, collected only;
## empty and zero entries never list.
var bag_item_names: Variant = [["wood", "Pine Wood"],
	["ironwood", "Ironwood"], ["heartwood", "Heartwood"],
	["stone", "Stone"], ["iron_ore", "Iron Ore"],
	["mithril", "Mithril"], ["gold_ore", "Gold Ore"],
	["herb", "Herbs"], ["rope", "Rope"], ["hide", "Hide"],
	["cloth", "Cloth"], ["meat", "Raw Meat"],
	["rabbit_foot", "Rabbit Foot"], ["sinew", "Sinew"],
	["bat_wing", "Bat Wing"], ["guano", "Guano"],
	["tallow", "Tallow"], ["venison", "Venison"],
	["boar_meat", "Boar Meat"], ["tusk", "Tusk"],
	["antler", "Antler"], ["wolf_pelt", "Wolf Pelt"],
	["fang", "Fang"]]
var empty_text: Variant = "Empty"
var collection_label: Variant = "Relics"
var font_size: Variant = 20

static func _key_name(k: Variant) -> String:
	if typeof(k) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(k).strip_edges().to_lower()
	return ""


static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == key:
			return true
	return false


## Exact key first, then padded/cased twins: an exact
## key never loses to its padded twin.
static func _fetch(d: Dictionary, key: String,
		fallback: Variant = null) -> Variant:
	if d.has(key):
		return d[key]
	for k in d:
		if _key_name(k) == key:
			return d[k]
	return fallback


## String/container numerics land; bool is not a
## number, junk reads NAN.
static func _numv(v: Variant) -> float:
	if typeof(v) == TYPE_BOOL:
		return NAN
	if typeof(v) == TYPE_INT:
		return float(v)
	if typeof(v) == TYPE_FLOAT:
		return v
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			return s.to_float()
		return NAN
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _numv(Array(v))
	if v is Array and v.size() == 1:
		return _numv(v[0])
	if v is Dictionary:
		for key in ["value", "count", "n", "amount"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN


## Text lands bare, single-wrapped, or keyed; junk
## and numbers read empty.
static func _textv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v).strip_edges()
	if v is PackedStringArray and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Array and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Dictionary:
		for key in ["value", "name", "id", "title",
				"text", "label"]:
			if _has_key(v, key):
				return _textv(_fetch(v, key),
					depth + 1)
	return ""


## Text or null: blank text is still text, junk is
## not, so shipped defaults stay distinguishable.
static func _text_or_null(v: Variant,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v).strip_edges()
	if v is Array and v.size() == 1:
		return _text_or_null(v[0], depth + 1)
	if v is Dictionary:
		for key in ["value", "name", "id", "title",
				"text", "label"]:
			if _has_key(v, key):
				return _text_or_null(_fetch(v, key),
					depth + 1)
	return null


## A value lands bare, single-wrapped, or keyed.
static func _unwrap(v: Variant, keys: Array,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	if v is Array and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if v is Dictionary:
		for key in keys:
			if _has_key(v, key):
				return _unwrap(_fetch(v, key),
					keys, depth + 1)
	return v


## A list lands bare, wrapped, or keyed. A lone
## string is junk and reads empty.
static func _listv(v: Variant, depth: int = 0) -> Array:
	if depth > 4:
		return []
	if v is PackedStringArray:
		return Array(v)
	if v is Array:
		if v.size() == 1 and v[0] is Array:
			return _listv(v[0], depth + 1)
		return v
	if v is Dictionary:
		for key in ["lines", "titles", "items",
				"rows", "value"]:
			if _has_key(v, key):
				return _listv(_fetch(v, key),
					depth + 1)
	return []
static func _clean_count(v: Variant) -> int:
	var value := _numv(v)
	if is_finite(value):
		return clampi(int(clampf(value, 0.0,
			1000000000.0)), 0, 1000000000)
	return 0


## Display text for one caller value: strings as-is
## (blank reads empty), finite numbers stringified,
## wrapped/keyed entries land, junk never dumps.
static func _text(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if v is String or v is StringName:
		var s := String(v)
		return s if s.strip_edges() != "" else ""
	if (v is int or v is float) and not (v is bool) \
			and is_finite(float(v)):
		return str(v)
	if v is PackedStringArray and v.size() == 1:
		return _text(v[0], depth + 1)
	if v is Array and v.size() == 1:
		return _text(v[0], depth + 1)
	if v is Dictionary:
		for key in ["value", "text", "title", "name",
				"label", "line"]:
			if _has_key(v, key):
				return _text(_fetch(v, key), depth + 1)
	return ""


## A name is text only: numbers never name a row.
static func _name(v: Variant) -> String:
	return _textv(v)


func _empty() -> String:
	var word := _name(empty_text)
	return word if word != "" else "Empty"


## Blank label adds no prefix; junk reads shipped.
func _collection() -> String:
	var word: Variant = _text_or_null(collection_label)
	return word if word != null else "Relics"


func _font() -> int:
	var value := _numv(font_size)
	if is_finite(value):
		return clampi(int(clampf(value, 1.0, 256.0)),
			1, 256)
	return 20


## One table row as [id, label]: an [id, label] pair,
## a wrapped pair, an id/name dict, a lone id->label
## pair dict, or comma text. Junk reads empty pair.
static func _row(row: Variant, depth: int = 0) -> Array:
	if depth > 4:
		return []
	row = _unwrap(row, ["row", "value"])
	if row is Dictionary:
		if _has_key(row, "id") or _has_key(row, "item") \
				or _has_key(row, "key"):
			var id := _name(_fetch(row, "id",
				_fetch(row, "item", _fetch(row, "key"))))
			var label := _name(_fetch(row, "name",
				_fetch(row, "label",
					_fetch(row, "title"))))
			return [id, label] if id != "" \
				and label != "" else []
		if row.size() == 1:
			var k: Variant = row.keys()[0]
			var id2 := _name(k)
			var label2 := _name(row[k])
			return [id2, label2] if id2 != "" \
				and label2 != "" else []
		return []
	if row is PackedStringArray:
		row = Array(row)
	if row is Array:
		if row.size() == 1 and (row[0] is Array
				or row[0] is Dictionary):
			return _row(row[0], depth + 1)
		if row.size() >= 2:
			var id3 := _name(row[0])
			var label3 := _name(row[1])
			return [id3, label3] if id3 != "" \
				and label3 != "" else []
		return []
	if typeof(row) in [TYPE_STRING, TYPE_STRING_NAME]:
		var parts := String(row).split(",", false, 1)
		if parts.size() == 2:
			var id4 := _name(parts[0])
			var label4 := _name(parts[1])
			return [id4, label4] if id4 != "" \
				and label4 != "" else []
	return []


## The item table lands bare, wrapped, keyed, or as
## an id->label map. A lone string stays junk-empty;
## a single [id, label] row is a one-row table, not
## a wrapped table.
static func _rows(v: Variant, depth: int = 0) -> Array:
	if depth > 4:
		return []
	if v is Dictionary:
		for key in ["items", "rows", "table", "value"]:
			if _has_key(v, key) and (_fetch(v, key)
					is Array or _fetch(v, key)
					is Dictionary):
				return _rows(_fetch(v, key), depth + 1)
		var mapped: Array = []
		for k in v:
			mapped.append([k, v[k]])
		return mapped
	if v is Array:
		if v.size() == 1 and v[0] is Array \
				and not v[0].is_empty() \
				and ((v[0][0] is Array
						and v[0][0].size() >= 2)
					or v[0][0] is Dictionary):
			return _rows(v[0], depth + 1)
		if v.size() == 1 and v[0] is Dictionary \
				and not _has_key(v[0], "id") \
				and v[0].size() > 1:
			return _rows(v[0], depth + 1)
		return v
	return []


## Panel lines land as a list, wrapped, or keyed;
## a lone string stays junk-empty.
static func _lines(v: Variant) -> Array:
	var out: Array = []
	for line in _listv(v):
		var text := _text(line)
		if text != "":
			out.append(text)
	return out
## Bag display lines in display order: this run's raw
## materials only. Zero counts never list. A null bag
## reads as empty.
func bag_lines(bag: Variant) -> Array[String]:
	var lines: Array[String] = []
	bag = _unwrap(bag, ["bag", "value"])
	var usable := false
	if bag is Object and is_instance_valid(bag) \
			and bag.has_method("count"):
		for method in bag.get_method_list():
			if method.get("name") == "count":
				var args: Array = method.get("args", [])
				var defaults: Array = \
					method.get("default_args", [])
				usable = args.size() - defaults.size() <= 1 \
					and args.size() >= 1
	for row in _rows(bag_item_names):
		var pair := _row(row)
		if pair.is_empty():
			continue
		var count := 0
		if usable:
			count = _clean_count(bag.count(pair[0]))
		if count > 0:
			lines.append("%s x%d" % [pair[1], count])
	return lines
func _label(text: Variant) -> Label:
	var label := Label.new()
	label.text = _text(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", _font())
	return label

## Backpack (craft) panel body: bag tally label, then the
## class relic titles label only when any are owned. The
## caller opened the panel and appends Back/Close after.
func build_craft_panel(box: Variant,
		lines: Variant, class_title: Variant,
		relic_titles: Variant) -> void:
	box = _unwrap(box, ["box", "parent", "node",
		"value"])
	if not (box is Container) or not is_instance_valid(box):
		return
	var clean_lines: Array[String] = []
	for text in _lines(lines):
		clean_lines.append(text)
	var tally := _label("\n".join(PackedStringArray(clean_lines))
		if not clean_lines.is_empty() else _empty())
	box.add_child(tally)
	var titles: Array[String] = []
	for text in _lines(relic_titles):
		titles.append(text)
	if not titles.is_empty():
		var parts: Array[String] = []
		if _name(class_title) != "":
			parts.append(_name(class_title))
		if _collection() != "":
			parts.append(_collection())
		var head := " ".join(PackedStringArray(parts))
		var joined := ", ".join(PackedStringArray(titles))
		box.add_child(_label("%s: %s" % [head, joined]
			if head != "" else joined))

## Bag panel body: this run's materials as disabled rows,
## Empty when nothing found yet. No relics, no recipe
## appends Back/Close after.
func build_bag_panel(lines: Variant,
		panel_button: Variant) -> void:
	panel_button = _unwrap(panel_button,
		["panel_button", "factory", "callable",
			"button", "value"])
	if typeof(panel_button) != TYPE_CALLABLE \
			or not panel_button.is_valid() \
			or panel_button.get_argument_count() != 3:
		return
	var inert := func() -> void: pass
	var shown := 0
	for text in _lines(lines):
		panel_button.call(text, false, inert)
		shown += 1
	if shown == 0:
		panel_button.call(_empty(), false, inert)

class_name ScoreboardToolkit
extends RefCounted
## Scoreboard toolkit: modular results panel,
## caller-applies. Data dict in, render out: per-
## section rows (rival damage to player, player
## damage to rivals only, healing, rival kills)
## with per-rival dealt/taken/kills inside each
## section. Icons and normalized names on every
## row. No clutter: zero sections and zero rivals
## never render. The caller owns match state,
## recording, and the rival stat card; this owns
## the board contract. Rival tap and roster lookup
## arrive as hooks.
##
## Round 146: caller vars take Variant (bool
## max_section read 1, junk gold engine-converted
## red), padded/StringName row and rival field
## keys hit first-wins, icon template substitutes
## literally (double %s script-errored), wrong-
## arity tap/roster hooks inert, stat suffix
## keeps its leading space, junk suffix shipped.
## Icon path template (empty = no icons; caller
## sets a %s template), headings, colors, section
## and repeat words/limits are caller vars with
## shipped defaults. Junk rows clean to safe
## values instead of crashing.
## Install: one preload line; delete to uninstall.

var icon_path_template: Variant = ""
var board_title: Variant = "SCOREBOARD"
var you_label: Variant = "You"
var total_label: Variant = "TOTAL"
var stat_card_suffix: Variant = " stat card"
var headings: Variant = ["Act / Rival", "Rival dmg to you",
	"Your damage", "Healing", "Rival kills"]
var section_word: Variant = "Act"
var max_section: Variant = 4
var repeat_word: Variant = "Endless"
var max_repeat: Variant = 999
var gold: Variant = Color(1.0, 0.82, 0.35)
var cream: Variant = Color(0.96, 0.92, 0.82)
var muted: Variant = Color(0.72, 0.68, 0.78)
var heal_color: Variant = Color(0.55,1.0,0.65)

## Round 136: junk values are inert. Entry points take
## Variant (typed args script-errored on junk), names
## strip with case kept, ids normalize, numerics clamp
## finite before int conversion.
## Round 175: string numerics land and bool is not a
## number, padded/cased keys land exact-first with plain
## writes, single, wrapped, and array-entry containers
## and color shapes land.
## Round 185: packed numerics land, rival array rows
## and wrapped rivals/box/hooks/roster land, string
## color and align names and comma headings land;
## bool is not a number, junk rows/sections dropped.
static func _numv(v: Variant) -> float:
	if typeof(v) == TYPE_BOOL:
		return NAN
	if typeof(v) == TYPE_INT:
		return float(v)
	if typeof(v) == TYPE_FLOAT:
		return v if is_finite(v) else NAN
	if typeof(v) == TYPE_STRING \
			or typeof(v) == TYPE_STRING_NAME:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			var f := s.to_float()
			return f if is_finite(f) else NAN
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _numv(Array(v))
	if v is Array and v.size() == 1:
		return _numv(v[0])
	if v is Dictionary:
		for key in ["value", "count", "n", "amount",
				"rival_damage", "player_damage",
				"healing", "rival_kills", "dealt",
				"taken", "kills", "size", "align"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN


static func _key_name(k: Variant) -> String:
	if typeof(k) == TYPE_STRING \
			or typeof(k) == TYPE_STRING_NAME:
		return String(k).strip_edges().to_lower()
	return ""


static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == key:
			return true
	return false


static func _fetch(d: Dictionary, key: String,
		fallback: Variant = null) -> Variant:
	if d.has(key):
		return d[key]
	for k in d:
		if _key_name(k) == key:
			return d[k]
	return fallback


static func _clean_str(v: Variant) -> String:
	if typeof(v) == TYPE_STRING \
			or typeof(v) == TYPE_STRING_NAME:
		return String(v).strip_edges()
	if v is PackedStringArray and not v.is_empty():
		return _clean_str(v[0])
	if v is Array and not v.is_empty():
		return _clean_str(v[0])
	if v is Dictionary:
		for key in ["value", "name", "title", "id",
				"text", "heading", "section", "repeat",
				"archetype", "word", "label"]:
			if _has_key(v, key):
				return _clean_str(_fetch(v, key))
	return ""


static func _clean_id(v: Variant) -> String:
	return _clean_str(v).to_lower()


static func _clean_int(v: Variant, fallback: int,
		lo: int, hi: int) -> int:
	var n := _numv(v)
	if is_nan(n):
		return fallback
	return clampi(int(clampf(n, float(lo), float(hi))),
		lo, hi)


static func _clean_float(v: Variant, fallback: float,
		lo: float, hi: float) -> float:
	var n := _numv(v)
	if is_nan(n):
		return fallback
	return clampf(n, lo, hi)


static func _channel(v: Variant, fallback: float) -> float:
	var n := _numv(v)
	return fallback if is_nan(n) else clampf(n, 0.0, 1.0)


static func _clean_color(v: Variant,
		fallback: Color) -> Color:
	if typeof(v) == TYPE_COLOR:
		return Color(_channel(v.r, fallback.r),
			_channel(v.g, fallback.g),
			_channel(v.b, fallback.b),
			_channel(v.a, fallback.a))
	if v is Array and v.size() == 1:
		return _clean_color(v[0], fallback)
	if v is Array and v.size() >= 3:
		return Color(_channel(v[0], fallback.r),
			_channel(v[1], fallback.g),
			_channel(v[2], fallback.b),
			_channel(v[3], fallback.a)
				if v.size() > 3 else fallback.a)
	if v is Dictionary:
		if _has_key(v, "color"):
			return _clean_color(_fetch(v, "color"), fallback)
		return Color(
			_channel(_fetch(v, "r", _fetch(v, "red")),
				fallback.r),
			_channel(_fetch(v, "g", _fetch(v, "green")),
				fallback.g),
			_channel(_fetch(v, "b", _fetch(v, "blue")),
				fallback.b),
			_channel(_fetch(v, "a", _fetch(v, "alpha")),
				fallback.a))
	if typeof(v) == TYPE_STRING \
			or typeof(v) == TYPE_STRING_NAME:
		var parts := String(v).split(",", false)
		if parts.size() >= 3:
			return _clean_color(Array(parts), fallback)
		# A color name or hex lands; junk shipped.
		return Color.from_string(
			String(v).strip_edges(), fallback)
	return fallback


func _word(v: Variant, fallback: String) -> String:
	var out := _clean_str(v)
	return out if out != "" else fallback


## Row fields by clean key, exact first: a padded or
## cased hand-edited key still names it, never beats it.
static func _field(table: Variant, key: String) -> Variant:
	if table is Dictionary:
		return _fetch(table, key)
	return null


static func _raw_str(v: Variant) -> String:
	if typeof(v) == TYPE_STRING \
			or typeof(v) == TYPE_STRING_NAME:
		return String(v)
	if v is Array and not v.is_empty():
		return _raw_str(v[0])
	if v is Dictionary:
		for key in ["value", "text", "suffix"]:
			if _has_key(v, key):
				return _raw_str(_fetch(v, key))
	return ""


## Suffix spacing is the caller's; junk shipped.
func _suffix() -> String:
	var out := _raw_str(stat_card_suffix)
	return out if out != "" else " stat card"


## A board row as a dict: a dict, a wrapped dict, an
## array in field order, or array-entry pairs. Rival
## rows read dealt/taken/kills/name/title order.
static func _row_dict(row: Variant,
		rival: bool = false) -> Dictionary:
	if row is Array and row.size() == 1 \
			and (row[0] is Array or row[0] is Dictionary):
		return _row_dict(row[0], rival)
	if row is Dictionary:
		if row.size() == 1:
			for key in ["row", "value", "data"]:
				if _has_key(row, key):
					var inner: Variant = _fetch(row, key)
					if inner is Dictionary \
							or inner is Array:
						return _row_dict(inner, rival)
		return row
	if row is Array:
		var out := {}
		var fields := ["dealt", "taken", "kills",
			"name", "title"] if rival else \
			["rival_damage", "player_damage",
			"healing", "rival_kills", "rivals"]
		var pairs: bool = not row.is_empty() and (
			row[0] is Array or row[0] is Dictionary)
		if pairs:
			for entry in row:
				if entry is Array and entry.size() >= 2:
					var k := _clean_id(entry[0])
					if k in fields and not out.has(k):
						out[k] = entry[1]
				elif entry is Dictionary:
					for f in fields:
						if _has_key(entry, f) \
								and not out.has(f):
							out[f] = _fetch(entry, f)
			return out
		for i in mini(row.size(), fields.size()):
			out[fields[i]] = row[i]
		return out
	return {}


## [archetype, rival row] pairs from a keyed table, an
## array of entries/pairs, one rival entry, one pair,
## or a wrapped list.
static func _rival_pairs(rivals: Variant) -> Array:
	var out: Array = []
	if rivals is Dictionary:
		if _has_key(rivals, "archetype") \
				or _has_key(rivals, "id"):
			return [[_fetch(rivals, "archetype",
				_fetch(rivals, "id")), rivals]]
		if rivals.size() == 1:
			for key in ["rivals", "value"]:
				if _has_key(rivals, key):
					var inner: Variant = _fetch(rivals, key)
					if inner is Dictionary \
							or inner is Array:
						return _rival_pairs(inner)
		for arch in rivals:
			out.append([arch, rivals[arch]])
		return out
	if rivals is Array:
		if rivals.size() == 1 and rivals[0] is Array:
			return _rival_pairs(rivals[0])
		if rivals.size() == 2 \
				and typeof(rivals[0]) in [TYPE_STRING,
					TYPE_STRING_NAME] \
				and (rivals[1] is Dictionary
					or rivals[1] is Array):
			return [[rivals[0], rivals[1]]]
		for entry in rivals:
			if entry is Dictionary:
				out.append([_fetch(entry, "archetype",
					_fetch(entry, "id")), entry])
			elif entry is Array and entry.size() >= 2:
				out.append([entry[0], entry[1]])
	return out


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
func icon(title: Variant) -> TextureRect:
	title = _clean_str(title)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(28, 28)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var template := _clean_str(icon_path_template)
	if template.find("%s") != -1:
		var path := template.replace("%s", title.to_lower())
		if ResourceLoader.exists(path):
			icon.texture = load(path)
	return icon

## Save-tamper clean for the persisted last-run board:
## known act keys only, finite non-negative numbers, rival
## rows keyed by archetype with plain name/title strings.
func clean(raw: Variant) -> Dictionary:
	var out := {}
	var entries: Array = []
	if raw is Dictionary and raw.size() == 1:
		for key in ["board", "scoreboard", "data", "value"]:
			if _has_key(raw, key):
				var inner: Variant = _fetch(raw, key)
				if inner is Dictionary or inner is Array:
					raw = inner
					break
	if raw is Dictionary:
		for key in raw:
			entries.append([key, raw[key]])
	elif raw is Array and raw.size() == 1 \
			and raw[0] is Dictionary \
			and not _has_key(raw[0], "act") \
			and not _has_key(raw[0], "section") \
			and not _has_key(raw[0], "key"):
		return clean(raw[0])
	elif raw is Array:
		for entry in raw:
			if entry is Array and entry.size() >= 2:
				entries.append([entry[0], entry[1]])
			elif entry is Dictionary:
				entries.append([_fetch(entry, "act",
					_fetch(entry, "section",
						_fetch(entry, "key"))), entry])
	else:
		return out
	var section := _word(section_word, "Act")
	var repeat := _word(repeat_word, "Endless")
	var section_cap := _clean_int(max_section, 4, 1, 10000)
	var repeat_cap := _clean_int(max_repeat, 999, 1, 10000)
	var parsed: Array = []
	for pair in entries:
		var parts := _clean_str(pair[0]).split(" ", false)
		var act := ""
		if parts.size() == 2 and (
				_clean_id(parts[0]) == _clean_id(section)
				and _section_ok(parts[1], section_cap)):
			act = section + " " + str(int(parts[1]))
		elif parts.size() == 4 and (
				_clean_id(parts[0]) == _clean_id(repeat)
				and _section_ok(parts[1], repeat_cap)
				and _clean_id(parts[2]) == _clean_id(section)
				and _section_ok(parts[3], section_cap)):
			act = repeat + " " + str(int(parts[1])) \
				+ " " + section + " " + str(int(parts[3]))
		if act != "":
			var exact := typeof(pair[0]) == TYPE_STRING \
				and String(pair[0]) == act
			parsed.append([act, pair[1], exact])
	for pass_exact in [true, false]:
		for item in parsed:
			if item[2] != pass_exact:
				continue
			if out.size() >= 32:
				break
			var act: String = item[0]
			if out.has(act):
				continue
			var row := _row_dict(item[1])
			if row.is_empty() and not (item[1] is Dictionary) \
					and not (item[1] is Array):
				continue
			var clean_row := {
				"rival_damage": _num(_field(row, "rival_damage")),
				"player_damage": _num(_field(row, "player_damage")),
				"healing": _num(_field(row, "healing")),
				"rival_kills": clampi(
					int(_num(_field(row, "rival_kills"))), 0, 999),
				"rivals": {}}
			var pairs := _rival_pairs(_field(row, "rivals"))
			for rival_exact in [true, false]:
				for rpair in pairs:
					if clean_row["rivals"].size() >= 16:
						break
					var arch_id := _clean_id(rpair[0])
					var is_exact := typeof(rpair[0]) \
						== TYPE_STRING \
						and String(rpair[0]) == arch_id
					if is_exact != rival_exact:
						continue
					var r := _row_dict(rpair[1], true)
					if r.is_empty() and not (rpair[1] is Dictionary) \
							and not (rpair[1] is Array):
						continue
					if arch_id == "" or arch_id.length() > 24 \
							or clean_row["rivals"].has(arch_id):
						continue
					var rival_name := _clean_str(_field(r, "name"))
					var rival_title := _clean_str(_field(r, "title"))
					clean_row["rivals"][arch_id] = {
						"dealt": _num(_field(r, "dealt")),
						"taken": _num(_field(r, "taken")),
						"kills": clampi(
							int(_num(_field(r, "kills"))), 0, 999),
						"archetype": arch_id,
						"name": (rival_name if rival_name != "" else arch_id).substr(0, 32),
						"title": rival_title.substr(0, 32)}
			out[act] = clean_row
	return out
func _section_ok(part: Variant, cap: int = 4) -> bool:
	var text := _clean_str(part)
	return text.is_valid_int() and str(int(text)) == text and int(text) >= 1 and int(text) <= cap
func _num(value: Variant) -> float:
	var n := _numv(value)
	return 0.0 if is_nan(n) else clampf(n, 0.0, 9999999.0)

func row_live(row: Variant) -> bool:
	var clean_row := _row_dict(row)
	if clean_row.is_empty():
		return false
	return _num(_field(clean_row, "rival_damage")) > 0.0 \
		or _num(_field(clean_row, "player_damage")) > 0.0 \
		or _num(_field(clean_row, "healing")) > 0.0 \
		or int(_num(_field(clean_row, "rival_kills"))) > 0

func totals(scoreboard: Variant) -> Dictionary:
	var totals := {"rival_damage": 0.0, "player_damage": 0.0,
		"healing": 0.0, "rival_kills": 0}
	for row in clean(scoreboard).values():
		for key in totals:
			totals[key] = float(totals[key]) + float(row.get(key, 0.0)) \
				if key != "rival_kills" else int(totals[key]) + int(row.get(key, 0))
	return totals

func label(text: Variant, color: Variant,
		size: Variant = 16,
		align: Variant = HORIZONTAL_ALIGNMENT_RIGHT) -> Label:
	var label := Label.new()
	label.text = _clean_str(text)
	var align_name := _clean_id(align)
	var align_at := _clean_int(align,
		HORIZONTAL_ALIGNMENT_RIGHT, 0, 3)
	if align_name in ["left", "center", "right",
			"fill"]:
		align_at = {"left": HORIZONTAL_ALIGNMENT_LEFT,
			"center": HORIZONTAL_ALIGNMENT_CENTER,
			"right": HORIZONTAL_ALIGNMENT_RIGHT,
			"fill": HORIZONTAL_ALIGNMENT_FILL}[align_name]
	label.horizontal_alignment = align_at
	label.add_theme_font_size_override("font_size",
		_clean_int(size, 16, 1, 128))
	label.add_theme_color_override("font_color",
		_clean_color(color,
			_clean_color(cream, Color(0.96, 0.92, 0.82))))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
## Scoreboard panel section: per act separated, rival damage
## to player, player damage, total healing, rival kills, and
## each rival's dealt/taken/kills inside that act. Character
## icons and normalized names on every row: player archetype
## in the header, rival person only per row, never the class.
## No clutter: zero acts and zero rivals never render.
func build(box: Variant, scoreboard: Variant,
		player_title: Variant, on_rival_tap: Variant,
		roster_entry: Variant) -> void:
	box = _unwrap(box, ["box", "parent", "node",
		"value"])
	if not (box is Container) or not is_instance_valid(box):
		return
	player_title = _clean_str(player_title)
	on_rival_tap = _unwrap(on_rival_tap,
		["on_rival_tap", "tap", "callable", "value"])
	roster_entry = _unwrap(roster_entry,
		["roster_entry", "roster", "callable",
			"value"])
	if typeof(on_rival_tap) != TYPE_CALLABLE \
			or not on_rival_tap.is_valid() \
			or on_rival_tap.get_argument_count() != 1:
		on_rival_tap = Callable()
	if typeof(roster_entry) != TYPE_CALLABLE \
			or not roster_entry.is_valid() \
			or roster_entry.get_argument_count() != 1:
		roster_entry = Callable()
	var gold_c := _clean_color(gold, Color(1.0, 0.82, 0.35))
	var cream_c := _clean_color(cream, Color(0.96, 0.92, 0.82))
	var muted_c := _clean_color(muted, Color(0.72, 0.68, 0.78))
	var heal_c := _clean_color(heal_color, Color(0.55, 1.0, 0.65))
	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 8)
	head_row.add_child(icon(player_title))
	head_row.add_child(label(
		"%s \u00b7 %s, %s" % [_word(board_title, "SCOREBOARD"), _word(you_label, "You"), player_title], gold_c, 20,
		HORIZONTAL_ALIGNMENT_LEFT))
	box.add_child(head_row)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 2)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(grid)
	grid.add_child(label("", gold_c, 15))
	var shipped := ["Act / Rival", "Rival dmg to you",
		"Your damage", "Healing", "Rival kills"]
	var heads: Array = shipped.duplicate()
	var raw_heads: Variant = headings
	if typeof(raw_heads) in [TYPE_STRING,
			TYPE_STRING_NAME]:
		var split_heads := String(raw_heads).split(",")
		raw_heads = Array(split_heads) \
			if split_heads.size() == 5 else raw_heads
	if raw_heads is Array and raw_heads.size() == 1 \
			and raw_heads[0] is Array:
		raw_heads = raw_heads[0]
	if raw_heads is Dictionary:
		raw_heads = _fetch(raw_heads, "headings",
			_fetch(raw_heads, "value",
				raw_heads.values()))
	if raw_heads is PackedStringArray:
		raw_heads = Array(raw_heads)
	if raw_heads is Array and raw_heads.size() == 5:
		for i in 5:
			var heading := _clean_str(raw_heads[i])
			if heading != "":
				heads[i] = heading
	for i in heads.size():
		grid.add_child(label(heads[i], gold_c, 15,
			HORIZONTAL_ALIGNMENT_LEFT if i == 0
			else HORIZONTAL_ALIGNMENT_RIGHT))
	scoreboard = clean(scoreboard)
	var keys: Array = scoreboard.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		return a.naturalnocasecmp_to(b) < 0)
	var any_live := false
	for key in keys:
		var row: Dictionary = scoreboard[key]
		if not row_live(row):
			continue
		any_live = true
		grid.add_child(icon(player_title))
		grid.add_child(label(key, cream_c, 17, HORIZONTAL_ALIGNMENT_LEFT))
		grid.add_child(label(str(int(round(float(row["rival_damage"])))), cream_c, 17))
		grid.add_child(label(str(int(round(float(row["player_damage"])))), cream_c, 17))
		grid.add_child(label(str(int(round(float(row["healing"])))), heal_c, 17))
		grid.add_child(label(str(int(row["rival_kills"])), cream_c, 17))
		var rivals: Dictionary = row.get("rivals", {})
		var names: Array = rivals.keys()
		names.sort_custom(func(a: String, b: String) -> bool:
			var ra: Dictionary = rivals[a]
			var rb: Dictionary = rivals[b]
			if int(ra["kills"]) != int(rb["kills"]):
				return int(ra["kills"]) > int(rb["kills"])
			return float(ra["dealt"]) > float(rb["dealt"]))
		for name_key in names:
			var rival_row: Dictionary = rivals[name_key]
			if float(rival_row.get("dealt", 0.0)) <= 0.0 and float(rival_row.get("taken", 0.0)) <= 0.0 and int(rival_row.get("kills", 0)) <= 0:
				continue
			var entry := _roster(roster_entry,
				_clean_id(rival_row.get("archetype", name_key)))
			var display_name := _clean_str(rival_row.get("name", ""))
			if display_name == "":
				display_name = _clean_str(_field(entry, "name"))
			if display_name == "":
				display_name = _clean_str(name_key)
			var display_title := _clean_str(rival_row.get("title", ""))
			if display_title == "":
				display_title = _clean_str(_field(entry, "title"))
			var arch := _clean_id(rival_row.get("archetype", name_key))
			var icon_btn := TextureButton.new()
			icon_btn.custom_minimum_size = Vector2(28, 44)
			icon_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			icon_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon_btn.ignore_texture_size = true
			icon_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
			var template := _clean_str(icon_path_template)
			if template.find("%s") != -1:
				var icon_path := template.replace("%s",
					display_title.to_lower())
				if ResourceLoader.exists(icon_path):
					icon_btn.texture_normal = load(icon_path)
			icon_btn.tooltip_text = display_name + _suffix()
			if on_rival_tap.is_valid():
				icon_btn.pressed.connect(on_rival_tap.bind(arch))
			grid.add_child(icon_btn)
			var name_btn := Button.new()
			name_btn.text = "    %s  \u203a" % display_name
			name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			name_btn.flat = true
			name_btn.custom_minimum_size.y = 44.0
			name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_btn.add_theme_font_size_override("font_size", 15)
			name_btn.add_theme_color_override("font_color", muted_c)
			name_btn.add_theme_color_override("font_hover_color", gold_c)
			name_btn.add_theme_color_override("font_pressed_color", gold_c)
			name_btn.tooltip_text = display_name + _suffix()
			if on_rival_tap.is_valid():
				name_btn.pressed.connect(on_rival_tap.bind(arch))
			grid.add_child(name_btn)
			grid.add_child(label(str(int(round(float(rival_row["taken"])))), muted_c, 15))
			grid.add_child(label(str(int(round(float(rival_row["dealt"])))), muted_c, 15))
			grid.add_child(label("", muted_c, 15))
			grid.add_child(label(str(int(rival_row["kills"])), muted_c, 15))
	if not any_live:
		return
	var totals_row := totals(scoreboard)
	grid.add_child(icon(player_title))
	grid.add_child(label(_word(total_label, "TOTAL"), gold_c, 18, HORIZONTAL_ALIGNMENT_LEFT))
	grid.add_child(label(str(int(round(float(totals_row["rival_damage"])))), gold_c, 18))
	grid.add_child(label(str(int(round(float(totals_row["player_damage"])))), gold_c, 18))
	grid.add_child(label(str(int(round(float(totals_row["healing"])))), heal_c, 18))
	grid.add_child(label(str(int(totals_row["rival_kills"])), gold_c, 18))


## Roster lookup hook: archetype -> entry dict with name/title.
## Missing/invalid hook or non-dict reply reads as no entry,
## so rows fall back to the recorded name/title as before.
func _roster(roster_entry: Variant,
		archetype: Variant) -> Dictionary:
	roster_entry = _unwrap(roster_entry,
		["roster_entry", "roster", "callable",
			"value"])
	if typeof(roster_entry) != TYPE_CALLABLE \
			or not roster_entry.is_valid() \
			or roster_entry.get_argument_count() != 1:
		return {}
	var entry: Variant = _unwrap(
		roster_entry.call(_clean_id(archetype)),
		["entry", "value"])
	if entry is Dictionary:
		return entry
	if entry is Array and entry.size() >= 1:
		return {"name": entry[0],
			"title": entry[1] if entry.size() > 1
				else ""}
	return {}

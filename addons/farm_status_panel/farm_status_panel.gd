class_name FarmStatusPanelToolkit
extends RefCounted
## Status panel: one panel, two homes. Compact
## corner home with need-to-know lines, buffs,
## a message line, and a small home button in
## the header; roomy hub home with the same
## live lines, a full-width button, and an
## optional rename pencil. Cozy homestead
## palette by default, every color a caller var.
##
## Data dict in, hooks out: update(refs, data)
## takes {name, calendar, buffs, message} and
## build takes one Callable for the button (and
## one for rename). Titles, prefix, empty-buffs
## text, rename strings, and widths are caller
## vars with shipped defaults. No autoload, no
## reach into game state.
## Install: one preload line; delete to uninstall.

## Round 144: entry points and caller vars take
## Variant (typed args script-errored on junk and
## aborted the caller), bool is not a width,
## junk colors/texts read shipped,
## data/refs keys normalize padded/
## StringName exact-first,
## wrong-arity hooks inert.
## Round 183: string/container widths and channels
## land, named/array/dict colors land, wrapped
## parent/texts/hooks/refs/data/labels land;
## bool is not a number, junk still shipped/inert.
var straw: Variant = Color(0.92, 0.85, 0.66)
var cream: Variant = Color(0.96, 0.93, 0.84)
var sage: Variant = Color(0.76, 0.80, 0.68)
var buff: Variant = Color(0.66, 0.90, 0.60)
var bark: Variant = Color(0.48, 0.35, 0.22)
var panel_bg: Variant = Color(0.13, 0.16, 0.10, 0.88)
var button_bg: Variant = Color(0.33, 0.24, 0.15, 0.95)
var button_hover: Variant = Color(0.44, 0.32, 0.20, 0.97)
var title_text: Variant = "🌾 Homestead Farm"
var title_prefix: Variant = "🌾 "
var empty_buffs_text: Variant = "No battle buffs on you."
var rename_tooltip: Variant = "Rename farm"
var rename_placeholder: Variant = "Farm name"
var corner_width: Variant = 356.0
var hub_width: Variant = 372.0

## Junk guards: caller vars/data normalize, junk
## types read defaults, numbers/colors cap finite.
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
		for key in ["value", "count", "n", "amount", "width",
				"size", "height"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN


## Text lands bare, single-wrapped, or keyed; junk
## reads empty. Case is the caller's call.
static func _textv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v).strip_edges()
	if v is Array and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Dictionary:
		for key in ["value", "name", "text", "title",
				"calendar", "message"]:
			if _has_key(v, key):
				return _textv(_fetch(v, key),
					depth + 1)
		if v.size() == 1:
			return _textv(v.values()[0], depth + 1)
	return ""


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
		if v.size() == 1:
			return _unwrap(v.values()[0],
				keys, depth + 1)
	return v


## A table lands bare, single-wrapped, or keyed by a
## wrapper name whose inner value is itself a table.
static func _tablev(v: Variant, keys: Array,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	if v is Array and v.size() == 1:
		return _tablev(v[0], keys, depth + 1)
	if v is Dictionary:
		for key in keys:
			if _has_key(v, key) \
					and _fetch(v, key) is Dictionary:
				return _tablev(_fetch(v, key),
					keys, depth + 1)
	return v


## A list lands bare, wrapped, keyed, or as comma text.
static func _listv(v: Variant, depth: int = 0) -> Array:
	if depth > 4:
		return []
	if v is Array:
		if v.size() == 1 and v[0] is Array:
			return _listv(v[0], depth + 1)
		return v
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var out: Array = []
		for part in String(v).split(","):
			var clean := part.strip_edges()
			if clean != "":
				out.append(clean)
		return out
	if v is Dictionary:
		for key in ["order", "tier_order", "line",
				"items", "stations", "buffs", "value"]:
			if _has_key(v, key):
				return _listv(_fetch(v, key),
					depth + 1)
		if v.size() == 1:
			return _listv(v.values()[0], depth + 1)
	return []
static func _chan(v: Variant, fallback := 0.0) -> float:
	var value := _numv(v)
	if not is_finite(value):
		return fallback
	return clampf(value, 0.0, 1.0)
## Colors land as Color, named/hex/comma text,
## channel arrays, or keyed channels; junk channels
## read zero (alpha one), junk shapes shipped.
static func _colorv(raw: Variant,
		fallback: Color) -> Color:
	if raw is Color:
		var c: Color = raw
		return Color(_chan(c.r), _chan(c.g),
			_chan(c.b), _chan(c.a, 1.0))
	if typeof(raw) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(raw).strip_edges()
		if "," in s:
			var parts := s.trim_prefix("(") \
				.trim_suffix(")").split(",")
			if parts.size() in [3, 4]:
				return _colorv(Array(parts), fallback)
			return fallback
		return Color.from_string(s, fallback)
	if raw is PackedFloat64Array \
			or raw is PackedFloat32Array \
			or raw is PackedInt64Array \
			or raw is PackedInt32Array:
		return _colorv(Array(raw), fallback)
	if raw is Array:
		if raw.size() == 1:
			return _colorv(raw[0], fallback)
		if raw.size() in [3, 4]:
			return Color(_chan(_numv(raw[0])),
				_chan(_numv(raw[1])),
				_chan(_numv(raw[2])),
				_chan(_numv(raw[3]), 1.0)
				if raw.size() == 4 else 1.0)
		return fallback
	if raw is Dictionary:
		for key in ["color", "value"]:
			if _has_key(raw, key):
				return _colorv(_fetch(raw, key),
					fallback)
		if _has_key(raw, "r") or _has_key(raw, "red"):
			return Color(
				_chan(_numv(_fetch(raw, "r",
					_fetch(raw, "red")))),
				_chan(_numv(_fetch(raw, "g",
					_fetch(raw, "green")))),
				_chan(_numv(_fetch(raw, "b",
					_fetch(raw, "blue")))),
				_chan(_numv(_fetch(raw, "a",
					_fetch(raw, "alpha", 1.0))), 1.0))
	return fallback
func _clean_text(v: Variant, fallback := "",
		cap := 500) -> String:
	var clean := _textv(v)
	if clean == "":
		return fallback
	return clean.substr(0, cap)


func _width(v: Variant, fallback: float) -> float:
	var value := _numv(v)
	if is_nan(value):
		return fallback
	return clampf(value, 120.0, 2000.0)


func _comp(v: Variant, fallback := 0.0) -> float:
	return _chan(v, fallback)


func _color(c: Variant, fallback: Color) -> Color:
	return _colorv(c, fallback)


## Prefix keeps its trailing space: unwrap without
## stripping, junk reads shipped.
func _prefix() -> String:
	var raw: Variant = title_prefix
	var depth := 0
	while depth <= 4:
		if typeof(raw) in [TYPE_STRING, TYPE_STRING_NAME]:
			return String(raw).substr(0, 16)
		if raw is Array and raw.size() == 1:
			raw = raw[0]
		elif raw is Dictionary and raw.size() == 1:
			raw = raw.values()[0]
		elif raw is Dictionary \
				and _has_key(raw, "value"):
			raw = _fetch(raw, "value")
		else:
			break
		depth += 1
	return "🌾 "


func _lookup(table: Variant, key: String) -> Variant:
	table = _tablev(table, ["data", "refs",
		"table", "value"])
	if table is Dictionary:
		return _fetch(table, key)
	return null


func _fn(raw: Variant, want: int) -> Callable:
	raw = _unwrap(raw, ["callable", "fn", "value",
		"hook"])
	return raw if typeof(raw) == TYPE_CALLABLE \
		and raw.is_valid() \
		and raw.get_argument_count() == want \
		else Callable()


func _ref_label(refs: Variant, key: String) -> Label:
	var v: Variant = _unwrap(_lookup(refs, key),
		["label", "node", "value"])
	return v if v is Label and is_instance_valid(v) else null


func _ref_control(refs: Variant, key: String) -> Control:
	var v: Variant = _unwrap(_lookup(refs, key),
		["control", "node", "value"])
	return v if v is Control and is_instance_valid(v) else null
func _panel_style(compact: Variant) -> StyleBoxFlat:
	compact = typeof(compact) == TYPE_BOOL and compact
	var st := StyleBoxFlat.new()
	st.bg_color = _color(panel_bg, Color(0.13, 0.16, 0.10, 0.88))
	st.border_color = _color(bark, Color(0.48, 0.35, 0.22))
	st.set_border_width_all(2)
	st.set_corner_radius_all(10 if compact else 14)
	st.shadow_color = Color(0, 0, 0, 0.35)
	st.shadow_size = 5 if compact else 8
	st.shadow_offset = Vector2(0, 2)
	var side := 10 if compact else 16
	var cap := 8 if compact else 12
	st.content_margin_left = side
	st.content_margin_right = side
	st.content_margin_top = cap
	st.content_margin_bottom = cap
	return st

func _label(text: Variant, size: Variant,
		color: Variant) -> Label:
	var l := Label.new()
	l.text = _clean_text(text, "", 1000)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var size_raw := _numv(size)
	var font := clampi(int(size_raw), 1, 200) \
		if is_finite(size_raw) else 15
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color",
		_color(color, Color(0.96, 0.93, 0.84)))
	l.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

func _button(text: Variant, height: Variant,
		font_size: Variant, on_pressed: Variant) -> Button:
	var b := Button.new()
	b.text = _clean_text(text, "", 100)
	var height_raw := _numv(height)
	var tall := clampf(height_raw, 0.0, 2000.0) \
		if is_finite(height_raw) else 44.0
	b.custom_minimum_size = Vector2(0, tall)
	var font_raw := _numv(font_size)
	var font := clampi(int(font_raw), 1, 200) \
		if is_finite(font_raw) else 16
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_color_override("font_color",
		_color(cream, Color(0.96, 0.93, 0.84)))
	var st := StyleBoxFlat.new()
	st.bg_color = _color(button_bg, Color(0.33, 0.24, 0.15, 0.95))
	st.border_color = _color(bark, Color(0.48, 0.35, 0.22))
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	b.add_theme_stylebox_override("normal", st)
	var hover := st.duplicate() as StyleBoxFlat
	hover.bg_color = _color(button_hover,
		Color(0.44, 0.32, 0.20, 0.97))
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	var fn := _fn(on_pressed, 0)
	if fn.is_valid():
		b.pressed.connect(fn)
	return b

func _divider() -> HSeparator:
	var d := HSeparator.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.55, 0.62, 0.45, 0.55)
	st.content_margin_top = 1
	st.content_margin_bottom = 1
	d.add_theme_stylebox_override("separator", st)
	return d

## Shared skeleton: title, calendar line, divider,
## buffs-on-you lines, optional message line, button.
## Compact packs the button into the header row and
## tightens type and spacing. Returns refs
## {panel, calendar, buffs, message, button}.
func _build(parent: Variant, panel_name: Variant,
		title: Variant, button_text: Variant,
		button_height: Variant, with_message: Variant,
		compact: Variant,
		on_pressed: Variant,
		on_rename: Variant = Callable()) -> Dictionary:
	parent = _unwrap(parent, ["parent", "node", "value"])
	if not is_instance_valid(parent) or not parent is Node:
		return {}
	compact = typeof(compact) == TYPE_BOOL and compact
	with_message = typeof(with_message) == TYPE_BOOL \
		and with_message
	var rename_fn := _fn(on_rename, 1)
	title = _clean_text(title, "🌾 Homestead Farm", 100)
	var panel := PanelContainer.new()
	panel.name = _clean_text(panel_name, "StatusPanel", 100)
	panel.add_theme_stylebox_override("panel",
		_panel_style(compact))
	parent.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",
		3 if compact else 6)
	panel.add_child(col)
	var head := _label(title, 19 if compact else 24,
		_color(straw, Color(0.92, 0.85, 0.66)))
	head.name = "StatusPanelTitle"
	if compact:
		head.autowrap_mode = TextServer.AUTOWRAP_OFF
		head.text_overrun_behavior = \
			TextServer.OVERRUN_TRIM_ELLIPSIS
	var button := _button(button_text, button_height,
		16 if compact else 20, on_pressed)
	button.name = "StatusPanelButton"
	var edit_b: Button = null
	var edit_row: HBoxContainer = null
	var name_edit: LineEdit = null
	if rename_fn.is_valid():
		edit_b = _button("✎", 44.0, 20, Callable())
		edit_b.name = "StatusNameEditButton"
		edit_b.tooltip_text = _clean_text(
			rename_tooltip, "Rename farm", 100)
		edit_b.custom_minimum_size = Vector2(44, 44)
	if compact or edit_b:
		var header := HBoxContainer.new()
		header.add_theme_constant_override("separation", 8)
		head.size_flags_horizontal = \
			Control.SIZE_EXPAND_FILL
		head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button.size_flags_horizontal = \
			Control.SIZE_SHRINK_END
		button.size_flags_vertical = \
			Control.SIZE_SHRINK_CENTER
		header.add_child(head)
		if edit_b:
			header.add_child(edit_b)
		if compact:
			header.add_child(button)
		col.add_child(header)
		if edit_b:
			edit_row = HBoxContainer.new()
			edit_row.name = "StatusNameEditRow"
			edit_row.add_theme_constant_override(
				"separation", 6)
			name_edit = LineEdit.new()
			name_edit.name = "StatusNameEdit"
			name_edit.max_length = 28
			name_edit.placeholder_text = _clean_text(
				rename_placeholder, "Farm name", 100)
			name_edit.size_flags_horizontal = \
				Control.SIZE_EXPAND_FILL
			name_edit.add_theme_font_size_override(
				"font_size", 15)
			name_edit.add_theme_color_override(
				"font_color",
				_color(cream, Color(0.96, 0.93, 0.84)))
			var save_b := _button("Save", 44.0, 15,
				Callable())
			save_b.name = "StatusNameSaveButton"
			edit_row.add_child(name_edit)
			edit_row.add_child(save_b)
			edit_row.visible = false
			col.add_child(edit_row)
			edit_b.pressed.connect(func() -> void:
				edit_row.visible = not edit_row.visible
				if edit_row.visible:
					name_edit.text = head.text \
						.trim_prefix(_prefix())
					name_edit.grab_focus()
					name_edit.select_all())
			var commit := func() -> void:
				edit_row.visible = false
				rename_fn.call(_clean_text(
					name_edit.text, "", 28))
			save_b.pressed.connect(commit)
			name_edit.text_submitted.connect(
				func(_t: String) -> void: commit.call())
	else:
		col.add_child(head)
	var calendar := _label("", 15 if compact else 18,
		_color(cream, Color(0.96, 0.93, 0.84)))
	calendar.name = "StatusCalendarLabel"
	col.add_child(calendar)
	col.add_child(_divider())
	var buffs := _label("", 15 if compact else 17,
		_color(buff, Color(0.66, 0.90, 0.60)))
	buffs.name = "StatusBuffsLabel"
	col.add_child(buffs)
	var message: Label = null
	if with_message:
		message = _label("", 14 if compact else 16,
			_color(sage, Color(0.76, 0.80, 0.68)))
		message.name = "StatusMessageLabel"
		col.add_child(message)
	if not compact:
		col.add_child(button)
	return {"panel": panel, "col": col, "calendar": calendar,
		"buffs": buffs, "message": message,
		"button": button, "title": head,
		"edit_button": edit_b, "edit_row": edit_row,
		"name_edit": name_edit}

## Corner home: top-left, compact and cozy,
## need-to-know + buffs + message + small home
## button in the header. Panel owns its corner.
func build_farm(parent: Variant,
		on_home: Variant) -> Dictionary:
	# edit lives on the home page panel, not the farm.
	var refs := _build(parent, "StatusPanel",
		title_text, "⌂ Home",
		44.0, true, true, on_home)
	if refs.is_empty():
		return refs
	var panel: PanelContainer = refs["panel"]
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 12
	panel.offset_top = 12
	panel.offset_right = _width(corner_width, 356.0)
	panel.offset_bottom = 12
	panel.grow_vertical = Control.GROW_DIRECTION_END
	return refs

## Corner alias, generic name.
func build_corner(parent: Variant,
		on_home: Variant) -> Dictionary:
	return build_farm(parent, on_home)

## Hub home: bottom-right, right edge flush,
## full-width button inside, rename pencil in
## the header when on_rename is wired.
func build_hub(parent: Variant,
		on_farm: Variant,
		on_rename: Variant = Callable()) -> Dictionary:
	var refs := _build(parent, "HubStatusPanel",
		title_text, "Farm", 48.0, false,
		false, on_farm, on_rename)
	if refs.is_empty():
		return refs
	var panel: PanelContainer = refs["panel"]
	panel.anchor_left = 1.0
	panel.anchor_top = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -_width(hub_width, 372.0)
	panel.offset_right = 0
	panel.offset_top = -16
	panel.offset_bottom = -16
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	(refs["button"] as Button).alignment = \
		HORIZONTAL_ALIGNMENT_LEFT
	# Full-width box, not the shrink-end header shape
	# the rename branch leaves behind.
	(refs["button"] as Button).size_flags_horizontal = \
		Control.SIZE_FILL
	return refs

## Refresh from caller data. Buff lines name what is on
## you and what it does; empty reads plainly, no clutter.
## Junk data/refs inert: junk rows dropped, names trim,
## buff lines bounded.
func update(refs: Variant,
		data: Variant) -> void:
	refs = _tablev(refs, ["refs", "value", "table"])
	data = _tablev(data, ["data", "value", "table"])
	if not refs is Dictionary or refs.is_empty() \
			or not data is Dictionary:
		return
	var title := _ref_label(refs, "title")
	var edit_row := _ref_control(refs, "edit_row")
	var farm_name := _clean_text(_lookup(data, "name"), "", 64)
	if title != null and is_instance_valid(title) \
			and farm_name != "" \
			and not (edit_row != null
				and is_instance_valid(edit_row)
				and edit_row.visible):
		title.text = _prefix() + farm_name
	var calendar := _ref_label(refs, "calendar")
	if calendar != null and is_instance_valid(calendar):
		calendar.text = _clean_text(
			_lookup(data, "calendar"), "", 500)
	var message := _ref_label(refs, "message")
	if message != null and is_instance_valid(message):
		message.text = _clean_text(
			_lookup(data, "message"), "", 500)
	var buffs := _ref_label(refs, "buffs")
	if buffs != null and is_instance_valid(buffs):
		var raw: Variant = _lookup(data, "buffs")
		# Buffs are a list: a lone string is junk and
		# reads empty, wrapped entries land.
		var lines: Array = _listv(raw) \
			if raw is Array or raw is Dictionary \
			else []
		var bits: Array[String] = []
		for line in lines:
			var clean := _clean_text(line, "", 200)
			if clean != "":
				bits.append(clean)
			if bits.size() >= 100:
				break
		if bits.is_empty():
			buffs.text = _clean_text(empty_buffs_text,
				"No battle buffs on you.", 500)
			buffs.add_theme_color_override("font_color",
				_color(sage, Color(0.76, 0.80, 0.68)))
		else:
			buffs.text = "\n".join(bits)
			buffs.add_theme_color_override("font_color",
				_color(buff, Color(0.66, 0.90, 0.60)))

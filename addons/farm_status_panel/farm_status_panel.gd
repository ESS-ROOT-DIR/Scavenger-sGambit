extends RefCounted
## Farm status panel toolkit (Micheal 2026-12-19).
## One panel, two homes: top-left on the farm with
## the need-to-know stuff, the buffs on you, and the
## back-to-home button; bottom-right on the hub under
## Play/Classes with the Farm button and the same live
## season / time / weather / mail / buffs, so the farm
## reads from the main page without going there.
##
## Homestead colors, cozy not loud (Micheal
## 2026-12-19): moss, bark, straw, sage. No gold and
## purple in the cozy homestead. The farm home is
## compact: narrow panel, small home button tucked
## into the header row, everything packed neat.
##
## Data dict in, hooks out: the caller builds
## {calendar: String, buffs: Array[String]} and passes
## one Callable for the button. No autoload, no reach
## into game state. Install: one preload line.

const STRAW := Color(0.92, 0.85, 0.66)
const CREAM := Color(0.96, 0.93, 0.84)
const SAGE := Color(0.76, 0.80, 0.68)
const BUFF := Color(0.66, 0.90, 0.60)
const BARK := Color(0.48, 0.35, 0.22)
const PANEL_BG := Color(0.13, 0.16, 0.10, 0.88)
const BUTTON_BG := Color(0.33, 0.24, 0.15, 0.95)
const BUTTON_HOVER := Color(0.44, 0.32, 0.20, 0.97)

static func _panel_style(compact: bool) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = PANEL_BG
	st.border_color = BARK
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

static func _label(text: String, size: int,
		color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

static func _button(text: String, height: float,
		font_size: int, on_pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", CREAM)
	var st := StyleBoxFlat.new()
	st.bg_color = BUTTON_BG
	st.border_color = BARK
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	b.add_theme_stylebox_override("normal", st)
	var hover := st.duplicate() as StyleBoxFlat
	hover.bg_color = BUTTON_HOVER
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	if on_pressed.is_valid():
		b.pressed.connect(on_pressed)
	return b

## Public twin of _button so caller-added rows in
## the panel (Your Scavenger on the hub) wear the
## exact same homestead style as the Farm button
## (Micheal 2026-12-20: similar style).
static func styled_button(text: String, height: float,
		font_size: int, on_pressed: Callable) -> Button:
	return _button(text, height, font_size, on_pressed)

static func _divider() -> HSeparator:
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
static func _build(parent: Node, panel_name: String,
		title: String, button_text: String,
		button_height: float, with_message: bool,
		compact: bool,
		on_pressed: Callable,
		on_rename: Callable = Callable()) -> Dictionary:
	var panel := PanelContainer.new()
	panel.name = panel_name
	panel.add_theme_stylebox_override("panel",
		_panel_style(compact))
	parent.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",
		3 if compact else 6)
	panel.add_child(col)
	var head := _label(title, 19 if compact else 24,
		STRAW)
	head.name = "FarmPanelTitle"
	if compact:
		head.autowrap_mode = TextServer.AUTOWRAP_OFF
		head.text_overrun_behavior = \
			TextServer.OVERRUN_TRIM_ELLIPSIS
	var button := _button(button_text, button_height,
		16 if compact else 20, on_pressed)
	button.name = "FarmPanelButton"
	var edit_b: Button = null
	var edit_row: HBoxContainer = null
	var name_edit: LineEdit = null
	if on_rename.is_valid():
		edit_b = _button("✎", 44.0, 20, Callable())
		edit_b.name = "FarmNameEditButton"
		edit_b.tooltip_text = "Rename farm"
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
			edit_row.name = "FarmNameEditRow"
			edit_row.add_theme_constant_override(
				"separation", 6)
			name_edit = LineEdit.new()
			name_edit.name = "FarmNameEdit"
			name_edit.max_length = 28
			name_edit.placeholder_text = "Farm name"
			name_edit.size_flags_horizontal = \
				Control.SIZE_EXPAND_FILL
			name_edit.add_theme_font_size_override(
				"font_size", 15)
			name_edit.add_theme_color_override(
				"font_color", CREAM)
			var save_b := _button("Save", 44.0, 15,
				Callable())
			save_b.name = "FarmNameSaveButton"
			edit_row.add_child(name_edit)
			edit_row.add_child(save_b)
			edit_row.visible = false
			col.add_child(edit_row)
			edit_b.pressed.connect(func() -> void:
				edit_row.visible = not edit_row.visible
				if edit_row.visible:
					name_edit.text = head.text \
						.trim_prefix("🌾 ")
					name_edit.grab_focus()
					name_edit.select_all())
			var commit := func() -> void:
				edit_row.visible = false
				on_rename.call(name_edit.text)
			save_b.pressed.connect(commit)
			name_edit.text_submitted.connect(
				func(_t: String) -> void: commit.call())
	else:
		col.add_child(head)
	var calendar := _label("", 15 if compact else 18,
		CREAM)
	calendar.name = "FarmCalendarLabel"
	col.add_child(calendar)
	col.add_child(_divider())
	var buffs := _label("", 15 if compact else 17, BUFF)
	buffs.name = "FarmBuffsLabel"
	col.add_child(buffs)
	var message: Label = null
	if with_message:
		message = _label("", 14 if compact else 16, SAGE)
		message.name = "FarmMessageLabel"
		col.add_child(message)
	if not compact:
		col.add_child(button)
	return {"panel": panel, "col": col, "calendar": calendar,
		"buffs": buffs, "message": message,
		"button": button, "title": head,
		"edit_button": edit_b, "edit_row": edit_row,
		"name_edit": name_edit}

## Farm home: top-left, compact and cozy, need-to-know
## + buffs + message + small home button in the header.
## Caller anchors nothing; the panel owns its corner.
static func build_farm(parent: Node,
		on_home: Callable) -> Dictionary:
	# No rename here (Micheal 2026-12-19): farm name
	# edit lives on the home page panel, not the farm.
	var refs := _build(parent, "FarmStatusPanel",
		"🌾 Homestead Farm", "⌂ Home",
		44.0, true, true, on_home)
	var panel: PanelContainer = refs["panel"]
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 12
	panel.offset_top = 12
	panel.offset_right = 356
	panel.offset_bottom = 12
	panel.grow_vertical = Control.GROW_DIRECTION_END
	return refs

## Hub home: bottom-right justified under Play/Classes,
## right edge flush with them, Farm button inside.
static func build_hub(parent: Node,
		on_farm: Callable,
		on_rename: Callable = Callable()) -> Dictionary:
	# Box sizes swapped (Micheal 2026-12-20): Farm
	# takes the smaller 48 box, Your Scavenger the
	# bigger 52 the Farm button used to wear.
	var refs := _build(parent, "HubFarmPanel",
		"🌾 Homestead Farm", "Farm", 48.0, false,
		false, on_farm, on_rename)
	var panel: PanelContainer = refs["panel"]
	panel.anchor_left = 1.0
	panel.anchor_top = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -372
	panel.offset_right = 0
	panel.offset_top = -16
	panel.offset_bottom = -16
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	(refs["button"] as Button).alignment = \
		HORIZONTAL_ALIGNMENT_LEFT
	# Full-width box like the caller-added Your
	# Scavenger row under it, not the shrink-end
	# header shape the rename branch leaves behind.
	(refs["button"] as Button).size_flags_horizontal = \
		Control.SIZE_FILL
	return refs

## Refresh from caller data. Buff lines name what is on
## you and what it does; empty reads plainly, no clutter.
static func update(refs: Dictionary,
		data: Dictionary) -> void:
	if refs.is_empty():
		return
	var title: Label = refs.get("title")
	var edit_row: Control = refs.get("edit_row")
	if title and str(data.get("name", "")) != "" \
			and not (edit_row and edit_row.visible):
		title.text = "🌾 " + str(data["name"])
	var calendar: Label = refs.get("calendar")
	if calendar:
		calendar.text = str(data.get("calendar", ""))
	var buffs: Label = refs.get("buffs")
	if buffs:
		var lines: Array = data.get("buffs", [])
		if lines.is_empty():
			buffs.text = "No battle buffs on you."
			buffs.add_theme_color_override("font_color",
				SAGE)
		else:
			var bits: Array[String] = []
			for line in lines:
				bits.append(str(line))
			buffs.text = "\n".join(bits)
			buffs.add_theme_color_override("font_color",
				BUFF)

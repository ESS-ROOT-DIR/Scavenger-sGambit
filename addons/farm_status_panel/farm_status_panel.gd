extends RefCounted
## Farm status panel toolkit (Micheal 2026-12-19).
## One nice panel, two homes: top-left on the farm with
## the need-to-know stuff, the buffs on you, and the
## back-to-home button; bottom-right on the hub under
## Play/Classes with the Farm button and the same live
## season / time / weather / mail / buffs, so the farm
## reads from the main page without going there.
##
## Data dict in, hooks out: the caller builds
## {calendar: String, buffs: Array[String]} and passes
## one Callable for the button. No autoload, no reach
## into game state. Install: one preload line.

const GOLD := Color(0.92, 0.72, 0.28)
const CREAM := Color(0.98, 0.94, 0.85)
const MUTED := Color(0.80, 0.76, 0.88)
const BUFF := Color(0.62, 0.95, 0.62)
const PANEL_BG := Color(0.05, 0.03, 0.12, 0.90)

static func _panel_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = PANEL_BG
	st.border_color = GOLD
	st.set_border_width_all(2)
	st.set_corner_radius_all(14)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 8
	st.shadow_offset = Vector2(0, 3)
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 12
	st.content_margin_bottom = 12
	return st

static func _label(text: String, size: int,
		color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

static func _button(text: String, height: float,
		on_pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", CREAM)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.14, 0.07, 0.28, 0.95)
	st.border_color = GOLD
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = 14
	st.content_margin_right = 14
	b.add_theme_stylebox_override("normal", st)
	var hover := st.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.24, 0.12, 0.42, 0.97)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	if on_pressed.is_valid():
		b.pressed.connect(on_pressed)
	return b

static func _divider() -> HSeparator:
	var d := HSeparator.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.85, 0.65, 0.2, 0.8)
	st.content_margin_top = 1
	st.content_margin_bottom = 1
	d.add_theme_stylebox_override("separator", st)
	return d

## Shared skeleton: title, calendar line, divider,
## buffs-on-you lines, optional message line, button.
## Returns refs {panel, calendar, buffs, message, button}.
static func _build(parent: Node, panel_name: String,
		title: String, button_text: String,
		button_height: float, with_message: bool,
		on_pressed: Callable) -> Dictionary:
	var panel := PanelContainer.new()
	panel.name = panel_name
	panel.add_theme_stylebox_override("panel", _panel_style())
	parent.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var head := _label(title, 24, GOLD)
	head.name = "FarmPanelTitle"
	col.add_child(head)
	var calendar := _label("", 18, CREAM)
	calendar.name = "FarmCalendarLabel"
	col.add_child(calendar)
	col.add_child(_divider())
	var buffs := _label("", 17, BUFF)
	buffs.name = "FarmBuffsLabel"
	col.add_child(buffs)
	var message: Label = null
	if with_message:
		message = _label("", 16, MUTED)
		message.name = "FarmMessageLabel"
		col.add_child(message)
	var button := _button(button_text, button_height,
		on_pressed)
	button.name = "FarmPanelButton"
	col.add_child(button)
	return {"panel": panel, "calendar": calendar,
		"buffs": buffs, "message": message,
		"button": button}

## Farm home: top-left, need-to-know + buffs + message
## + back to home menu. Caller anchors nothing; the
## panel owns its corner.
static func build_farm(parent: Node,
		on_home: Callable) -> Dictionary:
	var refs := _build(parent, "FarmStatusPanel",
		"🌾 Homestead Farm", "⌂ Back to Home Menu",
		46.0, true, on_home)
	var panel: PanelContainer = refs["panel"]
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 16
	panel.offset_top = 16
	panel.offset_right = 396
	panel.offset_bottom = 16
	panel.grow_vertical = Control.GROW_DIRECTION_END
	return refs

## Hub home: bottom-right justified under Play/Classes,
## right edge flush with them, Farm button inside.
static func build_hub(parent: Node,
		on_farm: Callable) -> Dictionary:
	var refs := _build(parent, "HubFarmPanel",
		"🌾 Homestead Farm", "Farm", 52.0, false, on_farm)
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
	return refs

## Refresh from caller data. Buff lines name what is on
## you and what it does; empty reads plainly, no clutter.
static func update(refs: Dictionary,
		data: Dictionary) -> void:
	if refs.is_empty():
		return
	var calendar: Label = refs.get("calendar")
	if calendar:
		calendar.text = str(data.get("calendar", ""))
	var buffs: Label = refs.get("buffs")
	if buffs:
		var lines: Array = data.get("buffs", [])
		if lines.is_empty():
			buffs.text = "No battle buffs on you."
			buffs.add_theme_color_override("font_color",
				MUTED)
		else:
			var bits: Array[String] = []
			for line in lines:
				bits.append(str(line))
			buffs.text = "\n".join(bits)
			buffs.add_theme_color_override("font_color",
				BUFF)

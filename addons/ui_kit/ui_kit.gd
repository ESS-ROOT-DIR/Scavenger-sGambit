class_name UiKit
extends RefCounted
## UI Kit: standardized buttons, panels, scrolling and the
## difficult stuff, automatic. Theme tokens + factories +
## auto-layout + fat-scrollbar scroll areas + focus chains +
## responsive safe-area scaling + declarative screens.
##
##   var kit = UiKit.new({"preset": "dark"})
##   var screen = kit.build_screen({
##       "type": "column", "children": [
##           {"type": "label", "text": "Settings", "size": "title"},
##           {"type": "toggle", "id": "music", "text": "Music"},
##           {"type": "slider", "id": "volume", "min": 0, "max": 1},
##           {"type": "button", "text": "Play", "variant": "primary",
##            "on_pressed": func(): start()}]})
##   kit.wire_focus(screen)
##
## What already existed and is NOT duplicated here: hotbar,
## HUD, menus, menu_stack navigation state, touch_controls
## gameplay buttons, panel_readability panel alpha rules,
## UiScale portrait/landscape factor. This kit is the missing
## layer under all of them: one theme, one factory set, one
## scroll behavior, one focus rule, so screens stop hand-rolling
## StyleBoxFlat blocks with slightly different radii forever.
##
## Accessibility is tokens, not afterthoughts: minimum 44px
## touch targets, text scale, reduced motion, high-contrast
## and colorblind-safe presets, contrast validation of the
## token pairs text actually sits on.

signal gallery_requested

const MIN_TOUCH := 44.0
const PRESETS := {
	"dark": {
		"bg": Color(0.05, 0.07, 0.10, 0.96),
		"surface": Color(0.10, 0.13, 0.18, 0.98),
		"surface_raised": Color(0.15, 0.19, 0.26, 1.0),
		"text": Color(0.94, 0.96, 0.98),
		"text_muted": Color(0.68, 0.74, 0.82),
		"accent": Color(0.21, 0.95, 0.85),
		"accent_text": Color(0.02, 0.10, 0.09),
		"danger": Color(0.76, 0.16, 0.18),
		"danger_text": Color(1, 1, 1),
		"success": Color(0.25, 0.80, 0.45),
		"warning": Color(1.0, 0.75, 0.35),
		"border": Color(0.30, 0.38, 0.48),
		"disabled": Color(0.35, 0.38, 0.42),
	},
	"light": {
		"bg": Color(0.96, 0.95, 0.92, 0.98),
		"surface": Color(1, 1, 1, 1),
		"surface_raised": Color(0.92, 0.92, 0.90, 1),
		"text": Color(0.08, 0.10, 0.13),
		"text_muted": Color(0.35, 0.40, 0.47),
		"accent": Color(0.0, 0.45, 0.42),
		"accent_text": Color(1, 1, 1),
		"danger": Color(0.75, 0.15, 0.18),
		"danger_text": Color(1, 1, 1),
		"success": Color(0.10, 0.55, 0.28),
		"warning": Color(0.72, 0.45, 0.0),
		"border": Color(0.70, 0.72, 0.75),
		"disabled": Color(0.62, 0.64, 0.67),
	},
	"high_contrast": {
		"bg": Color(0, 0, 0, 1),
		"surface": Color(0.05, 0.05, 0.05, 1),
		"surface_raised": Color(0.12, 0.12, 0.12, 1),
		"text": Color(1, 1, 1),
		"text_muted": Color(0.90, 0.90, 0.90),
		"accent": Color(1.0, 0.90, 0.0),
		"accent_text": Color(0, 0, 0),
		"danger": Color(1.0, 0.25, 0.25),
		"danger_text": Color(0, 0, 0),
		"success": Color(0.2, 1.0, 0.4),
		"warning": Color(1.0, 0.65, 0.0),
		"border": Color(1, 1, 1),
		"disabled": Color(0.55, 0.55, 0.55),
	},
	# Okabe-Ito inspired: distinguishable under common
	# color-vision deficiencies, no red/green-only signals.
	"colorblind": {
		"bg": Color(0.06, 0.08, 0.12, 0.97),
		"surface": Color(0.11, 0.14, 0.20, 1),
		"surface_raised": Color(0.16, 0.20, 0.28, 1),
		"text": Color(0.96, 0.97, 0.99),
		"text_muted": Color(0.72, 0.78, 0.86),
		"accent": Color(0.34, 0.71, 0.91),
		"accent_text": Color(0.02, 0.06, 0.10),
		"danger": Color(0.70, 0.28, 0.0),
		"danger_text": Color(1, 1, 1),
		"success": Color(0.0, 0.62, 0.45),
		"warning": Color(0.94, 0.89, 0.26),
		"border": Color(0.38, 0.46, 0.58),
		"disabled": Color(0.40, 0.43, 0.47),
	},
}
const DEFAULT_TOKENS := {
	"preset": "dark",
	"font_small": 14, "font_body": 17, "font_title": 26,
	"text_scale": 1.0,
	"space_xs": 4, "space_sm": 8, "space_md": 12, "space_lg": 20,
	"radius": 10, "radius_small": 6,
	"border_width": 1,
	"shadow_size": 6, "shadow_alpha": 0.35,
	"min_touch": MIN_TOUCH,
	"scrollbar_width": 18,
	"reduced_motion": false,
	"ui_scale": 1.0,
}

var tokens: Dictionary = {}


## Scroll area with the difficult parts handled: fat scrollbar,
## wheel, drag with momentum, edge-fade state, scroll-to-focused.
class KitScroll:
	extends ScrollContainer
	var velocity := 0.0
	var dragging := false
	var reduced_motion := false
	var edge_fade_top := 0.0
	var edge_fade_bottom := 0.0

	func _init() -> void:
		horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		follow_focus = true
		scroll_deadzone = 8

	func max_scroll() -> float:
		var bar := get_v_scroll_bar()
		return maxf(0.0, bar.max_value - bar.page) if bar else 0.0

	func apply_wheel(steps: float) -> float:
		velocity = 0.0
		scroll_vertical = int(clampf(
			scroll_vertical + steps * 72.0, 0.0, max_scroll()))
		_update_fades()
		return scroll_vertical

	func drag_by(delta_y: float, dt: float = 0.016) -> float:
		## Finger drag: content follows finger, velocity tracked
		## for momentum on release.
		dragging = true
		scroll_vertical = int(clampf(
			scroll_vertical - delta_y, 0.0, max_scroll()))
		if dt > 0.0:
			velocity = -delta_y / dt
		_update_fades()
		return scroll_vertical

	func release_drag() -> void:
		dragging = false
		if reduced_motion:
			velocity = 0.0

	func step_momentum(dt: float) -> float:
		## Pure state step, pinnable without frames. Friction
		## decays velocity; edges stop dead, no rubber-band lie.
		if dragging or reduced_motion or is_zero_approx(velocity):
			velocity = 0.0 if reduced_motion else velocity
			return scroll_vertical
		scroll_vertical = int(clampf(
			scroll_vertical + velocity * dt, 0.0, max_scroll()))
		velocity *= pow(0.02, dt) # ~98%/s decay
		if absf(velocity) < 8.0:
			velocity = 0.0
		if scroll_vertical <= 0 \
				or scroll_vertical >= int(max_scroll()):
			velocity = 0.0
		_update_fades()
		return scroll_vertical

	func _process(dt: float) -> void:
		if not dragging and not is_zero_approx(velocity):
			step_momentum(dt)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				apply_wheel(1.0)
				accept_event()
			elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
				apply_wheel(-1.0)
				accept_event()
		elif event is InputEventScreenDrag:
			drag_by(event.relative.y)
			accept_event()
		elif event is InputEventScreenTouch and not event.pressed:
			release_drag()

	func _update_fades() -> void:
		var max_s := max_scroll()
		edge_fade_top = clampf(scroll_vertical / 48.0, 0.0, 1.0) \
			if max_s > 0.0 else 0.0
		edge_fade_bottom = clampf(
			(max_s - scroll_vertical) / 48.0, 0.0, 1.0) \
			if max_s > 0.0 else 0.0

	func scroll_to_control(control: Control) -> float:
		## Target scroll that brings a child into view, computed
		## from positions so it is testable headless.
		if control == null:
			return scroll_vertical
		var y := control.position.y
		var h := control.size.y
		var view := size.y
		var target := float(scroll_vertical)
		if y < target:
			target = y
		elif y + h > target + view:
			target = y + h - view
		scroll_vertical = int(clampf(target, 0.0,
			maxf(max_scroll(), target)))
		_update_fades()
		return scroll_vertical


func _init(config: Dictionary = {}) -> void:
	tokens = DEFAULT_TOKENS.duplicate(true)
	var preset := str(config.get("preset", "dark"))
	apply_preset(preset)
	for k in config:
		if k != "preset":
			tokens[k] = config[k]


func apply_preset(preset: String) -> bool:
	if not PRESETS.has(preset):
		return false
	tokens["preset"] = preset
	for k in PRESETS[preset]:
		tokens[k] = PRESETS[preset][k]
	return true


func set_token(key: String, value: Variant) -> void:
	tokens[key] = value


func token(key: String) -> Variant:
	return tokens.get(key)


func color(key: String) -> Color:
	var v: Variant = tokens.get(key, Color.WHITE)
	return v if v is Color else Color.html(str(v))


func font_size(kind: String = "body") -> int:
	var base := int(tokens.get("font_" + kind,
		tokens.get("font_body", 17)))
	return int(round(base * float(tokens["text_scale"])
		* float(tokens["ui_scale"])))


func touch_height() -> float:
	return maxf(MIN_TOUCH, float(tokens["min_touch"])) \
		* float(tokens["ui_scale"])


# ------------------------------------------------------------------
# Styleboxes / theme application
# ------------------------------------------------------------------

func stylebox(bg: Color, radius: int = -1,
		border: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(
		int(tokens["radius"]) if radius < 0 else radius)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(int(tokens["border_width"]))
	s.shadow_color = Color(0, 0, 0, float(tokens["shadow_alpha"]))
	s.shadow_size = int(tokens["shadow_size"])
	s.shadow_offset = Vector2(0, 2)
	s.set_content_margin_all(int(tokens["space_md"]))
	return s


func _style_button(b: Button, variant: String) -> void:
	var bg: Color
	var fg: Color
	match variant:
		"primary":
			bg = color("accent")
			fg = color("accent_text")
		"danger":
			bg = color("danger")
			fg = color("danger_text")
		"ghost":
			bg = Color(0, 0, 0, 0)
			fg = color("accent")
		_:
			bg = color("surface_raised")
			fg = color("text")
	b.add_theme_stylebox_override("normal",
		stylebox(bg, -1, color("border") if variant == "ghost"
			else Color(0, 0, 0, 0)))
	b.add_theme_stylebox_override("hover",
		stylebox(bg.lightened(0.12)))
	b.add_theme_stylebox_override("pressed",
		stylebox(bg.darkened(0.15)))
	b.add_theme_stylebox_override("disabled",
		stylebox(color("disabled").darkened(0.3)))
	var focus := stylebox(Color(0, 0, 0, 0))
	focus.border_color = color("accent")
	focus.set_border_width_all(2)
	focus.shadow_size = 0
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_disabled_color",
		color("text_muted"))
	b.add_theme_color_override("font_focus_color", fg)
	b.add_theme_font_size_override("font_size", font_size("body"))


func apply_theme(root: Control) -> void:
	## Re-skin an existing tree from current tokens. Controls
	## remember their variant in metadata; plain Controls get
	## font/color only. This is how a preset switch re-skins a
	## live screen without rebuilding it.
	if root is Button:
		_style_button(root, str(root.get_meta("ui_variant",
			"default")))
	elif root is Label:
		root.add_theme_color_override("font_color",
			color("text_muted") if root.get_meta("ui_muted", false)
			else color("text"))
		root.add_theme_font_size_override("font_size",
			font_size(str(root.get_meta("ui_size", "body"))))
	elif root is PanelContainer:
		root.add_theme_stylebox_override("panel",
			stylebox(color("surface"), -1, color("border")))
	for child in root.get_children():
		if child is Control:
			apply_theme(child)


# ------------------------------------------------------------------
# Factories
# ------------------------------------------------------------------

func label(text: String, opts: Dictionary = {}) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_meta("ui_size", str(opts.get("size", "body")))
	l.set_meta("ui_muted", bool(opts.get("muted", false)))
	l.add_theme_color_override("font_color",
		color("text_muted") if bool(opts.get("muted", false))
		else color("text"))
	l.add_theme_font_size_override("font_size",
		font_size(str(opts.get("size", "body"))))
	if opts.has("align"):
		l.horizontal_alignment = int(opts["align"])
	return l


func button(text: String, opts: Dictionary = {}) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = touch_height()
	b.focus_mode = Control.FOCUS_ALL
	b.disabled = bool(opts.get("disabled", false))
	b.set_meta("ui_variant", str(opts.get("variant", "default")))
	if opts.has("tooltip"):
		b.tooltip_text = str(opts["tooltip"])
	if opts.has("id"):
		b.name = str(opts["id"])
	_style_button(b, str(opts.get("variant", "default")))
	if opts.get("on_pressed") is Callable:
		b.pressed.connect(opts["on_pressed"])
	return b


func icon_button(glyph: String, opts: Dictionary = {}) -> Button:
	var o := opts.duplicate()
	var b := button(glyph, o)
	b.custom_minimum_size = Vector2(touch_height(), touch_height())
	if not o.has("tooltip"):
		b.tooltip_text = str(o.get("label", glyph))
	return b


func toggle(text: String, opts: Dictionary = {}) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = bool(opts.get("value", false))
	c.custom_minimum_size.y = touch_height()
	c.focus_mode = Control.FOCUS_ALL
	c.disabled = bool(opts.get("disabled", false))
	if opts.has("id"):
		c.name = str(opts["id"])
	c.add_theme_color_override("font_color", color("text"))
	c.add_theme_font_size_override("font_size", font_size("body"))
	if opts.get("on_toggled") is Callable:
		c.toggled.connect(opts["on_toggled"])
	return c


func slider(opts: Dictionary = {}) -> HBoxContainer:
	## Slider + live value label, one row, touch-height.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",
		int(tokens["space_sm"]))
	if opts.has("label"):
		row.add_child(label(str(opts["label"])))
	var s := HSlider.new()
	s.name = str(opts.get("id", "slider"))
	s.min_value = float(opts.get("min", 0.0))
	s.max_value = float(opts.get("max", 1.0))
	s.step = float(opts.get("step", 0.01))
	s.value = float(opts.get("value", s.min_value))
	s.custom_minimum_size = Vector2(160, touch_height())
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_ALL
	row.add_child(s)
	var value_label := label(_format_value(s.value, opts),
		{"muted": true})
	row.add_child(value_label)
	s.value_changed.connect(func(v: float) -> void:
		value_label.text = _format_value(v, opts)
		if opts.get("on_changed") is Callable:
			opts["on_changed"].call(v))
	row.set_meta("slider", s)
	row.set_meta("value_label", value_label)
	return row


func _format_value(v: float, opts: Dictionary) -> String:
	var decimals := int(opts.get("decimals", 2))
	return "%.*f%s" % [decimals, v, str(opts.get("unit", ""))]


func dropdown(options: Array, opts: Dictionary = {}) -> OptionButton:
	var o := OptionButton.new()
	for option in options:
		o.add_item(str(option))
	o.selected = clampi(int(opts.get("selected", 0)), 0,
		maxi(0, options.size() - 1))
	o.custom_minimum_size.y = touch_height()
	o.focus_mode = Control.FOCUS_ALL
	if opts.has("id"):
		o.name = str(opts["id"])
	_style_button(o, "default")
	if opts.get("on_selected") is Callable:
		o.item_selected.connect(opts["on_selected"])
	return o


func text_field(opts: Dictionary = {}) -> LineEdit:
	var e := LineEdit.new()
	e.text = str(opts.get("value", ""))
	e.placeholder_text = str(opts.get("placeholder", ""))
	e.custom_minimum_size.y = touch_height()
	e.focus_mode = Control.FOCUS_ALL
	if opts.has("id"):
		e.name = str(opts["id"])
	e.add_theme_stylebox_override("normal",
		stylebox(color("surface"), int(tokens["radius_small"]),
			color("border")))
	e.add_theme_color_override("font_color", color("text"))
	e.add_theme_color_override("font_placeholder_color",
		color("text_muted"))
	e.add_theme_font_size_override("font_size", font_size("body"))
	if opts.get("on_submitted") is Callable:
		e.text_submitted.connect(opts["on_submitted"])
	return e


func progress(opts: Dictionary = {}) -> ProgressBar:
	var p := ProgressBar.new()
	p.min_value = float(opts.get("min", 0.0))
	p.max_value = float(opts.get("max", 1.0))
	p.value = float(opts.get("value", 0.0))
	p.show_percentage = bool(opts.get("show_percentage", false))
	p.custom_minimum_size.y = maxf(12.0, touch_height() * 0.4)
	p.add_theme_stylebox_override("background",
		stylebox(color("surface_raised"),
			int(tokens["radius_small"])))
	p.add_theme_stylebox_override("fill",
		stylebox(color(str(opts.get("color", "accent"))),
			int(tokens["radius_small"])))
	return p


func badge(text: String, opts: Dictionary = {}) -> Label:
	var l := label(text, {"size": "small"})
	l.add_theme_stylebox_override("normal",
		stylebox(color(str(opts.get("color", "accent"))),
			int(tokens["radius"])))
	l.add_theme_color_override("font_color",
		color("accent_text"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func panel(opts: Dictionary = {}) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",
		stylebox(color("surface"), -1, color("border")))
	if opts.has("id"):
		p.name = str(opts["id"])
	return p


func column(opts: Dictionary = {}) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",
		int(opts.get("separation", tokens["space_sm"])))
	return v


func row(opts: Dictionary = {}) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation",
		int(opts.get("separation", tokens["space_sm"])))
	return h


func grid(columns: int, opts: Dictionary = {}) -> GridContainer:
	var g := GridContainer.new()
	g.columns = maxi(1, columns)
	g.add_theme_constant_override("h_separation",
		int(opts.get("separation", tokens["space_sm"])))
	g.add_theme_constant_override("v_separation",
		int(opts.get("separation", tokens["space_sm"])))
	return g


func spacer(height: float = -1.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = float(tokens["space_md"]) \
		if height < 0.0 else height
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func tabs(pages: Dictionary, opts: Dictionary = {}) -> TabContainer:
	## pages: {tab_title: Control}
	var t := TabContainer.new()
	t.custom_minimum_size.y = touch_height() * 3.0
	for title in pages:
		var page: Control = pages[title]
		page.name = str(title)
		t.add_child(page)
	t.current_tab = clampi(int(opts.get("selected", 0)), 0,
		maxi(0, pages.size() - 1))
	return t


func scroll_area(content: Control = null,
		opts: Dictionary = {}) -> KitScroll:
	var s := KitScroll.new()
	s.reduced_motion = bool(tokens["reduced_motion"])
	s.custom_minimum_size = Vector2(
		float(opts.get("width", 0.0)),
		float(opts.get("height", 240.0)))
	var bar := s.get_v_scroll_bar()
	if bar != null:
		bar.custom_minimum_size.x = float(tokens["scrollbar_width"])
		bar.add_theme_stylebox_override("scroll",
			stylebox(color("surface"),
				int(tokens["radius_small"])))
		bar.add_theme_stylebox_override("grabber",
			stylebox(color("accent"),
				int(tokens["radius_small"])))
		bar.add_theme_stylebox_override("grabber_highlight",
			stylebox(color("accent").lightened(0.2),
				int(tokens["radius_small"])))
	if content != null:
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.add_child(content)
	return s


func modal(title: String, body: Control,
		opts: Dictionary = {}) -> PanelContainer:
	## Centered modal panel; caller adds it over a dim layer
	## (see dim_layer) and frees both on close.
	var p := panel(opts)
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.custom_minimum_size = Vector2(
		float(opts.get("width", 420.0)), 0)
	var box := column()
	p.add_child(box)
	box.add_child(label(title, {"size": "title"}))
	if body != null:
		box.add_child(body)
	var buttons := row()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	if opts.get("on_cancel") is Callable:
		buttons.add_child(button(str(opts.get("cancel_text",
			"Cancel")), {"variant": "ghost",
			"on_pressed": opts["on_cancel"]}))
	if opts.get("on_confirm") is Callable:
		buttons.add_child(button(str(opts.get("confirm_text",
			"Confirm")), {"variant": str(opts.get(
				"confirm_variant", "primary")),
			"on_pressed": opts["on_confirm"]}))
	if buttons.get_child_count() > 0:
		box.add_child(buttons)
	return p


func dim_layer(alpha: float = 0.55) -> ColorRect:
	var d := ColorRect.new()
	d.color = Color(0, 0, 0, alpha)
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	return d


func toast(text: String, opts: Dictionary = {}) -> PanelContainer:
	var p := panel(opts)
	p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	p.position = Vector2(-160, -90)
	p.custom_minimum_size = Vector2(320, touch_height())
	var l := label(text)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.set_meta("toast_text", text)
	return p


func show_toast(parent: Node, text: String,
		seconds: float = 2.5) -> PanelContainer:
	var t := toast(text)
	parent.add_child(t)
	if not bool(tokens["reduced_motion"]) and seconds > 0.0 \
			and parent.is_inside_tree():
		var timer := parent.get_tree().create_timer(seconds)
		timer.timeout.connect(func() -> void:
			if is_instance_valid(t):
				t.queue_free())
	return t


func tooltip(control: Control, text: String) -> Control:
	control.tooltip_text = text
	return control


# ------------------------------------------------------------------
# Responsive / safe area / focus
# ------------------------------------------------------------------

static func breakpoint_for(viewport: Vector2) -> String:
	if viewport.x < 600.0:
		return "compact"
	if viewport.x < 1100.0:
		return "regular"
	return "wide"


static func responsive_columns(viewport: Vector2,
		max_columns: int = 4) -> int:
	match breakpoint_for(viewport):
		"compact":
			return 1
		"regular":
			return mini(2, max_columns)
		_:
			return max_columns


func scale_for(viewport: Vector2) -> float:
	## Portrait phone 1x (UiScale rule), landscape/wide grows
	## gently, clamped so text never explodes or shrinks away.
	var base := 1.0
	if viewport.x > viewport.y:
		base = clampf(viewport.x / 900.0, 1.0, 1.6)
	return base * float(tokens["text_scale"])


static func safe_rect(viewport: Vector2,
		insets: Dictionary = {}) -> Rect2:
	var left := float(insets.get("left", 0.0))
	var top := float(insets.get("top", 0.0))
	var right := float(insets.get("right", 0.0))
	var bottom := float(insets.get("bottom", 0.0))
	return Rect2(left, top,
		maxf(0.0, viewport.x - left - right),
		maxf(0.0, viewport.y - top - bottom))


func focusable_controls(root: Control) -> Array:
	var out: Array = []
	_collect_focusable(root, out)
	return out


func _collect_focusable(node: Node, out: Array) -> void:
	if node is Control:
		var c := node as Control
		if c.focus_mode != Control.FOCUS_NONE and c.visible \
				and not (c is BaseButton and c.disabled):
			out.append(c)
	for child in node.get_children():
		_collect_focusable(child, out)


func wire_focus(root: Control, wrap: bool = true) -> Array:
	## Sequential focus neighbors in tree order: gamepad/keyboard
	## walk the screen top to bottom, wrapping at the ends.
	var controls := focusable_controls(root)
	for i in controls.size():
		var c: Control = controls[i]
		var prev: Control = controls[i - 1] if i > 0 \
			else (controls[-1] if wrap and controls.size() > 1
				else c)
		var next: Control = controls[i + 1] \
			if i < controls.size() - 1 \
			else (controls[0] if wrap and controls.size() > 1
				else c)
		c.focus_neighbor_top = c.get_path_to(prev)
		c.focus_neighbor_left = c.get_path_to(prev)
		c.focus_neighbor_bottom = c.get_path_to(next)
		c.focus_neighbor_right = c.get_path_to(next)
		c.focus_previous = c.get_path_to(prev)
		c.focus_next = c.get_path_to(next)
	return controls


func focus_first(root: Control) -> bool:
	var controls := focusable_controls(root)
	if controls.is_empty():
		return false
	(controls[0] as Control).grab_focus()
	return true


# ------------------------------------------------------------------
# Contrast validation (token pairs text actually sits on)
# ------------------------------------------------------------------

static func luminance(c: Color) -> float:
	var f := func(v: float) -> float:
		return v / 12.92 if v <= 0.03928 \
			else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) \
		+ 0.0722 * f.call(c.b)


static func contrast(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func validate_theme(min_ratio: float = 4.5) -> Dictionary:
	var pairs := [["text", "bg"], ["text", "surface"],
		["text", "surface_raised"], ["text_muted", "surface"],
		["accent_text", "accent"], ["danger_text", "danger"]]
	var issues: Array = []
	var ratios := {}
	for pair in pairs:
		var ratio := contrast(color(pair[0]), color(pair[1]))
		ratios["%s_on_%s" % [pair[0], pair[1]]] = ratio
		if ratio < min_ratio:
			issues.append({"code": "low_contrast",
				"pair": pair, "ratio": ratio,
				"message": "%s on %s is %.2f:1, needs %.2f:1"
					% [pair[0], pair[1], ratio, min_ratio]})
	if touch_height() < MIN_TOUCH:
		issues.append({"code": "touch_too_small",
			"message": "touch target below 44px"})
	return {"ok": issues.is_empty(), "issues": issues,
		"ratios": ratios, "preset": str(tokens["preset"])}


# ------------------------------------------------------------------
# Declarative screen builder + gallery
# ------------------------------------------------------------------

func build_screen(spec: Dictionary) -> Control:
	var type := str(spec.get("type", "column"))
	var control: Control
	match type:
		"label":
			control = label(str(spec.get("text", "")), spec)
		"button":
			control = button(str(spec.get("text", "Button")), spec)
		"icon_button":
			control = icon_button(str(spec.get("text", "?")), spec)
		"toggle":
			control = toggle(str(spec.get("text", "")), spec)
		"slider":
			control = slider(spec)
		"dropdown":
			control = dropdown(spec.get("options", []), spec)
		"text":
			control = text_field(spec)
		"progress":
			control = progress(spec)
		"badge":
			control = badge(str(spec.get("text", "")), spec)
		"spacer":
			control = spacer(float(spec.get("height", -1.0)))
		"row":
			control = row(spec)
		"grid":
			control = grid(int(spec.get("columns", 2)), spec)
		"panel":
			control = panel(spec)
			var inner := column(spec)
			control.add_child(inner)
			_add_children(inner, spec)
			return _finish(control, spec)
		"scroll":
			var inner := column(spec)
			_add_children(inner, spec)
			control = scroll_area(inner, spec)
			return _finish(control, spec)
		"tabs":
			var pages := {}
			for page_spec in spec.get("children", []):
				var page := build_screen(page_spec)
				pages[str(page_spec.get("title", "Tab"))] = page
			control = tabs(pages, spec)
			return _finish(control, spec)
		_: # column and anything unknown: safe container
			control = column(spec)
	_add_children(control, spec)
	return _finish(control, spec)


func _add_children(parent: Control, spec: Dictionary) -> void:
	for child_spec in spec.get("children", []):
		if child_spec is Dictionary:
			parent.add_child(build_screen(child_spec))


func _finish(control: Control, spec: Dictionary) -> Control:
	if spec.has("id"):
		control.name = str(spec["id"])
	if spec.has("tooltip"):
		control.tooltip_text = str(spec["tooltip"])
	if bool(spec.get("expand", false)):
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		control.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return control


func gallery_spec() -> Dictionary:
	## Preview/gallery screen data: every factory, one screen.
	return {"type": "scroll", "height": 640, "children": [
		{"type": "label", "text": "UI Kit Gallery",
			"size": "title"},
		{"type": "label", "text": "Theme: " + str(tokens["preset"]),
			"muted": true},
		{"type": "row", "children": [
			{"type": "button", "text": "Primary",
				"variant": "primary"},
			{"type": "button", "text": "Default"},
			{"type": "button", "text": "Ghost",
				"variant": "ghost"},
			{"type": "button", "text": "Danger",
				"variant": "danger"},
			{"type": "button", "text": "Disabled",
				"disabled": true},
			{"type": "icon_button", "text": "★",
				"tooltip": "Favorite"},
		]},
		{"type": "toggle", "id": "gallery_toggle",
			"text": "Toggle", "value": true},
		{"type": "slider", "id": "gallery_slider",
			"label": "Volume", "min": 0, "max": 1, "value": 0.7},
		{"type": "dropdown", "id": "gallery_dropdown",
			"options": ["Low", "Medium", "High", "Ultra"],
			"selected": 2},
		{"type": "text", "id": "gallery_text",
			"placeholder": "Type here..."},
		{"type": "progress", "value": 0.65},
		{"type": "row", "children": [
			{"type": "badge", "text": "NEW"},
			{"type": "badge", "text": "SALE", "color": "warning"},
		]},
		{"type": "panel", "children": [
			{"type": "label", "text": "Panel content"},
			{"type": "label", "text": "Muted secondary text",
				"muted": true},
		]},
	]}


func build_gallery() -> Control:
	var gallery := build_screen(gallery_spec())
	wire_focus(gallery)
	return gallery


# ------------------------------------------------------------------
# Duck-typed hookups
# ------------------------------------------------------------------

func attach_to_game_config(cfg: Variant) -> bool:
	if cfg == null or not cfg.has_method("define"):
		return false
	var ok := true
	ok = bool(cfg.define({
		"id": "ui_kit.preset", "type": "enum",
		"options": ["dark", "light", "high_contrast",
			"colorblind"],
		"default": str(tokens["preset"]),
		"label": "UI theme preset", "section": "Accessibility",
		"on_apply": func(v: Variant) -> void:
			apply_preset(str(v))})) and ok
	ok = bool(cfg.define({
		"id": "ui_kit.text_scale", "type": "float",
		"min": 0.8, "max": 1.6, "step": 0.05,
		"default": float(tokens["text_scale"]),
		"label": "Text scale", "section": "Accessibility",
		"on_apply": func(v: Variant) -> void:
			tokens["text_scale"] = float(v)})) and ok
	ok = bool(cfg.define({
		"id": "ui_kit.reduced_motion", "type": "bool",
		"default": bool(tokens["reduced_motion"]),
		"label": "Reduced motion", "section": "Accessibility",
		"on_apply": func(v: Variant) -> void:
			tokens["reduced_motion"] = bool(v)})) and ok
	return ok


func attach_to_dev_portal(portal: Variant) -> bool:
	if portal == null or not portal.has_method("register_action"):
		return false
	portal.register_action("ui_kit_gallery", "Open UI Kit Gallery",
		func() -> void: gallery_requested.emit(),
		{"section": "UI", "keywords": "ui theme gallery buttons"})
	portal.register_action("ui_kit_validate", "Validate UI Theme",
		func() -> void: print(validate_theme()),
		{"section": "UI", "keywords": "ui contrast theme"})
	return true

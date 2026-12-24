extends SceneTree
## Round one hundred fifty-seven (Micheal 2026-12-24):
## adoption slice four. Fat leaves first, ui_kit
## honesty, pause/panel fat bars. Settled neighbors
## pinned beside: pause entries exact, creator kit
## factories, panel geometry unchanged.

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	# --- fat_scrollbar leaf ---
	var leaf: Variant = load(
		"res://addons/fat_scrollbar/fat_scrollbar.gd")
	check("fat_scrollbar leaf in addons", leaf != null)
	check("game fat_scrollbar gone",
		not FileAccess.file_exists(
			"res://game/fat_scrollbar.gd"))
	if leaf != null:
		var scroll := ScrollContainer.new()
		root.add_child(scroll)
		var bar: VScrollBar = leaf.apply(scroll, 48.0, {
			"grabber": Color.RED, "corner": 4})
		check("leaf apply opts width and color",
			bar.custom_minimum_size.x == 48.0
			and bar.get_theme_stylebox("grabber").bg_color
				== Color.RED
			and bar.has_theme_stylebox_override(
				"grabber_pressed"))
		check("leaf null refusal",
			leaf.apply(null) == null
			and leaf.wrap(null, Control.new()) == false)
		var scroll2 := ScrollContainer.new()
		root.add_child(scroll2)
		var content := VBoxContainer.new()
		check("leaf wrap gutter reserved",
			leaf.wrap(scroll2, content) == true
			and scroll2.get_child(0) is MarginContainer
			and scroll2.get_child(0).get_theme_constant(
				"margin_right") == 56)
	# --- fat_slider opts ---
	var fat_slider: Variant = load(
		"res://addons/fat_slider/fat_slider.gd")
	var slider := HSlider.new()
	root.add_child(slider)
	var slider_args := 0
	for m in fat_slider.get_script_method_list():
		if str(m.get("name", "")) == "apply":
			slider_args = (m.get("args", []) as Array).size()
	if slider_args >= 3:
		fat_slider.apply(slider, 56.0, {"track": Color.BLUE})
	check("fat_slider opts track color",
		slider.get_theme_stylebox("slider").bg_color
			== Color.BLUE
		and slider.custom_minimum_size.y >= 56.0)
	check("fat_slider null refusal",
		slider_args >= 3
		and fat_slider.apply(null) == null)
	# --- ui_kit honesty ---
	var kit_script: Variant = load(
		"res://addons/ui_kit/ui_kit.gd")
	var kit: Variant = kit_script.new({"preset": "dark"})
	var host := VBoxContainer.new()
	root.add_child(host)
	var pages := {"One": Control.new(), "Two": Control.new()}
	var tabs: TabContainer = kit.tabs(pages)
	host.add_child(tabs)
	check("tabs 44px themed states",
		tabs.get_tab_bar().custom_minimum_size.y >= 44.0
		and tabs.has_theme_stylebox_override("tab_selected")
		and tabs.has_theme_stylebox_override("tab_disabled")
		and tabs.has_theme_color_override(
			"font_selected_color"))
	var toggle: CheckBox = kit.toggle("Music",
		{"disabled": true})
	host.add_child(toggle)
	check("toggle themed disabled honored",
		toggle.disabled
		and toggle.has_theme_stylebox_override("pressed")
		and toggle.has_theme_stylebox_override("focus"))
	var text: LineEdit = kit.text_field(
		{"disabled": true, "placeholder": "Name"})
	host.add_child(text)
	check("text field states disabled honored",
		not text.editable
		and text.has_theme_stylebox_override("focus")
		and text.has_theme_stylebox_override("read_only")
		and text.has_theme_color_override("caret_color"))
	var prog: ProgressBar = kit.progress(
		{"min": 10.0, "max": 0.0, "value": 5.0,
			"show_percentage": true})
	host.add_child(prog)
	check("progress themed range swapped",
		prog.min_value == 0.0 and prog.max_value == 10.0
		and prog.has_theme_stylebox_override("fill")
		and prog.has_theme_color_override("font_color"))
	var srow: HBoxContainer = kit.slider(
		{"min": 1.0, "max": 0.0, "step": -0.5,
			"disabled": true})
	host.add_child(srow)
	var inner_slider: HSlider = null
	for child in srow.get_children():
		if child is HSlider:
			inner_slider = child
	check("slider themed disabled range swapped",
		inner_slider != null and not inner_slider.editable
		and inner_slider.min_value == 0.0
		and inner_slider.max_value == 1.0
		and inner_slider.step == 0.5
		and inner_slider.has_theme_stylebox_override(
			"grabber_area"))
	var drop: OptionButton = kit.dropdown(["A", "B"],
		{"disabled": true})
	host.add_child(drop)
	check("dropdown popup themed disabled honored",
		drop.disabled
		and drop.get_popup().has_theme_stylebox_override(
			"panel")
		and drop.get_popup().has_theme_color_override(
			"font_hover_color"))
	var badge: Label = kit.badge("Danger",
		{"color": "danger"})
	host.add_child(badge)
	var badge_bg: Color = badge.get_theme_stylebox(
		"normal").bg_color
	var badge_font: Color = badge.get_theme_color(
		"font_color")
	check("badge contrast readable",
		kit.contrast(badge_font, badge_bg) >= 4.5,
		kit.contrast(badge_font, badge_bg))
	var scroll_area: Control = kit.scroll_area(
		kit.column(), {"height": 200.0})
	host.add_child(scroll_area)
	var area_bar: VScrollBar = (
		scroll_area as ScrollContainer).get_v_scroll_bar()
	check("kit scroll fat themed bar",
		area_bar.custom_minimum_size.x == 48.0
		and area_bar.has_theme_stylebox_override(
			"grabber_pressed"))
	# apply_theme reskins every factory kind.
	var before: Color = tabs.get_theme_stylebox(
		"tab_selected").bg_color
	kit.apply_preset("light")
	kit.apply_theme(host)
	check("apply_theme reskins tabs and badge",
		tabs.get_theme_stylebox("tab_selected").bg_color
			!= before
		and badge.get_theme_stylebox("normal").bg_color
			== kit.color("danger")
		and area_bar.get_theme_stylebox("grabber").bg_color
			== kit.color("accent"))
	# Focus skips hidden subtrees and read-only fields.
	var focus_host := VBoxContainer.new()
	root.add_child(focus_host)
	var hidden := VBoxContainer.new()
	hidden.visible = false
	var hidden_btn := Button.new()
	hidden_btn.focus_mode = Control.FOCUS_ALL
	hidden.add_child(hidden_btn)
	focus_host.add_child(hidden)
	var ro := LineEdit.new()
	ro.editable = false
	ro.focus_mode = Control.FOCUS_ALL
	focus_host.add_child(ro)
	var live_btn := Button.new()
	live_btn.focus_mode = Control.FOCUS_ALL
	focus_host.add_child(live_btn)
	var focusable: Array = kit.focusable_controls(focus_host)
	check("focus skips hidden and read-only",
		focusable.size() == 1
		and focusable[0] == live_btn, focusable.size())
	# Junk clamps.
	var junk: Variant = kit_script.new(
		{"preset": "dark", "ui_scale": -2.0,
			"text_scale": 0.0})
	check("touch floor 44 under junk scale",
		junk.touch_height() >= 44.0
		and junk.font_size() >= 1)
	check("dim alpha clamped",
		junk.dim_layer(2.0).color.a == 1.0
		and junk.dim_layer(-1.0).color.a == 0.0)
	check("responsive cap floored",
		kit_script.responsive_columns(
			Vector2(1600, 900), 0) >= 1)
	var safe: Rect2 = kit_script.safe_rect(
		Vector2(800, 600),
		{"left": -50.0, "top": 9999.0, "right": -5.0})
	check("safe rect stays in viewport",
		safe.position.x == 0.0 and safe.position.y <= 600.0
		and safe.size.x <= 800.0)
	var dup_screen: Control = kit.build_screen({
		"type": "tabs", "children": [
			{"type": "column", "title": "Same"},
			{"type": "column", "title": "Same"}]})
	check("duplicate tab titles keep both pages",
		dup_screen is TabContainer
		and (dup_screen as TabContainer).get_tab_count()
			== 2)
	check("no dev portal tail",
		not kit.has_method("attach_to_dev_portal"))
	# --- main panel bars: bag/craft/skills/shop/pause ---
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var panel_bar: VScrollBar = main._panel_scroll \
		.get_v_scroll_bar()
	check("main panel fat styled bar",
		panel_bar.custom_minimum_size.x == 48.0
		and panel_bar.has_theme_stylebox_override("grabber")
		and panel_bar.has_theme_stylebox_override(
			"grabber_pressed"))
	main._show_pause_panel()
	await process_frame
	var pause_texts: Array = []
	for child in main._panel_box.get_children():
		if child is Button:
			pause_texts.append((child as Button).text)
	check("pause entries exact",
		pause_texts == ["Resume", "Settings", "Main Menu"],
		pause_texts)
	for panel_id in ["bag", "craft", "skill", "use"]:
		main._open_panel(panel_id, panel_id)
		await process_frame
	check("panel ids reuse fat bar",
		main._panel_scroll.get_v_scroll_bar() == panel_bar
		and panel_bar.custom_minimum_size.x == 48.0)
	print("test_overnight_round157_1219: %d PASS, %d FAIL"
		% [passes, failures])
	quit(1 if failures > 0 else 0)

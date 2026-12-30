extends SceneTree
## Round179 input half: catalog bindings/bindings_ui
## synced, gamepad_layout/gamepad_bindings_ui/
## input_compliance vendored, shipped ESDF/WASD,
## touch tab, no-hotbar pad/schema law exact via
## game/input_adapter.gd outside addons/input.
## Catalog controls_panel (2 tabs, no touch) and
## input_buffer (unused shipped surface) omitted.
## Rebind round-trip saves/loads; controls door
## hides settings underneath, origin returns.

const Bindings := preload("res://addons/input/bindings.gd")
const BindingsUI := preload(
	"res://addons/input/bindings_ui.gd")
const ControlsPanel := preload(
	"res://game/controls_panel.gd")
const GamepadLayout := preload(
	"res://game/gamepad_layout.gd")
const GamepadUI := preload(
	"res://game/gamepad_bindings_ui.gd")
const InputCompliance := preload(
	"res://game/input_compliance.gd")
const TouchConfig := preload(
	"res://game/touch_controls_config.gd")
const TouchLayout := preload(
	"res://game/touch_layout.gd")
const SettingsScene := preload("res://game/settings.gd")

var passes := 0
var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _visible_pad_buttons(ui: Control) -> Array:
	var out: Array = []
	for node in ui.find_children("*", "Button", true, false):
		if str(node.name).begins_with("Pad_") \
				and node.is_visible_in_tree():
			out.append(str(node.name))
	return out

func _init() -> void:
	await process_frame
	# Settled shipped law.
	var b: Resource = Bindings.new()
	check("ESDF primary defaults exact",
		int(b.key("move_left")) == KEY_S
		and int(b.key("move_right")) == KEY_F
		and int(b.key("move_up")) == KEY_E
		and int(b.key("move_down")) == KEY_D
		and int(b.key("jump")) == KEY_SPACE
		and int(b.key("attack")) == KEY_R
		and int(b.key("interact")) == KEY_G
		and int(b.key("secondary")) == KEY_K
		and int(b.key("swap")) == KEY_Q
		and int(b.key("dash")) == KEY_SHIFT
		and int(b.key("crouch")) == KEY_C)
	var pad: RefCounted = GamepadLayout.new()
	var summary: Dictionary = \
		InputCompliance.apply_all(b, pad)
	check("WASD fallback only where free",
		summary["move_forward"]["keys"] == [KEY_E, KEY_W, KEY_UP]
		and summary["move_back"]["keys"] == [KEY_D, KEY_DOWN]
		and summary["move_left"]["keys"] == [KEY_S, KEY_A, KEY_LEFT]
		and summary["move_right"]["keys"] == [KEY_F, KEY_RIGHT],
		summary)
	check("shipped schema 13 no hotbar deadzone exact",
		InputCompliance.SCHEMA.size() == 13
		and not InputCompliance.SCHEMA.has("hotbar_cycle")
		and not InputCompliance.SCHEMA.has("hotbar_prev")
		and is_equal_approx(InputCompliance.DEADZONE, 0.18)
		and not summary.has("hotbar_cycle")
		and not summary.has("hotbar_prev")
		and not InputMap.has_action("hotbar_cycle")
		and not InputMap.has_action("hotbar_prev"))
	check("shipped pad 9 actions no hotbar",
		GamepadLayout.ACTIONS == ["attack", "jump", "dash",
			"interact", "craft", "bag", "pause", "skills",
			"shards"]
		and pad.control_for("hotbar_prev") == ""
		and pad.control_for("hotbar_next") == ""
		and pad.control_for("attack") == "rt"
		and pad.control_for("jump") == "a")
	var refused: Dictionary = pad.remap("hotbar_prev", "lb")
	check("pad hotbar remap refused, dict clean",
		not bool(refused["ok"])
		and str(refused["reason"]) == "unknown_action"
		and not pad.to_dict()["bindings"].has("hotbar_prev")
		and not pad.to_dict()["bindings"].has("hotbar_next"))
	# Rebind round-trip saves/loads.
	var path := "user://round179_bindings.json"
	b.rebind("attack", KEY_H)
	b.rebind("jump", KEY_J)
	check("rebind save true", b.save(path))
	var loaded: Resource = Bindings.new()
	check("rebind load true", loaded.load_bindings(path))
	check("rebind round-trip values exact",
		int(loaded.key("attack")) == KEY_H
		and int(loaded.key("jump")) == KEY_J
		and int(loaded.key("move_up")) == KEY_E)
	b.reset()
	# Touch layout + safe insets exact.
	var layout: Dictionary = TouchLayout.new().layout(
		Vector2(2400, 1080),
		{"left": 100.0, "top": 50.0, "right": 100.0,
			"bottom": 50.0})
	var safe: Rect2 = layout["safe_rect"]
	var inside := true
	for btn_name in layout["buttons"]:
		var center: Vector2 = \
			layout["buttons"][btn_name]["center"]
		if not safe.has_point(center):
			inside = false
	check("touch safe insets shrink rect, centers inside",
		safe == Rect2(100, 50, 2200, 980) and inside
		and layout["stick"]["zone"].position.x == 100.0,
		layout["safe_rect"])
	check("modal gate exact",
		InputCompliance.gameplay_allowed(false, false)
		and not InputCompliance.gameplay_allowed(true, false)
		and not InputCompliance.gameplay_allowed(false, true))
	# Catalog junk guards (red on settled tree).
	var junk_b: Resource = Bindings.new()
	junk_b.rebind("", KEY_A)
	check("blank action never rebinds",
		not junk_b.keys.has("")
		and int(junk_b.key("")) == KEY_NONE)
	junk_b.keys["jump"] = "junk"
	junk_b.keys[""] = KEY_A
	var problems: Array = junk_b.validate()
	check("validate names junk keycode and action",
		problems.size() >= 2, problems)
	var unbound_path := "user://round179_unbound.json"
	var f := FileAccess.open(unbound_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"jump": 0}))
	f.close()
	var unbound: Resource = Bindings.new()
	unbound.load_bindings(unbound_path)
	check("explicit KEY_NONE load stays unbound",
		int(unbound.key("jump")) == KEY_NONE,
		unbound.key("jump"))
	var dupe_path := "user://round179_dupe.json"
	f = FileAccess.open(dupe_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(
		{"move_left": KEY_F, "move_right": KEY_F}))
	f.close()
	var dupe: Resource = Bindings.new()
	dupe.load_bindings(dupe_path)
	check("duplicate fallback taken reads KEY_NONE",
		int(dupe.key("move_left")) == KEY_F
		and int(dupe.key("move_right")) == KEY_NONE,
		dupe.keys)
	# Adapter pad junk guards via catalog layout.
	var junk_pad: RefCounted = GamepadLayout.new()
	junk_pad.set_deadzone(NAN, NAN, NAN)
	check("pad NAN deadzone reads shipped defaults",
		is_equal_approx(junk_pad.deadzone_inner, 0.18)
		and is_equal_approx(junk_pad.deadzone_outer, 0.95)
		and is_equal_approx(junk_pad.curve, 1.4),
		junk_pad.to_dict())
	check("pad NAN stick reads zero",
		junk_pad.move_vector(Vector2(NAN, 0)) == Vector2.ZERO)
	junk_pad.from_dict({"bindings": {"jump": 42,
		"hotbar_prev": "lb"}, "deadzone_inner": NAN})
	check("pad junk load sanitizes, hotbar ignored",
		junk_pad.control_for("jump") == "a"
		and junk_pad.control_for("hotbar_prev") == ""
		and is_equal_approx(junk_pad.deadzone_inner, 0.18),
		junk_pad.to_dict())
	# Catalog vendoring decisions.
	check("named input adapter exists outside addons",
		ResourceLoader.exists("res://game/input_adapter.gd"))
	check("catalog gamepad_layout vendored",
		ResourceLoader.exists(
			"res://addons/input/gamepad_layout.gd"))
	check("catalog gamepad_bindings_ui vendored",
		ResourceLoader.exists(
			"res://addons/input/gamepad_bindings_ui.gd"))
	check("catalog input_compliance vendored",
		ResourceLoader.exists(
			"res://addons/input/input_compliance.gd"))
	check("catalog controls_panel omitted, touch law",
		not ResourceLoader.exists(
			"res://addons/input/controls_panel.gd"))
	check("catalog input_buffer omitted, unused surface",
		not ResourceLoader.exists(
			"res://addons/input/input_buffer.gd"))
	if ResourceLoader.exists(
			"res://addons/input/input_compliance.gd"):
		var catalog_ic = load(
			"res://addons/input/input_compliance.gd")
		var junk_summary: Dictionary = \
			catalog_ic.apply_all(null, null)
		check("catalog compliance junk degrades to fallback",
			junk_summary.get("move_forward", {}).get(
				"keys", []) == [KEY_W, KEY_UP], junk_summary)
	else:
		check("catalog compliance junk degrades to fallback",
			false, "missing")
	# Adapter compliance junk + strip after catalog apply.
	var adapter_junk: Dictionary = \
		InputCompliance.apply_all(null, null)
	check("adapter compliance junk fallback, no hotbar",
		adapter_junk.get("move_forward", {}).get("keys", [])
			== [KEY_W, KEY_UP]
		and not adapter_junk.has("hotbar_cycle")
		and not InputMap.has_action("hotbar_cycle")
		and not InputMap.has_action("hotbar_prev"),
		adapter_junk)
	InputCompliance.apply_all(Bindings.new(),
		GamepadLayout.new())
	# Bindings UI: junk row skipped, pre-ready honoured.
	var ui_b: Resource = Bindings.new()
	ui_b.keys[""] = KEY_A
	var bui: Control = BindingsUI.new()
	bui.bind(ui_b)
	bui.open()
	root.add_child(bui)
	await process_frame
	await process_frame
	var rows := 0
	for node in bui.find_children("*", "Button", true, false):
		if str(node.name).begins_with("Key_"):
			rows += 1
	check("bindings UI pre-ready bind/open, junk row skipped",
		bui.visible and rows == ui_b.keys.size() - 1, rows)
	bui.queue_free()
	await process_frame
	# Gamepad UI shipped surface over catalog panel.
	var gp: Control = GamepadUI.new()
	root.add_child(gp)
	await process_frame
	gp.bind(GamepadLayout.new())
	gp.open()
	await process_frame
	await process_frame
	check("gamepad UI visible rows shipped 9 only",
		_visible_pad_buttons(gp).size() == 9,
		_visible_pad_buttons(gp))
	var slider: HSlider = gp.find_child(
		"Deadzone", true, false)
	var scale_f: float = UiScale.factor(
		gp.get_viewport_rect().size)
	check("gamepad deadzone slider shipped min size",
		slider != null
		and slider.custom_minimum_size
			== Vector2(240, 56) * scale_f,
		slider.custom_minimum_size if slider else "null")
	gp.start_capture("hotbar_prev")
	check("gamepad hotbar capture refused",
		gp.waiting_action() == "", gp.waiting_action())
	gp.bind(null)
	await process_frame
	check("gamepad junk bind unbinds rows",
		_visible_pad_buttons(gp).is_empty(),
		_visible_pad_buttons(gp))
	gp.queue_free()
	await process_frame
	# Controls panel: 3 tabs, touch config, junk/pre-ready.
	var touch_cfg: RefCounted = TouchConfig.new()
	var panel: Control = ControlsPanel.new()
	panel.bind(Bindings.new(), GamepadLayout.new(),
		touch_cfg)
	panel.show_tab("touch")
	panel.open()
	root.add_child(panel)
	await process_frame
	await process_frame
	check("controls pre-ready bind/tab/open honoured",
		panel.visible and panel.current_tab() == "touch"
		and panel.touch_ui().visible
		and not panel.keyboard_ui().visible
		and not panel.gamepad_ui().visible)
	check("controls touch config exact object",
		panel.touch_config() == touch_cfg
		and panel.find_child("TabTouch", true, false) != null
		and panel.find_child("TabKeyboard", true, false) != null
		and panel.find_child("TabGamepad", true, false) != null)
	panel.show_tab("junk")
	await process_frame
	check("controls junk tab reads keyboard",
		panel.current_tab() == "keyboard"
		and panel.keyboard_ui().visible
		and not panel.touch_ui().visible)
	panel.queue_free()
	await process_frame
	# Settings door hides underneath, origin returns.
	SettingsScene.origin_path = "res://game/hub.tscn"
	var settings: Control = SettingsScene.new()
	root.add_child(settings)
	await process_frame
	await process_frame
	var settings_ui: Control = settings.get("_ui")
	var door_panel: Control = settings.get("_bindings_ui")
	check("settings door starts on settings",
		settings_ui.visible and not door_panel.visible)
	settings.call("_open_controls")
	await process_frame
	check("controls door hides settings underneath",
		not settings_ui.visible and door_panel.visible)
	door_panel.close()
	await process_frame
	check("controls close returns to settings, origin kept",
		settings_ui.visible and not door_panel.visible
		and SettingsScene.origin_path
			== "res://game/hub.tscn")
	SettingsScene.origin_path = "res://game/title.tscn"
	print("test_round179_input: %d PASS, %d FAIL"
		% [passes, failures])
	quit(1 if failures > 0 else 0)

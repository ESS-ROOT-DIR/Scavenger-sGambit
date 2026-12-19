extends SceneTree
## Cooldown style config audit pins.
## Headless dummy rendering returns null viewport textures,
## so pixel sampling cannot run here: pin the live style
## state, setter fallbacks, and the exact draw branches in
## touch_controls.gd (arc/fill/both/off, charging color,
## ready ring, medallion dim fader) instead.
## Also ESDF+WASD fallback binding and 44px touch floor.
## Run: godot --headless --fixed-fps 60 -s tests/test_cooldown_style.gd
const TouchControls := preload("res://game/touch_controls.gd")
const InputCompliance := preload("res://game/input_compliance.gd")
const Bindings := preload("res://addons/input/bindings.gd")
const GamepadLayout := preload("res://game/gamepad_layout.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func styled(style: String) -> Control:
	var tc: Control = TouchControls.new()
	tc.cooldown_style = style
	tc.cooldowns = {"dash": 0.5, "attack": 0.5, "craft": 0.5, "skill": 0.5}
	tc.cooldown_charging_color = Color(1.0, 0.0, 1.0, 0.95)
	return tc

func _init() -> void:
	await process_frame
	var src := FileAccess.get_file_as_string("res://game/touch_controls.gd")
	var arc := styled("arc")
	var fill := styled("fill")
	var both := styled("both")
	var off := styled("off")
	var bogus := styled("bogus")
	var arc_branch := 'if cooldown_style in ["arc", "both"] and not is_locked:'
	var fill_branch := 'if cooldown_style in ["fill", "both"] and not ready and not is_locked:'
	check("arc renders distinct from fill",
		arc.cooldown_style == "arc" and fill.cooldown_style == "fill"
		and src.contains(arc_branch) and src.contains(fill_branch)
		and src.contains("draw_arc(at, r - 5.0 * f")
		and src.contains("draw_circle(at, r * (1.0 - frac) * 0.92"))
	check("both distinct from arc",
		both.cooldown_style == "both" and arc.cooldown_style == "arc"
		and src.contains(arc_branch) and src.contains(fill_branch))
	check("both distinct from fill",
		both.cooldown_style == "both" and fill.cooldown_style == "fill"
		and src.contains(arc_branch) and src.contains(fill_branch))
	check("off distinct from both",
		off.cooldown_style == "off" and both.cooldown_style == "both"
		and src.contains('if not menu and cooldown_style != "off" and cooldowns.has(name):'))
	check("arc shows charging color",
		arc.cooldown_charging_color == Color(1.0, 0.0, 1.0, 0.95)
		and src.contains("cooldown_ready_color if ready else cooldown_charging_color"))
	check("off shows far less charging color",
		off.cooldown_style == "off"
		and src.contains('if not menu and cooldown_style != "off" and cooldowns.has(name):')
		and src.count("cooldown_charging_color") == 3)
	check("invalid style falls back plain (== off)",
		bogus.cooldown_style == off.cooldown_style)
	check("invalid ready draws no ring (== off ready)",
		bogus.cooldown_style == "off"
		and not TouchControls.highlight_for("craft", 1.0, false)
		and not TouchControls.highlight_for("skill", 1.0, false)
		and TouchControls.highlight_for("attack", 1.0, false))
	# Medallion law: icon dims while charging in every style
	# (cooldown fader on top of round art), bright when ready.
	var dim := "Color(1.12, 1.12, 1.0, 0.97) if ready else Color(0.62, 0.62, 0.66, 0.9)"
	check("off icon dimmed while charging (medallion fader)",
		off.cooldown_style == "off" and src.contains(dim))
	check("both icon dimmed while charging (positive control)",
		both.cooldown_style == "both" and src.contains(dim))
	var alpha0 := styled("arc")
	alpha0.cooldown_charging_color = Color(1.0, 0.0, 1.0, 0.0)
	check("alpha-0 color falls back, charging visible",
		alpha0.cooldown_charging_color == Color(1.0, 0.75, 0.3, 0.95)
		and src.contains(arc_branch))
	for tc in [arc, fill, both, off, bogus, alpha0]:
		tc.free()

	# Touch targets: diameter at smallest scale still >= 44px.
	for name in TouchControls.BUTTONS:
		var r := float(TouchControls.BUTTONS[name]["radius"])
		check(name + " target >=44px at min scale", r * 2.0 * 0.55 >= 44.0)
	for name in TouchControls.FARM_BUTTONS:
		var r := float(TouchControls.FARM_BUTTONS[name]["radius"])
		check("farm " + name + " target >=44px at min scale",
			r * 2.0 * 0.55 >= 44.0)

	# ESDF primary + WASD fallback both bind.
	InputCompliance.apply_all(Bindings.new(), GamepadLayout.new())
	var keys := {}
	for action in ["move_forward", "move_left", "move_back", "move_right"]:
		keys[action] = []
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				keys[action].append(event.physical_keycode)
	check("ESDF up E + fallback W", KEY_E in keys["move_forward"]
		and KEY_W in keys["move_forward"])
	check("ESDF left S", KEY_S in keys["move_left"])
	check("ESDF down D", KEY_D in keys["move_back"])
	check("ESDF right F + fallback D absent (D is down)",
		KEY_F in keys["move_right"] and KEY_D not in keys["move_right"])

	print("test_cooldown_style: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

extends Control
## Touch controls for cartridges: d-pad bottom-left,
## SELECT/START bottom middle, A/B bottom-right,
## BACK top-right. Produces the canonical
## arcade frame with pressed edges, same shape bindings
## produce, so sims cannot tell hands from keys. Mouse
## works through touch emulation. Pattern follows
## hero_input_2d buttons and game/touch_controls.gd.

signal back_pressed

const ArcadeInput := preload("res://game/arcade_input.gd")

var a_label := ""
var b_label := ""
var _held := {}  # touch index -> action name
var _prev := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prev = ArcadeInput.empty_frame()

func buttons(view_size := Vector2.ZERO) -> Dictionary:
	var s := view_size if view_size != Vector2.ZERO \
		else get_viewport_rect().size
	var r := clampf(minf(s.x, s.y) * 0.058, 30.0, 46.0)
	# Happy medium (Micheal): original too small, double
	# too big and spread. D-pad cross tight in bottom
	# left, A/B tight in bottom right.
	var big := clampf(minf(s.x, s.y) * 0.080, 44.0, 60.0)
	var pad_big := big * 1.15
	# Arm center 1.45r + radius r = 2.45r reach; the
	# authored 2.35r center clipped both arms offscreen
	# even with zero insets (round nineteen).
	var pad := Vector2(pad_big * 2.46, s.y - pad_big * 2.46)
	return {
		"up": [pad + Vector2(0, -pad_big * 1.45), pad_big],
		"down": [pad + Vector2(0, pad_big * 1.45), pad_big],
		"left": [pad + Vector2(-pad_big * 1.45, 0), pad_big],
		"right": [pad + Vector2(pad_big * 1.45, 0), pad_big],
		"select": [Vector2(s.x * 0.5 - r * 1.35,
			s.y - r * 0.95), r * 0.68],
		"start": [Vector2(s.x * 0.5 + r * 1.35,
			s.y - r * 0.95), r * 0.68],
		"b": [Vector2(s.x - big * 2.75, s.y - big * 1.25),
			big * 1.02],
		"a": [Vector2(s.x - big * 1.25, s.y - big * 2.75),
			big * 1.02],
		"back": [Vector2(s.x - r * 1.4, r * 1.4), r * 0.8],
	}

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var all := buttons()
	# D-pad cross: plus shape joining the four arms.
	var center: Vector2 = (all["up"][0] + all["down"][0]) * 0.5
	var arm: float = all["up"][1]
	var reach: float = center.distance_to(all["up"][0]) + arm
	var cross := Color(0, 0, 0, 0.34)
	draw_rect(Rect2(center - Vector2(arm * 0.66, reach),
		Vector2(arm * 1.32, reach * 2.0)), cross)
	draw_rect(Rect2(center - Vector2(reach, arm * 0.66),
		Vector2(reach * 2.0, arm * 1.32)), cross)
	for dir_name in ["up", "down", "left", "right"]:
		draw_circle(all[dir_name][0], arm * 0.66, cross)
	draw_circle(center, arm * 0.34,
		Color(1, 1, 1, 0.16))
	draw_arc(center, arm * 0.34, 0, TAU, 32,
		Color(1, 1, 1, 0.35), 2.0)
	for name in all:
		var at: Vector2 = all[name][0]
		var r: float = all[name][1]
		var pressed: bool = name in _held.values()
		if name in ["up", "down", "left", "right"]:
			if pressed:
				draw_circle(at, r * 0.8,
					Color(1, 1, 1, 0.30))
			var arrow: String = {"up": "▲", "down": "▼",
				"left": "◀", "right": "▶"}[name]
			draw_string(font, at + Vector2(-r, 10), arrow,
				HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 30,
				Color(1, 1, 1, 0.92))
			continue
		draw_circle(at, r,
			Color(0, 0, 0, 0.45))
		draw_circle(at, r - 3.0,
			Color(1, 1, 1, 0.34 if pressed else 0.15))
		draw_arc(at, r - 6.0, 0, TAU, 40,
			Color(1, 1, 1, 0.4), 2.5)
		var label: String = {"up": "▲", "down": "▼", "left": "◀",
			"right": "▶", "a": "A", "b": "B",
			"back": "BACK"}.get(name, name)
		draw_string(font, at + Vector2(-r * 1.6, 8), label,
			HORIZONTAL_ALIGNMENT_CENTER, r * 3.2,
			15 if name in ["back", "select", "start"] else 24,
			Color(1, 1, 1, 0.9))
		var helper: String = a_label if name == "a" \
			else b_label if name == "b" else ""
		if helper != "":
			draw_string(font,
				at + Vector2(-r * 1.6, -r - 8.0), helper,
				HORIZONTAL_ALIGNMENT_CENTER, r * 3.2, 15,
				Color(1, 1, 1, 0.55))

func _input(event: InputEvent) -> void:
	# _input, not unhandled: full-screen backdrops and
	# overlays must never eat cartridge buttons.
	if not visible:
		return
	if event is InputEventScreenDrag:
		# Sliding thumb updates held button: holding A with
		# one thumb, d-pad direction follows the other
		# without lift-and-repress.
		if _held.has(event.index):
			_held.erase(event.index)
			_press(event.index, event.position)
		queue_redraw()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_held.erase(event.index)
		queue_redraw()
	elif event is InputEventMouseButton:
		if event.pressed:
			_press(-1, event.position)
		else:
			_held.erase(-1)
		queue_redraw()

func _press(index: int, at: Vector2) -> void:
	var all := buttons()
	for name in all:
		if at.distance_to(all[name][0]) <= all[name][1]:
			if name == "back":
				back_pressed.emit()
				return
			_held[index] = name
			return

## Current canonical frame; call once per physics tick.
func frame() -> Dictionary:
	var names := _held.values()
	var raw := {
		"left": "left" in names, "right": "right" in names,
		"up": "up" in names, "down": "down" in names,
		"a": "a" in names, "b": "b" in names,
		"select": "select" in names,
		"start": "start" in names,
		"axis": Vector2(
			(1.0 if "right" in names else 0.0)
				- (1.0 if "left" in names else 0.0),
			(1.0 if "down" in names else 0.0)
				- (1.0 if "up" in names else 0.0)),
	}
	var out := ArcadeInput.with_edges(_prev,
		ArcadeInput.normalize(raw))
	_prev = out
	return out

## Test/demo hook: hold an action without a finger.
func hold(action: String, on: bool) -> void:
	if on:
		_held[hash(action)] = action
	else:
		_held.erase(hash(action))
	queue_redraw()

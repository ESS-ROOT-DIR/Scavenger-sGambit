extends Control
## Minimap: player white center-ish, rivals red, shrine gold, portal ring.
var main: Node

func _ready() -> void:
	custom_minimum_size = Vector2(150, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

var _t := 0.0
func _process(delta: float) -> void:
	_t += delta
	if _t > 0.25:
		_t = 0.0
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.35), false, 2.0)
	if main == null:
		return
	var scale_f := size.x / 120.0
	var center := size * 0.5
	draw_circle(center, 5.0, Color(1.0, 0.85, 0.3))
	for rival in main._rivals:
		if rival.alive and not bool(rival.get_meta("stealthed", false)):
			var p: Vector2 = center + Vector2(rival.global_position.x, rival.global_position.z) * scale_f
			draw_circle(p, 3.5, Color(1.0, 0.25, 0.25))
	for creature in main._creatures:
		if creature.alive and creature.kind == "beast":
			var p: Vector2 = center + Vector2(creature.global_position.x, creature.global_position.z) * scale_f
			draw_circle(p, 3.0, Color(1.0, 0.55, 0.2))
	var pp: Vector2 = center + Vector2(main._player.global_position.x, main._player.global_position.z) * scale_f
	draw_circle(pp, 4.5, Color.WHITE)

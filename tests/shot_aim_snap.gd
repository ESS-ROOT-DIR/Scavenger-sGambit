extends SceneTree
## Diagram shot: aim cones by device, drawn from AimSnap
## constants. Snap projectile 30 deg, snap melee 50 deg,
## mouse 4 deg, with a crossing target and its tiny lead.
##   xvfb-run godot --resolution 1280x720 -s tests/shot_aim_snap.gd
const AimSnap := preload("res://game/aim_snap.gd")

class Diagram:
	extends Control
	func _draw() -> void:
		var origin := Vector2(640, 640)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.09, 0.13))
		var cones := [
			[50.0, Color(0.3, 0.7, 1.0, 0.13), "touch/pad melee snap 50"],
			[30.0, Color(0.3, 1.0, 0.5, 0.16), "touch/pad projectile snap 30"],
			[4.0, Color(1.0, 0.8, 0.25, 0.45), "mouse tight cone 4"],
		]
		for cone in cones:
			var half := deg_to_rad(float(cone[0]))
			var pts := PackedVector2Array([origin])
			for i in 25:
				var a := -PI / 2.0 - half + 2.0 * half * float(i) / 24.0
				pts.append(origin + Vector2(cos(a), sin(a)) * 560.0)
			draw_colored_polygon(pts, cone[1])
		var font := get_theme_default_font()
		draw_circle(origin, 16, Color.WHITE)
		draw_string(font, origin + Vector2(-30, 44), "player",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
		# Crossing target inside snap cone, lead arrow ahead.
		var target := origin + Vector2(150, -380)
		draw_circle(target, 20, Color(1, 0.35, 0.3))
		draw_string(font, target + Vector2(-24, -30), "target",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
		var lead_end := target + Vector2(90, 0)
		draw_line(target, lead_end, Color(1, 0.8, 0.25), 5.0)
		draw_circle(lead_end, 8, Color(1, 0.8, 0.25))
		draw_string(font, lead_end + Vector2(14, 8), "tiny lead",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.8, 0.25))
		draw_line(origin, target + Vector2(45, 0), Color(1, 1, 1, 0.7), 2.0)
		var y := 48.0
		for cone in cones:
			draw_rect(Rect2(40, y - 20, 28, 20), cone[1])
			draw_string(font, Vector2(80, y), str(cone[2]),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
			y += 40.0
		draw_string(font, Vector2(40, y + 8),
			"mouse outside 4 deg: no snap, shot at exact click point",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.8, 0.25))

func _init() -> void:
	var diagram := Diagram.new()
	diagram.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(diagram)
	for i in 10:
		await process_frame
	var dir := OS.get_environment("SHOT_DIR")
	if dir.is_empty():
		dir = "res://docs/shots"
	var path := dir + "/aim_snap.png"
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)
	quit(0)

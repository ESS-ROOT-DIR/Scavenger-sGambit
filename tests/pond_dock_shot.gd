extends SceneTree
## Dock/pond eyes-on shot (Micheal 2026-12-19): dock
## restored, no fake pink bobber in the pond.
## xvfb-run godot --resolution 2400x1080 -s tests/pond_dock_shot.gd

func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 30:
		await process_frame
	var pier: Dictionary = farm.layout["pier"]
	var landing: Vector2 = pier["landing"]
	var dir: Vector2 = pier["dir"]
	var at: Vector2 = landing + dir * 1.5
	farm.player.position = Vector3(at.x, 0.5, at.y)
	farm.player.facing_yaw = atan2(-dir.x, -dir.y)
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/farm_dock_pond.png")
	print("DOCK SHOT saved ", img.get_size(),
		" deck=", farm.get_node_or_null("DockDeck") != null,
		" lily=", farm.pond_refs["root"].get_node_or_null(
			"LilyFlower") != null,
		" bobber_visible=", farm.bobber.visible)
	quit(0)

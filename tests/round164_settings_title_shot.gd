extends SceneTree
## Round one hundred sixty-four eyes: settings
## sliders + privacy row, title footer + Privacy
## panel, before and after the catalog sync.
## Zero drift is the pass.
## xvfb-run godot --resolution 2400x1080 -s
## tests/round164_settings_title_shot.gd
func _shot(path: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)

func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var settings: Node = load(
		"res://game/settings.tscn").instantiate()
	root.add_child(settings)
	await _shot(
		"res://docs/shots/round164_settings.png")
	# Scroll to the privacy row at the list bottom.
	var scrolls: Array = []
	_find_scrolls(settings, scrolls)
	for s in scrolls:
		s.scroll_vertical = int(s.get_v_scroll_bar() \
			.max_value)
	await _shot(
		"res://docs/shots/round164_settings_privacy.png")
	settings.queue_free()
	for i in 4:
		await process_frame
	var title: Node = load(
		"res://game/title.tscn").instantiate()
	root.add_child(title)
	await _shot("res://docs/shots/round164_title.png")
	title._show_compliance("Privacy")
	await _shot(
		"res://docs/shots/round164_title_privacy.png")
	quit(0)

func _find_scrolls(node: Node, out: Array) -> void:
	if node is ScrollContainer:
		out.append(node)
	for child in node.get_children():
		_find_scrolls(child, out)

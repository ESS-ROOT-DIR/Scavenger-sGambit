extends Control
func _ready() -> void:
	var art := TextureRect.new()
	art.texture = load("res://assets/title_art.png")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)
	var logo := Label.new()
	logo.text = "SCAVENGER'S GAMBIT"
	logo.add_theme_font_size_override("font_size", 64)
	logo.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	logo.position = Vector2(60, 50)
	add_child(logo)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-160, 80)
	box.size = Vector2(320, 260)
	add_child(box)
	for label in ["Continue", "New Game", "Settings", "Gem Store"]:
		var b := Button.new()
		b.text = label
		b.custom_minimum_size = Vector2(320, 56)
		b.pressed.connect(func() -> void:
			if label in ["Continue", "New Game"]:
				get_tree().change_scene_to_file("res://game/hub.tscn"))
		box.add_child(b)

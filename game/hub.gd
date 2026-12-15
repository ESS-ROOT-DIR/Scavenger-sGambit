extends Control
func _ready() -> void:
	var art := TextureRect.new()
	art.texture = load("res://assets/title_art.png")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)
	var head := Label.new()
	head.text = "HUB\nAvatar: Shield Bulwark   Level 1\nGoogle Play Level: -   Soul Shards: -\nFarm / Matches / Store / Collection"
	head.add_theme_font_size_override("font_size", 32)
	head.position = Vector2(40, 40)
	add_child(head)
	var box := VBoxContainer.new()
	box.position = Vector2(40, 220)
	add_child(box)
	for label in ["Play Matches", "Homestead Farm", "Gem Store", "Collection", "Main Menu"]:
		var b := Button.new()
		b.text = label
		b.custom_minimum_size = Vector2(360, 56)
		b.pressed.connect(func() -> void:
			if label == "Play Matches":
				get_tree().change_scene_to_file("res://game/main.tscn")
			elif label == "Main Menu":
				get_tree().change_scene_to_file("res://game/title.tscn"))
		box.add_child(b)

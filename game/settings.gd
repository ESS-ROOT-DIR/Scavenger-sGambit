extends Control
var quality := "ultra"
var haptics := true
var sfx := 1.0
func _ready() -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(40, 40)
	add_child(box)
	for label in ["Texture: ultra", "Haptics: on", "SFX: 100%", "Back"]:
		var b := Button.new()
		b.text = label
		b.custom_minimum_size = Vector2(360, 56)
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func() -> void:
			if label == "Back":
				get_tree().change_scene_to_file("res://game/hub.tscn")
			elif label.begins_with("Texture"):
				quality = "maximum" if quality == "ultra" else "ultra"
				b.text = "Texture: " + quality
			elif label.begins_with("Haptics"):
				haptics = not haptics
				b.text = "Haptics: " + ("on" if haptics else "off")
			elif label.begins_with("SFX"):
				sfx = 0.5 if sfx == 1.0 else 1.0
				b.text = "SFX: %d%%" % int(sfx * 100))
		box.add_child(b)

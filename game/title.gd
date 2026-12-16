extends Control
const Meta := preload("res://game/meta.gd")
func _ready() -> void:
	var art := TextureRect.new()
	art.texture = load("res://assets/title_art.png")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-160, -170)
	box.size = Vector2(320, 260)
	add_child(box)
	for label in ["Continue", "New Game", "Settings", "Gem Store"]:
		var b := Button.new()
		b.text = label
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.05, 0.03, 0.12, 0.82)
		st.border_color = Color(0.85, 0.65, 0.2, 0.9)
		st.set_border_width_all(2)
		st.set_corner_radius_all(10)
		b.add_theme_stylebox_override("normal", st)
		var pst2 := st.duplicate()
		pst2.bg_color = Color(0.30, 0.20, 0.45, 0.98)
		pst2.border_color = Color(1.0, 0.85, 0.3)
		pst2.set_border_width_all(4)
		b.add_theme_stylebox_override("pressed", pst2)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_stylebox_override("focus", st)
		b.add_theme_font_size_override("font_size", 24)
		b.custom_minimum_size = Vector2(320, 56)
		b.pressed.connect(func() -> void:
			if label == "Settings":
				get_tree().change_scene_to_file("res://game/settings.tscn")
			elif label == "Continue":
				get_tree().change_scene_to_file("res://game/hub.tscn")
			elif label == "New Game":
				_confirm_new_game())
		box.add_child(b)

func _confirm_new_game() -> void:
	var overlay := PanelContainer.new()
	overlay.set_anchors_preset(Control.PRESET_CENTER)
	overlay.position = Vector2(-260, -190)
	overlay.size = Vector2(520, 380)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.05, 0.16, 0.97)
	st.border_color = Color(0.9, 0.3, 0.3)
	st.set_border_width_all(3)
	st.set_corner_radius_all(16)
	overlay.add_theme_stylebox_override("panel", st)
	add_child(overlay)
	var box := VBoxContainer.new()
	overlay.add_child(box)
	var head := Label.new()
	head.text = "New Game?\n\nWipe EVERYTHING back to day 1:\nshards, relics, abilities, purchases,\nfarm, all of it.\n\nThis cannot be undone."
	head.add_theme_font_size_override("font_size", 26)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var yes := Button.new()
	yes.text = "Yes, wipe everything"
	yes.custom_minimum_size = Vector2(0, 64)
	yes.add_theme_font_size_override("font_size", 24)
	yes.pressed.connect(func() -> void:
		var meta = Meta.new()
		meta.load_meta()
		meta.wipe()
		get_tree().change_scene_to_file("res://game/hub.tscn"))
	box.add_child(yes)
	var no := Button.new()
	no.text = "No, keep my game"
	no.custom_minimum_size = Vector2(0, 64)
	no.add_theme_font_size_override("font_size", 24)
	no.pressed.connect(func() -> void: overlay.queue_free())
	box.add_child(no)

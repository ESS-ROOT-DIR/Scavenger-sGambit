extends Control
const SeasonClock := preload("res://game/season_clock.gd")
const Prestige := preload("res://game/prestige.gd")
const Meta := preload("res://game/meta.gd")
const SettingsRes := preload("res://addons/save/settings.gd")
const SettingsScene := preload("res://game/settings.gd")
func _ready() -> void:
	SettingsRes.load_and_apply()
	var music := AudioStreamPlayer.new()
	music.bus = "Music"
	add_child(music)
	if ResourceLoader.exists("res://assets/audio/SG_Main.mp3"):
		music.stream = load("res://assets/audio/SG_Main.mp3")
		music.play()
	var art := TextureRect.new()
	art.texture = load("res://assets/title_art.png")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)
	var head := Label.new()
	var meta = Meta.new()
	meta.load_meta()
	var unix := int(Time.get_unix_time_from_system())
	if meta.season_start_unix <= 0:
		meta.season_start_unix = unix
		meta.save_meta()
	SeasonClock.set_spring_start(meta.season_start_unix)
	var season := SeasonClock.at(unix)
	var wins := [0, 0, 0, 0]
	for key in meta.victories_by_difficulty:
		if int(key) >= 0 and int(key) < 4:
			wins[int(key)] = int(meta.victories_by_difficulty[key])
	var record := {"victories": meta.victories,
		"victories_by_difficulty": wins,
		"classes_won": meta.classes_won}
	var tier := Prestige.tier_of(record)
	head.text = "HUB\nSoul Shards: %d   Prestige: %s (tier %d)\nSeason: %s, %s - Act %d featured x1.5 shards\nFarm / Matches / Store / Collection" % [
		meta.shards, Prestige.title_of(tier) if tier > 0 else "none",
		tier, str(season.season).capitalize(), season.month_name,
		int(season.featured_act)]
	head.add_theme_font_size_override("font_size", 32)
	head.position = Vector2(40, 40)
	var panel := PanelContainer.new()
	panel.position = Vector2(30, 30)
	panel.size = Vector2(520, 150)
	var pst := StyleBoxFlat.new()
	pst.bg_color = Color(0.05, 0.03, 0.12, 0.82)
	pst.border_color = Color(0.85, 0.65, 0.2, 0.9)
	pst.set_border_width_all(2)
	pst.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", pst)
	add_child(panel)
	panel.add_child(head)
	var rivals := HBoxContainer.new()
	rivals.name = "RivalPanels"
	rivals.position = Vector2(40, 200)
	add_child(rivals)
	for rival_name in ["atlas", "artemis", "zephyr", "vulcan", "merlin", "vesta", "lilith"]:
		var portrait := TextureRect.new()
		portrait.custom_minimum_size = Vector2(64, 64)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var pp := "res://assets/icons/portrait_%s.png" % rival_name
		if ResourceLoader.exists(pp):
			portrait.texture = load(pp)
		rivals.add_child(portrait)
	var box := VBoxContainer.new()
	box.position = Vector2(40, 300)
	add_child(box)
	for label in ["Play Matches", "Homestead Farm", "Gem Store", "Collection", "Settings", "Back to Main Menu"]:
		var b := Button.new()
		b.text = label
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.05, 0.03, 0.12, 0.82)
		st.border_color = Color(0.85, 0.65, 0.2, 0.9)
		st.set_border_width_all(2)
		st.set_corner_radius_all(10)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_font_size_override("font_size", 24)
		b.custom_minimum_size = Vector2(360, 56)
		b.pressed.connect(func() -> void:
			if label == "Homestead Farm":
				get_tree().change_scene_to_file("res://game/farm.tscn")
			elif label == "Play Matches":
				get_tree().change_scene_to_file("res://game/matches.tscn")
			elif label == "Settings":
				SettingsScene.origin_path = "res://game/hub.tscn"
				get_tree().change_scene_to_file("res://game/settings.tscn")
			elif label == "Back to Main Menu":
				get_tree().change_scene_to_file("res://game/title.tscn"))
		box.add_child(b)

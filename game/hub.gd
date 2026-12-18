extends Control
## Hub main page. Top-left panel is the player profile card:
## Google Play hooks in here later (avatar, display name, sign-in
## state via set_google_play_profile), with Soul Shards, prestige,
## season and featured act under a gold divider. No Settings button
## on this page (settings lives on the title/home screen), no class
## portrait row.
const SeasonClock := preload("res://game/season_clock.gd")
const Prestige := preload("res://game/prestige.gd")
const Meta := preload("res://game/meta.gd")
const SettingsRes := preload("res://addons/save/settings.gd")

const GOLD := Color(0.92, 0.72, 0.28)
const GOLD_DIM := Color(0.85, 0.65, 0.2, 0.9)
const CREAM := Color(0.98, 0.94, 0.85)
const MUTED := Color(0.78, 0.74, 0.86)
const PURPLE := Color(0.72, 0.45, 1.0)
const PANEL_BG := Color(0.05, 0.03, 0.12, 0.88)

var _profile_name: Label
var _profile_state: Label
var _avatar_tex: TextureRect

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

	_build_profile_panel(meta, tier, season)
	_build_buttons()

## Google Play hook: call with the signed-in player's display name
## and avatar texture when Play Games sign-in lands. Until then the
## card shows the guest placeholder state.
func set_google_play_profile(display_name: String, signed_in: bool,
		avatar: Texture2D = null) -> void:
	if _profile_name:
		_profile_name.text = display_name if signed_in else "Guest Scavenger"
	if _profile_state:
		_profile_state.text = "Google Play · Signed in" if signed_in \
			else "Google Play · Not signed in"
	if avatar and _avatar_tex:
		_avatar_tex.texture = avatar

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

func _build_profile_panel(meta, tier: int, season: Dictionary) -> void:
	var wrap := Control.new()
	wrap.name = "ProfilePanel"
	wrap.position = Vector2(28, 28)
	wrap.size = Vector2(580, 198)
	add_child(wrap)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var pst := StyleBoxFlat.new()
	pst.bg_color = PANEL_BG
	pst.border_color = GOLD
	pst.set_border_width_all(3)
	pst.set_corner_radius_all(16)
	pst.shadow_color = Color(0, 0, 0, 0.55)
	pst.shadow_size = 10
	pst.shadow_offset = Vector2(0, 4)
	pst.content_margin_left = 20
	pst.content_margin_right = 20
	pst.content_margin_top = 16
	pst.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", pst)
	wrap.add_child(panel)

	# Corner rivets, same language as the unit frame.
	for corner in [Vector2(10, 10), Vector2(556, 10),
			Vector2(10, 174), Vector2(556, 174)]:
		var rivet := Panel.new()
		rivet.position = corner
		rivet.size = Vector2(14, 14)
		rivet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rst := StyleBoxFlat.new()
		rst.bg_color = GOLD
		rst.border_color = Color(0.45, 0.3, 0.08)
		rst.set_border_width_all(2)
		rst.set_corner_radius_all(7)
		rivet.add_theme_stylebox_override("panel", rst)
		wrap.add_child(rivet)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)

	# Profile row: gold-ring avatar, name, sign-in state.
	var profile := HBoxContainer.new()
	profile.add_theme_constant_override("separation", 16)
	col.add_child(profile)

	var ring := PanelContainer.new()
	ring.custom_minimum_size = Vector2(76, 76)
	ring.clip_contents = true
	var ring_st := StyleBoxFlat.new()
	ring_st.bg_color = Color(0.16, 0.08, 0.3, 0.95)
	ring_st.border_color = GOLD
	ring_st.set_border_width_all(3)
	ring_st.set_corner_radius_all(38)
	ring.add_theme_stylebox_override("panel", ring_st)
	profile.add_child(ring)
	_avatar_tex = TextureRect.new()
	_avatar_tex.name = "ProfileAvatar"
	_avatar_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_avatar_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/icons/soul_shard.png"):
		_avatar_tex.texture = load("res://assets/icons/soul_shard.png")
	ring.add_child(_avatar_tex)

	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 2)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	profile.add_child(names)
	_profile_name = _label("Guest Scavenger", 34, CREAM)
	_profile_name.name = "ProfileName"
	names.add_child(_profile_name)
	_profile_state = _label("Google Play · Not signed in", 19, MUTED)
	_profile_state.name = "ProfileSignIn"
	names.add_child(_profile_state)

	# Gold divider.
	var divider := HSeparator.new()
	var dst := StyleBoxFlat.new()
	dst.bg_color = GOLD_DIM
	dst.content_margin_top = 1
	dst.content_margin_bottom = 1
	divider.add_theme_stylebox_override("separator", dst)
	col.add_child(divider)

	# Currency + prestige row.
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 10)
	col.add_child(stats)
	var shard_icon := TextureRect.new()
	shard_icon.custom_minimum_size = Vector2(30, 30)
	shard_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shard_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/icons/soul_shard.png"):
		shard_icon.texture = load("res://assets/icons/soul_shard.png")
	stats.add_child(shard_icon)
	var shard_count := _label(str(meta.shards), 28, GOLD)
	shard_count.name = "ShardCount"
	stats.add_child(shard_count)
	stats.add_child(_label("Soul Shards", 20, MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(spacer)
	var prestige_text := "Prestige · %s" % Prestige.title_of(tier)
	if tier > 0:
		prestige_text += " · Tier %d" % tier
	var prestige := _label(prestige_text, 22, PURPLE)
	prestige.name = "PrestigeLabel"
	stats.add_child(prestige)

	# Season + featured row.
	var season_row := HBoxContainer.new()
	season_row.add_theme_constant_override("separation", 12)
	col.add_child(season_row)
	var season_label := _label("%s · %s" % [
		str(season.season).capitalize(), season.month_name], 20, CREAM)
	season_label.name = "SeasonLabel"
	season_row.add_child(season_label)
	var featured := _label("Act %d featured ×1.5 shards" % int(season.featured_act),
		20, GOLD)
	featured.name = "FeaturedLabel"
	season_row.add_child(featured)

func _build_buttons() -> void:
	# Buttons justified to the bottom-left, small enough to sit
	# between the left edge and the Scavenger's Gambit logo baked
	# into the title art. Anchored bottom so they stay justified
	# at any aspect.
	var box := VBoxContainer.new()
	box.name = "HubButtons"
	box.anchor_left = 0.0
	box.anchor_top = 1.0
	box.anchor_right = 0.0
	box.anchor_bottom = 1.0
	box.offset_left = 0
	box.offset_top = -254
	box.offset_right = 250
	box.offset_bottom = -20
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	for label in ["Play Matches", "Homestead Farm", "Gem Store",
			"Collection", "Back to Main Menu"]:
		var b := Button.new()
		b.text = label
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.05, 0.03, 0.12, 0.82)
		st.border_color = GOLD_DIM
		st.set_border_width_all(2)
		st.set_corner_radius_all(10)
		st.content_margin_left = 18
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_font_size_override("font_size", 20)
		b.custom_minimum_size = Vector2(250, 42)
		b.pressed.connect(func() -> void:
			if label == "Homestead Farm":
				get_tree().change_scene_to_file("res://game/farm.tscn")
			elif label == "Play Matches":
				get_tree().change_scene_to_file("res://game/matches.tscn")
			elif label == "Back to Main Menu":
				get_tree().change_scene_to_file("res://game/title.tscn"))
		box.add_child(b)

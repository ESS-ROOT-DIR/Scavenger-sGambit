extends Control
## Title, the first screen (Micheal 2026-12-20 09:39
## EST): vine+gem overlay border in the logo's style,
## menu centered inside it, Continue prominent, and a
## professional compliance footer (Privacy, Terms,
## Credits) inside the frame. First thing they see:
## sexy and professional.
const Meta := preload("res://game/meta.gd")
const SettingsRes := preload("res://addons/save/settings.gd")
const SettingsScene := preload("res://game/settings.gd")
const MusicLoop := preload("res://addons/music_loop/music_loop.gd")
const TitleBorder := preload(
	"res://addons/title_border/title_border.gd")
const ReleaseGate := preload(
	"res://addons/release_gate/release_gate.gd")
const PremiumCatalog := preload(
	"res://addons/premium_catalog/premium_catalog.gd")
## Round166: catalog premium kit instance, shipped
## slot prices/capacity defaults exact.
var _premium_catalog := PremiumCatalog.new()
const DevNews := preload(
	"res://addons/dev_news/dev_news.gd")

## Privacy contact (Micheal 2026-12-22). One address
## for the hosted policy draft, Play Console listing,
## and this overlay, so the three cannot drift. The
## catalog release_gate carries no game contact, so
## the shipped surface owns it (round164).
const PRIVACY_CONTACT := "littlextra.llc@gmail.com"

const COMPLIANCE := {
	"Privacy": "Privacy Policy\n\n"
		+ "Scavenger's Gambit collects nothing. There is "
		+ "no account, no advertising, no analytics, and "
		+ "no tracking, and this version does not connect "
		+ "to the internet.\n\nYour progress, settings, "
		+ "and character are saved only on this device, "
		+ "in the app's private storage, and are never "
		+ "sent anywhere. Uninstalling the game deletes "
		+ "that data. Starting a New Game wipes progress "
		+ "back to day one.\n\nIf a future version adds "
		+ "accounts, purchases, ads, or any data "
		+ "collection, this policy will be updated before "
		+ "that version is released.\n\nContact: "
		+ PRIVACY_CONTACT,
	"Terms": "Terms of Use\n\n"
		+ "Scavenger's Gambit is provided as-is for your "
		+ "personal, non-commercial play. Your progress "
		+ "lives on this device; back it up by keeping "
		+ "the app installed, because uninstalling "
		+ "deletes it.\n\nDo not redistribute, sell, or "
		+ "pass off the game, its art, or its music as "
		+ "your own. Purchases you paid for, where "
		+ "offered, are kept through a New Game wipe.\n\n"
		+ "Play fair, be kind to your rivals, and mind "
		+ "the nemesis.",
	# Dedication first (Micheal 2026-12-20), then
	# professional credits naming Micheal and Rook
	# (2026-12-22).
	"Credits": "Credits\n\n"
		+ "Scavenger's Gambit\n\n"
		+ "Dedicated to my son.\n\n"
		+ "Design and direction\n"
		+ "Micheal Langille\n\n"
		+ "Partner in crime\n"
		+ "Rook\n\n"
		+ "Engine: Godot\n\n"
		+ "For everyone who scavenges with us. "
		+ "Music is life.",
}


func _ready() -> void:
	SettingsRes.load_and_apply()  # boot: frame cap + volumes live
	MusicLoop.make(self, "res://assets/audio/SG_Home.mp3")
	var art := TextureRect.new()
	art.texture = load("res://assets/title_art.png")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)
	# Layout lives inside the border frame.
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 56)
	margin.add_theme_constant_override("margin_right", 56)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 44)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(center)
	var lift := Control.new()
	lift.custom_minimum_size = Vector2(0, 64)
	column.add_child(lift)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	# Continue prominent: bigger, gold-lit, purple depth
	# like the logo gems. The rest step back a size.
	var continue_button := _menu_button(
		"ContinueButton", "Continue", Vector2(340, 64), 28,
		Color(0.16, 0.07, 0.3, 0.92),
		Color(0.98, 0.8, 0.34, 1.0), 3)
	continue_button.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://game/hub.tscn"))
	box.add_child(continue_button)
	var new_button := _menu_button(
		"NewGameButton", "New Game", Vector2(300, 50), 23,
		Color(0.05, 0.03, 0.12, 0.85),
		Color(0.85, 0.65, 0.2, 0.9), 2)
	new_button.pressed.connect(_confirm_new_game)
	box.add_child(new_button)
	var settings_button := _menu_button(
		"SettingsButton", "Settings", Vector2(300, 50), 23,
		Color(0.05, 0.03, 0.12, 0.85),
		Color(0.85, 0.65, 0.2, 0.9), 2)
	settings_button.pressed.connect(func() -> void:
		SettingsScene.origin_path = "res://game/title.tscn"
		get_tree().change_scene_to_file(
			"res://game/settings.tscn"))
	box.add_child(settings_button)
	var registry := _premium_catalog.load_registry()
	var capacity := _premium_catalog.profile_capacity(int(registry["extra_slots"]))
	if capacity > 1:
		var profiles := HBoxContainer.new()
		profiles.name = "ProfileSlots"
		profiles.alignment = BoxContainer.ALIGNMENT_CENTER
		profiles.add_theme_constant_override("separation", 8)
		for slot in capacity:
			var active := slot == int(registry["active"])
			var profile_b := _menu_button("ProfileButton%d" % slot,
				"Profile %d%s" % [slot + 1, " ●" if active else ""],
				Vector2(150, 48), 20,
				Color(0.16, 0.07, 0.3, 0.95) if active else Color(0.05, 0.03, 0.12, 0.85),
				Color(0.98, 0.8, 0.34, 1.0) if active else Color(0.85, 0.65, 0.2, 0.9),
				3 if active else 2)
			var picked := slot
			profile_b.pressed.connect(func() -> void:
				var next := _premium_catalog.load_registry()
				next["active"] = picked
				_premium_catalog.save_registry(next)
				get_tree().reload_current_scene())
			profiles.add_child(profile_b)
		box.add_child(profiles)
	# Compliance footer, quiet and professional.
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_BEGIN
	footer.add_theme_constant_override("separation", 14)
	column.add_child(footer)
	for pair in [["PrivacyButton", "Privacy Policy", "Privacy"],
			["TermsButton", "Terms of Use", "Terms"],
			["CreditsButton", "Credits", "Credits"],
			["DevNewsButton", "Dev News", "DevNews"]]:
		var b := _footer_button(pair[0], pair[1])
		var key: String = pair[2]
		b.pressed.connect(func() -> void:
			_show_compliance(key))
		footer.add_child(b)
	# Border draws over art and layout edges, under any
	# overlay opened later. It eats no input.
	var border := TitleBorder.new()
	border.name = "TitleBorder"
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	border.offset_left = 0
	border.offset_top = 0
	border.offset_right = 0
	border.offset_bottom = 0
	add_child(border)
	# Build number, small white text bottom right
	# inside the frame (Micheal 2026-12-22). One
	# source: application/config/version.
	var build := Label.new()
	build.name = "BuildNumber"
	build.text = "Build " + _version()
	build.anchor_left = 1.0
	build.anchor_top = 1.0
	build.anchor_right = 1.0
	build.anchor_bottom = 1.0
	build.offset_left = -234
	build.offset_top = -60
	build.offset_right = -84
	build.offset_bottom = -34
	build.horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_RIGHT
	build.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build.add_theme_font_size_override("font_size", 15)
	build.add_theme_color_override("font_color",
		Color.WHITE)
	build.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.8))
	build.add_theme_constant_override("shadow_offset_x", 1)
	build.add_theme_constant_override("shadow_offset_y", 1)
	add_child(build)


func _version() -> String:
	return str(ProjectSettings.get_setting(
		"application/config/version", ""))


func _menu_button(node_name: String, label: String,
		min_size: Vector2, font_size: int, bg: Color,
		edge: Color, edge_width: int) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = label
	b.custom_minimum_size = min_size
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color",
		Color(1.0, 0.94, 0.8))
	b.add_theme_color_override("font_hover_color",
		Color(1.0, 0.98, 0.9))
	for state in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = bg.lightened(
			0.12 if state == "hover" else 0.0)
		st.border_color = edge
		st.set_border_width_all(edge_width)
		st.set_corner_radius_all(14)
		st.shadow_color = Color(0, 0, 0, 0.45)
		st.shadow_size = 6
		st.shadow_offset = Vector2(0, 3)
		b.add_theme_stylebox_override(state, st)
	return b


func _footer_button(node_name: String,
		label: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = label
	b.custom_minimum_size = Vector2(152, 44)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color",
		Color(0.92, 0.88, 0.76, 0.95))
	b.add_theme_color_override("font_hover_color",
		Color(1.0, 0.96, 0.85))
	for state in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.04, 0.03, 0.1,
			0.62 if state == "normal" else 0.8)
		st.border_color = Color(0.85, 0.65, 0.2, 0.55)
		st.set_border_width_all(1)
		st.set_corner_radius_all(10)
		b.add_theme_stylebox_override(state, st)
	return b


func _show_compliance(key: String) -> void:
	var old := find_child("ComplianceOverlay", true, false)
	if old != null:
		old.queue_free()
	var overlay := PanelContainer.new()
	overlay.name = "ComplianceOverlay"
	overlay.set_anchors_preset(Control.PRESET_CENTER)
	# Credits fit whole, no scroll (round 106 eyes):
	# dedication, both names, engine, and music close
	# visible at once. Privacy and Terms keep 500.
	var overlay_height := 630.0 if key == "Credits" \
		or key == "DevNews" else 500.0
	overlay.position = Vector2(-330,
		-overlay_height * 0.5)
	overlay.size = Vector2(660, overlay_height)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.04, 0.14, 0.98)
	st.border_color = Color(0.92, 0.72, 0.28)
	st.set_border_width_all(3)
	st.set_corner_radius_all(18)
	st.set_content_margin_all(28)
	overlay.add_theme_stylebox_override("panel", st)
	add_child(overlay)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	overlay.add_child(box)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = \
		ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var body := Label.new()
	body.name = "ComplianceBody"
	body.text = DevNews.text(_version()) \
		if key == "DevNews" else COMPLIANCE[key]
	if key == "Privacy":
		body.text += "\n\n" + ReleaseGate.privacy_summary()
	body.add_theme_font_size_override("font_size", 21)
	body.add_theme_color_override("font_color",
		Color(0.96, 0.93, 0.84))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if key == "Credits":
		body.horizontal_alignment = \
			HORIZONTAL_ALIGNMENT_CENTER
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	var close := _menu_button("ComplianceClose", "Close",
		Vector2(240, 56), 24, Color(0.16, 0.07, 0.3, 0.95),
		Color(0.98, 0.8, 0.34), 2)
	close.pressed.connect(func() -> void:
		overlay.queue_free())
	box.add_child(close)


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
	head.text = "New Game?\n\nWipe back to day 1:\nshards, relics, abilities, farm, all of it.\nPurchases you paid for are kept.\n\nThis cannot be undone."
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

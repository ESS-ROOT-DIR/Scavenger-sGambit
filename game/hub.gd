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
const TitleBorder := preload(
	"res://addons/title_border/title_border.gd")
const Vessel := preload("res://game/vessel.gd")
const RivalRoster := preload("res://game/rival_roster.gd")
const RivalCard := preload("res://game/rival_card.gd")
const RivalFarms := preload("res://game/rival_farms.gd")
const RivalFavor := preload("res://game/rival_favor.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const ClassStats := preload("res://game/class_stats.gd")
const MiniQuests := preload("res://game/mini_quests.gd")
const FatScrollbar := preload("res://addons/fat_scrollbar/fat_scrollbar.gd")
const ScoreboardToolkit := preload("res://addons/scoreboard_toolkit/scoreboard_toolkit.gd")
const ArchetypeUnlocks := preload("res://game/archetype_unlocks.gd")
const MusicLoop := preload("res://game/music_adapter.gd")
const ReleaseGate := preload(
	"res://addons/release_gate/release_gate.gd")
const Creator := preload(
	"res://addons/character_creator/character_creator.gd")
const FarmStatus := preload("res://game/farm_status.gd")
const FarmStatusPanel := preload(
	"res://game/farm_status_panel_adapter.gd")
const RelicSynergy := preload("res://game/relic_synergy.gd")
const GearAffixes := preload("res://game/gear_affixes.gd")
const EndlessGifts := preload("res://game/endless_gifts.gd")
const EconomyAdapter := preload(
	"res://game/economy_adapter.gd")

const GOLD := Color(0.92, 0.72, 0.28)
const GOLD_DIM := Color(0.85, 0.65, 0.2, 0.9)
const CREAM := Color(0.98, 0.94, 0.85)
const MUTED := Color(0.78, 0.74, 0.86)
const PURPLE := Color(0.72, 0.45, 1.0)
const PANEL_BG := Color(0.05, 0.03, 0.12, 0.88)

var _meta: RefCounted
var _shard_count_label: Label
var _gem_store: PanelContainer
var _gem_rewards_page: PanelContainer
var _gem_rewards_scroll: ScrollContainer
var _gem_store_status: Label
var _gem_rewards_status: Label
var _gem_ad_buttons := {}
## Every ad option on the Gem Store Rewards page, in order.
const GEM_REWARD_PLACEMENTS := ["gemstore_gold", "gemstore_gems",
	"gemstore_boost", "gemstore_fishing", "gemstore_meals"]
var _classes_panel: PanelContainer
var _rivals_panel: PanelContainer
var _rivals_status := ""
var _quests_panel: PanelContainer
var _quests_button: Button
var _rivals_button: Button
var _profile_name: Label
var _profile_state: Label
var _avatar_tex: TextureRect
var _face_viewport: SubViewport
var _farm_panel: Dictionary = {}
var _farm_tick := 0.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Back stack (round twenty-eight): creator,
		# then any open panel, then title.
		if _vessel_creator != null \
				and is_instance_valid(_vessel_creator):
			_close_vessel_creator()
			return
		for panel in [_classes_panel, _rivals_panel,
				_quests_panel, _gem_store,
				_gem_rewards_page]:
			if panel != null \
					and is_instance_valid(panel) \
					and panel.visible:
				panel.visible = false
				return
		get_tree().change_scene_to_file(
			"res://game/title.tscn")

func _ready() -> void:
	get_tree().quit_on_go_back = false
	get_viewport().size_changed.connect(func() -> void:
		_fit_classes_panel()
		_fit_rivals_panel())
	SettingsRes.load_and_apply()
	MusicLoop.make(self, "res://assets/audio/SG_Main.mp3")
	var art := TextureRect.new()
	art.texture = load("res://assets/title_art.png")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)

	var meta = Meta.new()
	meta.load_meta()
	_meta = meta
	var unix := int(Time.get_unix_time_from_system())
	if meta.season_start_unix <= 0:
		meta.season_start_unix = unix
		meta.save_meta()
	SeasonClock.set_spring_start(meta.season_start_unix)
	var season := SeasonClock.at(unix)
	var tier := Prestige.tier_of(meta.prestige_record())

	_build_profile_panel(meta, tier, season)
	_build_buttons()
	_refresh_farm_panel()

## Google Play hook: call with the signed-in player's display name
## and avatar texture when Play Games sign-in lands. Until then the
## card shows the guest placeholder state.
func set_google_play_profile(display_name: String, signed_in: bool,
		avatar: Texture2D = null) -> void:
	if _profile_name:
		_profile_name.text = display_name if signed_in else "Guest Scavenger"
	if _profile_state:
		_profile_state.text = _profile_state_text(signed_in)
	if avatar and _avatar_tex:
		_avatar_tex.texture = avatar

## Shipped profile line, byte-exact: the catalog
## gate takes caller texts so no game name bakes
## into the addon (round164 sync).
func _profile_state_text(signed_in: bool) -> String:
	return ReleaseGate.profile_state_text(
		signed_in, ReleaseGate.is_release_build(),
		ReleaseGate.SIGN_IN_WIRED,
		"Local scavenger · progress stays on this device",
		"Google Play · Signed in",
		"Google Play · Not signed in")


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
	wrap.position = Vector2(48, 48)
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
	ring.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
	# The player's current face from the character
	# creator (Micheal 2026-12-20 03:46): a live head
	# render of their vessel, default face until made.
	# The pencil beside it is the whole Your Scavenger
	# button, no big ugly button anywhere.
	var face_box := SubViewportContainer.new()
	face_box.name = "ProfileFace"
	face_box.custom_minimum_size = Vector2(76, 76)
	face_box.stretch = true
	face_box.clip_contents = true
	# Circular mask: the gold ring is round, the
	# viewport is square, shoulders must not square
	# off past the ring.
	var mask := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\n" \
		+ "void fragment() { vec4 c = texture(TEXTURE, UV);" \
		+ " float d = distance(UV, vec2(0.5));" \
		+ " c.a *= smoothstep(0.5, 0.47, d);" \
		+ " COLOR = c; }"
	mask.shader = sh
	face_box.material = mask
	face_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_child(face_box)
	_face_viewport = SubViewport.new()
	_face_viewport.size = Vector2i(152, 152)
	_face_viewport.transparent_bg = true
	# Own world: shared World3D put the portrait body at
	# origin inside the creator studio (phantom body,
	# Micheal 2026-12-20).
	_face_viewport.own_world_3d = true
	_face_viewport.render_target_update_mode = \
		SubViewport.UPDATE_ALWAYS
	face_box.add_child(_face_viewport)
	_build_face_portrait(meta)

	# Small edit icon next to the face portrait
	# (Micheal 2026-12-20): current or default face,
	# the pencil opens your scavenger to change it.
	var edit_b := Button.new()
	edit_b.name = "ProfileEditButton"
	edit_b.text = "✎"
	edit_b.tooltip_text = "Edit your scavenger"
	edit_b.custom_minimum_size = Vector2(44, 44)
	edit_b.size_flags_vertical = \
		Control.SIZE_SHRINK_CENTER
	edit_b.add_theme_font_size_override("font_size", 22)
	edit_b.add_theme_color_override("font_color", GOLD)
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.16, 0.08, 0.3, 0.95)
	est.border_color = GOLD
	est.set_border_width_all(2)
	est.set_corner_radius_all(22)
	edit_b.add_theme_stylebox_override("normal", est)
	var est_hover := est.duplicate() as StyleBoxFlat
	est_hover.bg_color = Color(0.26, 0.14, 0.44, 0.97)
	edit_b.add_theme_stylebox_override("hover", est_hover)
	edit_b.add_theme_stylebox_override("pressed", est_hover)
	edit_b.pressed.connect(func() -> void:
		_open_vessel_creator())
	profile.add_child(edit_b)

	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 2)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	profile.add_child(names)
	_profile_name = _label(Vessel.display_name(meta.vessel_data)
		if not meta.vessel_data.is_empty() else "Guest Scavenger",
		34, CREAM)
	_profile_name.name = "ProfileName"
	names.add_child(_profile_name)
	_profile_state = _label(
		_profile_state_text(false), 19, MUTED)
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
	_shard_count_label = shard_count
	stats.add_child(shard_count)
	stats.add_child(_label("Soul Shards", 20, MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(spacer)
	var prestige_text := "Prestige · %s" % Prestige.title_of(tier)
	if tier > 0:
		prestige_text += " · Tier %d" % tier
	var prestige := _label(prestige_text, 22,
		GOLD if bool(Prestige.perks_of(tier).get("title_glow", false))
		else PURPLE)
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

## Farm panel stays live on the main page: game clock,
## weather, mail, and buff clocks tick every second.
func _process(delta: float) -> void:
	_farm_tick += delta
	if _farm_tick >= 1.0:
		_farm_tick = 0.0
		# Week boundary while sitting in hub: shards and
		# rival state reset on time, not on relaunch.
		if _meta:
			_meta.apply_weekly_season()
		_refresh_farm_panel()

func _refresh_farm_panel() -> void:
	# Shard count rides the 1s tick: weekly reset,
	# quest claims, and ad extras used to leave the
	# displayed wallet stale (round twenty-three).
	if _meta and _shard_count_label:
		_shard_count_label.text = str(_meta.shards)
	if _meta and not _farm_panel.is_empty():
		FarmStatusPanel.update(_farm_panel,
			FarmStatus.data(_meta))

func _build_buttons() -> void:
	# Play / Classes stay up top (Micheal 2026-12-19);
	# Farm moves into its own live panel justified to
	# the bottom right under them. Secondary actions
	# stay bottom-left, clear of the logo.
	var primary_box := VBoxContainer.new()
	primary_box.name = "HubPrimaryButtons"
	primary_box.anchor_left = 1.0
	primary_box.anchor_top = 0.0
	primary_box.anchor_right = 1.0
	primary_box.anchor_bottom = 0.0
	primary_box.offset_left = -348
	primary_box.offset_top = 48
	primary_box.offset_right = -48
	primary_box.offset_bottom = 240
	primary_box.add_theme_constant_override("separation", 6)
	add_child(primary_box)
	var box := VBoxContainer.new()
	box.name = "HubButtons"
	box.anchor_left = 0.0
	box.anchor_top = 1.0
	box.anchor_right = 0.0
	box.anchor_bottom = 1.0
	box.offset_left = 48
	# Release builds hide the unwired cash/ad store (release
	# gate); the box shrinks so no dead gap hangs below.
	var store_visible := ReleaseGate.cash_store_visible_now() \
		or ReleaseGate.ad_rewards_visible_now(_meta.remove_ads)
	var secondary_count := 3 if store_visible else 2
	box.offset_top = -48 - (secondary_count * 48 \
		+ (secondary_count - 1) * 6)
	box.offset_right = 308
	box.offset_bottom = -48
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	for label in ["Play", "Classes", "Rivals",
			"Quests", "Gem Store",
			"Back to Main Menu"]:
		if label == "Gem Store" and not store_visible:
			continue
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
		var primary: bool = label in ["Play", "Classes", "Rivals"]
		b.add_theme_font_size_override("font_size",
			22 if primary else 20)
		# Lengths adjust, heights same per type
		# (Micheal 09:55). Play default popped longer.
		var lengths := {"Play": 300, "Classes": 250,
			"Rivals": 250, "Quests": 190,
			"Gem Store": 210, "Back to Main Menu": 260}
		b.custom_minimum_size = Vector2(
			int(lengths.get(label, 250)),
			56 if primary else 48)
		b.size_flags_horizontal = \
			Control.SIZE_SHRINK_END if primary \
			else Control.SIZE_SHRINK_BEGIN
		if primary:
			st.border_color = GOLD
			st.bg_color = Color(0.10, 0.05, 0.20, 0.90)
		if label == "Play":
			# Continue style: purple depth, bright
			# gold edge, popped shadow, default choice.
			st.bg_color = Color(0.30, 0.12, 0.52, 0.96)
			st.border_color = Color(1.0, 0.84, 0.35)
			st.set_border_width_all(3)
			st.shadow_color = Color(0, 0, 0, 0.55)
			st.shadow_size = 8
			st.shadow_offset = Vector2(0, 4)
			b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(func() -> void:
			if label == "Play":
				# Play is match selection, always
				# (Micheal 2026-12-20 04:12): a stale
				# death-return flag must never route
				# Play straight to class selection.
				if _meta.death_return:
					_meta.death_return = false
					_meta.save_meta()
				get_tree().change_scene_to_file("res://game/matches.tscn")
			elif label == "Classes":
				_toggle_classes()
			elif label == "Rivals":
				_toggle_rivals()
			elif label == "Quests":
				_toggle_quests()
			elif label == "Gem Store":
				_toggle_gem_store()
			elif label == "Back to Main Menu":
				get_tree().change_scene_to_file("res://game/title.tscn"))
		(primary_box if primary else box).add_child(b)
		if label == "Quests":
			_quests_button = b
		if label == "Rivals":
			_rivals_button = b
	_refresh_quests_button()
	_refresh_hub_buttons()
	# Live farm panel bottom-right under Play/Classes:
	# season, game time, weather, mail, buffs on you,
	# and the Farm button itself (Micheal 2026-12-19).
	_farm_panel = FarmStatusPanel.build_hub(self,
		func() -> void: get_tree().change_scene_to_file(
			"res://game/farm.tscn"),
		func(new_name: String) -> void:
			_meta.set_farm_name(new_name)
			_refresh_farm_panel())
	# Guy + editor live in the Google Play profile
	# card, perfect there (Micheal 2026-12-20 10:12
	# EST); no duplicate in the farm panel.
	# Meld inside vine gem border (Micheal 09:55):
	# farm panel inset, border over art edges.
	var fp: PanelContainer = _farm_panel["panel"]
	fp.offset_left = -380
	fp.offset_right = -48
	fp.offset_bottom = -48
	var border := TitleBorder.new()
	border.name = "HubBorder"
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	border.offset_left = 0
	border.offset_top = 0
	border.offset_right = 0
	border.offset_bottom = 0
	add_child(border)


## Classes (Micheal 2026-12-18): stats per class,
## damage / healing / kills / deaths, relic equipped (the
## prestige kept relic for that character). Sexy cards,
## portrait, gold on purple, no zero-clutter rows: a class
## never played reads plainly as untouched. Cards are not
## visible until the class is owned.
func _relic_title(relic_id: String) -> String:
	var path := "res://data/relics/%s.tres" % relic_id
	if ResourceLoader.exists(path):
		var relic: Resource = load(path)
		if relic != null and str(relic.get("title")) != "":
			return str(relic.get("title"))
	return relic_id.replace("_", " ").capitalize()

func _toggle_classes() -> void:
	if _classes_panel and is_instance_valid(_classes_panel):
		_classes_panel.visible = not _classes_panel.visible
		if _classes_panel.visible:
			_close_other_hub_panels(_classes_panel)
			move_child(_classes_panel, get_child_count() - 1)
			_fit_classes_panel()
			_refresh_classes()
		return
	_classes_panel = PanelContainer.new()
	_classes_panel.name = "ClassesPanel"
	_classes_panel.set_anchors_preset(Control.PRESET_CENTER)
	_fit_classes_panel()
	var pst := StyleBoxFlat.new()
	pst.bg_color = Color(0.07, 0.04, 0.16, 0.97)
	pst.border_color = GOLD
	pst.set_border_width_all(3)
	pst.set_corner_radius_all(18)
	pst.set_content_margin_all(22)
	pst.shadow_color = Color(0, 0, 0, 0.6)
	pst.shadow_size = 12
	_classes_panel.add_theme_stylebox_override("panel", pst)
	add_child(_classes_panel)
	_close_other_hub_panels(_classes_panel)
	_refresh_classes()

## Classes panel fully on screen (Micheal 2026-12-20):
## clamp to the viewport with a safe margin whatever
## the phone aspect; content scrolls inside.
func _fit_panel(panel: PanelContainer) -> void:
	if panel == null:
		return
	# Full-rect anchors with centered margins: content
	# minimum size can never push the panel off the
	# right edge the way center anchors plus offsets did
	# when card labels forced a wider minimum (round 35).
	var vp := get_viewport().get_visible_rect().size
	var w := minf(1080.0, maxf(vp.x - 32.0, 280.0))
	var h := minf(690.0, maxf(vp.y - 32.0, 280.0))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = (vp.x - w) * 0.5
	panel.offset_right = -(vp.x - w) * 0.5
	panel.offset_top = (vp.y - h) * 0.5
	panel.offset_bottom = -(vp.y - h) * 0.5
	panel.clip_contents = true

func _fit_classes_panel() -> void:
	_fit_panel(_classes_panel)

func _refresh_classes() -> void:
	if _classes_panel == null:
		return
	for child in _classes_panel.get_children():
		_classes_panel.remove_child(child)
		child.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_classes_panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	head.add_child(_label("◆ Classes", 36, GOLD))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(_label("Relic equipped", 17, MUTED))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = \
		ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var grid := GridContainer.new()
	var vp_w := get_viewport().get_visible_rect().size.x
	grid.columns = 3 if vp_w >= 1050.0 else \
		(2 if vp_w >= 700.0 else 1)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.custom_minimum_size.x = minf(1080.0, vp_w - 32.0) - 120.0
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	FatScrollbar.wrap(scroll, grid)
	var owned := _owned_class_ids()
	for entry in RivalRoster.ENTRIES:
		if str(entry["archetype"]) in owned:
			grid.add_child(_class_card(entry))
	var close_b := Button.new()
	close_b.name = "ClassesClose"
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(0, 48)
	_style_store_button(close_b)
	close_b.pressed.connect(func() -> void:
		_classes_panel.visible = false)
	col.add_child(close_b)

## Rivals (Micheal 2026-12-20 04:27): button under
## Classes, active rivals and their stats in
## meta.rival_state. Table cards, farm stock useful:
## share, trade, or raid once per rival per real day.
## Prestige lock landed 2026-12-22 on his word:
## lock icon and gate panel until the Nightmare
## Nemesis win. Person name headline, no class
## names.
## Hub button locks (Micheal 2026-12-22 18:52
## EST, correcting round 139): Quests AND
## Rivals both locked until prestige, painted
## gold padlock medallion (same lock.png as
## the difficulty buttons), no emoji. Locks
## come off at prestige; plain labels after.
func _prestige_locked() -> bool:
	# First prestige gate exact: the Nightmare
	# Nemesis kill, not tier arithmetic.
	return _meta.nightmare_nemesis_wins < 1

func _set_button_lock(b: Button, locked: bool) -> void:
	if b == null:
		return
	var old := b.get_node_or_null("LockIcon")
	if old:
		b.remove_child(old)
		old.queue_free()
	if not locked:
		return
	var lock := TextureRect.new()
	lock.name = "LockIcon"
	lock.texture = load("res://assets/icons/lock.png")
	lock.custom_minimum_size = Vector2(36, 36)
	lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock.stretch_mode = \
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	lock.position = Vector2(-44, -18)
	lock.size = Vector2(36, 36)
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(lock)

func _refresh_hub_buttons() -> void:
	var locked := _prestige_locked()
	if _quests_button:
		_quests_button.text = "Quests"
		_set_button_lock(_quests_button, locked)
	if _rivals_button:
		_rivals_button.text = "Rivals"
		_set_button_lock(_rivals_button, locked)
	_refresh_quests_button()

## Shared prestige gate panel body: painted
## lock, title, plain reason, Close. No rows
## or cards leak behind it.
func _fill_locked_panel(panel: PanelContainer,
		title: String, body: String,
		close_name: String) -> void:
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)
	var lock := TextureRect.new()
	lock.name = "LockIcon"
	lock.texture = load("res://assets/icons/lock.png")
	lock.custom_minimum_size = Vector2(48, 48)
	lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock.stretch_mode = \
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(lock)
	head.add_child(_label(title, 36, GOLD))
	var gate := _label(body, 20, CREAM)
	gate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gate.custom_minimum_size = Vector2(560, 0)
	col.add_child(gate)
	var close_b := Button.new()
	close_b.name = close_name
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(0, 48)
	_style_store_button(close_b)
	close_b.pressed.connect(func() -> void:
		panel.visible = false)
	col.add_child(close_b)

func _rivals_locked() -> bool:
	return _prestige_locked()

func _quests_locked() -> bool:
	return _prestige_locked()

func _toggle_rivals() -> void:
	if _rivals_panel and is_instance_valid(_rivals_panel):
		_rivals_panel.visible = not _rivals_panel.visible
		if _rivals_panel.visible:
			_close_other_hub_panels(_rivals_panel)
			move_child(_rivals_panel, get_child_count() - 1)
			_fit_rivals_panel()
			_refresh_rivals()
		return
	_rivals_panel = PanelContainer.new()
	_rivals_panel.name = "RivalsPanel"
	_rivals_panel.set_anchors_preset(Control.PRESET_CENTER)
	_fit_rivals_panel()
	var pst := StyleBoxFlat.new()
	pst.bg_color = Color(0.07, 0.04, 0.16, 0.97)
	pst.border_color = GOLD
	pst.set_border_width_all(3)
	pst.set_corner_radius_all(18)
	pst.set_content_margin_all(22)
	pst.shadow_color = Color(0, 0, 0, 0.6)
	pst.shadow_size = 12
	_rivals_panel.add_theme_stylebox_override("panel", pst)
	add_child(_rivals_panel)
	_close_other_hub_panels(_rivals_panel)
	_refresh_rivals()

func _fit_rivals_panel() -> void:
	_fit_panel(_rivals_panel)

func _visit_day_now() -> int:
	return RivalFarms.visit_day(
		int(Time.get_unix_time_from_system()))

func _farm_day_now() -> int:
	var now := int(Time.get_unix_time_from_system())
	var start := int(_meta.season_start_unix)
	if start <= 0:
		start = now
	return FarmWeather.day_index(
		FarmWeather.game_unix(now, start))

func _refresh_rivals() -> void:
	if _rivals_panel == null:
		return
	if _rivals_locked():
		_fill_locked_panel(_rivals_panel, "Rivals",
			"Prestige locked. Beat the Nightmare Nemesis to prestige and open the rival roster: friendships, gifts, trade, and raids.",
			"RivalsClose")
		return
	_meta.apply_weekly_season()
	if _meta.rival_state.is_empty():
		_meta.ensure_rivals()
	RivalFarms.accrue(_meta.rival_state,
		int(_meta.world_seed), _farm_day_now())
	_meta.save_meta()
	for child in _rivals_panel.get_children():
		_rivals_panel.remove_child(child)
		child.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_rivals_panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	head.add_child(_label("◆ Rivals", 36, GOLD))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(_label("Farm stock grows daily", 17, MUTED))
	var gift_bits: Array[String] = []
	for gift_id in EndlessGifts.ORDER:
		gift_bits.append("%s x%d" % [
			EndlessGifts.title_of(gift_id),
			int(_meta.gift_stock.get(gift_id, 0))])
	var favor := "Choose this week's friend"
	if str(_meta.weekly_friend.get("week", "")) \
			== _meta.season_week \
			and str(_meta.weekly_friend.get("name", "")) != "":
		favor = "Weekly friend: %s" % str(
			_meta.weekly_friend["name"])
	var sub_label := _label(
		"Heart gifts: %s · %s%s" % [
			" · ".join(gift_bits), favor,
			" · " + _rivals_status
				if _rivals_status != "" else ""],
		16, CREAM)
	sub_label.name = "RivalsStatus"
	sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sub_label)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 0)
	col.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.custom_minimum_size.x = minf(1080.0,
		get_viewport().get_visible_rect().size.x - 32.0) - 120.0
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	FatScrollbar.wrap(scroll, grid)
	var entries: Array = RivalRoster.ENTRIES.duplicate()
	entries.append({"archetype": "", "title": "",
		"name": "Orin", "hp": 0.0, "min_difficulty": 0})
	for entry in entries:
		grid.add_child(_rival_card(entry))
	var close_b := Button.new()
	close_b.name = "RivalsClose"
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(0, 48)
	_style_store_button(close_b)
	close_b.pressed.connect(func() -> void:
		_rivals_panel.visible = false)
	col.add_child(close_b)

func _rival_card(entry: Dictionary) -> PanelContainer:
	var person := str(entry["name"])
	var state: Dictionary = _meta.rival_state.get(person, {})
	var weekly_name := (str(_meta.weekly_friend.get(
		"name", "")) if str(_meta.weekly_friend.get(
		"week", "")) == _meta.season_week else "")
	var card_data := RivalCard.build(entry, state, {},
		weekly_name)
	var card := PanelContainer.new()
	card.name = "RivalCard_" + person
	card.custom_minimum_size = Vector2(0, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.10, 0.05, 0.20, 0.95)
	cst.border_color = GOLD_DIM
	cst.set_border_width_all(2)
	cst.set_corner_radius_all(14)
	cst.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", cst)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)
	col.add_child(_label(person, 24, GOLD))
	var table := GridContainer.new()
	table.columns = 2
	table.add_theme_constant_override("h_separation", 20)
	table.add_theme_constant_override("v_separation", 1)
	for row in RivalCard.rows(card_data):
		var k := _label(str(row[0]), 15, CREAM)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.add_child(k)
		var v := _label(str(row[1]), 15, GOLD)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		table.add_child(v)
	var disp := str(card_data["disposition"])
	var act_b := Button.new()
	act_b.name = "RivalInteract_" + person
	var preview := RivalFarms.interact_preview(
		_meta.rival_state, person, _visit_day_now(),
		int(_meta.gold))
	if bool(preview.get("ok", false)):
		act_b.text = "Claim share" if disp == "friendly" \
			else "Free trade" if disp == "neutral" \
			else "Raid farm"
	else:
		act_b.disabled = true
		act_b.text = str(preview.get("reason", "Not today"))
	act_b.custom_minimum_size = Vector2(0, 48)
	_style_store_button(act_b)
	act_b.pressed.connect(_rival_interact.bind(person))
	col.add_child(act_b)
	# Hearts live here, not the mailbox (mail list only).
	# Endless drops spend on any non-nemesis below max.
	var gift_row := HBoxContainer.new()
	gift_row.add_theme_constant_override("separation", 6)
	col.add_child(gift_row)
	for gift_id in EndlessGifts.ORDER:
		var have := int(_meta.gift_stock.get(gift_id, 0))
		var gift_b := Button.new()
		gift_b.name = "RivalGift_%s_%s" % [person, gift_id]
		gift_b.text = "♥ +%d x%d" % [
			EndlessGifts.points_of(gift_id) / 100, have]
		gift_b.tooltip_text = EndlessGifts.title_of(gift_id)
		gift_b.custom_minimum_size = Vector2(0, 48)
		gift_b.size_flags_horizontal = \
			Control.SIZE_EXPAND_FILL
		gift_b.disabled = have <= 0 or disp == "nemesis" \
			or int(state.get("friendship", 0)) >= 1000
		_style_store_button(gift_b)
		gift_b.pressed.connect(
			_rival_gift.bind(person, gift_id))
		gift_row.add_child(gift_b)
	var pick_b := Button.new()
	pick_b.name = "WeeklyFriend_" + person
	if weekly_name == person:
		pick_b.text = "Weekly friend ✓"
		pick_b.disabled = true
	elif weekly_name != "":
		pick_b.text = "Weekly favor chosen"
		pick_b.disabled = true
	elif disp == "nemesis":
		pick_b.text = "Nemesis refuses favor"
		pick_b.disabled = true
	else:
		pick_b.text = "Choose weekly friend"
	pick_b.custom_minimum_size = Vector2(0, 48)
	_style_store_button(pick_b)
	pick_b.pressed.connect(_choose_weekly_friend.bind(person))
	col.add_child(pick_b)
	# Daily favor lives on the weekly friend's card
	# (round one hundred eleven): bring the day's ask,
	# +1 heart, +5 gems, seventh of the week +25 bonus.
	# Before the pick the friendly card carries the hint.
	if weekly_name == person or (disp == "friendly" \
			and weekly_name == ""):
		var favor_b := Button.new()
		favor_b.name = "RivalFavor_" + person
		if weekly_name != person:
			favor_b.text = \
				"Daily favor: choose weekly friend first"
			favor_b.disabled = true
		else:
			var fp: Dictionary = _meta.favor_preview(person,
				_visit_day_now())
			var ask: Dictionary = fp["ask"]
			if bool(fp.get("ok", false)):
				favor_b.text = "Daily favor: bring %d %s · ♥+1 · +%d gems%s" % [
					int(ask["need"]), str(ask["label"]),
					int(fp["gems"]),
					" (weekly bonus)"
						if int(fp["bonus"]) > 0 else ""]
			elif str(fp.get("reason", "")) == "done today":
				favor_b.text = "Daily favor done today ✓ (%d/%d this week)" % [
					int(fp["count"]),
					RivalFavor.WEEKLY_BONUS_AT]
				favor_b.disabled = true
			else:
				favor_b.text = "Daily favor: %s" % str(
					fp.get("reason", "not today"))
				favor_b.disabled = true
		favor_b.custom_minimum_size = Vector2(0, 48)
		_style_store_button(favor_b)
		favor_b.pressed.connect(_rival_favor.bind(person))
		col.add_child(favor_b)
	# Actions first, table after: hearts and favor must
	# not bury under twenty stat rows (eyes round 108).
	col.add_child(table)
	return card

func _rival_gift(person: String, gift_id: String) -> void:
	var outcome: Dictionary = _meta.mail_gift(
		person, gift_id, _farm_day_now())
	if bool(outcome.get("ok", false)):
		_rivals_status = "%s: %s sent, hearts %d/%d%s" % [
			person, EndlessGifts.title_of(gift_id),
			int(outcome.get("hearts", 0)),
			int(outcome.get("max_hearts", 10)),
			" · legendary: " + EndlessGifts.legendary_title(
				str(outcome["legendary"]))
				if str(outcome.get("legendary", "")) != ""
				else ""]
	else:
		_rivals_status = "%s: gift refused (%s)" % [
			person, str(outcome.get("reason", "no"))]
	_refresh_rivals()

func _choose_weekly_friend(person: String) -> void:
	var outcome: Dictionary = _meta.choose_weekly_friend(person)
	if bool(outcome.get("ok", false)):
		_rivals_status = "%s is this week's friend%s" % [
			person,
			" · legendary: " + EndlessGifts.legendary_title(
				str(outcome["legendary"]))
				if str(outcome.get("legendary", "")) != ""
				else ""]
	else:
		_rivals_status = "%s: favor refused (%s)" % [
			person, str(outcome.get("reason", "no"))]
	_refresh_rivals()

func _rival_favor(person: String) -> void:
	var outcome: Dictionary = _meta.complete_daily_favor(
		person, _visit_day_now())
	if bool(outcome.get("ok", false)):
		_rivals_status = "%s: favor done, hearts %d/%d, +%d gems%s%s" % [
			person, int(outcome.get("hearts", 0)),
			int(outcome.get("max_hearts", 10)),
			int(outcome.get("gems", 0)),
			" (weekly bonus)"
				if int(outcome.get("bonus", 0)) > 0 else "",
			" · legendary: " + EndlessGifts.legendary_title(
				str(outcome["legendary"]))
				if str(outcome.get("legendary", "")) != ""
				else ""]
	else:
		_rivals_status = "%s: %s" % [person,
			str(outcome.get("reason", "not today"))]
	_refresh_rivals()

## Share/trade/raid lands goods in the player's real
## stocks: herbs, crops, seeds, gold, shards, meals,
## elixirs, fish. Refusals say why on the button.
func _rival_interact(person: String) -> void:
	var result := RivalFarms.interact(_meta.rival_state,
		person, _visit_day_now(), int(_meta.gold))
	if not bool(result.get("ok", false)):
		_rivals_status = "%s: %s" % [person,
			str(result.get("reason", "Not today"))]
		_refresh_rivals()
		return
	_meta.gold = maxi(0, int(_meta.gold)
		- int(result.get("cost", 0)))
	var goods: Dictionary = result.get("goods", {})
	_meta.farm_herbs += int(goods.get("herbs", 0))
	if int(goods.get("crops", 0)) > 0:
		_meta.crop_stock["berry"] = int(
			_meta.crop_stock.get("berry", 0)) \
			+ int(goods["crops"])
	if int(goods.get("seeds", 0)) > 0:
		_meta.seed_stock["herb"] = int(
			_meta.seed_stock.get("herb", 0)) \
			+ int(goods["seeds"])
	_meta.earn_gold(int(goods.get("gold", 0)))
	if int(goods.get("shards", 0)) > 0:
		_meta.earn(int(goods["shards"]), true)
	_meta.meals += int(goods.get("meals", 0))
	_meta.potions += int(goods.get("potions", 0))
	if int(goods.get("fish", 0)) > 0:
		_meta.fish_stock["perch"] = int(
			_meta.fish_stock.get("perch", 0)) \
			+ int(goods["fish"])
	_meta.save_meta()
	_refresh_rivals()

## Mini quests (Micheal 2026-12-19): one-time collect
## quotas over lifetime collected stats. Doing the thing
## anyway earns it; the button click collects the reward.
## Every quota claimed unlocks the large final gift,
## unnamed yet. Ready-light: Quests button and each Claim
## button lit exactly when a claim is waiting.
func _quests_ready() -> bool:
	for q in MiniQuests.QUESTS:
		if MiniQuests.claimable(_meta.collected,
				_meta.mini_quests_claimed, q):
			return true
	return not _meta.final_gift_claimed \
		and MiniQuests.all_claimed(_meta.mini_quests_claimed)

func _refresh_quests_button() -> void:
	if _quests_button == null:
		return
	var st := _quests_button.get_theme_stylebox(
		"normal") as StyleBoxFlat
	var ready := _quests_ready() and not _quests_locked()
	if st:
		st.border_color = GOLD if ready else GOLD_DIM
		st.bg_color = Color(0.16, 0.10, 0.02, 0.92) \
			if ready else Color(0.05, 0.03, 0.12, 0.82)

func _toggle_quests() -> void:
	if _quests_panel and is_instance_valid(_quests_panel):
		_quests_panel.visible = not _quests_panel.visible
		if _quests_panel.visible:
			_close_other_hub_panels(_quests_panel)
			move_child(_quests_panel, get_child_count() - 1)
			_refresh_quests()
		return
	_quests_panel = PanelContainer.new()
	_quests_panel.name = "QuestsPanel"
	_quests_panel.set_anchors_preset(Control.PRESET_CENTER)
	_quests_panel.offset_left = -420
	_quests_panel.offset_right = 420
	_quests_panel.offset_top = -345
	_quests_panel.offset_bottom = 345
	var pst := StyleBoxFlat.new()
	pst.bg_color = Color(0.07, 0.04, 0.16, 0.97)
	pst.border_color = GOLD
	pst.set_border_width_all(3)
	pst.set_corner_radius_all(18)
	pst.set_content_margin_all(22)
	pst.shadow_color = Color(0, 0, 0, 0.6)
	pst.shadow_size = 12
	_quests_panel.add_theme_stylebox_override("panel", pst)
	add_child(_quests_panel)
	_close_other_hub_panels(_quests_panel)
	_refresh_quests()

func _refresh_quests() -> void:
	if _quests_panel == null:
		return
	if _quests_locked():
		_quests_panel.offset_top = -170
		_quests_panel.offset_bottom = 170
		_fill_locked_panel(_quests_panel, "Quests",
			"Prestige locked. Beat the Nightmare Nemesis to prestige and open the quest board: collect quotas, claim rewards, and the final gift.",
			"QuestsClose")
		_refresh_quests_button()
		return
	_quests_panel.offset_top = -345
	_quests_panel.offset_bottom = 345
	for child in _quests_panel.get_children():
		_quests_panel.remove_child(child)
		child.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_quests_panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	head.add_child(_label("◆ Quests", 36, GOLD))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(_label("Collect · claim · once each",
		17, MUTED))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	FatScrollbar.wrap(scroll, rows)
	for q in MiniQuests.QUESTS:
		rows.add_child(_quest_row(q))
	rows.add_child(_final_gift_row())
	var close_b := Button.new()
	close_b.name = "QuestsClose"
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(0, 48)
	_style_store_button(close_b)
	close_b.pressed.connect(func() -> void:
		_quests_panel.visible = false)
	col.add_child(close_b)
	_refresh_quests_button()

func _quest_row(q: Dictionary) -> PanelContainer:
	var claimed: bool = str(q["id"]) \
		in _meta.mini_quests_claimed
	var ready: bool = MiniQuests.claimable(
		_meta.collected, _meta.mini_quests_claimed, q)
	var card := PanelContainer.new()
	card.name = "QuestRow_" + str(q["id"])
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.13, 0.08, 0.26, 0.96)
	cst.border_color = GOLD if ready else GOLD_DIM
	cst.set_border_width_all(2)
	cst.set_corner_radius_all(14)
	cst.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", cst)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lines)
	lines.add_child(_label("Collect %s" % str(q["title"]),
		22, GOLD))
	lines.add_child(_label("%d / %d · %s" % [
		MiniQuests.progress(_meta.collected, q),
		int(q["quota"]),
		MiniQuests.reward_text(q["reward"])], 17, CREAM))
	var claim_b := Button.new()
	claim_b.name = "QuestClaim_" + str(q["id"])
	claim_b.text = "Claimed" if claimed else "Claim"
	claim_b.custom_minimum_size = Vector2(140, 48)
	claim_b.disabled = not ready
	_style_store_button(claim_b)
	var qid := str(q["id"])
	claim_b.pressed.connect(func() -> void:
		_meta.claim_mini_quest(qid)
		_refresh_quests())
	row.add_child(claim_b)
	return card

func _final_gift_row() -> PanelContainer:
	var all_done: bool = MiniQuests.all_claimed(
		_meta.mini_quests_claimed)
	var ready: bool = all_done and not _meta.final_gift_claimed
	var card := PanelContainer.new()
	card.name = "QuestRow_final_gift"
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.16, 0.10, 0.02, 0.96)
	cst.border_color = GOLD if ready else GOLD_DIM
	cst.set_border_width_all(2)
	cst.set_corner_radius_all(14)
	cst.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", cst)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lines)
	lines.add_child(_label("The Final Gift", 22, GOLD))
	lines.add_child(_label("%d / %d quests · %s" % [
		_meta.mini_quests_claimed.size(),
		MiniQuests.QUESTS.size(),
		MiniQuests.reward_text(MiniQuests.FINAL_GIFT)],
		17, CREAM))
	var claim_b := Button.new()
	claim_b.name = "QuestClaim_final_gift"
	claim_b.text = "Claimed" if _meta.final_gift_claimed \
		else "Claim"
	claim_b.custom_minimum_size = Vector2(140, 48)
	claim_b.disabled = not ready
	_style_store_button(claim_b)
	claim_b.pressed.connect(func() -> void:
		_meta.claim_final_gift()
		_refresh_quests())
	row.add_child(claim_b)
	return card

func _owned_class_ids() -> Array:
	var wins := [0, 0, 0, 0]
	for key in _meta.victories_by_difficulty:
		if int(key) >= 0 and int(key) < 4:
			wins[int(key)] = int(_meta.victories_by_difficulty[key])
	var state := {"classes_won": _meta.classes_won,
		"best_act": _meta.best_act, "victories_by_tier": wins,
		"soulshard_purchases": _meta.soulshard_purchases_unlocked()}
	var owned: Array = []
	for row in ArchetypeUnlocks.rows(state, _meta.shards,
			_meta.unlocks):
		if bool(row["owned"]):
			owned.append(str(row["id"]))
	return owned

func _class_card(entry: Dictionary) -> PanelContainer:
	var class_id := str(entry["archetype"])
	var title := str(entry["title"])
	var stats: Dictionary = ClassStats.row_of(
		_meta.class_stats, class_id)
	var card := PanelContainer.new()
	card.name = "ClassCard_" + class_id
	card.custom_minimum_size = Vector2(0, 176)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.13, 0.08, 0.26, 0.96)
	cst.border_color = GOLD_DIM
	cst.set_border_width_all(2)
	cst.set_corner_radius_all(14)
	cst.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", cst)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(78, 78)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var ppath := "res://assets/icons/portrait_%s.png" % title.to_lower()
	if ResourceLoader.exists(ppath):
		portrait.texture = load(ppath)
	row.add_child(portrait)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 2)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lines)
	var title_label := _label(title, 24, GOLD)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(title_label)
	var played: bool = int(stats.get("runs", 0)) \
		+ int(stats.get("damage", 0)) \
		+ int(stats.get("shards_earned", 0)) \
		+ int(stats.get("premium_earned", 0)) > 0
	if played:
		var table := GridContainer.new()
		table.columns = 2
		table.add_theme_constant_override("h_separation", 20)
		table.add_theme_constant_override("v_separation", 2)
		lines.add_child(table)
		for srow in [["Damage", "damage"],
				["Taken", "damage_taken"],
				["Healing", "healing"], ["Kills", "kills"],
				["Deaths", "deaths"], ["Runs", "runs"],
				["Victories", "victories"],
				["Acts", "acts_cleared"],
				["Gold", "gold_earned"],
				["Shards", "shards_earned"],
				["Premium", "premium_earned"]]:
			var k := _label(str(srow[0]), 17, CREAM)
			k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			table.add_child(k)
			var v := _label(str(int(stats.get(srow[1], 0))),
				17, GOLD)
			v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			table.add_child(v)
	else:
		lines.add_child(_label("Not played yet.", 17, MUTED))
	# All earned relics tracked (Micheal 2026-12-20),
	# each tappable for its description like the bag.
	var kept: Dictionary = _meta.kept_relic_for(class_id)
	var earned: Array = _meta.relics_for_class(class_id)
	lines.add_child(_label("Relics %d" % earned.size(),
		15, PURPLE))
	if earned.is_empty():
		lines.add_child(_label("None earned yet.", 15, MUTED))
	for rid_v in earned:
		var rid := str(rid_v)
		var mark := " ◆" if rid == str(kept.get("id", "")) \
			else ""
		var btn := Button.new()
		btn.name = "ClassRelic_" + rid
		btn.text = "◆ %s%s" % [_relic_title(rid), mark]
		btn.custom_minimum_size = Vector2(0, 44)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_store_button(btn)
		var cid := class_id
		btn.pressed.connect(func() -> void:
			_show_class_relic_detail(cid, rid))
		lines.add_child(btn)
	for child in lines.get_children():
		if child is Label:
			(child as Label).autowrap_mode = \
				TextServer.AUTOWRAP_WORD_SMART
	return card

## Class relic detail: same read as the bag detail,
## title, synergy, description, affix, fat Close.
func _show_class_relic_detail(class_id: String,
		relic_id: String) -> void:
	var path := "res://data/relics/%s.tres" % relic_id
	if not ResourceLoader.exists(path):
		return
	var relic: Resource = load(path)
	var old := get_node_or_null("ClassRelicDetailPanel")
	if old != null:
		remove_child(old)
		old.queue_free()
	var panel := _store_panel("ClassRelicDetailPanel")
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var lines: Array[String] = [str(relic.get("title"))]
	var tag := RelicSynergy.tag_of(relic_id)
	if tag != "":
		lines.append("Synergy: " + tag.capitalize())
	lines.append(str(relic.get("description")))
	var mastery: Dictionary = _meta.mastery_entry(
		class_id, relic_id)
	for affix in mastery["affixes"]:
		lines.append("Affix: " + GearAffixes.label(affix))
	# Mastery upgrade info lives at the farm Shop
	# workstation only (Micheal 2026-12-25).
	var label := _label("\n".join(lines), 20, CREAM)
	label.name = "ClassRelicDetail"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(label)
	var close_b := Button.new()
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(0, 56)
	_style_store_button(close_b)
	close_b.pressed.connect(func() -> void:
		panel.visible = false)
	col.add_child(close_b)
	move_child(panel, get_child_count() - 1)

## Gem Store (Micheal 2026-12-18): premium cash purchases live
## here only, never the farm shop. Starter pack one-time
## $0.99 first week / $1.99 after, extras for life. Remove Ads
## $4.99 one-time for life. Rewards is its own button opening
## its own page: the full ad list scrolls there, same deals
## and shared daily caps as the farm dropdown, never stuffed
## into the store panel. Billing not wired: offer taps charge
## and grant nothing, and say so.
func _store_panel(panel_name: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = panel_name
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -300
	panel.offset_right = 300
	panel.offset_top = -280
	panel.offset_bottom = 280
	var pst := StyleBoxFlat.new()
	pst.bg_color = Color(0.10, 0.07, 0.18, 0.96)
	pst.border_color = GOLD
	pst.set_border_width_all(3)
	pst.set_corner_radius_all(16)
	pst.set_content_margin_all(20)
	pst.shadow_color = Color(0, 0, 0, 0.5)
	pst.shadow_size = 8
	panel.add_theme_stylebox_override("panel", pst)
	add_child(panel)
	return panel

func _toggle_gem_store() -> void:
	if _gem_store and is_instance_valid(_gem_store):
		var show := not _gem_store.visible \
			and not (_gem_rewards_page and _gem_rewards_page.visible)
		_gem_store.visible = show
		if _gem_rewards_page:
			_gem_rewards_page.visible = false
		if show:
			_close_other_hub_panels(_gem_store)
			move_child(_gem_store, get_child_count() - 1)
			_refresh_gem_store()
		return
	_gem_store = _store_panel("GemStore")
	_close_other_hub_panels(_gem_store)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_gem_store.add_child(col)
	var cash_visible := ReleaseGate.cash_store_visible_now()
	var ads_visible := ReleaseGate.ad_rewards_visible_now(
		_meta.remove_ads)
	col.add_child(_label("◆ Gem Store" if cash_visible \
		else "🎁 Rewards", 34, GOLD))
	if cash_visible:
		col.add_child(_label("Premium purchases, one-time, yours for life.", 17, MUTED))
	for offer in ([["starter_pack"], ["remove_ads"], ["bundle"]]
			if cash_visible else []):
		var b := Button.new()
		b.name = "Offer_" + str(offer[0])
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(540, 64)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 17)
		_style_store_button(b)
		var product_id: String = offer[0]
		b.pressed.connect(func() -> void:
			var r: Dictionary = EconomyAdapter.purchase_placeholder(product_id)
			_set_gem_status(str(r["reason"]))
			_refresh_gem_store())
		col.add_child(b)
		_gem_ad_buttons[product_id] = b
	if cash_visible and ads_visible:
		var divider := HSeparator.new()
		col.add_child(divider)
	# Rewards button: separate page, full scrollable ad list.
	var rewards_b := Button.new()
	rewards_b.name = "RewardsButton"
	rewards_b.text = "🎁 Rewards\nAll ad rewards · scroll the full list"
	rewards_b.custom_minimum_size = Vector2(540, 72)
	rewards_b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	rewards_b.add_theme_font_size_override("font_size", 20)
	_style_store_button(rewards_b)
	rewards_b.pressed.connect(func() -> void: _show_gem_rewards())
	rewards_b.visible = ads_visible
	col.add_child(rewards_b)
	_gem_ad_buttons["rewards"] = rewards_b
	_gem_store_status = _label("", 15, CREAM)
	_gem_store_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_gem_store_status)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var close_b := Button.new()
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(540, 48)
	_style_store_button(close_b)
	close_b.pressed.connect(func() -> void: _gem_store.visible = false)
	col.add_child(close_b)
	_build_gem_rewards_page()
	_refresh_gem_store()

## Rewards page: its own panel replacing the store view, every
## ad option in a vertical ScrollContainer. Back returns to
## the Gem Store, Close leaves both.
func _build_gem_rewards_page() -> void:
	_gem_rewards_page = _store_panel("GemRewardsPage")
	_gem_rewards_page.visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_gem_rewards_page.add_child(col)
	col.add_child(_label("🎁 Rewards", 34, GOLD))
	var sub := _label("Watch an ad, get exactly what's listed. Scroll for every option.", 15, MUTED)
	sub.name = "GemRewardsSub"
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sub)
	_gem_rewards_scroll = ScrollContainer.new()
	_gem_rewards_scroll.name = "GemRewardsScroll"
	_gem_rewards_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gem_rewards_scroll.custom_minimum_size = Vector2(540, 300)
	col.add_child(_gem_rewards_scroll)
	var list := VBoxContainer.new()
	list.name = "GemRewardsList"
	list.add_theme_constant_override("separation", 10)
	FatScrollbar.wrap(_gem_rewards_scroll, list)
	for placement in GEM_REWARD_PLACEMENTS:
		var b := Button.new()
		b.name = "Ad_" + placement
		b.custom_minimum_size = Vector2(460, 64)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 16)
		_style_store_button(b)
		var pid: String = placement
		b.pressed.connect(func() -> void: _on_gem_ad_hook(pid))
		list.add_child(b)
		_gem_ad_buttons[placement] = b
	_gem_rewards_status = _label("", 15, CREAM)
	_gem_rewards_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_gem_rewards_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var back_b := Button.new()
	back_b.name = "RewardsBack"
	back_b.text = "← Gem Store"
	back_b.custom_minimum_size = Vector2(265, 48)
	back_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_store_button(back_b)
	back_b.pressed.connect(func() -> void:
		_gem_rewards_page.visible = false
		_gem_store.visible = true
		_refresh_gem_store())
	row.add_child(back_b)
	var close_b := Button.new()
	close_b.name = "RewardsClose"
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(265, 48)
	close_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_store_button(close_b)
	close_b.pressed.connect(func() -> void:
		_gem_rewards_page.visible = false
		_gem_store.visible = false)
	row.add_child(close_b)

func _show_gem_rewards() -> void:
	_gem_store.visible = false
	_gem_rewards_page.visible = true
	_gem_rewards_scroll.scroll_vertical = 0
	_refresh_gem_store()

func _set_gem_status(text: String) -> void:
	if _gem_store_status:
		_gem_store_status.text = text
	if _gem_rewards_status:
		_gem_rewards_status.text = text

func _style_store_button(b: Button) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.22, 0.14, 0.38, 0.97)
	n.border_color = Color(0.55, 0.40, 0.85)
	n.set_border_width_all(1)
	n.set_corner_radius_all(12)
	n.set_content_margin_all(10)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.32, 0.20, 0.52, 0.98)
	h.border_color = GOLD
	h.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.85, 0.4))

func _refresh_gem_store() -> void:
	if _meta == null:
		return
	if _gem_ad_buttons.has("starter_pack"):
		_gem_ad_buttons["starter_pack"].text = _meta.starter_pack_label()
	if _gem_ad_buttons.has("remove_ads"):
		_gem_ad_buttons["remove_ads"].text = _meta.remove_ads_label()
	if _gem_ad_buttons.has("bundle"):
		_gem_ad_buttons["bundle"].text = _meta.bundle_label()
	for placement in GEM_REWARD_PLACEMENTS:
		if _gem_ad_buttons.has(placement):
			var ad_btn: Button = _gem_ad_buttons[placement]
			ad_btn.text = _meta.ad_button_label(placement)
			var pays: bool = _meta.ad_claimable(placement)
			ad_btn.modulate = Color(0.55, 1.0, 0.6) \
				if _meta.remove_ads and pays else Color.WHITE
			ad_btn.disabled = not pays

func _on_gem_ad_hook(placement_id: String) -> void:
	var impression := ""
	if _meta.remove_ads:
		impression = "adfree:%s:%d" % [placement_id,
			int(Time.get_unix_time_from_system() * 1000.0)]
	else:
		_set_gem_status("Ads are not wired yet. No reward taken.")
		return
	var result: Dictionary = _meta.claim_ad_reward(
		placement_id, "hub", impression)
	if bool(result["ok"]):
		var extra := ""
		if int(result.get("shards", 0)) > 0:
			extra = " +%d premium gems +%d shards." % [
				int(result.get("premium_gems", 0)),
				int(result.get("shards", 0))]
		# Boost currencies are seconds; say minutes,
		# not "+600 boost" (round twenty-two).
		var reward_text := "+%d %s" % [
			int(result["amount"]), str(result["currency"])]
		match str(result["currency"]):
			"boost":
				reward_text = "Farm boost %d min" % \
					(int(result["amount"]) / 60)
			"fishing_boost":
				reward_text = "Fishing boost %d min" % \
					(int(result["amount"]) / 60)
			"meal_boost":
				reward_text = "Meal and elixir clocks tripled"
		_set_gem_status("%s from reward.%s" % [
			reward_text, extra])
	else:
		_set_gem_status("Reward: %s." % str(result["reason"]))
	_refresh_gem_store()


## Your Scavenger (Micheal 2026-12-18): make the person.
## The farm body is them as made; matches lend a god mantle
## over the same face (game/vessel.gd). Creator studio over
## the hub, every change saves, Back returns to the hub.
var _vessel_creator: Node
var _vessel_layer: CanvasLayer
var _hub_visibility_snapshot := {}

## One hub panel at a time: opening one closes the rest,
## so a panel never opens hidden behind another.
func _close_other_hub_panels(except: Control) -> void:
	for panel in [_classes_panel, _rivals_panel,
			_quests_panel, _gem_store,
			_gem_rewards_page]:
		if panel != null and is_instance_valid(panel) \
				and panel != except:
			panel.visible = false
func _open_vessel_creator() -> void:
	_close_vessel_creator()
	_vessel_creator = Creator.install(self, {
		"mode": "player", "quality": "medium",
		"data": Vessel.vessel_of(_meta.vessel_data)})
	_vessel_creator.confirmed.connect(
		func(data: Dictionary, _code: String) -> void:
			_save_vessel(data)
			_close_vessel_creator())
	# Studio seam: hub is 2D, so make the studio camera the
	# eye and pull the creator panel onscreen (its center-
	# right anchor otherwise hangs off the right edge).
	var cam := _vessel_creator.find_child(
		"StudioCamera", true, false) as Camera3D
	if cam:
		cam.current = true
	var creator_ui := _vessel_creator.get_node_or_null("CreatorUI")
	if creator_ui and creator_ui.get_child_count() > 0:
		var panel := creator_ui.get_child(0) as Control
		panel.offset_left = -460
		panel.offset_right = -20
		panel.offset_top = -330
		panel.offset_bottom = 330
		# Row labels letter-stack at panel width; pin them.
		# Creator passes dropdown "value", ui_kit reads
		# "selected": every dropdown would show its first
		# option (Hair: bald on a curly head). Reselect from
		# the actual data, row label by row label.
		var paths := {"Hair": ["hair", "style"],
			"Facial hair": ["hair", "facial"],
			"Top": ["outfit", "top"],
			"Bottom": ["outfit", "bottom"],
			"Shoes": ["outfit", "shoes"],
			"Hat": ["outfit", "hat"],
			"Pattern": ["outfit", "pattern"]}
		for node in panel.find_children("*", "HBoxContainer",
				true, false):
			var row := node as HBoxContainer
			if row.get_child_count() < 2:
				continue
			var first := row.get_child(0) as Label
			var dd := row.get_child(1) as OptionButton
			if first == null or dd == null:
				continue
			if paths.has(first.text):
				var sec: Array = paths[first.text]
				var want := str(_vessel_creator.data[sec[0]][sec[1]])
				for i in dd.item_count:
					if dd.get_item_text(i) == want:
						dd.selected = i
			elif first.text == "Quality":
				for i in dd.item_count:
					if dd.get_item_text(i) == _vessel_creator.quality:
						dd.selected = i
		# Swatches wrap in a 44px grid now; never shrink
		# a fat target to fit (round nineteen).
		for node in panel.find_children("*", "HBoxContainer",
				true, false):
			var row := node as HBoxContainer
			if row.get_child_count() >= 8:
				row.add_theme_constant_override("separation", 4)
				for child in row.get_children():
					if child is Button:
						(child as Button).custom_minimum_size = \
							Vector2(44, 44)
		for node in panel.find_children("*", "ScrollContainer",
				true, false):
			(node as ScrollContainer).horizontal_scroll_mode = \
				ScrollContainer.SCROLL_MODE_DISABLED
		for node in panel.find_children("*", "HSlider", true, false):
			(node as HSlider).custom_minimum_size.x = 120.0
		for node in panel.find_children("*", "Label", true, false):
			var l := node as Label
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			if l.custom_minimum_size.x < 84.0 \
					and l.text.length() > 2:
				l.custom_minimum_size.x = 84.0
	# Hub art and buttons step aside while you make the person.
	# Snapshot first: close restores exactly this, so panels
	# deliberately hidden stay hidden (no resurrection).
	_hub_visibility_snapshot.clear()
	for child in get_children():
		if child != _vessel_creator and child is CanvasItem:
			_hub_visibility_snapshot[child] = \
				(child as CanvasItem).visible
			(child as CanvasItem).visible = false
	_vessel_layer = CanvasLayer.new()
	_vessel_layer.name = "VesselCreatorUI"
	_vessel_layer.layer = 20
	add_child(_vessel_layer)
	var lore_panel := PanelContainer.new()
	lore_panel.name = "VesselLorePanel"
	lore_panel.position = Vector2(28, 24)
	var lst := StyleBoxFlat.new()
	lst.bg_color = PANEL_BG
	lst.border_color = GOLD
	lst.set_border_width_all(3)
	lst.set_corner_radius_all(16)
	lst.content_margin_left = 20
	lst.content_margin_right = 20
	lst.content_margin_top = 16
	lst.content_margin_bottom = 16
	lore_panel.add_theme_stylebox_override("panel", lst)
	_vessel_layer.add_child(lore_panel)
	var lore := _label(Vessel.LORE_TITLE + "  " + Vessel.LORE,
		19, CREAM)
	lore.name = "VesselLore"
	lore.custom_minimum_size = Vector2(500, 0)
	lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore_panel.add_child(lore)
	var back := Button.new()
	back.name = "VesselBack"
	back.text = "Back"
	back.position = Vector2(28, 250)
	back.custom_minimum_size = Vector2(250, 48)
	back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.03, 0.12, 0.88)
	st.border_color = GOLD
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = 18
	back.add_theme_stylebox_override("normal", st)
	back.add_theme_font_size_override("font_size", 20)
	back.pressed.connect(func() -> void:
		if _vessel_creator != null:
			_save_vessel(_vessel_creator.data)
		_close_vessel_creator())
	_vessel_layer.add_child(back)
	# Starting looks (Micheal 2026-12-18): male/female
	# presets and curated looks, colour and style together.
	# Left column under Back, clear of the creator panel.
	var looks_label := _label("Starting looks", 17, GOLD)
	looks_label.name = "VesselLooksLabel"
	looks_label.position = Vector2(28, 304)
	_vessel_layer.add_child(looks_label)
	for i in Vessel.LOOKS.size():
		var look: Array = Vessel.LOOKS[i]
		var btn := Button.new()
		btn.name = "VesselLook_" + str(look[0])
		btn.text = str(look[1])
		btn.position = Vector2(28 + (i % 2) * 128,
			332 + (i / 2) * 50)
		btn.custom_minimum_size = Vector2(122, 44)
		btn.size = Vector2(122, 44)
		var bst := StyleBoxFlat.new()
		bst.bg_color = Color(0.05, 0.03, 0.12, 0.88)
		bst.border_color = GOLD
		bst.set_border_width_all(2)
		bst.set_corner_radius_all(10)
		btn.add_theme_stylebox_override("normal", bst)
		btn.add_theme_font_size_override("font_size", 17)
		btn.pressed.connect(_apply_vessel_look.bind(str(look[0])))
		_vessel_layer.add_child(btn)

## A look replaces the person, never the name. Save and
## reopen so every slider and dropdown tells the truth
## about the new body instead of the old one.
func _apply_vessel_look(look_id: String) -> void:
	var kept_name := "Scavenger"
	if _vessel_creator != null:
		kept_name = Vessel.display_name(_vessel_creator.data)
	var data := Vessel.look_data(look_id)
	data["name"] = kept_name
	_save_vessel(data)
	_open_vessel_creator()

func _build_face_portrait(meta,
		viewport: SubViewport = null) -> void:
	var vp := viewport if viewport else _face_viewport
	if vp == null:
		return
	for child in vp.get_children():
		vp.remove_child(child)
		child.queue_free()
	var world := Node3D.new()
	vp.add_child(world)
	var body: Node3D = Creator.build(
		Vessel.vessel_of(meta.vessel_data), "medium")
	world.add_child(body)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.72, -0.88)
	cam.fov = 32.0
	world.add_child(cam)
	cam.look_at(Vector3(0.0, 1.67, 0.0), Vector3.UP)
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, -30.0, 0.0)
	sun.light_energy = 1.2
	world.add_child(sun)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.4, 1.8, -0.8)
	fill.light_energy = 0.6
	world.add_child(fill)

func _save_vessel(data: Dictionary) -> void:
	_meta.vessel_data = Vessel.vessel_of(data)
	_meta.save_meta()
	if _profile_name:
		_profile_name.text = Vessel.display_name(
			_meta.vessel_data)
	_build_face_portrait(_meta)

func _close_vessel_creator() -> void:
	# Phantom fix (Micheal 2026-12-20): queue_free alone
	# leaves the old creator body standing until frame
	# end, and look-change reopen stacks the new body on
	# the ghost. Remove from tree at once, then free.
	if _vessel_creator != null and is_instance_valid(_vessel_creator):
		if _vessel_creator.get_parent() != null:
			_vessel_creator.get_parent().remove_child(
				_vessel_creator)
		_vessel_creator.queue_free()
	_vessel_creator = null
	if _vessel_layer != null and is_instance_valid(_vessel_layer):
		if _vessel_layer.get_parent() != null:
			_vessel_layer.get_parent().remove_child(_vessel_layer)
		_vessel_layer.queue_free()
	_vessel_layer = null
	for child in get_children():
		if child is CanvasItem \
				and _hub_visibility_snapshot.has(child):
			(child as CanvasItem).visible = \
				bool(_hub_visibility_snapshot[child])
	_hub_visibility_snapshot.clear()

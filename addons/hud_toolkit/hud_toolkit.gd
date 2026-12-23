extends RefCounted
## HUD toolkit: modular HUD/hotbar, caller-applies.
## Read-only state view plus signals out: this owns HUD
## construction (act label, gem counter, WoW unit frame
## with HP/bubble overlay/XP/badge, dash bar), the live
## visibility gate, and hotbar construction/wiring. The
## game owns match state and passes a plain state dict to
## update(); consumable/slot outcomes leave as hook calls.
## Gem icon, Soul Shard icon, and minimap arrive as
## nodes so the addon never reaches into game/.
## No main-scene mass.

## Player unit frame (Micheal 2026-12-18): level circle a
## touch smaller at 50px, XP bar centered on the circle.
## The shared center sits midway between the HP bar bottom
## (y98) and panel bottom border (y156).
const PLAYER_LEVEL_BADGE_SIZE := 50.0
const PLAYER_LEVEL_BADGE_CENTER := Vector2(296.0, 127.0)
const PLAYER_XP_SEGMENT_MAX := 143.0

## One fancy wallet panel: same plate language as the
## hero portrait unit frame (dark, gold-rimmed, shadow).
static func _wallet_panel(panel_name: String,
		border: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = panel_name
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.08, 0.88)
	style.border_color = border
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(6)
	style.shadow_color = Color(0, 0, 0, 0.65)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel", style)
	return panel

static func build(layer: CanvasLayer, gem_icon: Node,
		minimap: Control, shard_icon: Node = null) -> Dictionary:
	var hud := Label.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_font_size_override("font_size", 20)
	hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	hud.add_theme_constant_override("shadow_offset_x", 2)
	hud.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(hud)
	# Premium and Soul Shards, each its own fancy panel
	# (Micheal 2026-12-19): separated, hero-portrait
	# language, dark plate + gold border + shadow, icon
	# medallion left, count right. Top right, left of
	# minimap, clear of pause. Never text glyphs.
	var gem_box := HBoxContainer.new()
	gem_box.name = "wallet_box"
	gem_box.anchor_left = 1.0
	gem_box.anchor_right = 1.0
	gem_box.offset_left = -430
	gem_box.offset_right = -178
	gem_box.offset_top = 14
	gem_box.offset_bottom = 64
	gem_box.add_theme_constant_override("separation", 8)
	layer.add_child(gem_box)
	var premium_panel := _wallet_panel("premium_panel",
		Color(0.85, 0.65, 0.25, 0.95))
	gem_box.add_child(premium_panel)
	var premium_row := HBoxContainer.new()
	premium_row.add_theme_constant_override("separation", 2)
	premium_panel.add_child(premium_row)
	premium_row.add_child(gem_icon)
	var gem_hud := Label.new()
	gem_hud.name = "gem_hud"
	gem_hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gem_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gem_hud.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gem_hud.add_theme_font_size_override("font_size", 26)
	gem_hud.add_theme_color_override("font_color", Color(0.85, 0.6, 1.0))
	gem_hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	gem_hud.add_theme_constant_override("shadow_offset_x", 2)
	gem_hud.add_theme_constant_override("shadow_offset_y", 2)
	premium_row.add_child(gem_hud)
	var shard_panel := _wallet_panel("shard_panel",
		Color(0.45, 0.85, 1.0, 0.95))
	gem_box.add_child(shard_panel)
	var shard_row := HBoxContainer.new()
	shard_row.add_theme_constant_override("separation", 2)
	shard_panel.add_child(shard_row)
	if shard_icon != null:
		shard_row.add_child(shard_icon)
	var shard_hud := Label.new()
	shard_hud.name = "shard_hud"
	shard_hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shard_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	shard_hud.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shard_hud.add_theme_font_size_override("font_size", 26)
	shard_hud.add_theme_color_override("font_color",
		Color(0.65, 0.9, 1.0))
	shard_hud.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.9))
	shard_hud.add_theme_constant_override("shadow_offset_x", 2)
	shard_hud.add_theme_constant_override("shadow_offset_y", 2)
	shard_row.add_child(shard_hud)
	var buff_box := HBoxContainer.new()
	buff_box.name = "buff_box"
	buff_box.anchor_left = 1.0
	buff_box.anchor_right = 1.0
	buff_box.offset_left = -430
	buff_box.offset_right = -178
	buff_box.offset_top = 68
	buff_box.offset_bottom = 104
	buff_box.alignment = BoxContainer.ALIGNMENT_END
	buff_box.add_theme_constant_override("separation", 6)
	layer.add_child(buff_box)
	layer.add_child(minimap)
	# WoW unit frame: ornate backing plate, big ringed portrait,
	# HP extending right, XP sliver center-out, level badge centered.
	var unit_nodes: Array = []
	# Whole panel scaled 0.7 (Micheal: 30% smaller, still sexy).
	# Pivot at plate corner keeps top-left anchored; authored
	# coordinates/proportions unchanged inside.
	var unit_root := Control.new()
	unit_root.name = "unit_frame_root"
	unit_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_root.pivot_offset = Vector2(8, 38)
	unit_root.scale = Vector2(0.7, 0.7)
	layer.add_child(unit_root)
	var plate := Panel.new()
	plate.name = "unit_frame_plate"
	plate.position = Vector2(8, 38)
	plate.size = Vector2(472, 118)
	var plate_style := StyleBoxFlat.new()
	plate_style.bg_color = Color(0.05, 0.04, 0.08, 0.88)
	plate_style.border_color = Color(0.85, 0.65, 0.25, 0.95)
	plate_style.set_border_width_all(3)
	plate_style.set_corner_radius_all(18)
	plate_style.shadow_color = Color(0, 0, 0, 0.65)
	plate_style.shadow_size = 8
	plate_style.shadow_offset = Vector2(0, 3)
	plate.add_theme_stylebox_override("panel", plate_style)
	unit_root.add_child(plate)
	unit_nodes.append(plate)
	var portrait_frame := Panel.new()
	portrait_frame.name = "portrait_frame"
	portrait_frame.position = Vector2(16, 46)
	portrait_frame.size = Vector2(102, 102)
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.08, 0.06, 0.03, 0.98)
	frame_style.border_color = Color(0.95, 0.75, 0.3)
	frame_style.set_border_width_all(6)
	frame_style.set_corner_radius_all(51)
	frame_style.shadow_color = Color(0, 0, 0, 0.7)
	frame_style.shadow_size = 6
	portrait_frame.add_theme_stylebox_override("panel", frame_style)
	unit_root.add_child(portrait_frame)
	unit_nodes.append(portrait_frame)
	var portrait := TextureRect.new()
	portrait.name = "ClassPortrait"
	portrait.position = Vector2(23, 53)
	portrait.size = Vector2(88, 88)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	unit_root.add_child(portrait)
	unit_nodes.append(portrait)
	var inner_ring := Panel.new()
	inner_ring.name = "portrait_inner_ring"
	inner_ring.position = Vector2(21, 51)
	inner_ring.size = Vector2(92, 92)
	inner_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color(0, 0, 0, 0)
	ring_style.border_color = Color(1.0, 0.85, 0.45, 0.9)
	ring_style.set_border_width_all(2)
	ring_style.set_corner_radius_all(46)
	inner_ring.add_theme_stylebox_override("panel", ring_style)
	unit_root.add_child(inner_ring)
	unit_nodes.append(inner_ring)
	for rivet_pos in [Vector2(61, 42), Vector2(61, 144), Vector2(12, 93), Vector2(110, 93)]:
		var rivet := Panel.new()
		rivet.position = rivet_pos
		rivet.size = Vector2(12, 12)
		rivet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rivet_style := StyleBoxFlat.new()
		rivet_style.bg_color = Color(0.95, 0.75, 0.3)
		rivet_style.border_color = Color(0.35, 0.22, 0.05)
		rivet_style.set_border_width_all(2)
		rivet_style.set_corner_radius_all(6)
		rivet.add_theme_stylebox_override("panel", rivet_style)
		unit_root.add_child(rivet)
		unit_nodes.append(rivet)
	var class_label := Label.new()
	class_label.name = "unit_frame_class"
	class_label.position = Vector2(130, 42)
	class_label.size = Vector2(330, 24)
	class_label.add_theme_font_size_override("font_size", 20)
	class_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	class_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	class_label.add_theme_constant_override("shadow_offset_x", 2)
	class_label.add_theme_constant_override("shadow_offset_y", 2)
	class_label.text = "Atlas"
	unit_root.add_child(class_label)
	unit_nodes.append(class_label)
	var hp_bar := ProgressBar.new()
	hp_bar.position = Vector2(128, 66)
	hp_bar.size = Vector2(336, 32)
	hp_bar.min_value = 0
	hp_bar.max_value = 100
	hp_bar.value = 100
	hp_bar.show_percentage = false
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.82, 0.14, 0.18)
	hp_fill.border_color = Color(1.0, 0.45, 0.4, 0.55)
	hp_fill.set_border_width_all(1)
	hp_fill.set_corner_radius_all(7)
	hp_bar.add_theme_stylebox_override("fill", hp_fill)
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.07, 0.03, 0.05, 0.95)
	hp_bg.border_color = Color(0.85, 0.65, 0.25)
	hp_bg.set_border_width_all(2)
	hp_bg.set_corner_radius_all(7)
	hp_bar.add_theme_stylebox_override("background", hp_bg)
	unit_root.add_child(hp_bar)
	# HP gloss under the shield, never over it (round
	# one hundred forty-seven): the white wash plus a
	# translucent fill read as a pale pill at phone
	# scale and Micheal could not see the Wisp shield.
	var hp_gloss := ColorRect.new()
	hp_gloss.name = "hp_gloss"
	hp_gloss.color = Color(1, 1, 1, 0.16)
	hp_gloss.position = Vector2(131, 68)
	hp_gloss.size = Vector2(330, 11)
	hp_gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_root.add_child(hp_gloss)
	unit_nodes.append(hp_gloss)
	# Bubble overlay (Micheal 2026-12-18): every shield on
	# the player, Hyperion flash included, grows from the
	# right edge of the HP bar toward the left, saturated
	# cyan over the red, bright leading edge. Width is
	# bubble / max HP; the no-cap flash clamps full and
	# brightens. Numbers stay last, on top.
	var shield_overlay := Panel.new()
	shield_overlay.name = "shield_overlay"
	shield_overlay.position = Vector2(462, 66)
	shield_overlay.size = Vector2(0, 32)
	shield_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_overlay.visible = false
	var shield_style := StyleBoxFlat.new()
	shield_style.bg_color = Color(0.08, 0.66, 1.0, 0.84)
	shield_style.border_color = Color(0.82, 0.99, 1.0, 1.0)
	shield_style.set_border_width_all(3)
	shield_style.set_corner_radius_all(6)
	shield_style.shadow_color = Color(0.10, 0.75, 1.0, 0.80)
	shield_style.shadow_size = 6
	shield_overlay.add_theme_stylebox_override("panel", shield_style)
	unit_root.add_child(shield_overlay)
	var shield_gloss := ColorRect.new()
	shield_gloss.name = "shield_overlay_gloss"
	shield_gloss.color = Color(1, 1, 1, 0.18)
	shield_gloss.position = Vector2(462, 70)
	shield_gloss.size = Vector2(0, 7)
	shield_gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_gloss.visible = false
	unit_root.add_child(shield_gloss)
	var hp_label := Label.new()
	hp_label.name = "hp_label"
	hp_label.position = Vector2(128, 68)
	hp_label.size = Vector2(336, 28)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_label.add_theme_font_size_override("font_size", 19)
	hp_label.add_theme_color_override("font_color", Color.WHITE)
	hp_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	hp_label.add_theme_constant_override("shadow_offset_x", 2)
	hp_label.add_theme_constant_override("shadow_offset_y", 2)
	hp_label.text = "100 / 100"
	unit_root.add_child(hp_label)
	unit_nodes.append(hp_label)
	var xp_bar := ProgressBar.new()
	xp_bar.position = Vector2(128, PLAYER_LEVEL_BADGE_CENTER.y - 5.0)
	xp_bar.size = Vector2(336, 10)
	xp_bar.min_value = 0
	xp_bar.max_value = 20
	xp_bar.value = 0
	xp_bar.show_percentage = false
	# Theme font otherwise forces a 27px minimum height and
	# pulls this hidden bar off the badge center.
	xp_bar.add_theme_font_size_override("font_size", 1)
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = Color(0, 0, 0, 0)
	xp_fill.set_corner_radius_all(5)
	xp_fill.set_content_margin_all(0)
	xp_bar.add_theme_stylebox_override("fill", xp_fill)
	var xp_bg := StyleBoxFlat.new()
	xp_bg.bg_color = Color(0.06, 0.04, 0.12, 0.95)
	xp_bg.border_color = Color(0.85, 0.65, 0.25, 0.9)
	xp_bg.set_border_width_all(1)
	xp_bg.set_corner_radius_all(5)
	xp_bg.set_content_margin_all(0)
	xp_bar.custom_minimum_size = Vector2(336, 10)
	xp_bar.size = Vector2(336, 10)
	xp_bar.add_theme_stylebox_override("background", xp_bg)
	xp_bar.modulate = Color(1, 1, 1, 0)
	unit_root.add_child(xp_bar)
	xp_bar.size = Vector2(336, 10)
	var xp_track := Panel.new()
	xp_track.name = "xp_track"
	xp_track.position = Vector2(128, PLAYER_LEVEL_BADGE_CENTER.y - 5.0)
	xp_track.size = Vector2(336, 10)
	xp_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track_style := StyleBoxFlat.new()
	track_style.bg_color = Color(0.06, 0.04, 0.12, 0.95)
	track_style.border_color = Color(0.85, 0.65, 0.25, 0.9)
	track_style.set_border_width_all(1)
	track_style.set_corner_radius_all(5)
	track_style.set_content_margin_all(0)
	xp_track.add_theme_stylebox_override("panel", track_style)
	unit_root.add_child(xp_track)
	unit_nodes.append(xp_track)
	var xp_center_fill := ColorRect.new()
	xp_center_fill.name = "xp_center_fill"
	xp_center_fill.color = Color(0.72, 0.38, 1.0)
	xp_center_fill.position = Vector2(PLAYER_LEVEL_BADGE_CENTER.x - PLAYER_LEVEL_BADGE_SIZE * 0.5, PLAYER_LEVEL_BADGE_CENTER.y - 4.0)
	xp_center_fill.size = Vector2(0, 8)
	xp_center_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Fill segments flank the level badge: a center segment
	# hid behind the badge and the first XP at level 4 read
	# zero while collecting (Micheal, Atlas level 4).
	unit_root.add_child(xp_center_fill)
	unit_nodes.append(xp_center_fill)
	# Right twin: fill is two segments flanking the badge,
	# growing outward from it. One center segment hid behind
	# the badge; over the badge it buried the purple number.
	var xp_fill_r := ColorRect.new()
	xp_fill_r.name = "xp_center_fill_r"
	xp_fill_r.color = Color(0.72, 0.38, 1.0)
	xp_fill_r.position = Vector2(PLAYER_LEVEL_BADGE_CENTER.x + PLAYER_LEVEL_BADGE_SIZE * 0.5, PLAYER_LEVEL_BADGE_CENTER.y - 4.0)
	xp_fill_r.size = Vector2(0, 8)
	xp_fill_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_root.add_child(xp_fill_r)
	unit_nodes.append(xp_fill_r)
	var xp_tick := ColorRect.new()
	xp_tick.name = "xp_center_tick"
	xp_tick.color = Color(1.0, 0.9, 0.55)
	xp_tick.position = Vector2(PLAYER_LEVEL_BADGE_CENTER.x - 1.0, PLAYER_LEVEL_BADGE_CENTER.y - 7.0)
	xp_tick.size = Vector2(2, 14)
	xp_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_root.add_child(xp_tick)
	unit_nodes.append(xp_tick)
	# Gold circle (Micheal 2026-12-18): 50px, centered on
	# the XP bar at (296, 127), with equal 4px clearance to
	# the HP bar bottom and the panel bottom border.
	var level_badge := Panel.new()
	level_badge.name = "level_badge"
	level_badge.position = PLAYER_LEVEL_BADGE_CENTER - Vector2.ONE * PLAYER_LEVEL_BADGE_SIZE * 0.5
	level_badge.size = Vector2.ONE * PLAYER_LEVEL_BADGE_SIZE
	level_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color(0.07, 0.05, 0.12, 0.98)
	badge_style.border_color = Color(0.95, 0.75, 0.3)
	badge_style.set_border_width_all(4)
	badge_style.set_corner_radius_all(int(PLAYER_LEVEL_BADGE_SIZE * 0.5))
	badge_style.shadow_color = Color(0, 0, 0, 0.65)
	badge_style.shadow_size = 4
	level_badge.add_theme_stylebox_override("panel", badge_style)
	unit_root.add_child(level_badge)
	unit_nodes.append(level_badge)
	var xp_level_label := Label.new()
	xp_level_label.name = "xp_level_label"
	xp_level_label.position = level_badge.position
	xp_level_label.size = level_badge.size
	xp_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	xp_level_label.add_theme_font_size_override("font_size", 26)
	xp_level_label.add_theme_color_override("font_color", Color(0.72, 0.35, 1.0))
	xp_level_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	xp_level_label.text = "1"
	unit_root.add_child(xp_level_label)
	unit_nodes.append(xp_level_label)
	var dash_bar := ProgressBar.new()
	dash_bar.position = Vector2(16, 194)
	dash_bar.size = Vector2(160, 14)
	dash_bar.min_value = 0
	dash_bar.max_value = 1
	dash_bar.value = 1
	dash_bar.show_percentage = false
	# dash bar removed permanently
	return {"hud": hud, "gem_box": gem_box, "gem_hud": gem_hud,
		"premium_panel": premium_panel, "shard_panel": shard_panel,
		"shard_icon": shard_icon, "shard_hud": shard_hud,
		"buff_box": buff_box,
		"unit_root": unit_root, "unit_nodes": unit_nodes,
		"portrait": portrait, "class_label": class_label,
		"hp_bar": hp_bar, "shield_overlay": shield_overlay,
		"shield_gloss": shield_gloss, "hp_label": hp_label,
		"xp_bar": xp_bar, "xp_fill": xp_center_fill,
		"xp_fill_r": xp_fill_r, "xp_level_label": xp_level_label,
		"dash_bar": dash_bar}

## Read-only state view: caller passes a plain state dict,
## this paints HP/bubble/XP/badge/gem/portrait/hud text.
## Returns the portrait class applied this call ("" if the
## portrait already showed it) so the caller can cache it.
static func update(nodes: Dictionary, state: Dictionary) -> String:
	var hud: Label = nodes.get("hud")
	var gem_box: HBoxContainer = nodes.get("gem_box")
	var gem_hud: Label = nodes.get("gem_hud")
	var hp_bar: ProgressBar = nodes.get("hp_bar")
	var xp_bar: ProgressBar = nodes.get("xp_bar")
	var dash_bar: ProgressBar = nodes.get("dash_bar")
	var health := float(state.get("health", 0.0))
	var max_health := float(state.get("max_health", 1.0))
	var bubble := float(state.get("bubble", 0.0))
	var started := bool(state.get("started", false))
	var revealed := bool(state.get("revealed", false))
	var run_over := bool(state.get("run_over", false))
	var farm_mode := bool(state.get("farm_mode", false))
	var level := int(state.get("level", 1))
	var xp := int(state.get("xp", 0))
	var xp_per_level := int(state.get("xp_per_level", 65))
	var class_id := str(state.get("class_id", ""))
	var applied_portrait_class := ""
	hp_bar.max_value = max_health
	hp_bar.value = health
	# Bubble overlay right to left over the HP bar: right
	# edge pinned at x462 (bar 128 + 336 - 2 inset), grows
	# left by bubble / max HP. Any bubble at all shows at
	# least 6px; over-max (no-cap flash stacks) clamps full
	# and the fill brightens so the excess still reads.
	var shield_node: Panel = nodes.get("shield_overlay")
	if shield_node:
		var shield_w := 0.0
		if bubble > 0.0:
			shield_w = maxf(332.0 * clampf(
				bubble / maxf(max_health, 1.0), 0.0, 1.0), 6.0)
		shield_node.size = Vector2(shield_w, 32)
		shield_node.position = Vector2(462.0 - shield_w, 66)
		shield_node.visible = bubble > 0.0 and started \
			and revealed and not run_over
		var s_style := shield_node.get_theme_stylebox("panel") \
			as StyleBoxFlat
		if s_style:
			s_style.bg_color.a = 0.94 if bubble > max_health else 0.84
		var shield_gloss_node: ColorRect = nodes.get("shield_gloss")
		if shield_gloss_node:
			shield_gloss_node.size = Vector2(
				maxf(shield_w - 4.0, 0.0), 7)
			shield_gloss_node.position = Vector2(
				462.0 - shield_w + 2.0, 70)
			shield_gloss_node.visible = bubble > 0.0 \
				and started and revealed and not run_over
	var hp_label_node: Label = nodes.get("hp_label")
	if hp_label_node:
		hp_label_node.text = "%d / %d" % [int(ceil(health)), int(max_health)]
		if bubble > 0.0:
			hp_label_node.text += "  +%d" % int(ceil(bubble))
	var class_label_node: Label = nodes.get("class_label")
	if class_label_node: class_label_node.text = str(state.get("class_title", ""))
	if xp_bar:
		xp_bar.max_value = xp_per_level * level
		xp_bar.value = 0
		var xp_fill_node: ColorRect = nodes.get("xp_fill")
		if xp_fill_node:
			var xp_frac := clampf(float(xp) / maxf(1.0, float(xp_per_level * level)), 0.0, 1.0)
			# Any XP at all shows: 1 XP at level 4 is 1.3px
			# authored, invisible at 0.7 frame scale. Segments
			# flank the badge (271..321) and grow outward;
			# full track each side is 143px. Fill shares the
			# badge center y127.
			var seg_w := maxf(PLAYER_XP_SEGMENT_MAX * xp_frac, 6.0) if xp > 0 else 0.0
			xp_fill_node.size = Vector2(seg_w, 8)
			xp_fill_node.position = Vector2(
				PLAYER_LEVEL_BADGE_CENTER.x
					- PLAYER_LEVEL_BADGE_SIZE * 0.5 - seg_w,
				PLAYER_LEVEL_BADGE_CENTER.y - 4.0)
			var xp_fill_r: ColorRect = nodes.get("xp_fill_r")
			if xp_fill_r:
				xp_fill_r.size = Vector2(seg_w, 8)
				xp_fill_r.position = Vector2(
					PLAYER_LEVEL_BADGE_CENTER.x
						+ PLAYER_LEVEL_BADGE_SIZE * 0.5,
					PLAYER_LEVEL_BADGE_CENTER.y - 4.0)
		var xp_label: Label = nodes.get("xp_level_label")
		if xp_label: xp_label.text = "%d" % level
	dash_bar.value = float(state.get("dash_frac", 1.0))
	if gem_hud:
		gem_box.visible = (started and revealed) or farm_mode
		gem_hud.text = str(state.get("gems", 0))
	var shard_node: Label = nodes.get("shard_hud")
	if shard_node:
		shard_node.text = str(int(state.get("shards", 0)))
	var buff_node: HBoxContainer = nodes.get("buff_box")
	if buff_node:
		buff_node.visible = (started and revealed) or farm_mode
		var want: Array = state.get("buffs", [])
		var have: Array = []
		for child in buff_node.get_children():
			have.append(str(child.get_meta("buff_text", "")))
		if have != want:
			for child in buff_node.get_children():
				child.queue_free()
			for text in want:
				var chip := Label.new()
				chip.text = str(text)
				chip.set_meta("buff_text", str(text))
				chip.add_theme_font_size_override("font_size", 20)
				chip.add_theme_color_override("font_color",
					Color(1.0, 0.9, 0.6))
				chip.add_theme_color_override(
					"font_shadow_color", Color(0, 0, 0, 0.9))
				chip.add_theme_constant_override(
					"shadow_offset_x", 2)
				chip.add_theme_constant_override(
					"shadow_offset_y", 2)
				buff_node.add_child(chip)
	var portrait_node: TextureRect = nodes.get("portrait")
	if portrait_node and str(state.get("portrait_class", "")) != class_id:
		applied_portrait_class = class_id
		var pp := "res://assets/icons/portrait_%s.png" % str(state.get("class_title", "")).to_lower()
		if ResourceLoader.exists(pp):
			portrait_node.texture = load(pp)
	hud.text = str(state.get("hud_text", ""))
	return applied_portrait_class

## Live gate: HUD/hotbar/unit frame show only in a live
## revealed match; hud/touch also on the farm. Shield
## overlay rides the HP gate (update narrows it to
## bubble > 0). Caller owns world/player visibility.
static func set_live(nodes: Dictionary, hotbar: Control,
		touch: Control, minimap: Control, pause_btn: Button,
		live: bool, farm_mode: bool, want_paused: bool,
		settings_open: bool, bindings_visible: bool) -> void:
	if hotbar:
		hotbar.visible = not want_paused and live
	var hud: Label = nodes.get("hud")
	if hud:
		hud.visible = live or farm_mode
	if touch:
		touch.visible = (live or farm_mode) \
			and not bindings_visible \
			and not settings_open
	if minimap:
		minimap.visible = live
	if pause_btn:
		pause_btn.visible = live \
			and not settings_open \
			and not bindings_visible
	var hp_bar: ProgressBar = nodes.get("hp_bar")
	if hp_bar:
		hp_bar.visible = live
	var shield_gate: Panel = nodes.get("shield_overlay")
	if shield_gate and not live:
		shield_gate.visible = false
	var shield_gloss_gate: ColorRect = nodes.get("shield_gloss")
	if shield_gloss_gate and not live:
		shield_gloss_gate.visible = false
	var xp_bar: ProgressBar = nodes.get("xp_bar")
	if xp_bar:
		xp_bar.visible = live
	for unit_node in nodes.get("unit_nodes", []):
		unit_node.visible = live

## Weapon hotbar: tap to equip, Q cycles. Equipped weapon
## is what Attack swings and what the skin holds. The bar
## itself is addons/ui/hotbar.gd; this owns construction,
## layer order (touch stays on top), bind, and hook wiring.
## Consumable/slot outcomes arrive as hooks, caller applies.
static func build_hotbar(layer: CanvasLayer, touch: Control,
		bag: Node, player: Node3D, on_consumable: Callable,
		on_slot_used: Callable) -> Control:
	var hotbar: Control = preload(
		"res://addons/ui/hotbar.gd").new()
	hotbar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hotbar)
	if touch:
		layer.move_child(touch, layer.get_child_count() - 1)
	hotbar.bind(bag, player)
	if on_consumable.is_valid():
		hotbar.consumable_requested.connect(on_consumable)
	if on_slot_used.is_valid():
		hotbar.slot_used.connect(on_slot_used)
	return hotbar

static func refresh_hotbar(hotbar: Control) -> void:
	if hotbar and hotbar.has_method("_refresh"):
		hotbar._refresh()

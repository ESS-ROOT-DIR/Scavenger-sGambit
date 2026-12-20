extends RefCounted
## Scoreboard toolkit: modular results panel, caller-applies.
## Data dict in, render out: per-act rows (rival damage to
## player, player damage to rivals only, healing, rival
## kills) with per-rival dealt/taken/kills inside each act.
## Character icons and normalized names on every row: player
## archetype in the header, rival person only per row, never
## the class. No clutter: zero acts and zero rivals never
## render. The game owns match state, recording, and the
## rival stat card; this owns the board contract. Rival tap
## and roster lookup arrive as hooks, so the addon never
## reaches into main or game data. No main-scene mass.

static func icon(title: String) -> TextureRect:
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(28, 28)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var path := "res://assets/icons/portrait_%s.png" % title.to_lower()
	if ResourceLoader.exists(path):
		icon.texture = load(path)
	return icon

## Save-tamper clean for the persisted last-run board:
## known act keys only, finite non-negative numbers, rival
## rows keyed by archetype with plain name/title strings.
static func clean(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for key in raw:
		if out.size() >= 32:
			break
		var act := str(key)
		var parts := act.split(" ")
		var act_ok := (parts.size() == 2 and parts[0] == "Act" and parts[1] in ["1", "2", "3", "4"]) or (parts.size() == 4 and parts[0] == "Endless" and parts[1].is_valid_int() and int(parts[1]) >= 1 and int(parts[1]) <= 999 and parts[2] == "Act" and parts[3] in ["1", "2", "3", "4"])
		if not act_ok:
			continue
		var row: Variant = raw[key]
		if not row is Dictionary:
			continue
		var clean_row := {"rival_damage": _num(row.get("rival_damage", 0.0)),
			"player_damage": _num(row.get("player_damage", 0.0)),
			"healing": _num(row.get("healing", 0.0)),
			"rival_kills": clampi(int(_num(row.get("rival_kills", 0))), 0, 999),
			"rivals": {}}
		var rivals: Variant = row.get("rivals", {})
		if rivals is Dictionary:
			for arch in rivals:
				if clean_row["rivals"].size() >= 16:
					break
				var r: Variant = rivals[arch]
				if not r is Dictionary or str(arch).length() > 24:
					continue
				clean_row["rivals"][str(arch)] = {
					"dealt": _num(r.get("dealt", 0.0)),
					"taken": _num(r.get("taken", 0.0)),
					"kills": clampi(int(_num(r.get("kills", 0))), 0, 999),
					"archetype": str(arch),
					"name": str(r.get("name", arch)).substr(0, 32),
					"title": str(r.get("title", "")).substr(0, 32)}
		out[act] = clean_row
	return out

static func _num(value: Variant) -> float:
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] and not is_nan(float(value)) and not is_inf(float(value)):
		return clampf(float(value), 0.0, 9999999.0)
	return 0.0

static func row_live(row: Dictionary) -> bool:
	return float(row.get("rival_damage", 0.0)) > 0.0 \
		or float(row.get("player_damage", 0.0)) > 0.0 \
		or float(row.get("healing", 0.0)) > 0.0 \
		or int(row.get("rival_kills", 0)) > 0

static func totals(scoreboard: Dictionary) -> Dictionary:
	var totals := {"rival_damage": 0.0, "player_damage": 0.0,
		"healing": 0.0, "rival_kills": 0}
	for row in clean(scoreboard).values():
		for key in totals:
			totals[key] = float(totals[key]) + float(row.get(key, 0.0)) \
				if key != "rival_kills" else int(totals[key]) + int(row.get(key, 0))
	return totals

static func label(text: String, color: Color, size: int = 16,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

## Scoreboard panel section: per act separated, rival damage
## to player, player damage, total healing, rival kills, and
## each rival's dealt/taken/kills inside that act. Character
## icons and normalized names on every row: player archetype
## in the header, rival person only per row, never the class.
## No clutter: zero acts and zero rivals never render.
static func build(box: Container, scoreboard: Dictionary,
		player_title: String, on_rival_tap: Callable,
		roster_entry: Callable) -> void:
	var gold := Color(1.0, 0.82, 0.35)
	var cream := Color(0.96, 0.92, 0.82)
	var muted := Color(0.72, 0.68, 0.78)
	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 8)
	head_row.add_child(icon(player_title))
	head_row.add_child(label(
		"SCOREBOARD · You, %s" % player_title, gold, 20,
		HORIZONTAL_ALIGNMENT_LEFT))
	box.add_child(head_row)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 2)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(grid)
	grid.add_child(label("", gold, 15))
	for title in ["Act / Rival", "Rival dmg to you", "Your damage",
			"Healing", "Rival kills"]:
		grid.add_child(label(title, gold, 15,
			HORIZONTAL_ALIGNMENT_LEFT if title == "Act / Rival"
			else HORIZONTAL_ALIGNMENT_RIGHT))
	scoreboard = clean(scoreboard)
	var keys: Array = scoreboard.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		return a.naturalnocasecmp_to(b) < 0)
	var any_live := false
	for key in keys:
		var row: Dictionary = scoreboard[key]
		if not row_live(row):
			continue
		any_live = true
		grid.add_child(icon(player_title))
		grid.add_child(label(key, cream, 17, HORIZONTAL_ALIGNMENT_LEFT))
		grid.add_child(label(str(int(round(float(row["rival_damage"])))), cream, 17))
		grid.add_child(label(str(int(round(float(row["player_damage"])))), cream, 17))
		grid.add_child(label(str(int(round(float(row["healing"])))), Color(0.55, 1.0, 0.65), 17))
		grid.add_child(label(str(int(row["rival_kills"])), cream, 17))
		var rivals: Dictionary = row.get("rivals", {})
		var names: Array = rivals.keys()
		names.sort_custom(func(a: String, b: String) -> bool:
			var ra: Dictionary = rivals[a]
			var rb: Dictionary = rivals[b]
			if int(ra["kills"]) != int(rb["kills"]):
				return int(ra["kills"]) > int(rb["kills"])
			return float(ra["dealt"]) > float(rb["dealt"]))
		for name_key in names:
			var rival_row: Dictionary = rivals[name_key]
			if float(rival_row.get("dealt", 0.0)) <= 0.0 \
					and float(rival_row.get("taken", 0.0)) <= 0.0 \
					and int(rival_row.get("kills", 0)) <= 0:
				continue
			var entry := _roster(roster_entry,
				str(rival_row.get("archetype", name_key)))
			var display_name := str(rival_row.get("name",
				entry.get("name", name_key)))
			var display_title := str(rival_row.get("title",
				entry.get("title", "")))
			# Tap the rival (icon or name) and their farm stat
			# card opens over the board; Back returns here.
			var arch := str(rival_row.get("archetype", name_key))
			var icon_btn := TextureButton.new()
			# Fat finger: 44 tall hit row, portrait art
			# keeps aspect inside it.
			icon_btn.custom_minimum_size = Vector2(28, 44)
			icon_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			icon_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon_btn.ignore_texture_size = true
			icon_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
			var icon_path := "res://assets/icons/portrait_%s.png" \
				% display_title.to_lower()
			if ResourceLoader.exists(icon_path):
				icon_btn.texture_normal = load(icon_path)
			icon_btn.tooltip_text = "%s stat card" % display_name
			if on_rival_tap.is_valid():
				icon_btn.pressed.connect(on_rival_tap.bind(arch))
			grid.add_child(icon_btn)
			var name_btn := Button.new()
			# Person only, never the mantle (Micheal): Nyx,
			# not Nyx the Lilith. Icon carries the look.
			name_btn.text = "    %s  ›" % display_name
			name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			name_btn.flat = true
			name_btn.custom_minimum_size.y = 44.0
			name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_btn.add_theme_font_size_override("font_size", 15)
			name_btn.add_theme_color_override("font_color", muted)
			name_btn.add_theme_color_override("font_hover_color", gold)
			name_btn.add_theme_color_override("font_pressed_color", gold)
			name_btn.tooltip_text = "%s stat card" % display_name
			if on_rival_tap.is_valid():
				name_btn.pressed.connect(on_rival_tap.bind(arch))
			grid.add_child(name_btn)
			grid.add_child(label(str(int(round(float(rival_row["taken"])))), muted, 15))
			grid.add_child(label(str(int(round(float(rival_row["dealt"])))), muted, 15))
			grid.add_child(label("", muted, 15))
			grid.add_child(label(str(int(rival_row["kills"])), muted, 15))
	if not any_live:
		return
	var totals_row := totals(scoreboard)
	grid.add_child(icon(player_title))
	grid.add_child(label("TOTAL", gold, 18, HORIZONTAL_ALIGNMENT_LEFT))
	grid.add_child(label(str(int(round(float(totals_row["rival_damage"])))), gold, 18))
	grid.add_child(label(str(int(round(float(totals_row["player_damage"])))), gold, 18))
	grid.add_child(label(str(int(round(float(totals_row["healing"])))), Color(0.55, 1.0, 0.65), 18))
	grid.add_child(label(str(int(totals_row["rival_kills"])), gold, 18))

## Roster lookup hook: archetype -> entry dict with name/title.
## Missing/invalid hook or non-dict reply reads as no entry,
## so rows fall back to the recorded name/title as before.
static func _roster(roster_entry: Callable, archetype: String) -> Dictionary:
	if not roster_entry.is_valid():
		return {}
	var entry: Variant = roster_entry.call(archetype)
	return entry if entry is Dictionary else {}

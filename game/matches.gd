extends Control
## Matches page: own scene like title. Top buttons Acts / Endless
## (sexy gold) / God-Seeds-Difficulty / Ad / Back. Archetype
## scroll contains ONLY archetypes, short names, gold buttons.
const Meta := preload("res://game/meta.gd")
const ArchetypeUnlocks := preload("res://game/archetype_unlocks.gd")
var _meta
var _scroll: GridContainer
var _mode := "acts"

func _gold_button(text: String, gold: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.45, 0.32, 0.05, 0.95) if gold else Color(0.05, 0.03, 0.12, 0.88)
	st.border_color = Color(1.0, 0.85, 0.3) if gold else Color(0.85, 0.65, 0.2, 0.9)
	st.set_border_width_all(3 if gold else 2)
	st.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_font_size_override("font_size", 26)
	b.custom_minimum_size = Vector2(420, 60)
	return b

func _ready() -> void:
	_meta = Meta.new()
	_meta.load_meta()
	var art := TextureRect.new()
	art.texture = load("res://assets/title_art.png")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.position = Vector2(-440, 24)
	add_child(top)
	var acts := _gold_button("Acts", _mode == "acts")
	acts.custom_minimum_size = Vector2(200, 60)
	acts.pressed.connect(func() -> void: _mode = "acts"; _refresh())
	top.add_child(acts)
	var endless := _gold_button("✨ Endless ✨", true)
	endless.custom_minimum_size = Vector2(240, 60)
	endless.pressed.connect(func() -> void: _mode = "endless"; _refresh())
	top.add_child(endless)
	var god := _gold_button("God / Seeds / Difficulty")
	god.custom_minimum_size = Vector2(380, 60)
	god.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://game/main.tscn"))
	top.add_child(god)
	_scroll = GridContainer.new()
	_scroll.columns = 3
	_scroll.set_anchors_preset(Control.PRESET_CENTER)
	_scroll.position = Vector2(-660, -215)
	add_child(_scroll)
	var diffs := HBoxContainer.new()
	diffs.set_anchors_preset(Control.PRESET_CENTER)
	diffs.position = Vector2(-760, 250)
	add_child(diffs)
	for di in 4:
		var unlocked: bool = _meta.difficulty_unlocked(di)
		var db := _gold_button(Meta.DIFFICULTY_NAMES[di] + ("" if unlocked else " 🔒"))
		db.custom_minimum_size = Vector2(400, 64)
		db.add_theme_font_size_override("font_size", 22)
		db.disabled = not unlocked
		db.pressed.connect(func() -> void:
			_meta.difficulty = di
			_meta.save_meta())
		diffs.add_child(db)
	var bottom := HBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.position = Vector2(-440, -84)
	add_child(bottom)
	var ad := _gold_button("Ad: +50 shards")
	ad.custom_minimum_size = Vector2(300, 60)
	ad.disabled = true
	bottom.add_child(ad)
	var back := _gold_button("Back")
	back.custom_minimum_size = Vector2(200, 60)
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://game/hub.tscn"))
	bottom.add_child(back)
	_refresh()

func _refresh() -> void:
	for child in _scroll.get_children():
		child.queue_free()
	var box := _scroll
	var wins := [0, 0, 0, 0]
	var remap := {0: 0, 1: 1, 2: 3, 3: 2}
	for key in _meta.victories_by_difficulty:
		if remap.has(int(key)):
			wins[remap[int(key)]] = int(_meta.victories_by_difficulty[key])
	var state := {"classes_won": _meta.classes_won,
		"best_act": _meta.best_act, "victories_by_tier": wins}
	for row in ArchetypeUnlocks.rows(state, _meta.shards, _meta.unlocks):
		var owned: bool = bool(row.get("owned", false))
		var label := str(row["id"]).capitalize()
		if not owned:
			label += "  🔒 %s" % str(row.get("reason", ""))
		var b := _gold_button(label, _mode == "endless" and owned)
		b.custom_minimum_size = Vector2(420, 110)
		b.disabled = not owned
		var class_id := str(row["id"])
		b.pressed.connect(func() -> void:
			_meta.last_class = class_id
			_meta.save_meta()
			get_tree().change_scene_to_file("res://game/main.tscn"))
		box.add_child(b)

extends Control
## Matches HUD, Micheal exact 2026-12-16: Acts, Endless,
## Difficulty buttons, period. Acts screen: seed button, dev
## toggle OFF/GOD/ASCENDED, class buttons with lock icon.
## Endless screen: same. Difficulty screen: difficulty buttons
## with lock icon.
const Meta := preload("res://game/meta.gd")
const ArchetypeUnlocks := preload("res://game/archetype_unlocks.gd")
var _meta
var _root: VBoxContainer
var _dev := 0
var _seed := 0

func _btn(text: String, gold: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.03, 0.12, 0.88)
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
	b.add_theme_font_size_override("font_size", 28)
	b.custom_minimum_size = Vector2(460, 72)
	return b

func _ready() -> void:
	_meta = Meta.new()
	_meta.load_meta()
	_seed = randi_range(100000, 1073741823)
	var art := TextureRect.new()
	art.texture = load("res://assets/title_art.png")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)
	_root = VBoxContainer.new()
	_root.set_anchors_preset(Control.PRESET_CENTER)
	_root.position = Vector2(-720, -180)
	_root.add_theme_constant_override("separation", 18)
	add_child(_root)
	_show_menu()

func _clear() -> void:
	for child in _root.get_children():
		child.queue_free()

func _show_menu() -> void:
	_clear()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	_root.add_child(row)
	var acts := _btn("Acts")
	acts.pressed.connect(func() -> void: _show_classes(false))
	row.add_child(acts)
	var endless := _btn("✨ Endless ✨", true)
	endless.pressed.connect(func() -> void: _show_classes(true))
	row.add_child(endless)
	var diffs := VBoxContainer.new()
	diffs.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	diffs.position = Vector2(-444, 24)
	diffs.add_theme_constant_override("separation", 12)
	add_child(diffs)
	for di in 4:
		var unlocked: bool = _meta.difficulty_unlocked(di)
		var db := _btn(("▶ " if di == _meta.difficulty else "") + Meta.DIFFICULTY_NAMES[di])
		if di == _meta.difficulty:
			var pst := StyleBoxFlat.new()
			pst.bg_color = Color(0.16, 0.10, 0.28, 0.95)
			pst.border_color = Color(1.0, 0.85, 0.3)
			pst.set_border_width_all(4)
			pst.set_corner_radius_all(10)
			db.add_theme_stylebox_override("normal", pst)
			db.add_theme_stylebox_override("pressed", pst)
			db.add_theme_stylebox_override("hover", pst)
		db.custom_minimum_size = Vector2(0, 64)
		db.size_flags_horizontal = Control.SIZE_SHRINK_END
		if not unlocked:
			db.icon = load("res://assets/icons/lock.png")
		db.disabled = not unlocked
		db.pressed.connect(func() -> void:
			_meta.difficulty = di
			_meta.save_meta()
			diffs.queue_free()
			_show_menu())
		diffs.add_child(db)
	var back := _btn("Back")
	back.custom_minimum_size = Vector2(0, 64)
	back.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	back.position = Vector2(-194, -88)
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://game/hub.tscn"))
	add_child(back)

func _show_classes(endless: bool) -> void:
	_clear()
	var stack := VBoxContainer.new()
	stack.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	stack.position = Vector2(-320, -280)
	stack.alignment = BoxContainer.ALIGNMENT_END
	add_child(stack)
	var dev_names := ["Dev: OFF", "Dev: GOD", "Dev: ASCENDED"]
	var dev_btn := _btn(dev_names[_dev], _dev > 0)
	dev_btn.custom_minimum_size = Vector2(0, 64)
	dev_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	dev_btn.pressed.connect(func() -> void:
		_dev = (_dev + 1) % 3
		stack.queue_free()
		_show_classes(endless))
	stack.add_child(dev_btn)
	var seed_btn := _btn("Seed: %d" % _seed)
	seed_btn.custom_minimum_size = Vector2(0, 64)
	seed_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	seed_btn.pressed.connect(func() -> void:
		_seed = randi_range(100000, 1073741823)
		stack.queue_free()
		_show_classes(endless))
	stack.add_child(seed_btn)
	var back_btn := _btn("Back")
	back_btn.custom_minimum_size = Vector2(0, 64)
	back_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	back_btn.pressed.connect(func() -> void:
		stack.queue_free()
		_show_menu())
	stack.add_child(back_btn)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	_root.add_child(grid)
	var wins := [0, 0, 0, 0]
	var remap := {0: 0, 1: 1, 2: 3, 3: 2}
	for key in _meta.victories_by_difficulty:
		if remap.has(int(key)):
			wins[remap[int(key)]] = int(_meta.victories_by_difficulty[key])
	var state := {"classes_won": _meta.classes_won,
		"best_act": _meta.best_act, "victories_by_tier": wins}
	for row in ArchetypeUnlocks.rows(state, _meta.shards, _meta.unlocks):
		var owned: bool = bool(row.get("owned", false)) or _dev > 0
		var label := str(row["id"]).capitalize()
		var b := _btn(label, endless and owned)
		if not owned:
			b.icon = load("res://assets/icons/lock.png")
		b.custom_minimum_size = Vector2(460, 72)
		b.disabled = not owned
		var class_id := str(row["id"])
		b.pressed.connect(func() -> void:
			_meta.last_class = class_id
			_meta.save_meta()
			get_tree().change_scene_to_file("res://game/main.tscn"))
		grid.add_child(b)
func _show_difficulty() -> void:
	_clear()
	for di in 4:
		var unlocked: bool = _meta.difficulty_unlocked(di)
		var label: String = Meta.DIFFICULTY_NAMES[di]
		if di == _meta.difficulty:
			label = "▶ " + label
		var b := _btn(label)
		if not unlocked:
			b.icon = load("res://assets/icons/lock.png")
		b.disabled = not unlocked
		b.pressed.connect(func() -> void:
			_meta.difficulty = di
			_meta.save_meta()
			_show_difficulty())
		_root.add_child(b)
	var back := _btn("Back")
	back.pressed.connect(_show_menu)
	_root.add_child(back)

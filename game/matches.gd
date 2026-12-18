extends Control
## Matches HUD, Micheal exact 2026-12-16: Acts, Endless,
## Difficulty buttons, period. Acts screen: seed button, dev
## toggle OFF/GOD/ASCENDED, class buttons with lock icon.
## Endless screen: same. Difficulty screen: difficulty buttons
## with lock icon.
const Meta := preload("res://game/meta.gd")
const ArchetypeUnlocks := preload("res://game/archetype_unlocks.gd")
const RivalRoster := preload("res://game/rival_roster.gd")
const FatScrollbar := preload("res://game/fat_scrollbar.gd")
var _meta
var _root: VBoxContainer
var _dev := 0
var _seed := 0
var _overlays: Array = []

func _btn(text: String, gold: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.03, 0.12, 0.82)
	st.border_color = Color(0.85, 0.65, 0.2, 0.9)
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("disabled", st)
	var faded := st.duplicate()
	faded.bg_color = Color(0.05, 0.03, 0.12, 0.45)
	b.add_theme_stylebox_override("pressed", faded)
	b.add_theme_color_override("font_disabled_color", Color(1, 0.94, 0.8))
	b.add_theme_font_size_override("font_size", 24)
	b.custom_minimum_size = Vector2(320, 56)
	return b

func _ready() -> void:
	load("res://addons/save/settings.gd").load_and_apply()
	var music := AudioStreamPlayer.new()
	music.bus = "Music"
	add_child(music)
	if ResourceLoader.exists("res://assets/audio/SG_Wait.mp3"):
		music.stream = load("res://assets/audio/SG_Wait.mp3")
		music.play()
	_meta = Meta.new()
	_meta.load_meta()
	_seed = randi_range(100000, 999999)
	var art := TextureRect.new()
	art.texture = load("res://assets/title_art.png")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 18)
	center.add_child(_root)
	_show_classes(_meta.run_endless and _meta.endless_unlocked()) if _meta.death_return else _show_menu()


func _add_lock(btn: Button) -> void:
	var lock := TextureRect.new()
	lock.texture = load("res://assets/icons/lock.png")
	lock.custom_minimum_size = Vector2(32, 32)
	lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	lock.position = Vector2(-40, -16)
	lock.size = Vector2(32, 32)
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.modulate = Color(1, 1, 1, 1)
	lock.z_index = 10
	btn.clip_contents = false
	btn.add_child(lock)

func _add_overlay(node: Control) -> void:
	add_child(node)
	_overlays.append(node)

func _clear() -> void:
	for child in _root.get_children():
		_root.remove_child(child)
		child.queue_free()
	for node in _overlays:
		if is_instance_valid(node) and node.get_parent() == self:
			remove_child(node)
			node.queue_free()
	_overlays.clear()

func _show_menu() -> void:
	_clear()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	_root.add_child(row)
	var acts := _btn("Acts")
	acts.custom_minimum_size = Vector2(320, 56)
	acts.pressed.connect(func() -> void: _show_classes(false))
	row.add_child(acts)
	var endless := _btn("Endless")
	endless.custom_minimum_size = Vector2(320, 56)
	# Endless lock (Micheal): locked before launch, unlocks
	# at first prestige. Lock icon on the button itself.
	endless.tooltip_text = _meta.endless_lock_text()
	if not _meta.endless_unlocked():
		endless.disabled = true
		_add_lock(endless)
	endless.pressed.connect(func() -> void: _show_classes(true))
	row.add_child(endless)
	var shop := _btn("Shard Shop (%d)" % _meta.shards)
	shop.pressed.connect(func() -> void: _show_shard_shop())
	_root.add_child(shop)
	var diffs := VBoxContainer.new()
	diffs.anchor_left = 1.0
	diffs.anchor_right = 1.0
	diffs.offset_left = -344
	diffs.offset_right = -24
	diffs.offset_top = 24
	diffs.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	diffs.add_theme_constant_override("separation", 12)
	_add_overlay(diffs)
	for di in [0, 1, 2, 3]:
		var unlocked: bool = _meta.difficulty_unlocked(di)
		# Just the difficulty (Micheal): no rival count, no
		# roster tooltip. Who shows up is the surprise.
		var db := _btn(Meta.DIFFICULTY_NAMES[di])
		db.toggle_mode = true
		db.button_pressed = di == _meta.difficulty
		db.custom_minimum_size = Vector2(320, 56)
		db.size_flags_horizontal = Control.SIZE_SHRINK_END
		if not unlocked:
			_add_lock(db)
		db.disabled = not unlocked
		db.pressed.connect(func() -> void:
			_meta.difficulty = di
			_meta.save_meta()
			_show_menu())
		diffs.add_child(db)
	var back := _btn("Back")
	back.custom_minimum_size = Vector2(0, 64)
	back.anchor_left = 1.0
	back.anchor_right = 1.0
	back.anchor_top = 1.0
	back.anchor_bottom = 1.0
	back.offset_left = -194
	back.offset_right = -24
	back.offset_top = -88
	back.offset_bottom = -24
	back.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	back.grow_vertical = Control.GROW_DIRECTION_BEGIN
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://game/hub.tscn"))
	_add_overlay(back)

func _show_shard_shop() -> void:
	_clear()
	var head := _btn("Soul Shards: %d" % _meta.shards)
	head.disabled = true
	_root.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	FatScrollbar.apply(scroll)
	_root.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	var wins := [0, 0, 0, 0]
	for key in _meta.victories_by_difficulty:
		if int(key) >= 0 and int(key) < 4:
			wins[int(key)] = int(_meta.victories_by_difficulty[key])
	var state := {"classes_won": _meta.classes_won, "best_act": _meta.best_act, "victories_by_tier": wins, "soulshard_purchases": _meta.soulshard_purchases_unlocked()}
	for row in ArchetypeUnlocks.rows(state, _meta.shards, _meta.unlocks):
		if str(row["id"]) in ["shield", "archer"]:
			continue
		var b := _btn("Unlock %s (%d)%s" % [row["title"], int(row["cost"]), " owned" if row["owned"] else ""])
		b.custom_minimum_size = Vector2(520, 48)
		b.disabled = not bool(row["can_unlock"])
		var cid := str(row["id"])
		b.pressed.connect(func() -> void:
			var outcome := ArchetypeUnlocks.buy(state, _meta.shards, _meta.unlocks, cid)
			if bool(outcome.get("applied", false)):
				_meta.shards = int(outcome["shards_after"])
				var grant := str(outcome["unlock_id"])
				if grant == "": grant = "class_" + cid
				if grant not in _meta.unlocks: _meta.unlocks.append(grant)
				_meta.save_meta()
				b.text = "UNLOCKED: %s" % str(row["title"])
				b.modulate = Color(1.4, 1.2, 0.6)
				await get_tree().create_timer(0.8).timeout
			_show_shard_shop())
		if b.disabled and not bool(row["owned"]):
			_add_lock(b)
		list.add_child(b)
	for id in Meta.UNLOCKS:
		if id.begins_with("class_"):
			continue
		var info: Dictionary = Meta.UNLOCKS[id]
		var owned: bool = _meta.has_unlock(id)
		var feat := int(info.get("feat_tier", -1))
		var feat_ok: bool = feat < 0 or wins[feat] >= 1
		var b2 := _btn("%s (%d)%s" % [info["title"], int(info["cost"]), " owned" if owned else ""])
		b2.custom_minimum_size = Vector2(520, 48)
		b2.disabled = owned or not feat_ok or _meta.shards < int(info["cost"])
		var uid: String = id
		b2.pressed.connect(func() -> void:
			if _meta.buy_unlock(uid):
				b2.text = "UNLOCKED: %s" % str(info["title"])
				b2.modulate = Color(1.4, 1.2, 0.6)
				await get_tree().create_timer(0.8).timeout
			_show_shard_shop())
		if b2.disabled and not owned:
			_add_lock(b2)
		list.add_child(b2)
	var back := _btn("Back")
	back.pressed.connect(func() -> void: _show_menu())
	_root.add_child(back)

func _show_classes(endless: bool) -> void:
	_clear()
	var stack := VBoxContainer.new()
	stack.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	stack.position = Vector2(-320, -232)
	stack.alignment = BoxContainer.ALIGNMENT_END
	_add_overlay(stack)
	var dev_names := ["Dev: OFF", "Dev: UNLOCK ALL", "Dev: GOD", "Dev: ASCENDED"]
	var dev_btn := _btn(dev_names[_dev], _dev > 0)
	dev_btn.custom_minimum_size = Vector2(0, 48)
	dev_btn.add_theme_font_size_override("font_size", 20)
	dev_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	dev_btn.pressed.connect(func() -> void:
		_dev = (_dev + 1) % 4
		_show_classes(endless))
	stack.add_child(dev_btn)
	var seed_btn := _btn("Seed: %d" % _seed)
	seed_btn.custom_minimum_size = Vector2(0, 48)
	seed_btn.add_theme_font_size_override("font_size", 20)
	seed_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	seed_btn.pressed.connect(func() -> void:
		_seed = randi_range(100000, 999999)
		_show_classes(endless))
	stack.add_child(seed_btn)
	var back_btn := _btn("Back")
	back_btn.custom_minimum_size = Vector2(0, 48)
	back_btn.add_theme_font_size_override("font_size", 20)
	back_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	back_btn.pressed.connect(func() -> void:
		_show_menu())
	stack.add_child(back_btn)
	var shard_tally := Button.new()
	shard_tally.text = str(_meta.shards)
	shard_tally.icon = load("res://assets/icons/soul_shard.png")
	shard_tally.expand_icon = true
	shard_tally.custom_minimum_size = Vector2(140, 56)
	shard_tally.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	shard_tally.position = Vector2(-160, 16)
	shard_tally.disabled = true
	shard_tally.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_overlay(shard_tally)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	_root.add_child(grid)
	var wins := [0, 0, 0, 0]
	for key in _meta.victories_by_difficulty:
		if int(key) >= 0 and int(key) < 4:
			wins[int(key)] = int(_meta.victories_by_difficulty[key])
	var state := {"classes_won": _meta.classes_won,
		"best_act": _meta.best_act, "victories_by_tier": wins, "soulshard_purchases": _meta.soulshard_purchases_unlocked()}
	for row in ArchetypeUnlocks.rows(state, _meta.shards, _meta.unlocks):
		var owned: bool = bool(row.get("owned", false)) or _dev > 0
		var label := str(row["title"])
		var b := _btn(label, endless and owned)
		var portrait_path := "res://assets/icons/portrait_%s.png" % label.to_lower()
		if ResourceLoader.exists(portrait_path):
			b.icon = load(portrait_path)
			b.expand_icon = true
		if not owned:
			_add_lock(b)
		if bool(row.get("can_unlock", false)):
			var smoke := ColorRect.new()
			smoke.name = "AffordableSmoke"
			smoke.mouse_filter = Control.MOUSE_FILTER_IGNORE
			smoke.set_anchors_preset(Control.PRESET_FULL_RECT)
			var mat := ShaderMaterial.new()
			mat.shader = load("res://assets/shaders/affordable_smoke.gdshader")
			smoke.material = mat
			b.add_child(smoke)
		b.custom_minimum_size = Vector2(320, 56)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.disabled = not owned
		var class_id := str(row["id"])
		b.pressed.connect(func() -> void:
			_meta.last_class = class_id
			_meta.run_endless = endless
			_meta.death_return = false
			_meta.world_seed = _seed
			_meta.save_meta()
			get_tree().change_scene_to_file("res://game/main.tscn"))
		grid.add_child(b)

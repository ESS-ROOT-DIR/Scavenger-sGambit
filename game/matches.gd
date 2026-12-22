extends Control
## Matches HUD, Micheal exact 2026-12-16: Acts, Endless,
## Difficulty, period. Acts screen: seed button, class
## buttons with lock icon. No dev tools in shipped code.
## Endless screen: same. Difficulty buttons restored
## 2026-12-20 (Micheal: slider verdict useless): four
## tiers stacked top right, gold padlocks on locked.
const Meta := preload("res://game/meta.gd")
const ArchetypeUnlocks := preload("res://game/archetype_unlocks.gd")
const FatScrollbar := preload("res://game/fat_scrollbar.gd")
const MusicLoop := preload("res://addons/music_loop/music_loop.gd")
const RunConfig := preload("res://game/run_config.gd")
const Companions := preload(
	"res://addons/companions/companions.gd")
const TitleBorder := preload(
	"res://addons/title_border/title_border.gd")
var _meta
var _root: VBoxContainer
var _seed := 0
var _overlays: Array = []
## Screen generation: a buy handler awaiting its
## UNLOCKED beat must not rebuild the shop over a
## screen the player already left for (round 26).
var _screen_gen := 0

## Shard count that can never amputate a screen.
## Micheal 2026-12-20: Play lost the shard shop and
## difficulty, Acts lost the classes. Mechanism: a
## stale meta.gd without effective_shards (partial
## pull / editor cache) script-errored mid-build and
## everything after the call never got built. Fall
## back to the raw count; the weekly wipe still
## applies at apply_weekly_season and at spend.
func _shards() -> int:
	if _meta != null and _meta.has_method("effective_shards"):
		return int(_meta.call("effective_shards"))
	return int(_meta.shards) if _meta != null else 0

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

## Default / last choice popped, Continue style
## (Micheal 2026-12-20 09:55, round 53 pages):
## purple depth, bright gold edge, shadow. Length
## flexes per button, height stays per type.
func _pop(b: Button) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.30, 0.12, 0.52, 0.96)
	st.border_color = Color(1.0, 0.84, 0.35)
	st.set_border_width_all(3)
	st.set_corner_radius_all(12)
	st.shadow_color = Color(0, 0, 0, 0.55)
	st.shadow_size = 8
	st.shadow_offset = Vector2(0, 4)
	for state in ["normal", "hover", "pressed", "focus",
			"disabled"]:
		b.add_theme_stylebox_override(state, st)
	b.add_theme_color_override(
		"font_color", Color(1.0, 0.94, 0.8))
	b.add_theme_color_override(
		"font_disabled_color", Color(1.0, 0.94, 0.8))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file("res://game/hub.tscn")

func _ready() -> void:
	get_tree().quit_on_go_back = false
	load("res://addons/save/settings.gd").load_and_apply()
	MusicLoop.make(self, "res://assets/audio/SG_Wait.mp3")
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
	# Vine gem border melds over art edges on all
	# three pages here (Micheal 2026-12-20 10:21):
	# match page, soul shard shop, archetype pick.
	# Layout keeps inside the 28 frame, inset 48.
	var border := TitleBorder.new()
	border.name = "MatchesBorder"
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	border.offset_left = 0
	border.offset_top = 0
	border.offset_right = 0
	border.offset_bottom = 0
	add_child(border)
	# Entry is match selection, always (Micheal
	# 2026-12-20 04:12): Play takes you to Acts /
	# Endless / Shard Shop / difficulty, never
	# straight to class selection. A stale
	# death-return flag clears here so it can
	# never hijack Play again.
	if _meta.death_return:
		_meta.death_return = false
		_meta.save_meta()
	_show_menu()


func _add_lock(btn: Button) -> void:
	var lock := TextureRect.new()
	lock.name = "LockIcon"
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
	_screen_gen += 1
	for child in _root.get_children():
		_root.remove_child(child)
		child.queue_free()
	for node in _overlays:
		if is_instance_valid(node) and node.get_parent() == self:
			remove_child(node)
			node.queue_free()
	_overlays.clear()

## Purple swirly smoke: something in there is buyable
## right now (Micheal 2026-12-20). Same smoke class
## unlocks wear; lit only when truly buyable, shard
## and difficulty/feat gates both respected.
func _add_smoke(b: Button) -> void:
	var smoke := ColorRect.new()
	smoke.name = "AffordableSmoke"
	smoke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	smoke.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/affordable_smoke.gdshader")
	smoke.material = mat
	b.add_child(smoke)


func _shard_shop_buyable() -> bool:
	var wins := [0, 0, 0, 0]
	for key in _meta.victories_by_difficulty:
		if int(key) >= 0 and int(key) < 4:
			wins[int(key)] = int(_meta.victories_by_difficulty[key])
	var state := {"classes_won": _meta.classes_won,
		"best_act": _meta.best_act,
		"victories_by_tier": wins,
		"soulshard_purchases": _meta.soulshard_purchases_unlocked()}
	for row in ArchetypeUnlocks.rows(state, _shards(), _meta.unlocks):
		if str(row["id"]) in ["shield", "archer"]:
			continue
		if bool(row.get("can_unlock", false)):
			return true
	for id in Meta.UNLOCKS:
		if id.begins_with("class_"):
			continue
		var info: Dictionary = Meta.UNLOCKS[id]
		if _meta.has_unlock(id):
			continue
		var feat := int(info.get("feat_tier", -1))
		var feat_ok: bool = feat < 0 or wins[feat] >= 1 \
			or _meta.soulshard_purchases_unlocked()
		if feat_ok and _shards() >= int(info["cost"]):
			return true
	return false


func _show_menu() -> void:
	_clear()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	_root.add_child(row)
	var acts := _btn("Acts")
	# Lengths flex, heights same per type; Acts is
	# the default choice, longer and popped.
	acts.custom_minimum_size = Vector2(340, 56)
	acts.add_theme_font_size_override("font_size", 26)
	_pop(acts)
	acts.pressed.connect(func() -> void: _show_classes(false))
	row.add_child(acts)
	var endless := _btn("Endless")
	endless.custom_minimum_size = Vector2(300, 56)
	# Endless lock (Micheal): locked before launch, unlocks
	# at first prestige. Lock icon on the button itself.
	endless.tooltip_text = _meta.endless_lock_text()
	if not _meta.endless_unlocked():
		endless.disabled = true
		_add_lock(endless)
	endless.pressed.connect(func() -> void: _show_classes(true))
	row.add_child(endless)
	var shop := _btn("Shard Shop (%d)" % _shards())
	shop.name = "ShardShopButton"
	shop.custom_minimum_size = Vector2(460, 56)
	shop.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if _shard_shop_buyable():
		_add_smoke(shop)
	shop.pressed.connect(func() -> void: _show_shard_shop())
	_root.add_child(shop)
	var diffs := VBoxContainer.new()
	diffs.name = "DifficultyButtons"
	diffs.anchor_left = 1.0
	diffs.anchor_right = 1.0
	diffs.offset_left = -348
	diffs.offset_right = -48
	diffs.offset_top = 48
	diffs.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	diffs.add_theme_constant_override("separation", 8)
	_add_overlay(diffs)
	# Sexy difficulty buttons (Micheal 2026-12-20):
	# four tiers stacked top right, gold padlock on
	# locked tiers, selected tier lit gold. Locked
	# tap refuses and names the gate. Difficulty
	# only, never rival count (surprise law).
	var gate := Label.new()
	gate.name = "DifficultyGate"
	gate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gate.custom_minimum_size = Vector2(300, 24)
	gate.add_theme_font_size_override("font_size", 18)
	gate.add_theme_color_override(
		"font_color", Color(1, 0.94, 0.8))
	for di in 4:
		var tier: String = Meta.DIFFICULTY_NAMES[di]
		var unlocked: bool = _meta.difficulty_unlocked(di)
		var selected: bool = clampi(_meta.difficulty, 0, 3) == di
		var db := _btn(tier)
		db.name = "Difficulty" + tier
		db.custom_minimum_size = Vector2(300, 52)
		if selected:
			# Last choice made, popped like Continue.
			_pop(db)
			db.add_theme_color_override(
				"font_color", Color(1.0, 0.88, 0.45))
		elif not unlocked:
			db.add_theme_color_override(
				"font_color", Color(0.62, 0.60, 0.66))
			_add_lock(db)
		var idx := di
		db.pressed.connect(func() -> void:
			if not _meta.difficulty_unlocked(idx):
				gate.text = "%s unlocks: beat %s." % [
					Meta.DIFFICULTY_NAMES[idx],
					Meta.DIFFICULTY_NAMES[idx - 1]]
				return
			_meta.difficulty = idx
			_meta.save_meta()
			_show_menu())
		diffs.add_child(db)
	diffs.add_child(gate)
	var back := _btn("Back")
	back.custom_minimum_size = Vector2(0, 48)
	back.anchor_left = 1.0
	back.anchor_right = 1.0
	back.anchor_top = 1.0
	back.anchor_bottom = 1.0
	back.offset_left = -218
	back.offset_right = -48
	back.offset_top = -96
	back.offset_bottom = -48
	back.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	back.grow_vertical = Control.GROW_DIRECTION_BEGIN
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://game/hub.tscn"))
	_add_overlay(back)

func _show_shard_shop() -> void:
	# Week boundary first: the shop never shows or spends
	# last week's shards after the reset (round fifteen).
	_meta.apply_weekly_season()
	_clear()
	var head := _btn("Soul Shards: %d" % _shards())
	head.disabled = true
	head.custom_minimum_size = Vector2(460, 56)
	head.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pop(head)
	_root.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(700, 500)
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
	for row in ArchetypeUnlocks.rows(state, _shards(), _meta.unlocks):
		if str(row["id"]) in ["shield", "archer"]:
			continue
		var b := _btn("Unlock %s (%d)%s" % [row["title"], int(row["cost"]), " owned" if row["owned"] else ""])
		b.custom_minimum_size = Vector2(600, 48)
		b.disabled = not bool(row["can_unlock"])
		b.modulate = Color(1.4, 1.2, 0.6) if bool(row["owned"]) \
			else Color(0.55, 1.0, 0.6) if not b.disabled \
			else Color.WHITE
		var cid := str(row["id"])
		b.pressed.connect(func() -> void:
			# Boundary at press: sitting in the shop
			# across the week must not spend stale shards.
			if _meta.apply_weekly_season():
				_show_shard_shop()
				return
			var outcome := ArchetypeUnlocks.buy(state, _meta.shards, _meta.unlocks, cid)
			if bool(outcome.get("applied", false)):
				_meta.shards = int(outcome["shards_after"])
				var grant := str(outcome["unlock_id"])
				if grant == "": grant = "class_" + cid
				if grant not in _meta.unlocks: _meta.unlocks.append(grant)
				_meta.save_meta()
				b.text = "UNLOCKED: %s" % str(row["title"])
				b.modulate = Color(1.4, 1.2, 0.6)
				var gen := _screen_gen
				await get_tree().create_timer(0.8).timeout
				if gen != _screen_gen:
					return
			_show_shard_shop())
		# Lock only while difficulty gate unmet
		# (Micheal 2026-12-20 09:10 EST): gate beaten
		# but shards short wears no lock; purchasable
		# wears the green highlight above.
		if not bool(row["owned"]) \
				and not bool(row.get("feat_met", true)):
			_add_lock(b)
		list.add_child(b)
	for id in Meta.UNLOCKS:
		if id.begins_with("class_"):
			continue
		var info: Dictionary = Meta.UNLOCKS[id]
		var owned: bool = _meta.has_unlock(id)
		var feat := int(info.get("feat_tier", -1))
		# Bundle promise: soulshard purchases buyable on
		# Normal, same predicate as the in-match store.
		var feat_ok: bool = feat < 0 or wins[feat] >= 1 \
			or _meta.soulshard_purchases_unlocked()
		var b2 := _btn("%s (%d): %s%s" % [info["title"], int(info["cost"]), info["desc"], " owned" if owned else ""])
		# Exact deal wraps: single-line rows clipped
		# title/cost and effect tail at phone width.
		b2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b2.add_theme_font_size_override("font_size", 20)
		b2.custom_minimum_size = Vector2(600, 72)
		# Lock icon sits at the right edge; reserve
		# its gutter so wrapped text never runs under it.
		for style_name in ["normal", "disabled", "pressed"]:
			var sb: StyleBox = b2.get_theme_stylebox(style_name)
			if sb is StyleBoxFlat:
				var dup: StyleBoxFlat = sb.duplicate()
				dup.content_margin_right = 56.0
				dup.content_margin_left = 16.0
				b2.add_theme_stylebox_override(style_name, dup)
		b2.disabled = owned or not feat_ok or _shards() < int(info["cost"])
		# Ready light: lit exactly when buyable, gold owned.
		b2.modulate = Color(1.4, 1.2, 0.6) if owned \
			else Color(0.55, 1.0, 0.6) if not b2.disabled \
			else Color.WHITE
		var uid: String = id
		b2.pressed.connect(func() -> void:
			# Refusal (weekly boundary wiped the shards)
			# refreshes too: lit button and stale balance
			# must not sit there lying.
			if _meta.buy_unlock(uid):
				b2.text = "UNLOCKED: %s" % str(info["title"])
				b2.modulate = Color(1.4, 1.2, 0.6)
				var gen := _screen_gen
				await get_tree().create_timer(0.8).timeout
				if gen != _screen_gen:
					return
			_show_shard_shop())
		if not owned and not feat_ok:
			_add_lock(b2)
		list.add_child(b2)
	var back := _btn("Back")
	back.custom_minimum_size = Vector2(260, 48)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func() -> void: _show_menu())
	_root.add_child(back)

func _show_classes(endless: bool) -> void:
	_clear()
	# Seed/Paste/Back fitted bottom right corner
	# (Micheal 2026-12-20), small, fat targets.
	var stack := VBoxContainer.new()
	stack.anchor_left = 1.0
	stack.anchor_right = 1.0
	stack.anchor_top = 1.0
	stack.anchor_bottom = 1.0
	stack.offset_left = -308
	stack.offset_right = -48
	stack.offset_top = -264
	stack.offset_bottom = -48
	stack.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stack.add_theme_constant_override("separation", 8)
	stack.alignment = BoxContainer.ALIGNMENT_END
	_add_overlay(stack)
	var seed_btn := _btn("Seed: %d (%s)" % [_seed,
		RunConfig.seed_code(_seed)])
	seed_btn.custom_minimum_size = Vector2(260, 48)
	seed_btn.add_theme_font_size_override("font_size", 20)
	seed_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	seed_btn.pressed.connect(func() -> void:
		_seed = randi_range(100000, 999999)
		_show_classes(endless))
	stack.add_child(seed_btn)
	# Copy the shareable code: same seed, same map, so a
	# friend can hunt the exact run (round 112).
	var copy_btn := _btn("Copy seed")
	copy_btn.name = "CopySeed"
	copy_btn.custom_minimum_size = Vector2(260, 48)
	copy_btn.add_theme_font_size_override("font_size", 20)
	copy_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	copy_btn.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(RunConfig.seed_code(_seed))
		copy_btn.text = "Seed copied: %s" \
			% RunConfig.seed_code(_seed))
	stack.add_child(copy_btn)
	# Paste a shared seed (decimal or code) from clipboard.
	var paste_btn := _btn("Paste seed")
	paste_btn.custom_minimum_size = Vector2(260, 48)
	paste_btn.add_theme_font_size_override("font_size", 20)
	paste_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	paste_btn.pressed.connect(func() -> void:
		var parsed := RunConfig.parse_seed_input(
			DisplayServer.clipboard_get())
		if parsed > 0:
			_seed = parsed
			_show_classes(endless)
		else:
			paste_btn.text = "No seed on clipboard")
	stack.add_child(paste_btn)
	var back_btn := _btn("Back")
	back_btn.custom_minimum_size = Vector2(260, 48)
	back_btn.add_theme_font_size_override("font_size", 20)
	back_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	back_btn.pressed.connect(func() -> void:
		_show_menu())
	stack.add_child(back_btn)
	var shard_tally := Button.new()
	shard_tally.text = str(_shards())
	shard_tally.icon = load("res://assets/icons/soul_shard.png")
	shard_tally.expand_icon = true
	shard_tally.custom_minimum_size = Vector2(140, 56)
	shard_tally.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	shard_tally.position = Vector2(-188, 48)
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
	for row in ArchetypeUnlocks.rows(state, _shards(), _meta.unlocks):
		var owned: bool = bool(row.get("owned", false))
		var label := str(row["title"])
		var b := _btn(label, endless and owned)
		var portrait_path := "res://assets/icons/portrait_%s.png" % label.to_lower()
		if ResourceLoader.exists(portrait_path):
			b.icon = load(portrait_path)
			b.expand_icon = true
		if not owned:
			_add_lock(b)
		if bool(row.get("can_unlock", false)):
			_add_smoke(b)
		b.custom_minimum_size = Vector2(320, 56)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.disabled = not owned
		var class_id := str(row["id"])
		if owned and class_id == _meta.last_class:
			# Last choice made, popped. Grid cells
			# stay one size, heights same per type.
			_pop(b)
		b.pressed.connect(func() -> void:
			_meta.last_class = class_id
			_meta.run_endless = endless
			_meta.death_return = false
			_meta.run_seed = _seed
			_meta.save_meta()
			# Flow (Micheal 2026-12-21 08:21 EST):
			# pick class, companion bought pick next,
			# then the timer starts in the match.
			if _meta.has_unlock("companion"):
				_show_companions(endless)
			else:
				get_tree().change_scene_to_file(
					"res://game/main.tscn"))
		grid.add_child(b)
## Companion page after class pick (Micheal
## 2026-12-21 08:21 EST): own clean bordered page,
## not a mess under the class grid. Pick launches
## the match; the countdown timer starts only then.
func _show_companions(endless: bool) -> void:
	_clear()
	if true:
		var head := Label.new()
		head.text = "Choose your companion"
		head.horizontal_alignment = \
			HORIZONTAL_ALIGNMENT_CENTER
		head.add_theme_font_size_override("font_size", 24)
		head.add_theme_color_override("font_color",
			Color(1.0, 0.9, 0.6))
		_root.add_child(head)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 18)
		_root.add_child(row)
		for kind in Companions.KINDS:
			var card: Dictionary = Companions.CARDS[kind]
			var b2 := _btn("%s — %s\n%s" % [
				card["title"], card["role"],
				card["blurb"]])
			b2.name = "CompanionCard_" + kind
			b2.custom_minimum_size = Vector2(320, 118)
			b2.add_theme_font_size_override("font_size", 19)
			var st := StyleBoxFlat.new()
			st.bg_color = Color(0.05, 0.03, 0.12, 0.88)
			st.border_color = card["color"]
			st.set_border_width_all(3)
			st.set_corner_radius_all(14)
			st.shadow_color = Color(0, 0, 0, 0.55)
			st.shadow_size = 6
			st.shadow_offset = Vector2(0, 3)
			b2.add_theme_stylebox_override("normal", st)
			if Companions.valid_kind(
					_meta.companion_choice) == kind:
				_pop(b2)
				var popped := b2.get_theme_stylebox(
					"normal").duplicate()
				popped.border_color = card["color"]
				popped.set_border_width_all(4)
				b2.add_theme_stylebox_override(
					"normal", popped)
			var pick: String = kind
			b2.pressed.connect(func() -> void:
				_meta.companion_choice = pick
				_meta.save_meta()
				get_tree().change_scene_to_file(
					"res://game/main.tscn"))
			row.add_child(b2)
	var back := _btn("Back")
	back.custom_minimum_size = Vector2(260, 48)
	back.size_flags_horizontal = \
		Control.SIZE_SHRINK_CENTER
	back.pressed.connect(
		func() -> void: _show_classes(endless))
	_root.add_child(back)

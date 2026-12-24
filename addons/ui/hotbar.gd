extends Control
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
## A 1-0 hotbar (ten slots) at the bottom of the screen, like Minecraft. Each slot
## holds one item, dragged from the bag. Press 1-9 on the keyboard, or
## tap a slot, to use what is in it: a weapon equips, a consumable (a
## bandage) is used. The slot shows the item icon and how many are left
## in the bag. When the bag runs out, the slot empties.
##
## Drag and drop: the bag's item icon provides the drag data (the item
## id), and a hotbar slot accepts it. A tap on a bag item selects it
## instead, and a tap on a hotbar slot then places the selected item
## there, so touch works even when a drag does not start.

signal slot_used(index: int, item_id: String)
signal consumable_requested(item_id: String)

const SLOT_COUNT := 4
const IconArt := preload("res://addons/ui/icon_art.gd")

var _slots: Array = []  # item ids, "" when empty
var _safe_left := 0.0
var _safe_right := 0.0
var _safe_bottom := 0.0

## Safe-area insets from the caller (notch / gesture
## bar). Zero insets reproduce authored geometry.
## Negative, NaN and inf insets clamp to 0.
func set_safe_insets(left: float, right: float, bottom: float) -> void:
	_safe_left = maxf(0.0, left) if is_finite(left) else 0.0
	_safe_right = maxf(0.0, right) if is_finite(right) else 0.0
	_safe_bottom = maxf(0.0, bottom) if is_finite(bottom) else 0.0
	_apply_layout()

## Current insets as (left, right, bottom).
func safe_insets() -> Vector3:
	return Vector3(_safe_left, _safe_right, _safe_bottom)
var _buttons: Array = []
## Touch bar: three quick slots above 8, 9, 0. Healing
## consumables only auto-fill here, the oh-shit buttons, so the
## main bar
## belongs to weapons from slot 1. Items move by tap-select:
## tap a touch slot, tap another to swap; a bag tap places.
const TOUCH_COUNT := 3
var _touch_slots: Array = []
var _touch_buttons: Array = []
var _touch_selected := -1
var _bag: Node
var _hero: Node3D
var _selected := ""  # the item id tapped in the bag, waiting for a slot
var _heal_ready_at := 0.0  # one second between healing items

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(SLOT_COUNT):
		_slots.append("")
		var slot := Button.new()
		slot.name = "Slot_%d" % (i + 1)
		slot.text = str((i + 1) % 10)
		slot.toggle_mode = false
		slot.custom_minimum_size = Vector2(56, 56)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		var idx := i
		slot.pressed.connect(func(): _on_slot_pressed(idx))
		add_child(slot)
		_buttons.append(slot)
	for i in range(TOUCH_COUNT):
		_touch_slots.append("")
		var touch := Button.new()
		touch.name = "Touch_%d" % (i + 1)
		touch.text = "+"
		touch.toggle_mode = false
		touch.custom_minimum_size = Vector2(56, 56)
		touch.mouse_filter = Control.MOUSE_FILTER_STOP
		var tidx := i
		touch.pressed.connect(func(): _on_touch_pressed(tidx))
		touch.gui_input.connect(func(event: InputEvent): _on_touch_gui(tidx, event))
		var sweep := ColorRect.new()
		sweep.name = "GcdSweep"
		sweep.color = Color(0.2, 1.0, 0.35, 0.55)
		sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sweep.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		sweep.visible = false
		touch.add_child(sweep)
		add_child(touch)
		_touch_buttons.append(touch)
	_apply_layout()

func bind(bag: Node, hero: Node3D) -> void:
	_bag = bag
	_hero = hero
	if _bag:
		_bag.changed.connect(_on_bag_changed)
	_auto_assign()
	_refresh()

func _on_bag_changed() -> void:
	_auto_assign()
	_refresh()

## Weapons are not in the bag, so crafting or picking one up may
## never fire bag.changed. Re-check ownership twice a second so a
## new sword or blowgun claims its slot without waiting for loot.
var _assign_wait := 0.0

func _process(delta: float) -> void:
	_update_gcd_sweep()
	_assign_wait -= delta
	if _assign_wait <= 0.0:
		_assign_wait = 0.5
		var before: Array = _slots.duplicate()
		var touch_before: Array = _touch_slots.duplicate()
		_auto_assign()
		if _slots != before or _touch_slots != touch_before:
			_refresh()

## Noticeable green sweep: fills bottom-up over the 1s global
## consumable cooldown on all three touch slots.
func _update_gcd_sweep() -> void:
	var remaining := clampf(GameClock.remaining(_heal_ready_at), 0.0, 1.0)
	for touch in _touch_buttons:
		var sweep: ColorRect = touch.get_node_or_null("GcdSweep")
		if sweep == null:
			continue
		sweep.visible = remaining > 0.0
		if sweep.visible:
			sweep.offset_top = -touch.size.y * (1.0 - remaining)
			sweep.offset_bottom = 0.0

func start_gcd() -> void:
	_heal_ready_at = GameClock.deadline(1.0)

## Consumable spot law (Micheal, 2026-12-18): bandages
## ALWAYS first consumable spot, cooked meat ALWAYS second.
## The spots are reserved, not first-empty: acquisition
## order, manual swaps, and bag placement can never move
## them, and they stay painted at zero so the thumb always
## knows where healing lives. Third spot is the brought
## meal always (Micheal 07:13), auto-eaten, tap eats now.
const CONSUMABLE_SPOTS := ["bandage", "cooked_meat", "brought_meal"]
var brought_meal_count := 0
func _auto_assign() -> void:
	if _bag == null:
		return
	for i in range(CONSUMABLE_SPOTS.size()):
		_touch_slots[i] = CONSUMABLE_SPOTS[i]
		for j in range(SLOT_COUNT):
			if _slots[j] == CONSUMABLE_SPOTS[i]:
				_slots[j] = ""
	if _hero != null:
		var abilities: Resource = _hero.get("abilities")
		if abilities != null:
			for w in abilities.weapons:
				if w == null:
					continue
				var wid := {"hunting_bow": "bow", "iron_bomb": "bomb", "mithril_rocket": "cluster_bomb"}.get(str(w.title).to_lower().replace(" ", "_"), str(w.title).to_lower().replace(" ", "_"))
				if wid == "fists":
					if _slots[0] == "":
						_slots[0] = "fists"
					continue
				if wid == "axe":
					_slots[1] = "axe"
				elif wid == "pickaxe":
					_slots[2] = "pickaxe"
				else:
					# Slot1 is the best weapon owned, never a
					# lower tier iterated later stealing it.
					var cur := str(_slots[0])
					var cur_dmg := -1.0
					for w2 in abilities.weapons:
						if {"hunting_bow": "bow", "iron_bomb": "bomb", "mithril_rocket": "cluster_bomb"}.get(str(w2.title).to_lower().replace(" ", "_"), str(w2.title).to_lower().replace(" ", "_")) == cur:
							cur_dmg = float(w2.damage)
					if float(w.damage) >= cur_dmg:
						_slots[0] = wid

## Place an item into a slot (0-8). Used by drag and drop, and by the
## tap-to-select fallback.
func set_slot(index: int, item_id: String) -> void:
	if index < 0 or index >= SLOT_COUNT:
		return
	if index == 3 and item_id != "" \
			and not item_id.ends_with("_armor"):
		return # slot4 armor only; "" clears (fresh run)
	pass # slot1 weapon
	_slots[index] = item_id
	_refresh()

func slot_item(index: int) -> String:
	if index < 0 or index >= SLOT_COUNT:
		return ""
	return _slots[index]

## The item id tapped in the bag, waiting for a hotbar slot. The bag
## calls this when an item icon is tapped.
func select_item(item_id: String) -> void:
	_selected = item_id

func _on_touch_pressed(index: int) -> void:
	if _touch_drag_moved:
		return
	if index < CONSUMABLE_SPOTS.size():
		_selected = ""
		_touch_selected = -1
		if _touch_slots[index] != "":
			_use_id(_touch_slots[index], 100 + index)
		return
	if _selected != "":
		_touch_slots[index] = _selected
		_selected = ""
		_refresh()
		return
	if _touch_selected >= 0 and _touch_selected != index:
		var held: String = _touch_slots[_touch_selected]
		_touch_slots[_touch_selected] = _touch_slots[index]
		_touch_slots[index] = held
		_touch_selected = -1
		_refresh()
		return
	# First tap uses the item. Long-press style move: tap an
	# empty slot after tapping a filled one swaps, handled above
	# when a selection is armed by _arm_touch_move.
	if _touch_slots[index] != "":
		_use_id(_touch_slots[index], 100 + index)

## Drag a touch item onto another touch slot to swap them.
## A plain tap still uses the item instantly.
var _touch_drag_from := -1
var _touch_drag_moved := false

func _on_touch_gui(index: int, event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_touch_drag_from = index
			_touch_drag_moved = false
		else:
			if _touch_drag_moved and _touch_drag_from == index:
				var mouse := get_global_mouse_position()
				for i in range(_touch_buttons.size()):
					if index < CONSUMABLE_SPOTS.size() or i < CONSUMABLE_SPOTS.size():
						continue
					if i != index and _touch_buttons[i].get_global_rect().has_point(mouse):
						var held: String = _touch_slots[index]
						_touch_slots[index] = _touch_slots[i]
						_touch_slots[i] = held
						_refresh()
						break
			_touch_drag_from = -1
			_touch_drag_moved = false
	elif event is InputEventMouseMotion and _touch_drag_from == index:
		if event.relative.length() > 2.0:
			_touch_drag_moved = true

func _on_slot_pressed(index: int) -> void:
	# Weapon/tool/armor slots are readouts, not
	# equip buttons (always-best law): tapping
	# axe/pickaxe used to equip the tool while
	# held art stayed best weapon (round 23).
	_selected = ""

## Use what is in the slot. A weapon equips; a consumable is used.
## Returns true when something happened. A weapon equips even when it is
## not in the bag, because weapons are equipped, not consumed; only a
## consumable needs to be in the bag to be used.
func _use(index: int) -> bool:
	# Keys 5-9/0 used to index past the 4 slots
	# (round twenty-three).
	if index < 0 or index >= SLOT_COUNT:
		return false
	return _use_id(_slots[index], index)

func _use_id(item_id: String, index: int) -> bool:
	if item_id == "":
		return false
	if _hero == null:
		return false
	# A weapon or tool: equip it by title, through the hero's attacker.
	# This comes first, because weapons are not in the bag.
	var attacker: Node = _hero.get_node_or_null("Attacker")
	var abilities: Resource = _hero.get("abilities")
	if attacker != null and abilities != null:
		var weapons: Array = abilities.weapons
		for i in range(weapons.size()):
			if {"hunting_bow": "bow", "iron_bomb": "bomb", "mithril_rocket": "cluster_bomb"}.get(str(weapons[i].title).to_lower().replace(" ", "_"), str(weapons[i].title).to_lower().replace(" ", "_")) == item_id.to_lower().replace(" ", "_"):
				attacker.weapon = weapons[i]
				slot_used.emit(index, item_id)
				_refresh()
				return true
	if item_id == "brought_meal":
		consumable_requested.emit(item_id)
		_refresh()
		return true
	if _bag == null:
		return false
	if _bag.count(item_id) <= 0:
		# The bag ran out: clear whichever slot held it, except
		# the reserved consumable spots, which never move.
		if index >= 100 and index - 100 >= CONSUMABLE_SPOTS.size():
			_touch_slots[index - 100] = ""
		elif index >= 0 and index < SLOT_COUNT:
			_slots[index] = ""
		_refresh()
		return false
	var item: Resource = _bag.items.get(item_id)
	if item == null:
		return false
	var heal := float(item.get("heal"))
	var heal_pct := float(item.get("heal_percent"))
	if heal > 0.0 or heal_pct > 0.0 or float(item.get("damage_mult")) > 1.0:
		if not GameClock.ready(_heal_ready_at):
			return false
		if item_id in ["cooked_meat", "bandage"]:
			# Main owns heal rules/GCD; hotbar only requests.
			# No stamp here: a refused bandage (full HP)
			# must not burn the cooldown.
			consumable_requested.emit(item_id)
			_refresh()
			return true
		_heal_ready_at = GameClock.deadline(1.0)
		# A consumable: use one, heal the hero. A percentage heals a
		# fraction of max health; a flat heal uses the item's heal.
		if _bag.remove(item_id, 1):
			var health: Node = _hero.get_node_or_null("Health")
			if health:
				var heal_amount := heal
				if heal_pct > 0.0:
					heal_amount = health.max_health * heal_pct
				health.health = minf(health.health + heal_amount, health.max_health)
			var dmult := float(item.get("damage_mult"))
			if dmult > 1.0 and _hero:
				var potion_attacker: Node = _hero.get_node_or_null("Attacker")
				if potion_attacker:
					potion_attacker.damage_scale *= dmult
					potion_attacker.secondary_damage_scale *= dmult
					get_tree().create_timer(float(item.get("damage_seconds")), false).timeout.connect(func():
						if is_instance_valid(potion_attacker):
							potion_attacker.damage_scale /= dmult
							potion_attacker.secondary_damage_scale /= dmult)
			slot_used.emit(index, item_id)
			_refresh()
			return true
	return false

## Drag and drop: a hotbar slot accepts an item id dragged from the bag.
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and str(data.get("item_id", "")) != ""

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var item_id := str(data.get("item_id", ""))
	if item_id == "":
		return
	# Find which slot this drop landed on, by the mouse position.
	var mouse := get_global_mouse_position()
	for i in range(_touch_buttons.size()):
		if i < CONSUMABLE_SPOTS.size():
			continue
		if _touch_buttons[i].get_global_rect().has_point(mouse):
			_touch_slots[i] = item_id
			_refresh()
			return
	for i in range(_buttons.size()):
		var button: Control = _buttons[i]
		if button.get_global_rect().has_point(mouse):
			set_slot(i, item_id)
			return

func _refresh() -> void:
	_auto_assign()
	for i in range(SLOT_COUNT):
		var button: Button = _buttons[i]
		var item_id: String = _slots[i]
		if item_id == "":
			var empty_art: Control = button.get_node_or_null("Art")
			if empty_art:
				empty_art.visible = false
			button.alignment = HORIZONTAL_ALIGNMENT_CENTER
			button.text = str((i + 1) % 10)
			button.remove_theme_stylebox_override("normal")
			button.remove_theme_color_override("font_color")
			continue
		# A weapon stays in its slot even when it is not in the bag,
		# because weapons are equipped, not consumed. Only a consumable
		# clears when the bag runs out.
		if _is_weapon(item_id):
			_paint(button, item_id, Color(0.55, 0.6, 0.7), -1)
			continue
		# Worn armor lives in slot4, not the bag: bag count 0
		# must never clear it (Atlas slot4 root).
		if item_id.ends_with("_armor"):
			_paint(button, item_id, Color(0.55, 0.6, 0.7), -1)
			continue
		if _bag == null:
			button.text = str((i + 1) % 10)
			continue
		var item: Resource = _bag.items.get(item_id)
		var count: int = _bag.count(item_id)
		if count <= 0:
			_slots[i] = ""
			button.text = str((i + 1) % 10)
			button.remove_theme_stylebox_override("normal")
			button.remove_theme_color_override("font_color")
			continue
		var color: Color = item.get("color") if item and item.get("color") else Color(0.8, 0.8, 0.8)
		_paint(button, item_id, color, count)
	_refresh_touch()

func _refresh_touch() -> void:
	for i in range(TOUCH_COUNT):
		var button: Button = _touch_buttons[i]
		var item_id: String = _touch_slots[i]
		if i < CONSUMABLE_SPOTS.size() and _bag != null:
			var fixed_item: Resource = _bag.items.get(item_id)
			var fixed_color: Color = fixed_item.get("color") if fixed_item and fixed_item.get("color") else Color(0.8, 0.8, 0.8)
			var fixed_count: int = brought_meal_count \
				if item_id == "brought_meal" else _bag.count(item_id)
			_paint(button, item_id, fixed_color, fixed_count)
			button.modulate = Color(1, 1, 1, 1) if fixed_count > 0 else Color(0.45, 0.45, 0.45, 0.7)
			continue
		button.modulate = Color(1, 1, 1, 1)
		if item_id == "" or _bag == null or _bag.count(item_id) <= 0:
			if item_id != "" and _bag != null and _bag.count(item_id) <= 0:
				_touch_slots[i] = ""
			var art: Control = button.get_node_or_null("Art")
			if art:
				art.visible = false
			button.alignment = HORIZONTAL_ALIGNMENT_CENTER
			button.text = "+"
			button.remove_theme_stylebox_override("normal")
			continue
		var item: Resource = _bag.items.get(item_id)
		var color: Color = item.get("color") if item and item.get("color") else Color(0.8, 0.8, 0.8)
		_paint(button, item_id, color, _bag.count(item_id))

## Paint a slot like an item icon: a rounded tile with the drawn
## art for the item or weapon, and the bag count when there is
## one. A filled slot shows no slot number; only an empty slot
## shows its number.
func _paint(button: Button, item_id: String, color: Color, count: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color.darkened(0.25)
	style.set_corner_radius_all(12)
	var equipped := false # armor never highlights (Micheal law)
	if _hero != null:
		var attacker: Node = _hero.get_node_or_null("Attacker")
		if attacker != null and attacker.weapon != null:
			equipped = not item_id.ends_with("_armor") and {"hunting_bow": "bow", "iron_bomb": "bomb", "mithril_rocket": "cluster_bomb"}.get(str(attacker.weapon.title).to_lower().replace(" ", "_"), str(attacker.weapon.title).to_lower().replace(" ", "_")) == item_id.to_lower().replace(" ", "_")
	style.border_color = Color(0.4, 1.0, 0.5) if equipped else color.lightened(0.35)
	style.set_border_width_all(4 if equipped else 2)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_stylebox_override("focus", style)
	var lum := 0.299 * color.r + 0.587 * color.g + 0.114 * color.b
	button.add_theme_color_override("font_color", Color(0.15, 0.15, 0.15) if lum > 0.6 else Color.WHITE)
	var art: Control = button.get_node_or_null("Art")
	if art == null:
		art = IconArt.new()
		art.name = "Art"
		button.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.offset_left = 6
	art.offset_top = 6
	art.offset_right = -6
	art.offset_bottom = -6
	art.setup(item_id, color)
	# No collage fallback, Micheal: missing icon shows blank.
	art.visible = false
	button.icon = null
	var icon_alias := {"iron_bomb": "bomb", "mithril_rocket": "mithril_rocket"}
	var icon_id: String = icon_alias.get(item_id.replace(" ", "_").replace("_ii", "").replace("_iii", ""), item_id.replace(" ", "_").replace("_ii", "").replace("_iii", ""))
	var icon_path := "res://assets/icons/%s.png" % icon_id
	if ResourceLoader.exists(icon_path):
		button.icon = load(icon_path)
		button.expand_icon = true
		art.visible = false
	if item_id.ends_with("_armor"):
		var tier := item_id.trim_suffix("_armor")
		var path := "res://assets/icons/armor_%s.png" % tier
		if ResourceLoader.exists(path):
			button.icon = load(path)
			button.expand_icon = true
			art.visible = false
	button.text = "x%d" % count if count >= 0 else ""
	button.alignment = HORIZONTAL_ALIGNMENT_RIGHT

## Whether an item id is a weapon the hero carries, by title.
func _is_weapon(item_id: String) -> bool:
	if _hero == null:
		return false
	var abilities: Resource = _hero.get("abilities")
	if abilities == null:
		return false
	for w in abilities.weapons:
		if w != null and {"hunting_bow": "bow", "iron_bomb": "bomb", "mithril_rocket": "cluster_bomb"}.get(str(w.title).to_lower().replace(" ", "_"), str(w.title).to_lower().replace(" ", "_")) == item_id.to_lower().replace(" ", "_"):
			return true
	return false

func _apply_layout() -> void:
	var s := get_viewport_rect().size
	var f: float = 1.0
	if s.x > s.y:
		f = 1.4
	var slot := 45.0 * f
	var gap := 6.0 * f
	var total := SLOT_COUNT * slot + (SLOT_COUNT - 1) * gap
	# Shifted left so the bar clears the right-thumb button
	# cluster instead of running underneath it.
	var x := _safe_left + (s.x - _safe_left - _safe_right - total) * 0.5 # 1-4 centered in safe rect
	var y := s.y - _safe_bottom - slot - 16.0 * f
	for i in range(_buttons.size()):
		var button: Control = _buttons[i]
		button.position = Vector2(x + i * (slot + gap), y)
		button.size = Vector2(slot, slot)
	for i in range(_touch_buttons.size()):
		var touch: Control = _touch_buttons[i]
		# Red box: above Dash, left of Skills/Craft.
		var k := f / 1.4
		var center := Vector2(s.x - _safe_right + (-512.0 + i * 71.0) * k, s.y - _safe_bottom - 240.0 * k)
		touch.position = center - Vector2(slot, slot) * 0.5
		touch.size = Vector2(slot, slot)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply_layout()

## Handle the 1-9 keys. The game calls this from its input, or the
## hotbar reads them itself when it has focus.
## Hidden hotbar (pause/settings/forced panel)
## takes no number keys.
func key_input_allowed() -> bool:
	return visible and is_visible_in_tree()

func _unhandled_key_input(event: InputEvent) -> void:
	if not key_input_allowed():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.keycode
		if key >= KEY_1 and key <= KEY_9:
			_use(int(key) - KEY_1)
		elif key == KEY_0:
			_use(9)

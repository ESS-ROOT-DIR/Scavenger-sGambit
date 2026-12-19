extends Control
const FatSlider := preload(
	"res://addons/fat_slider/fat_slider.gd")
## Paused, and game over. Same buttons, different title.
## Buttons are 2x in landscape, 1x in portrait, and re-scale on rotation.
## The hub for the panels: Skills, Crafting, Bag, Settings, and the save slots.

signal resume_pressed
signal save_pressed
signal quit_pressed
signal skills_pressed
signal crafting_pressed
signal bag_pressed
signal shop_pressed
signal settings_pressed
signal controls_pressed
signal slot_changed(slot: int)
signal add_friendly_pressed
signal friendly_fire_toggled(on: bool)
signal add_neutral_pressed
signal add_enemy_pressed(aggression: float)
signal stacking_toggled(on: bool)
signal trace_toggled(on: bool)
signal peers_block_toggled(on: bool)
signal auto_sell_toggled(on: bool)
signal move_ui_pressed
signal spectate_killer_toggled(on: bool)

var slot := 1
var _title: Label
var _panel: PanelContainer
var _box: VBoxContainer
var _buttons: Array[Button] = []
var _save_button: Button
var _slot_buttons: Array[Button] = []
var _aggression_slider: HSlider
var friendly_fire := false
var _ff_button: Button
var _aggression_label: Label
var _stacking_button: Button
var stacking := false
var _trace_button: Button
var trace := false
var _peers_block_button: Button
var peers_block := false
var _auto_sell_button: Button
var auto_sell := true
var _localizer: Node
var _title_key := "PAUSED"
var _slot_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(scroll)
	_box = VBoxContainer.new()
	_box.name = "Box"
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_box)
	_title = Label.new()
	_title.name = "Title"
	_title.text = "Paused"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_title)
	_add_button("Resume", "Resume", func(): resume_pressed.emit())
	_save_button = _add_button("Save", "Save", func(): save_pressed.emit())
	_add_slot_row()
	_add_button("Skills", "Skills", func(): skills_pressed.emit())
	_add_button("Crafting", "Crafting", func(): crafting_pressed.emit())
	_add_button("Bag", "Bag", func(): bag_pressed.emit())
	_add_button("Shop", "Shop", func(): shop_pressed.emit())
	_add_button("Settings", "Settings", func(): settings_pressed.emit())
	_add_button("Controls", "Controls", func(): controls_pressed.emit())
	# Bring another player in through the net door, in one of three
	# stances: friendly hunts foes beside you, neutral minds its own
	# business so you can follow and watch it, enemy hunts you. Tap
	# again for another. These are NPC players mocked through the
	# pipe. The real transport exists (addons/net) but this menu
	# does not join a real player; that wiring is the game's.
	_add_button("AddFriendly", "Add Friendly Player", func(): add_friendly_pressed.emit())
	_add_button("AddNeutral", "Add Neutral Player", func(): add_neutral_pressed.emit())
	_add_button("AddEnemy", "Add Enemy Player", func(): add_enemy_pressed.emit(_aggression_slider.value))
	_add_aggression_row()
	# Stacking: whether bodies can rest on each other's heads. On is
	# plain capsule physics (riding heads, boxing in). Off makes
	# heads slippery, so a body that lands on another slides off.
	# Flip it mid-round and feel both.
	_ff_button = _add_button("FriendlyFire", "Friendly Fire: Off", func():
		friendly_fire = not friendly_fire
		_ff_button.text = "Friendly Fire: On" if friendly_fire else "Friendly Fire: Off"
		friendly_fire_toggled.emit(friendly_fire))
	_stacking_button = _add_button("Stacking", "Stacking: Off", func():
		stacking = not stacking
		_stacking_button.text = "Stacking: Off" if stacking else "Stacking: Off"
		stacking_toggled.emit(stacking))
	# Trace: watch the hero Brain decide, live on screen. The last
	# few decisions with their context, so Auto stops being a black
	# box while you test it.
	_trace_button = _add_button("Trace", "Brain Trace: Off", func():
		trace = not trace
		_trace_button.text = "Brain Trace: On" if trace else "Brain Trace: Off"
		trace_toggled.emit(trace))
	# Peers and the stage clear: off means when only spawned
	# players are left, the stage advances. On means an enemy
	# player must die first. Friendly and neutral never block.
	_peers_block_button = _add_button("PeersBlock", "Peers Block Stage: Off", func():
		peers_block = not peers_block
		_peers_block_button.text = "Peers Block Stage: On" if peers_block else "Peers Block Stage: Off"
		peers_block_toggled.emit(peers_block))
	_auto_sell_button = _add_button("AutoSell", "Auto-Sell on Clear: On", func():
		auto_sell = not auto_sell
		_auto_sell_button.text = "Auto-Sell on Clear: On" if auto_sell else "Auto-Sell on Clear: Off"
		auto_sell_toggled.emit(auto_sell))
	var spectate := [true]
	var spectate_button := _add_button("SpectateKiller", "Spectate Killer: On", func():
		spectate[0] = not spectate[0]
		spectate_killer_toggled.emit(spectate[0]))
	spectate_button.pressed.connect(func():
		spectate_button.text = "Spectate Killer: On" if spectate[0] else "Spectate Killer: Off")
	_add_button("MoveUI", "Move UI", func(): move_ui_pressed.emit())
	_add_button("QuitToMenu", "Quit to Menu", func(): quit_pressed.emit())
	set_slot(slot)
	_apply_scale()
	get_viewport().size_changed.connect(_apply_scale)

func set_title(text: String) -> void:
	_title_key = ""
	_title.text = text

func set_title_key(key: String) -> void:
	_title_key = key
	_apply_locale()

func bind_localizer(localizer: Node) -> void:
	_localizer = localizer
	localizer.locale_changed.connect(func(_code): _apply_locale())
	_apply_locale()

func _apply_locale() -> void:
	if _localizer == null:
		return
	if _title_key != "":
		_title.text = _localizer.text(_title_key)
	for b in _buttons:
		match b.name:
			"Resume":
				b.text = _localizer.text("RESUME")
			"Save":
				b.text = "%s (Slot %d)" % [_localizer.text("SAVE"), slot]
			"Skills":
				b.text = _localizer.text("SKILLS")
			"Crafting":
				b.text = _localizer.text("CRAFTING")
			"Bag":
				b.text = _localizer.text("BAG")
			"Settings":
				b.text = _localizer.text("SETTINGS")
			"QuitToMenu":
				b.text = _localizer.text("QUIT_TO_MENU")
	if _slot_label:
		_slot_label.text = _localizer.text("SAVE_SLOT")

func set_slot(n: int) -> void:
	slot = clampi(n, 1, 3)
	_save_button.text = "Save (Slot %d)" % slot
	if _localizer:
		_save_button.text = "%s (Slot %d)" % [_localizer.text("SAVE"), slot]
	for i in range(_slot_buttons.size()):
		_slot_buttons[i].disabled = (i + 1 == slot)

func _add_button(node_name: String, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.pressed.connect(on_press)
	_box.add_child(b)
	_buttons.append(b)
	return b

## The enemy aggression slider: how readily an enemy player comes
## for you. 0 never initiates (it only fights back), 1 always does.
## The value rides with the Add Enemy tap, so each enemy can be
## spawned hotter or colder than the last.
func _add_aggression_row() -> void:
	var row := HBoxContainer.new()
	row.name = "AggressionRow"
	_box.add_child(row)
	var label := Label.new()
	label.name = "AggressionLabel"
	label.text = "Enemy aggression"
	row.add_child(label)
	_aggression_slider = HSlider.new()
	_aggression_slider.name = "AggressionSlider"
	_aggression_slider.min_value = 0.0
	_aggression_slider.max_value = 1.0
	_aggression_slider.step = 0.05
	_aggression_slider.value = 0.5
	_aggression_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FatSlider.apply(_aggression_slider)
	row.add_child(_aggression_slider)
	_aggression_label = Label.new()
	_aggression_label.name = "AggressionValue"
	_aggression_label.text = "50%"
	row.add_child(_aggression_label)
	_aggression_slider.value_changed.connect(func(v): _aggression_label.text = "%d%%" % int(round(v * 100.0)))

func _add_slot_row() -> void:
	var row := HBoxContainer.new()
	row.name = "SlotRow"
	_box.add_child(row)
	var label := Label.new()
	label.name = "SlotLabel"
	label.text = "Save slot"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_slot_label = label
	for n in [1, 2, 3]:
		var b := Button.new()
		b.text = str(n)
		b.pressed.connect(func(): set_slot(n); slot_changed.emit(n))
		row.add_child(b)
		_slot_buttons.append(b)

func _apply_scale() -> void:
	var f: float = UiScale.factor(get_viewport_rect().size)
	_box.add_theme_constant_override("separation", int(16 * f))
	_title.add_theme_font_size_override("font_size", int(40 * f))
	for b in _buttons:
		b.custom_minimum_size = Vector2(320 * f, 64 * f)
		b.add_theme_font_size_override("font_size", int(24 * f))
	for b in _slot_buttons:
		b.custom_minimum_size = Vector2(72 * f, 56 * f)
		b.add_theme_font_size_override("font_size", int(22 * f))
	for label in _box.find_children("*", "Label", true, false):
		label.add_theme_font_size_override("font_size", int(22 * f))
	_fit_panel.call_deferred()

## Size the panel to the button list, clamped to the viewport, so the list
## scrolls in landscape instead of running off the bottom.
func _fit_panel() -> void:
	var vp := get_viewport_rect().size
	var f: float = UiScale.factor(vp)
	var w := minf(560.0 * f, vp.x - 48.0)
	# Measure the list at the panel width, so wrapped labels do not inflate
	# the height by measuring at their narrowest.
	_box.custom_minimum_size = Vector2(w, 0)
	var content := _box.get_combined_minimum_size()
	var h := minf(content.y, vp.y - 48.0)
	h = maxf(h, 120.0 * f)
	_panel.offset_left = -w / 2.0
	_panel.offset_right = w / 2.0
	_panel.offset_top = -h / 2.0
	_panel.offset_bottom = h / 2.0

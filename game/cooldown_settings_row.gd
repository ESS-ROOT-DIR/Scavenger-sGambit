extends HBoxContainer
## Settings row for cooldown display style. One row, existing
## settings scroll box, 56px touch target (above 44 floor).
## Emits changed(config) on pick; caller applies + saves via
## CooldownConfig. Colors ride along in config; picker for
## colors is a later slice, reset restores defaults here.
signal changed(config)

const CooldownConfig := preload("res://game/cooldown_config.gd")

var _config = CooldownConfig.new()
var _picker: OptionButton

func _ready() -> void:
	custom_minimum_size.y = 56.0
	var label := Label.new()
	label.text = "Cooldown display"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	_picker = OptionButton.new()
	_picker.custom_minimum_size = Vector2(220, 56)
	for style in CooldownConfig.STYLES:
		_picker.add_item(style.capitalize(), CooldownConfig.STYLES.find(style))
	_picker.item_selected.connect(_on_pick)
	add_child(_picker)
	refresh()

func bind(config) -> void:
	_config = config
	refresh()

func refresh() -> void:
	if _picker:
		_picker.select(CooldownConfig.STYLES.find(_config.style))

func _on_pick(index: int) -> void:
	_config.style = CooldownConfig.STYLES[index]
	changed.emit(_config)

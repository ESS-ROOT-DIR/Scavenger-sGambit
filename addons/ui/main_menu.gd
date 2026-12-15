extends Control
## Title plus Single Player, Multiplayer, Co-op, Continue (hidden
## until set_can_continue), Settings, and Quit. The three mode
## buttons each emit their own signal and then play_pressed, so a
## game listening to both hears two signals per tap. Emits signals;
## the game decides what they do.
## Buttons are 2x in landscape, 1x in portrait, and re-scale on rotation.

signal play_pressed
signal single_pressed
signal multi_pressed
signal coop_pressed
signal continue_pressed
signal settings_pressed
signal quit_pressed

var _title: Label
var _box: VBoxContainer
var _buttons: Array[Button] = []
var _continue_button: Button
var _localizer: Node

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var art := ColorRect.new()
	art.name = "Artwork"
	art.color = Color(0.08, 0.18, 0.28, 0.92)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(art)
	var sun := Label.new()
	sun.text = "SCAVENGER'S GAMBIT"
	sun.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sun.add_theme_font_size_override("font_size", 64)
	sun.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	sun.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	add_child(sun)
	_box = VBoxContainer.new()
	_box.name = "Box"
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(_box)
	_title = Label.new()
	_title.name = "Title"
	_title.text = "Play Matches / Homestead / Store / Classes"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_title)
	var single := Button.new()
	single.name = "SinglePlayer"
	single.text = "Play Matches"
	single.pressed.connect(func(): single_pressed.emit(); play_pressed.emit())
	_box.add_child(single)
	_buttons.append(single)
	var multi := Button.new()
	multi.name = "Homestead Farm"
	multi.text = "Homestead Farm"
	multi.pressed.connect(func(): multi_pressed.emit(); play_pressed.emit())
	_box.add_child(multi)
	_buttons.append(multi)
	var coop := Button.new()
	coop.name = "Coop"
	coop.text = "Store"
	coop.pressed.connect(func(): coop_pressed.emit(); play_pressed.emit())
	_box.add_child(coop)
	_buttons.append(coop)
	_continue_button = Button.new()
	_continue_button.name = "Continue"
	_continue_button.text = "Continue"
	_continue_button.pressed.connect(func(): continue_pressed.emit())
	_continue_button.visible = false
	_box.add_child(_continue_button)
	_buttons.append(_continue_button)
	var settings := Button.new()
	settings.name = "Settings"
	settings.text = "Settings"
	settings.pressed.connect(func(): settings_pressed.emit())
	_box.add_child(settings)
	_buttons.append(settings)
	var quit := Button.new()
	quit.name = "Quit"
	quit.text = "Quit"
	quit.pressed.connect(func(): quit_pressed.emit())
	_box.add_child(quit)
	_buttons.append(quit)
	_apply_scale()
	get_viewport().size_changed.connect(_apply_scale)

func set_title(text: String) -> void:
	_title.text = text

func set_can_continue(can: bool) -> void:
	_continue_button.visible = can

func bind_localizer(localizer: Node) -> void:
	_localizer = localizer
	localizer.locale_changed.connect(func(_code): _apply_locale())
	_apply_locale()

func _apply_locale() -> void:
	if _localizer == null:
		return
	_title.text = _localizer.text("TITLE")
	for b in _buttons:
		match b.name:
			"SinglePlayer":
				b.text = _localizer.text("SINGLE")
			"Homestead Farm":
				b.text = _localizer.text("MULTI")
			"Coop":
				b.text = _localizer.text("COOP")
			"Continue":
				b.text = _localizer.text("CONTINUE")
			"Settings":
				b.text = _localizer.text("SETTINGS")
			"Quit":
				b.text = _localizer.text("QUIT")

func _apply_scale() -> void:
	var f: float = UiScale.factor(get_viewport_rect().size)
	_box.add_theme_constant_override("separation", int(16 * f))
	_title.add_theme_font_size_override("font_size", int(48 * f))
	for b in _buttons:
		b.custom_minimum_size = Vector2(320 * f, 64 * f)
		b.add_theme_font_size_override("font_size", int(24 * f))

extends Control
## Cartridge loading screen, Micheal's sequence: hit RUN,
## MDL logo image pops up for 3 seconds, LX "Little Xtra"
## video plays, game starts. Assets from RookStash on his
## phone (LX.mp4 converted to OGV, Godot's video format).
## Any key/tap skips the current stage; skipping the
## video starts the game. finished emits exactly once.

signal finished

const IMAGE_SECONDS := 3.0
const IMAGE_PATH := "res://assets/boot/mdl_logo.jpg"
const VIDEO_PATH := "res://assets/boot/lx_loading.ogv"

var stage := "idle"  # idle | image | video | done
var _time := 0.0
var _image: TextureRect
var _video: VideoStreamPlayer
var _label: Label

func _ready() -> void:
	_build()

func _build() -> void:
	if _image != null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_image = TextureRect.new()
	_image.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(IMAGE_PATH):
		_image.texture = load(IMAGE_PATH)
	add_child(_image)
	_video = VideoStreamPlayer.new()
	_video.expand = true
	if ResourceLoader.exists(VIDEO_PATH):
		_video.stream = load(VIDEO_PATH)
	add_child(_video)
	_video.finished.connect(_finish)
	_label = Label.new()
	_label.text = "LOADING..."
	_label.add_theme_font_size_override("font_size", 26)
	_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_label.position = Vector2(-70, -64)
	add_child(_label)
	visible = false

func play() -> void:
	_build()
	stage = "image"
	_time = 0.0
	visible = true
	_image.visible = true
	_video.visible = false
	_label.visible = true
	queue_redraw()

func _start_video() -> void:
	stage = "video"
	# Square, centered, normalized: never stretched.
	var vp := get_viewport_rect().size
	var side := minf(vp.x, vp.y) * 0.94
	_video.size = Vector2(side, side)
	_video.position = (vp - Vector2(side, side)) * 0.5
	queue_redraw()
	_image.visible = false
	_video.visible = true
	_label.visible = false
	if _video.stream:
		_video.play()
	else:
		_finish()

func skip() -> void:
	match stage:
		"image":
			_start_video()
		"video":
			_finish()

func _finish() -> void:
	if stage == "done" or stage == "idle":
		return
	stage = "done"
	if _video and _video.is_playing():
		_video.stop()
	visible = false
	finished.emit()

func _process(delta: float) -> void:
	if stage == "image":
		_time += delta
		if _time >= IMAGE_SECONDS:
			_start_video()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size),
		Color(0.96, 0.94, 0.90) if stage == "image"
		else Color.BLACK)

func _gui_input(event: InputEvent) -> void:
	if stage in ["image", "video"] \
			and event is InputEventMouseButton \
			and event.pressed:
		skip()

func _unhandled_input(event: InputEvent) -> void:
	if stage in ["image", "video"] \
			and event is InputEventKey and event.pressed:
		skip()
		get_viewport().set_input_as_handled()

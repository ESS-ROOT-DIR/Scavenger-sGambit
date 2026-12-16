extends Control
## ESS ROOT boot logo: original loading ident before every
## cartridge game, in the spirit of a console boot screen.
## A root system grows under a ring, ESS ROOT letters rise,
## a shine sweeps, a procedural chime plays (generated
## AudioStreamWAV, no audio files), then finished emits
## and the caller launches the game. Any key/tap skips.
##
## Timeline is a pure function of t (phase_at), so pins
## and screenshots stage exact moments.

signal finished

const DURATION := 2.6
const SAMPLE_RATE := 22050

var _time := 0.0
var _playing := false
var _player: AudioStreamPlayer

## Pure timeline: grow 0-0.9, letters 0.7-1.5, shine
## 1.4-2.0, hold, fade 2.25-2.6.
static func phase_at(t: float) -> Dictionary:
	return {
		"grow": clampf(t / 0.9, 0.0, 1.0),
		"letters": clampf((t - 0.7) / 0.8, 0.0, 1.0),
		"shine": clampf((t - 1.4) / 0.6, 0.0, 1.0),
		"fade": clampf((t - 2.25) / 0.35, 0.0, 1.0),
		"done": t >= DURATION,
	}

## Original chime: root-deep swell, then a bright
## four-note rise (E G B E), soft decay. Generated PCM.
static func chime_wav() -> AudioStreamWAV:
	var seconds := 2.4
	var frames := int(SAMPLE_RATE * seconds)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var notes := [[0.15, 82.4, 1.6], [0.7, 329.6, 1.2],
		[0.95, 392.0, 1.1], [1.2, 493.9, 1.0],
		[1.45, 659.3, 0.95]]
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var sample := 0.0
		for note in notes:
			var start := float(note[0])
			if t < start:
				continue
			var local := t - start
			var env := exp(-local * 2.2) \
				* clampf(local / 0.03, 0.0, 1.0)
			var freq := float(note[1])
			sample += sin(TAU * freq * local) * env * 0.32
			sample += sin(TAU * freq * 2.0 * local) \
				* env * 0.10
		sample = clampf(sample, -0.9, 0.9)
		var value := int(sample * 32767.0)
		data.encode_s16(i * 2, value)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_player = AudioStreamPlayer.new()
	add_child(_player)
	visible = false

func play() -> void:
	_time = 0.0
	_playing = true
	visible = true
	if _player and is_inside_tree():
		_player.stream = chime_wav()
		_player.play()
	queue_redraw()

## Stage an exact moment (screenshots, pins).
func stage(t: float) -> void:
	_time = t
	_playing = true
	visible = true
	queue_redraw()

func skip() -> void:
	if _playing:
		_finish()

func _finish() -> void:
	_playing = false
	visible = false
	if _player and _player.playing:
		_player.stop()
	finished.emit()

func _process(delta: float) -> void:
	if not _playing:
		return
	_time += delta
	if phase_at(_time)["done"]:
		_finish()
		return
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if _playing and event is InputEventMouseButton \
			and event.pressed:
		skip()

func _unhandled_input(event: InputEvent) -> void:
	if _playing and event is InputEventKey and event.pressed:
		skip()
		get_viewport().set_input_as_handled()

func _draw() -> void:
	var view := get_viewport_rect().size
	var phase := phase_at(_time)
	var alpha := 1.0 - float(phase["fade"])
	draw_rect(Rect2(Vector2.ZERO, view),
		Color(0.015, 0.03, 0.025, alpha))
	var center := Vector2(view.x * 0.5, view.y * 0.40)
	var grow := float(phase["grow"])
	var ease := 1.0 - pow(1.0 - grow, 3.0)
	var ring_r := 118.0 * ease
	var gold := Color(0.95, 0.78, 0.35, alpha)
	var green := Color(0.35, 0.95, 0.5, alpha)
	# Ring, drawn as an arc that closes as roots grow.
	if ring_r > 4.0:
		draw_arc(center, ring_r, -PI * 0.5,
			-PI * 0.5 + TAU * ease, 64, gold, 5.0)
		draw_arc(center, ring_r * 0.92, -PI * 0.5,
			-PI * 0.5 + TAU * ease, 64,
			Color(gold, alpha * 0.35), 2.0)
	# Trunk rising, canopy dots, roots spreading below.
	var trunk_top := center + Vector2(0, -62.0 * ease)
	draw_line(center + Vector2(0, 26), trunk_top,
		Color(0.55, 0.4, 0.24, alpha), 11.0 * ease + 1.0)
	for i in 7:
		var a := -PI * 0.85 + float(i) * PI * 0.28
		var leaf_at := trunk_top + Vector2(cos(a),
			sin(a) * 0.72) * 44.0 * ease
		draw_circle(leaf_at, (13.0 - float(i % 3) * 2.5)
			* ease, Color(green, alpha * 0.9))
		draw_line(trunk_top, leaf_at,
			Color(0.4, 0.32, 0.2, alpha), 3.5)
	for i in 5:
		var spread := (float(i) - 2.0) / 2.0
		var root_end := center + Vector2(spread * 86.0,
			86.0 - absf(spread) * 26.0) * ease \
			+ Vector2(0, 20)
		var mid := center + Vector2(spread * 34.0, 58.0) \
			* ease + Vector2(0, 20)
		draw_line(center + Vector2(0, 24), mid,
			Color(0.62, 0.46, 0.28, alpha), 6.0)
		draw_line(mid, root_end,
			Color(0.62, 0.46, 0.28, alpha), 3.5)
		draw_circle(root_end, 4.5 * ease, gold)
	# Letters rise with a shine sweep.
	var letters := float(phase["letters"])
	if letters > 0.0:
		var font: Font = ThemeDB.fallback_font
		var rise := (1.0 - letters) * 26.0
		var y := center.y + 196.0 + rise
		draw_string(font, Vector2(2, y + 3), "ESS ROOT",
			HORIZONTAL_ALIGNMENT_CENTER, view.x, 72,
			Color(0, 0, 0, alpha * letters * 0.7))
		draw_string(font, Vector2(0, y), "ESS ROOT",
			HORIZONTAL_ALIGNMENT_CENTER, view.x, 72,
			Color(0.96, 0.94, 0.88, alpha * letters))
		var shine := float(phase["shine"])
		if shine > 0.0 and shine < 1.0:
			var sx := view.x * (0.34 + shine * 0.32)
			for i in 3:
				draw_line(Vector2(sx + float(i) * 9.0,
						y - 58),
					Vector2(sx - 18.0 + float(i) * 9.0, y),
					Color(1, 1, 1, alpha * 0.35
						* sin(shine * PI)), 3.0)
		draw_string(font, Vector2(0, y + 42),
			"G R O W   Y O U R   W O R L D",
			HORIZONTAL_ALIGNMENT_CENTER, view.x, 21,
			Color(green, alpha * letters * 0.9))

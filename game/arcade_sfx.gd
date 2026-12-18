extends Node
## Procedural cartridge SFX: short synthesized blips,
## no audio assets. One player per scene, event-driven.

var _player: AudioStreamPlayer
var _cache := {}

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "SFX"
	add_child(_player)

func play_event(e: Dictionary) -> void:
	var kind := str(e.get("kind", ""))
	var name := str(e.get("name", ""))
	match kind:
		"sound":
			match name:
				"shoot": _tone(880.0, 0.07, 0.25, -500.0)
				"explode": _tone(160.0, 0.18, 0.4, -90.0)
				"ship_down": _tone(220.0, 0.4, 0.4, -160.0)
				"pepper": _tone(1200.0, 0.09, 0.25, 500.0)
				"drop": _tone(500.0, 0.12, 0.3, -300.0)
				"pop": _tone(700.0, 0.08, 0.35, 600.0)
				_: _tone(660.0, 0.08, 0.25, 0.0)
		"score": _tone(990.0, 0.09, 0.3, 300.0)
		"powerup": _tone(660.0, 0.16, 0.35, 660.0)
		"captured": _tone(440.0, 0.35, 0.35, -220.0)
		"rescued": _tone(880.0, 0.25, 0.35, 440.0)
		"life_lost": _tone(300.0, 0.3, 0.4, -180.0)
		"level_clear": _tone(784.0, 0.3, 0.35, 392.0)
		"game_over": _tone(392.0, 0.5, 0.4, -196.0)

func _tone(freq: float, seconds: float, volume: float,
		slide: float) -> void:
	var key := "%d_%d_%d" % [int(freq), int(seconds * 100),
		int(slide)]
	if not _cache.has(key):
		var rate := 22050
		var frames := int(rate * seconds)
		var data := PackedByteArray()
		data.resize(frames * 2)
		for i in frames:
			var t := float(i) / rate
			var f := freq + slide * (t / seconds)
			var env := 1.0 - t / seconds
			var sample := sin(TAU * f * t) * volume * env
			data.encode_s16(i * 2, int(sample * 32767.0))
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = rate
		stream.data = data
		_cache[key] = stream
	_player.stream = _cache[key]
	_player.play()

extends RefCounted
## Looped scene music, one owner. Menu tracks used to play
## once and leave silence (diagnostic 2026-12-18): the MP3
## imports ship loop=false, and title/hub/matches never
## restarted them. This builds the player, duplicates the
## stream before flipping loop on (the cached import is
## shared; mutating it would leak looping into every other
## consumer, rain included), and restarts on finished as a
## belt-and-suspenders for streams that cannot loop.
## Caller owns when music starts; pass autostart=false and
## call play() at the reveal tick like matches do.

## Routing to a bus that does not exist yet silently
## stays on Master. Create it first, send to Master;
## settings apply owns the volume after that.
static func ensure_bus(bus: String) -> void:
	if AudioServer.get_bus_index(bus) < 0:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus)
		AudioServer.set_bus_send(idx, "Master")

static func make(parent: Node, path: String,
		bus: String = "Music",
		autostart: bool = true,
		looped: bool = true) -> AudioStreamPlayer:
	ensure_bus(bus)
	var player := AudioStreamPlayer.new()
	player.bus = bus
	parent.add_child(player)
	set_track(player, path, looped)
	if autostart and player.stream != null:
		player.play()
	return player

## Swap the track on an existing player, looped. Returns
## false when the file is missing; the old stream is left
## alone then, so a missing Endless track never silences
## the act track.
static func set_track(player: AudioStreamPlayer,
		path: String, looped: bool = true) -> bool:
	if player == null or not ResourceLoader.exists(path):
		return false
	var stream: AudioStream = load(path)
	if stream == null:
		return false
	stream = stream.duplicate()
	if stream is AudioStreamMP3:
		stream.loop = looped
	elif stream is AudioStreamWAV and looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = stream.data.size() / 2
	player.stream = stream
	player.set_meta("music_path", path)
	player.set_meta("music_looped", looped)
	if not player.finished.is_connected(_on_finished):
		player.finished.connect(_on_finished.bind(player))
	return true

static func _on_finished(player: AudioStreamPlayer) -> void:
	# Looped streams never emit finished; this only fires
	# if a looped track somehow ended anyway. Callers who
	# asked for a breath between repeats (act music, 5s)
	# set looped=false and own their restart; a swapped-in
	# one-shot never replays from here.
	if is_instance_valid(player) and player.stream != null \
			and bool(player.get_meta("music_looped", false)) \
			and str(player.get_meta("music_path", "")) != "":
		player.play()

extends RefCounted
## Music adapter (round176 alignment slice16):
## the catalog music_loop is an instance kit;
## this named adapter holds the one live kit
## outside the synced files so the finished
## replay connection stays bound to a living
## owner and every call site keeps the shipped
## static API exact. Fight track starts at the
## reveal tick with a 5 second breath owned by
## main (looped=false); menu tracks loop on
## the stream; farm music keeps its own player
## and 30 second breath in farm.gd, untouched.
## No tracks added here; selection is the
## callers' shipped paths only.

const Kit := preload(
	"res://addons/music_loop/music_loop.gd")

static var _kit: RefCounted

static func _instance() -> RefCounted:
	if _kit == null:
		_kit = Kit.new()
	return _kit

static func ensure_bus(bus: String) -> void:
	_instance().ensure_bus(bus)

static func make(parent: Node, path: String,
		bus: String = "Music",
		autostart: Variant = true,
		looped: Variant = true) -> AudioStreamPlayer:
	return _instance().make(
		parent, path, bus, autostart, looped)

static func set_track(player: AudioStreamPlayer,
		path: String,
		looped: Variant = true) -> bool:
	return _instance().set_track(player, path, looped)

class_name MusicLoop
extends RefCounted
## Looped scene music, one owner. MP3 imports can
## ship loop=false and leave silence after one
## play; this builds the player, duplicates the
## stream before flipping loop on (the cached
## import is shared; mutating it would leak
## looping into every other consumer), and
## restarts on finished as a belt-and-suspenders
## for streams that cannot loop. Caller owns when
## music starts; pass autostart=false and call
## play() at the reveal tick.
##
## Default/master bus names and meta keys are
## caller vars with shipped defaults. Null parent,
## empty bus, and empty/missing paths answer safe
## values instead of crashing.
## Junk is inert, never a script error: blank bus
## names and blank meta keys read shipped defaults
## (no blank bus is created), a non-audio resource
## loads as missing with the old stream kept, and
## junk finished meta never replays.
## Round 147: entry points and caller vars take
## Variant (junk typed args script-errored and
## aborted the caller), padded/StringName bus,
## path and meta keys land, junk bus/path/player
## inert, junk autostart never plays, junk looped
## reads shipped looped.
## Round 186: wrapped/keyed bus, parent, path,
## player, meta keys, and master land; explicit-
## bool autostart/looped only, junk still inert.
## Install: one preload line; delete to uninstall.

var default_bus: Variant = "Music"
var master_bus: Variant = "Master"
var path_meta: Variant = "music_path"
var looped_meta: Variant = "music_looped"

static func _key_name(k: Variant) -> String:
	if typeof(k) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(k).strip_edges().to_lower()
	return ""


static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == key:
			return true
	return false


## Exact key first, then padded/cased twins: an exact
## key never loses to its padded twin.
static func _fetch(d: Dictionary, key: String,
		fallback: Variant = null) -> Variant:
	if d.has(key):
		return d[key]
	for k in d:
		if _key_name(k) == key:
			return d[k]
	return fallback


## String/container numerics land; bool is not a
## number, junk reads NAN.
static func _numv(v: Variant) -> float:
	if typeof(v) == TYPE_BOOL:
		return NAN
	if typeof(v) == TYPE_INT:
		return float(v)
	if typeof(v) == TYPE_FLOAT:
		return v if is_finite(v) else NAN
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			var f := s.to_float()
			return f if is_finite(f) else NAN
		return NAN
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _numv(Array(v))
	if v is Array and v.size() == 1:
		return _numv(v[0])
	if v is Dictionary:
		for key in ["value", "count", "n", "amount",
				"qty"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN


## Text lands bare, single-wrapped, or keyed; junk,
## numbers, and bool read empty.
static func _textv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v).strip_edges()
	if v is PackedStringArray and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Array and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Dictionary:
		for key in ["value", "name", "id", "title",
				"text", "label", "path", "bus", "key",
				"category", "currency", "mode"]:
			if _has_key(v, key):
				return _textv(_fetch(v, key),
					depth + 1)
	return ""


## Painted text keeps its spacing; numbers paint,
## bool and junk containers never do.
static func _paintv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v)
		return s if s.strip_edges() != "" else ""
	if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
		var n := _numv(v)
		return str(v) if not is_nan(n) else ""
	if v is PackedStringArray and v.size() == 1:
		return _paintv(v[0], depth + 1)
	if v is Array and v.size() == 1:
		return _paintv(v[0], depth + 1)
	if v is Dictionary:
		for key in ["value", "text", "name", "title",
				"description", "label", "reason"]:
			if _has_key(v, key):
				return _paintv(_fetch(v, key),
					depth + 1)
	return ""


## A value lands bare, single-wrapped, or keyed.
static func _unwrap(v: Variant, keys: Array,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	if v is Array and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if v is Dictionary:
		for key in keys:
			if _has_key(v, key):
				return _unwrap(_fetch(v, key),
					keys, depth + 1)
	return v


## A list lands bare, wrapped, keyed, or as one
## entry. A lone string is junk and reads empty.
static func _listv(v: Variant, depth: int = 0) -> Array:
	if depth > 4:
		return []
	if v is PackedStringArray:
		return Array(v)
	if v is Array:
		if v.size() == 1 and v[0] is Array:
			return _listv(v[0], depth + 1)
		return v
	if v is Dictionary:
		for key in ["items", "catalog", "rows",
				"list", "entries", "value"]:
			if _has_key(v, key):
				var inner: Variant = _fetch(v, key)
				if inner is Array \
						or inner is Dictionary \
						or inner is PackedStringArray:
					return _listv(inner, depth + 1)
		return [v]
	return []


## Table keys normalize strip/case, exact key first:
## a padded or cased twin never beats the exact key.
## Wrapped, keyed, and array-entry tables land.
static func _row(v: Variant, depth: int = 0) -> Dictionary:
	if depth > 4:
		return {}
	if v is Array:
		if v.size() == 1 and (v[0] is Dictionary
				or v[0] is Array):
			return _row(v[0], depth + 1)
		var out := {}
		for entry in v:
			if entry is Array and entry.size() >= 2:
				var k := _key_name(entry[0])
				if k != "" and (not out.has(k)
						or entry[0] == k):
					out[k] = entry[1]
			elif entry is Dictionary:
				var part := _row(entry, depth + 1)
				for k in part:
					if not out.has(k):
						out[k] = part[k]
		return out
	if v is Dictionary:
		if v.size() == 1:
			for key in ["config", "state", "nodes",
					"palette", "item", "row",
					"value", "data"]:
				if _has_key(v, key):
					var inner: Variant = _fetch(v, key)
					if inner is Dictionary:
						return _row(inner, depth + 1)
		var out := {}
		for k in v:
			var norm := _key_name(k)
			if norm == "":
				continue
			if typeof(k) == TYPE_STRING and k == norm:
				out[norm] = v[k]
			elif not out.has(norm):
				out[norm] = v[k]
		return out
	return {}


static func _channel(v: Variant, fallback: float) -> float:
	var n := _numv(v)
	return fallback if is_nan(n) else clampf(n, 0.0, 1.0)


## Color shapes land: Color, array, dict channels,
## name, hex, comma, wrapped; junk reads fallback.
static func _colorv(v: Variant,
		fallback: Color) -> Color:
	if typeof(v) == TYPE_COLOR:
		return Color(_channel(v.r, fallback.r),
			_channel(v.g, fallback.g),
			_channel(v.b, fallback.b),
			_channel(v.a, fallback.a))
	if v is Array and v.size() == 1:
		return _colorv(v[0], fallback)
	if v is Array and v.size() >= 3:
		return Color(_channel(v[0], fallback.r),
			_channel(v[1], fallback.g),
			_channel(v[2], fallback.b),
			_channel(v[3], fallback.a)
				if v.size() > 3 else fallback.a)
	if v is Dictionary:
		for key in ["color", "value"]:
			if _has_key(v, key):
				return _colorv(_fetch(v, key), fallback)
		return Color(
			_channel(_fetch(v, "r", _fetch(v, "red")),
				fallback.r),
			_channel(_fetch(v, "g", _fetch(v, "green")),
				fallback.g),
			_channel(_fetch(v, "b", _fetch(v, "blue")),
				fallback.b),
			_channel(_fetch(v, "a", _fetch(v, "alpha")),
				fallback.a))
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var parts := String(v).split(",", false)
		if parts.size() >= 3:
			return _colorv(Array(parts), fallback)
		return Color.from_string(
			String(v).strip_edges(), fallback)
	return fallback


static func _color_shape(v: Variant,
		depth: int = 0) -> bool:
	if depth > 4:
		return false
	if typeof(v) == TYPE_COLOR:
		return true
	if v is Array and v.size() == 1:
		return _color_shape(v[0], depth + 1)
	if v is Array and v.size() >= 3:
		for i in mini(v.size(), 4):
			if not is_nan(_numv(v[i])):
				return true
		return false
	if v is Dictionary:
		for key in ["color", "value"]:
			if _has_key(v, key):
				return _color_shape(_fetch(v, key),
					depth + 1)
		for key in ["r", "red", "g", "green",
				"b", "blue"]:
			if _has_key(v, key) \
					and not is_nan(_numv(_fetch(v, key))):
				return true
		return false
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var parts := String(v).split(",", false)
		if parts.size() >= 3:
			for part in parts:
				if not is_nan(_numv(part)):
					return true
			return false
		return Color.from_string(
			String(v).strip_edges(),
			Color(0, 0, 0, -1)).a >= 0.0
	return false


static func _color_or_null(v: Variant) -> Variant:
	if not _color_shape(v):
		return null
	return _colorv(v, Color(0, 0, 0, 1))
## A name is text only: numbers and bool never name
## a bus, a path, or a meta key.
static func _text(v: Variant) -> String:
	return _textv(v)


static func _bus_name(v: Variant) -> String:
	return _text(v)
func _path_key() -> String:
	var key := _text(path_meta)
	return key if key != "" else "music_path"


func _looped_key() -> String:
	var key := _text(looped_meta)
	return key if key != "" else "music_looped"

## Routing to a bus that does not exist yet silently
## stays on Master. Create it first, send to Master;
## settings apply owns the volume after that.
func ensure_bus(bus: Variant) -> void:
	var name := _bus_name(bus)
	if name == "":
		return
	if AudioServer.get_bus_index(name) < 0:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, name)
		var master := _bus_name(master_bus)
		var send := master if master != "" \
			and AudioServer.get_bus_index(master) >= 0 else "Master"
		if send != name:
			AudioServer.set_bus_send(idx, send)

func make(parent: Variant, path: Variant,
		bus: Variant = "",
		autostart: Variant = true,
		looped: Variant = true) -> AudioStreamPlayer:
	parent = _unwrap(parent,
		["parent", "node", "value"])
	if typeof(parent) != TYPE_OBJECT \
			or not is_instance_valid(parent) or not (parent is Node):
		return null
	var want_auto: bool = autostart is bool and autostart
	var want_loop: bool = looped if looped is bool else true
	var use_bus := _bus_name(bus)
	if use_bus == "":
		use_bus = _bus_name(default_bus)
	if use_bus == "":
		use_bus = "Master"
	ensure_bus(use_bus)
	var player := AudioStreamPlayer.new()
	player.bus = use_bus
	parent.add_child(player)
	set_track(player, path, want_loop)
	if want_auto and player.stream != null \
			and player.is_inside_tree():
		player.play()
	return player

## Swap the track on an existing player, looped. Returns
## false when the file is missing; the old stream is left
## alone then, so a missing Endless track never silences
## the act track.
## ResourceLoader only knows imported project files;
## user:// tracks (downloads, recordings) load from
## file by extension instead of reading as missing.
func _load_stream(path: Variant) -> AudioStream:
	var clean := _text(path)
	if clean == "":
		return null
	path = clean
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	if not FileAccess.file_exists(path):
		return null
	match path.get_extension().to_lower():
		"wav":
			return AudioStreamWAV.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
	return null

func set_track(player: Variant,
		path: Variant, looped: Variant = true) -> bool:
	player = _unwrap(player,
		["player", "node", "value"])
	var clean := _text(path)
	if typeof(player) != TYPE_OBJECT \
			or not is_instance_valid(player) or not (player is AudioStreamPlayer) or clean == "":
		return false
	var want_loop: bool = looped if looped is bool else true
	path = clean
	looped = want_loop
	var stream: AudioStream = _load_stream(path)
	if stream == null:
		return false
	stream = stream.duplicate() as AudioStream
	if stream == null:
		return false
	if stream is AudioStreamMP3:
		stream.loop = looped
	elif stream is AudioStreamWAV and looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		var bytes_per_frame := (2 if stream.stereo else 1) \
			* (2 if stream.format == AudioStreamWAV.FORMAT_16_BITS else 1)
		stream.loop_end = stream.data.size() / bytes_per_frame
	player.stream = stream
	player.set_meta(_path_key(), path)
	player.set_meta(_looped_key(), looped)
	if not player.finished.is_connected(_on_finished):
		player.finished.connect(_on_finished.bind(player))
	return true

func _on_finished(player: Variant) -> void:
	player = _unwrap(player,
		["player", "node", "value"])
	# Looped streams never emit finished; this only fires
	# if a looped track somehow ended anyway. Callers who
	# asked for a breath between repeats (act music, 5s)
	# set looped=false and own their restart; a swapped-in
	# one-shot never replays from here.
	var looped: Variant = player.get_meta(_looped_key(), false) \
		if typeof(player) == TYPE_OBJECT \
		and is_instance_valid(player) and player is AudioStreamPlayer else false
	var recorded: Variant = player.get_meta(_path_key(), "") \
		if typeof(player) == TYPE_OBJECT \
		and is_instance_valid(player) and player is AudioStreamPlayer else ""
	if typeof(player) == TYPE_OBJECT \
			and is_instance_valid(player) and player is AudioStreamPlayer \
			and player.stream != null \
			and player.is_inside_tree() \
			and (looped is bool and looped) \
			and _text(recorded) != "":
		player.play()

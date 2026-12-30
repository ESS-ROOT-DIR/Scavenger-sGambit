extends RefCounted
## JSON write via temp file then rename, so a crash mid-write
## leaves the old file or the new one, not a torn one, as far as
## the rename is atomic. The temp file is flushed before the
## rename and removed when the rename fails, so a failed write
## never leaves a stray .tmp behind or reports success for
## bytes that never reached the file. Missing parent
## directories are created. Safe parse returns {} on any
## failure.
##
## Junk data is refused, never silently mangled: NAN/INF,
## objects, engine value types (Vector2, Color, ...),
## non-string keys, and cyclic or absurdly deep structures
## make write() return false with the old file untouched,
## instead of stringifying to null, 1e99999, an instance-id
## string, or "{...}" and reporting success. Packed numeric
## and string arrays are JSON-safe and round-trip as arrays.
## read() likewise replaces any non-finite float a hand-edited
## file smuggled in (1e99999) with null, so a poisoned file
## cannot hand INF to its consumers.
##
## Leaf addon, zero dependencies. This lived in addons/save/;
## it moved here so save, procgen, input, localization and
## services can all persist through it without coupling to the
## whole save folder (and without the save<->procgen cycle:
## save/quality preloads procgen/platform, procgen/composer
## only ever wanted this file). The old
## res://addons/save/atomic_json.gd is a compatibility shim
## extending this file; new code preloads
## res://addons/atomic_json/atomic_json.gd directly.

const MAX_DEPTH := 64
const MAX_INDENT := 16

## True only for values JSON can represent without loss or
## invention. Depth caps cycles: a self-referential structure
## walks down to the cap and is refused, never recursed forever.
## Round 162: junk values are inert. Variant entry points,
## StringName paths land, numeric paths and non-dict data
## refused, numeric indent lands as spaces, bool is not a
## number, padded keys preserved verbatim.
## Round 201: wrapped/keyed/pair/packed path and
## indent land, array/pair data lands; dict data
## stays verbatim, bool is not a number.
## Round 201: containers land beside bare values.
## Padded/cased wrapper keys land exact-first.
static func _key_name(k: Variant) -> String:
	if k is String or k is StringName:
		return String(k).strip_edges().to_lower() \
			.substr(0, 200)
	return ""


static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == _key_name(key):
			return true
	return false


static func _lookup_key(d: Variant, key: String,
		fallback: Variant = null) -> Variant:
	if d is Dictionary:
		if d.has(key):
			return d[key]
		for k in d:
			if _key_name(k) == _key_name(key):
				return d[k]
	return fallback


## Generic wrappers land beside the caller's own
## keys: value/data/state/record/payload/args/params.
static func _unwrap(v: Variant, keys: Array,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	var wraps: Array = keys + ["value", "data",
		"state", "record", "payload", "args",
		"params"]
	if v is PackedStringArray and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if (v is PackedInt32Array
			or v is PackedInt64Array
			or v is PackedFloat32Array
			or v is PackedFloat64Array
			or v is PackedByteArray) and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if v is Array and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) in wraps:
		return _unwrap(v[1], keys, depth + 1)
	if v is Dictionary:
		for key in wraps:
			if _has_key(v, key):
				return _unwrap(_lookup_key(v, key),
					keys, depth + 1)
	return v
static func _clean_path(path: Variant) -> String:
	path = _unwrap(path, ["path", "file", "url"])
	if path is String or path is StringName:
		return String(path).strip_edges()
	return ""


## Indent is whitespace or it is nothing: a junk indent must
## never write a file read() cannot parse back. A numeric
## indent (2, "2") means that many spaces, capped.
static func _clean_indent(indent: Variant) -> String:
	indent = _unwrap(indent, ["indent", "spaces",
		"width"])
	var n: Variant = indent
	if indent is String or indent is StringName:
		var text := String(indent).strip_edges()
		if text.is_valid_float():
			n = text.to_float()
		else:
			for i in String(indent).length():
				if String(indent)[i] != " " \
						and String(indent)[i] != "\t":
					return ""
			return String(indent).substr(0, MAX_INDENT)
	if (n is int or n is float) and not (n is bool) \
			and is_finite(float(n)):
		return " ".repeat(clampi(int(float(n)), 0, MAX_INDENT))
	return ""


## StringName counts as text, as everywhere else in the kit.
static func _normalize(value: Variant, depth: int) -> Variant:
	if depth > MAX_DEPTH:
		return null
	if value is StringName:
		return String(value)
	if value is Array:
		var out: Array = []
		for item in value:
			out.append(_normalize(item, depth + 1))
		return out
	if value is Dictionary:
		var out: Dictionary = {}
		for key in value:
			var clean_key: Variant = String(key) \
				if key is StringName else key
			out[clean_key] = _normalize(value[key], depth + 1)
		return out
	return value
static func _json_safe(value: Variant, depth: int) -> bool:
	if depth > MAX_DEPTH:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_STRING_NAME:
			return true
		TYPE_FLOAT:
			return is_finite(value)
		TYPE_ARRAY:
			for item in value:
				if not _json_safe(item, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			for key in value:
				if typeof(key) != TYPE_STRING \
						and typeof(key) != TYPE_STRING_NAME:
					return false
				if not _json_safe(value[key], depth + 1):
					return false
			return true
		TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_INT32_ARRAY, \
				TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_STRING_ARRAY:
			return true
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			for item in value:
				if not is_finite(item):
					return false
			return true
	return false

## Non-finite floats from a hand-edited file read as null,
## the same value JSON itself gives an unrepresentable number.
static func _clean(value: Variant, depth: int) -> Variant:
	if depth > MAX_DEPTH:
		return null
	if typeof(value) == TYPE_FLOAT and not is_finite(value):
		return null
	if value is Array:
		var out: Array = []
		for item in value:
			out.append(_clean(item, depth + 1))
		return out
	if value is Dictionary:
		var out: Dictionary = {}
		for key in value:
			out[key] = _clean(value[key], depth + 1)
		return out
	return value

static func write(path: Variant, data: Variant,
		indent: Variant = "") -> bool:
	var clean_path := _clean_path(path)
	if clean_path == "" or clean_path.ends_with("/"):
		return false
	# Array/pair wrappers land; a dict is the save
	# itself, never unwrapped ({"data": ...} verbatim).
	if data is Array and data.size() == 1:
		data = data[0]
	elif data is Array and data.size() == 2 \
			and _key_name(data[0]) in ["data",
				"value", "record", "payload"]:
		data = data[1]
	if not (data is Dictionary):
		return false
	if not _json_safe(data, 0):
		return false
	var base := clean_path.get_base_dir()
	if base != "" and not DirAccess.dir_exists_absolute(base):
		if DirAccess.make_dir_recursive_absolute(base) != OK:
			return false
	var tmp := clean_path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	if not file.store_string(JSON.stringify(
			_normalize(data, 0), _clean_indent(indent))):
		file.close()
		DirAccess.remove_absolute(tmp)
		return false
	file.flush()
	file.close()
	if DirAccess.rename_absolute(tmp, clean_path) != OK:
		DirAccess.remove_absolute(tmp)
		return false
	return true


static func read(path: Variant) -> Dictionary:
	var clean_path := _clean_path(path)
	if clean_path == "" or not FileAccess.file_exists(clean_path):
		return {}
	var text := FileAccess.get_file_as_string(clean_path)
	text = text.strip_edges().trim_prefix(char(0xFEFF))
	if not text.begins_with("{"):
		return {}
	var parsed: Variant = JSON.parse_string(text)
	return _clean(parsed, 0) if parsed is Dictionary else {}



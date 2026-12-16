extends RefCounted
## JSON write via temp file then rename, so a crash mid-write
## leaves the old file or the new one, not a torn one, as far as
## the rename is atomic. There is no flush or fsync before the
## rename, so a power loss can still lose the new file, and a
## failed rename leaves the .tmp file behind. Safe parse returns
## {} on any failure.

static func write(path: String, data: Dictionary, indent := "") -> bool:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, indent))
	file.close()
	return DirAccess.rename_absolute(tmp, path) == OK

static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	if not text.strip_edges().begins_with("{"):
		return {}
	var parsed: Variant = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}

extends RefCounted
## JSON write via temp file then rename, so a crash mid-write
## leaves the old file or the new one, not a torn one, as far as
## the rename is atomic. The temp file is flushed before the
## rename and removed when the rename fails, so a failed write
## never leaves a stray .tmp behind or reports success for
## bytes that never reached the file. Safe parse returns {}
## on any failure.

static func write(path: String, data: Dictionary, indent := "") -> bool:
	var base := path.get_base_dir()
	if base != "" and not DirAccess.dir_exists_absolute(base):
		if DirAccess.make_dir_recursive_absolute(base) != OK:
			return false
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	if not file.store_string(JSON.stringify(data, indent)):
		file.close()
		DirAccess.remove_absolute(tmp)
		return false
	file.flush()
	file.close()
	if DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.remove_absolute(tmp)
		return false
	return true

static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	if not text.strip_edges().begins_with("{"):
		return {}
	var parsed: Variant = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}

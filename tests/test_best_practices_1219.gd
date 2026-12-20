extends SceneTree
## Best-practices gaps sweep (2026-12-19): settings and save
## validation, corrupt/future save quarantine, atomic write
## flush/cleanup, focus-loss auto-pause and farm save, CI
## hardening, and sidecar (.uid/.import) integrity. Behavior
## first; workflow files are text contract, three checks.
## Run: godot --headless -s tests/test_best_practices_1219.gd
const SettingsRes := preload("res://addons/save/settings.gd")
const AtomicJson := preload("res://addons/save/atomic_json.gd")
const Meta := preload("res://game/meta.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _write_raw(path: String, body: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(body)
	f.close()

func _scan(dir_path: String, out: Array) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for name in dir.get_files():
		out.append(dir_path.path_join(name))
	for name in dir.get_directories():
		if name != ".godot":
			_scan(dir_path.path_join(name), out)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	# Settings: wrong types and out-of-range clamp, never crash.
	var spath := "user://best_practices/settings.json"
	_write_raw(spath, JSON.stringify({
		"sfx_volume": 99.0, "music_volume": -3.0,
		"sensitivity": 0.0, "quality": 99,
		"camera_distance": -50.0, "locale": "xx",
		"difficulty": {"bad": 1}, "frame_cap": 17,
		"reduce_motion": "yes", "ui_layout": [1, 2]}))
	var settings = SettingsRes.new()
	check("settings dirty load succeeds", settings.load_settings(spath))
	check("settings volumes sensitivity clamp",
		settings.sfx_volume == 1.0 and settings.music_volume == 0.0
		and settings.sensitivity == 0.25,
		[settings.sfx_volume, settings.music_volume,
			settings.sensitivity])
	# Camera clamp aligned 6-30 round nineteen; pin
	# expectation updated truthfully round 21.
	check("settings quality camera locale clamp",
		settings.quality == 2 and settings.camera_distance == 6.0
		and settings.locale == "en" and settings.frame_cap == 30,
		[settings.quality, settings.camera_distance,
			settings.locale, settings.frame_cap])
	check("settings wrong types fall back",
		settings.difficulty == 1 and settings.reduce_motion == false
		and settings.ui_layout.is_empty(),
		[settings.difficulty, settings.reduce_motion,
			settings.ui_layout])
	settings.sensitivity = 500.0
	settings.save(spath)
	check("settings save validates first",
		settings.sensitivity == 2.0
		and float(AtomicJson.read(spath)["sensitivity"]) == 2.0)
	settings.reset()
	check("settings reset reads defaults source",
		settings.sfx_volume == float(SettingsRes.DEFAULTS["sfx_volume"])
		and settings.camera_distance
		== float(SettingsRes.DEFAULTS["camera_distance"])
		and settings.frame_cap == int(SettingsRes.DEFAULTS["frame_cap"]))

	# Atomic JSON: nested dirs, overwrite, no tmp left behind.
	var apath := "user://best_practices/deep/nested/data.json"
	check("atomic nested write read",
		AtomicJson.write(apath, {"n": 1})
		and int(AtomicJson.read(apath)["n"]) == 1)
	check("atomic overwrite no tmp left",
		AtomicJson.write(apath, {"n": 2})
		and int(AtomicJson.read(apath)["n"]) == 2
		and not FileAccess.file_exists(apath + ".tmp"))

	# Meta: corrupt primary quarantined, .bak applied and healed.
	var mpath := "user://best_practices/meta.json"
	_write_raw(mpath, "not json at all")
	_write_raw(mpath + ".bak", JSON.stringify(
		{"version": 5, "shards": 42, "last_class": "shield"}))
	var meta = Meta.new()
	meta.load_meta(mpath)
	check("corrupt primary falls back to bak", meta.shards == 42,
		meta.shards)
	check("corrupt primary quarantined",
		FileAccess.get_file_as_string(mpath + ".corrupt")
		== "not json at all")
	check("corrupt primary healed from bak",
		int(AtomicJson.read(mpath)["shards"]) == 42)
	# Both corrupt: quarantine both, fresh save written.
	_write_raw(mpath, "{broken")
	_write_raw(mpath + ".bak", "{also broken")
	var meta2 = Meta.new()
	meta2.load_meta(mpath)
	check("both corrupt quarantined fresh save",
		FileAccess.file_exists(mpath + ".corrupt")
		and FileAccess.file_exists(mpath + ".bak.corrupt")
		and AtomicJson.read(mpath).has("version"))
	# Future save: known fields apply, original preserved.
	_write_raw(mpath, JSON.stringify({"version": 99, "shards": 7,
		"unknown_future_field": 123, "last_class": "shield"}))
	var meta3 = Meta.new()
	meta3.load_meta(mpath)
	check("future save known fields apply", meta3.shards == 7,
		meta3.shards)
	check("future save quarantined with unknown fields",
		int(AtomicJson.read(mpath + ".future-v99")
			["unknown_future_field"]) == 123)
	# Dirty fields clean instead of crashing or going negative.
	var meta4 = Meta.new()
	meta4.apply_parsed({"shards": -50, "runs": {"bad": 1},
		"best_act": 99, "farm_herbs": -2, "potions": -1,
		"unlocks": ["supply_cache", "supply_cache", 7, ""],
		"victories_by_difficulty": [3, -1, 2, 0, 9],
		"classes_won": ["shield", "shield", 4],
		"season_progress": [1, 2], "last_class": "shield"}, 4242)
	check("meta negative and wrong types clean",
		meta4.shards == 0 and meta4.runs == 0
		and meta4.best_act == 5 and meta4.farm_herbs == 0
		and meta4.potions == 0,
		[meta4.shards, meta4.runs, meta4.best_act])
	check("meta collections clean dedupe",
		meta4.unlocks == ["supply_cache"]
		and meta4.classes_won == ["shield"]
		and meta4.season_progress.is_empty(),
		[meta4.unlocks, meta4.classes_won])
	# Array shape converts and difficulty migration swaps
	# old nightmare/hell slots 2<->3 on the way through.
	check("meta victories array shape converts",
		meta4.victories_by_difficulty
		== {"0": 3, "1": 0, "2": 0, "3": 2},
		meta4.victories_by_difficulty)

	# Farm focus save is guarded until meta actually loaded.
	DirAccess.remove_absolute(
		ProjectSettings.globalize_path(Meta.PATH))
	var farm = load("res://game/farm.gd").new()
	farm._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check("farm focus before load never saves defaults",
		not FileAccess.file_exists(Meta.PATH))
	farm._meta_loaded = true
	farm._notification(NOTIFICATION_APPLICATION_PAUSED)
	check("farm focus after load saves",
		FileAccess.file_exists(Meta.PATH))
	farm.free()

	# Match focus loss auto-pauses once, never toggles closed,
	# and never pauses a finished run.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._started = true
	main._revealed = true
	main._run_over = false
	main._panel.visible = false
	main._panel_id = ""
	main._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check("focus loss auto-pauses live match",
		main._panel.visible and main._panel_id == "pause",
		main._panel_id)
	main._notification(NOTIFICATION_APPLICATION_PAUSED)
	check("second focus loss keeps pause open",
		main._panel.visible and main._panel_id == "pause")
	main._resume_from_pause()
	main._run_over = true
	main._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check("focus loss never pauses finished run",
		not main._panel.visible)
	paused = false

	# Sidecar integrity: every script has a .uid, every .uid
	# and .import has its source, no duplicate UIDs, every
	# importable asset has its .import pair.
	var files: Array = []
	_scan("res://", files)
	var present := {}
	for path in files:
		present[path] = true
	var missing_uid := 0
	var orphan_sidecar := 0
	var missing_import := 0
	var gd_count := 0
	var uid_seen := {}
	var dup_uid := 0
	var import_exts := [".png", ".jpg", ".jpeg", ".webp",
		".svg", ".mp3", ".wav", ".ogg", ".ttf", ".otf"] # .ogv plays direct, no importer
	for path in files:
		if path.ends_with(".gd"):
			gd_count += 1
			if not present.has(path + ".uid"):
				missing_uid += 1
		elif path.ends_with(".uid"):
			if not present.has(path.trim_suffix(".uid")):
				orphan_sidecar += 1
			var uid := FileAccess.get_file_as_string(path).strip_edges()
			if uid_seen.has(uid):
				dup_uid += 1
			uid_seen[uid] = path
		elif path.ends_with(".import"):
			if not present.has(path.trim_suffix(".import")):
				orphan_sidecar += 1
		else:
			for ext in import_exts:
				if path.ends_with(ext) \
						and not present.has(path + ".import"):
					missing_import += 1
	check("sidecar scan positive control",
		gd_count > 700 and present.has("res://game/main.gd.uid"),
		gd_count)
	check("every script has uid no duplicates",
		missing_uid == 0 and dup_uid == 0,
		[missing_uid, dup_uid])
	check("no orphan sidecars every asset imported",
		orphan_sidecar == 0 and missing_import == 0,
		[orphan_sidecar, missing_import])

	# CI text contract: least privilege, timeouts, pinned
	# download checksums, release gated on the suite.
	var ci_tests := FileAccess.get_file_as_string(
		"res://.github/workflows/tests.yml")
	var ci_release := FileAccess.get_file_as_string(
		"res://.github/workflows/release.yml")
	check("ci least privilege and timeouts",
		ci_tests.contains("permissions:")
		and ci_release.contains("timeout-minutes:"))
	check("ci godot downloads checksum verified",
		ci_tests.contains("sha256sum -c -")
		and ci_release.contains("templates.tpz"))
	check("release gated on runner truth gate",
		ci_release.contains("bash tests/run_suite.sh"))

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Serious-business pin: shipped game/addon code contains no dev
## tools. Restore only as a separate addon (addons/dev_tools/README.md).
## Run: godot --headless -s tests/test_no_dev_tools.gd
const AdRewards := preload("res://game/ad_rewards.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _scan(dir_path: String, forbidden: Array, hits: Array) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if entry not in [".", ".."]:
			var path := dir_path + "/" + entry
			if dir.current_is_dir():
				if path != "res://addons/dev_tools":
					_scan(path, forbidden, hits)
			elif entry.ends_with(".gd"):
				var src := FileAccess.get_file_as_string(path)
				for token in forbidden:
					# The release gate itself must ask
					# is_debug_build to hide unwired
					# offers in release; that one file,
					# that one token. Every other token
					# there, and this token anywhere
					# else, still hits.
					if path == "res://addons/release_gate/release_gate.gd" \
							and token == "OS.is_debug_build":
						continue
					if src.contains(token):
						hits.append(path + " :: " + token)
		entry = dir.get_next()
	dir.list_dir_end()
func _init() -> void:
	var forbidden := ["_dev_mode", "_dev_full", "_toggle_dev_mode",
		"_test_mode", "_toggle_test_mode", "Dev: UNLOCK ALL",
		"Dev: GOD", "Dev: ASCENDED", "Cycle Dev Mode", "Test Mode",
		"Creative (test mode)", "Creative foods", "Creative gear",
		"OS.is_debug_build", "KEY_F9", "attach_to_dev_portal",
		"mode == \"dev\""]
	var hits: Array = []
	_scan("res://game", forbidden, hits)
	_scan("res://addons", forbidden, hits)
	check("no dev tools in shipped game/addon code", hits.is_empty(), hits)
	var r := AdRewards.claim(AdRewards.new_state(), "farm_gold", "farm",
		"dev:x", 200000, "2026-12-18")
	check("dev ad impression always rejected", not r["ok"], r)
	check("dev tools addon is docs only",
		FileAccess.file_exists("res://addons/dev_tools/README.md")
		and not FileAccess.file_exists("res://addons/dev_tools/dev_tools.gd"))
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	check("exports exclude tests and dev tools docs",
		presets.count("tests/*") >= 3
		and presets.count("addons/dev_tools/*") >= 3, presets)
	print("no dev tools pin: failures ", failures)
	quit(1 if failures else 0)

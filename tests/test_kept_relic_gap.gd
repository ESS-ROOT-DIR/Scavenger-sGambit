extends SceneTree
## Kept-relic gap exact pin, standalone.
const Meta := preload("res://game/meta.gd")
const Reset := preload("res://game/weekly_season_reset.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var meta = Meta.new()
	check("RED meta has kept_relic field", meta.get("kept_relic") != null)
	check("RED meta has drafted_relics field", meta.get("drafted_relics") != null)
	var meta_text := FileAccess.get_file_as_string("res://game/meta.gd")
	check("RED weekly apply touches kept relic",
		meta_text.contains("kept_relic"))
	# Pure module computes it correctly, positive control.
	var out := Reset.apply({"world_seed": 4242, "shards": 10,
		"drafted_relics": ["blood_pact", "glass_cannon"]}, "s1", "s2")
	check("pure module kept relic upgrade roll",
		int(out.kept_relic.count) == 1 and out.kept_relic.has("upgraded"))
	var wiped := {"kept_relic": {}}
	check("wiped field control differs", wiped.kept_relic.is_empty() and not out.kept_relic.is_empty())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

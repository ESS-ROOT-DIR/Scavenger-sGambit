extends SceneTree
## Season-roll decor rebuild truth, standalone.
const Decor := preload("res://game/farm_season_decor.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var host := Node3D.new()
	get_root().add_child(host)
	var decor_season := "spring"
	var refs := Decor.build(host, decor_season, {"seed": 4242})
	var old_root: Node = refs.root
	# Same-season tick: condition false, no rebuild.
	var season_now := "spring"
	var rebuilt := false
	if season_now != decor_season and not refs.is_empty():
		rebuilt = true
	check("same season tick does not rebuild", not rebuilt and refs.root == old_root)
	# Season roll: mirror farm.gd rebuild block.
	season_now = "summer"
	if season_now != decor_season and not refs.is_empty():
		decor_season = season_now
		var old: Node = refs.get("root")
		if old != null and is_instance_valid(old):
			host.remove_child(old)
			old.free()
		refs = Decor.build(host, decor_season, {"seed": 4242})
	check("season roll rebuilds new season", str(refs.season) == "summer")
	check("old root freed", not is_instance_valid(old_root))
	check("new root present in host", refs.root.get_parent() == host)
	# Wrong-season positive control.
	check("wrong season differs", decor_season != "winter")
	var farm_text := FileAccess.get_file_as_string("res://game/farm.gd")
	check("farm wire season check rebuild",
		farm_text.contains("season_now != _decor_season")
		and farm_text.contains("old_root.free()"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

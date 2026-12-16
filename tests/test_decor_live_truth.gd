extends SceneTree
## Decor live truth, standalone.
const Decor := preload("res://game/farm_season_decor.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var counts := {}
	for season in ["spring", "summer", "autumn", "winter"]:
		var host := Node3D.new()
		get_root().add_child(host)
		var refs := Decor.build(host, season, {"seed": 4242})
		counts[season] = refs.root.get_child_count()
		check("decor present " + season, int(counts[season]) > 0, counts[season])
		# Animate ticking changes sway rotation.
		if refs.sway.size() > 0:
			Decor.animate(refs, 0.0)
			var r0: float = refs.sway[0].rotation.z
			Decor.animate(refs, 1.0)
			check("animate ticking " + season, refs.sway[0].rotation.z != r0)
		host.queue_free()
	# Wrong-season positive control: seasons differ in decor.
	check("wrong season decor differs",
		counts.spring != counts.winter or counts.summer != counts.autumn, counts)
	# Greenhouse parked: no caller in farm.gd.
	var farm_text := FileAccess.get_file_as_string("res://game/farm.gd")
	check("greenhouse still parked no caller",
		not farm_text.contains("GreenhouseVisuals"))
	check("decor wired build and animate",
		farm_text.contains("FarmSeasonDecor.build")
		and farm_text.contains("FarmSeasonDecor.animate"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

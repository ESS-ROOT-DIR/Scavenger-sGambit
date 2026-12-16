extends SceneTree
const PlotStages := preload("res://game/plot_stage_visuals.gd")
var fails := 0
func check(n: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + n)
	if not ok: fails += 1
func sig(node: Node) -> String:
	var parts: Array = []
	_walk(node, parts)
	parts.sort()
	return ",".join(parts)
func _walk(n: Node, parts: Array) -> void:
	if n is MeshInstance3D:
		parts.append(n.name.split("@")[0])
	for c in n.get_children():
		_walk(c, parts)
func _init() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var sigs := {}
	for stage in ["empty", "seeded", "watered", "half", "full"]:
		var r := PlotStages.build(host, stage)
		sigs[stage] = sig(r["root"])
		check("stage refs match " + stage, r["stage"] == stage)
	var uniq := {}
	for k in sigs:
		uniq[sigs[k]] = true
	check("five stages visually distinct", uniq.size() == 5)
	check("swapped-state positive control fails",
		sigs["empty"] != sigs["full"] and sigs["seeded"] != sigs["watered"])
	check("empty has no crop", not sigs["empty"].contains("Canopy"))
	check("full has buds+ring", sigs["full"].contains("Bud")
		and sigs["full"].contains("ReadyRing"))
	# Fertilizer stones via real farm scene.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.farm_plots[0]["state"] = "half"
	farm.meta.farm_plots[0]["fertilized"] = true
	farm._refresh_fertilizer_stones(0)
	check("stones visible fertilized", farm.fert_nodes[0] != null
		and farm.fert_nodes[0].get_child_count() == 9)
	check("stones above soil", farm.fert_nodes[0].get_child(0).position.y > 0.42)
	farm.meta.farm_plots[0]["state"] = "empty"
	farm._refresh_fertilizer_stones(0)
	check("stones gone plot empties", farm.fert_nodes[0] == null)
	farm.meta.farm_plots[1]["state"] = "half"
	farm.meta.farm_plots[1]["fertilized"] = false
	farm._refresh_fertilizer_stones(1)
	check("no stones unfertilized", farm.fert_nodes[1] == null)
	print("RESULT ", "PASS" if fails == 0 else "FAIL")
	quit(1 if fails else 0)

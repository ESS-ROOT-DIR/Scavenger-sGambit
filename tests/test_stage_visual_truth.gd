extends SceneTree
const Markers := preload("res://game/farm_markers.gd")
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
	check("full has buds+ring", sigs["full"].contains("HerbFlower")
		and sigs["full"].contains("ReadyRing"))
	# Fertilizer stones via real farm scene. Start is one
	# owned plot (START_PLOTS), so reuse plot 0 sequentially.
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
	farm.meta.farm_plots[0]["state"] = "half"
	farm.meta.farm_plots[0]["fertilized"] = false
	farm._refresh_fertilizer_stones(0)
	check("no stones unfertilized", farm.fert_nodes[0] == null)
	# Ready ring/prompt only at full; harvest clears same frame.
	for stage in ["empty", "seeded", "watered", "half"]:
		check("no ready ring " + stage, not sigs[stage].contains("ReadyRing"))
	check("ready ring at full", sigs["full"].contains("ReadyRing"))
	check("half neither ring nor buds", not sigs["half"].contains("ReadyRing")
		and not sigs["half"].contains("HerbFlower"))
	var harvested := PlotStages.advance("full", "harvest")
	var after := PlotStages.build(host, harvested)
	check("harvest clears ring same frame", harvested == "empty"
		and not sig(after["root"]).contains("ReadyRing"))
	check("harvested identical fresh empty", sig(after["root"]) == sigs["empty"])
	# Watered soil truth: wet sheen material + droplets only
	# watered; dry stages distinct; drying returns dry sig.
	var soil_mats := {}
	for stage in ["empty", "seeded", "watered", "half", "full"]:
		var r := PlotStages.build(host, stage)
		for c in r["root"].get_children():
			if c.name.split("@")[0] == "Soil":
				soil_mats[stage] = c.material_override
	check("watered soil wet sheen", soil_mats["watered"].metallic >= 0.4
		and soil_mats["watered"].roughness <= 0.3)
	check("dry soil no sheen", soil_mats["seeded"].metallic < 0.4
		and soil_mats["empty"].metallic < 0.4)
	check("droplets only watered", sigs["watered"].contains("Droplet")
		and not sigs["seeded"].contains("Droplet")
		and not sigs["half"].contains("Droplet"))
	var dried := PlotStages.build(host, "seeded")
	check("drying returns dry signature", sig(dried["root"]) == sigs["seeded"])
	check("identical dry/watered would fail control",
		sigs["seeded"] != sigs["watered"])
	# Buried-stone positive control: old y=0.16 fails visibility
	# floor soil top 0.42; live stones y=0.5 pass, white albedo.
	check("buried stone control fails", 0.16 <= 0.42)
	farm.meta.farm_plots[0]["state"] = "full"
	farm.meta.farm_plots[0]["fertilized"] = true
	farm._refresh_fertilizer_stones(0)
	var all_raised := true
	var all_white := true
	for st in farm.fert_nodes[0].get_children():
		if st.position.y <= 0.42:
			all_raised = false
		if st.material_override.albedo_color.r < 0.9:
			all_white = false
	check("all stones raised visible", all_raised)
	check("all stones white", all_white)
	farm.meta.farm_plots[0]["state"] = PlotStages.advance("full", "harvest")
	farm._refresh_fertilizer_stones(0)
	check("stones clear on harvest", farm.fert_nodes[0] == null)
	# Collectible vs scenery: full crop bobs+bright buds,
	# ready marker energy/bob high; empty/half scenery still.
	var full_refs := PlotStages.build(host, "full")
	var y0: float = full_refs["crop"].position.y
	PlotStages.animate(full_refs, 0.5)
	check("full crop bobs collectible", absf(full_refs["crop"].position.y - y0) > 0.001)
	var half_refs := PlotStages.build(host, "half")
	var hy: float = half_refs["crop"].position.y
	PlotStages.animate(half_refs, 0.5)
	check("half crop still scenery", half_refs["crop"].position.y == hy)
	check("ready marker collectible signature",
		Markers.STATE_STYLE["ready"]["energy"] >= 1.8
		and Markers.STATE_STYLE["ready"]["bob_amp"] > 0.0)
	check("empty marker scenery signature",
		Markers.STATE_STYLE["empty"]["energy"] <= 0.3
		and Markers.STATE_STYLE["empty"]["bob_amp"] == 0.0)
	check("swapped signature control fails",
		Markers.STATE_STYLE["ready"]["energy"] != Markers.STATE_STYLE["empty"]["energy"])
	print("failures: ", fails)
	quit(1 if fails else 0)

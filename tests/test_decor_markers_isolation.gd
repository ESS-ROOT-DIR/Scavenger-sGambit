extends SceneTree
## Decor changes across season boundary, identical same-season.
## Ready markers only on full plots, never growing/empty.
const Decor := preload("res://game/farm_season_decor.gd")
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
	var spring := Decor.build(host, "spring")
	var spring2 := Decor.build(host, "spring")
	var winter := Decor.build(host, "winter")
	check("decor same-season identical",
		sig(spring["root"]) == sig(spring2["root"]))
	check("decor changes across season boundary",
		sig(spring["root"]) != sig(winter["root"]))
	check("decor positive control spring nonempty",
		sig(spring["root"]) != "")
	var plots := [{"state": "full"}, {"state": "half"},
		{"state": "empty"}, {"state": "seeded"}]
	var specs: Array = []
	for i in plots.size():
		if PlotStages.stage_for(plots[i]) == "full":
			specs.append({"kind": "plots", "state": "ready",
				"at": Vector3(i * 2, 0, 0)})
	var refs := Markers.build(host, specs)
	check("marker appears on full plot", refs["markers"].size() == 1)
	var none := Markers.build(host, [])
	check("no markers growing/empty", none["markers"].size() == 0)
	Markers.animate(refs, 1.0)
	check("marker animate safe", refs["markers"][0]["icon"].position.y > 0.0)
	print("RESULT ", "PASS" if fails == 0 else "FAIL")
	quit(1 if fails else 0)

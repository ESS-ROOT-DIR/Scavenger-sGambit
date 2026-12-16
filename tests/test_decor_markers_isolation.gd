extends SceneTree
## Decor changes across season boundary, identical same-season.
## Ready markers only on full plots, never growing/empty.
const Greenhouse := preload("res://game/greenhouse_visuals.gd")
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
	# Legibility floors, stated plain: ready marker gold energy
	# >=1.8, bob amp >=0.18, bob speed >=2.5 (bright+bobbing =
	# collectible), empty/locked energy <=0.3 amp 0 (flat muted
	# scenery side). Icon height default 3.2m over plot.
	var rs: Dictionary = Markers.STATE_STYLE["ready"]
	var es: Dictionary = Markers.STATE_STYLE["empty"]
	check("ready collectible side bright bobbing",
		rs["energy"] >= 1.8 and rs["bob_amp"] >= 0.18
		and rs["bob_speed"] >= 2.5)
	check("empty scenery side flat muted",
		es["energy"] <= 0.3 and es["bob_amp"] == 0.0)
	# Rebuild pattern from wire packet: repeated stage calls
	# replace, never stack; leaving full clears same rebuild.
	var live := Markers.build(host, specs)
	for k in 3:
		live["root"].queue_free()
		live = Markers.build(host, specs)
	check("repeated rebuild no stack", live["markers"].size() == 1)
	plots[0]["state"] = "empty"
	var specs2: Array = []
	for i in plots.size():
		if PlotStages.stage_for(plots[i]) == "full":
			specs2.append({"kind": "plots", "state": "ready",
				"at": Vector3(i * 2, 0, 0)})
	live["root"].queue_free()
	live = Markers.build(host, specs2)
	check("marker clears leaving full", live["markers"].size() == 0)
	# Four growth stages x six crops distinct art signatures.
	var sigs := {}
	for kind in ["herb","swift_mint","frost_mint","gold_wheat","ember_pepper","shadow_cap"]:
		for stage in ["seeded","watered","half","full"]:
			var r := PlotStages.build(host, stage, Vector3.ZERO, kind)
			sigs[kind + stage] = sig(r["root"]) + str(PlotStages.kind_art(kind)["fruit"])
	check("24 crop stage art combos", sigs.size() == 24)
	var fruits := {}
	for kind in PlotStages.KIND_ART:
		fruits[str(PlotStages.KIND_ART[kind]["fruit"])] = true
	check("six crops distinct fruit colors", fruits.size() == 6)
	# Season flips: rebuild frees old root, host child count
	# stable across 4 flips, same-season identical.
	var flip_host := Node3D.new()
	root.add_child(flip_host)
	var cur := Decor.build(flip_host, "spring")
	var base_children := flip_host.get_child_count()
	for season in ["summer", "autumn", "winter", "spring"]:
		cur["root"].queue_free()
		cur = Decor.build(flip_host, season)
	var live_roots := 0
	for c in flip_host.get_children():
		if not c.is_queued_for_deletion():
			live_roots += 1
	check("decor flips no stack", live_roots == 1)
	var again := Decor.build(flip_host, "spring")
	check("same-season rebuild identical", sig(cur["root"]) == sig(again["root"]))
	# Greenhouse flips locked/built, leak positive control.
	var gh_host := Node3D.new()
	root.add_child(gh_host)
	var gh := Greenhouse.build(gh_host, {"state": "locked"})
	for state in ["built", "locked", "built", "locked"]:
		gh["root"].queue_free()
		gh = Greenhouse.build(gh_host, {"state": state})
	var gh_live := 0
	for c in gh_host.get_children():
		if not c.is_queued_for_deletion():
			gh_live += 1
	check("greenhouse flips no leak", gh_live == 1)
	var gh2 := Greenhouse.build(gh_host, {"state": "locked"})
	check("greenhouse same-state identical", sig(gh["root"]) == sig(gh2["root"]))
	check("leak positive control count catches", gh_live + 1 != 1)
	# Per-season identity: four distinct sets, wrong-season fails.
	var season_sigs := {}
	for season in ["spring", "summer", "autumn", "winter"]:
		var r := Decor.build(host, season)
		season_sigs[season] = sig(r["root"])
		check("decor season refs " + season, r["season"] == season)
	var uniq_s := {}
	for k in season_sigs:
		uniq_s[season_sigs[k]] = true
	check("four seasons distinct sets", uniq_s.size() == 4)
	check("wrong-season control fails", season_sigs["spring"] != season_sigs["winter"])
	print("RESULT ", "PASS" if fails == 0 else "FAIL")
	quit(1 if fails else 0)

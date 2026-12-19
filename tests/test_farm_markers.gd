extends SceneTree
## Farm markers pins. Standalone until schema wires it in.
## Run: godot --headless --fixed-fps 60 -s tests/test_farm_markers.gd

const Markers := preload("res://game/farm_markers.gd")
const FarmVisuals := preload("res://game/farm_visuals.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _named(root: Node, part_name: String) -> int:
	var n := 1 if str(root.get_meta("part", "")) == part_name else 0
	for child in root.get_children():
		n += _named(child, part_name)
	return n

func _init() -> void:
	var host := Node3D.new()
	root.add_child(host)
	check("normalize fallbacks plain",
		Markers.normalize_kind("bogus") == "generic"
		and Markers.normalize_state("bogus") == "empty"
		and Markers.normalize_kind("hut") == "hut"
		and Markers.normalize_state("ready") == "ready")
	var specs: Array = []
	for i in Markers.KINDS.size():
		specs.append({"kind": Markers.KINDS[i], "state": "ready",
			"at": Vector3(float(i) * 4.0, 0, 0)})
	var refs := Markers.build(host, specs)
	check("all kinds built", refs["markers"].size() == 6)
	check("markers mesh budget",
		FarmVisuals.count_meshes(refs["root"]) < 60,
		FarmVisuals.count_meshes(refs["root"]))
	check("markers positive control",
		FarmVisuals.count_meshes(refs["root"]) > 15,
		FarmVisuals.count_meshes(refs["root"]))
	check("kind glyphs present",
		_named(refs["root"], "IconHutRoof") == 1
		and _named(refs["root"], "IconFlame") == 1
		and _named(refs["root"], "IconDrop") == 1
		and _named(refs["root"], "IconLeaf") == 2
		and _named(refs["root"], "IconEnvelope") == 1
		and _named(refs["root"], "IconTikiRoof") == 1)
	check("every marker has ring and chevron",
		_named(refs["root"], "Ring") == 6
		and _named(refs["root"], "Chevron") == 6)
	var locked := Markers.marker(host, "forge", "locked", Vector3.ZERO)
	check("locked marker padlock", _named(locked["root"], "Padlock") == 1
		and _named(locked["root"], "PadlockShackle") == 1)
	var unknown := Markers.marker(host, "bogus", "bogus", Vector3.ZERO)
	check("unknown kind state plain diamond empty",
		unknown["kind"] == "generic" and unknown["state"] == "empty"
		and _named(unknown["root"], "IconDiamond") == 1)
	# State motion: ready bobs, locked and empty hold still.
	var states := Markers.build(host, [
		{"kind": "hut", "state": "ready", "at": Vector3.ZERO},
		{"kind": "hut", "state": "growing", "at": Vector3(4, 0, 0)},
		{"kind": "hut", "state": "empty", "at": Vector3(8, 0, 0)},
		{"kind": "hut", "state": "locked", "at": Vector3(12, 0, 0)},
	])
	Markers.animate(states, 0.9)
	var ys: Array = []
	for m in states["markers"]:
		ys.append((m["icon"] as Node3D).position.y)
	check("ready marker bobs off height", absf(ys[0] - 3.2) > 0.01, ys)
	check("empty and locked hold height",
		absf(ys[2] - 3.2) < 0.001 and absf(ys[3] - 3.2) < 0.001, ys)
	check("ready ring pulses",
		absf((states["markers"][0]["ring"] as Node3D).scale.x - 1.0) > 0.01)
	Markers.animate(Markers.build(host, []), 1.0)
	check("animate empty set safe", true)
	# Full farm set budget: 5 kinds + 48 plot markers worst case.
	var full: Array = []
	for i in 48:
		full.append({"kind": "plots", "state": "ready",
			"at": Vector3(float(i % 8), 0, float(i / 8))})
	var full_refs := Markers.build(host, full)
	check("48 plot markers mesh budget",
		FarmVisuals.count_meshes(full_refs["root"]) < 260,
		FarmVisuals.count_meshes(full_refs["root"]))
	host.queue_free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

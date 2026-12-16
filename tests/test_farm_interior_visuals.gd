extends SceneTree
## Farm interior visuals pins. Standalone until schema wires it in.
## Run: godot --headless --fixed-fps 60 -s tests/test_farm_interior_visuals.gd

const Interior := preload("res://game/farm_interior_visuals.gd")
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
		Interior.normalize_pc_state("bogus") == "empty"
		and Interior.normalize_phase("bogus") == "day"
		and Interior.normalize_pc_state("installed") == "installed")
	var empty := Interior.build(host, {"pc_state": "empty", "phase": "night"})
	check("empty slot ghost, no screen",
		_named(empty["root"], "PcSlotGhost") == 1
		and _named(empty["root"], "PcScreen") == 0
		and empty["screen"] == null)
	check("empty interior positive control",
		FarmVisuals.count_meshes(empty["root"]) > 40,
		FarmVisuals.count_meshes(empty["root"]))
	check("empty interior mesh budget",
		FarmVisuals.count_meshes(empty["root"]) < 130,
		FarmVisuals.count_meshes(empty["root"]))
	check("furniture present",
		_named(empty["root"], "BedFrame") == 1
		and _named(empty["root"], "Blanket") == 1
		and _named(empty["root"], "TableTop") == 1
		and _named(empty["root"], "LampFlame") == 1
		and _named(empty["root"], "ShelfBoard") == 3
		and _named(empty["root"], "ShelfPotion") > 0)
	var installed := Interior.build(host,
		{"pc_state": "installed", "phase": "night"})
	# Positive control: installed actually differs from empty slot.
	check("installed pc differs from empty slot",
		_named(installed["root"], "PcScreen") == 1
		and _named(installed["root"], "PcSlotGhost") == 0
		and _named(installed["root"], "Keyboard") == 1
		and _named(installed["root"], "PcTower") == 1
		and installed["screen"] != null)
	check("installed mesh count differs",
		FarmVisuals.count_meshes(installed["root"])
		!= FarmVisuals.count_meshes(empty["root"]),
		[FarmVisuals.count_meshes(empty["root"]),
			FarmVisuals.count_meshes(installed["root"])])
	check("installed mesh budget",
		FarmVisuals.count_meshes(installed["root"]) < 140,
		FarmVisuals.count_meshes(installed["root"]))
	var unknown := Interior.build(host, {"pc_state": "bogus", "phase": "bogus"})
	check("unknown state phase fall back plainly",
		unknown["pc_state"] == "empty" and unknown["phase"] == "day"
		and _named(unknown["root"], "PcSlotGhost") == 1)
	# Animate actually moves glow: lamp flicker and screen pulse.
	var lamp_mat := (installed["lamp"] as MeshInstance3D) \
		.material_override as StandardMaterial3D
	var screen_mat := (installed["screen"] as MeshInstance3D) \
		.material_override as StandardMaterial3D
	Interior.animate(installed, 0.0)
	var lamp_a := lamp_mat.emission_energy_multiplier
	var screen_a := screen_mat.emission_energy_multiplier
	Interior.animate(installed, 0.7)
	check("animate flickers lamp",
		absf(lamp_mat.emission_energy_multiplier - lamp_a) > 0.01,
		[lamp_a, lamp_mat.emission_energy_multiplier])
	check("animate pulses screen glow",
		absf(screen_mat.emission_energy_multiplier - screen_a) > 0.01,
		[screen_a, screen_mat.emission_energy_multiplier])
	Interior.animate(empty, 1.0)
	check("animate empty slot safe", true)
	var b := Interior.bounds(Vector3(10, 0, 20))
	check("bounds framing data",
		(b["center"] as Vector3).x == 10.0
		and (b["size"] as Vector3) == Interior.ROOM_SIZE, b)
	host.queue_free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

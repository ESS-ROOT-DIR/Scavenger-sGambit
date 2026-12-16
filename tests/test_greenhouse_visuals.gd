extends SceneTree
## Greenhouse visuals pins. Standalone until schema wires it in.
## Run: godot --headless --fixed-fps 60 -s tests/test_greenhouse_visuals.gd

const Greenhouse := preload("res://game/greenhouse_visuals.gd")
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
	check("normalize fallback plain",
		Greenhouse.normalize_state("bogus") == "locked"
		and Greenhouse.normalize_state("built") == "built")
	var locked := Greenhouse.build(host, {"state": "locked"})
	check("locked is ghost, no glass or planters",
		_named(locked["root"], "GhostPanel") == 4
		and _named(locked["root"], "GlassPanel") == 0
		and _named(locked["root"], "PlanterBox") == 0
		and locked["glow"] == null)
	check("locked foundation and stakes",
		_named(locked["root"], "Foundation") == 1
		and _named(locked["root"], "CornerStake") == 4)
	var built := Greenhouse.build(host, {"state": "built"})
	# Positive control: built actually differs from ghost.
	check("built differs from ghost",
		_named(built["root"], "GlassPanel") > 8
		and _named(built["root"], "GhostPanel") == 0
		and _named(built["root"], "PlanterBox") == 8
		and _named(built["root"], "Sprout") == 24
		and _named(built["root"], "GrowLamp") == 1
		and built["glow"] != null)
	check("built mesh count differs from locked",
		FarmVisuals.count_meshes(built["root"])
		> FarmVisuals.count_meshes(locked["root"]) * 2,
		[FarmVisuals.count_meshes(locked["root"]),
			FarmVisuals.count_meshes(built["root"])])
	# Budget actually enforced: both states under their caps,
	# with positive controls so the caps are not vacuous.
	check("built positive control",
		FarmVisuals.count_meshes(built["root"]) > 80,
		FarmVisuals.count_meshes(built["root"]))
	check("built mesh budget",
		FarmVisuals.count_meshes(built["root"]) < 170,
		FarmVisuals.count_meshes(built["root"]))
	check("locked mesh budget",
		FarmVisuals.count_meshes(locked["root"]) < 60,
		FarmVisuals.count_meshes(locked["root"]))
	var unknown := Greenhouse.build(host, {"state": "bogus"})
	check("unknown state falls back locked plainly",
		unknown["state"] == "locked"
		and _named(unknown["root"], "GhostPanel") == 4)
	# Animate actually moves glow and condensation.
	var glow_mat := (built["glow"] as MeshInstance3D) \
		.material_override as StandardMaterial3D
	var cond_mat := (built["condensation"] as MeshInstance3D) \
		.material_override as StandardMaterial3D
	Greenhouse.animate(built, 0.0)
	var glow_a := glow_mat.emission_energy_multiplier
	var cond_a := cond_mat.albedo_color.a
	Greenhouse.animate(built, 0.8)
	check("animate pulses grow lamp glow",
		absf(glow_mat.emission_energy_multiplier - glow_a) > 0.01,
		[glow_a, glow_mat.emission_energy_multiplier])
	check("animate shimmers condensation",
		absf(cond_mat.albedo_color.a - cond_a) > 0.01,
		[cond_a, cond_mat.albedo_color.a])
	var swayed := false
	for node in built["sway"]:
		if absf(node.rotation.z) > 0.001:
			swayed = true
	check("animate sways sprouts", swayed)
	Greenhouse.animate(locked, 1.0)
	check("animate locked ghost safe", true)
	var b := Greenhouse.bounds(Vector3(5, 0, -5))
	check("bounds framing data",
		(b["center"] as Vector3).x == 5.0
		and (b["size"] as Vector3) == Greenhouse.SIZE, b)
	host.queue_free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

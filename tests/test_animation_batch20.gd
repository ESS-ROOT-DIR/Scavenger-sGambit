extends SceneTree
## Batch 20 pins: bow aim rival priority regression.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch20.gd

const AimCone := preload("res://game/aim_cone.gd")
const AimSnap := preload("res://game/aim_snap.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _node(at: Vector3) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.global_position = at
	return n

func _init() -> void:
	await process_frame
	var origin := Vector3.ZERO
	var forward := Vector3(0, 0, -1)
	var rival := _node(Vector3(0, 0, -10))
	var creature := _node(Vector3(1.5, 0, -3))
	check("bow aim picks rival over near creature",
		AimCone.select(origin, forward, 18.0, [creature, rival],
			[rival], false) == rival)
	var bat := _node(Vector3(0, 1.2, -1.2))
	var rival_melee := _node(Vector3(0, 0, -2.0))
	check("melee bat in face still beats rival",
		AimCone.select(origin, forward, 2.2, [bat, rival_melee],
			[rival_melee], true) == bat)
	# The path main actually runs: AimSnap.
	check("aimsnap bow picks rival over near creature",
		AimSnap.select("touch", origin, forward, 18.0,
			[creature, rival], [rival], false) == rival)
	check("aimsnap melee bat still beats rival",
		AimSnap.select("touch", origin, forward, 2.2,
			[bat, rival_melee], [rival_melee], true) == bat)
	var bow: Resource = load("res://data/weapons/bow.tres")
	var strafing := CharacterBody3D.new()
	strafing.velocity = Vector3(-5.6, 0, 0)
	root.add_child(strafing)
	strafing.global_position = Vector3(0, 0, -10)
	var lead: Vector3 = AimSnap.lead_offset("touch", origin, strafing, bow)
	# Real intercept at bow speed, bounded by LEAD_CAP (aim_snap.gd).
	check("bow lead intercept capped", lead.length() > 1.5
		and lead.length() <= AimSnap.LEAD_CAP, lead)
	check("bow lead keeps aim forward", lead.x < 0.0
		and absf(lead.z) < 0.001 and absf(lead.x) / 10.0 < 0.25, lead)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

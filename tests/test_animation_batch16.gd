extends SceneTree
## Batch 16 pins: aim-cone selection sim.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch16.gd

const AimCone := preload("res://game/aim_cone.gd")
const Creature := preload("res://game/creature.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _node(at: Vector3) -> Node3D:
	var node := Node3D.new()
	root.add_child(node)
	node.global_position = at
	return node

func _init() -> void:
	var origin := Vector3.ZERO
	var forward := Vector3.RIGHT
	var hunt_y: float = Creature.bat_flight_height(true)

	# Cone edge: 60 degree half-angle, vertical excluded.
	for deg in [0.0, 30.0, 55.0, 59.0]:
		var dir := Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg)))
		check("bat in cone at %ddeg" % int(deg),
			AimCone.in_cone(origin, forward,
				dir * 1.4 + Vector3(0, hunt_y, 0), 1.5))
	for deg in [65.0, 90.0, 180.0]:
		var dir := Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg)))
		check("bat rejected outside cone %ddeg" % int(deg),
			not AimCone.in_cone(origin, forward,
				dir * 1.4 + Vector3(0, hunt_y, 0), 1.5))
	check("hunt height never drops bat",
		AimCone.in_cone(origin, forward, Vector3(1.4, 5.0, 0), 1.5))

	# Reach correction: fists reach 1.5, bat at 1.9 hittable.
	check("bat at reach+0.4 selected", AimCone.in_cone(origin, forward,
		Vector3(1.9, hunt_y, 0), 1.5))
	check("bat past tolerance rejected", not AimCone.in_cone(origin, forward,
		Vector3(2.3, hunt_y, 0), 1.5))

	# Priority: nearest wins, rival bonus capped.
	await process_frame
	var bat := _node(Vector3(1.2, hunt_y, 0))
	var rival_far := _node(Vector3(2.0, 0, 0))
	check("bat in face beats far rival",
		AimCone.select(origin, forward, 2.2, [bat, rival_far], [rival_far]) == bat)
	var rival_near := _node(Vector3(1.0, 0, 0.5))
	check("near rival beats bat",
		AimCone.select(origin, forward, 2.2, [bat, rival_near], [rival_near]) == rival_near)
	check("empty cone selects nothing",
		AimCone.select(origin, Vector3.LEFT, 2.2, [bat], []) == null)

	# Crossing lead offset.
	var sword: Resource = load("res://data/weapons/sword.tres")
	var crossing := CharacterBody3D.new()
	crossing.velocity = Vector3(0, 0, 4.5)
	root.add_child(crossing)
	var offset: Vector3 = AimCone.lead_offset(crossing, sword)
	check("crossing lead offsets aim", offset.z > 0.4 and offset.z < 0.8, offset)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

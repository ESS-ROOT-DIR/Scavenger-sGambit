extends SceneTree
## Round one hundred thirteen: attack follow-through in
## LimbAnim, Lilith wings/horns, Atlas rings/cape flare.
## Cosmetic only; hit timing stays with the Attacker.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	_run.call_deferred()
func _body(archetype: String) -> Array:
	var Vessel = load("res://game/vessel.gd")
	var Skin = load("res://game/actor_skin.gd")
	var visual := CharacterBody3D.new()
	root.add_child(visual)
	var rig: Node3D = Skin.apply_data(visual,
		Vessel.mantle_data({}, archetype), "medium", archetype)
	var anim = load("res://addons/anim/limb_anim.gd").new()
	anim.rig = rig
	anim.body = visual
	return [visual, rig, anim]
func _run() -> void:
	root.size = Vector2i(2400, 1080)
	var Anim = load("res://addons/anim/limb_anim.gd")
	# Follow-through curve: nothing during windup/strike,
	# peaks past the hit, settled by p=1.
	check("follow curve shape",
		Anim.follow_through(0.3) == 0.0
		and Anim.follow_through(0.75) > 0.8
		and Anim.follow_through(1.0) == 0.0,
		[Anim.follow_through(0.3), Anim.follow_through(0.75),
			Anim.follow_through(1.0)])
	# Lilith: horns and named wings exist on the mantle.
	var lil := _body("phantom")
	for i in 5:
		await process_frame
	var rig_l: Node3D = lil[1]
	check("lilith horns present",
		rig_l.find_child("HornL", true, false) != null
		and rig_l.find_child("HornR", true, false) != null)
	var wing_l: Node3D = rig_l.find_child("BatWingL", true, false)
	var wing_r: Node3D = rig_l.find_child("BatWingR", true, false)
	check("lilith wings named pair",
		wing_l != null and wing_r != null)
	# Wing flare rides the attack follow-through.
	var anim_l = lil[2]
	anim_l.pose(0.0, 0.0, "stab", 0.2, false, false, false,
		false, "", "phantom")
	var rest_z: float = wing_l.rotation.z if wing_l else 0.0
	anim_l.pose(0.0, 0.0, "stab", 0.75, false, false, false,
		false, "", "phantom")
	check("lilith wings flare on follow-through",
		wing_l != null and absf(wing_l.rotation.z - rest_z) > 0.15
		and anim_l.follow_amount > 0.8,
		[rest_z, wing_l.rotation.z if wing_l else -9,
			anim_l.follow_amount])
	# Follow-through twists the rig and throws the off arm
	# back past the strike, then settles at p=1.
	var joint_root: Node3D = anim_l._joint_root()
	var arm_l: Node3D = joint_root.get_node_or_null("ArmL")
	check("follow-through off arm and rig twist",
		arm_l != null and arm_l.rotation.x < -0.3
		and absf(rig_l.rotation.y) > 0.05,
		[arm_l.rotation.x if arm_l else 9, rig_l.rotation.y])
	anim_l.pose(0.0, 0.0, "stab", 1.0, false, false, false,
		false, "", "phantom")
	check("follow-through settles clean",
		anim_l.follow_amount == 0.0
		and absf(rig_l.rotation.y) < 0.001,
		[anim_l.follow_amount, rig_l.rotation.y])
	# Atlas: three named armillary rings spin over time,
	# cape flares on follow-through.
	var atl := _body("shield")
	for i in 5:
		await process_frame
	var rig_a: Node3D = atl[1]
	var rings: Array = rig_a.find_children("ArmillaryRing*",
		"MeshInstance3D", true, false)
	check("atlas three armillary rings", rings.size() == 3,
		rings.size())
	var anim_a = atl[2]
	anim_a._idle_phase = 0.0
	anim_a.pose(0.0, 0.0, "chop", 1.0, false, false, false,
		false, "", "shield")
	var ring_rot: Vector3 = rings[0].rotation if rings else Vector3.ZERO
	anim_a._idle_phase = 1.0
	anim_a.pose(0.0, 0.0, "chop", 1.0, false, false, false,
		false, "", "shield")
	check("atlas rings spin",
		rings.size() == 3 and rings[0].rotation != ring_rot,
		[ring_rot, rings[0].rotation if rings else Vector3.ZERO])
	var cape: Node3D = rig_a.find_child("Cape", true, false)
	anim_a.pose(0.0, 0.0, "chop", 0.2, false, false, false,
		false, "", "shield")
	var cape_rest: float = cape.rotation.x if cape else 0.0
	anim_a.pose(0.0, 0.0, "chop", 0.75, false, false, false,
		false, "", "shield")
	check("atlas cape flares on follow-through",
		cape != null and cape.rotation.x - cape_rest > 0.15,
		[cape_rest, cape.rotation.x if cape else -9])
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)

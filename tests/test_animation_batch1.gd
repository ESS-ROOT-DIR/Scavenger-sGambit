extends SceneTree
## Animation batch 1 pins: flinch, hit flash, bat flap, death fall.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch1.gd

const LimbAnim := preload("res://addons/anim/limb_anim.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

class FakeBody:
	extends CharacterBody3D
	var climbing := false
	var dashing := false
	var facing := Vector3(0, 0, -1)

func _make_anim(kind: String = "") -> Dictionary:
	var body := FakeBody.new()
	root.add_child(body)
	var rig := Node3D.new()
	rig.name = "Rig"
	body.add_child(rig)
	for joint_name in ["ArmL", "ArmR", "LegL", "LegR", "Head"]:
		var joint := Node3D.new()
		joint.name = joint_name
		joint.set_meta("rest", Vector3.ZERO)
		rig.add_child(joint)
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		joint.add_child(mesh)
	var anim: Node = LimbAnim.new()
	anim.name = "LimbAnim"
	anim.kind = kind
	anim.body = body
	anim.rig = rig
	body.add_child(anim)
	return {"body": body, "rig": rig, "anim": anim}

func _init() -> void:
	# Flinch: frontal hit throws head back, then decays to neutral.
	var a := _make_anim()
	a.anim.flinch(Vector3(0, 0, 1), false)
	a.anim.pose(0.0, 0.0, "punch", 1.0, false, false)
	var head: Node3D = a.rig.get_node("Head")
	check("flinch frontal head recoils back", head.rotation.x < -0.3, head.rotation.x)
	for i in 30:
		a.anim._process(1.0 / 60.0)
	check("flinch decays to neutral", absf(head.rotation.x) < 0.05, head.rotation.x)
	# Side hit rolls.
	a.anim.flinch(Vector3(1, 0, 0), false)
	a.anim.pose(0.0, 0.0, "punch", 1.0, false, false)
	check("flinch side hit rolls head", absf(head.rotation.z) > 0.15, head.rotation.z)

	# Hit flash: overlay appears, clears, base material untouched.
	var mesh: MeshInstance3D = a.rig.get_node("ArmR").get_child(0)
	a.anim.hit_flash(false)
	check("hit flash overlay set", mesh.material_overlay != null)
	check("hit flash leaves base material alone", mesh.material_override == null)
	for i in 12:
		a.anim._process(1.0 / 60.0)
	check("hit flash overlay clears", mesh.material_overlay == null)
	a.anim.hit_flash(true)
	check("crit flash overlay set", mesh.material_overlay != null)

	# Bat flap: wings mirror around Z, flap at zero speed.
	var b := _make_anim("bat")
	b.anim._flap_phase = PI / 2.0
	b.anim._rig_base_ready = true
	b.anim._rig_base_y = 0.0
	b.anim.pose(0.0, 0.0, "punch", 1.0, false, false)
	var arm_l: Node3D = b.rig.get_node("ArmL")
	var arm_r: Node3D = b.rig.get_node("ArmR")
	check("bat wings mirror not seesaw",
		arm_l.rotation.z < -0.5 and arm_r.rotation.z > 0.5
		and absf(arm_l.rotation.z + arm_r.rotation.z) < 0.001,
		[arm_l.rotation.z, arm_r.rotation.z])
	check("bat arms do not walk-swing", absf(arm_l.rotation.x) < 0.001 and absf(arm_r.rotation.x) < 0.001)
	var phase_before: float = b.anim._flap_phase
	b.anim._process(1.0 / 60.0)
	check("bat flaps at zero speed", b.anim._flap_phase > phase_before)

	# Death fall: visible during fall, hidden after, reset restores.
	var c := _make_anim()
	c.anim._process(1.0 / 60.0)
	c.anim.start_death_fall(0.45)
	check("death fall keeps body visible", c.body.visible)
	c.anim._process(0.2)
	check("death fall rotates rig back", c.rig.rotation.x < -0.5, c.rig.rotation.x)
	check("death fall still visible mid-fall", c.body.visible)
	c.anim._process(0.3)
	check("death fall hides body after", not c.body.visible)
	c.body.visible = true
	c.anim.reset_pose()
	check("reset_pose restores rig", absf(c.rig.rotation.x) < 0.001, c.rig.rotation.x)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

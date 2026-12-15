extends SceneTree
## Animation batch 5 pins: haptics helper, Monk whiff, pose snaps.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch5.gd

const Haptics := preload("res://addons/anim/haptics.gd")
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
	var gliding := false
	var monk_spinning := false
	var facing := Vector3(0, 0, -1)

func _make_anim() -> Dictionary:
	var body := FakeBody.new()
	root.add_child(body)
	var rig := Node3D.new()
	body.add_child(rig)
	for joint_name in ["ArmL", "ArmR", "LegL", "LegR", "Head"]:
		var joint := Node3D.new()
		joint.name = joint_name
		joint.set_meta("rest", Vector3.ZERO)
		rig.add_child(joint)
	var anim: Node = LimbAnim.new()
	anim.body = body
	anim.rig = rig
	body.add_child(anim)
	anim._rig_base_ready = true
	return {"body": body, "rig": rig, "anim": anim}

func _init() -> void:
	# Haptics table and trigger.
	Haptics.reset()
	Haptics.enabled = true
	check("pattern table complete", Haptics.PATTERNS.size() >= 10)
	check("slam strongest", Haptics.pattern("slam")[0] >= Haptics.pattern("dash")[0])
	check("unknown pattern refused", not Haptics.play("nope"))
	check("play fires headless-safe", Haptics.play("slam"))
	check("last pattern recorded", Haptics.last_pattern() == "slam")
	check("throttle blocks chain buzz", not Haptics.play("rocket"))
	check("damaged bypasses throttle", Haptics.play("damaged"))
	Haptics.enabled = false
	check("disabled is no-op", not Haptics.play("kill"))
	Haptics.enabled = true

	# Monk whiff never buzzes, contact does.
	Haptics.reset()
	check("monk whiff no buzz", not Haptics.monk_feedback(false)
		and Haptics.play_count() == 0)
	check("monk contact buzzes", Haptics.monk_feedback(true)
		and Haptics.last_pattern() == "monk_contact")

	# Pose snap cleanup.
	var a := _make_anim()
	var arm_r: Node3D = a.rig.get_node("ArmR")
	var arm_l: Node3D = a.rig.get_node("ArmL")
	a.anim.pose(0.0, 0.0, "chop", 0.99, false, false)
	check("chop recovers to neutral", absf(arm_r.rotation.x) < 0.05, arm_r.rotation.x)
	a.anim.pose(0.0, 0.0, "heavy_cleave", 0.99, false, false)
	check("cleave recovers to neutral", absf(arm_r.rotation.x) < 0.05, arm_r.rotation.x)
	a.anim.pose(0.0, 0.0, "bow", 0.05, false, false)
	var early_draw: float = arm_r.rotation.x
	a.anim.pose(0.0, 0.0, "bow", 0.45, false, false)
	check("bow draw builds", arm_r.rotation.x > early_draw + 0.8,
		[early_draw, arm_r.rotation.x])
	check("bow arm raised at full draw", absf(arm_l.rotation.x - PI * 0.5) < 0.05,
		arm_l.rotation.x)
	a.anim.pose(0.0, 0.0, "bow", 0.99, false, false)
	check("bow lowers after release", absf(arm_l.rotation.x) < 0.1, arm_l.rotation.x)
	a.anim.pose(0.0, 0.0, "recoil", 0.5, false, false)
	check("recoil kicks weapon arm back", arm_r.rotation.x < PI * 0.5 - 0.4,
		arm_r.rotation.x)
	check("recoil pushes arm back", arm_r.position.z > 0.15, arm_r.position.z)
	a.anim.pose(0.0, 0.0, "blow", 0.05, false, false)
	var early_blow: float = arm_l.rotation.x
	a.anim.pose(0.0, 0.0, "blow", 0.5, false, false)
	check("blow raises smoothly", arm_l.rotation.x > early_blow + 0.8,
		[early_blow, arm_l.rotation.x])

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

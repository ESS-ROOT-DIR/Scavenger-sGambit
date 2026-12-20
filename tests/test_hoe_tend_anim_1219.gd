extends SceneTree
## Hoe tend animation pins (Micheal 2026-12-19 sexy):
## lift/strike/bite/drag cycle behavior, whole body,
## dirt burst, clear restores. Positive controls: blade
## really leaves soil on lift and really bites at phase.
## Run: godot --headless --fixed-fps 60 -s tests/test_hoe_tend_anim_1219.gd

const HoeTendAnim := preload(
	"res://addons/hoe_tend_anim/hoe_tend_anim.gd")

class FakePlayer:
	extends CharacterBody3D
	var facing_yaw := 0.0

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _blade_forward(pose: Dictionary) -> float:
	return float(pose["hoe_forward"]) \
		+ sin(float(pose["hoe_pitch"])) * 1.45

func _init() -> void:
	var lift := HoeTendAnim.pose_at(
		HoeTendAnim.PERIOD * 0.30)
	var bite := HoeTendAnim.pose_at(
		HoeTendAnim.PERIOD * HoeTendAnim.BITE_PHASE)
	var drag := HoeTendAnim.pose_at(
		HoeTendAnim.PERIOD * HoeTendAnim.DRAG_END)
	check("lift clears the crop",
		float(lift["blade_height"]) > 0.35, lift)
	check("bite lands in soil",
		float(bite["blade_height"]) <= 0.1, bite)
	check("drag pulls blade to feet",
		_blade_forward(drag) < _blade_forward(bite) - 0.3,
		[_blade_forward(drag), _blade_forward(bite)])
	# Strike accelerates: pitch travel per second on the
	# strike beats the lift, so it chops, not wobbles.
	var lift_rate := absf(float(lift["hoe_pitch"])
		- float(HoeTendAnim.pose_at(0.0)["hoe_pitch"])) \
		/ (HoeTendAnim.PERIOD * 0.30)
	var strike_rate := absf(float(bite["hoe_pitch"])
		- float(lift["hoe_pitch"])) \
		/ (HoeTendAnim.PERIOD * 0.16)
	check("strike faster than lift",
		strike_rate > lift_rate, [strike_rate, lift_rate])
	check("torso drives the bite",
		float(bite["torso_lean"]) > float(lift["torso_lean"]) + 0.2
		and float(bite["hip_drop"]) > 0.08, [lift, bite])
	check("knees and head work the bite",
		float(bite["knee_l"]) > float(lift["knee_l"])
		and float(bite["head_pitch"]) > float(lift["head_pitch"]),
		[lift, bite])
	var arms_forward := true
	var never_overhead := true
	for i in 33:
		var p := HoeTendAnim.pose_at(
			HoeTendAnim.PERIOD * float(i) / 32.0)
		if float(p["arm_l"]) <= 0.0 or float(p["arm_r"]) <= 0.0:
			arms_forward = false
		if float(p["hoe_pitch"]) > 1.2:
			never_overhead = false
	check("arms forward whole cycle", arms_forward)
	check("hoe never overhead", never_overhead)
	check("cycle wraps clean",
		absf(float(HoeTendAnim.pose_at(0.0)["hoe_pitch"])
			- float(HoeTendAnim.pose_at(
				HoeTendAnim.PERIOD)["hoe_pitch"])) < 0.001)
	# Apply on a fake rig: joints, lean, dirt, clear.
	var player := FakePlayer.new()
	root.add_child(player)
	var rig := Node3D.new()
	rig.name = "Character"
	rig.position.y = -0.85
	player.add_child(rig)
	for joint_name in ["ArmL", "ArmR", "Head", "LegL", "LegR"]:
		var joint := Node3D.new()
		joint.name = joint_name
		rig.add_child(joint)
		var sub := Node3D.new()
		sub.name = "Elbow" if joint_name.begins_with("Arm") \
			else "Knee"
		if joint_name != "Head":
			joint.add_child(sub)
	var hoe := Node3D.new()
	root.add_child(hoe)
	var anim = HoeTendAnim.new()
	anim.setup(root, player)
	anim.apply(player, hoe,
		HoeTendAnim.PERIOD * 0.44, 0.016, 0.42)
	var pose: Dictionary = anim.apply(player, hoe,
		HoeTendAnim.PERIOD * HoeTendAnim.BITE_PHASE,
		0.016, 0.42)
	var arm_l := player.find_child("ArmL", true, false) as Node3D
	# Turned body (Micheal 2026-12-20): rig yawed 90
	# degrees, lean rides local z toward the soil.
	# Fake arms have no length, IK leaves them; the
	# round twenty-nine pin proves hands on grips
	# with a real-length rig.
	check("apply turns rig ninety to hoe",
		absf(absf(rig.rotation.y) - PI * 0.5) < 0.01,
		rig.rotation)
	check("apply leans and drops rig",
		rig.rotation.z > 0.35 and rig.position.y < -0.9,
		[rig.rotation, rig.position])
	check("bite bursts dirt", anim.live_clods() > 0,
		anim.live_clods())
	check("blade at soil on bite",
		absf(float(pose["blade_at"].y) - 0.47) < 0.01, pose)
	anim.clear()
	check("clear restores rig and dirt",
		rig.rotation == Vector3.ZERO
		and absf(rig.position.y + 0.85) < 0.001
		and anim.live_clods() == 0,
		[rig.rotation, rig.position, anim.live_clods()])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Round one hundred forty-nine (Micheal 2026-12-23):
## hoe passes through his body during part of the tend
## stroke; arms stretched out a bit, knee and torso
## bend so he is not tilting off the ground. Real farm
## body, real hoe geometry, sampled across the whole
## cycle standing beside the bed and on the bed:
## feet planted, shaft clear of torso and thighs,
## hands truly on grips with arms stretched, knees
## bent, torso hinged, blade bites soil.
## Run: godot --headless --fixed-fps 60 -s tests/test_overnight_round149_1219.gd

const HoeTendAnim := preload(
	"res://addons/hoe_tend_anim/hoe_tend_anim.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

## Closest distance between two 3D segments.
func _seg_dist(p1: Vector3, q1: Vector3,
		p2: Vector3, q2: Vector3) -> float:
	var d1 := q1 - p1
	var d2 := q2 - p2
	var r := p1 - p2
	var a := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(r)
	var s := 0.0
	var t := 0.0
	if a <= 0.000001 and e <= 0.000001:
		return r.length()
	if a <= 0.000001:
		t = clampf(f / e, 0.0, 1.0)
	else:
		var c := d1.dot(r)
		if e <= 0.000001:
			s = clampf(-c / a, 0.0, 1.0)
		else:
			var b := d1.dot(d2)
			var denom := a * e - b * b
			if denom > 0.000001:
				s = clampf((b * f - c * e) / denom, 0.0, 1.0)
			t = (b * s + f) / e
			if t < 0.0:
				t = 0.0
				s = clampf(-c / a, 0.0, 1.0)
			elif t > 1.0:
				t = 1.0
				s = clampf((b - c) / a, 0.0, 1.0)
	return (p1 + d1 * s).distance_to(p2 + d2 * t)

func _joint(player: Node3D, joint_name: String) -> Node3D:
	return player.find_child(joint_name, true, false) as Node3D

func _hand_at(player: Node3D, arm_name: String) -> Vector3:
	var arm := _joint(player, arm_name)
	var elbow := arm.get_node_or_null("Elbow") as Node3D
	var hand := elbow.get_node_or_null("Hand") as Node3D
	return hand.global_position

func _arm_len(player: Node3D, arm_name: String) -> float:
	var arm := _joint(player, arm_name)
	var elbow := arm.get_node_or_null("Elbow") as Node3D
	var hand := elbow.get_node_or_null("Hand") as Node3D
	return elbow.position.length() + hand.position.length()

func _scenario(player: Node3D, hoe: Node3D, anim,
		ground_y: float, label: String) -> void:
	anim.clear()
	anim.setup(root, player)
	var foot0 := {}
	var max_drift := 0.0
	var min_ankle := 99.0
	var max_ankle := -99.0
	var min_torso := 99.0
	var min_thigh := 99.0
	var max_grip_err := 0.0
	var bite_stretch := 0.0
	var bite_knee := 0.0
	var bite_lean := 0.0
	var bite_blade := 99.0
	var lift_blade := -99.0
	for i in 51:
		var phase := float(i) / 50.0
		var pose: Dictionary = anim.apply(player, hoe,
			HoeTendAnim.PERIOD * phase, 0.016, ground_y)
		for leg_name in ["LegL", "LegR"]:
			var leg := _joint(player, leg_name)
			var knee := leg.get_node_or_null("Knee") as Node3D
			var foot := knee.get_node_or_null("Foot") as Node3D
			var fp := foot.global_position
			if not foot0.has(leg_name):
				foot0[leg_name] = fp
			max_drift = maxf(max_drift,
				Vector2(fp.x - foot0[leg_name].x,
					fp.z - foot0[leg_name].z).length())
			min_ankle = minf(min_ankle, fp.y - player.position.y)
			max_ankle = maxf(max_ankle, fp.y - player.position.y)
		var shaft_top := hoe.to_global(Vector3(0, 0.25, 0))
		var shaft_end := hoe.to_global(HoeTendAnim.BLADE_LOCAL)
		var hip_c := (_joint(player, "LegL").global_position
			+ _joint(player, "LegR").global_position) * 0.5
		var sho_c := (_joint(player, "ArmL").global_position
			+ _joint(player, "ArmR").global_position) * 0.5
		min_torso = minf(min_torso,
			_seg_dist(shaft_top, shaft_end, hip_c, sho_c))
		for leg_name in ["LegL", "LegR"]:
			var leg := _joint(player, leg_name)
			var knee := leg.get_node_or_null("Knee") as Node3D
			min_thigh = minf(min_thigh, _seg_dist(
				shaft_top, shaft_end,
				leg.global_position, knee.global_position))
		var grip_far := hoe.to_global(
			Vector3(0, HoeTendAnim.GRIP_FAR_Y, 0))
		var grip_low := hoe.to_global(
			Vector3(0, HoeTendAnim.GRIP_LOW_Y, 0))
		max_grip_err = maxf(max_grip_err,
			_hand_at(player, "ArmR").distance_to(grip_far))
		max_grip_err = maxf(max_grip_err,
			_hand_at(player, "ArmL").distance_to(grip_low))
		if absf(phase - HoeTendAnim.BITE_PHASE) < 0.011:
			var sho_l := _joint(player, "ArmL").global_position
			bite_stretch = sho_l.distance_to(grip_low) \
				/ _arm_len(player, "ArmL")
			var leg_l := _joint(player, "LegL")
			var knee_l := leg_l.get_node_or_null("Knee") as Node3D
			var thigh := (knee_l.global_position
				- leg_l.global_position).normalized()
			var foot_l := knee_l.get_node_or_null("Foot") as Node3D
			var shin := (foot_l.global_position
				- knee_l.global_position).normalized()
			bite_knee = acos(clampf(thigh.dot(shin), -1.0, 1.0))
			var axis := (sho_c - hip_c).normalized()
			bite_lean = acos(clampf(axis.dot(Vector3.UP),
				-1.0, 1.0))
			bite_blade = float(pose["blade_height"])
		if absf(phase - 0.30) < 0.011:
			lift_blade = float(pose["blade_height"])
	print(label, " metrics drift=", snappedf(max_drift, 0.001),
		" ankle=[", snappedf(min_ankle, 0.001), ",",
		snappedf(max_ankle, 0.001), "] torso=",
		snappedf(min_torso, 0.001), " thigh=",
		snappedf(min_thigh, 0.001), " grip_err=",
		snappedf(max_grip_err, 0.001), " stretch=",
		snappedf(bite_stretch, 0.001), " knee=",
		snappedf(bite_knee, 0.001), " lean=",
		snappedf(bite_lean, 0.001))
	check(label + " feet planted no drift", max_drift < 0.06,
		max_drift)
	check(label + " ankles stay grounded",
		min_ankle > 0.0 and max_ankle < 0.22,
		[min_ankle, max_ankle])
	check(label + " shaft clears torso", min_torso > 0.24,
		min_torso)
	check(label + " shaft clears thighs", min_thigh > 0.16,
		min_thigh)
	check(label + " hands on grips", max_grip_err < 0.04,
		max_grip_err)
	check(label + " low arm stretched at bite",
		bite_stretch > 0.72 and bite_stretch < 1.01,
		bite_stretch)
	check(label + " knee bent at bite", bite_knee > 0.30,
		bite_knee)
	check(label + " torso hinged at bite", bite_lean > 0.28,
		bite_lean)
	check(label + " blade bites soil", bite_blade <= 0.12,
		bite_blade)
	check(label + " lift clears soil", lift_blade > 0.30,
		lift_blade)

func _init() -> void:
	var player: Node3D = preload(
		"res://game/player.gd").new()
	player.position = Vector3.ZERO
	root.add_child(player)
	player.set_process(false)
	var limb := player.get_node_or_null("LimbAnim")
	if limb != null:
		limb.set_process(false)
	var hoe := Node3D.new()
	hoe.name = "Hoe"
	root.add_child(hoe)
	for i in 4:
		await process_frame
	player.set_process(false)
	if limb != null:
		limb.set_process(false)
	var anim = HoeTendAnim.new()
	# Standing on the ground beside the bed: soil top
	# sits 0.42 over the feet.
	_scenario(player, hoe, anim, 0.42, "beside bed")
	# Standing on the bed itself, Micheal's screenshot:
	# soil top is the ground under his feet.
	_scenario(player, hoe, anim, 0.0, "on bed")
	# Bed edge: front foot lands on the bed top, back
	# foot on grass. The caller's ground sampler owns
	# that truth; ankles must sit on their own ground.
	anim.clear()
	anim.setup(root, player)
	var sampler := func(x: float, z: float) -> float:
		return 0.42 if z < -0.2 else 0.0
	anim.apply(player, hoe,
		HoeTendAnim.PERIOD * HoeTendAnim.BITE_PHASE,
		0.016, 0.42, sampler)
	var leg_l := _joint(player, "LegL")
	var foot_l := (leg_l.get_node_or_null("Knee") as Node3D) \
		.get_node_or_null("Foot") as Node3D
	var leg_r := _joint(player, "LegR")
	var foot_r := (leg_r.get_node_or_null("Knee") as Node3D) \
		.get_node_or_null("Foot") as Node3D
	check("bed edge front foot on bed top",
		absf(foot_l.global_position.y - 0.51) < 0.02,
		foot_l.global_position)
	check("bed edge back foot on grass",
		absf(foot_r.global_position.y - 0.09) < 0.02,
		foot_r.global_position)
	anim.clear()
	var rig := _joint(player, "Character")
	check("clear restores rig upright",
		rig.rotation.length() < 0.01, rig.rotation)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends RefCounted
## Fishing pose (Micheal 2026-12-20 06:34 EST):
## pole tucked to the right side, right hand on the
## end of the pole, left hand further up a tad where
## the reel would be. Pulling in, the LEFT hand
## reels the reel, close to the reel on the pole
## (Micheal correction 07:10); right hand holds the
## butt tucked. Same two-bone IK standard as the
## hoe (perfect, untouched). Caller passes player,
## pole tool node, state, clock; grips are pole-local
## z (butt +z toward hand, tip -z forward).
const GRIP_RIGHT_Z := 0.38 ## end of pole
const GRIP_LEFT_Z := -0.05 ## up a tad, at the reel
const REEL_Z := -0.05
const REEL_SPIN_SPEED := 9.0 ## rad/s crank
const CRANK_RADIUS := 0.055 ## close to the reel

var spin := 0.0

var _rest: Dictionary = {}
var _active := false

## Capture arm rest once, release on clear: walking
## away or ending must hand arms back to locomotion
## (Micheal 2026-12-20 10:09 EST, weird fishing arms).
func _capture_rest(player: Node3D) -> void:
	if _active:
		return
	_active = true
	_rest.clear()
	for arm_name in ["ArmL", "ArmR"]:
		var arm := player.find_child(arm_name,
			true, false) as Node3D
		if arm != null:
			_rest[arm] = arm.transform
			var elbow := arm.find_child("Elbow",
				true, false) as Node3D
			if elbow != null:
				_rest[elbow] = elbow.transform

func clear() -> void:
	if not _active:
		return
	_active = false
	for joint in _rest:
		if is_instance_valid(joint):
			(joint as Node3D).transform = _rest[joint]

## Arm children run along local -Y (elbow, then
## hand); the basis is built so elbow rotation.x
## is the bend, pole picks where the elbow points.
## Missing joints leave the arm as posed.
func _ik_arm(player: Node3D, arm_name: String,
		target: Vector3, pole: Vector3) -> void:
	var arm := player.find_child(arm_name, true,
		false) as Node3D
	if arm == null:
		return
	var elbow := arm.get_node_or_null("Elbow") as Node3D
	if elbow == null:
		return
	var hand := elbow.get_node_or_null("Hand") as Node3D
	var l1 := elbow.position.length()
	var l2 := hand.position.length() if hand != null \
		else 0.34
	if l1 < 0.01 or l2 < 0.01:
		return
	var shoulder := arm.global_position
	var to_target := target - shoulder
	var dist := clampf(to_target.length(),
		absf(l1 - l2) + 0.02, l1 + l2 - 0.02)
	if to_target.length() < 0.001:
		return
	var dir := to_target.normalized()
	var goal := shoulder + dir * dist
	var cos_a := clampf(
		(l1 * l1 + dist * dist - l2 * l2)
		/ (2.0 * l1 * dist), -1.0, 1.0)
	var pole_perp := pole - dir * pole.dot(dir)
	if pole_perp.length() < 0.001:
		pole_perp = Vector3.DOWN \
			- dir * Vector3.DOWN.dot(dir)
	pole_perp = pole_perp.normalized()
	var upper := dir * cos_a \
		+ pole_perp * sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var elbow_at := shoulder + upper * l1
	var fore := (goal - elbow_at).normalized()
	var cos_bend := clampf(upper.dot(fore), -1.0, 1.0)
	var bend := acos(cos_bend)
	# Basis: local +Y opposite the upper arm, local
	# -Z is where positive elbow bend throws the
	# forearm, so z_axis solves fore = cos*upper
	# - sin*z_axis.
	var y_axis := -upper
	var sin_bend := sin(bend)
	var z_axis: Vector3
	if sin_bend > 0.001:
		z_axis = (upper * cos_bend - fore) / sin_bend
	else:
		z_axis = pole_perp.cross(y_axis)
	z_axis = (z_axis - y_axis * z_axis.dot(y_axis))
	if z_axis.length() < 0.001:
		return
	z_axis = z_axis.normalized()
	var x_axis := y_axis.cross(z_axis).normalized()
	z_axis = x_axis.cross(y_axis).normalized()
	arm.global_transform = Transform3D(
		Basis(x_axis, y_axis, z_axis), shoulder)
	elbow.rotation = Vector3(bend, 0, 0)

## Write one tend frame. ground_y is the plot surface.

## One fishing frame. reeling+holding: LEFT hand
## orbits the reel crank close to the pole reel,
## reel node spins, right hand holds butt tucked.
func apply(player: Node3D, pole: Node3D, state: String,
		holding: bool, delta: float) -> Dictionary:
	if pole == null or not pole.is_inside_tree():
		return {}
	_capture_rest(player)
	var yaw := float(player.get("facing_yaw"))
	var facing := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var reeling := state == "reeling" and holding
	if reeling:
		spin += delta * REEL_SPIN_SPEED
	var reel := pole.find_child("ReelSpin", true, false) as Node3D
	if reel:
		reel.rotation.x = spin
	var grip_left := pole.to_global(Vector3(0, 0, GRIP_LEFT_Z))
	var grip_right := pole.to_global(Vector3(0, 0, GRIP_RIGHT_Z))
	if reeling:
		var center := pole.to_global(Vector3(0.06, -0.12, REEL_Z))
		grip_left = center + (side * cos(spin)
			+ Vector3.UP * sin(spin)) * CRANK_RADIUS
	_ik_arm(player, "ArmL", grip_left,
		-facing * 0.6 + Vector3.DOWN * 0.5 - side * 0.3)
	_ik_arm(player, "ArmR", grip_right,
		-facing * 0.5 + Vector3.DOWN * 0.6 + side * 0.5)
	return {"grip_left": grip_left, "grip_right": grip_right,
		"spin": spin, "reeling": reeling}

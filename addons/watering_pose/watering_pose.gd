extends RefCounted
## Watering pose (Micheal 2026-12-20 06:51 EST):
## watering can animation love, same standard as the
## hoe (perfect, untouched) and fishing pose. Lift
## the can, tilt into the pour, stream and droplets
## arc to the plot, arms on handle and body, gentle
## sway sweeping the water across the soil, settle
## upright at the end. Caller: apply(player, tool,
## frac, t) per frame while watering, frac is
## elapsed / total. Tool local: spout forward -z.
const LIFT_END := 0.12
const SETTLE_START := 0.88
const TILT_REST := -0.10 ## rad, can carried near level
const TILT_POUR := -0.85 ## rad, spout down at feet
const SWAY_RAD := 0.16 ## side sweep across the plot
const BOB_M := 0.035

static func state_at(frac: float) -> String:
	if frac < LIFT_END:
		return "lift"
	if frac >= SETTLE_START:
		return "settle"
	return "pour"

static func _smooth(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

## Pour amount 0..1: eases in on lift, full through
## the pour, eases out on settle.
static func stream_at(frac: float) -> float:
	if frac < LIFT_END:
		return 0.0
	if frac < LIFT_END + 0.10:
		return _smooth((frac - LIFT_END) / 0.10)
	if frac < SETTLE_START:
		return 1.0
	if frac < SETTLE_START + 0.08:
		return 1.0 - _smooth((frac - SETTLE_START) / 0.08)
	return 0.0

static func tilt_at(frac: float) -> float:
	var pour := stream_at(frac)
	# Tilt leads the stream a touch on the way in.
	if frac < LIFT_END:
		pour = _smooth(frac / LIFT_END) * 0.55
	return lerpf(TILT_REST, TILT_POUR, pour)

## Droplet stream child of the can, built once.
## Local -z is spout forward; droplets fall and
## spread like a rose head shower.
static func ensure_stream(tool: Node3D) -> GPUParticles3D:
	var existing := tool.get_node_or_null(
		"WaterStream") as GPUParticles3D
	if existing:
		return existing
	var stream := GPUParticles3D.new()
	stream.name = "WaterStream"
	stream.amount = 90
	stream.lifetime = 0.55
	stream.local_coords = false
	stream.visibility_aabb = AABB(
		Vector3(-2, -2, -2), Vector3(4, 4, 4))
	stream.position = Vector3(0, -0.55, -0.62)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, -1, -0.22).normalized()
	pm.spread = 10.0
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0, -9.0, 0)
	pm.scale_min = 0.016
	pm.scale_max = 0.032
	pm.color = Color(0.55, 0.80, 1.0, 0.85)
	stream.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.045, 0.045)
	var qmat := StandardMaterial3D.new()
	qmat.albedo_color = Color(0.55, 0.80, 1.0, 0.85)
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = qmat
	stream.draw_pass_1 = quad
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stream.emitting = false
	tool.add_child(stream)
	return stream

## Two-bone IK, same construction as fishing pose.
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
	if to_target.length() < 0.001:
		return
	var dist := clampf(to_target.length(),
		absf(l1 - l2) + 0.02, l1 + l2 - 0.02)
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
	var y_axis := -upper
	var sin_bend := sin(bend)
	var z_axis: Vector3
	if sin_bend > 0.001:
		z_axis = (upper * cos_bend - fore) / sin_bend
	else:
		z_axis = pole_perp.cross(y_axis)
	z_axis = z_axis - y_axis * z_axis.dot(y_axis)
	if z_axis.length() < 0.001:
		return
	z_axis = z_axis.normalized()
	var x_axis := y_axis.cross(z_axis).normalized()
	z_axis = x_axis.cross(y_axis).normalized()
	arm.global_transform = Transform3D(
		Basis(x_axis, y_axis, z_axis), shoulder)
	elbow.rotation = Vector3(bend, 0, 0)

var _rest: Dictionary = {}
var _active := false

## Capture arm rest once, release on clear: ending
## watering hands arms back to locomotion, same law
## as hoe and fishing (Micheal 2026-12-20 10:09 EST).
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

## One watering frame. Right hand on the top handle,
## left hand under the body steadying the tilt.
## Returns state/tilt/stream for pins and HUD.
func apply(player: Node3D, tool: Node3D,
		frac: float, t: float,
		pouring: bool = true) -> Dictionary:
	if tool == null or not tool.is_inside_tree():
		return {}
	_capture_rest(player)
	var yaw := float(player.get("facing_yaw"))
	var facing := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	# Filling at the pond: can pops in hand, no
	# spout stream (Micheal 2026-12-21 06:02 EST).
	var stream_amt := stream_at(frac) if pouring else 0.0
	var sway := sin(t * 1.7) * SWAY_RAD * stream_amt
	var bob := sin(t * 3.4) * BOB_M * stream_amt
	tool.position = player.position + Vector3(0, 0.88 + bob, 0) \
		+ facing * 0.45 + side * sin(t * 1.7) * 0.08 * stream_amt
	tool.rotation = Vector3(
		tilt_at(frac) if pouring else TILT_REST,
		yaw + sway,
		sin(t * 1.7 + 0.6) * 0.07 * stream_amt)
	var stream := ensure_stream(tool)
	stream.emitting = stream_amt > 0.05
	stream.amount_ratio = clampf(stream_amt, 0.0, 1.0)
	var grip_right := tool.to_global(Vector3(0.10, 0.16, 0.05))
	var grip_left := tool.to_global(Vector3(-0.20, -0.34, -0.08))
	_ik_arm(player, "ArmR", grip_right,
		-facing * 0.5 + Vector3.DOWN * 0.6 + side * 0.5)
	_ik_arm(player, "ArmL", grip_left,
		-facing * 0.6 + Vector3.DOWN * 0.5 - side * 0.3)
	return {"state": state_at(frac) if pouring else "fill",
		"tilt": tilt_at(frac) if pouring else TILT_REST,
		"stream": stream_amt, "sway": sway}

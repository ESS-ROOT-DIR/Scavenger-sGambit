extends RefCounted
## Hoe tend animation (Micheal 2026-12-19: "hoe and tend
## animation love, sexy"). One 1.6s chop cycle with real
## phases, not a sine wobble: lift with anticipation, fast
## strike, blade bites soil with a dirt burst, drag pulls
## the blade back toward the feet trailing clods, recover.
## The whole body works: torso hinges about the hips,
## knees bend over planted staggered feet (leg IK, no
## whole-body tilt off the ground), arms stretch to
## grips on a shaft plane clear in front of the chest,
## head tracking the soil. Soil at foot level (standing
## on the bed) deepens the hinge so hands still reach.
## Pure pose math (pose_at) so pins can prove the
## cycle; apply() writes joints after LimbAnim (caller
## runs at process_priority 100 on the farm) and owns a
## bounded dirt-clod pool. No autoload, no game data:
## caller passes player, hoe node, tend clock, ground y.

const PERIOD := 1.6
const BITE_PHASE := 0.46
const DRAG_END := 0.78
const BLADE_LOCAL := Vector3(0, -1.45, 0.14)
const CLOD_COUNT := 16
## Body turned 90 degrees toward the hoe (Micheal
## 2026-12-20): left side to the plot, left hand low
## down the handle toward the ground, stretched and
## less bent; right hand at the far end of the
## handle. Grip heights are hoe-local y on the
## handle; farm grip wraps sit at the same heights.
const BODY_YAW := -PI * 0.5
const GRIP_FAR_Y := 0.12
const GRIP_LOW_Y := -0.82
## Shaft plane offset toward the chest front (body
## front after BODY_YAW is +side). At the old 0.10 the
## shaft ran inside the torso/thigh silhouette and
## read as passing through his body mid-stroke
## (Micheal 2026-12-23); 0.30 clears chest depth with
## arms stretched out to the grips.
const HOE_SIDE := 0.30
## Planted stance: [forward, side] ankle targets per
## foot relative the player origin, wide stagger so
## knees bend without hips sinking through the floor.
const FOOT_L := Vector2(0.48, -0.12)
const FOOT_R := Vector2(-0.48, 0.18)
const ANKLE_Y := 0.09

## Keyframes: [phase, hoe_pitch, hoe_forward, grip_height,
## torso_lean,
## hip_drop, head_pitch, arm_l, arm_r, elbow_l, elbow_r,
## knee_l, knee_r]. Hoe pitch positive sends the blade
## forward and up the arc; blade height comes from pitch
## plus origin height in apply(), so the bite lands on
## the soil, never overhead, never through the body.
const KEYS := [
	[0.00, 1.02, 0.16, 1.02, 0.30, 0.06, 0.42, 1.00, 1.28, 0.56, 0.40, 0.90, 0.80],
	[0.30, 1.12, 0.10, 1.14, 0.16, 0.03, 0.34, 1.20, 1.48, 0.80, 0.58, 0.85, 0.80],
	[0.46, 0.95, 0.20, 0.96, 0.46, 0.09, 0.60, 0.78, 1.08, 0.40, 0.22, 1.05, 0.82],
	[0.56, 0.93, 0.16, 0.94, 0.43, 0.08, 0.58, 0.72, 1.02, 0.44, 0.26, 1.00, 0.84],
	[0.78, 0.84, -0.02, 0.92, 0.38, 0.07, 0.52, 0.60, 0.88, 0.52, 0.34, 0.95, 0.85],
	[1.00, 1.02, 0.16, 1.02, 0.30, 0.06, 0.42, 1.00, 1.28, 0.56, 0.40, 0.90, 0.80],
]
const FIELDS := ["hoe_pitch", "hoe_forward", "grip_height",
	"torso_lean",
	"hip_drop", "head_pitch", "arm_l", "arm_r", "elbow_l",
	"elbow_r", "knee_l", "knee_r"]

var _clods: Array = []  # {node, vel, life, spin}
var _clod_root: Node3D
var _prev_phase := 0.0
var _player: Node3D
var _rest: Dictionary = {}
var _rig: Node3D
var _rig_base_y := 0.0
var _rig_rest := Transform3D.IDENTITY
var _hip_local := Vector3(0, 0.94, 0)
var _hip_rest_y := 0.85
var _limb_len := {}
var _rng := RandomNumberGenerator.new()

static func _smooth(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)

## Pose at a tend clock. Strike segment (lift peak to
## bite) eases in hard so the blade accelerates down;
## lift and recover ease both ends like a person pacing
## a 30s tend, not a metronome.
static func pose_at(time: float) -> Dictionary:
	var phase := fposmod(time, PERIOD) / PERIOD
	var a: Array = KEYS[0]
	var b: Array = KEYS[KEYS.size() - 1]
	for i in KEYS.size() - 1:
		if phase >= float(KEYS[i][0]) \
				and phase <= float(KEYS[i + 1][0]):
			a = KEYS[i]
			b = KEYS[i + 1]
			break
	var span := maxf(float(b[0]) - float(a[0]), 0.0001)
	var t := (phase - float(a[0])) / span
	# Strike: ease-in (slow off the top, fast into soil).
	# Drag: ease-out (hard pull, settling). Else smooth.
	var e := _smooth(t)
	if float(a[0]) >= 0.30 and float(b[0]) <= BITE_PHASE + 0.001:
		e = t * t * t
	elif float(a[0]) >= 0.56 and float(b[0]) <= DRAG_END + 0.001:
		e = 1.0 - pow(1.0 - t, 3.0)
	var out := {"phase": phase}
	for j in FIELDS.size():
		out[FIELDS[j]] = lerpf(float(a[j + 1]),
			float(b[j + 1]), e)
	# Blade height over soil from real geometry: grip
	# origin height minus blade drop down the handle,
	# including the blade offset toward the user.
	out["blade_height"] = float(out["grip_height"]) \
		- 1.45 * cos(float(out["hoe_pitch"])) \
		- 0.14 * sin(float(out["hoe_pitch"]))
	out["body_yaw"] = BODY_YAW
	out["grip_far_y"] = GRIP_FAR_Y
	out["grip_low_y"] = GRIP_LOW_Y
	out["bite"] = 1.0 if phase >= BITE_PHASE \
		and phase < 0.56 else 0.0
	out["drag"] = 1.0 if phase >= 0.56 \
		and phase < DRAG_END else 0.0
	return out

func setup(parent: Node, player: Node3D) -> void:
	_rng.seed = 1219
	_player = player
	# Capture rest transforms so clear() can hand the
	# whole body back to locomotion (Micheal 10:09 EST:
	# arms stuck hoeing after walking away; IK writes
	# full arm basis and clear only reset the rig).
	_rest.clear()
	for joint_name in ["ArmL", "ArmR", "Head",
			"LegL", "LegR"]:
		var joint := player.find_child(joint_name,
			true, false) as Node3D
		if joint != null:
			_rest[joint] = joint.transform
			for sub_name in ["Elbow", "Knee", "Foot"]:
				var sub := joint.find_child(sub_name,
					true, false) as Node3D
				if sub != null:
					_rest[sub] = sub.transform
	_rig = player.find_child("Character", true, false) as Node3D
	if _rig != null:
		_rig_base_y = _rig.position.y
		_rig_rest = _rig.transform
	# Hip pivot for the torso hinge and true limb
	# segment lengths for IK (foot local transform is
	# rewritten flat each frame, so lengths cannot be
	# re-read from it mid-cycle).
	var leg_l := player.find_child("LegL", true,
		false) as Node3D
	var leg_r := player.find_child("LegR", true,
		false) as Node3D
	if leg_l != null and leg_r != null:
		_hip_local = (leg_l.position + leg_r.position) * 0.5
		if leg_l.is_inside_tree():
			_hip_rest_y = (leg_l.global_position.y
				+ leg_r.global_position.y) * 0.5 \
				- player.position.y
		else:
			# Headless fake rigs stage before tree
			# entry; local geometry is the truth there.
			_hip_rest_y = _rig_base_y + _hip_local.y
	_limb_len.clear()
	for limb_name in ["ArmL", "ArmR", "LegL", "LegR"]:
		var joint := player.find_child(limb_name, true,
			false) as Node3D
		if joint == null:
			continue
		var mid_name := "Elbow" if limb_name.begins_with("Arm") \
			else "Knee"
		var end_name := "Hand" if limb_name.begins_with("Arm") \
			else "Foot"
		var mid := joint.get_node_or_null(mid_name) as Node3D
		if mid == null:
			continue
		var end := mid.get_node_or_null(end_name) as Node3D
		_limb_len[limb_name] = [mid.position.length(),
			end.position.length() if end != null else 0.34]
	_prev_phase = 0.0
	if _clod_root == null or not is_instance_valid(_clod_root):
		_clod_root = Node3D.new()
		_clod_root.name = "HoeDirt"
		parent.add_child(_clod_root)
		_clods.clear()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.32, 0.21, 0.12)
		mat.roughness = 1.0
		for i in CLOD_COUNT:
			var clod := MeshInstance3D.new()
			clod.name = "Clod%d" % i
			var sphere := SphereMesh.new()
			sphere.radius = 0.055
			sphere.height = 0.09
			clod.mesh = sphere
			clod.material_override = mat
			clod.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			clod.visible = false
			_clod_root.add_child(clod)
			_clods.append({"node": clod, "vel": Vector3.ZERO,
				"life": 0.0, "spin": 0.0})

func clear() -> void:
	if _rig != null and is_instance_valid(_rig):
		_rig.transform = _rig_rest
	# Release every joint apply() touched back to its
	# captured rest; locomotion owns the body again.
	for joint in _rest:
		if is_instance_valid(joint):
			(joint as Node3D).transform = _rest[joint]
	for c in _clods:
		c["life"] = 0.0
		if is_instance_valid(c["node"]):
			c["node"].visible = false
	_prev_phase = 0.0

func _burst(at: Vector3, facing: Vector3, count: int,
		power: float) -> void:
	var side := Vector3(-facing.z, 0, facing.x)
	var spawned := 0
	for c in _clods:
		if spawned >= count:
			break
		if float(c["life"]) > 0.0:
			continue
		var node: MeshInstance3D = c["node"]
		node.visible = true
		node.position = at + side * _rng.randf_range(-0.22, 0.22) \
			+ Vector3(0, 0.04, 0)
		var s := _rng.randf_range(0.7, 1.5)
		node.scale = Vector3(s, s * 0.75, s)
		# Dirt kicks back toward the feet and up, the way
		# a dragged blade throws it.
		c["vel"] = -facing * _rng.randf_range(0.5, 1.3) * power \
			+ side * _rng.randf_range(-0.5, 0.5) \
			+ Vector3(0, _rng.randf_range(1.1, 2.0) * power, 0)
		c["life"] = _rng.randf_range(0.45, 0.7)
		c["spin"] = _rng.randf_range(-9.0, 9.0)
		spawned += 1

func _tick_clods(delta: float, ground_y: float) -> void:
	for c in _clods:
		if float(c["life"]) <= 0.0:
			continue
		c["life"] = float(c["life"]) - delta
		var node: MeshInstance3D = c["node"]
		if float(c["life"]) <= 0.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.visible = false
			continue
		var vel: Vector3 = c["vel"]
		vel.y -= 7.5 * delta
		c["vel"] = vel
		node.position += vel * delta
		if node.position.y < ground_y + 0.03:
			node.position.y = ground_y + 0.03
			c["vel"] = Vector3(vel.x * 0.4, 0, vel.z * 0.4)
		node.rotation.x += float(c["spin"]) * delta
		node.rotation.z += float(c["spin"]) * 0.6 * delta

## Two-bone IK: put the end node on the target.
## Limb children run along local -Y (mid joint, then
## end); the basis is built so mid rotation.x is
## the bend, pole picks where the mid joint points
## (elbow behind the body, knee toward the plot).
## Missing joints leave the limb as posed.
func _ik_limb(player: Node3D, limb_name: String,
		target: Vector3, pole: Vector3) -> void:
	var arm := player.find_child(limb_name, true,
		false) as Node3D
	if arm == null:
		return
	var mid_name := "Elbow" if limb_name.begins_with("Arm") \
		else "Knee"
	var end_name := "Hand" if limb_name.begins_with("Arm") \
		else "Foot"
	var elbow := arm.get_node_or_null(mid_name) as Node3D
	if elbow == null:
		return
	var hand := elbow.get_node_or_null(end_name) as Node3D
	var lens: Array = _limb_len.get(limb_name, [])
	var l1 := float(lens[0]) if lens.size() == 2 \
		else elbow.position.length()
	var l2 := float(lens[1]) if lens.size() == 2 \
		else (hand.position.length() if hand != null else 0.34)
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
## foot_ground, when the caller passes it, samples the
## real ground under each ankle (bed top vs grass at
## the bed edge); without it feet plant at player
## height.
func apply(player: Node3D, hoe: Node3D, time: float,
		delta: float, ground_y: float,
		foot_ground: Callable = Callable()) -> Dictionary:
	var pose := pose_at(time)
	var phase := float(pose["phase"])
	var yaw := float(player.get("facing_yaw"))
	var facing := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var pitch := float(pose["hoe_pitch"])
	hoe.position = player.position \
		+ facing * float(pose["hoe_forward"]) \
		+ side * HOE_SIDE
	hoe.position.y = ground_y + float(pose["grip_height"])
	# Roll follows the drag: blade twists as it pulls
	# through soil, settles on the lift.
	var roll := sin(phase * TAU) * 0.07
	hoe.rotation = Vector3(pitch, yaw, roll)
	# Torso hinges about the hips, knees bend over
	# planted feet (Micheal 2026-12-23: not tilting
	# off the ground). Soil level with the feet
	# (standing on the bed) deepens hinge and drop so
	# the low grip stays in arm reach; soil 0.42 over
	# the feet (standing beside the bed) is the base
	# pose table.
	var soil_rel := ground_y - player.position.y
	var soil_factor := clampf((0.42 - soil_rel) / 0.42,
		0.0, 1.0)
	var lean := float(pose["torso_lean"])
	var extra_lean := soil_factor \
		* clampf(0.95 - lean, 0.35, 0.60)
	var hinge := lean + extra_lean
	var drop := float(pose["hip_drop"]) + soil_factor * 0.07
	pose["hinge"] = hinge
	pose["soil_factor"] = soil_factor
	if _rig == null or not is_instance_valid(_rig):
		_rig = player.find_child("Character", true, false) as Node3D
		if _rig != null:
			_rig_base_y = _rig.position.y
			_rig_rest = _rig.transform
	if _rig != null:
		# Turned 90 degrees toward the hoe, left side
		# to the plot. The root basis carries yaw plus
		# hinge, but its origin is solved so the hip
		# pivot stays over the stance (hips shift back
		# a touch as counterbalance) instead of the
		# whole body rotating about the feet.
		var frame := Basis(side, Vector3.UP, -facing)
		var basis := frame \
			* Basis.from_euler(Vector3(0, BODY_YAW, hinge)) \
			* Basis.from_scale(_rig.scale)
		var hip_world := player.position \
			+ facing * (-0.09 * sin(hinge)) \
			+ Vector3(0, _hip_rest_y - drop, 0)
		if _rig.is_inside_tree():
			_rig.global_transform = Transform3D(basis,
				hip_world - basis * _hip_local)
		else:
			var local_basis := Basis.from_euler(
				Vector3(0, BODY_YAW, hinge)) \
				* Basis.from_scale(_rig.scale)
			_rig.transform = Transform3D(local_basis,
				_rig_rest.origin
				+ Vector3(0, -drop, 0)
				+ _hip_local - local_basis * _hip_local)
	# Feet planted in a wide stagger, knees bent by
	# leg IK to fixed ankle targets, soles flat.
	var stance := {"LegL": FOOT_L, "LegR": FOOT_R}
	for leg_name in stance:
		var at: Vector2 = stance[leg_name]
		var ankle := player.position + facing * at.x \
			+ side * at.y + Vector3(0, ANKLE_Y, 0)
		if foot_ground.is_valid():
			ankle.y = float(foot_ground.call(
				ankle.x, ankle.z)) + ANKLE_Y
		_ik_limb(player, leg_name, ankle,
			facing + side * (at.y * 0.5) + Vector3.DOWN * 0.1)
		var leg := player.find_child(leg_name, true,
			false) as Node3D
		if leg != null:
			var knee := leg.get_node_or_null("Knee") as Node3D
			var foot := knee.get_node_or_null("Foot") as Node3D \
				if knee != null else null
			if foot != null and _rig != null \
					and foot.is_inside_tree():
				foot.global_transform = Transform3D(
					Basis(-facing, Vector3.UP, -side) \
						* Basis.from_scale(_rig.scale),
					ankle)
	# Head turns back to the soil the body turned
	# away from, tracking the blade. The deeper
	# on-bed hinge is partly taken out of the neck
	# so he watches the soil, not his boots.
	var head := player.find_child("Head", true,
		false) as Node3D
	if head != null:
		head.rotation.y = -BODY_YAW
		head.rotation.x = float(pose["head_pitch"]) \
			- extra_lean * 0.55
		head.rotation.z = 0.0
	# Hands ON the handle (Micheal 2026-12-20):
	# two-bone IK per arm to real grip points on the
	# handle, far hand at the end, low hand stretched
	# down toward the ground. Pose-table arm angles
	# stay as cycle data; the grips own the arms.
	if hoe.is_inside_tree():
		var grip_far := hoe.to_global(
			Vector3(0, GRIP_FAR_Y, 0))
		var grip_low := hoe.to_global(
			Vector3(0, GRIP_LOW_Y, 0))
		# Elbow poles point behind the turned body
		# (Micheal 2026-12-20 10:08 EST: elbow bending
		# wrong way). Body front after BODY_YAW is
		# +side, so elbows pole -side and down, slight
		# outward along the shoulder line. The old
		# right pole rode +side and threw the right
		# elbow forward past the handle.
		_ik_limb(player, "ArmL", grip_low,
			-side * 0.8 + Vector3.DOWN * 0.35
			+ facing * 0.25)
		_ik_limb(player, "ArmR", grip_far,
			-side * 0.8 + Vector3.DOWN * 0.35
			- facing * 0.25)
	# Dirt: burst on the bite crossing, trail on the drag.
	var blade_at := hoe.to_global(BLADE_LOCAL) \
		if hoe.is_inside_tree() else hoe.position
	blade_at.y = ground_y + 0.05
	if _prev_phase < BITE_PHASE and phase >= BITE_PHASE:
		_burst(blade_at, facing, 7, 1.0)
	elif float(pose["drag"]) > 0.0 \
			and fposmod(time, 0.16) < delta:
		_burst(blade_at, facing, 2, 0.55)
	_prev_phase = phase
	_tick_clods(delta, ground_y)
	pose["blade_at"] = blade_at
	return pose

func live_clods() -> int:
	var n := 0
	for c in _clods:
		if float(c["life"]) > 0.0:
			n += 1
	return n

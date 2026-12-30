class_name FishingPoseToolkit
extends RefCounted
## Fishing pose: pole tucked to the right side,
## right hand on the end of the pole, left hand
## further up where the reel sits. Pulling in,
## the left hand orbits the reel crank close to
## the reel; right hand holds the butt tucked.
## Two-bone IK grips; caller passes player, pole
## tool node, state, holding, delta. Grips are
## pole-local z (butt +z toward hand, tip -z
## forward) and caller vars with shipped
## defaults. ArmL/ArmR with Elbow/Hand children
## along local -Y; missing joints left as posed.
## Rest captured once, clear() hands arms back
## to locomotion. Optional ReelSpin child of
## the pole spins on the crank.
## Install: one preload line; delete to uninstall.
##
## Junk is inert, never NAN: null players/poles
## return empty, NAN tuning reads shipped, grips/
## crank/speed/delta clamp, spin stays wrapped
## finite, junk yaw values fall back to rotation.
## Round 143: entry point and caller vars take
## Variant (typed args script-errored on junk and
## aborted the caller), bool is not tuning
## or delta, holding is explicit bool, padded
## yaw_property hits, junk yaw_property falls back.
## Round 182: string/container delta, tuning, spin,
## and yaw values land, wrapped player/pole/state
## and wrapped yaw_property land; bool is not a
## number, holding stays explicit bool, junk tuning
## still reads shipped.
var grip_right_z: Variant = 0.38 ## end of pole
var grip_left_z: Variant = -0.05 ## up a tad, at the reel
var reel_z: Variant = -0.05
var reel_spin_speed: Variant = 9.0 ## rad/s crank
var crank_radius: Variant = 0.055 ## close to the reel

## Caller yaw: read yaw_property off the player when it
## exists, else fall back to the node rotation.
var yaw_property: Variant = "facing_yaw"

static func _key_name(k: Variant) -> String:
	if typeof(k) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(k).strip_edges().to_lower()
	return ""


static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == key:
			return true
	return false


## Exact key first, then padded/cased twins: an exact
## key never loses to its padded twin.
static func _fetch(d: Dictionary, key: String,
		fallback: Variant = null) -> Variant:
	if d.has(key):
		return d[key]
	for k in d:
		if _key_name(k) == key:
			return d[k]
	return fallback


## String/container numerics land; bool is not a
## number, junk reads NAN.
static func _numv(v: Variant) -> float:
	if typeof(v) == TYPE_BOOL:
		return NAN
	if typeof(v) == TYPE_INT:
		return float(v)
	if typeof(v) == TYPE_FLOAT:
		return v
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			return s.to_float()
		return NAN
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _numv(Array(v))
	if v is Array and v.size() == 1:
		return _numv(v[0])
	if v is Dictionary:
		for key in ["value", "count", "n", "amount",
				"time", "delta", "frac", "ground",
				"ground_y", "yaw", "spin", "speed",
				"radius", "z"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN


## Text lands bare, single-wrapped, or keyed; junk
## reads empty. Case is the caller's call.
static func _textv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v).strip_edges()
	if v is Array and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Dictionary:
		for key in ["state", "value", "name",
				"property", "yaw_property"]:
			if _has_key(v, key):
				return _textv(_fetch(v, key),
					depth + 1)
		if v.size() == 1:
			return _textv(v.values()[0], depth + 1)
	return ""


## A node lands bare, single-wrapped, or keyed.
static func _unwrap(v: Variant, keys: Array,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	if v is Array and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if v is Dictionary:
		for key in keys:
			if _has_key(v, key):
				return _unwrap(_fetch(v, key),
					keys, depth + 1)
		if v.size() == 1:
			return _unwrap(v.values()[0],
				keys, depth + 1)
	return v

static func _clean(raw: Variant, fallback: float,
		lo: float, hi: float) -> float:
	var value := _numv(raw)
	if not is_finite(value):
		return fallback
	return clampf(value, lo, hi)


func _yaw(player: Variant) -> float:
	player = _unwrap(player,
		["player", "node", "value"])
	if not is_instance_valid(player) \
			or not player is Node3D:
		return 0.0
	var prop := _textv(yaw_property)
	if prop == "":
		return player.rotation.y
	var v := _numv(player.get(prop))
	if is_finite(v):
		return wrapf(v, -PI, PI)
	return player.rotation.y
var spin: Variant = 0.0

var _rest: Dictionary = {}
var _active := false

## Capture arm rest once, release on clear: walking
## away or ending must hand arms back to locomotion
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
	if not target.is_finite() or not pole.is_finite():
		return
	var l1 := elbow.position.length()
	var l2 := hand.position.length() if hand != null \
		else 0.34
	if not is_finite(l1) or not is_finite(l2) \
			or l1 < 0.01 or l2 < 0.01:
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

## One fishing frame. reeling+holding: LEFT hand
## orbits the reel crank close to the pole reel,
## reel node spins, right hand holds butt tucked.
func apply(player: Variant, pole: Variant, state: Variant,
		holding: Variant, delta: Variant) -> Dictionary:
	player = _unwrap(player,
		["player", "node", "value"])
	pole = _unwrap(pole, ["pole", "tool", "node", "value"])
	if not is_instance_valid(player) \
			or not player is Node3D \
			or not is_instance_valid(pole) \
			or not pole is Node3D \
			or not pole.is_inside_tree():
		return {}
	_capture_rest(player)
	var yaw := _yaw(player)
	var facing := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var state_text := _textv(state).to_lower()
	var reeling: bool = state_text == "reeling" \
		and typeof(holding) == TYPE_BOOL and holding
	var spin_raw := _numv(spin)
	spin = spin_raw if is_finite(spin_raw) else 0.0
	if reeling:
		spin = wrapf(spin + _clean(delta, 0.0, 0.0, 1.0)
			* _clean(reel_spin_speed, 9.0, -60.0, 60.0),
			-TAU, TAU)
	var reel := pole.find_child("ReelSpin", true, false) as Node3D
	if reel:
		reel.rotation.x = spin
	var grip_left: Vector3 = pole.to_global(Vector3(0, 0,
		_clean(grip_left_z, -0.05, -10.0, 10.0)))
	var grip_right: Vector3 = pole.to_global(Vector3(0, 0,
		_clean(grip_right_z, 0.38, -10.0, 10.0)))
	if reeling:
		var center: Vector3 = pole.to_global(Vector3(0.06, -0.12,
			_clean(reel_z, -0.05, -10.0, 10.0)))
		grip_left = center + (side * cos(spin)
			+ Vector3.UP * sin(spin)) \
			* _clean(crank_radius, 0.055, 0.0, 1.0)
	_ik_arm(player, "ArmL", grip_left,
		-facing * 0.6 + Vector3.DOWN * 0.5 - side * 0.3)
	_ik_arm(player, "ArmR", grip_right,
		-facing * 0.5 + Vector3.DOWN * 0.6 + side * 0.5)
	return {"grip_left": grip_left, "grip_right": grip_right,
		"spin": spin, "reeling": reeling}

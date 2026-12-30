extends Node
const Pantheon := preload("res://addons/anim/pantheon_identity.gd")
## Procedural walk and attacks for jointed skins, tweaked for
## the game: pantheon class flavor, held_weapon single owner,
## kind gaits, pose flags, follow-through and eased attack
## curves are shipped law. Catalog junk guards and caller vars
## merged round 171, defaults exact shipped feel. Cosmetic
## only: hit timing stays with the Attacker. Front is -z; a
## positive x rotation swings a hanging limb forward.

const HeldWeaponAdapter := preload(
	"res://game/held_weapon_adapter.gd")
const ATTACK_TIME := 0.3
## One shared table: a dict literal here allocated per body
## per frame (creature cost slice).
const GAIT_RATES := {"rat": 2.2, "rabbit": 1.4, "beast": 0.7,
	"turret": 0.0}
var _attacker_cache: Node
var _shown_weapon: Resource
var body: Node
var rig: Node3D
var kind := ""
var _phase := 0.0
var _attack := 1.0
var _style := "punch"
var _left := false
var held = HeldWeaponAdapter.make()
var _attack_time := ATTACK_TIME
var _flinch := 0.0
var _flinch_pitch := 0.0
var _flinch_roll := 0.0
var _flash_left := 0.0
var _flash_meshes: Array = []
var _flap_phase := 0.0
var _idle_phase := 0.0
var _rig_base_y := 0.0
var _rig_base_scale := Vector3.ONE
var _rig_base_ready := false
var _rig_seen: Node3D

## Creator bodies: rig is the Character root (feet pivot, so
## death fall takes the whole body), joints live under its
## Rig child. Primitive skins: rig IS the joint container.
func _joint_root() -> Node3D:
	if rig == null:
		return null
	var inner := rig.get_node_or_null("Rig")
	if inner != null and inner.get_node_or_null("ArmL") != null:
		return inner
	return rig

func _capture_rig_base() -> void:
	if rig != null and rig != _rig_seen:
		_rig_seen = rig
		_rig_base_y = rig.position.y
		_rig_base_scale = rig.scale
		_rig_base_ready = true
var _death_left := 0.0
var _death_total := 0.45
var show_held := true
## Caller tuning, defaults are the settled feel.
var flinch_strength := 1.0
var crit_flinch_strength := 1.25
var flinch_decay := 6.0
var flash_color := Color(1.0, 0.3, 0.22, 0.55)
var crit_flash_color := Color(1.0, 0.85, 0.35, 0.75)
var flash_time := 0.08
var crit_flash_time := 0.12
var death_fall_angle := -1.35
var death_sink := 0.35
var _flash_mat: StandardMaterial3D
var _flash_crit_mat: StandardMaterial3D

static func _finite_or(value: float, fallback: float) -> float:
	if is_nan(value) or is_inf(value):
		return fallback
	return value

static func _clean_speed(speed: float) -> float:
	return maxf(_finite_or(speed, 0.0), 0.0)
## Gait band from actual speed (Micheal 2026-12-18: no
## bending knees, gates at different speeds wonky). Creator
## rigs carry Knee/Elbow/Foot joints; pose() bends them by
## band, blended smooth so crossing a gate never pops.
## Bands: idle <0.15, walk <3, jog <5, sprint >=5 m/s.
## Base run is 6.0 x class mult 0.8-1.25, so full stick is
## jog-to-sprint by class, partial stick and slows walk.
var gait_band := "idle"
## Attack follow-through amount this pose (round 113):
## 0 through windup/strike, peaks past the hit, settles
## by p=1. Drives off-arm, head, rig twist, wing/cape
## flare. Cosmetic only.
var follow_amount := 0.0
var _sig_rig: Node3D
var _sig_wings: Array = []
var _sig_rings: Array = []
var _sig_cape: Node3D

## Follow-through curve over attack progress p.
static func follow_through(p: float) -> float:
	if not is_finite(p) or p < 0.5 or p >= 1.0:
		return 0.0
	var t := (p - 0.5) / 0.5
	return sin(PI * t)
var knee_bend_l := 0.0
var knee_bend_r := 0.0
var elbow_bend_l := 0.0
var elbow_bend_r := 0.0

static func gait_band_for(speed: float) -> String:
	speed = _clean_speed(speed)
	if speed < 0.15:
		return "idle"
	if speed < 3.0:
		return "walk"
	if speed < 5.0:
		return "jog"
	return "sprint"

## Knee flexion amplitude (radians) by speed, smoothstep
## blended across the gates: walk ~0.55, jog ~0.95,
## sprint heel-kick ~1.4. Zero at idle.
static func knee_amp_for(speed: float) -> float:
	speed = _clean_speed(speed)
	return smoothstep(0.3, 2.5, speed) * 0.55 \
		+ smoothstep(2.5, 4.5, speed) * 0.4 \
		+ smoothstep(4.5, 6.5, speed) * 0.45

## One leg's knee bend at gait phase. Leg hip angle is
## amp*sin(phase); swing-through is phase ~0 (passing
## neutral moving forward), heel strike pi/2. Bend peaks
## just after neutral, straightens for heel strike, small
## stance bend while the leg carries weight.
static func knee_bend_at(phase: float, amp: float) -> float:
	phase = _finite_or(phase, 0.0)
	amp = maxf(_finite_or(amp, 0.0), 0.0)
	var swing_bend := pow(maxf(cos(phase - 0.35), 0.0), 2.0)
	var stance_bend := 0.12 * maxf(sin(phase), 0.0)
	return amp * (swing_bend + stance_bend)

## Directional recoil. world_dir is the direction the hit travels.
## A frontal hit throws head/arms back; a side hit rolls the pose.
func flinch(world_dir: Vector3 = Vector3.ZERO, crit: bool = false) -> void:
	_flinch = crit_flinch_strength if crit else flinch_strength
	var local := Vector3(0, 0, 1)
	if body != null and is_finite(world_dir.x) \
			and is_finite(world_dir.z) \
			and world_dir.length() > 0.01:
		var facing: Vector3 = body.get("facing") \
			if body.get("facing") is Vector3 \
			else Vector3(0, 0, -1)
		facing.y = 0.0
		if facing.length() > 0.01:
			facing = facing.normalized()
			var right := Vector3(-facing.z, 0, facing.x)
			var dir := world_dir.normalized()
			local = Vector3(dir.dot(right), 0, -dir.dot(facing))
	_flinch_pitch = clampf(local.z, -1.0, 1.0)
	_flinch_roll = clampf(local.x, -1.0, 1.0)

## Brief material_overlay flash. Overlay, never the cached skin
## materials, so shared textures/materials stay untouched.
## Per-instance materials: one body's flash color caller var
## never mutates another body's flash.
func _flash_material(crit: bool) -> StandardMaterial3D:
	var mat := _flash_crit_mat if crit else _flash_mat
	var want := crit_flash_color if crit else flash_color
	if mat == null or mat.albedo_color != want:
		mat = StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = want
		if crit:
			_flash_crit_mat = mat
		else:
			_flash_mat = mat
	return mat

func hit_flash(crit: bool = false) -> void:
	if rig == null or not is_instance_valid(rig):
		return
	var mat := _flash_material(crit)
	# Recollect each flash: weapon visuals swap in under the rig
	# after first hit and must flash too. Rig is ~30 meshes.
	_flash_meshes.clear()
	_collect_flash_meshes(rig)
	for mesh in _flash_meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = mat
	_flash_left = crit_flash_time if crit else flash_time

func _collect_flash_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		_flash_meshes.append(node)
	for child in node.get_children():
		_collect_flash_meshes(child)

func _clear_flash() -> void:
	for mesh in _flash_meshes:
		if is_instance_valid(mesh) and mesh.material_overlay \
				in [_flash_mat, _flash_crit_mat]:
			mesh.material_overlay = null

## Death fall: caller disables brain/collision immediately; the
## visual falls back, sinks, then hides. Respawn calls reset_pose.
func start_death_fall(duration: float = 0.45) -> void:
	_capture_rig_base()
	_death_total = maxf(_finite_or(duration, 0.45), 0.05)
	_death_left = _death_total
	_clear_flash()
	_flash_left = 0.0
	if body != null:
		body.visible = true

func reset_pose() -> void:
	follow_amount = 0.0
	_death_left = 0.0
	_flinch = 0.0
	_flinch_pitch = 0.0
	_flinch_roll = 0.0
	gait_band = "idle"
	knee_bend_l = 0.0
	knee_bend_r = 0.0
	elbow_bend_l = 0.0
	elbow_bend_r = 0.0
	_flash_left = 0.0
	_clear_flash()
	if rig != null:
		_capture_rig_base()
		rig.rotation = Vector3.ZERO
		rig.position.y = _rig_base_y
		rig.scale = _rig_base_scale
		gait_band = "idle"
		knee_bend_l = 0.0
		knee_bend_r = 0.0
		elbow_bend_l = 0.0
		elbow_bend_r = 0.0
		for joint in _joint_root().get_children():
			if joint.has_meta("rest"):
				var rz: Variant = joint.get_meta(
					"rest_rot_z", 0.0)
				joint.rotation = Vector3(0, 0,
					float(rz) if rz is float or rz is int
					else 0.0)
		for side in ["L", "R"]:
			var leg := _joint_root().get_node_or_null("Leg" + side)
			if leg != null and leg.get_node_or_null("Knee") != null:
				leg.get_node("Knee").rotation.x = 0.0
			var arm := _joint_root().get_node_or_null("Arm" + side)
			if arm != null and arm.get_node_or_null("Elbow") != null:
				arm.get_node("Elbow").rotation.x = 0.0

func play(weapon: Resource) -> void:
	var title: Variant = weapon.get("title") if weapon else ""
	_style = HeldWeaponAdapter.style_for(
		title if title is String else "")
	_attack = 0.0
	var cd: Variant = weapon.get("cooldown") if weapon else null
	_attack_time = clampf(float(cd) * 0.8, 0.18, 0.7) \
		if (cd is float or cd is int) and is_finite(float(cd)) \
			and float(cd) > 0.0 else ATTACK_TIME
	_left = _style in ["punch", "double_stab"] and not _left

## Farm swing: full swing completes exactly on the farm
## interval. Combat timing stopped farming animation two
## ways: axe/pickaxe 0.48s anim restarted at the 0.35s farm
## tick before the chop landed, fists 0.18s anim idled half
## the interval, and instant farm never called play at all.
func play_farm(weapon: Resource, interval: float) -> void:
	play(weapon)
	_attack_time = clampf(
		_finite_or(interval, ATTACK_TIME), 0.12, 1.2)

func _process(delta: float) -> void:
	if body == null or rig == null:
		return
	delta = clampf(_finite_or(delta, 0.0), 0.0, 1.0)
	_capture_rig_base()
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_clear_flash()
	if _death_left > 0.0:
		_death_left = maxf(_death_left - delta, 0.0)
		var t := 1.0 - _death_left / _death_total
		var ease := 1.0 - pow(1.0 - t, 3.0)
		rig.rotation.x = death_fall_angle * ease
		rig.position.y = _rig_base_y - death_sink * ease
		if _death_left <= 0.0 and body != null:
			# Hide only a still-dead body: a respawn that
			# raced the fall must never re-hide the living.
			var hn: Node = body.get_node_or_null("Health")
			if hn == null or float(hn.health) <= 0.0:
				body.visible = false
				set_process(false)
		return
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	# Physics-off body (death) keeps stale velocity: never run
	# in place on a body that cannot move (Micheal).
	if body is CharacterBody3D and not body.is_physics_processing():
		speed = 0.0
	var gait_rate: float = GAIT_RATES.get(kind, 1.0)
	_phase += delta * speed * 2.0 * gait_rate
	_flap_phase += delta * TAU * 8.0
	_idle_phase += delta
	_attack = minf(_attack + delta / _attack_time, 1.0)
	_flinch = maxf(_flinch - delta * flinch_decay, 0.0)
	if _attacker_cache == null \
			or not is_instance_valid(_attacker_cache):
		_attacker_cache = body.get_node_or_null("Attacker")
		_shown_weapon = null
	if _attacker_cache and _attacker_cache.weapon \
			and (_attacker_cache.weapon != _shown_weapon \
			or (held.node == null \
			and held.shown not in ["", "Fists"]) \
			or (held.node != null \
			and not is_instance_valid(held.node))):
		_shown_weapon = _attacker_cache.weapon
		show_weapon(str(_shown_weapon.get("title")))
	pose(speed, _phase, _style, _attack, body.get("climbing") == true, not body.is_on_floor(), body.get("dashing") == true, body.get("grappling") == true, str(body.get("pose_flag")) if body.get("pose_flag") != null else "", str(body.get("class_id")) if body.get("class_id") != null else "")

## Set every joint for one instant. p runs 0 to 1 through an attack.
func pose(speed: float, phase: float, style: String, p: float, climbing: bool, airborne: bool, dashing: bool = false, grappling: bool = false, pose_flag: String = "", class_id: String = "") -> void:
	speed = _clean_speed(speed)
	phase = _finite_or(phase, 0.0)
	p = clampf(_finite_or(p, 1.0), 0.0, 1.0)
	_capture_rig_base()
	var flavor: Dictionary = Pantheon.detail(class_id)
	var swing := sin(phase) * minf(speed / 5.0, 1.0) * 0.8 * float(flavor.get("swing", 1.0))
	var angles := {"ArmL": -swing, "ArmR": swing, "LegL": swing, "LegR": -swing,
		"LegFL": swing, "LegFR": -swing, "LegBL": -swing, "LegBR": swing}
	if pose_flag != "":
		match pose_flag:
			"trap_place":  # crouch/set, arms down forward
				angles.merge({"ArmL": 0.9, "ArmR": 0.9, "Head": 0.5, "LegL": 1.1, "LegR": 1.1}, true)
			"disengage":  # scatter lean-back
				angles.merge({"ArmL": -0.6, "ArmR": -0.6, "Head": -0.4, "LegL": -0.9, "LegR": 0.7}, true)
			"bomb_drop":  # bend over bomb
				angles.merge({"ArmL": 1.2, "ArmR": 1.2, "Head": 0.65, "LegL": 0.4, "LegR": 0.4}, true)
			"rocket_tuck":  # knees tucked, arms down
				angles.merge({"ArmL": -0.3, "ArmR": -0.3, "Head": 0.25, "LegL": 1.5, "LegR": 1.5}, true)
			"shield_slam":  # overhead both arms
				angles.merge({"ArmL": 3.0, "ArmR": 3.0, "Head": 0.2, "LegL": 0.6, "LegR": -0.4}, true)
			"climber_slam":  # crater crouch, one fist down
				angles.merge({"ArmL": 0.4, "ArmR": 1.6, "Head": 0.55, "LegL": 1.3, "LegR": 0.8}, true)
			"princess_float":
				# Vesta ascension (Micheal 2026-12-22
				# 15:33 EST, sexy actor animation): she
				# floats like she means it. Arms spread
				# wide and wave slow, legs scissor
				# pointed, head up with a sway tilt.
				# Z spread lands below with z_angles.
				var sway := sin(_idle_phase * 2.2)
				var wave := sin(_idle_phase * 2.2 + 1.2)
				angles.merge({
					"ArmL": -0.45 + wave * 0.22,
					"ArmR": -0.45 - wave * 0.22,
					"Head": -0.38 + sway * 0.07,
					"LegL": -0.22 + sway * 0.16,
					"LegR": -0.30 - sway * 0.16}, true)
	elif grappling:
		# Grapple pull: both arms up reaching toward anchor, legs
		# trailing split, distinct from dash swept-back arms.
		angles.merge({"ArmL": 2.9, "ArmR": 2.9, "Head": 0.35, "LegL": -0.5, "LegR": 0.3,
			"LegFL": -0.5, "LegFR": 0.3, "LegBL": 0.3, "LegBR": -0.5}, true)
	elif dashing:
		# Dash pose wins over air and walk: arms swept back, legs
		# split (one back, one forward), no swing. Dash speed through the walk phase
		# was the funky flail, worst mid-jump.
		angles.merge({"ArmL": -1.1, "ArmR": -1.1, "LegL": -0.7, "LegR": 0.5,
			"LegFL": -0.7, "LegFR": 0.5, "LegBL": 0.5, "LegBR": -0.7}, true)
	elif climbing:
		angles["ArmL"] = 2.6 + swing * 0.5
		angles["ArmR"] = 2.6 - swing * 0.5
	elif airborne:
		angles.merge({"LegL": 0.6, "LegR": -0.3}, true)
	if pose_flag == "" and not flavor.is_empty():
		# Pantheon flavor: class lean + bounce head, idle and run.
		angles["Head"] = float(flavor.get("lean", 0.0)) + sin(phase * 2.0) * float(flavor.get("bounce", 0.0))
	# Knees and elbows (creator rigs; primitive skins and
	# quadrupeds have no such joints and skip cleanly).
	# Knee bend is backward shin rotation, applied negative
	# below; elbow bend brings the forearm forward.
	gait_band = gait_band_for(speed)
	var knee_amp := knee_amp_for(speed)
	knee_bend_l = knee_bend_at(phase, knee_amp)
	knee_bend_r = knee_bend_at(phase + PI, knee_amp)
	var elbow_base := 0.15 + smoothstep(1.5, 6.0, speed) * 0.95
	elbow_bend_l = elbow_base + maxf(sin(phase), 0.0) * 0.25 \
		* clampf(speed / 5.0, 0.0, 1.0)
	elbow_bend_r = elbow_base + maxf(-sin(phase), 0.0) * 0.25 \
		* clampf(speed / 5.0, 0.0, 1.0)
	if pose_flag != "":
		match pose_flag:
			"trap_place", "climber_slam":
				knee_bend_l = 1.25
				knee_bend_r = 1.1
			"rocket_tuck":
				knee_bend_l = 1.6
				knee_bend_r = 1.6
			"shield_slam":
				knee_bend_l = 0.85
				knee_bend_r = 0.35
			"bomb_drop":
				knee_bend_l = 0.55
				knee_bend_r = 0.55
			"disengage":
				knee_bend_l = 0.4
				knee_bend_r = 0.9
			"princess_float":
				knee_bend_l = 0.10
				knee_bend_r = 0.20
				elbow_bend_l = 0.55
				elbow_bend_r = 0.55
	elif grappling:
		knee_bend_l = 0.5
		knee_bend_r = 0.9
	elif dashing:
		# Front leg reaches, back leg heel-kicks.
		knee_bend_l = 1.05
		knee_bend_r = 0.3
	elif climbing:
		knee_bend_l = 0.9 + sin(phase) * 0.45
		knee_bend_r = 0.9 - sin(phase) * 0.45
	elif airborne:
		knee_bend_l = 0.75
		knee_bend_r = 0.45
	if kind in ["bat", "rat", "rabbit", "beast", "turret"]:
		knee_bend_l = 0.0
		knee_bend_r = 0.0
		elbow_bend_l = 0.0
		elbow_bend_r = 0.0
	var push := {}
	var ease := func(t: float) -> float:
		var c := clampf(t, 0.0, 1.0)
		return c * c * (3.0 - 2.0 * c)
	if p < 1.0:
		var hit := sin(PI * p)
		match style:
			"punch":
				var arm := "ArmL" if _left else "ArmR"
				angles[arm] = 1.6 * hit
				push[arm] = -0.2 * hit
			"double_stab":
				# Both arms alternating (Micheal 07:09
				# EST): CD 0.25, left then right thrust.
				# Stone/iron stay one hand at 0.10.
				var dthrust: float = ease.call(
					minf(p / 0.35, 1.0)) * (1.0 - ease.call(
					clampf((p - 0.55) / 0.45, 0.0, 1.0)))
				var darm := "ArmL" if _left else "ArmR"
				angles[darm] = PI * 0.5 * dthrust
				push[darm] = -0.45 * dthrust
				angles["Head"] = 0.15 * dthrust
			"stab":
				# Thrust, not swing: arm snaps to horizontal, pushes
				# straight forward, retracts. No arc in the motion.
				var thrust: float = ease.call(minf(p / 0.35, 1.0)) \
					* (1.0 - ease.call(clampf((p - 0.55) / 0.45, 0.0, 1.0)))
				angles["ArmR"] = PI * 0.5 * thrust
				push["ArmR"] = -0.45 * thrust
				angles["Head"] = 0.15 * thrust
			"chop":
				# Windup, strike, eased recovery to neutral: no snap
				# from 0.3 back to walk at p=1.
				if p < 0.3:
					angles["ArmR"] = lerpf(0.0, 2.9, ease.call(p / 0.3))
				elif p < 0.55:
					angles["ArmR"] = lerpf(2.9, 0.35, ease.call((p - 0.3) / 0.25))
				else:
					angles["ArmR"] = lerpf(0.35, 0.0, ease.call((p - 0.55) / 0.45))
			"bow":
				# Draw: bow arm rises, draw arm pulls back to the
				# cheek; release snaps forward, then eases down.
				if p < 0.45:
					var draw: float = ease.call(p / 0.45)
					angles["ArmL"] = lerpf(0.0, PI * 0.5, draw)
					angles["ArmR"] = lerpf(0.0, 2.2, draw)
					push["ArmR"] = 0.32 * draw
				elif p < 0.6:
					var rel: float = ease.call((p - 0.45) / 0.15)
					angles["ArmL"] = PI * 0.5
					angles["ArmR"] = lerpf(2.2, PI * 0.5, rel)
					push["ArmR"] = lerpf(0.32, -0.12, rel)
				else:
					var down: float = ease.call((p - 0.6) / 0.4)
					angles["ArmL"] = lerpf(PI * 0.5, 0.0, down)
					angles["ArmR"] = lerpf(PI * 0.5, 0.0, down)
					push["ArmR"] = lerpf(-0.12, 0.0, down)
			"sling":
				angles["ArmR"] = TAU * ease.call(p)
			"blow":
				var raise: float = ease.call(minf(p / 0.35, 1.0)) \
					* (1.0 - ease.call(clampf((p - 0.75) / 0.25, 0.0, 1.0)))
				angles["ArmL"] = 2.1 * raise
				angles["ArmR"] = 2.1 * raise
				push["Head"] = -0.08 * raise
			"swipe":
				angles["LegFR"] = 1.7 * hit
				angles["ArmR"] = 1.7 * hit
			"recoil":
				# Whole upper body kicks: arms and weapon jump back
				# and up, head follows, all decaying together.
				angles["ArmL"] = PI * 0.5 - 0.55 * hit
				angles["ArmR"] = PI * 0.5 - 0.7 * hit
				push["ArmL"] = 0.22 * hit
				push["ArmR"] = 0.3 * hit
				push["Head"] = 0.18 * hit
			"staff_thrust":
				angles["ArmL"] = 1.4 * hit
				angles["ArmR"] = 1.4 * hit
				push["ArmR"] = -0.4 * hit
			"heavy_cleave":
				if p < 0.4:
					angles["ArmL"] = lerpf(0.0, 3.0, ease.call(p / 0.4))
				elif p < 0.65:
					angles["ArmL"] = lerpf(3.0, 0.3, ease.call((p - 0.4) / 0.25))
				else:
					angles["ArmL"] = lerpf(0.3, 0.0, ease.call((p - 0.65) / 0.35))
				angles["ArmR"] = angles["ArmL"]
			"spin_throw":
				angles["ArmL"] = TAU * ease.call(p)
				angles["ArmR"] = -TAU * ease.call(p)
		# Attacking arm straightens into the strike, elbow
		# pump returns as the swing recovers.
		var elbow_keep := 0.25 + 0.75 * p
		elbow_bend_l *= elbow_keep
		elbow_bend_r *= elbow_keep
	# Follow-through (round 113): past the strike the body
	# keeps travelling: head dips into it, off arm throws
	# back for counterweight, legs brace. Settles by p=1
	# so the next swing starts from honest neutral.
	follow_amount = follow_through(p) if pose_flag == "" else 0.0
	if follow_amount > 0.0:
		var f := follow_amount
		angles["Head"] = float(angles.get("Head", 0.0)) + 0.28 * f
		var off_arm := "ArmL" if style not in ["punch",
			"double_stab"] or not _left else "ArmR"
		if style in ["chop", "stab", "sling", "swipe"]:
			off_arm = "ArmL"
		angles[off_arm] = float(angles.get(off_arm, 0.0)) \
			- 0.65 * f
		push[off_arm] = float(push.get(off_arm, 0.0)) + 0.12 * f
		angles["LegL"] = float(angles.get("LegL", 0.0)) + 0.22 * f
		angles["LegR"] = float(angles.get("LegR", 0.0)) - 0.22 * f
		knee_bend_l += 0.3 * f
		knee_bend_r += 0.15 * f
	var z_angles := {}
	if kind == "bat":
		# Wings mirror around Z so both tips rise and fall together;
		# the walk cycle opposed them into a seesaw. Flap runs even
		# at zero horizontal speed, with a hover bob on the rig.
		var flap := sin(_flap_phase) * 0.75
		angles["ArmL"] = 0.0
		angles["ArmR"] = 0.0
		z_angles["ArmL"] = -flap
		z_angles["ArmR"] = flap
		angles["LegL"] = 0.35
		angles["LegR"] = 0.35
		if _rig_base_ready:
			rig.position.y = _rig_base_y + sin(_flap_phase) * 0.06
	# Per-kind gaits and idle life. Rig pitch/roll/bob reset here so
	# a kind change or death reset never leaves a lean behind.
	if kind != "bat" and _rig_base_ready:
		rig.position.y = _rig_base_y
		rig.rotation.x = 0.0
		rig.rotation.z = 0.0
	var move := clampf(speed / 4.0, 0.0, 1.0)
	match kind:
		"rat":
			angles["Head"] = sin(phase * 2.0) * 0.18 * move
			if _rig_base_ready:
				rig.position.y = _rig_base_y + absf(sin(phase)) * 0.04 * move
		"rabbit":
			var hop := absf(sin(phase))
			angles["LegFL"] = -0.7 * hop * move
			angles["LegFR"] = -0.7 * hop * move
			angles["LegBL"] = 0.7 * (1.0 - hop) * move
			angles["LegBR"] = 0.7 * (1.0 - hop) * move
			if _rig_base_ready:
				rig.position.y = _rig_base_y + hop * 0.2 * move
			rig.rotation.x = sin(phase) * 0.16 * move
		"beast":
			rig.rotation.z = sin(phase) * 0.06 * move
			angles["Head"] = sin(phase) * 0.1 * move
			z_angles["Head"] = cos(phase) * 0.08 * move
		"turret":
			for leg in ["LegL", "LegR", "LegFL", "LegFR", "LegBL", "LegBR"]:
				angles[leg] = 0.0
			angles["ArmL"] = 0.0
			angles["ArmR"] = 0.0
		_:
			if kind != "bat" and pose_flag == "" and speed < 0.15 and p >= 1.0:
				var breath := sin(_idle_phase * 1.8)
				z_angles["ArmL"] = -0.06 - breath * 0.035
				z_angles["ArmR"] = 0.06 + breath * 0.035
				angles["Head"] = breath * 0.04
				push["Head"] = breath * 0.015
			elif kind != "bat" and pose_flag == "" \
					and not dashing and not grappling:
				# Sprint lean + stride bob, blended in from
				# jog so the gate crossing never snaps.
				var lean := smoothstep(3.5, 7.0, speed) * 0.18
				rig.rotation.x = -lean
				if _rig_base_ready and not airborne:
					rig.position.y = _rig_base_y \
						+ absf(sin(phase)) \
						* (0.015 + smoothstep(3.0, 6.5, speed) * 0.04)
	if pose_flag == "princess_float":
		# Arms out wide like wings, waving out of
		# phase; whole rig bobs and rolls gentle.
		var sway2 := sin(_idle_phase * 2.2)
		z_angles["ArmL"] = -0.92 - sway2 * 0.28
		z_angles["ArmR"] = 0.92 + sway2 * 0.28
		z_angles["Head"] = sway2 * 0.13
		if _rig_base_ready:
			rig.position.y = _rig_base_y \
				+ sin(_idle_phase * 2.2 + 0.6) * 0.07
			rig.rotation.z = sway2 * 0.055
			rig.rotation.x = -0.07
	if body != null and body.get("gliding") == true:
		angles["ArmL"] = 0.25
		angles["ArmR"] = 0.25
		z_angles["ArmL"] = -1.25
		z_angles["ArmR"] = 1.25
		angles["LegL"] = -0.45
		angles["LegR"] = -0.55
		knee_bend_l = 0.15
		knee_bend_r = 0.2
	if body != null and body.get("monk_spinning") == true:
		angles["ArmL"] = PI * 0.5
		angles["ArmR"] = PI * 0.5
		z_angles["ArmL"] = -0.9
		z_angles["ArmR"] = 0.9
	if _flinch > 0.0:
		var f := clampf(_flinch, 0.0, 1.25)
		angles["Head"] = float(angles.get("Head", 0.0)) - 0.55 * _flinch_pitch * f
		angles["ArmL"] = float(angles.get("ArmL", 0.0)) - 0.45 * _flinch_pitch * f
		angles["ArmR"] = float(angles.get("ArmR", 0.0)) - 0.45 * _flinch_pitch * f
		push["Head"] = float(push.get("Head", 0.0)) + 0.16 * _flinch_pitch * f
		z_angles["Head"] = float(z_angles.get("Head", 0.0)) - 0.35 * _flinch_roll * f
		z_angles["ArmL"] = float(z_angles.get("ArmL", 0.0)) - 0.25 * _flinch_roll * f
		z_angles["ArmR"] = float(z_angles.get("ArmR", 0.0)) - 0.25 * _flinch_roll * f
	for joint in _joint_root().get_children():
		if not joint.has_meta("rest"):
			continue
		var id := str(joint.name)
		joint.rotation.x = float(angles.get(id, 0.0))
		# A-pose rest is additive, never erased (SG8-24): the
		# creator rig sets arm rest_rot_z +-0.19, and writing
		# z_angles alone flattened arms dead-vertical every
		# frame. Idle breath/flinch/glide ride on top of rest.
		joint.rotation.z = float(joint.get_meta("rest_rot_z", 0.0)) \
			+ float(z_angles.get(id, 0.0))
		joint.position = joint.get_meta("rest") + Vector3(0, 0, float(push.get(id, 0.0)))
	# Sub-joints: Knee under each leg (shin kicks back,
	# negative x), Elbow under each arm (forearm forward,
	# positive x), Foot compensates half the leg chain so
	# the foot stays flatter through the stride.
	var bends := {"L": [knee_bend_l, elbow_bend_l],
		"R": [knee_bend_r, elbow_bend_r]}
	for side in bends:
		var leg := _joint_root().get_node_or_null("Leg" + side)
		if leg != null:
			var knee := leg.get_node_or_null("Knee")
			if knee != null:
				knee.rotation.x = -float(bends[side][0])
				var foot := knee.get_node_or_null("Foot")
				if foot != null:
					foot.rotation.x = -(float(
						angles.get("Leg" + side, 0.0))
						- float(bends[side][0])) * 0.5
		var arm := _joint_root().get_node_or_null("Arm" + side)
		if arm != null:
			var elbow := arm.get_node_or_null("Elbow")
			if elbow != null:
				elbow.rotation.x = float(bends[side][1])
	_animate_signature(speed)

## Signature life (round 113): Lilith wings flare with
## follow-through and breathe at idle, Atlas armillary
## rings spin slowly, any cape flares past the strike
## and streams with speed. Parts cached per rig; base
## rotations stored in meta on first sight.
func _animate_signature(speed: float) -> void:
	if rig == null:
		return
	rig.rotation.y = -0.16 * follow_amount
	if rig != _sig_rig:
		_sig_rig = rig
		_sig_wings.clear()
		_sig_rings.clear()
		_sig_cape = rig.find_child("Cape", true, false)
		for n in ["BatWingL", "BatWingR"]:
			var w: Node3D = rig.find_child(n, true, false)
			if w != null:
				if not w.has_meta("base_rot"):
					w.set_meta("base_rot", w.rotation)
				_sig_wings.append(w)
		for r in rig.find_children("ArmillaryRing*",
				"MeshInstance3D", true, false):
			if not r.has_meta("base_rot"):
				r.set_meta("base_rot", r.rotation)
			_sig_rings.append(r)
		if _sig_cape != null \
				and not _sig_cape.has_meta("base_rot_x"):
			_sig_cape.set_meta("base_rot_x",
				_sig_cape.rotation.x)
	var breath := sin(_idle_phase * 1.8) * 0.05
	for w in _sig_wings:
		if is_instance_valid(w):
			var base: Vector3 = w.get_meta("base_rot")
			var side := -1.0 if str(w.name).ends_with("L") else 1.0
			w.rotation = base + Vector3(
				-0.35 * follow_amount, 0,
				side * (0.45 * follow_amount + breath))
	for i in _sig_rings.size():
		var r: Node3D = _sig_rings[i]
		if is_instance_valid(r):
			var base: Vector3 = r.get_meta("base_rot")
			r.rotation = base + Vector3(
				_idle_phase * (0.35 + i * 0.22),
				_idle_phase * (0.5 - i * 0.13), 0)
	if _sig_cape != null and is_instance_valid(_sig_cape):
		_sig_cape.rotation.x = float(
			_sig_cape.get_meta("base_rot_x", 0.0)) \
			+ 0.4 * follow_amount \
			+ clampf(speed / 6.0, 0.0, 1.0) * 0.25

## Put the weapon in the hand. HeldWeapon is the single
## owner: one visual at the Hand, detailed mesh or box,
## never both. Bows left hand, the rest right.
func show_weapon(title: String) -> void:
	if not show_held or rig == null or not is_instance_valid(rig):
		return
	held.show(_joint_root(), title)

## World position of the held weapon's tip end (staff box is
## ~1.1 long, grip at origin, blade up local -Y in box space;
## tip reads half a metre past the grip along the node's up).
## Falls back to chest height over the rig root when fists.
func held_origin() -> Vector3:
	# Staff tip, not feet (Micheal 2026-12-21 06:31
	# EST): held node origin sits at the body origin,
	# so the tip is body-relative: up at hat height,
	# forward and to the staff side. Vesta same.
	if body != null and is_instance_valid(body):
		# Player carries facing_yaw; rival bodies
		# carry a facing vector. Reading the missing
		# property float(null) errors live.
		var yaw := 0.0
		var yaw_value: Variant = body.get("facing_yaw")
		var facing_value: Variant = body.get("facing")
		if yaw_value != null:
			yaw = float(yaw_value)
		elif facing_value is Vector3 \
				and Vector3(facing_value).length() > 0.01:
			yaw = atan2(-Vector3(facing_value).x,
				-Vector3(facing_value).z)
		var facing := Vector3(-sin(yaw), 0, -cos(yaw))
		var side := Vector3(cos(yaw), 0, -sin(yaw))
		return body.global_position \
			+ Vector3(0, 1.85, 0) + facing * 0.35 \
			+ side * 0.45
	if rig != null and is_instance_valid(rig):
		return rig.global_position + Vector3(0, 1.2, 0)
	return Vector3(0, 1.2, 0)

## Stealth fade rides the owner, so swaps re-fade.
func set_held_fade(fade: float) -> void:
	held.set_fade(fade)

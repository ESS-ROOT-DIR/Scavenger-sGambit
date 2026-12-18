extends Node
const Pantheon := preload("res://addons/anim/pantheon_identity.gd")
## Procedural walk and attacks for jointed skins. Cosmetic only: hit
## timing stays with the Attacker. Front is -z; a positive x rotation
## swings a hanging limb forward.

const Textures := preload("res://addons/skins/textures.gd")
const ATTACK_TIME := 0.3
const METAL := Color(0.75, 0.77, 0.82)
const WOOD := Color(0.45, 0.3, 0.18)
## Weapon title to attack style. Anything else punches.
const STYLES := {"Dagger": "stab", "Stone Dagger": "stab", "Iron Dagger": "stab", "Mithril Double Daggers": "stab", "Sword": "chop", "Wooden Sword": "chop",
	"Axe": "chop", "Pickaxe": "chop", "Bow": "bow", "Shortbow": "bow",
	"Sling": "sling", "Arc Staff": "staff_thrust", "Greatsword": "heavy_cleave", "Chakram": "spin_throw", "Repeater Crossbow": "recoil", "Blowgun": "blow", "Claws": "swipe", "Bear Bite": "blow",
	"Turret": "recoil", "Blaster": "recoil"}
## Held item boxes [size, offset from the hand, colour], by title.
const HELD := {
	"Dagger": [[Vector3(0.05, 0.32, 0.08), Vector3(0, -0.18, 0), METAL]],
	"Sword": [[Vector3(0.06, 0.7, 0.1), Vector3(0, -0.36, 0), METAL]],
	"Wooden Sword": [[Vector3(0.07, 0.65, 0.1), Vector3(0, -0.33, 0), WOOD]],
	"Axe": [[Vector3(0.06, 0.6, 0.06), Vector3(0, -0.3, 0), WOOD], [Vector3(0.06, 0.18, 0.28), Vector3(0, -0.52, -0.12), METAL]],
	"Pickaxe": [[Vector3(0.06, 0.6, 0.06), Vector3(0, -0.3, 0), WOOD], [Vector3(0.06, 0.08, 0.55), Vector3(0, -0.56, 0), METAL]],
	"Bow": [[Vector3(0.05, 0.05, 0.8), Vector3(0, -0.05, 0), WOOD]],
	"Shortbow": [[Vector3(0.05, 0.05, 0.55), Vector3(0, -0.05, 0), WOOD]],
	"Sling": [[Vector3(0.12, 0.12, 0.12), Vector3(0, -0.14, 0), WOOD]],
	"Blowgun": [[Vector3(0.05, 0.75, 0.05), Vector3(0, -0.3, 0), WOOD]],
	"Arc Staff": [[Vector3(0.06, 1.1, 0.06), Vector3(0, -0.4, 0), Color(0.5, 0.3, 0.9)]],
	"Greatsword": [[Vector3(0.09, 1.1, 0.14), Vector3(0, -0.55, 0), METAL]],
	"Chakram": [[Vector3(0.35, 0.35, 0.05), Vector3(0, -0.2, 0), METAL]],
	"Repeater Crossbow": [[Vector3(0.08, 0.08, 0.7), Vector3(0, -0.1, -0.2), WOOD]],
	"Acolyte Staff": [[Vector3(0.06, 1.0, 0.06), Vector3(0, -0.4, 0), WOOD]],
	"Wooden Staff": [[Vector3(0.06, 1.0, 0.06), Vector3(0, -0.4, 0), WOOD]],
	"Heartwood Staff": [[Vector3(0.06, 1.1, 0.06), Vector3(0, -0.4, 0), Color(0.4, 1.0, 0.55)]],
	"Ironwood Staff": [[Vector3(0.06, 1.1, 0.06), Vector3(0, -0.4, 0), WOOD]],
	"Stone Chakram": [[Vector3(0.35, 0.35, 0.05), Vector3(0, -0.2, 0), WOOD]],
	"Iron Chakram": [[Vector3(0.35, 0.35, 0.05), Vector3(0, -0.2, 0), METAL]],
	"Mithril Chakram": [[Vector3(0.35, 0.35, 0.05), Vector3(0, -0.2, 0), METAL]],
	"Stone Dagger": [[Vector3(0.05, 0.32, 0.08), Vector3(0, -0.18, 0), WOOD]],
	"Iron Dagger": [[Vector3(0.05, 0.32, 0.08), Vector3(0, -0.18, 0), METAL]],
	"Mithril Double Daggers": [[Vector3(0.05, 0.32, 0.08), Vector3(0, -0.18, 0), METAL]],
	"Ironwood Bow": [[Vector3(0.05, 0.05, 0.8), Vector3(0, -0.05, 0), WOOD]],
	"Leather Gloves": [[Vector3(0.2, 0.2, 0.2), Vector3(0, -0.1, 0), WOOD]],
	"Iron Knuckles": [[Vector3(0.2, 0.15, 0.2), Vector3(0, -0.1, 0), METAL]],
	"Mithril Knuckles": [[Vector3(0.2, 0.15, 0.2), Vector3(0, -0.1, 0), METAL]],
	"Firecracker": [[Vector3(0.12, 0.25, 0.12), Vector3(0, -0.15, 0), Color(0.9, 0.2, 0.1)]],
	"Iron Bomb": [[Vector3(0.25, 0.25, 0.25), Vector3(0, -0.15, 0), METAL]],
	"Mithril Rocket": [[Vector3(0.15, 0.5, 0.15), Vector3(0, -0.25, 0), METAL]],
	"Claws": [[Vector3(0.25, 0.05, 0.3), Vector3(0, -0.15, -0.1), METAL]],
}

var body: Node
var rig: Node3D
var kind := ""
var _phase := 0.0
var _attack := 1.0
var _style := "punch"
var _left := false
var _shown := ""
var _held: Array = []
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

## Directional recoil. world_dir is the direction the hit travels.
## A frontal hit throws head/arms back; a side hit rolls the pose.
func flinch(world_dir: Vector3 = Vector3.ZERO, crit: bool = false) -> void:
	_flinch = 1.25 if crit else 1.0
	var local := Vector3(0, 0, 1)
	if body != null and world_dir.length() > 0.01:
		var facing: Vector3 = body.get("facing") if body.get("facing") != null else Vector3(0, 0, -1)
		facing.y = 0.0
		if facing.length() > 0.01:
			facing = facing.normalized()
			var right := Vector3(-facing.z, 0, facing.x)
			var dir := world_dir.normalized()
			local = Vector3(dir.dot(right), 0, -dir.dot(facing))
	_flinch_pitch = clampf(local.z, -1.0, 1.0)
	_flinch_roll = clampf(local.x, -1.0, 1.0)

static var _flash_mat: StandardMaterial3D
static var _flash_crit_mat: StandardMaterial3D

## Brief material_overlay flash. Overlay, never the cached skin
## materials, so shared textures/materials stay untouched.
func hit_flash(crit: bool = false) -> void:
	if rig == null:
		return
	if _flash_mat == null:
		_flash_mat = StandardMaterial3D.new()
		_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_mat.albedo_color = Color(1.0, 0.3, 0.22, 0.55)
		_flash_crit_mat = StandardMaterial3D.new()
		_flash_crit_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_crit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_crit_mat.albedo_color = Color(1.0, 0.85, 0.35, 0.75)
	# Recollect each flash: weapon visuals swap in under the rig
	# after first hit and must flash too. Rig is ~30 meshes.
	_flash_meshes.clear()
	_collect_flash_meshes(rig)
	for mesh in _flash_meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = _flash_crit_mat if crit else _flash_mat
	_flash_left = 0.12 if crit else 0.08

func _collect_flash_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		_flash_meshes.append(node)
	for child in node.get_children():
		_collect_flash_meshes(child)

func _clear_flash() -> void:
	for mesh in _flash_meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = null

## Death fall: caller disables brain/collision immediately; the
## visual falls back, sinks, then hides. Respawn calls reset_pose.
func start_death_fall(duration: float = 0.45) -> void:
	_capture_rig_base()
	_death_total = maxf(duration, 0.05)
	_death_left = _death_total
	_clear_flash()
	_flash_left = 0.0
	if body != null:
		body.visible = true

func reset_pose() -> void:
	_death_left = 0.0
	_flinch = 0.0
	_flash_left = 0.0
	_clear_flash()
	if rig != null:
		_capture_rig_base()
		rig.rotation = Vector3.ZERO
		rig.position.y = _rig_base_y
		rig.scale = _rig_base_scale

func play(weapon: Resource) -> void:
	_style = STYLES.get(str(weapon.get("title")) if weapon else "", "punch")
	_attack = 0.0
	_attack_time = clampf(float(weapon.cooldown) * 0.8, 0.18, 0.7) if weapon else ATTACK_TIME
	_left = _style == "punch" and not _left

## Farm swing: full swing completes exactly on the farm
## interval. Combat timing stopped farming animation two
## ways: axe/pickaxe 0.48s anim restarted at the 0.35s farm
## tick before the chop landed, fists 0.18s anim idled half
## the interval, and instant farm never called play at all.
func play_farm(weapon: Resource, interval: float) -> void:
	play(weapon)
	_attack_time = clampf(interval, 0.12, 1.2)

func _process(delta: float) -> void:
	if body == null or rig == null:
		return
	_capture_rig_base()
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_clear_flash()
	if _death_left > 0.0:
		_death_left = maxf(_death_left - delta, 0.0)
		var t := 1.0 - _death_left / _death_total
		var ease := 1.0 - pow(1.0 - t, 3.0)
		rig.rotation.x = -1.35 * ease
		rig.position.y = _rig_base_y - 0.35 * ease
		if _death_left <= 0.0 and body != null:
			body.visible = false
		return
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	# Physics-off body (death) keeps stale velocity: never run
	# in place on a body that cannot move (Micheal).
	if body is CharacterBody3D and not body.is_physics_processing():
		speed = 0.0
	var gait_rate: float = {"rat": 2.2, "rabbit": 1.4, "beast": 0.7,
		"turret": 0.0}.get(kind, 1.0)
	_phase += delta * speed * 2.0 * gait_rate
	_flap_phase += delta * TAU * 8.0
	_idle_phase += delta
	_attack = minf(_attack + delta / _attack_time, 1.0)
	_flinch = maxf(_flinch - delta * 6.0, 0.0)
	var attacker := body.get_node_or_null("Attacker")
	if attacker and attacker.weapon:
		show_weapon(str(attacker.weapon.get("title")))
	pose(speed, _phase, _style, _attack, body.get("climbing") == true, not body.is_on_floor(), body.get("dashing") == true, body.get("grappling") == true, str(body.get("pose_flag")) if body.get("pose_flag") != null else "", str(body.get("class_id")) if body.get("class_id") != null else "")

## Set every joint for one instant. p runs 0 to 1 through an attack.
func pose(speed: float, phase: float, style: String, p: float, climbing: bool, airborne: bool, dashing: bool = false, grappling: bool = false, pose_flag: String = "", class_id: String = "") -> void:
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
			if kind != "bat" and speed < 0.15 and p >= 1.0:
				var breath := sin(_idle_phase * 1.8)
				z_angles["ArmL"] = -0.06 - breath * 0.035
				z_angles["ArmR"] = 0.06 + breath * 0.035
				angles["Head"] = breath * 0.04
				push["Head"] = breath * 0.015
	if body != null and body.get("gliding") == true:
		angles["ArmL"] = 0.25
		angles["ArmR"] = 0.25
		z_angles["ArmL"] = -1.25
		z_angles["ArmR"] = 1.25
		angles["LegL"] = -0.45
		angles["LegR"] = -0.55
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
		joint.rotation.z = float(z_angles.get(id, 0.0))
		joint.position = joint.get_meta("rest") + Vector3(0, 0, float(push.get(id, 0.0)))

## Put the weapon in the hand: titles ending in "ow" (Bow, and
## Shortbow by name) in the left hand, the rest in the right. Only
## titles in HELD show a held box; Claws, Turret, and Blaster have
## attack styles but no held box, so they show nothing in the hand.
func show_weapon(title: String) -> void:
	if not show_held or rig == null or not is_instance_valid(rig):
		return
	if title == _shown:
		return
	_shown = title
	for node in _held:
		if is_instance_valid(node):
			node.queue_free()
	_held.clear()
	var arm := _joint_root().get_node_or_null("ArmL" if title.ends_with("ow") or title == "Shortbow" else "ArmR")
	if arm == null:
		return
	for part in HELD.get(title, []):
		var node := MeshInstance3D.new()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var box := BoxMesh.new()
		box.size = part[0]
		node.mesh = box
		node.position = Vector3(0, -0.56, 0) + part[1]
		node.material_override = Textures.material("metal" if part[2] == METAL else "plank", part[2], 2.0, false)
		arm.add_child(node)
		_held.append(node)

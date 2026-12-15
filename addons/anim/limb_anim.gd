extends Node
## Procedural walk and attacks for jointed skins. Cosmetic only: hit
## timing stays with the Attacker. Front is -z; a positive x rotation
## swings a hanging limb forward.

const Textures := preload("res://addons/skins/textures.gd")
const ATTACK_TIME := 0.3
const METAL := Color(0.75, 0.77, 0.82)
const WOOD := Color(0.45, 0.3, 0.18)
## Weapon title to attack style. Anything else punches.
const STYLES := {"Dagger": "stab", "Sword": "chop", "Wooden Sword": "chop",
	"Axe": "chop", "Pickaxe": "chop", "Bow": "bow", "Shortbow": "bow",
	"Sling": "sling", "Arc Staff": "staff_thrust", "Greatsword": "heavy_cleave", "Chakram": "spin_throw", "Repeater Crossbow": "recoil", "Blowgun": "blow", "Claws": "swipe",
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
	"Claws": [[Vector3(0.25, 0.05, 0.3), Vector3(0, -0.15, -0.1), METAL]],
}

var body: Node
var rig: Node3D
var _phase := 0.0
var _attack := 1.0
var _style := "punch"
var _left := false
var _shown := ""
var _held: Array = []
var _attack_time := ATTACK_TIME
var _flinch := 0.0
var show_held := true
func flinch() -> void:
	_flinch = 1.0

func play(weapon: Resource) -> void:
	_style = STYLES.get(str(weapon.get("title")) if weapon else "", "punch")
	_attack = 0.0
	_attack_time = clampf(float(weapon.cooldown) * 0.8, 0.18, 0.7) if weapon else ATTACK_TIME
	_left = _style == "punch" and not _left

func _process(delta: float) -> void:
	if body == null or rig == null:
		return
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	_phase += delta * speed * 2.0
	_attack = minf(_attack + delta / _attack_time, 1.0)
	_flinch = maxf(_flinch - delta * 6.0, 0.0)
	var attacker := body.get_node_or_null("Attacker")
	if attacker and attacker.weapon:
		show_weapon(str(attacker.weapon.get("title")))
	pose(speed, _phase, _style, _attack, body.climbing, not body.is_on_floor(), bool(body.get("dashing")))

## Set every joint for one instant. p runs 0 to 1 through an attack.
func pose(speed: float, phase: float, style: String, p: float, climbing: bool, airborne: bool, dashing: bool = false) -> void:
	var swing := sin(phase) * minf(speed / 5.0, 1.0) * 0.8
	var angles := {"ArmL": -swing, "ArmR": swing, "LegL": swing, "LegR": -swing,
		"LegFL": swing, "LegFR": -swing, "LegBL": -swing, "LegBR": swing}
	if dashing:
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
	var push := {}
	if p < 1.0:
		var hit := sin(PI * p)
		match style:
			"punch":
				var arm := "ArmL" if _left else "ArmR"
				angles[arm] = 1.6 * hit
				push[arm] = -0.2 * hit
			"stab":
				angles["ArmR"] = 1.5 * hit
				push["ArmR"] = -0.35 * hit
			"chop":
				angles["ArmR"] = lerpf(0.0, 2.9, p / 0.3) if p < 0.3 else lerpf(2.9, 0.3, (p - 0.3) / 0.7)
			"bow":
				angles["ArmL"] = PI * 0.5
				angles["ArmR"] = PI * 0.5
				push["ArmR"] = 0.3 * hit
			"sling":
				angles["ArmR"] = TAU * p
			"blow":
				angles["ArmL"] = 2.1
				angles["ArmR"] = 2.1
			"swipe":
				angles["LegFR"] = 1.7 * hit
				angles["ArmR"] = 1.7 * hit
			"recoil":
				push["Head"] = 0.18 * hit
			"staff_thrust":
				angles["ArmL"] = 1.4 * hit
				angles["ArmR"] = 1.4 * hit
				push["ArmR"] = -0.4 * hit
			"heavy_cleave":
				angles["ArmL"] = lerpf(0.0, 3.0, p / 0.4) if p < 0.4 else lerpf(3.0, 0.2, (p - 0.4) / 0.6)
				angles["ArmR"] = angles["ArmL"]
			"spin_throw":
				angles["ArmL"] = TAU * p
				angles["ArmR"] = -TAU * p
	for joint in rig.get_children():
		if not joint.has_meta("rest"):
			continue
		var id := str(joint.name)
		joint.rotation.x = float(angles.get(id, 0.0))
		joint.position = joint.get_meta("rest") + Vector3(0, 0, float(push.get(id, 0.0)))

## Put the weapon in the hand: titles ending in "ow" (Bow, and
## Shortbow by name) in the left hand, the rest in the right. Only
## titles in HELD show a held box; Claws, Turret, and Blaster have
## attack styles but no held box, so they show nothing in the hand.
func show_weapon(title: String) -> void:
	if not show_held:
		return
	if title == _shown:
		return
	_shown = title
	for node in _held:
		node.queue_free()
	_held.clear()
	var arm := rig.get_node_or_null("ArmL" if title.ends_with("ow") or title == "Shortbow" else "ArmR")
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

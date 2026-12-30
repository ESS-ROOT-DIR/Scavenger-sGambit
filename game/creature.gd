extends "res://addons/hero_controller/hero_motor_3d.gd"
## Wildlife and defenses on the full stack: motor, Health,
## Attacker, Brain, limb animation, toolbox skins.
## Bat hunts at dusk/night, rat flees and bites triple cornered,
## beast charges, turret shoots rivals and beasts, never player.
## Seasonal kinds (2026-12-18): fawn/stag flee prey, boar/wolf
## hunt. Round eighty-seven: deer/boar wear own skins
## (antlers, spots, tusks, ridge) via the visual key;
## skin still names the abilities/crit row they fight on.

const Attacker := preload("res://addons/combat/attacker.gd")
const Health := preload("res://addons/combat/health.gd")
const Brain := preload("res://addons/ai/brain.gd")
const CritTable := preload("res://game/crit_table.gd")
const LimbAnim := preload("res://addons/anim/limb_anim.gd")
const BodySkin := preload("res://addons/skins/skin.gd")

var kind := "rat"
var health_node: Node
var attacker: Node3D
var brain: Node
var _hp_bg: MeshInstance3D
var _hp_fg: MeshInstance3D
var _hp_shield: MeshInstance3D
var _visual: Node3D

const SPECS := {
	"bat": {"skin": "bat", "hp": 25.0, "color": Color(0.35, 0.3, 0.5), "title": "Bat"},
	"shadow_bat": {"skin": "bat", "hp": 25.0, "color": Color(0.85, 0.08, 0.08), "title": "Shadow Bat"},
	"rat": {"skin": "critter", "hp": 30.0, "color": Color(0.45, 0.42, 0.4), "title": "Rat"},
	"beast": {"skin": "beast", "hp": 160.0, "color": Color(0.4, 0.28, 0.2), "title": "Beast"},
	"turret": {"skin": "turret", "hp": 120.0, "color": Color(0.55, 0.58, 0.65), "title": "Turret"},
	"rabbit": {"skin": "critter", "hp": 12.0, "color": Color(0.9, 0.85, 0.8), "title": "Rabbit"},
	"fawn": {"skin": "critter", "visual": "fawn", "hp": 20.0, "color": Color(0.78, 0.55, 0.34), "title": "Fawn"},
	"boar": {"skin": "beast", "visual": "boar", "hp": 110.0, "color": Color(0.16, 0.15, 0.24), "title": "Boar"},
	"stag": {"skin": "beast", "visual": "stag", "hp": 90.0, "color": Color(0.62, 0.42, 0.24), "title": "Stag"},
	"wolf": {"skin": "beast", "hp": 80.0, "color": Color(0.48, 0.52, 0.60), "title": "Wolf"},
	"raider_grunt": {"skin": "grunt", "hp": 60.0, "color": Color(0.6, 0.3, 0.3), "title": "Raider"},
	"raider_mage": {"skin": "mage", "hp": 45.0, "color": Color(0.5, 0.3, 0.7), "title": "Raider Mage"},
	"raider_bomber": {"skin": "bomber", "hp": 40.0, "color": Color(0.8, 0.5, 0.2), "title": "Raider Bomber"},
}

## Per-kind visual scale: fawn narrow, boar wide, stag
## tall, wolf lean. Y stays near 1 on the deer/boar skins
## (feet authored at y -0.8 under a 0.85 lift) so hooves
## plant instead of floating. Rat keeps its shipped squash.
static func visual_scale_for(creature_kind: String) -> Vector3:
	match creature_kind:
		"rat": return Vector3(1.15, 0.8, 1.3)
		"fawn": return Vector3(0.82, 1.0, 0.88)
		"boar": return Vector3(1.12, 1.0, 1.08)
		"stag": return Vector3(0.95, 1.06, 1.0)
		"wolf": return Vector3(0.88, 0.9, 1.12)
		_: return Vector3.ONE

var health: float:
	get: return health_node.health if health_node else 0.0
	set(value):
		if health_node:
			health_node.health = value
var max_health: float:
	get: return health_node.max_health if health_node else 30.0
var alive: bool:
	get: return health_node != null and health_node.health > 0.0

func setup(creature_kind: String) -> void:
	kind = creature_kind
	if kind == "turret":
		# Brain contract: immobile bodies never search or
		# dash-close, and rivals treat them as turrets.
		set_meta("immobile", true)
	_want_scale = visual_scale_for(kind)
	_turn_rate = TURN_RATES.get(kind, 14.0)
	var spec: Dictionary = SPECS[kind]
	feel = preload("res://addons/hero_controller/hero_feel.gd").new()
	# Shipped jump (Micheal): 1.5x faster arc, same height
	# and distance. Catalog feel default is the generic
	# 0.38 apex; the game tuning lives at the caller.
	feel.time_to_apex = 0.38 / 1.5
	feel.jump_air_speed_scale = 1.5
	feel.max_slope_degrees = 75.0
	abilities = load("res://data/abilities/%s.tres" % spec["skin"]).duplicate()
	var crit := CritTable.row("creature", spec["skin"])
	abilities.crit_chance = float(crit["chance"])
	abilities.crit_mult = float(crit["mult"])
	if kind == "rat":
		abilities.weapons.clear()
		abilities.weapons.append(load("res://data/weapons/claws.tres"))
	collision_layer = 8
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 3.2 if kind in ["bat", "shadow_bat"] else 1.2
	shape.shape = capsule
	shape.position.y = 1.6 if kind in ["bat", "shadow_bat"] else 0.6
	add_child(shape)
	_visual = Node3D.new()
	_visual.position.y = 0.85
	add_child(_visual)
	BodySkin.set_quality("ultra")
	var rig := BodySkin.apply(_visual,
		str(spec.get("visual", spec["skin"])), spec["color"])
	_visual.scale = visual_scale_for(kind)
	health_node = Health.new()
	health_node.name = "Health"
	health_node.max_health = spec["hp"]
	health_node.team = "wild" if kind != "turret" else "player"
	add_child(health_node)
	attacker = Attacker.new()
	attacker.name = "Attacker"
	attacker.position.y = 1.0
	if not abilities.weapons.is_empty():
		attacker.weapon = abilities.weapons[0]
	# Hero port, actor_factory: beast carries Bear Bite (18 dmg,
	# 4s cooldown) as secondary beside Claws (9 dmg, 1.2s). Two
	# attacks, separate cooldowns, Brain spends the bite while
	# claws cool down or at point blank.
	if kind == "beast":
		attacker.secondary_weapon = load("res://data/weapons/bear_bite.tres")
	add_child(attacker)
	brain = Brain.new()
	brain.name = "Brain"
	brain.behaviour = "flee" if kind in ["rat", "rabbit", "fawn", "stag"] else "hunt"
	if kind == "shadow_bat":
		brain.sight = 999.0
		brain.engage_range = 999.0
	add_child(brain)
	var anim: Node = LimbAnim.new()
	anim.name = "LimbAnim"
	anim.kind = kind
	anim.body = self
	anim.rig = rig
	add_child(anim)
	attacker.attacked.connect(func(weapon: Resource) -> void: anim.play(weapon))
	# Micheal: no class IDs/names in matches, HP bar only over head.
	_hp_bg = MeshInstance3D.new()
	var bg_mesh := BoxMesh.new()
	bg_mesh.size = Vector3(1.0, 0.12, 0.05)
	_hp_bg.mesh = bg_mesh
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.albedo_color = Color(0.12, 0.12, 0.14, 0.85)
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_bg.material_override = bg_mat
	_hp_bg.position.y = 2.0
	add_child(_hp_bg)
	_hp_fg = MeshInstance3D.new()
	var fg_mesh := BoxMesh.new()
	fg_mesh.size = Vector3(0.96, 0.08, 0.06)
	_hp_fg.mesh = fg_mesh
	var fg_mat := StandardMaterial3D.new()
	fg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fg_mat.albedo_color = Color(0.35, 0.95, 0.40)
	fg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_fg.material_override = fg_mat
	_hp_fg.position.y = 2.0
	add_child(_hp_fg)
	# Bubble overlay (Micheal 2026-12-18): every bubble,
	# any body, icy cyan over the HP bar growing right to
	# left. Top-level, screen-right anchored per refresh.
	_hp_shield = MeshInstance3D.new()
	_hp_shield.name = "HPShieldOverlay"
	var shield_mesh := BoxMesh.new()
	shield_mesh.size = Vector3(0.001, 0.085, 0.07)
	_hp_shield.mesh = shield_mesh
	var shield_mat := StandardMaterial3D.new()
	shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shield_mat.albedo_color = Color(0.35, 0.85, 1.0, 0.65)
	shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shield_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_shield.material_override = shield_mat
	_hp_shield.top_level = true
	_hp_shield.visible = false
	add_child(_hp_shield)
	if kind == "shadow_bat":
		# Red skin, black trim, no HP bar (Micheal).
		_hp_bg.visible = false
		_hp_fg.visible = false
		_hp_shield.visible = false
		var trim := MeshInstance3D.new()
		trim.name = "ShadowBatTrim"
		var torus := TorusMesh.new()
		torus.inner_radius = 0.16
		torus.outer_radius = 0.26
		trim.mesh = torus
		var tmat := StandardMaterial3D.new()
		tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tmat.albedo_color = Color(0.02, 0.02, 0.02)
		trim.material_override = tmat
		trim.position.y = 0.95
		add_child(trim)
	add_to_group("targets")
	refresh_label()

## Bat flight height above ground: roost high by day (brain off,
## melee cannot reach, as it should be), descended combat height
## at dusk/night (brain on). Main toggles brain by phase.
## Descended is 0.45, not chest height: at 1.2 the Brain's
## vertical move gate (abs(to_target.y) > 0.5 keeps moving) never
## closed against a grounded foe, so a fighting bat flew through
## and around the player forever instead of settling in melee
## range, and player swings whiffed a bat that had come down to
## fight (Micheal). At 0.45 the bat origin sits inside that gate,
## the Brain stops at claw range and fights in place, and the
## visual body (origin + ~0.54) rides at player chest height,
## square in the melee plane.
const BAT_COMBAT_HEIGHT := 0.45
const BAT_ROOST_HEIGHT := 5.0
static func bat_flight_height(hunting: bool) -> float:
	return BAT_COMBAT_HEIGHT if hunting else BAT_ROOST_HEIGHT

const TURN_RATES := {"rat": 18.0, "rabbit": 18.0, "beast": 7.0,
	"turret": 5.0, "bat": 12.0, "fawn": 16.0, "boar": 8.0,
	"stag": 10.0, "wolf": 12.0}

var _want_scale := Vector3.ONE
var _turn_rate := 14.0
var _plant_normal := Vector3.UP
var _visual_yaw := 0.0
func _process(delta: float) -> void:
	refresh_label()  # poll HP bar, damage path cannot miss update
	if kind in ["bat", "shadow_bat"]:
		set_meta("flight_height", bat_flight_height(brain != null and brain.enabled))
	if _visual and _visual.scale.distance_squared_to(_want_scale) > 0.000001:
		_visual.scale = _visual.scale.lerp(_want_scale, minf(delta * 10.0, 1.0))
	if _visual and facing.length() > 0.1:
		var target_yaw := atan2(-facing.x, -facing.z)
		var turn_rate: float = _turn_rate
		_visual_yaw = lerp_angle(_visual_yaw, target_yaw,
			1.0 - exp(-delta * turn_rate))
	# Slope plant (Micheal 2026-12-20 11:15): feet
	# planted on steep faces. Bats fly, never plant.
	if _visual and kind not in ["bat", "shadow_bat"]:
		var want_normal := get_floor_normal() \
			if is_on_floor() else Vector3.UP
		_plant_normal = _plant_normal.lerp(want_normal,
			minf(delta * 10.0, 1.0)).normalized()
		var planted: Dictionary = SlopePlant.plant(
			_plant_normal, _visual_yaw, is_on_floor())
		var squash: Vector3 = _visual.scale
		_visual.transform.basis = planted["basis"] \
			* Basis.from_scale(squash)
		_visual.position = planted["offset"]

var _shown_frac := -1.0
var _shown_shield_frac := -1.0
func refresh_label() -> void:
	_update_shield_overlay()
	if _hp_fg:
		var frac := clampf(health / maxf(max_health, 1.0), 0.0, 1.0)
		if absf(frac - _shown_frac) < 0.005:
			return # mesh resize only on real change (Act 3 lag)
		_shown_frac = frac
		if _hp_fg.mesh is BoxMesh:
			(_hp_fg.mesh as BoxMesh).size.x = 0.96 * maxf(frac, 0.001)
		_hp_fg.visible = frac > 0.0 and kind != "shadow_bat"

func bite_damage() -> float:
	var base := float(attacker.weapon.damage) if attacker and attacker.weapon else 4.0
	if kind == "rat" and health < max_health * 0.35:
		return base * 3.0
	return base

## Bubble overlay anchored to the bar's screen-right edge
## (+0.48), growing left by bubble / max HP, clamped full.
func _update_shield_overlay() -> void:
	if _hp_shield == null or health_node == null:
		return
	var frac: float = health_node.bubble_frac()
	var width := 0.96 * frac
	if absf(frac - _shown_shield_frac) >= 0.005:
		_shown_shield_frac = frac
		if _hp_shield.mesh is BoxMesh:
			(_hp_shield.mesh as BoxMesh).size.x = maxf(width, 0.001)
		var mat := _hp_shield.material_override as StandardMaterial3D
		if mat:
			mat.albedo_color.a = 0.85 if \
				health_node.bubble_total() > max_health else 0.65
	_hp_shield.visible = health > 0.0 and frac > 0.0
	if not _hp_shield.visible:
		return
	if not is_inside_tree():
		_hp_shield.position = Vector3(0.48 - width * 0.5, 2.0, 0)
		return
	var right := Vector3.RIGHT
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		right = cam.global_transform.basis.x
		right.y = 0.0
		right = right.normalized() if right.length() > 0.01 \
			else Vector3.RIGHT
	var body_scale := maxf(scale.x, 0.01)
	_hp_shield.global_position = global_position \
		+ Vector3.UP * 2.0 * body_scale \
		+ right * (0.48 - width * 0.5) * body_scale

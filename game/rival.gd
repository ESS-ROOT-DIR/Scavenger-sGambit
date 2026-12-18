extends "res://addons/hero_controller/hero_motor_3d.gd"
## One rival scavenger on the full Hero3D stack: motor body,
## Health, Inventory, Crafting, Attacker, Brain, limb animation.
## Same rules as the player: fists at spawn (Artemis stone dagger), farms, crafts from
## its own bag, fights with what it built.

const Inventory := preload("res://addons/inventory/inventory.gd")
const Crafting := preload("res://addons/crafting/crafting.gd")
const Attacker := preload("res://addons/combat/attacker.gd")
const Health := preload("res://addons/combat/health.gd")
const Brain := preload("res://addons/ai/brain.gd")
const CritTable := preload("res://game/crit_table.gd")
const LimbAnim := preload("res://addons/anim/limb_anim.gd")
const BodySkin := preload("res://addons/skins/skin.gd")
const WeaponVisual := preload("res://addons/skins/weapon_visual.gd")
const Pantheon := preload("res://addons/anim/pantheon_identity.gd")
const ActorSkin := preload("res://game/actor_skin.gd")
const Vessel := preload("res://game/vessel.gd")

var rival_name := "Rival"
var bag: Node
var health_node: Node
var attacker: Node3D
var brain: Node
var _hp_bg: MeshInstance3D
var _hp_fg: MeshInstance3D
var _visual: Node3D
var _weapon_node: Node3D
var _anim: Node
var _shown_weapon := ""

## Class skin per archetype, same map the player body uses.
## Pantheon identity pieces layer on top in setup().
const CLASS_SKINS := {"shield": "shield", "archer": "archer",
	"climber": "climber", "mage": "mage", "bomber": "bomber",
	"healer": "healer", "monk": "player", "starfall": "mage",
	"phantom": "climber", "grunt": "grunt"}

var health: float:
	get: return health_node.health if health_node else 0.0
	set(value):
		if health_node:
			health_node.health = value
var max_health: float:
	get: return health_node.max_health if health_node else 100.0
	set(value):
		if health_node:
			health_node.max_health = value
var alive: bool:
	get: return health_node != null and health_node.health > 0.0

## Archetype is the class id (shield, archer, phantom, ...):
## abilities, crit row, skin, and pantheon pieces all key off
## it, never off roster position.
func setup(display_name: String, color: Color,
		archetype: String = "grunt", variant: int = 0) -> void:
	rival_name = display_name
	set_meta("archetype", archetype)
	feel = preload("res://addons/hero_controller/hero_feel.gd").new()
	feel.max_slope_degrees = 65.0
	var abilities_path := "res://data/abilities/%s.tres" % archetype
	if not ResourceLoader.exists(abilities_path):
		abilities_path = "res://data/abilities/grunt.tres"
	abilities = load(abilities_path).duplicate()
	# Climb is class-specific: only the Climber rival scales walls
	# (Lilith veil-clings from level 5, main mobility applies it).
	abilities.can_climb = archetype == "climber"
	var crit := CritTable.row("rival", archetype)
	abilities.crit_chance = float(crit["chance"])
	abilities.crit_mult = float(crit["mult"])
	abilities.weapons.clear()
	abilities.weapons.append(load("res://data/weapons/fists.tres"))
	collision_layer = 4
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	add_child(shape)
	_visual = Node3D.new()
	_visual.position.y = 0.85
	add_child(_visual)
	# A person wearing a borrowed mantle (game/vessel.gd):
	# identity seeded by their name, outfit and signature
	# from the class preset, low tier (lag law in
	# actor_skin.gd). Grunt has no mantle and keeps the
	# primitive skin plus pantheon pieces.
	var rig: Node3D = null
	if ActorSkin.preset_for(archetype) != "":
		rig = ActorSkin.apply_data(_visual,
			Vessel.mantle_data(Vessel.rival_vessel(display_name),
				archetype), "low", ActorSkin.preset_for(archetype))
	if rig == null:
		BodySkin.set_quality("ultra")
		rig = BodySkin.apply(_visual,
			CLASS_SKINS.get(archetype, "grunt"), color, variant + 1)
		Pantheon.attach(_visual, archetype)
	health_node = Health.new()
	health_node.name = "Health"
	health_node.max_health = 100.0
	health_node.team = "rival"
	add_child(health_node)
	bag = Inventory.new()
	bag.name = "Inventory"
	add_child(bag)
	var crafting: Node = Crafting.new()
	crafting.name = "Crafting"
	add_child(crafting)
	attacker = Attacker.new()
	attacker.name = "Attacker"
	attacker.position.y = 1.2
	attacker.weapon = abilities.weapons[0]
	add_child(attacker)
	brain = Brain.new()
	brain.name = "Brain"
	add_child(brain)
	_anim = LimbAnim.new()
	_anim.name = "LimbAnim"
	_anim.show_held = true
	_anim.body = self
	_anim.rig = rig
	add_child(_anim)
	attacker.attacked.connect(func(weapon: Resource) -> void: _anim.play(weapon))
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
	_hp_bg.position.y = 2.15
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
	_hp_fg.position.y = 2.15
	add_child(_hp_fg)
	add_to_group("targets")
	add_to_group("collectors")
	refresh_label()

func _process(delta: float) -> void:
	refresh_label()  # poll HP bar, damage path cannot miss update
	if _visual:
		_visual.scale = _visual.scale.lerp(Vector3.ONE, minf(delta * 10.0, 1.0))
	# Motor facing is a vector; skin front is -z. Turn the visual
	# toward movement and targets, smoothly.
	if _visual and facing.length() > 0.1:
		var target_yaw := atan2(-facing.x, -facing.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, 1.0 - exp(-delta * 14.0))

func best_weapon() -> Resource:
	var best: Resource = null
	for weapon in abilities.weapons:
		if best == null or float(weapon.damage) > float(best.damage):
			best = weapon
	return best

var _shown_frac := -1.0
func refresh_label() -> void:
	# HP bar only, no name text. Bar follows head, fg scales fraction.
	if _hp_fg:
		var frac := clampf(health / maxf(max_health, 1.0), 0.0, 1.0)
		if absf(frac - _shown_frac) < 0.005:
			return # mesh resize only on real change (Act 3 lag)
		_shown_frac = frac
		if _hp_fg.mesh is BoxMesh:
			(_hp_fg.mesh as BoxMesh).size.x = 0.96 * maxf(frac, 0.001)
		_hp_fg.visible = frac > 0.0

func refresh_weapon_visual() -> void:
	var shown := str(best_weapon().title)
	if shown == _shown_weapon and attacker != null and attacker.weapon == best_weapon():
		return
	_shown_weapon = shown
	if _weapon_node != null and is_instance_valid(_weapon_node):
		_weapon_node.queue_free()
		_weapon_node = null
	var title := str(best_weapon().title).to_lower().replace(" ", "_")
	var joint: Node3D = _visual.get_node_or_null("Character/Rig/ArmR")
	if joint == null:
		joint = _visual.get_node_or_null("Rig/ArmR")
	if joint != null and title != "fists":
		WeaponVisual.set_quality("ultra")
		_weapon_node = WeaponVisual.attach(joint, title)
	if attacker:
		attacker.weapon = best_weapon()

func respawn(at: Vector3) -> void:
	health_node.health = health_node.max_health
	set_meta("stealthed", false)
	visible = true
	if _anim != null and _anim.has_method("reset_pose"):
		_anim.reset_pose()
	if _visual != null:
		_visual.rotation.x = 0.0
		_visual.scale = Vector3.ONE
	global_position = at
	velocity = Vector3.ZERO
	refresh_label()

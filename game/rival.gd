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
const ActorSkin := preload("res://game/actor_skin.gd")
const Vessel := preload("res://game/vessel.gd")
const ClassWeapons := preload("res://game/class_weapons.gd")

## Level badge (Micheal 2026-12-18): gold circle, purple level
## number, screen-left of the HP bar. No name/class text.
## Spawn drop height over the ground point, every
## rival every spawn (Micheal 2026-12-21: higher).
## Single seam: respawn adds it, act reveal reads it.
const SPAWN_DROP_HEIGHT := 6.0
const LEVEL_BADGE_OFFSET := 0.68
const LEVEL_BADGE_RADIUS := 0.17
const LEVEL_BADGE_GOLD := Color(0.92, 0.68, 0.22)
const LEVEL_BADGE_PURPLE := Color(0.74, 0.38, 1.0)

var rival_name := "Rival"
## Class id for limb-anim Pantheon flavor (SG8-24):
## limb_anim reads body.class_id, rivals only stamped
## archetype meta, so rival flavor was always empty.
var class_id := ""
## Limb-anim pose flag, player parity (Vesta
## princess float in the sky, round 122).
var pose_flag := ""
var bag: Node
var health_node: Node
var attacker: Node3D
var brain: Node
var _hp_bg: MeshInstance3D
var _hp_fg: MeshInstance3D
var _hp_shield: MeshInstance3D
var _level_badge: Node3D
var _level_label: Label3D
var _visual: Node3D
var _anim: Node
var _shown_weapon := ""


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
	class_id = archetype
	set_meta("archetype", archetype)
	feel = preload("res://addons/hero_controller/hero_feel.gd").new()
	# Shipped jump (Micheal): 1.5x faster arc, same height
	# and distance. Catalog feel default is the generic
	# 0.38 apex; the game tuning lives at the caller.
	feel.time_to_apex = 0.38 / 1.5
	feel.jump_air_speed_scale = 1.5
	# Floor-angle parity with the player climb rules:
	# climber 78, phantom 76, everyone else 75. Vex
	# read steep faces as walls at 75 while the player
	# Zephyr walked them at 78.
	var climb_rule: Dictionary = preload(
		"res://game/climb_rules.gd").rule_for(archetype)
	feel.max_slope_degrees = float(
		climb_rule["floor_angle_deg"])
	# Rival climb speed reads the same rules as the
	# player (Micheal 2026-12-21): Zephyr 3.6, Lilith
	# half at 1.8. Feel default 3.0 made both equal.
	feel.climb_speed = float(climb_rule["climb_speed"])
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
	# actor_skin.gd). No old primitive skins on rivals, ever:
	# an archetype without a mantle wears the plain vessel.
	var skin_name := display_name if variant < 1000 \
		else display_name + "#" + str(variant)
	var rig: Node3D = ActorSkin.apply_data(_visual,
		Vessel.mantle_data(Vessel.rival_vessel(skin_name),
			archetype), "low", ActorSkin.preset_for(archetype))
	health_node = Health.new()
	health_node.name = "Health"
	health_node.max_health = 100.0
	health_node.team = "rival"
	# Base armor parity with the player table (Atlas 5,
	# Hyperion 3, Wukong 4, Vulcan 2, others verified).
	health_node.armor = ClassWeapons.base_armor(archetype)
	health_node.back_immune = archetype == "shield"
	health_node.deflect_projectile_chance = 0.25 \
		if archetype == "shield" else 0.0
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
	# Micheal: no class IDs/names in matches, HP bar and the
	# gold/purple level badge only over head.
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
	# Bubble overlay (Micheal 2026-12-18): same law as the
	# player bar, icy cyan over the HP bar growing right to
	# left. Top-level like the badge: screen-right is a
	# camera-space anchor, recomputed every refresh, so the
	# overlay never orbits as the body turns. Visibility
	# still inherits, stealth hides it with the rival.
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
	_build_level_badge()
	add_to_group("targets")
	add_to_group("collectors")
	refresh_label()

func _badge_disc(radius: float, color: Color, z: float) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 32
	sphere.rings = 16
	disc.mesh = sphere
	disc.scale.z = 0.22
	disc.position.z = z
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	# No billboard material: it un-flattens the sphere along
	# the view axis and the gold ring swallows face/number
	# (screenshot). The badge node look_at aims the flattened
	# discs at the camera instead.
	disc.material_override = mat
	return disc

func _build_level_badge() -> void:
	_level_badge = Node3D.new()
	_level_badge.name = "LevelBadge"
	# Top-level transform: screen-left is a camera-space offset,
	# recomputed in _update_level_badge, never an orbit around
	# the rival as the body turns. Visibility still inherits,
	# so stealth hiding the rival hides the badge with it.
	_level_badge.top_level = true
	add_child(_level_badge)
	var ring := _badge_disc(LEVEL_BADGE_RADIUS, LEVEL_BADGE_GOLD, 0.0)
	ring.name = "LevelBadgeGold"
	_level_badge.add_child(ring)
	# Face/number sit on local -Z; _update_level_badge aims
	# that side at the camera, so the ring never occludes
	# them from either side (screenshot caught solid gold).
	var face := _badge_disc(LEVEL_BADGE_RADIUS * 0.79,
		Color(0.10, 0.05, 0.18), -0.025)
	face.name = "LevelBadgeFace"
	_level_badge.add_child(face)
	_level_label = Label3D.new()
	_level_label.name = "LevelBadgeNumber"
	_level_label.text = "1"
	_level_label.font_size = 96
	_level_label.pixel_size = 0.0022
	_level_label.modulate = LEVEL_BADGE_PURPLE
	_level_label.outline_size = 10
	_level_label.outline_modulate = Color(0.05, 0.02, 0.10)
	_level_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_level_label.position.z = -0.09
	_level_badge.add_child(_level_label)

var _shown_level := -1
func _update_level_badge() -> void:
	if _level_badge == null:
		return
	var level := clampi(int(get_meta("level", 1)), 1, 10)
	if level != _shown_level:
		_shown_level = level
		_level_label.text = str(level)
	if not is_inside_tree():
		# setup() runs before add_child in main and tests:
		# park the badge at the authored offset, no global
		# transform reads until the body enters the tree.
		_level_badge.position = Vector3(
			-LEVEL_BADGE_OFFSET, 2.15, 0)
		_level_badge.visible = alive
		return
	var right := Vector3.RIGHT
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		right = cam.global_transform.basis.x
		right.y = 0.0
		if right.length() > 0.01:
			right = right.normalized()
		else:
			right = Vector3.RIGHT
	var body_scale := maxf(scale.x, 0.01)
	_level_badge.global_position = global_position \
		+ Vector3.UP * 2.15 * body_scale \
		- right * LEVEL_BADGE_OFFSET * body_scale
	if cam != null and _level_badge.global_position \
			.distance_squared_to(cam.global_position) > 0.01:
		# -Z toward camera: face and purple number in front
		# of the gold ring from every camera side.
		_level_badge.look_at(cam.global_position, Vector3.UP)
	_level_badge.visible = alive

var _plant_normal := Vector3.UP
var _visual_yaw := 0.0
func _process(delta: float) -> void:
	refresh_label()  # poll HP bar, damage path cannot miss update
	if _visual:
		_visual.scale = _visual.scale.lerp(Vector3.ONE, minf(delta * 10.0, 1.0))
	# Motor facing is a vector; skin front is -z. Turn the visual
	# toward movement and targets, smoothly.
	if _visual and facing.length() > 0.1:
		var target_yaw := atan2(-facing.x, -facing.z)
		_visual_yaw = lerp_angle(_visual_yaw, target_yaw, 1.0 - exp(-delta * 14.0))
	# Slope plant (Micheal 2026-12-20 11:15): feet
	# planted on steep faces, no shin cut-through.
	if _visual:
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

func best_weapon() -> Resource:
	var best: Resource = null
	for weapon in abilities.weapons:
		if best == null or float(weapon.damage) > float(best.damage):
			best = weapon
	return best

var _shown_frac := -1.0
var _shown_shield_frac := -1.0
func refresh_label() -> void:
	# HP bar + level badge, no name text. Bar follows head,
	# fg scales fraction, badge sits screen-left of the bar.
	_update_level_badge()
	_update_shield_overlay()
	if _hp_fg:
		var frac := clampf(health / maxf(max_health, 1.0), 0.0, 1.0)
		if absf(frac - _shown_frac) < 0.005:
			return # mesh resize only on real change (Act 3 lag)
		_shown_frac = frac
		if _hp_fg.mesh is BoxMesh:
			(_hp_fg.mesh as BoxMesh).size.x = 0.96 * maxf(frac, 0.001)
		_hp_fg.visible = frac > 0.0

## Bubble overlay anchored to the bar's screen-right edge
## (+0.48), growing left by bubble / max HP, clamped full.
## Position tracks the camera every refresh (badge law);
## mesh resize only on real fraction change (lag law).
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
	_hp_shield.visible = alive and frac > 0.0
	if not _hp_shield.visible:
		return
	if not is_inside_tree():
		_hp_shield.position = Vector3(0.48 - width * 0.5, 2.15, 0)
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
		+ Vector3.UP * 2.15 * body_scale \
		+ right * (0.48 - width * 0.5) * body_scale

func refresh_weapon_visual() -> void:
	# HeldWeapon (via LimbAnim) is the single owner of the
	# held visual; no second detailed mesh on the arm.
	var shown := str(best_weapon().title)
	if shown == _shown_weapon and attacker != null and attacker.weapon == best_weapon():
		return
	_shown_weapon = shown
	if _anim != null:
		_anim.held.set_quality("ultra")
		_anim.show_weapon(shown)
	if attacker:
		attacker.weapon = best_weapon()

func respawn(at: Vector3) -> void:
	health_node.health = health_node.max_health
	set_meta("death_handled", false)
	set_meta("stealthed", false)
	# Whole live body (round eighty-six): death
	# disables brain, motor physics, and the
	# collision shape. A rival dead at the act
	# boundary ported through the transition with
	# the shape still off; reveal restored layer,
	# mask, and process but never the shape, so
	# she fell through next-act terrain and the
	# floor clamp yo-yoed her under the map with
	# the brain driving (Act 2 Lilith). Respawn
	# restores shape, physics, and clean motor
	# state; brain stays off until landing.
	reset_motor_state()
	set_physics_process(true)
	for child in get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", false)
	# Drop from higher (Micheal 2026-12-20, raised
	# 2026-12-21): spawning flush at ground+0.1 buried
	# bodies under terrain and structures, roaming
	# unslowed under the map with marker and blocker
	# live. Fall and settle; brain, marker, blocker
	# wait for landing.
	set_meta("respawn_settling", true)
	if brain != null:
		brain.enabled = false
	at.y += SPAWN_DROP_HEIGHT
	visible = true
	if _anim != null and _anim.has_method("reset_pose"):
		_anim.reset_pose()
	if _visual != null:
		_visual.rotation.x = 0.0
		_visual.scale = Vector3.ONE
		_plant_normal = Vector3.UP
		_visual.position = Vector3(0, 0.85, 0)
	global_position = at
	velocity = Vector3.ZERO
	refresh_label()


## Random creator skin swap (Endless rivals and the
## secret nemesis respawn, round eighty-eight): same
## person, same archetype mantle, new vessel seed.
## Visual children rebuild whole; anim rig re-points.
func reskin(variant: int) -> void:
	if _visual == null:
		return
	var archetype := str(get_meta("archetype", class_id))
	for child in _visual.get_children():
		_visual.remove_child(child)
		child.queue_free()
	var skin_name := rival_name + "#" + str(variant)
	var rig: Node3D = ActorSkin.apply_data(_visual,
		Vessel.mantle_data(Vessel.rival_vessel(skin_name),
			archetype), "low", ActorSkin.preset_for(archetype))
	if _anim:
		_anim.rig = rig
		_anim._flash_meshes.clear()
	refresh_label()

## Mirror nemesis body (Micheal 2026-12-19): farm skin
## exactly as made (own clothes, no mantle), worst-enemy
## archetype kit. Identity is the player's; the fighting
## style is the enemy who hurt them most.
func become_mirror(vessel_data: Dictionary,
		archetype: String) -> void:
	rival_name = "Mirror"
	class_id = archetype
	set_meta("archetype", archetype)
	set_meta("mirror_nemesis", true)
	var abilities_path := "res://data/abilities/%s.tres" % archetype
	if not ResourceLoader.exists(abilities_path):
		abilities_path = "res://data/abilities/grunt.tres"
	var weapons_keep: Array = abilities.weapons.duplicate()
	abilities = load(abilities_path).duplicate()
	abilities.weapons.clear()
	for weapon in weapons_keep:
		abilities.weapons.append(weapon)
	abilities.can_climb = archetype == "climber"
	var crit := CritTable.row("rival", archetype)
	abilities.crit_chance = float(crit["chance"])
	abilities.crit_mult = float(crit["mult"])
	if health_node:
		health_node.armor = ClassWeapons.base_armor(archetype)
		health_node.back_immune = archetype == "shield"
		health_node.deflect_projectile_chance = 0.25 \
			if archetype == "shield" else 0.0
	if _visual:
		for child in _visual.get_children():
			_visual.remove_child(child)
			child.queue_free()
		set_meta("mirror_vessel",
			Vessel.farm_data(vessel_data))
		# Player skin exactly as made, no class skin
		# (Micheal 2026-12-22 18:03 EST: pre-prestige
		# nemesis is the player, not a god suit).
		# Mechanics above stay the archetype's.
		var rig: Node3D = ActorSkin.apply_data(_visual,
			Vessel.farm_data(vessel_data),
			"low", "mirror")
		if _anim:
			_anim.rig = rig
			_anim._flash_meshes.clear()
	refresh_label()

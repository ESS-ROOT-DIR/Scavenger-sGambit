extends RefCounted
## HeldWeapon toolkit addon: the ONE owner of the held-weapon
## visual. Before this, LimbAnim attached a box and main/rival
## attached a WeaponVisual detailed mesh on the same arm, so
## two weapons rode one hand and separated on elbow bend.
##
## Install: one instance per body, owned by its LimbAnim.
##   var held = HeldWeapon.new()
##   held.show(rig_joint_root, title)  # swaps, clears old
##   held.set_fade(0.65)               # stealth, re-applied on swap
##   held.clear()
## Detailed WeaponVisual mesh where one exists for the family,
## plain box parts otherwise. Parent is the Hand joint when the
## rig has one (follows elbow bend), else the arm joint.
## Fists / empty title show nothing. Visual only.

const WeaponVisual := preload("res://addons/skins/weapon_visual.gd")
const Textures := preload("res://addons/skins/textures.gd")

const METAL := Color(0.75, 0.77, 0.82)
const WOOD := Color(0.45, 0.3, 0.18)

## Title to detailed WeaponVisual id. Family mapping, so tier
## titles reach the detailed mesh instead of missing by name:
## repeater crossbow is a crossbow, bombs are bombs.
const DETAILED := {
	"Dagger": "dagger", "Stone Dagger": "stone_dagger",
	"Iron Dagger": "iron_dagger",
	"Mithril Double Daggers": "mithril_double_daggers",
	"Axe": "axe", "Pickaxe": "pickaxe",
	"Repeater Crossbow": "crossbow",
	"Firecracker": "bomb", "Iron Bomb": "bomb",
	"Mithril Rocket": "bomb",
}

## Attack style by family. Tier 2/3 titles used to fall through
## to punch: hunting/ironwood bow, every staff, every chakram.
const STYLES := {
	"Dagger": "stab", "Stone Dagger": "stab",
	"Iron Dagger": "stab", "Mithril Double Daggers": "double_stab",
	"Sword": "chop", "Wooden Sword": "chop", "Axe": "chop",
	"Pickaxe": "chop", "Greatsword": "heavy_cleave",
	"Bow": "bow", "Shortbow": "bow", "Hunting Bow": "bow",
	"Ironwood Bow": "bow", "Sling": "sling",
	"Arc Staff": "staff_thrust", "Wooden Staff": "staff_thrust",
	"Acolyte Staff": "staff_thrust",
	"Ironwood Staff": "staff_thrust",
	"Heartwood Staff": "staff_thrust",
	"Chakram": "spin_throw", "Stone Chakram": "spin_throw",
	"Iron Chakram": "spin_throw", "Mithril Chakram": "spin_throw",
	"Repeater Crossbow": "recoil", "Blowgun": "blow",
	"Claws": "swipe", "Bear Bite": "blow", "Turret": "recoil",
	"Blaster": "recoil", "Firecracker": "recoil",
	"Iron Bomb": "recoil", "Mithril Rocket": "recoil",
}

## Box parts [size, offset from grip, colour] for titles with
## no detailed mesh. One visual either way, never both.
const BOXES := {
	"Sword": [[Vector3(0.06, 0.7, 0.1), Vector3(0, -0.36, 0), METAL]],
	"Wooden Sword": [[Vector3(0.07, 0.65, 0.1), Vector3(0, -0.33, 0), WOOD]],
	"Greatsword": [[Vector3(0.09, 1.1, 0.14), Vector3(0, -0.55, 0), METAL]],
	"Bow": [[Vector3(0.05, 0.05, 0.8), Vector3(0, -0.05, 0), WOOD]],
	"Shortbow": [[Vector3(0.05, 0.05, 0.55), Vector3(0, -0.05, 0), WOOD]],
	"Hunting Bow": [[Vector3(0.05, 0.05, 0.8), Vector3(0, -0.05, 0), WOOD]],
	"Ironwood Bow": [[Vector3(0.05, 0.05, 0.8), Vector3(0, -0.05, 0), WOOD]],
	"Sling": [[Vector3(0.12, 0.12, 0.12), Vector3(0, -0.14, 0), WOOD]],
	"Blowgun": [[Vector3(0.05, 0.75, 0.05), Vector3(0, -0.3, 0), WOOD]],
	"Arc Staff": [[Vector3(0.06, 1.1, 0.06), Vector3(0, -0.4, 0), Color(0.5, 0.3, 0.9)]],
	"Acolyte Staff": [[Vector3(0.06, 1.0, 0.06), Vector3(0, -0.4, 0), WOOD]],
	"Wooden Staff": [[Vector3(0.06, 1.0, 0.06), Vector3(0, -0.4, 0), WOOD]],
	"Heartwood Staff": [[Vector3(0.06, 1.1, 0.06), Vector3(0, -0.4, 0), Color(0.4, 1.0, 0.55)]],
	"Ironwood Staff": [[Vector3(0.06, 1.1, 0.06), Vector3(0, -0.4, 0), WOOD]],
	"Chakram": [[Vector3(0.35, 0.35, 0.05), Vector3(0, -0.2, 0), METAL]],
	"Stone Chakram": [[Vector3(0.35, 0.35, 0.05), Vector3(0, -0.2, 0), WOOD]],
	"Iron Chakram": [[Vector3(0.35, 0.35, 0.05), Vector3(0, -0.2, 0), METAL]],
	"Mithril Chakram": [[Vector3(0.35, 0.35, 0.05), Vector3(0, -0.2, 0), METAL]],
	"Leather Gloves": [[Vector3(0.2, 0.2, 0.2), Vector3(0, -0.1, 0), WOOD]],
	"Iron Knuckles": [[Vector3(0.2, 0.15, 0.2), Vector3(0, -0.1, 0), METAL]],
	"Mithril Knuckles": [[Vector3(0.2, 0.15, 0.2), Vector3(0, -0.1, 0), METAL]],
	"Claws": [[Vector3(0.25, 0.05, 0.3), Vector3(0, -0.15, -0.1), METAL]],
}

var shown := ""
var node: Node3D
var quality := "ultra"
var _fade := 0.0

static func style_for(title: String) -> String:
	return str(STYLES.get(title, "punch"))

static func detailed_id(title: String) -> String:
	return str(DETAILED.get(title, ""))

## Bows ride the left hand, everything else the right.
static func hand_side(title: String) -> String:
	return "L" if style_for(title) == "bow" else "R"

func set_quality(q: String) -> void:
	if q == quality:
		return
	quality = q
	shown = ""  # force rebuild at the new tier on next show

## Stealth fade for the held visual. Stored, so a weapon swap
## while faded re-fades the new mesh instead of popping opaque.
func set_fade(fade: float) -> void:
	_fade = clampf(fade, 0.0, 1.0)
	_apply_fade()

func clear() -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()
	node = null
	shown = ""

## Show title in the hand under joint_root (the node carrying
## ArmL/ArmR). Same title already shown is a no-op. Returns
## the held node, or null for fists / unknown / no arm.
func show(joint_root: Node3D, title: String) -> Node3D:
	if title == shown and (node == null or is_instance_valid(node)):
		return node
	clear()
	shown = title
	if joint_root == null or title == "" or title == "Fists":
		return null
	var arm := joint_root.get_node_or_null(
		"Arm" + hand_side(title)) as Node3D
	if arm == null:
		return null
	# Creator rigs: parent to the Hand so the weapon follows
	# elbow bend. Primitive skins keep the arm placement.
	var grip: Node3D = arm
	var grip_offset := Vector3(0, -0.56, 0)
	var elbow := arm.get_node_or_null("Elbow") as Node3D
	if elbow != null:
		var hand := elbow.get_node_or_null("Hand") as Node3D
		if hand != null:
			grip = hand
			grip_offset -= elbow.position + hand.position
	var id := detailed_id(title)
	if id != "":
		WeaponVisual.set_quality(quality)
		node = WeaponVisual.build(id)
		# Detailed meshes are authored grip-at-origin, blade
		# up, as WeaponVisual.attach hung them; same grip spot,
		# now under the Hand instead of the shoulder joint.
		node.position = grip_offset
		grip.add_child(node)
	elif BOXES.has(title):
		node = Node3D.new()
		node.name = "Held_" + title.replace(" ", "_")
		node.position = grip_offset
		grip.add_child(node)
		for part in BOXES[title]:
			var mesh_node := MeshInstance3D.new()
			mesh_node.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var box := BoxMesh.new()
			box.size = part[0]
			mesh_node.mesh = box
			mesh_node.position = part[1]
			mesh_node.material_override = Textures.material(
				"metal" if part[2] == METAL else "plank",
				part[2], 2.0, false)
			node.add_child(mesh_node)
	_apply_fade()
	return node

func _apply_fade() -> void:
	if node == null or not is_instance_valid(node):
		return
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mesh := n as MeshInstance3D
			mesh.transparency = _fade
			if _fade > 0.0:
				if not mesh.has_meta("held_orig_mat"):
					mesh.set_meta("held_orig_mat",
						mesh.material_override)
					mesh.set_meta("held_orig_shadow",
						mesh.cast_shadow)
					var orig: Material = mesh.material_override
					if orig is BaseMaterial3D:
						var dup := (orig as BaseMaterial3D) \
							.duplicate() as BaseMaterial3D
						dup.transparency = \
							BaseMaterial3D.TRANSPARENCY_ALPHA
						dup.albedo_color.a = 1.0 - _fade
						mesh.material_override = dup
				mesh.cast_shadow = \
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif mesh.has_meta("held_orig_mat"):
				mesh.material_override = \
					mesh.get_meta("held_orig_mat")
				mesh.cast_shadow = int(mesh.get_meta(
					"held_orig_shadow",
					GeometryInstance3D.SHADOW_CASTING_SETTING_ON))
				mesh.remove_meta("held_orig_mat")
				mesh.remove_meta("held_orig_shadow")
		for child in n.get_children():
			stack.append(child)

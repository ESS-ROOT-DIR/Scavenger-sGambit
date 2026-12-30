extends RefCounted
## Held weapon adapter (round178 alignment): the
## catalog held_weapon is registerable-data instance
## form with injected detailed/material seams; this
## named adapter owns the shipped signature tables
## and seams outside the synced files so visuals,
## attack style timing, fade, and hand stay exact.
## One configured instance per body via make();
## statics answer the shipped table for LimbAnim
## attack style. Detailed WeaponVisual mesh where
## the family has one, box parts otherwise, never
## both. Bows left hand, the rest right.

const Kit := preload(
	"res://addons/held_weapon/held_weapon.gd")
const WeaponVisual := preload(
	"res://addons/skins/weapon_visual.gd")
const Textures := preload("res://addons/skins/textures.gd")

const METAL := Color(0.75, 0.77, 0.82)
const WOOD := Color(0.45, 0.3, 0.18)

## Title to detailed WeaponVisual id. Family mapping,
## so tier titles reach the detailed mesh instead of
## missing by name: repeater crossbow is a crossbow,
## bombs are bombs.
const DETAILED := {
	"Dagger": "dagger", "Stone Dagger": "stone_dagger",
	"Iron Dagger": "iron_dagger",
	"Mithril Double Daggers": "mithril_double_daggers",
	"Axe": "axe", "Pickaxe": "pickaxe",
	"Repeater Crossbow": "crossbow",
	"Firecracker": "bomb", "Iron Bomb": "bomb",
	"Mithril Rocket": "bomb",
}

## Attack style by family. Tier 2/3 titles used to
## fall through to punch: hunting/ironwood bow,
## every staff, every chakram.
const STYLES := {
	"Dagger": "stab", "Stone Dagger": "stab",
	"Iron Dagger": "stab",
	"Mithril Double Daggers": "double_stab",
	"Sword": "chop", "Wooden Sword": "chop", "Axe": "chop",
	"Pickaxe": "chop", "Greatsword": "heavy_cleave",
	"Bow": "bow", "Shortbow": "bow", "Hunting Bow": "bow",
	"Ironwood Bow": "bow", "Sling": "sling",
	"Arc Staff": "staff_thrust",
	"Wooden Staff": "staff_thrust",
	"Acolyte Staff": "staff_thrust",
	"Ironwood Staff": "staff_thrust",
	"Heartwood Staff": "staff_thrust",
	"Chakram": "spin_throw", "Stone Chakram": "spin_throw",
	"Iron Chakram": "spin_throw",
	"Mithril Chakram": "spin_throw",
	"Repeater Crossbow": "recoil", "Blowgun": "blow",
	"Claws": "swipe", "Bear Bite": "blow", "Turret": "recoil",
	"Blaster": "recoil", "Firecracker": "recoil",
	"Iron Bomb": "recoil", "Mithril Rocket": "recoil",
}

## Box parts [size, offset from grip, colour] for
## titles with no detailed mesh.
const BOXES := {
	"Sword": [[Vector3(0.06, 0.7, 0.1),
		Vector3(0, -0.36, 0), METAL]],
	"Wooden Sword": [[Vector3(0.07, 0.65, 0.1),
		Vector3(0, -0.33, 0), WOOD]],
	"Greatsword": [[Vector3(0.09, 1.1, 0.14),
		Vector3(0, -0.55, 0), METAL]],
	"Bow": [[Vector3(0.05, 0.05, 0.8),
		Vector3(0, -0.05, 0), WOOD]],
	"Shortbow": [[Vector3(0.05, 0.05, 0.55),
		Vector3(0, -0.05, 0), WOOD]],
	"Hunting Bow": [[Vector3(0.05, 0.05, 0.8),
		Vector3(0, -0.05, 0), WOOD]],
	"Ironwood Bow": [[Vector3(0.05, 0.05, 0.8),
		Vector3(0, -0.05, 0), WOOD]],
	"Sling": [[Vector3(0.12, 0.12, 0.12),
		Vector3(0, -0.14, 0), WOOD]],
	"Blowgun": [[Vector3(0.05, 0.75, 0.05),
		Vector3(0, -0.3, 0), WOOD]],
	"Arc Staff": [[Vector3(0.06, 1.1, 0.06),
		Vector3(0, -0.4, 0), Color(0.5, 0.3, 0.9)]],
	"Acolyte Staff": [[Vector3(0.06, 1.0, 0.06),
		Vector3(0, -0.4, 0), WOOD]],
	"Wooden Staff": [[Vector3(0.06, 1.0, 0.06),
		Vector3(0, -0.4, 0), WOOD]],
	"Heartwood Staff": [[Vector3(0.06, 1.1, 0.06),
		Vector3(0, -0.4, 0), Color(0.4, 1.0, 0.55)]],
	"Ironwood Staff": [[Vector3(0.06, 1.1, 0.06),
		Vector3(0, -0.4, 0), WOOD]],
	"Chakram": [[Vector3(0.35, 0.35, 0.05),
		Vector3(0, -0.2, 0), METAL]],
	"Stone Chakram": [[Vector3(0.35, 0.35, 0.05),
		Vector3(0, -0.2, 0), WOOD]],
	"Iron Chakram": [[Vector3(0.35, 0.35, 0.05),
		Vector3(0, -0.2, 0), METAL]],
	"Mithril Chakram": [[Vector3(0.35, 0.35, 0.05),
		Vector3(0, -0.2, 0), METAL]],
	"Leather Gloves": [[Vector3(0.2, 0.2, 0.2),
		Vector3(0, -0.1, 0), WOOD]],
	"Iron Knuckles": [[Vector3(0.2, 0.15, 0.2),
		Vector3(0, -0.1, 0), METAL]],
	"Mithril Knuckles": [[Vector3(0.2, 0.15, 0.2),
		Vector3(0, -0.1, 0), METAL]],
	"Claws": [[Vector3(0.25, 0.05, 0.3),
		Vector3(0, -0.15, -0.1), METAL]],
}

static var _shared: RefCounted

static func _configure(kit: RefCounted) -> RefCounted:
	var titles := {}
	for title in DETAILED:
		titles[title] = true
	for title in STYLES:
		titles[title] = true
	for title in BOXES:
		titles[title] = true
	for title in titles:
		var spec := {}
		if STYLES.has(title):
			spec["style"] = STYLES[title]
		if DETAILED.has(title):
			spec["detailed_id"] = DETAILED[title]
		if BOXES.has(title):
			spec["boxes"] = BOXES[title]
		kit.register(title, spec)
	# Catalog example catalog carries a bare Staff;
	# shipped law has no such title (punch, empty
	# hand), so the example row is replaced empty.
	# Example Sword/Bow/Dagger rows are overwritten
	# by the shipped rows above.
	kit.register("Staff", {})
	kit.set_detailed_builder(
		func(id: String, quality: String) -> Node3D:
			WeaponVisual.set_quality(quality)
			return WeaponVisual.build(id))
	kit.set_material_maker(
		func(color: Color) -> Material:
			return Textures.material(
				"metal" if color == METAL else "plank",
				color, 2.0, false))
	return kit

## One configured catalog instance per body: the
## single owner of that body's held visual.
static func make() -> RefCounted:
	return _configure(Kit.new())

static func _instance() -> RefCounted:
	if _shared == null:
		_shared = make()
	return _shared

static func style_for(title: String) -> String:
	return _instance().style_for(title)

static func detailed_id(title: String) -> String:
	return _instance().detailed_id(title)

## Bows ride the left hand, everything else the right.
static func hand_side(title: String) -> String:
	return _instance().hand_side(title)

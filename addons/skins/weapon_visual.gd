extends RefCounted
## Held-weapon visuals from primitive shapes. Visual only: no
## damage, no collision, no gameplay. Origin is the grip, forward
## is -z, up is +y, so a weapon hangs correctly from an arm joint
## or floats in a menu. Plug-and-play: build(id) returns a Node3D
## any game can parent anywhere; attach(parent, id) drops it at a
## hand offset under an arm joint.
##
## Three quality tiers like the skins: "normal" and "best" are
## frozen, "ultra" layers a third detail pass on top. The tier is
## a module static read at build() time; Quality.apply keeps it
## in step with the rest.

static var quality := "normal"

static func set_quality(q: String) -> void:
	quality = q if q in ["best", "ultra", "maximum"] else "normal"

const Textures := preload("res://addons/skins/textures.gd")

const IDS := ["spear", "hammer", "net", "crossbow", "bomb", "wand", "scimitar", "axe", "pickaxe"]

const DARK := Color(0.18, 0.18, 0.22)
const LEATHER := Color(0.36, 0.24, 0.15)
const STEEL := Color(0.62, 0.65, 0.7)
const WOOD := Color(0.5, 0.36, 0.2)
const ROPE := Color(0.72, 0.58, 0.38)

## A part: [shape, size, position, colour, texture], plus an
## optional flags dictionary ("glow", "rot" degrees). Colour is a
## Color, or null for the accent colour passed to build().
const PARTS := {
	"dagger": [
		["capsule", Vector2(0.06, 0.28), Vector3(0, 0.02, 0), LEATHER, "cloth"],
		["box", Vector3(0.2, 0.05, 0.08), Vector3(0, 0.18, 0), STEEL, "metal"],
		["cone", Vector2(0.09, 0.42), Vector3(0, 0.42, 0), STEEL, "metal"],
	],
	"stone_dagger": [
		["capsule", Vector2(0.06, 0.28), Vector3(0, 0.02, 0), WOOD, "plank"],
		["box", Vector3(0.2, 0.05, 0.08), Vector3(0, 0.18, 0), WOOD, "plank"],
		["cone", Vector2(0.1, 0.4), Vector3(0, 0.4, 0), Color(0.45, 0.45, 0.48), "metal"],
	],
	"iron_dagger": [
		["capsule", Vector2(0.06, 0.28), Vector3(0, 0.02, 0), LEATHER, "cloth"],
		["box", Vector3(0.22, 0.05, 0.08), Vector3(0, 0.18, 0), STEEL, "metal"],
		["cone", Vector2(0.09, 0.46), Vector3(0, 0.44, 0), STEEL, "metal"],
	],
	"mithril_double_daggers": [
		["capsule", Vector2(0.06, 0.28), Vector3(0, 0.02, 0), LEATHER, "cloth"],
		["box", Vector3(0.24, 0.05, 0.08), Vector3(0, 0.18, 0), Color(0.75, 0.85, 1.0), "metal"],
		["cone", Vector2(0.09, 0.5), Vector3(0, 0.46, 0), Color(0.75, 0.85, 1.0), "metal"],
		["cone", Vector2(0.07, 0.34), Vector3(0.12, 0.34, 0), Color(0.75, 0.85, 1.0), "metal", {"rot": Vector3(0, 0, -18)}],
	],
	"axe": [
		["capsule", Vector2(0.08, 0.95), Vector3(0, 0.12, 0), WOOD, "plank"],
		["box", Vector3(0.1, 0.42, 0.34), Vector3(0, 0.52, -0.14), STEEL, "metal"],
		["box", Vector3(0.08, 0.3, 0.12), Vector3(0, 0.52, 0.1), DARK, "metal"],
		["disc", Vector2(0.13, 0.14), Vector3(0, -0.3, 0), LEATHER, "cloth"],
	],
	"pickaxe": [
		["capsule", Vector2(0.08, 0.95), Vector3(0, 0.12, 0), WOOD, "plank"],
		["box", Vector3(0.09, 0.16, 0.62), Vector3(0, 0.56, 0), STEEL, "metal"],
		["cone", Vector2(0.13, 0.3), Vector3(0, 0.48, -0.4), STEEL, "metal", {"rot": Vector3(115, 0, 0)}],
		["cone", Vector2(0.13, 0.3), Vector3(0, 0.48, 0.4), STEEL, "metal", {"rot": Vector3(-115, 0, 0)}],
		["disc", Vector2(0.13, 0.14), Vector3(0, -0.3, 0), LEATHER, "cloth"],
	],
	"spear": [
		["capsule", Vector2(0.07, 1.9), Vector3(0, 0.25, 0), WOOD, "plank", {"rot": Vector3(90, 0, 0)}],
		["cone", Vector2(0.16, 0.42), Vector3(0, 0.25, -1.12), STEEL, "metal", {"rot": Vector3(-90, 0, 0)}],
		["disc", Vector2(0.13, 0.12), Vector3(0, 0.25, -0.88), null, "metal", {"rot": Vector3(90, 0, 0)}],
		["disc", Vector2(0.1, 0.1), Vector3(0, 0.25, 0.72), DARK, "metal", {"rot": Vector3(90, 0, 0)}],
	],
	"hammer": [
		["capsule", Vector2(0.08, 0.85), Vector3(0, 0.1, 0), WOOD, "plank"],
		["box", Vector3(0.52, 0.3, 0.3), Vector3(0, 0.58, 0), STEEL, "metal"],
		["disc", Vector2(0.34, 0.1), Vector3(-0.3, 0.58, 0), null, "metal", {"rot": Vector3(0, 0, 90)}],
		["disc", Vector2(0.34, 0.1), Vector3(0.3, 0.58, 0), null, "metal", {"rot": Vector3(0, 0, 90)}],
		["disc", Vector2(0.14, 0.16), Vector3(0, -0.28, 0), LEATHER, "cloth"],
	],
	## A folded throwing net, held as a bundle: rope disc, crossing
	## cords, and the weighted rim balls that make it read as a net
	## and not a hat.
	"net": [
		["disc", Vector2(0.62, 0.09), Vector3(0, 0, 0), ROPE, "thatch"],
		["box", Vector3(0.6, 0.035, 0.05), Vector3(0, 0.06, -0.15), ROPE, "thatch"],
		["box", Vector3(0.6, 0.035, 0.05), Vector3(0, 0.06, 0.15), ROPE, "thatch"],
		["box", Vector3(0.05, 0.035, 0.6), Vector3(-0.15, 0.06, 0), ROPE, "thatch"],
		["box", Vector3(0.05, 0.035, 0.6), Vector3(0.15, 0.06, 0), ROPE, "thatch"],
		["ball", Vector2(0.11, 0.11), Vector3(-0.3, -0.02, -0.3), STEEL, "metal"],
		["ball", Vector2(0.11, 0.11), Vector3(0.3, -0.02, -0.3), STEEL, "metal"],
		["ball", Vector2(0.11, 0.11), Vector3(-0.3, -0.02, 0.3), STEEL, "metal"],
		["ball", Vector2(0.11, 0.11), Vector3(0.3, -0.02, 0.3), STEEL, "metal"],
		["capsule", Vector2(0.06, 0.3), Vector3(0, 0.16, 0.1), LEATHER, "cloth", {"rot": Vector3(24, 0, 0)}],
	],
	"crossbow": [
		["box", Vector3(0.14, 0.16, 0.85), Vector3(0, 0, -0.1), WOOD, "plank"],
		["box", Vector3(0.62, 0.07, 0.1), Vector3(-0.36, 0.06, -0.48), LEATHER, "plank", {"rot": Vector3(0, -24, 0)}],
		["box", Vector3(0.62, 0.07, 0.1), Vector3(0.36, 0.06, -0.48), LEATHER, "plank", {"rot": Vector3(0, 24, 0)}],
		["box", Vector3(0.58, 0.025, 0.025), Vector3(-0.3, 0.06, -0.34), ROPE, "thatch", {"rot": Vector3(0, 38, 0)}],
		["box", Vector3(0.58, 0.025, 0.025), Vector3(0.3, 0.06, -0.34), ROPE, "thatch", {"rot": Vector3(0, -38, 0)}],
		["capsule", Vector2(0.045, 0.62), Vector3(0, 0.13, -0.28), WOOD, "plank", {"rot": Vector3(90, 0, 0)}],
		["cone", Vector2(0.09, 0.18), Vector3(0, 0.13, -0.66), STEEL, "metal", {"rot": Vector3(-90, 0, 0)}],
		["box", Vector3(0.1, 0.22, 0.12), Vector3(0, -0.16, 0.16), DARK, "metal", {"rot": Vector3(18, 0, 0)}],
	],
	"bomb": [
		["ball", Vector2(0.42, 0.42), Vector3(0, 0, 0), DARK, "metal"],
		["disc", Vector2(0.2, 0.12), Vector3(0, 0.22, 0), STEEL, "metal"],
		["capsule", Vector2(0.04, 0.22), Vector3(0.03, 0.36, 0), ROPE, "thatch", {"rot": Vector3(0, 0, -18)}],
		["capsule", Vector2(0.035, 0.18), Vector3(0.12, 0.46, 0), ROPE, "thatch", {"rot": Vector3(0, 0, -52)}],
		["ball", Vector2(0.09, 0.09), Vector3(0.2, 0.52, 0), Color(1, 0.6, 0.2), "metal", {"glow": true}],
	],
	## Heartwood shaft, gold claw setting, glowing amber orb.
	"wand": [
		["capsule", Vector2(0.06, 0.62), Vector3(0, 0.22, 0), Color(0.85, 0.58, 0.2), "plank", {"rot": Vector3(14, 0, 0)}],
		["disc", Vector2(0.13, 0.1), Vector3(0, -0.06, 0.04), LEATHER, "cloth"],
		["ball", Vector2(0.17, 0.17), Vector3(0, 0.6, -0.08), Color(1.0, 0.76, 0.18), "metal", {"glow": true}],
		["cone", Vector2(0.07, 0.2), Vector3(-0.09, 0.52, -0.08), Color(1.0, 0.76, 0.18), "metal", {"rot": Vector3(0, 0, 32)}],
		["cone", Vector2(0.07, 0.2), Vector3(0.09, 0.52, -0.08), Color(1.0, 0.76, 0.18), "metal", {"rot": Vector3(0, 0, -32)}],
	],
	## Curved blade from angled segments, heartwood grip, gold guard.
	"scimitar": [
		["capsule", Vector2(0.07, 0.3), Vector3(0, 0, 0), Color(0.85, 0.58, 0.2), "plank"],
		["box", Vector3(0.3, 0.06, 0.1), Vector3(0, 0.18, 0), Color(1.0, 0.76, 0.18), "metal"],
		["box", Vector3(0.05, 0.42, 0.13), Vector3(0, 0.42, 0), STEEL, "metal"],
		["box", Vector3(0.05, 0.4, 0.13), Vector3(0.07, 0.78, 0), STEEL, "metal", {"rot": Vector3(0, 0, -18)}],
		["cone", Vector2(0.13, 0.34), Vector3(0.2, 1.08, 0), STEEL, "metal", {"rot": Vector3(0, 0, -38)}],
		["ball", Vector2(0.1, 0.1), Vector3(0, -0.18, 0), Color(1.0, 0.76, 0.18), "metal"],
	],
}

const BEST_EXTRA := {
	"axe": [["disc", Vector2(0.12, 0.2), Vector3(0, -0.05, 0), LEATHER, "cloth"], ["box", Vector3(0.11, 0.1, 0.2), Vector3(0, 0.52, -0.28), null, "metal"]],
	"pickaxe": [["disc", Vector2(0.12, 0.2), Vector3(0, -0.05, 0), LEATHER, "cloth"], ["box", Vector3(0.1, 0.12, 0.14), Vector3(0, 0.56, 0), null, "metal"]],
	"spear": [
		["disc", Vector2(0.11, 0.3), Vector3(0, 0.25, -0.2), LEATHER, "cloth", {"rot": Vector3(90, 0, 0)}],
		["box", Vector3(0.05, 0.3, 0.16), Vector3(0, 0.02, -0.82), null, "cloth"],
		["box", Vector3(0.05, 0.3, 0.16), Vector3(0, 0.48, -0.82), null, "cloth"],
	],
	"hammer": [
		["disc", Vector2(0.16, 0.34), Vector3(0, 0.3, 0), LEATHER, "cloth"],
		["box", Vector3(0.56, 0.08, 0.34), Vector3(0, 0.76, 0), null, "metal"],
		["ball", Vector2(0.1, 0.1), Vector3(0, -0.4, 0), STEEL, "metal"],
	],
	"net": [
		["ball", Vector2(0.11, 0.11), Vector3(0, -0.02, -0.34), STEEL, "metal"],
		["ball", Vector2(0.11, 0.11), Vector3(0, -0.02, 0.34), STEEL, "metal"],
		["ball", Vector2(0.11, 0.11), Vector3(-0.34, -0.02, 0), STEEL, "metal"],
		["ball", Vector2(0.11, 0.11), Vector3(0.34, -0.02, 0), STEEL, "metal"],
		["box", Vector3(0.6, 0.035, 0.05), Vector3(0, 0.06, 0), ROPE, "thatch"],
		["box", Vector3(0.05, 0.035, 0.6), Vector3(0, 0.06, 0), ROPE, "thatch"],
	],
	"crossbow": [
		["box", Vector3(0.16, 0.06, 0.3), Vector3(0, 0.11, 0.18), null, "metal"],
		["disc", Vector2(0.12, 0.06), Vector3(-0.62, 0.06, -0.6), STEEL, "metal", {"rot": Vector3(90, 0, 0)}],
		["disc", Vector2(0.12, 0.06), Vector3(0.62, 0.06, -0.6), STEEL, "metal", {"rot": Vector3(90, 0, 0)}],
		["box", Vector3(0.04, 0.12, 0.16), Vector3(0, 0.2, 0.02), null, "cloth"],
	],
	"bomb": [
		["disc", Vector2(0.45, 0.1), Vector3(0, 0, 0), null, "metal"],
		["ball", Vector2(0.07, 0.07), Vector3(-0.14, 0.14, -0.16), STEEL, "metal"],
		["ball", Vector2(0.07, 0.07), Vector3(0.14, 0.14, -0.16), STEEL, "metal"],
		["ball", Vector2(0.07, 0.07), Vector3(0, -0.16, -0.18), STEEL, "metal"],
	],
	"wand": [
		["disc", Vector2(0.11, 0.08), Vector3(0, 0.18, -0.02), Color(1.0, 0.76, 0.18), "metal"],
		["disc", Vector2(0.11, 0.08), Vector3(0, 0.38, -0.06), Color(1.0, 0.76, 0.18), "metal"],
		["ball", Vector2(0.07, 0.07), Vector3(0, 0.74, -0.08), Color(1.0, 0.85, 0.4), "metal", {"glow": true}],
		["box", Vector3(0.05, 0.22, 0.08), Vector3(0.1, -0.14, 0.06), LEATHER, "cloth", {"rot": Vector3(0, 0, -14)}],
	],
	"scimitar": [
		["disc", Vector2(0.11, 0.1), Vector3(0, 0.08, 0), LEATHER, "cloth"],
		["disc", Vector2(0.11, 0.1), Vector3(0, -0.08, 0), LEATHER, "cloth"],
		["box", Vector3(0.02, 0.4, 0.05), Vector3(0.03, 0.42, 0), null, "metal"],
		["box", Vector3(0.02, 0.38, 0.05), Vector3(0.1, 0.78, 0), null, "metal", {"rot": Vector3(0, 0, -18)}],
	],
}


## Ultra detail over best. Budget: 16 parts a weapon. The net's
## best figure already sits at 16, so its ultra layer is empty by
## budget, not by oversight.
const ULTRA_EXTRA := {
	"spear": [
		["disc", Vector2(0.1, 0.22), Vector3(0, 0.25, 0.3), LEATHER, "cloth", {"rot": Vector3(90, 0, 0)}],
		["disc", Vector2(0.1, 0.22), Vector3(0, 0.25, -0.55), null, "cloth", {"rot": Vector3(90, 0, 0)}],
		["box", Vector3(0.04, 0.34, 0.2), Vector3(0, 0.25, -1.05), STEEL, "metal"],
		["ball", Vector2(0.09, 0.09), Vector3(0, 0.25, 0.82), null, "metal"],
	],
	"hammer": [
		["disc", Vector2(0.15, 0.2), Vector3(0, 0.02, 0), LEATHER, "cloth"],
		["disc", Vector2(0.15, 0.2), Vector3(0, -0.18, 0), null, "cloth"],
		["box", Vector3(0.54, 0.07, 0.32), Vector3(0, 0.44, 0), DARK, "metal"],
		["ball", Vector2(0.08, 0.08), Vector3(-0.18, 0.58, -0.16), STEEL, "metal"],
		["ball", Vector2(0.08, 0.08), Vector3(0.18, 0.58, -0.16), STEEL, "metal"],
	],
	"net": [],
	"crossbow": [
		["box", Vector3(0.5, 0.03, 0.03), Vector3(-0.26, 0.06, -0.28), ROPE, "thatch", {"rot": Vector3(0, 38, 0)}],
		["box", Vector3(0.5, 0.03, 0.03), Vector3(0.26, 0.06, -0.28), ROPE, "thatch", {"rot": Vector3(0, -38, 0)}],
		["box", Vector3(0.04, 0.14, 0.18), Vector3(0, 0.22, -0.02), null, "cloth"],
		["box", Vector3(0.18, 0.05, 0.5), Vector3(0, -0.1, -0.2), LEATHER, "plank"],
	],
	"bomb": [
		["disc", Vector2(0.44, 0.08), Vector3(0, 0.14, 0), DARK, "metal"],
		["disc", Vector2(0.44, 0.08), Vector3(0, -0.14, 0), DARK, "metal"],
		["ball", Vector2(0.06, 0.06), Vector3(0.24, 0.58, 0), Color(1, 0.75, 0.3), "metal", {"glow": true}],
		["ball", Vector2(0.05, 0.05), Vector3(0.14, 0.62, 0.06), Color(1, 0.6, 0.2), "metal", {"glow": true}],
		["box", Vector3(0.16, 0.12, 0.04), Vector3(0, 0.02, -0.21), null, "cloth"],
	],
	"wand": [
		["ball", Vector2(0.06, 0.06), Vector3(-0.16, 0.66, -0.08), Color(1.0, 0.85, 0.4), "metal", {"glow": true}],
		["ball", Vector2(0.06, 0.06), Vector3(0.16, 0.66, -0.08), Color(1.0, 0.85, 0.4), "metal", {"glow": true}],
		["cone", Vector2(0.06, 0.18), Vector3(0, 0.52, -0.2), Color(1.0, 0.76, 0.18), "metal", {"rot": Vector3(-32, 0, 0)}],
		["disc", Vector2(0.14, 0.06), Vector3(0, -0.16, 0.05), Color(1.0, 0.76, 0.18), "metal"],
	],
	"scimitar": [
		["ball", Vector2(0.07, 0.07), Vector3(-0.16, 0.18, 0), Color(1.0, 0.76, 0.18), "metal"],
		["ball", Vector2(0.07, 0.07), Vector3(0.16, 0.18, 0), Color(1.0, 0.76, 0.18), "metal"],
		["box", Vector3(0.02, 0.3, 0.04), Vector3(0.16, 1.0, 0), null, "metal", {"rot": Vector3(0, 0, -38)}],
		["disc", Vector2(0.12, 0.08), Vector3(0, -0.18, 0), LEATHER, "cloth"],
	],
}

static func parts_ultra(id: String) -> Array:
	return parts_best(id) + ULTRA_EXTRA.get(id, [])

## Maximum detail over ultra. Budget 20 parts a weapon; the
## net finally gets its layer under the raised cap.
const MAXIMUM_EXTRA := {
	"spear": [
		["disc", Vector2(0.09, 0.18), Vector3(0, 0.25, 0.08), null, "cloth", {"rot": Vector3(90, 0, 0)}],
		["disc", Vector2(0.09, 0.18), Vector3(0, 0.25, -0.3), LEATHER, "cloth", {"rot": Vector3(90, 0, 0)}],
		["ball", Vector2(0.07, 0.07), Vector3(0, 0.38, -0.82), null, "metal"],
		["box", Vector3(0.03, 0.26, 0.14), Vector3(0, 0.25, -1.18), STEEL, "metal"],
	],
	"hammer": [
		["disc", Vector2(0.14, 0.18), Vector3(0, -0.32, 0), LEATHER, "cloth"],
		["box", Vector3(0.5, 0.06, 0.3), Vector3(0, 0.62, 0), null, "metal"],
		["ball", Vector2(0.07, 0.07), Vector3(-0.24, 0.58, 0.16), STEEL, "metal"],
		["ball", Vector2(0.07, 0.07), Vector3(0.24, 0.58, 0.16), STEEL, "metal"],
	],
	"net": [
		["box", Vector3(0.44, 0.03, 0.04), Vector3(0, 0.1, 0), ROPE, "thatch", {"rot": Vector3(0, 45, 0)}],
		["box", Vector3(0.44, 0.03, 0.04), Vector3(0, 0.1, 0), ROPE, "thatch", {"rot": Vector3(0, -45, 0)}],
		["ball", Vector2(0.08, 0.08), Vector3(0.24, 0.02, 0.24), STEEL, "metal"],
		["ball", Vector2(0.08, 0.08), Vector3(-0.24, 0.02, -0.24), STEEL, "metal"],
	],
	"crossbow": [
		["box", Vector3(0.04, 0.1, 0.3), Vector3(0, 0.16, -0.3), STEEL, "metal"],
		["ball", Vector2(0.06, 0.06), Vector3(-0.4, 0.1, -0.55), null, "metal"],
		["ball", Vector2(0.06, 0.06), Vector3(0.4, 0.1, -0.55), null, "metal"],
		["disc", Vector2(0.1, 0.06), Vector3(0, -0.16, 0.14), LEATHER, "cloth"],
	],
	"bomb": [
		["disc", Vector2(0.42, 0.07), Vector3(0, 0.22, 0), null, "metal"],
		["ball", Vector2(0.05, 0.05), Vector3(0.32, 0.52, 0.04), Color(1, 0.75, 0.3), "metal", {"glow": true}],
		["ball", Vector2(0.06, 0.06), Vector3(-0.2, -0.1, -0.16), STEEL, "metal"],
		["ball", Vector2(0.06, 0.06), Vector3(0.2, -0.1, -0.16), STEEL, "metal"],
	],
	"wand": [
		["ball", Vector2(0.05, 0.05), Vector3(0, 0.9, -0.08), Color(1.0, 0.85, 0.4), "metal", {"glow": true}],
		["disc", Vector2(0.12, 0.06), Vector3(0, 0.02, 0.02), Color(1.0, 0.76, 0.18), "metal"],
		["cone", Vector2(0.05, 0.16), Vector3(-0.12, 0.56, -0.14), Color(1.0, 0.76, 0.18), "metal", {"rot": Vector3(-24, 0, 24)}],
		["cone", Vector2(0.05, 0.16), Vector3(0.12, 0.56, -0.14), Color(1.0, 0.76, 0.18), "metal", {"rot": Vector3(-24, 0, -24)}],
	],
	"scimitar": [
		["box", Vector3(0.02, 0.24, 0.04), Vector3(0.24, 1.12, 0), null, "metal", {"rot": Vector3(0, 0, -56)}],
		["ball", Vector2(0.06, 0.06), Vector3(0, -0.28, 0), Color(1.0, 0.76, 0.18), "metal"],
		["disc", Vector2(0.11, 0.07), Vector3(0, 0.0, 0), null, "cloth"],
		["box", Vector3(0.02, 0.3, 0.03), Vector3(0.06, 0.6, 0.03), STEEL, "metal", {"rot": Vector3(0, 0, -10)}],
	],
}

static func parts_maximum(id: String) -> Array:
	return parts_ultra(id) + MAXIMUM_EXTRA.get(id, [])

static var _meshes := {}
static var _glow_materials := {}

static func parts(id: String) -> Array:
	return PARTS.get(id, [])

static func parts_best(id: String) -> Array:
	return parts(id) + BEST_EXTRA.get(id, [])

## Build the weapon at the origin, grip at zero. Unknown ids build
## an empty node, never a crash. Accent colour tints the null
## slots, so a team's spear wraps match the team.
static func build(id: String, accent: Color = STEEL) -> Node3D:
	var root := Node3D.new()
	root.name = "Weapon_" + id
	for part in (parts_maximum(id) if quality == "maximum" else parts_ultra(id) if quality == "ultra" else parts_best(id) if quality == "best" else parts(id)):
		var node := MeshInstance3D.new()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.mesh = _mesh(part[0], part[1])
		node.position = part[2]
		var tint: Color = accent if part[3] == null else part[3]
		var flags: Dictionary = part[5] if part.size() > 5 else {}
		if flags.get("glow", false):
			node.material_override = _glow_material(part[4], tint)
		else:
			node.material_override = Textures.material(part[4], tint, 2.0, false)
		if flags.has("rot"):
			node.rotation_degrees = flags["rot"]
		root.add_child(node)
	return root

## Hang a weapon under an arm joint at hand height. The joint
## turns at the shoulder; the hand sits about 0.62 below it on a
## human rig, slightly forward.
static func attach(joint: Node3D, id: String, accent: Color = STEEL) -> Node3D:
	var weapon := build(id, accent)
	weapon.position = Vector3(0, -0.62, -0.08)
	joint.add_child(weapon)
	return weapon

static func _glow_material(kind: String, tint: Color) -> StandardMaterial3D:
	var key := kind + "_" + tint.to_html()
	if _glow_materials.has(key):
		return _glow_materials[key]
	var mat: StandardMaterial3D = Textures.material(kind, tint, 2.0, false).duplicate()
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 2.0
	_glow_materials[key] = mat
	return mat

static func _mesh(shape: String, size: Variant) -> Mesh:
	var key := shape + "_" + str(size)
	if _meshes.has(key):
		return _meshes[key]
	var mesh: Mesh
	match shape:
		"box":
			var box := BoxMesh.new()
			box.size = size
			mesh = box
		"ball":
			var ball := SphereMesh.new()
			ball.radius = size.x * 0.5
			ball.height = size.y
			ball.radial_segments = 12
			ball.rings = 6
			mesh = ball
		"cone", "disc":
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.0 if shape == "cone" else size.x * 0.5
			cyl.bottom_radius = size.x * 0.5
			cyl.height = size.y
			cyl.radial_segments = 12
			mesh = cyl
		_:
			var capsule := CapsuleMesh.new()
			capsule.radius = size.x * 0.5
			capsule.height = size.y
			capsule.radial_segments = 12
			capsule.rings = 4
			mesh = capsule
	_meshes[key] = mesh
	return mesh

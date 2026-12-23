extends RefCounted
## Body skins from primitive shapes, chosen by abilities id. Visual
## only: collision is untouched. The body colour is passed in, so team
## colours carry through. Feet at y -0.8, front is -z.
##
## Three quality tiers. "normal" and "best" are frozen:
## parts(id) and parts_best(id) always return them, byte for byte.
## "ultra" layers a third detail pass on top of best
## (parts_ultra(id)), for devices that can afford it. The tier is
## a module static, read at apply() time; flipping it does not
## rebuild bodies that already exist, new spawns pick it up.

static var quality := "normal"

static func set_quality(q: String) -> void:
	quality = q if q in ["best", "ultra", "maximum"] else "normal"

const Textures := preload("res://addons/skins/textures.gd")

## Where each joint turns. A part with a sixth element hangs from it.
const JOINTS := {
	"ArmL": Vector3(-0.35, 0.34, 0), "ArmR": Vector3(0.35, 0.34, 0),
	"LegL": Vector3(-0.15, -0.26, 0), "LegR": Vector3(0.15, -0.26, 0),
	"LegFL": Vector3(-0.25, -0.36, -0.18), "LegFR": Vector3(0.25, -0.36, -0.18),
	"LegBL": Vector3(-0.25, -0.36, 0.32), "LegBR": Vector3(0.25, -0.36, 0.32),
	"Head": Vector3(0, 0.4, 0),
}

const DARK := Color(0.18, 0.18, 0.22)
const LEATHER := Color(0.36, 0.24, 0.15)
const STEEL := Color(0.62, 0.65, 0.7)
const ROPE := Color(0.72, 0.58, 0.38)
const CREAM := Color(0.94, 0.9, 0.82)
const PINK := Color(0.95, 0.6, 0.65)

## Per-body variety palettes. The variant picks one of each.
const SKIN_TONES := [
	Color(0.98, 0.8, 0.64), Color(0.87, 0.68, 0.53),
	Color(0.76, 0.55, 0.4), Color(0.62, 0.42, 0.29),
	Color(0.47, 0.31, 0.21), Color(0.34, 0.22, 0.15),
]
const HAIR_COLOURS := [
	Color(0.12, 0.1, 0.09), Color(0.35, 0.22, 0.13),
	Color(0.55, 0.4, 0.22), Color(0.82, 0.66, 0.38),
	Color(0.62, 0.28, 0.14), Color(0.62, 0.62, 0.64),
	Color(0.9, 0.9, 0.88),
]

## A part: [shape, size, position, colour, texture], plus two optional
## elements: a joint name (or null) and a flags dictionary. Flags:
## "glow" makes the part emissive in its colour, "rot" is a Vector3 of
## rotation degrees. Colour is a Color, or a token: null is the body
## colour, "trim" is the body colour brightened, "shade" darkened,
## "skin" and "hair" come from the variant palettes. Sizes: box xyz;
## ball, capsule and disc (width, height); cone (width, height), point
## up. Disc is a flat cylinder, axis up before rotation.
const CORE := [
	["box", Vector3(0.19, 0.55, 0.23), Vector3(-0.15, -0.52, 0), DARK, "cloth", "LegL"],
	["box", Vector3(0.19, 0.55, 0.23), Vector3(0.15, -0.52, 0), DARK, "cloth", "LegR"],
	["capsule", Vector2(0.56, 0.78), Vector3(0, 0.07, 0), null, "cloth"],
	["disc", Vector2(0.6, 0.1), Vector3(0, -0.17, 0), LEATHER, "cloth"],
	["box", Vector3(0.14, 0.6, 0.17), Vector3(-0.36, 0.05, 0), null, "cloth", "ArmL"],
	["box", Vector3(0.14, 0.6, 0.17), Vector3(0.36, 0.05, 0), null, "cloth", "ArmR"],
]
## The grunt core: wider torso, thicker arms and legs.
const CORE_HEAVY := [
	["box", Vector3(0.22, 0.55, 0.25), Vector3(-0.15, -0.52, 0), DARK, "cloth", "LegL"],
	["box", Vector3(0.22, 0.55, 0.25), Vector3(0.15, -0.52, 0), DARK, "cloth", "LegR"],
	["capsule", Vector2(0.64, 0.8), Vector3(0, 0.07, 0), null, "cloth"],
	["disc", Vector2(0.66, 0.11), Vector3(0, -0.17, 0), DARK, "metal"],
	["box", Vector3(0.18, 0.62, 0.2), Vector3(-0.38, 0.04, 0), null, "cloth", "ArmL"],
	["box", Vector3(0.18, 0.62, 0.2), Vector3(0.38, 0.04, 0), null, "cloth", "ArmR"],
]
## Head and eyes. Eyes sit proud of the face so they read at distance.
const HEAD := [
	["ball", Vector2(0.4, 0.4), Vector3(0, 0.63, 0), "skin", "cloth", "Head"],
	["box", Vector3(0.055, 0.07, 0.04), Vector3(-0.085, 0.66, -0.185), DARK, "metal", "Head"],
	["box", Vector3(0.055, 0.07, 0.04), Vector3(0.085, 0.66, -0.185), DARK, "metal", "Head"],
]
const HAIR := [
	["ball", Vector2(0.44, 0.3), Vector3(0, 0.7, 0.035), "hair", "fur", "Head"],
]

const BODIES := {
	## Rabbit, sized up toward its full-height hitbox: tall ears reach
	## near y 0.75 where the old body topped out around the waist.
	"critter": [
		["ball", Vector2(0.72, 0.62), Vector3(0, -0.42, 0.1), null, "fur"],
		["ball", Vector2(0.5, 0.5), Vector3(0, -0.48, -0.08), CREAM, "fur"],
		["ball", Vector2(0.34, 0.4), Vector3(-0.3, -0.55, 0.22), null, "fur"],
		["ball", Vector2(0.34, 0.4), Vector3(0.3, -0.55, 0.22), null, "fur"],
		["ball", Vector2(0.44, 0.42), Vector3(0, -0.02, -0.3), null, "fur"],
		["capsule", Vector2(0.13, 0.62), Vector3(-0.11, 0.42, -0.26), null, "fur", null, {"rot": Vector3(0, 0, 8)}],
		["capsule", Vector2(0.13, 0.62), Vector3(0.11, 0.42, -0.26), null, "fur", null, {"rot": Vector3(0, 0, -8)}],
		["capsule", Vector2(0.06, 0.44), Vector3(-0.125, 0.42, -0.315), PINK, "fur", null, {"rot": Vector3(0, 0, 8)}],
		["capsule", Vector2(0.06, 0.44), Vector3(0.125, 0.42, -0.315), PINK, "fur", null, {"rot": Vector3(0, 0, -8)}],
		["ball", Vector2(0.07, 0.07), Vector3(-0.13, 0.04, -0.47), DARK, "metal"],
		["ball", Vector2(0.07, 0.07), Vector3(0.13, 0.04, -0.47), DARK, "metal"],
		["ball", Vector2(0.08, 0.08), Vector3(0, -0.08, -0.52), PINK, "fur"],
		["box", Vector3(0.07, 0.09, 0.03), Vector3(0, -0.17, -0.5), Color.WHITE, "fur"],
		["ball", Vector2(0.26, 0.26), Vector3(0, -0.42, 0.48), Color.WHITE, "fur"],
		["box", Vector3(0.16, 0.09, 0.34), Vector3(-0.18, -0.755, -0.18), "shade", "fur"],
		["box", Vector3(0.16, 0.09, 0.34), Vector3(0.18, -0.755, -0.18), "shade", "fur"],
	],
	"beast": [
		["ball", Vector2(0.95, 0.85), Vector3(0, -0.18, 0.12), null, "fur"],
		["ball", Vector2(0.62, 0.55), Vector3(0, 0.18, -0.12), null, "fur"],
		["ball", Vector2(0.54, 0.5), Vector3(0, 0.1, -0.42), null, "fur"],
		["ball", Vector2(0.34, 0.28), Vector3(0, -0.02, -0.66), "shade", "fur"],
		["box", Vector3(0.16, 0.1, 0.08), Vector3(0, 0.06, -0.8), DARK, "fur"],
		["ball", Vector2(0.18, 0.18), Vector3(-0.2, 0.38, -0.38), null, "fur"],
		["ball", Vector2(0.18, 0.18), Vector3(0.2, 0.38, -0.38), null, "fur"],
		["ball", Vector2(0.07, 0.07), Vector3(-0.14, 0.2, -0.64), DARK, "metal"],
		["ball", Vector2(0.07, 0.07), Vector3(0.14, 0.2, -0.64), DARK, "metal"],
		["ball", Vector2(0.22, 0.22), Vector3(0, -0.28, 0.58), null, "fur"],
		["box", Vector3(0.26, 0.5, 0.28), Vector3(-0.25, -0.55, -0.18), null, "fur", "LegFL"],
		["box", Vector3(0.26, 0.5, 0.28), Vector3(0.25, -0.55, -0.18), null, "fur", "LegFR"],
		["box", Vector3(0.26, 0.5, 0.28), Vector3(-0.25, -0.55, 0.32), null, "fur", "LegBL"],
		["box", Vector3(0.26, 0.5, 0.28), Vector3(0.25, -0.55, 0.32), null, "fur", "LegBR"],
		["box", Vector3(0.28, 0.1, 0.36), Vector3(-0.25, -0.75, -0.26), "shade", "fur", "LegFL"],
		["box", Vector3(0.28, 0.1, 0.36), Vector3(0.25, -0.75, -0.26), "shade", "fur", "LegFR"],
	],
	## Stag (round eighty-seven): own deer silhouette, long
	## neck, splayed ears, branching antlers high over the
	## head. Feet at y -0.8 like every body, front -z.
	"stag": [
		["capsule", Vector2(0.62, 1.05), Vector3(0, -0.02, 0.08), null, "fur", null, {"rot": Vector3(90, 0, 0)}],
		["ball", Vector2(0.56, 0.58), Vector3(0, 0.04, 0.38), null, "fur"],
		["capsule", Vector2(0.3, 0.62), Vector3(0, 0.32, -0.48), null, "fur", null, {"rot": Vector3(-35, 0, 0)}],
		["ball", Vector2(0.34, 0.36), Vector3(0, 0.58, -0.62), null, "fur"],
		["box", Vector3(0.2, 0.18, 0.34), Vector3(0, 0.5, -0.82), "shade", "fur"],
		["box", Vector3(0.14, 0.1, 0.08), Vector3(0, 0.54, -0.98), DARK, "fur"],
		["ball", Vector2(0.07, 0.07), Vector3(-0.14, 0.64, -0.74), DARK, "metal"],
		["ball", Vector2(0.07, 0.07), Vector3(0.14, 0.64, -0.74), DARK, "metal"],
		["capsule", Vector2(0.1, 0.3), Vector3(-0.24, 0.66, -0.55), null, "fur", null, {"rot": Vector3(0, 0, 55)}],
		["capsule", Vector2(0.1, 0.3), Vector3(0.24, 0.66, -0.55), null, "fur", null, {"rot": Vector3(0, 0, -55)}],
		["capsule", Vector2(0.1, 0.72), Vector3(-0.17, 1.02, -0.5), Color(0.85, 0.74, 0.55), "fur", null, {"rot": Vector3(14, 0, 26)}],
		["capsule", Vector2(0.1, 0.72), Vector3(0.17, 1.02, -0.5), Color(0.85, 0.74, 0.55), "fur", null, {"rot": Vector3(14, 0, -26)}],
		["cone", Vector2(0.05, 0.28), Vector3(-0.13, 0.86, -0.66), Color(0.85, 0.74, 0.55), "fur", null, {"rot": Vector3(-48, 0, 10)}],
		["cone", Vector2(0.05, 0.28), Vector3(0.13, 0.86, -0.66), Color(0.85, 0.74, 0.55), "fur", null, {"rot": Vector3(-48, 0, -10)}],
		["cone", Vector2(0.085, 0.36), Vector3(-0.3, 1.08, -0.58), Color(0.85, 0.74, 0.55), "fur", null, {"rot": Vector3(-12, 0, 16)}],
		["cone", Vector2(0.085, 0.36), Vector3(0.3, 1.08, -0.58), Color(0.85, 0.74, 0.55), "fur", null, {"rot": Vector3(-12, 0, -16)}],
		["cone", Vector2(0.075, 0.32), Vector3(-0.34, 1.3, -0.4), Color(0.85, 0.74, 0.55), "fur", null, {"rot": Vector3(10, 0, 38)}],
		["cone", Vector2(0.075, 0.32), Vector3(0.34, 1.3, -0.4), Color(0.85, 0.74, 0.55), "fur", null, {"rot": Vector3(10, 0, -38)}],
		["box", Vector3(0.13, 0.62, 0.16), Vector3(-0.2, -0.52, -0.3), null, "fur", "LegFL"],
		["box", Vector3(0.13, 0.62, 0.16), Vector3(0.2, -0.52, -0.3), null, "fur", "LegFR"],
		["box", Vector3(0.13, 0.62, 0.16), Vector3(-0.2, -0.52, 0.38), null, "fur", "LegBL"],
		["box", Vector3(0.13, 0.62, 0.16), Vector3(0.2, -0.52, 0.38), null, "fur", "LegBR"],
		["box", Vector3(0.15, 0.09, 0.2), Vector3(-0.2, -0.78, -0.32), DARK, "fur", "LegFL"],
		["box", Vector3(0.15, 0.09, 0.2), Vector3(0.2, -0.78, -0.32), DARK, "fur", "LegFR"],
		["box", Vector3(0.15, 0.09, 0.2), Vector3(-0.2, -0.78, 0.36), DARK, "fur", "LegBL"],
		["box", Vector3(0.15, 0.09, 0.2), Vector3(0.2, -0.78, 0.36), DARK, "fur", "LegBR"],
		["cone", Vector2(0.14, 0.34), Vector3(0, 0.08, 0.66), CREAM, "fur", null, {"rot": Vector3(155, 0, 0)}],
	],
	## Fawn: small deer, long neck, splayed ears (never
	## rabbit-tall), cream spots down both flanks.
	"fawn": [
		["capsule", Vector2(0.52, 0.85), Vector3(0, -0.18, 0.05), null, "fur", null, {"rot": Vector3(90, 0, 0)}],
		["capsule", Vector2(0.24, 0.5), Vector3(0, 0.08, -0.4), null, "fur", null, {"rot": Vector3(-35, 0, 0)}],
		["ball", Vector2(0.32, 0.34), Vector3(0, 0.3, -0.56), null, "fur"],
		["box", Vector3(0.18, 0.16, 0.28), Vector3(0, 0.24, -0.74), CREAM, "fur"],
		["box", Vector3(0.12, 0.09, 0.07), Vector3(0, 0.28, -0.88), DARK, "fur"],
		["ball", Vector2(0.09, 0.09), Vector3(-0.13, 0.36, -0.68), DARK, "metal"],
		["ball", Vector2(0.09, 0.09), Vector3(0.13, 0.36, -0.68), DARK, "metal"],
		["capsule", Vector2(0.1, 0.34), Vector3(-0.26, 0.36, -0.48), null, "fur", null, {"rot": Vector3(0, 0, 65)}],
		["capsule", Vector2(0.1, 0.34), Vector3(0.26, 0.36, -0.48), null, "fur", null, {"rot": Vector3(0, 0, -65)}],
		["ball", Vector2(0.11, 0.11), Vector3(-0.27, -0.05, -0.15), CREAM, "fur"],
		["ball", Vector2(0.11, 0.11), Vector3(0.27, -0.05, -0.15), CREAM, "fur"],
		["ball", Vector2(0.11, 0.11), Vector3(-0.28, -0.18, 0.12), CREAM, "fur"],
		["ball", Vector2(0.11, 0.11), Vector3(0.28, -0.18, 0.12), CREAM, "fur"],
		["ball", Vector2(0.11, 0.11), Vector3(-0.26, -0.02, 0.34), CREAM, "fur"],
		["ball", Vector2(0.11, 0.11), Vector3(0.26, -0.02, 0.34), CREAM, "fur"],
		["box", Vector3(0.1, 0.55, 0.13), Vector3(-0.17, -0.55, -0.26), null, "fur", "LegFL"],
		["box", Vector3(0.1, 0.55, 0.13), Vector3(0.17, -0.55, -0.26), null, "fur", "LegFR"],
		["box", Vector3(0.1, 0.55, 0.13), Vector3(-0.17, -0.55, 0.32), null, "fur", "LegBL"],
		["box", Vector3(0.1, 0.55, 0.13), Vector3(0.17, -0.55, 0.32), null, "fur", "LegBR"],
		["box", Vector3(0.12, 0.08, 0.17), Vector3(-0.17, -0.78, -0.28), DARK, "fur", "LegFL"],
		["box", Vector3(0.12, 0.08, 0.17), Vector3(0.17, -0.78, -0.28), DARK, "fur", "LegFR"],
		["box", Vector3(0.12, 0.08, 0.17), Vector3(-0.17, -0.78, 0.3), DARK, "fur", "LegBL"],
		["box", Vector3(0.12, 0.08, 0.17), Vector3(0.17, -0.78, 0.3), DARK, "fur", "LegBR"],
		["cone", Vector2(0.12, 0.28), Vector3(0, -0.02, 0.52), CREAM, "fur", null, {"rot": Vector3(155, 0, 0)}],
	],
	## Boar: low barrel body, shoulder hump, bristle ridge
	## down the spine, disc snout, cream tusks curving up.
	"boar": [
		["capsule", Vector2(0.78, 1.1), Vector3(0, -0.12, 0.1), null, "fur", null, {"rot": Vector3(90, 0, 0)}],
		["ball", Vector2(0.72, 0.66), Vector3(0, 0.02, -0.28), null, "fur"],
		["ball", Vector2(0.52, 0.5), Vector3(0, -0.08, -0.55), null, "fur"],
		["disc", Vector2(0.34, 0.22), Vector3(0, -0.14, -0.82), Color(0.55, 0.38, 0.36), "fur", null, {"rot": Vector3(90, 0, 0)}],
		["ball", Vector2(0.06, 0.06), Vector3(-0.08, -0.12, -0.93), DARK, "fur"],
		["ball", Vector2(0.06, 0.06), Vector3(0.08, -0.12, -0.93), DARK, "fur"],
		["cone", Vector2(0.09, 0.36), Vector3(-0.21, -0.16, -0.78), CREAM, "fur", null, {"rot": Vector3(-14, 0, 22)}],
		["cone", Vector2(0.09, 0.36), Vector3(0.21, -0.16, -0.78), CREAM, "fur", null, {"rot": Vector3(-14, 0, -22)}],
		["ball", Vector2(0.07, 0.07), Vector3(-0.18, 0.08, -0.72), DARK, "metal"],
		["ball", Vector2(0.07, 0.07), Vector3(0.18, 0.08, -0.72), DARK, "metal"],
		["cone", Vector2(0.16, 0.3), Vector3(-0.24, 0.24, -0.45), null, "fur", null, {"rot": Vector3(0, 0, 25)}],
		["cone", Vector2(0.16, 0.3), Vector3(0.24, 0.24, -0.45), null, "fur", null, {"rot": Vector3(0, 0, -25)}],
		["cone", Vector2(0.18, 0.32), Vector3(0, 0.34, -0.35), "shade", "fur", null, {"rot": Vector3(18, 0, 0)}],
		["cone", Vector2(0.18, 0.34), Vector3(0, 0.38, -0.05), "shade", "fur", null, {"rot": Vector3(18, 0, 0)}],
		["cone", Vector2(0.18, 0.32), Vector3(0, 0.36, 0.25), "shade", "fur", null, {"rot": Vector3(18, 0, 0)}],
		["cone", Vector2(0.16, 0.28), Vector3(0, 0.3, 0.5), "shade", "fur", null, {"rot": Vector3(18, 0, 0)}],
		["box", Vector3(0.17, 0.5, 0.2), Vector3(-0.26, -0.58, -0.3), null, "fur", "LegFL"],
		["box", Vector3(0.17, 0.5, 0.2), Vector3(0.26, -0.58, -0.3), null, "fur", "LegFR"],
		["box", Vector3(0.17, 0.5, 0.2), Vector3(-0.26, -0.58, 0.4), null, "fur", "LegBL"],
		["box", Vector3(0.17, 0.5, 0.2), Vector3(0.26, -0.58, 0.4), null, "fur", "LegBR"],
		["box", Vector3(0.19, 0.09, 0.24), Vector3(-0.26, -0.78, -0.32), DARK, "fur", "LegFL"],
		["box", Vector3(0.19, 0.09, 0.24), Vector3(0.26, -0.78, -0.32), DARK, "fur", "LegFR"],
		["box", Vector3(0.19, 0.09, 0.24), Vector3(-0.26, -0.78, 0.38), DARK, "fur", "LegBL"],
		["box", Vector3(0.19, 0.09, 0.24), Vector3(0.26, -0.78, 0.38), DARK, "fur", "LegBR"],
		["capsule", Vector2(0.06, 0.4), Vector3(0, 0.02, 0.68), null, "fur", null, {"rot": Vector3(35, 0, 0)}],
		["ball", Vector2(0.12, 0.12), Vector3(0, -0.16, 0.78), "shade", "fur"],
	],
	## Bat: wings hang on the arm joints, so limb swing reads as
	## flapping. Body rides high in the hitbox; it flies.
	"bat": [
		["ball", Vector2(0.52, 0.58), Vector3(0, 0.18, 0), null, "fur"],
		["ball", Vector2(0.38, 0.44), Vector3(0, 0.1, -0.14), "shade", "fur"],
		["ball", Vector2(0.42, 0.4), Vector3(0, 0.52, -0.08), null, "fur", "Head"],
		["cone", Vector2(0.16, 0.34), Vector3(-0.16, 0.82, -0.04), null, "fur", "Head", {"rot": Vector3(0, 0, 14)}],
		["cone", Vector2(0.16, 0.34), Vector3(0.16, 0.82, -0.04), null, "fur", "Head", {"rot": Vector3(0, 0, -14)}],
		["ball", Vector2(0.08, 0.08), Vector3(-0.11, 0.56, -0.27), Color(1, 0.35, 0.3), "metal", "Head", {"glow": true}],
		["ball", Vector2(0.08, 0.08), Vector3(0.11, 0.56, -0.27), Color(1, 0.35, 0.3), "metal", "Head", {"glow": true}],
		["ball", Vector2(0.1, 0.08), Vector3(0, 0.46, -0.3), PINK, "fur", "Head"],
		["cone", Vector2(0.05, 0.12), Vector3(-0.07, 0.36, -0.28), CREAM, "fur", "Head", {"rot": Vector3(180, 0, 0)}],
		["cone", Vector2(0.05, 0.12), Vector3(0.07, 0.36, -0.28), CREAM, "fur", "Head", {"rot": Vector3(180, 0, 0)}],
		["box", Vector3(0.85, 0.04, 0.46), Vector3(-0.66, 0.3, 0.06), "shade", "cloth", "ArmL", {"rot": Vector3(0, 18, 16)}],
		["box", Vector3(0.85, 0.04, 0.46), Vector3(0.66, 0.3, 0.06), "shade", "cloth", "ArmR", {"rot": Vector3(0, -18, -16)}],
		["box", Vector3(0.5, 0.035, 0.3), Vector3(-1.08, 0.4, 0.18), "shade", "cloth", "ArmL", {"rot": Vector3(0, 34, 26)}],
		["box", Vector3(0.5, 0.035, 0.3), Vector3(1.08, 0.4, 0.18), "shade", "cloth", "ArmR", {"rot": Vector3(0, -34, -26)}],
		["box", Vector3(0.12, 0.16, 0.12), Vector3(-0.14, -0.2, 0.05), DARK, "fur", "LegL"],
		["box", Vector3(0.12, 0.16, 0.12), Vector3(0.14, -0.2, 0.05), DARK, "fur", "LegR"],
	],
	"turret": [
		["disc", Vector2(0.96, 0.16), Vector3(0, -0.72, 0), DARK, "metal"],
		["disc", Vector2(0.76, 0.12), Vector3(0, -0.58, 0), "trim", "metal"],
		["box", Vector3(0.28, 0.1, 0.3), Vector3(-0.52, -0.74, 0), DARK, "metal"],
		["box", Vector3(0.28, 0.1, 0.3), Vector3(0.52, -0.74, 0), DARK, "metal"],
		["capsule", Vector2(0.34, 0.55), Vector3(0, -0.32, 0), DARK, "metal"],
		["box", Vector3(0.66, 0.48, 0.62), Vector3(0, 0.26, 0), null, "scale", "Head"],
		["box", Vector3(0.5, 0.14, 0.46), Vector3(0, 0.56, 0), DARK, "metal", "Head"],
		["box", Vector3(0.16, 0.16, 0.62), Vector3(0, 0.22, -0.58), DARK, "metal", "Head"],
		["disc", Vector2(0.26, 0.16), Vector3(0, 0.22, -0.92), STEEL, "metal", "Head", {"rot": Vector3(90, 0, 0)}],
		["ball", Vector2(0.16, 0.16), Vector3(0, 0.4, -0.32), "trim", "metal", "Head", {"glow": true}],
		["box", Vector3(0.22, 0.4, 0.44), Vector3(0.46, 0.18, 0.05), DARK, "metal", "Head"],
		["box", Vector3(0.24, 0.1, 0.46), Vector3(0.46, 0.3, 0.05), "trim", "metal", "Head"],
		["box", Vector3(0.4, 0.3, 0.08), Vector3(0, 0.28, 0.34), DARK, "metal", "Head"],
		["capsule", Vector2(0.05, 0.3), Vector3(-0.24, 0.72, 0.18), DARK, "metal", "Head"],
		["ball", Vector2(0.07, 0.07), Vector3(-0.24, 0.9, 0.18), "trim", "metal", "Head", {"glow": true}],
	],
}

## Best-tier detail, layered over the normal figure. Every part here
## sits proud of a normal part or fills a bare spot, so the normal
## silhouette and team colours still read underneath. Budget: normal
## plus these stays at or under 28 parts a body.
const BEST_HUMAN := [
	["ball", Vector2(0.09, 0.11), Vector3(-0.2, 0.63, 0), "skin", "cloth", "Head"],
	["ball", Vector2(0.09, 0.11), Vector3(0.2, 0.63, 0), "skin", "cloth", "Head"],
	["box", Vector3(0.06, 0.09, 0.05), Vector3(0, 0.58, -0.2), "skin", "cloth", "Head"],
	["disc", Vector2(0.42, 0.13), Vector3(0, 0.42, 0), "trim", "cloth"],
	["box", Vector3(0.15, 0.1, 0.04), Vector3(0, -0.17, -0.3), STEEL, "metal"],
	["box", Vector3(0.17, 0.28, 0.2), Vector3(-0.36, -0.12, 0), "shade", "cloth", "ArmL"],
	["box", Vector3(0.17, 0.28, 0.2), Vector3(0.36, -0.12, 0), "shade", "cloth", "ArmR"],
	["box", Vector3(0.2, 0.18, 0.06), Vector3(-0.15, -0.45, -0.13), "shade", "cloth", "LegL"],
	["box", Vector3(0.2, 0.18, 0.06), Vector3(0.15, -0.45, -0.13), "shade", "cloth", "LegR"],
]
const BEST_EXTRA := {
	"player": BEST_HUMAN + [
		["box", Vector3(0.36, 0.13, 0.09), Vector3(0, 0.76, -0.15), "hair", "fur", "Head"],
		["box", Vector3(0.44, 0.18, 0.22), Vector3(0, 0.33, 0.37), "trim", "cloth"],
		["capsule", Vector2(0.19, 0.52), Vector3(0, 0.5, 0.34), "shade", "cloth", null, {"rot": Vector3(0, 0, 90)}],
	],
	"unknown": BEST_HUMAN + [
		["box", Vector3(0.36, 0.13, 0.09), Vector3(0, 0.76, -0.15), "hair", "fur", "Head"],
	],
	"grunt": [
		["box", Vector3(0.08, 0.22, 0.44), Vector3(0, 0.94, 0.02), "trim", "cloth", "Head"],
		["disc", Vector2(0.4, 0.08), Vector3(-0.4, 0.3, 0), DARK, "metal", "ArmL"],
		["disc", Vector2(0.4, 0.08), Vector3(0.4, 0.3, 0), DARK, "metal", "ArmR"],
		["box", Vector3(0.4, 0.26, 0.07), Vector3(0, -0.32, -0.28), STEEL, "scale", null, {"rot": Vector3(12, 0, 0)}],
		["box", Vector3(0.07, 0.26, 0.36), Vector3(-0.3, -0.32, 0), STEEL, "scale", null, {"rot": Vector3(0, 0, -12)}],
		["box", Vector3(0.07, 0.26, 0.36), Vector3(0.3, -0.32, 0), STEEL, "scale", null, {"rot": Vector3(0, 0, 12)}],
		["box", Vector3(0.24, 0.4, 0.07), Vector3(-0.15, -0.55, -0.14), STEEL, "scale", "LegL"],
		["box", Vector3(0.24, 0.4, 0.07), Vector3(0.15, -0.55, -0.14), STEEL, "scale", "LegR"],
		["disc", Vector2(0.26, 0.12), Vector3(-0.38, -0.2, 0), DARK, "metal", "ArmL"],
		["disc", Vector2(0.26, 0.12), Vector3(0.38, -0.2, 0), DARK, "metal", "ArmR"],
		["box", Vector3(0.46, 0.09, 0.05), Vector3(0, 0.32, -0.31), DARK, "metal"],
		["box", Vector3(0.18, 0.12, 0.05), Vector3(0, -0.17, -0.33), "trim", "metal"],
	],
	"climber": [
		["box", Vector3(0.06, 0.09, 0.05), Vector3(0, 0.58, -0.2), "skin", "cloth", "Head"],
		["cone", Vector2(0.32, 0.34), Vector3(0, 0.9, 0.1), "trim", "cloth", "Head", {"rot": Vector3(28, 0, 0)}],
		["box", Vector3(0.09, 0.6, 0.05), Vector3(-0.12, 0.1, -0.27), LEATHER, "cloth", null, {"rot": Vector3(0, 0, -24)}],
		["box", Vector3(0.09, 0.6, 0.05), Vector3(0.12, 0.1, -0.27), LEATHER, "cloth", null, {"rot": Vector3(0, 0, 24)}],
		["disc", Vector2(0.13, 0.04), Vector3(0.2, -0.2, -0.27), STEEL, "metal", null, {"rot": Vector3(90, 0, 0)}],
		["disc", Vector2(0.22, 0.1), Vector3(-0.36, -0.18, 0), "trim", "cloth", "ArmL"],
		["disc", Vector2(0.22, 0.1), Vector3(0.36, -0.18, 0), "trim", "cloth", "ArmR"],
		["box", Vector3(0.2, 0.18, 0.06), Vector3(-0.15, -0.45, -0.13), LEATHER, "cloth", "LegL"],
		["box", Vector3(0.2, 0.18, 0.06), Vector3(0.15, -0.45, -0.13), LEATHER, "cloth", "LegR"],
		["box", Vector3(0.2, 0.1, 0.3), Vector3(-0.15, -0.75, -0.06), "trim", "cloth", "LegL"],
		["box", Vector3(0.2, 0.1, 0.3), Vector3(0.15, -0.75, -0.06), "trim", "cloth", "LegR"],
		["box", Vector3(0.15, 0.1, 0.04), Vector3(0, -0.17, -0.3), STEEL, "metal"],
	],
	"archer": [
		["box", Vector3(0.06, 0.09, 0.05), Vector3(0, 0.58, -0.2), "skin", "cloth", "Head"],
		["disc", Vector2(0.64, 0.15), Vector3(0, 0.4, 0.03), "shade", "cloth"],
		["box", Vector3(0.34, 0.3, 0.08), Vector3(0, 0.68, 0.26), "trim", "cloth", "Head", {"rot": Vector3(18, 0, 0)}],
		["capsule", Vector2(0.045, 0.52), Vector3(0.1, 0.42, 0.34), ROPE, "plank", null, {"rot": Vector3(0, 0, -18)}],
		["capsule", Vector2(0.045, 0.52), Vector3(0.18, 0.44, 0.36), ROPE, "plank", null, {"rot": Vector3(0, 0, -18)}],
		["capsule", Vector2(0.045, 0.52), Vector3(0.26, 0.42, 0.34), ROPE, "plank", null, {"rot": Vector3(0, 0, -18)}],
		["ball", Vector2(0.17, 0.17), Vector3(0.36, -0.3, 0), LEATHER, "cloth", "ArmR"],
		["box", Vector3(0.2, 0.18, 0.06), Vector3(-0.15, -0.45, -0.13), LEATHER, "cloth", "LegL"],
		["box", Vector3(0.2, 0.18, 0.06), Vector3(0.15, -0.45, -0.13), LEATHER, "cloth", "LegR"],
		["disc", Vector2(0.26, 0.13), Vector3(-0.15, -0.64, 0), LEATHER, "cloth", "LegL"],
		["disc", Vector2(0.26, 0.13), Vector3(0.15, -0.64, 0), LEATHER, "cloth", "LegR"],
		["box", Vector3(0.15, 0.1, 0.04), Vector3(0, -0.17, -0.3), STEEL, "metal"],
	],
	"critter": [
		["ball", Vector2(0.26, 0.26), Vector3(-0.24, -0.1, -0.34), CREAM, "fur"],
		["ball", Vector2(0.26, 0.26), Vector3(0.24, -0.1, -0.34), CREAM, "fur"],
		["ball", Vector2(0.44, 0.4), Vector3(0, -0.52, -0.2), CREAM, "fur"],
		["ball", Vector2(0.14, 0.14), Vector3(-0.16, 0.74, -0.27), null, "fur"],
		["ball", Vector2(0.14, 0.14), Vector3(0.16, 0.74, -0.27), null, "fur"],
		["box", Vector3(0.13, 0.09, 0.26), Vector3(-0.14, -0.75, -0.34), CREAM, "fur"],
		["box", Vector3(0.13, 0.09, 0.26), Vector3(0.14, -0.75, -0.34), CREAM, "fur"],
		["box", Vector3(0.17, 0.07, 0.14), Vector3(-0.18, -0.78, -0.34), PINK, "fur"],
		["box", Vector3(0.17, 0.07, 0.14), Vector3(0.18, -0.78, -0.34), PINK, "fur"],
		["ball", Vector2(0.32, 0.32), Vector3(0, -0.36, 0.5), Color.WHITE, "fur"],
	],
	"beast": [
		["ball", Vector2(0.78, 0.72), Vector3(0, 0.12, -0.18), "shade", "fur"],
		["box", Vector3(0.42, 0.12, 0.1), Vector3(0, 0.3, -0.6), "shade", "fur"],
		["cone", Vector2(0.09, 0.2), Vector3(-0.12, -0.16, -0.72), CREAM, "fur", null, {"rot": Vector3(180, 0, 0)}],
		["cone", Vector2(0.09, 0.2), Vector3(0.12, -0.16, -0.72), CREAM, "fur", null, {"rot": Vector3(180, 0, 0)}],
		["box", Vector3(0.3, 0.08, 0.16), Vector3(-0.25, -0.78, -0.44), CREAM, "fur", "LegFL"],
		["box", Vector3(0.3, 0.08, 0.16), Vector3(0.25, -0.78, -0.44), CREAM, "fur", "LegFR"],
		["box", Vector3(0.28, 0.1, 0.36), Vector3(-0.25, -0.75, 0.24), "shade", "fur", "LegBL"],
		["box", Vector3(0.28, 0.1, 0.36), Vector3(0.25, -0.75, 0.24), "shade", "fur", "LegBR"],
		["capsule", Vector2(0.2, 0.44), Vector3(0, -0.18, 0.62), null, "fur", null, {"rot": Vector3(55, 0, 0)}],
		["ball", Vector2(0.24, 0.24), Vector3(0, -0.02, 0.78), "shade", "fur"],
		["ball", Vector2(0.1, 0.1), Vector3(-0.2, 0.39, -0.44), PINK, "fur"],
		["ball", Vector2(0.1, 0.1), Vector3(0.2, 0.39, -0.44), PINK, "fur"],
	],
	"turret": [
		["box", Vector3(0.07, 0.4, 0.54), Vector3(-0.36, 0.26, 0), STEEL, "scale", "Head"],
		["box", Vector3(0.07, 0.4, 0.54), Vector3(0.36, 0.26, -0.18), STEEL, "scale", "Head"],
		["box", Vector3(0.05, 0.2, 0.3), Vector3(-0.4, 0.26, 0), DARK, "metal", "Head"],
		["box", Vector3(0.3, 0.06, 0.05), Vector3(0, 0.08, -0.33), DARK, "metal", "Head"],
		["capsule", Vector2(0.09, 0.5), Vector3(0.3, -0.14, 0.24), DARK, "metal", null, {"rot": Vector3(24, 0, -18)}],
		["capsule", Vector2(0.09, 0.44), Vector3(0.18, -0.48, 0.3), DARK, "metal", null, {"rot": Vector3(-20, 0, 30)}],
		["disc", Vector2(0.3, 0.08), Vector3(0, 0.4, -0.36), STEEL, "metal", "Head", {"rot": Vector3(90, 0, 0)}],
		["box", Vector3(0.7, 0.09, 0.06), Vector3(0, -0.6, -0.42), "trim", "metal", null, {"rot": Vector3(0, 0, 0)}],
		["disc", Vector2(0.44, 0.07), Vector3(-0.34, 0.78, 0.22), STEEL, "metal", "Head", {"rot": Vector3(48, 0, 24)}],
		["capsule", Vector2(0.05, 0.3), Vector3(-0.3, 0.62, 0.2), DARK, "metal", "Head", {"rot": Vector3(0, 0, 24)}],
		["box", Vector3(0.3, 0.07, 0.1), Vector3(0, 0.66, 0), STEEL, "metal", "Head"],
		["disc", Vector2(1.04, 0.09), Vector3(0, -0.8, 0), STEEL, "metal"],
	],
	"bat": [
		["cone", Vector2(0.09, 0.24), Vector3(-0.16, 0.8, -0.1), PINK, "fur", "Head", {"rot": Vector3(0, 0, 14)}],
		["cone", Vector2(0.09, 0.24), Vector3(0.16, 0.8, -0.1), PINK, "fur", "Head", {"rot": Vector3(0, 0, -14)}],
		["box", Vector3(0.66, 0.03, 0.1), Vector3(-0.62, 0.34, -0.12), null, "fur", "ArmL", {"rot": Vector3(0, 18, 16)}],
		["box", Vector3(0.66, 0.03, 0.1), Vector3(0.62, 0.34, -0.12), null, "fur", "ArmR", {"rot": Vector3(0, -18, -16)}],
		["box", Vector3(0.44, 0.03, 0.08), Vector3(-1.08, 0.44, 0.04), null, "fur", "ArmL", {"rot": Vector3(0, 34, 26)}],
		["box", Vector3(0.44, 0.03, 0.08), Vector3(1.08, 0.44, 0.04), null, "fur", "ArmR", {"rot": Vector3(0, -34, -26)}],
		["ball", Vector2(0.3, 0.34), Vector3(0, 0.02, -0.2), CREAM, "fur"],
		["cone", Vector2(0.16, 0.3), Vector3(0, -0.24, 0.16), "shade", "fur", null, {"rot": Vector3(180, 0, 0)}],
		["box", Vector3(0.16, 0.06, 0.2), Vector3(-0.14, -0.3, -0.04), CREAM, "fur", "LegL"],
		["box", Vector3(0.16, 0.06, 0.2), Vector3(0.14, -0.3, -0.04), CREAM, "fur", "LegR"],
	],
	"mage": BEST_HUMAN + [
		["ball", Vector2(0.12, 0.12), Vector3(0, 1.34, 0.12), "trim", "metal", "Head", {"glow": true}],
		["disc", Vector2(0.3, 0.07), Vector3(0.44, 0.74, -0.08), STEEL, "metal", "ArmR"],
		["box", Vector3(0.3, 0.4, 0.1), Vector3(-0.42, -0.24, -0.08), "shade", "cloth", "ArmL", {"rot": Vector3(0, 0, 10)}],
	],
	"healer": BEST_HUMAN + [
		["disc", Vector2(0.44, 0.09), Vector3(0, 0.78, 0), Color(0.85, 0.25, 0.25), "cloth", "Head"],
		["box", Vector3(0.34, 0.12, 0.2), Vector3(-0.42, -0.02, 0.08), "trim", "cloth", "ArmL"],
		["capsule", Vector2(0.06, 0.24), Vector3(0.4, -0.16, -0.1), LEATHER, "plank", "ArmR"],
	],
	"shield": [
		["box", Vector3(0.84, 0.12, 0.12), Vector3(-0.3, 0.52, -0.42), DARK, "metal", "ArmL"],
		["box", Vector3(0.84, 0.12, 0.12), Vector3(-0.3, -0.68, -0.42), DARK, "metal", "ArmL"],
		["box", Vector3(0.12, 1.15, 0.12), Vector3(-0.68, -0.08, -0.42), DARK, "metal", "ArmL"],
		["box", Vector3(0.12, 1.15, 0.12), Vector3(0.08, -0.08, -0.42), DARK, "metal", "ArmL"],
		["box", Vector3(0.08, 0.24, 0.5), Vector3(0, 0.98, 0.02), "trim", "cloth", "Head"],
		["disc", Vector2(0.4, 0.08), Vector3(-0.4, 0.3, 0), DARK, "metal", "ArmL"],
		["disc", Vector2(0.4, 0.08), Vector3(0.4, 0.3, 0), DARK, "metal", "ArmR"],
		["box", Vector3(0.24, 0.4, 0.07), Vector3(-0.15, -0.55, -0.14), STEEL, "scale", "LegL"],
		["box", Vector3(0.24, 0.4, 0.07), Vector3(0.15, -0.55, -0.14), STEEL, "scale", "LegR"],
		["box", Vector3(0.46, 0.09, 0.05), Vector3(0, 0.32, -0.31), DARK, "metal"],
		["box", Vector3(0.18, 0.12, 0.05), Vector3(0, -0.17, -0.33), "trim", "metal"],
		["disc", Vector2(0.26, 0.12), Vector3(0.38, -0.2, 0), DARK, "metal", "ArmR"],
	],
	"bomber": BEST_HUMAN + [
		["ball", Vector2(0.09, 0.09), Vector3(0.48, 0.0, -0.12), Color(1, 0.6, 0.2), "metal", "ArmR", {"glow": true}],
		["disc", Vector2(0.56, 0.1), Vector3(0, 0.44, 0.36), DARK, "metal"],
		["box", Vector3(0.36, 0.14, 0.06), Vector3(0, 0.18, -0.31), "trim", "cloth"],
	],
	"stag": [
		["ball", Vector2(0.4, 0.44), Vector3(0, 0.18, -0.42), "shade", "fur"],
		["ball", Vector2(0.44, 0.4), Vector3(0, -0.2, 0.02), CREAM, "fur"],
		["ball", Vector2(0.12, 0.12), Vector3(-0.12, 0.74, -0.56), Color(0.85, 0.74, 0.55), "fur"],
		["ball", Vector2(0.12, 0.12), Vector3(0.12, 0.74, -0.56), Color(0.85, 0.74, 0.55), "fur"],
	],
	"fawn": [
		["ball", Vector2(0.38, 0.34), Vector3(0, -0.32, -0.02), CREAM, "fur"],
		["ball", Vector2(0.14, 0.12), Vector3(0, 0.44, -0.54), "shade", "fur"],
		["ball", Vector2(0.1, 0.1), Vector3(-0.2, 0.2, -0.66), CREAM, "fur"],
		["ball", Vector2(0.1, 0.1), Vector3(0.2, 0.2, -0.66), CREAM, "fur"],
	],
	"boar": [
		["ball", Vector2(0.6, 0.5), Vector3(0, -0.3, 0.08), "shade", "fur"],
		["ball", Vector2(0.2, 0.2), Vector3(-0.28, -0.16, -0.6), "shade", "fur"],
		["ball", Vector2(0.2, 0.2), Vector3(0.28, -0.16, -0.6), "shade", "fur"],
		["box", Vector3(0.36, 0.09, 0.12), Vector3(0, 0.16, -0.68), "shade", "fur"],
	],
}

## The best-tier figure: the frozen normal parts plus the detail
## layer. Unknown ids get the plain human detail, same as normal.
static func parts_best(id: String) -> Array:
	return parts(id) + BEST_EXTRA.get(id, BEST_EXTRA["unknown"])


## Ultra-tier detail, layered over the best figure. Same rule as
## best: every part sits proud of a lower-tier part or fills a bare
## spot, so silhouette and team colours still read underneath.
## Budget: best plus these stays at or under 40 parts a body.
const ULTRA_HUMAN := [
	["box", Vector3(0.09, 0.03, 0.03), Vector3(-0.085, 0.73, -0.19), "hair", "fur", "Head"],
	["box", Vector3(0.09, 0.03, 0.03), Vector3(0.085, 0.73, -0.19), "hair", "fur", "Head"],
	["box", Vector3(0.1, 0.025, 0.03), Vector3(0, 0.5, -0.19), Color(0.55, 0.3, 0.28), "cloth", "Head"],
	["ball", Vector2(0.15, 0.16), Vector3(-0.36, -0.3, 0), "skin", "cloth", "ArmL"],
	["ball", Vector2(0.15, 0.16), Vector3(0.36, -0.3, 0), "skin", "cloth", "ArmR"],
	["capsule", Vector2(0.05, 0.14), Vector3(-0.3, -0.3, -0.07), "skin", "cloth", "ArmL", {"rot": Vector3(0, 0, 40)}],
	["capsule", Vector2(0.05, 0.14), Vector3(0.42, -0.3, -0.07), "skin", "cloth", "ArmR", {"rot": Vector3(0, 0, -40)}],
	["box", Vector3(0.14, 0.18, 0.08), Vector3(-0.24, -0.2, -0.24), LEATHER, "cloth"],
	["box", Vector3(0.14, 0.18, 0.08), Vector3(0.24, -0.2, -0.24), LEATHER, "cloth"],
	["disc", Vector2(0.34, 0.08), Vector3(0, 0.36, -0.08), "shade", "cloth"],
]
const ULTRA_EXTRA := {
	"player": ULTRA_HUMAN + [
		["box", Vector3(0.3, 0.36, 0.05), Vector3(0, 0.12, -0.29), "trim", "cloth"],
		["box", Vector3(0.46, 0.1, 0.24), Vector3(0, 0.02, 0.37), LEATHER, "cloth"],
	],
	"unknown": ULTRA_HUMAN + [
		["box", Vector3(0.3, 0.36, 0.05), Vector3(0, 0.12, -0.29), "trim", "cloth"],
		["disc", Vector2(0.4, 0.07), Vector3(0, 0.78, 0.02), "shade", "cloth", "Head"],
	],
	"grunt": [
		["box", Vector3(0.34, 0.1, 0.06), Vector3(0, 0.58, -0.24), DARK, "metal", "Head"],
		["cone", Vector2(0.12, 0.3), Vector3(-0.3, 0.86, 0), STEEL, "metal", "Head", {"rot": Vector3(0, 0, 50)}],
		["cone", Vector2(0.12, 0.3), Vector3(0.3, 0.86, 0), STEEL, "metal", "Head", {"rot": Vector3(0, 0, -50)}],
		["box", Vector3(0.48, 0.12, 0.09), Vector3(0, 0.38, -0.3), "trim", "scale"],
		["box", Vector3(0.48, 0.12, 0.09), Vector3(0, -0.06, -0.3), STEEL, "scale"],
		["ball", Vector2(0.2, 0.2), Vector3(-0.38, -0.3, 0), DARK, "metal", "ArmL"],
		["ball", Vector2(0.2, 0.2), Vector3(0.38, -0.3, 0), DARK, "metal", "ArmR"],
		["box", Vector3(0.2, 0.16, 0.2), Vector3(-0.38, -0.02, 0), STEEL, "scale", "ArmL"],
		["box", Vector3(0.2, 0.16, 0.2), Vector3(0.38, -0.02, 0), STEEL, "scale", "ArmR"],
		["box", Vector3(0.26, 0.12, 0.3), Vector3(-0.15, -0.76, -0.06), DARK, "metal", "LegL"],
		["box", Vector3(0.26, 0.12, 0.3), Vector3(0.15, -0.76, -0.06), DARK, "metal", "LegR"],
		["box", Vector3(0.4, 0.3, 0.06), Vector3(0, 0.14, 0.35), "trim", "scale"],
	],
	"climber": [
		["box", Vector3(0.09, 0.03, 0.03), Vector3(-0.085, 0.73, -0.19), "hair", "fur", "Head"],
		["box", Vector3(0.09, 0.03, 0.03), Vector3(0.085, 0.73, -0.19), "hair", "fur", "Head"],
		["disc", Vector2(0.3, 0.08), Vector3(0, 0.44, 0), "trim", "cloth"],
		["capsule", Vector2(0.05, 0.5), Vector3(-0.3, 0.05, 0.3), ROPE, "thatch", null, {"rot": Vector3(0, 0, 24)}],
		["ball", Vector2(0.1, 0.14), Vector3(-0.42, -0.28, -0.18), STEEL, "metal"],
		["ball", Vector2(0.1, 0.14), Vector3(-0.42, -0.42, -0.18), "trim", "metal"],
		["box", Vector3(0.16, 0.2, 0.08), Vector3(0.26, -0.2, -0.24), LEATHER, "cloth"],
		["box", Vector3(0.16, 0.2, 0.08), Vector3(-0.26, -0.2, -0.24), LEATHER, "cloth"],
		["disc", Vector2(0.24, 0.08), Vector3(-0.15, -0.62, 0), "shade", "cloth", "LegL"],
		["disc", Vector2(0.24, 0.08), Vector3(0.15, -0.62, 0), "shade", "cloth", "LegR"],
		["box", Vector3(0.34, 0.3, 0.06), Vector3(0, 0.12, 0.29), "trim", "cloth"],
		["capsule", Vector2(0.045, 0.3), Vector3(0.36, -0.42, -0.12), STEEL, "metal", "ArmR", {"rot": Vector3(30, 0, 0)}],
	],
	"archer": [
		["box", Vector3(0.09, 0.03, 0.03), Vector3(-0.085, 0.73, -0.19), "hair", "fur", "Head"],
		["box", Vector3(0.09, 0.03, 0.03), Vector3(0.085, 0.73, -0.19), "hair", "fur", "Head"],
		["ball", Vector2(0.15, 0.16), Vector3(-0.36, -0.3, 0), "skin", "cloth", "ArmL"],
		["capsule", Vector2(0.05, 0.14), Vector3(-0.3, -0.3, -0.07), "skin", "cloth", "ArmL", {"rot": Vector3(0, 0, 40)}],
		["box", Vector3(0.14, 0.18, 0.08), Vector3(-0.24, -0.2, -0.24), LEATHER, "cloth"],
		["box", Vector3(0.14, 0.18, 0.08), Vector3(0.24, -0.2, -0.24), LEATHER, "cloth"],
		["box", Vector3(0.36, 0.34, 0.05), Vector3(0, 0.1, -0.28), "trim", "cloth"],
		["capsule", Vector2(0.04, 0.44), Vector3(0.02, 0.4, 0.32), ROPE, "plank", null, {"rot": Vector3(0, 0, -18)}],
		["box", Vector3(0.05, 0.14, 0.1), Vector3(0.14, 0.56, 0.34), "trim", "cloth", null, {"rot": Vector3(0, 0, -18)}],
		["box", Vector3(0.05, 0.14, 0.1), Vector3(0.22, 0.58, 0.36), "trim", "cloth", null, {"rot": Vector3(0, 0, -18)}],
		["disc", Vector2(0.3, 0.09), Vector3(0, 0.34, -0.1), LEATHER, "cloth"],
		["box", Vector3(0.34, 0.28, 0.06), Vector3(0, 0.08, 0.29), "shade", "cloth"],
	],
	"critter": [
		["cone", Vector2(0.12, 0.26), Vector3(-0.11, 0.78, -0.26), null, "fur", null, {"rot": Vector3(0, 0, 8)}],
		["cone", Vector2(0.12, 0.26), Vector3(0.11, 0.78, -0.26), null, "fur", null, {"rot": Vector3(0, 0, -8)}],
		["box", Vector3(0.2, 0.03, 0.03), Vector3(-0.26, -0.06, -0.5), CREAM, "fur", null, {"rot": Vector3(0, 0, -12)}],
		["box", Vector3(0.2, 0.03, 0.03), Vector3(0.26, -0.06, -0.5), CREAM, "fur", null, {"rot": Vector3(0, 0, 12)}],
		["box", Vector3(0.2, 0.03, 0.03), Vector3(-0.26, -0.14, -0.5), CREAM, "fur", null, {"rot": Vector3(0, 0, 12)}],
		["box", Vector3(0.2, 0.03, 0.03), Vector3(0.26, -0.14, -0.5), CREAM, "fur", null, {"rot": Vector3(0, 0, -12)}],
		["ball", Vector2(0.2, 0.18), Vector3(-0.34, -0.34, 0.05), "shade", "fur"],
		["ball", Vector2(0.2, 0.18), Vector3(0.34, -0.34, 0.05), "shade", "fur"],
		["box", Vector3(0.05, 0.12, 0.04), Vector3(-0.04, -0.2, -0.5), Color.WHITE, "fur"],
		["box", Vector3(0.05, 0.12, 0.04), Vector3(0.04, -0.2, -0.5), Color.WHITE, "fur"],
		["ball", Vector2(0.3, 0.26), Vector3(0, -0.18, 0.34), null, "fur"],
		["disc", Vector2(0.36, 0.08), Vector3(0, -0.3, -0.28), "trim", "fur", null, {"rot": Vector3(70, 0, 0)}],
	],
	"beast": [
		["cone", Vector2(0.14, 0.34), Vector3(-0.3, 0.34, -0.3), "shade", "fur", null, {"rot": Vector3(0, 0, 36)}],
		["cone", Vector2(0.14, 0.34), Vector3(0.3, 0.34, -0.3), "shade", "fur", null, {"rot": Vector3(0, 0, -36)}],
		["cone", Vector2(0.14, 0.34), Vector3(-0.36, 0.05, -0.18), "shade", "fur", null, {"rot": Vector3(0, 0, 60)}],
		["cone", Vector2(0.14, 0.34), Vector3(0.36, 0.05, -0.18), "shade", "fur", null, {"rot": Vector3(0, 0, -60)}],
		["box", Vector3(0.2, 0.05, 0.06), Vector3(0, -0.14, -0.78), DARK, "fur"],
		["cone", Vector2(0.07, 0.16), Vector3(-0.18, -0.14, -0.7), CREAM, "fur", null, {"rot": Vector3(180, 0, 0)}],
		["cone", Vector2(0.07, 0.16), Vector3(0.18, -0.14, -0.7), CREAM, "fur", null, {"rot": Vector3(180, 0, 0)}],
		["box", Vector3(0.1, 0.06, 0.18), Vector3(-0.32, -0.8, -0.48), CREAM, "fur", "LegFL"],
		["box", Vector3(0.1, 0.06, 0.18), Vector3(-0.18, -0.8, -0.48), CREAM, "fur", "LegFL"],
		["box", Vector3(0.1, 0.06, 0.18), Vector3(0.18, -0.8, -0.48), CREAM, "fur", "LegFR"],
		["box", Vector3(0.1, 0.06, 0.18), Vector3(0.32, -0.8, -0.48), CREAM, "fur", "LegFR"],
		["ball", Vector2(0.4, 0.34), Vector3(0, 0.3, 0.24), "shade", "fur"],
	],
	"turret": [
		["box", Vector3(0.7, 0.07, 0.07), Vector3(0, 0.48, -0.32), DARK, "metal", "Head"],
		["box", Vector3(0.7, 0.07, 0.07), Vector3(0, 0.04, -0.32), DARK, "metal", "Head"],
		["ball", Vector2(0.09, 0.09), Vector3(-0.28, 0.48, -0.34), STEEL, "metal", "Head"],
		["ball", Vector2(0.09, 0.09), Vector3(0.28, 0.48, -0.34), STEEL, "metal", "Head"],
		["ball", Vector2(0.09, 0.09), Vector3(-0.28, 0.04, -0.34), STEEL, "metal", "Head"],
		["ball", Vector2(0.09, 0.09), Vector3(0.28, 0.04, -0.34), STEEL, "metal", "Head"],
		["capsule", Vector2(0.07, 0.6), Vector3(-0.42, -0.2, 0.26), DARK, "metal", null, {"rot": Vector3(-16, 0, 20)}],
		["capsule", Vector2(0.07, 0.5), Vector3(-0.3, -0.54, 0.3), DARK, "metal", null, {"rot": Vector3(18, 0, -26)}],
		["disc", Vector2(0.34, 0.1), Vector3(0, 0.22, -0.78), "trim", "metal", "Head", {"rot": Vector3(90, 0, 0)}],
		["box", Vector3(0.1, 0.3, 0.1), Vector3(-0.2, 0.68, -0.14), STEEL, "metal", "Head"],
		["box", Vector3(0.1, 0.3, 0.1), Vector3(0.2, 0.68, -0.14), STEEL, "metal", "Head"],
		["disc", Vector2(0.84, 0.08), Vector3(0, -0.66, 0), DARK, "metal"],
	],
	"bat": [
		["box", Vector3(0.6, 0.025, 0.07), Vector3(-0.6, 0.36, 0.16), null, "fur", "ArmL", {"rot": Vector3(0, 18, 16)}],
		["box", Vector3(0.6, 0.025, 0.07), Vector3(0.6, 0.36, 0.16), null, "fur", "ArmR", {"rot": Vector3(0, -18, -16)}],
		["box", Vector3(0.42, 0.025, 0.06), Vector3(-1.06, 0.46, 0.3), null, "fur", "ArmL", {"rot": Vector3(0, 34, 26)}],
		["box", Vector3(0.42, 0.025, 0.06), Vector3(1.06, 0.46, 0.3), null, "fur", "ArmR", {"rot": Vector3(0, -34, -26)}],
		["cone", Vector2(0.08, 0.2), Vector3(-0.36, 0.42, -0.1), CREAM, "fur", "ArmL", {"rot": Vector3(0, 0, 70)}],
		["cone", Vector2(0.08, 0.2), Vector3(0.36, 0.42, -0.1), CREAM, "fur", "ArmR", {"rot": Vector3(0, 0, -70)}],
		["box", Vector3(0.12, 0.04, 0.04), Vector3(-0.08, 0.64, -0.28), "shade", "fur", "Head", {"rot": Vector3(0, 0, -20)}],
		["box", Vector3(0.12, 0.04, 0.04), Vector3(0.08, 0.64, -0.28), "shade", "fur", "Head", {"rot": Vector3(0, 0, 20)}],
		["cone", Vector2(0.04, 0.1), Vector3(-0.03, 0.38, -0.3), CREAM, "fur", "Head", {"rot": Vector3(180, 0, 0)}],
		["cone", Vector2(0.04, 0.1), Vector3(0.03, 0.38, -0.3), CREAM, "fur", "Head", {"rot": Vector3(180, 0, 0)}],
		["ball", Vector2(0.24, 0.2), Vector3(-0.2, 0.3, -0.12), "shade", "fur"],
		["ball", Vector2(0.24, 0.2), Vector3(0.2, 0.3, -0.12), "shade", "fur"],
	],
	"mage": ULTRA_HUMAN + [
		["disc", Vector2(0.4, 0.09), Vector3(0, 0.84, 0.0), "trim", "cloth", "Head"],
		["ball", Vector2(0.1, 0.1), Vector3(0.44, 0.68, -0.08), "trim", "metal", "ArmR", {"glow": true}],
	],
	"healer": ULTRA_HUMAN + [
		["box", Vector3(0.3, 0.34, 0.06), Vector3(0, 0.1, -0.3), CREAM, "cloth"],
		["ball", Vector2(0.12, 0.12), Vector3(-0.42, 0.06, 0.08), Color(0.4, 0.95, 0.55), "metal", "ArmL", {"glow": true}],
	],
	"shield": [
		["box", Vector3(0.1, 1.0, 0.06), Vector3(-0.52, -0.08, -0.52), STEEL, "metal", "ArmL"],
		["box", Vector3(0.1, 1.0, 0.06), Vector3(-0.08, -0.08, -0.52), STEEL, "metal", "ArmL"],
		["box", Vector3(0.66, 0.1, 0.06), Vector3(-0.3, 0.3, -0.52), STEEL, "metal", "ArmL"],
		["box", Vector3(0.66, 0.1, 0.06), Vector3(-0.3, -0.46, -0.52), STEEL, "metal", "ArmL"],
		["ball", Vector2(0.1, 0.1), Vector3(-0.6, 0.42, -0.54), DARK, "metal", "ArmL"],
		["ball", Vector2(0.1, 0.1), Vector3(0.0, 0.42, -0.54), DARK, "metal", "ArmL"],
		["ball", Vector2(0.1, 0.1), Vector3(-0.6, -0.58, -0.54), DARK, "metal", "ArmL"],
		["ball", Vector2(0.1, 0.1), Vector3(0.0, -0.58, -0.54), DARK, "metal", "ArmL"],
		["box", Vector3(0.34, 0.1, 0.06), Vector3(0, 0.58, -0.24), DARK, "metal", "Head"],
		["ball", Vector2(0.2, 0.2), Vector3(0.38, -0.3, 0), DARK, "metal", "ArmR"],
		["box", Vector3(0.26, 0.12, 0.3), Vector3(-0.15, -0.76, -0.06), DARK, "metal", "LegL"],
		["box", Vector3(0.26, 0.12, 0.3), Vector3(0.15, -0.76, -0.06), DARK, "metal", "LegR"],
	],
	"bomber": ULTRA_HUMAN + [
		["disc", Vector2(0.2, 0.08), Vector3(-0.1, 0.68, -0.22), STEEL, "metal", "Head", {"rot": Vector3(90, 0, 0)}],
		["disc", Vector2(0.2, 0.08), Vector3(0.1, 0.68, -0.22), STEEL, "metal", "Head", {"rot": Vector3(90, 0, 0)}],
	],
	"stag": [
		["capsule", Vector2(0.09, 0.24), Vector3(-0.3, 0.62, -0.55), PINK, "fur", null, {"rot": Vector3(0, 0, 55)}],
		["capsule", Vector2(0.09, 0.24), Vector3(0.3, 0.62, -0.55), PINK, "fur", null, {"rot": Vector3(0, 0, -55)}],
		["cone", Vector2(0.12, 0.3), Vector3(0, 0.3, -0.58), "shade", "fur", null, {"rot": Vector3(170, 0, 0)}],
		["ball", Vector2(0.3, 0.26), Vector3(0, 0.16, 0.52), CREAM, "fur"],
	],
	"fawn": [
		["ball", Vector2(0.09, 0.09), Vector3(-0.24, -0.28, -0.28), CREAM, "fur"],
		["ball", Vector2(0.09, 0.09), Vector3(0.24, -0.28, -0.28), CREAM, "fur"],
		["capsule", Vector2(0.08, 0.26), Vector3(-0.32, 0.34, -0.48), PINK, "fur", null, {"rot": Vector3(0, 0, 65)}],
		["capsule", Vector2(0.08, 0.26), Vector3(0.32, 0.34, -0.48), PINK, "fur", null, {"rot": Vector3(0, 0, -65)}],
	],
	"boar": [
		["cone", Vector2(0.13, 0.26), Vector3(0, 0.4, -0.2), "shade", "fur", null, {"rot": Vector3(18, 0, 0)}],
		["cone", Vector2(0.13, 0.26), Vector3(0, 0.4, 0.1), "shade", "fur", null, {"rot": Vector3(18, 0, 0)}],
		["disc", Vector2(0.38, 0.08), Vector3(0, -0.14, -0.74), "shade", "fur", null, {"rot": Vector3(90, 0, 0)}],
		["ball", Vector2(0.1, 0.1), Vector3(-0.3, 0.28, -0.45), PINK, "fur"],
		["ball", Vector2(0.1, 0.1), Vector3(0.3, 0.28, -0.45), PINK, "fur"],
	],
}

## The ultra-tier figure: the best parts plus the ultra detail
## layer. Unknown ids get the plain human detail, same as best.
static func parts_ultra(id: String) -> Array:
	return parts_best(id) + ULTRA_EXTRA.get(id, ULTRA_EXTRA["unknown"])

## Maximum-tier detail over ultra. Budget 52 parts a body.
## Fingers, stitching, straps, and signature kit; silhouette
## and team colour untouched underneath.
const MAXIMUM_HUMAN := [
	["capsule", Vector2(0.035, 0.16), Vector3(-0.42, -0.38, -0.04), "skin", "cloth", "ArmL", {"rot": Vector3(0, 0, 18)}],
	["capsule", Vector2(0.035, 0.16), Vector3(0.42, -0.38, -0.04), "skin", "cloth", "ArmR", {"rot": Vector3(0, 0, -18)}],
	["box", Vector3(0.4, 0.05, 0.05), Vector3(0, 0.24, -0.3), "trim", "cloth"],
	["box", Vector3(0.4, 0.05, 0.05), Vector3(0, -0.02, -0.3), "shade", "cloth"],
	["disc", Vector2(0.22, 0.06), Vector3(-0.15, -0.5, 0), LEATHER, "cloth", "LegL"],
	["disc", Vector2(0.22, 0.06), Vector3(0.15, -0.5, 0), LEATHER, "cloth", "LegR"],
	["ball", Vector2(0.07, 0.07), Vector3(-0.18, 0.62, -0.2), "skin", "cloth", "Head"],
	["ball", Vector2(0.07, 0.07), Vector3(0.18, 0.62, -0.2), "skin", "cloth", "Head"],
]
const MAXIMUM_EXTRA := {
	"player": MAXIMUM_HUMAN + [
		["box", Vector3(0.08, 0.3, 0.05), Vector3(-0.14, 0.1, -0.31), LEATHER, "cloth"],
		["box", Vector3(0.08, 0.3, 0.05), Vector3(0.14, 0.1, -0.31), LEATHER, "cloth"],
		["ball", Vector2(0.09, 0.09), Vector3(0, 0.3, -0.32), "trim", "metal"],
		["disc", Vector2(0.3, 0.06), Vector3(0, -0.68, -0.1), DARK, "cloth"],
	],
	"unknown": MAXIMUM_HUMAN + [
		["box", Vector3(0.34, 0.06, 0.05), Vector3(0, 0.16, 0.3), "trim", "cloth"],
		["ball", Vector2(0.08, 0.08), Vector3(0, -0.14, -0.3), LEATHER, "cloth"],
		["disc", Vector2(0.26, 0.06), Vector3(-0.36, 0.18, 0), "shade", "cloth", "ArmL"],
		["disc", Vector2(0.26, 0.06), Vector3(0.36, 0.18, 0), "shade", "cloth", "ArmR"],
	],
	"grunt": [
		["cone", Vector2(0.08, 0.22), Vector3(-0.38, 0.72, 0), STEEL, "metal", "Head", {"rot": Vector3(0, 0, 62)}],
		["cone", Vector2(0.08, 0.22), Vector3(0.38, 0.72, 0), STEEL, "metal", "Head", {"rot": Vector3(0, 0, -62)}],
		["box", Vector3(0.5, 0.08, 0.08), Vector3(0, 0.16, -0.32), DARK, "scale"],
		["box", Vector3(0.44, 0.08, 0.08), Vector3(0, -0.2, -0.3), "trim", "scale"],
		["ball", Vector2(0.08, 0.08), Vector3(-0.24, 0.4, -0.3), STEEL, "metal"],
		["ball", Vector2(0.08, 0.08), Vector3(0.24, 0.4, -0.3), STEEL, "metal"],
		["disc", Vector2(0.26, 0.07), Vector3(-0.15, -0.42, 0), DARK, "metal", "LegL"],
		["disc", Vector2(0.26, 0.07), Vector3(0.15, -0.42, 0), DARK, "metal", "LegR"],
		["box", Vector3(0.36, 0.24, 0.06), Vector3(0, 0.14, 0.38), STEEL, "scale"],
		["capsule", Vector2(0.05, 0.34), Vector3(0.3, 0.3, 0.34), LEATHER, "cloth", null, {"rot": Vector3(0, 0, -20)}],
		["ball", Vector2(0.09, 0.09), Vector3(-0.4, 0.2, 0), "trim", "metal", "ArmL"],
		["ball", Vector2(0.09, 0.09), Vector3(0.4, 0.2, 0), "trim", "metal", "ArmR"],
	],
	"climber": MAXIMUM_HUMAN + [
		["disc", Vector2(0.16, 0.06), Vector3(-0.3, -0.12, -0.26), STEEL, "metal"],
		["disc", Vector2(0.16, 0.06), Vector3(0.3, -0.12, -0.26), STEEL, "metal"],
		["capsule", Vector2(0.04, 0.4), Vector3(-0.34, 0.18, 0.3), ROPE, "thatch", null, {"rot": Vector3(0, 0, -16)}],
		["ball", Vector2(0.08, 0.08), Vector3(0, 0.42, -0.26), "trim", "metal"],
	],
	"archer": MAXIMUM_HUMAN + [
		["capsule", Vector2(0.035, 0.4), Vector3(-0.06, 0.42, 0.34), ROPE, "plank", null, {"rot": Vector3(0, 0, -18)}],
		["box", Vector3(0.05, 0.12, 0.1), Vector3(0.06, 0.6, 0.36), "trim", "cloth", null, {"rot": Vector3(0, 0, -18)}],
		["box", Vector3(0.3, 0.06, 0.05), Vector3(0, 0.2, -0.3), LEATHER, "cloth"],
		["disc", Vector2(0.24, 0.06), Vector3(-0.36, 0.1, 0), "shade", "cloth", "ArmL"],
	],
	"critter": [
		["cone", Vector2(0.08, 0.2), Vector3(-0.2, 0.72, -0.26), "trim", "fur", null, {"rot": Vector3(0, 0, 20)}],
		["cone", Vector2(0.08, 0.2), Vector3(0.2, 0.72, -0.26), "trim", "fur", null, {"rot": Vector3(0, 0, -20)}],
		["ball", Vector2(0.16, 0.14), Vector3(-0.24, -0.2, -0.42), CREAM, "fur"],
		["ball", Vector2(0.16, 0.14), Vector3(0.24, -0.2, -0.42), CREAM, "fur"],
		["box", Vector3(0.24, 0.05, 0.12), Vector3(-0.22, -0.76, -0.34), "shade", "fur"],
		["box", Vector3(0.24, 0.05, 0.12), Vector3(0.22, -0.76, -0.34), "shade", "fur"],
		["ball", Vector2(0.22, 0.18), Vector3(0, 0.02, 0.42), CREAM, "fur"],
		["disc", Vector2(0.3, 0.06), Vector3(0, -0.44, -0.1), null, "fur", null, {"rot": Vector3(80, 0, 0)}],
		["box", Vector3(0.16, 0.03, 0.03), Vector3(-0.3, 0.02, -0.5), CREAM, "fur", null, {"rot": Vector3(0, 0, -24)}],
		["box", Vector3(0.16, 0.03, 0.03), Vector3(0.3, 0.02, -0.5), CREAM, "fur", null, {"rot": Vector3(0, 0, 24)}],
		["ball", Vector2(0.1, 0.1), Vector3(-0.3, -0.52, 0.2), "shade", "fur"],
		["ball", Vector2(0.1, 0.1), Vector3(0.3, -0.52, 0.2), "shade", "fur"],
	],
	"beast": [
		["cone", Vector2(0.12, 0.3), Vector3(-0.42, -0.12, -0.1), "shade", "fur", null, {"rot": Vector3(0, 0, 76)}],
		["cone", Vector2(0.12, 0.3), Vector3(0.42, -0.12, -0.1), "shade", "fur", null, {"rot": Vector3(0, 0, -76)}],
		["cone", Vector2(0.12, 0.3), Vector3(0, 0.48, -0.2), "shade", "fur"],
		["box", Vector3(0.3, 0.06, 0.08), Vector3(0, -0.02, -0.72), "shade", "fur"],
		["ball", Vector2(0.14, 0.12), Vector3(-0.2, 0.16, -0.62), CREAM, "fur"],
		["ball", Vector2(0.14, 0.12), Vector3(0.2, 0.16, -0.62), CREAM, "fur"],
		["box", Vector3(0.12, 0.06, 0.2), Vector3(-0.25, -0.8, 0.14), CREAM, "fur", "LegBL"],
		["box", Vector3(0.12, 0.06, 0.2), Vector3(0.25, -0.8, 0.14), CREAM, "fur", "LegBR"],
		["disc", Vector2(0.5, 0.1), Vector3(0, 0.18, -0.42), "trim", "fur", null, {"rot": Vector3(90, 0, 0)}],
		["ball", Vector2(0.3, 0.26), Vector3(0, 0.36, 0.38), "shade", "fur"],
		["capsule", Vector2(0.06, 0.44), Vector3(0, -0.3, 0.62), "shade", "fur", null, {"rot": Vector3(36, 0, 0)}],
		["ball", Vector2(0.12, 0.12), Vector3(0, -0.52, 0.76), "trim", "fur"],
	],
	"turret": [
		["box", Vector3(0.6, 0.06, 0.06), Vector3(0, 0.26, -0.34), STEEL, "metal", "Head"],
		["ball", Vector2(0.07, 0.07), Vector3(-0.14, 0.26, -0.36), "trim", "metal", "Head", {"glow": true}],
		["ball", Vector2(0.07, 0.07), Vector3(0.14, 0.26, -0.36), "trim", "metal", "Head", {"glow": true}],
		["disc", Vector2(0.2, 0.08), Vector3(-0.36, 0.62, -0.2), DARK, "metal", "Head", {"rot": Vector3(90, 0, 0)}],
		["disc", Vector2(0.2, 0.08), Vector3(0.36, 0.62, -0.2), DARK, "metal", "Head", {"rot": Vector3(90, 0, 0)}],
		["capsule", Vector2(0.06, 0.5), Vector3(0.42, -0.24, 0.26), DARK, "metal", null, {"rot": Vector3(-16, 0, -20)}],
		["capsule", Vector2(0.06, 0.44), Vector3(0.3, -0.56, 0.3), DARK, "metal", null, {"rot": Vector3(18, 0, 26)}],
		["box", Vector3(0.5, 0.1, 0.06), Vector3(0, -0.44, -0.36), "trim", "metal"],
		["ball", Vector2(0.08, 0.08), Vector3(-0.3, -0.62, -0.3), STEEL, "metal"],
		["ball", Vector2(0.08, 0.08), Vector3(0.3, -0.62, -0.3), STEEL, "metal"],
		["disc", Vector2(0.7, 0.06), Vector3(0, -0.56, 0), STEEL, "metal"],
		["box", Vector3(0.08, 0.24, 0.08), Vector3(0, 0.82, 0.1), STEEL, "metal", "Head"],
	],
	"bat": [
		["box", Vector3(0.5, 0.025, 0.06), Vector3(-0.72, 0.28, 0.24), null, "fur", "ArmL", {"rot": Vector3(0, 26, 22)}],
		["box", Vector3(0.5, 0.025, 0.06), Vector3(0.72, 0.28, 0.24), null, "fur", "ArmR", {"rot": Vector3(0, -26, -22)}],
		["cone", Vector2(0.07, 0.18), Vector3(-0.14, 0.78, -0.1), "trim", "fur", "Head", {"rot": Vector3(0, 0, 14)}],
		["cone", Vector2(0.07, 0.18), Vector3(0.14, 0.78, -0.1), "trim", "fur", "Head", {"rot": Vector3(0, 0, -14)}],
		["ball", Vector2(0.18, 0.16), Vector3(0, 0.06, -0.24), CREAM, "fur"],
		["disc", Vector2(0.28, 0.06), Vector3(0, 0.34, -0.2), "shade", "fur", "Head", {"rot": Vector3(80, 0, 0)}],
		["cone", Vector2(0.06, 0.16), Vector3(-0.2, -0.52, 0.1), CREAM, "fur", null, {"rot": Vector3(180, 0, 12)}],
		["cone", Vector2(0.06, 0.16), Vector3(0.2, -0.52, 0.1), CREAM, "fur", null, {"rot": Vector3(180, 0, -12)}],
		["box", Vector3(0.34, 0.025, 0.05), Vector3(-0.94, 0.36, 0.34), "shade", "fur", "ArmL", {"rot": Vector3(0, 40, 30)}],
		["box", Vector3(0.34, 0.025, 0.05), Vector3(0.94, 0.36, 0.34), "shade", "fur", "ArmR", {"rot": Vector3(0, -40, -30)}],
		["ball", Vector2(0.1, 0.1), Vector3(-0.16, 0.52, -0.28), Color(1, 0.3, 0.3), "fur", "Head", {"glow": true}],
		["ball", Vector2(0.1, 0.1), Vector3(0.16, 0.52, -0.28), Color(1, 0.3, 0.3), "fur", "Head", {"glow": true}],
	],
	"mage": MAXIMUM_HUMAN + [
		["disc", Vector2(0.3, 0.07), Vector3(0, 0.96, 0.02), "trim", "cloth", "Head"],
		["ball", Vector2(0.08, 0.08), Vector3(0.44, 0.5, -0.08), "trim", "metal", "ArmR", {"glow": true}],
		["box", Vector3(0.26, 0.34, 0.06), Vector3(-0.3, -0.06, -0.26), LEATHER, "cloth", null, {"rot": Vector3(0, 0, 8)}],
		["box", Vector3(0.36, 0.06, 0.05), Vector3(0, -0.34, -0.28), "trim", "cloth"],
	],
	"healer": MAXIMUM_HUMAN + [
		["box", Vector3(0.08, 0.26, 0.05), Vector3(0, 0.1, -0.34), Color(0.85, 0.2, 0.2), "cloth"],
		["box", Vector3(0.26, 0.08, 0.05), Vector3(0, 0.1, -0.34), Color(0.85, 0.2, 0.2), "cloth"],
		["disc", Vector2(0.3, 0.06), Vector3(0, 0.72, -0.06), CREAM, "cloth", "Head"],
		["ball", Vector2(0.08, 0.08), Vector3(-0.42, 0.22, 0.08), Color(0.4, 0.95, 0.55), "metal", "ArmL", {"glow": true}],
	],
	"shield": [
		["box", Vector3(0.08, 0.9, 0.06), Vector3(-0.3, -0.08, -0.56), "trim", "metal", "ArmL"],
		["box", Vector3(0.56, 0.08, 0.06), Vector3(-0.3, -0.08, -0.56), "trim", "metal", "ArmL"],
		["ball", Vector2(0.12, 0.12), Vector3(-0.3, -0.08, -0.58), DARK, "metal", "ArmL"],
		["cone", Vector2(0.1, 0.26), Vector3(0, 0.86, 0), "trim", "metal", "Head"],
		["box", Vector3(0.4, 0.1, 0.07), Vector3(0, 0.34, -0.3), STEEL, "scale"],
		["box", Vector3(0.4, 0.1, 0.07), Vector3(0, -0.08, -0.3), DARK, "scale"],
		["disc", Vector2(0.26, 0.07), Vector3(-0.15, -0.42, 0), STEEL, "metal", "LegL"],
		["disc", Vector2(0.26, 0.07), Vector3(0.15, -0.42, 0), STEEL, "metal", "LegR"],
		["ball", Vector2(0.09, 0.09), Vector3(0.4, 0.22, 0), "trim", "metal", "ArmR"],
		["box", Vector3(0.34, 0.26, 0.06), Vector3(0, 0.12, 0.34), STEEL, "scale"],
		["capsule", Vector2(0.05, 0.32), Vector3(-0.3, 0.34, 0.3), LEATHER, "cloth", null, {"rot": Vector3(0, 0, 20)}],
		["ball", Vector2(0.08, 0.08), Vector3(0, 0.58, -0.28), "trim", "metal", "Head"],
	],
	"bomber": MAXIMUM_HUMAN + [
		["disc", Vector2(0.16, 0.07), Vector3(-0.1, 0.68, -0.26), Color(0.5, 0.85, 1.0), "metal", "Head", {"rot": Vector3(90, 0, 0)}],
		["disc", Vector2(0.16, 0.07), Vector3(0.1, 0.68, -0.26), Color(0.5, 0.85, 1.0), "metal", "Head", {"rot": Vector3(90, 0, 0)}],
		["ball", Vector2(0.09, 0.09), Vector3(0.48, 0.18, -0.12), Color(1, 0.6, 0.2), "metal", "ArmR", {"glow": true}],
		["box", Vector3(0.38, 0.08, 0.06), Vector3(0, -0.3, -0.3), DARK, "cloth"],
	],
	"stag": [
		["ball", Vector2(0.16, 0.14), Vector3(-0.28, -0.42, -0.3), "shade", "fur"],
		["ball", Vector2(0.16, 0.14), Vector3(0.28, -0.42, -0.3), "shade", "fur"],
		["box", Vector3(0.24, 0.06, 0.1), Vector3(0, 0.42, -0.7), "trim", "fur"],
	],
	"fawn": [
		["ball", Vector2(0.08, 0.08), Vector3(0, -0.08, -0.34), CREAM, "fur"],
		["ball", Vector2(0.12, 0.1), Vector3(-0.2, -0.44, 0.32), "shade", "fur"],
		["ball", Vector2(0.12, 0.1), Vector3(0.2, -0.44, 0.32), "shade", "fur"],
	],
	"boar": [
		["ball", Vector2(0.18, 0.14), Vector3(-0.3, -0.62, -0.3), LEATHER, "fur"],
		["ball", Vector2(0.18, 0.14), Vector3(0.3, -0.62, 0.4), LEATHER, "fur"],
		["box", Vector3(0.3, 0.06, 0.08), Vector3(0, -0.02, -0.76), "trim", "fur"],
	],
}

static func parts_maximum(id: String) -> Array:
	return parts_ultra(id) + MAXIMUM_EXTRA.get(id, MAXIMUM_EXTRA["unknown"])

## Shared across every body, so a crowd builds no new meshes. Keyed by
## shape and size; segment counts stay low for frame rate.
static var _meshes := {}
## Emissive copies of the shared materials, keyed by kind and tint.
static var _glow_materials := {}

## Unknown ids wear the plain human, so a new type is never invisible.
static func parts(id: String) -> Array:
	if BODIES.has(id):
		return BODIES[id]
	match id:
		"player":
			return CORE + HEAD + HAIR + [
				["box", Vector3(0.42, 0.52, 0.2), Vector3(0, 0.1, 0.36), "shade", "cloth"],
				["box", Vector3(0.3, 0.34, 0.06), Vector3(0, 0.16, -0.25), "trim", "cloth"],
				["ball", Vector2(0.24, 0.18), Vector3(-0.37, 0.36, 0), "shade", "cloth", "ArmL"],
				["ball", Vector2(0.24, 0.18), Vector3(0.37, 0.36, 0), "shade", "cloth", "ArmR"],
				["box", Vector3(0.21, 0.14, 0.3), Vector3(-0.15, -0.73, -0.04), LEATHER, "cloth", "LegL"],
				["box", Vector3(0.21, 0.14, 0.3), Vector3(0.15, -0.73, -0.04), LEATHER, "cloth", "LegR"],
			]
		"grunt":
			return CORE_HEAVY + HEAD + [
				["ball", Vector2(0.48, 0.36), Vector3(0, 0.72, 0.02), STEEL, "scale", "Head"],
				["disc", Vector2(0.47, 0.1), Vector3(0, 0.66, 0), DARK, "metal", "Head"],
				["box", Vector3(0.3, 0.07, 0.05), Vector3(0, 0.66, -0.22), "trim", "metal", "Head", {"glow": true}],
				["ball", Vector2(0.34, 0.24), Vector3(-0.4, 0.38, 0), STEEL, "scale", "ArmL"],
				["ball", Vector2(0.34, 0.24), Vector3(0.4, 0.38, 0), STEEL, "scale", "ArmR"],
				["box", Vector3(0.44, 0.42, 0.08), Vector3(0, 0.14, -0.29), "trim", "scale"],
				["box", Vector3(0.46, 0.44, 0.07), Vector3(0, 0.14, 0.3), STEEL, "scale"],
			]
		"climber":
			return CORE + HEAD + [
				["ball", Vector2(0.5, 0.48), Vector3(0, 0.64, 0.09), "trim", "cloth", "Head"],
				["disc", Vector2(0.36, 0.09), Vector3(0, 0.16, 0.34), ROPE, "thatch", null, {"rot": Vector3(90, 0, 0)}],
				["disc", Vector2(0.22, 0.09), Vector3(0, 0.16, 0.4), ROPE, "thatch", null, {"rot": Vector3(90, 0, 0)}],
				["ball", Vector2(0.17, 0.17), Vector3(-0.36, -0.3, 0), LEATHER, "cloth", "ArmL"],
				["ball", Vector2(0.17, 0.17), Vector3(0.36, -0.3, 0), LEATHER, "cloth", "ArmR"],
				["ball", Vector2(0.18, 0.2), Vector3(0.2, -0.22, 0.26), CREAM, "cloth"],
			]
		"archer":
			return CORE + HEAD + [
				["cone", Vector2(0.54, 0.4), Vector3(0, 0.84, 0), "trim", "cloth", "Head"],
				["disc", Vector2(0.5, 0.07), Vector3(0, 0.73, 0), "shade", "cloth", "Head"],
				["capsule", Vector2(0.2, 0.58), Vector3(0.16, 0.16, 0.34), LEATHER, "plank", null, {"rot": Vector3(0, 0, -18)}],
				["box", Vector3(0.05, 0.16, 0.1), Vector3(0.22, 0.5, 0.34), "trim", "cloth", null, {"rot": Vector3(0, 0, -18)}],
				["box", Vector3(0.05, 0.16, 0.1), Vector3(0.3, 0.48, 0.34), "trim", "cloth", null, {"rot": Vector3(0, 0, -18)}],
				["box", Vector3(0.18, 0.3, 0.21), Vector3(-0.36, -0.1, 0), LEATHER, "plank", "ArmL"],
				["box", Vector3(0.12, 0.55, 0.05), Vector3(0, 0.12, -0.27), "shade", "cloth", null, {"rot": Vector3(0, 0, 35)}],
			]
		"mage":
			return CORE + HEAD + [
				["cone", Vector2(0.52, 0.72), Vector3(0, 1.0, 0.02), "trim", "cloth", "Head", {"rot": Vector3(-8, 0, 0)}],
				["disc", Vector2(0.62, 0.06), Vector3(0, 0.7, 0), "shade", "cloth", "Head"],
				["cone", Vector2(0.3, 0.5), Vector3(0, 0.34, -0.16), Color(0.9, 0.9, 0.88), "fur", "Head", {"rot": Vector3(180, 0, 0)}],
				["cone", Vector2(0.78, 0.72), Vector3(0, -0.42, 0), "shade", "cloth"],
				["capsule", Vector2(0.07, 1.5), Vector3(0.44, 0.1, -0.08), LEATHER, "plank", "ArmR"],
				["ball", Vector2(0.2, 0.2), Vector3(0.44, 0.92, -0.08), "trim", "metal", "ArmR", {"glow": true}],
				["box", Vector3(0.14, 0.62, 0.05), Vector3(0, 0.08, -0.27), "trim", "cloth", null, {"rot": Vector3(0, 0, 30)}],
			]
		"healer":
			return CORE + HEAD + [
				["ball", Vector2(0.5, 0.48), Vector3(0, 0.66, 0.09), CREAM, "cloth", "Head"],
				["box", Vector3(0.13, 0.4, 0.05), Vector3(0, 0.12, -0.28), Color(0.30, 0.72, 0.38), "cloth"],
				["box", Vector3(0.34, 0.13, 0.05), Vector3(0, 0.16, -0.28), Color(0.30, 0.72, 0.38), "cloth"],
				["box", Vector3(0.13, 0.4, 0.05), Vector3(0, 0.12, 0.28), Color(0.30, 0.72, 0.38), "cloth"],
				["box", Vector3(0.34, 0.13, 0.05), Vector3(0, 0.16, 0.28), Color(0.30, 0.72, 0.38), "cloth"],
				["box", Vector3(0.3, 0.34, 0.18), Vector3(-0.42, -0.18, 0.08), LEATHER, "cloth", "ArmL"],
				["ball", Vector2(0.16, 0.2), Vector3(0.4, -0.34, -0.1), Color(0.4, 0.95, 0.55), "metal", "ArmR", {"glow": true}],
			]
		"shield":
			return CORE_HEAVY + HEAD + [
				["box", Vector3(0.78, 1.15, 0.09), Vector3(-0.3, -0.08, -0.42), STEEL, "scale", "ArmL"],
				["box", Vector3(0.62, 0.98, 0.05), Vector3(-0.3, -0.08, -0.48), "trim", "scale", "ArmL"],
				["disc", Vector2(0.3, 0.1), Vector3(-0.3, -0.02, -0.52), STEEL, "metal", "ArmL", {"rot": Vector3(90, 0, 0)}],
				["ball", Vector2(0.48, 0.38), Vector3(0, 0.74, 0.02), STEEL, "scale", "Head"],
				["box", Vector3(0.3, 0.07, 0.05), Vector3(0, 0.66, -0.22), "trim", "metal", "Head", {"glow": true}],
				["ball", Vector2(0.34, 0.24), Vector3(-0.4, 0.38, 0), STEEL, "scale", "ArmL"],
				["ball", Vector2(0.34, 0.24), Vector3(0.4, 0.38, 0), STEEL, "scale", "ArmR"],
			]
		"bomber":
			return CORE + HEAD + [
				["disc", Vector2(0.52, 0.72), Vector3(0, 0.14, 0.36), LEATHER, "plank"],
				["ball", Vector2(0.3, 0.3), Vector3(-0.14, 0.56, 0.36), DARK, "metal"],
				["ball", Vector2(0.3, 0.3), Vector3(0.16, 0.6, 0.34), DARK, "metal"],
				["ball", Vector2(0.34, 0.34), Vector3(0.42, -0.36, -0.12), DARK, "metal", "ArmR"],
				["capsule", Vector2(0.045, 0.2), Vector3(0.42, -0.12, -0.12), ROPE, "thatch", "ArmR", {"rot": Vector3(0, 0, -24)}],
				["box", Vector3(0.38, 0.12, 0.08), Vector3(0, 0.68, -0.18), DARK, "metal", "Head"],
				["box", Vector3(0.44, 0.58, 0.06), Vector3(0, -0.02, -0.27), LEATHER, "cloth"],
			]
	return CORE + HEAD + HAIR

## Returns the Rig node holding every part, for the animators.
## Calling apply() twice on one visual stacks two rigs; clear the
## old one first. Variant
## picks the skin tone, hair colour and trim shade: the same variant
## always looks the same. Variant -1 derives from the visual node, so
## a crowd varies body to body; the player keeps variant 0 so the hero
## does not change face on respawn. Cosmetic only either way.
static func apply(visual: Node3D, id: String, color: Color, variant: int = -1) -> Node3D:
	if variant < 0:
		variant = 0 if id == "player" else absi(visual.get_instance_id())
	var look := _look(variant)
	var rig := Node3D.new()
	rig.name = "Rig"
	# Animal sizes: rabbit and bat half, bear half again bigger.
	# Visual only; collision stays standard.
	var body_scale := {"critter": 0.5, "bat": 0.5, "beast": 1.5}.get(id, 1.0)
	rig.scale = Vector3.ONE * body_scale
	rig.position.y = -0.8 * (1.0 - body_scale)
	visual.add_child(rig)
	for part in (parts_maximum(id) if quality == "maximum" else parts_ultra(id) if quality == "ultra" else parts_best(id) if quality == "best" else parts(id)):
		var node := MeshInstance3D.new()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.mesh = _mesh(part[0], part[1])
		node.position = part[2]
		var tint := _tint(part[3], color, look)
		var flags: Dictionary = part[6] if part.size() > 6 else {}
		if flags.get("glow", false):
			node.material_override = _glow_material(part[4], tint)
		else:
			node.material_override = Textures.material(part[4], tint, 2.0, false)
		if flags.has("rot"):
			node.rotation_degrees = flags["rot"]
		var parent := rig
		if part.size() > 5 and part[5] is String:
			parent = rig.get_node_or_null(part[5])
			if parent == null:
				parent = Node3D.new()
				parent.name = part[5]
				parent.position = JOINTS[part[5]]
				parent.set_meta("rest", parent.position)
				rig.add_child(parent)
			node.position -= parent.position
		parent.add_child(node)
	return rig

## [skin, hair, trim jitter] for one variant. Steps are coprime with
## the palette sizes, so neighbouring variants never share a tone.
static func _look(variant: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = variant * 1000003 + 7919
	return [
		SKIN_TONES[posmod(variant * 5 + 2, SKIN_TONES.size())],
		HAIR_COLOURS[posmod(variant * 3 + 1, HAIR_COLOURS.size())],
		0.92 + 0.02 * float(rng.randi_range(0, 8)),
	]

static func _tint(slot: Variant, color: Color, look: Array) -> Color:
	if slot == null:
		return color
	if slot is Color:
		return slot
	match slot:
		"skin":
			return look[0]
		"hair":
			return look[1]
		"shade":
			return color.darkened(0.45)
	var trim := color.lightened(0.18)
	var jitter: float = look[2]
	return Color(minf(trim.r * jitter, 1.0), minf(trim.g * jitter, 1.0),
		minf(trim.b * jitter, 1.0), trim.a)

## Emissive copy of a shared material. The shared one is never mutated,
## so a glowing lens cannot light up every metal part in the scene.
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

extends RefCounted
## Pantheon identity pass, Micheal's roster. Gender and class
## specific palettes, hair/headgear/accessory silhouettes, and
## idle flavor per class. Distinct at a glance in lineup.

const ROSTER := {
	"shield": {"name": "Atlas", "gender": "m", "role": "tank",
		"primary": Color(0.72, 0.52, 0.20), "accent": Color(1.0, 0.80, 0.35),
		"hair": Color(0.25, 0.18, 0.12), "gear": "globe_crown",
		"idle": "planted"},
	"archer": {"name": "Artemis", "gender": "f", "role": "hunt",
		"primary": Color(0.20, 0.55, 0.32), "accent": Color(0.85, 0.95, 0.70),
		"hair": Color(0.55, 0.32, 0.15), "gear": "moon_circlet",
		"idle": "scan"},
	"climber": {"name": "Zephyr", "gender": "nb", "role": "wind acrobat",
		"primary": Color(0.45, 0.80, 0.85), "accent": Color(0.95, 1.0, 1.0),
		"hair": Color(0.85, 0.90, 0.95), "gear": "wind_scarf",
		"idle": "bounce"},
	"bomber": {"name": "Vulcan", "gender": "m", "role": "forge",
		"primary": Color(0.55, 0.25, 0.12), "accent": Color(1.0, 0.55, 0.15),
		"hair": Color(0.15, 0.12, 0.10), "gear": "forge_goggles",
		"idle": "stoke"},
	"mage": {"name": "Merlin", "gender": "m", "role": "wizard",
		"primary": Color(0.35, 0.20, 0.75), "accent": Color(0.70, 0.50, 1.0),
		"hair": Color(0.85, 0.85, 0.88), "gear": "wizard_hat",
		"idle": "ponder"},
	"healer": {"name": "Vesta", "gender": "f", "role": "hearth",
		"primary": Color(0.97, 0.96, 0.93), "accent": Color(0.30, 0.72, 0.38),
		"hair": Color(0.45, 0.20, 0.10), "gear": "hearth_wreath",
		"idle": "tend"},
	"phantom": {"name": "Lilith", "gender": "f", "role": "vampire",
		"primary": Color(0.30, 0.08, 0.22), "accent": Color(0.85, 0.15, 0.30),
		"hair": Color(0.08, 0.05, 0.10), "gear": "bat_wings",
		"idle": "prowl"},
	"monk": {"name": "Wukong", "gender": "m", "role": "monkey",
		"primary": Color(0.85, 0.55, 0.15), "accent": Color(0.95, 0.85, 0.30),
		"hair": Color(0.50, 0.32, 0.15), "gear": "golden_circlet",
		"idle": "scratch"},
	"starfall": {"name": "Hyperion", "gender": "m", "role": "titan light",
		"primary": Color(0.90, 0.75, 0.35), "accent": Color(1.0, 0.95, 0.70),
		"hair": Color(0.95, 0.80, 0.40), "gear": "sun_halo",
		"idle": "radiate"},
}

## Pass2 deep detail: skin tone, clothing layers, grip, impact.
const DETAIL := {
	"shield": {"skin": Color(0.72, 0.52, 0.38), "layer": "bronze cuirass + pteruges skirt", "grip": "shield_forward", "impact": 1.5, "lean": -0.08, "swing": 0.55, "bounce": 0.0},
	"archer": {"skin": Color(0.88, 0.68, 0.52), "layer": "leaf tunic + quiver strap", "grip": "draw_stance", "impact": 0.9, "lean": 0.14, "swing": 0.95, "bounce": 0.03},
	"climber": {"skin": Color(0.80, 0.62, 0.48), "layer": "wind wraps + scarf tail", "grip": "open_claws", "impact": 0.8, "lean": 0.28, "swing": 1.35, "bounce": 0.10},
	"bomber": {"skin": Color(0.62, 0.44, 0.32), "layer": "forge apron + tool belt", "grip": "heft_two_hand", "impact": 1.6, "lean": 0.10, "swing": 0.65, "bounce": 0.0},
	"mage": {"skin": Color(0.90, 0.74, 0.60), "layer": "star robe + beard sway", "grip": "staff_ponder", "impact": 1.1, "lean": 0.05, "swing": 0.60, "bounce": 0.01},
	"healer": {"skin": Color(0.98, 0.96, 0.94), "layer": "white dress, green and brown trim", "grip": "tend_open_palms", "impact": 0.7, "lean": 0.08, "swing": 0.75, "bounce": 0.02},
	"phantom": {"skin": Color(0.92, 0.82, 0.80), "layer": "wine corset + bat cape", "grip": "claw_prowl", "impact": 1.0, "lean": 0.32, "swing": 1.15, "bounce": 0.04},
	"monk": {"skin": Color(0.78, 0.58, 0.40), "layer": "tiger vest + tail sash", "grip": "staff_spin", "impact": 1.2, "lean": 0.18, "swing": 1.45, "bounce": 0.12},
	"starfall": {"skin": Color(0.95, 0.78, 0.55), "layer": "sun plate + light mantle", "grip": "radiate_open", "impact": 1.4, "lean": -0.05, "swing": 0.70, "bounce": 0.02},
}

static func detail(class_id: String) -> Dictionary:
	return DETAIL.get(class_id, {})

static func identity(class_id: String) -> Dictionary:
	return ROSTER.get(class_id, {})

static func _piece(size: Vector3, pos: Vector3, color: Color,
		rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	# Rounded organic forms, Micheal: capsule/sphere bevels,
	# not mechanical blocky boxes. Sphere scaled to piece size.
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 24
	sphere.rings = 16
	mesh.mesh = sphere
	mesh.scale = size
	var mat := StandardMaterial3D.new()
	# Fidelity materials, Micheal: proper shading not finger
	# painting. Metallic/roughness by luminance, AO-friendly
	# darkened albedo, rim via emission complementary lift.
	mat.albedo_color = color.darkened(0.08)
	mat.metallic = 0.55 if color.get_luminance() > 0.45 else 0.15
	mat.roughness = 0.38 if color.get_luminance() > 0.45 else 0.72
	mat.emission_enabled = true
	mat.emission = color.lightened(0.25)
	mat.emission_energy_multiplier = 0.18
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mesh.material_override = mat
	mesh.position = pos
	mesh.rotation = rot
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

## Attach the class silhouette to the player visual. Head sits
## near y 1.0 in visual space.
static func attach(visual: Node3D, class_id: String) -> int:
	var id: Dictionary = identity(class_id)
	if id.is_empty():
		return 0
	var accent: Color = id["accent"]
	var hair: Color = id["hair"]
	var pieces := 0
	# Hair cap in class hair color, gender silhouette via length.
	var long_hair: bool = id["gender"] == "f"
	visual.add_child(_piece(Vector3(0.46, 0.18, 0.46),
		Vector3(0, 1.08, 0.03), hair))
	pieces += 1
	if long_hair:
		visual.add_child(_piece(Vector3(0.44, 0.55, 0.14),
			Vector3(0, 0.78, 0.24), hair))
		pieces += 1
	var det: Dictionary = detail(class_id)
	# Layered clothing: torso layer, belt, boots, skin-tone forearms.
	visual.add_child(_piece(Vector3(0.58, 0.62, 0.40),
		Vector3(0, 0.42, 0), id["primary"]))
	visual.add_child(_piece(Vector3(0.60, 0.14, 0.42),
		Vector3(0, 0.10, 0), accent))
	visual.add_child(_piece(Vector3(0.22, 0.16, 0.30),
		Vector3(-0.18, -0.62, -0.04), Color(0.25, 0.18, 0.12)))
	visual.add_child(_piece(Vector3(0.22, 0.16, 0.30),
		Vector3(0.18, -0.62, -0.04), Color(0.25, 0.18, 0.12)))
	visual.add_child(_piece(Vector3(0.16, 0.42, 0.16),
		Vector3(-0.42, 0.38, 0), det.get("skin", Color(0.85, 0.65, 0.5))))
	visual.add_child(_piece(Vector3(0.16, 0.42, 0.16),
		Vector3(0.42, 0.38, 0), det.get("skin", Color(0.85, 0.65, 0.5))))
	pieces += 6
	# Sexy pass richer: shoulder pads, chest emblem, trim skirt.
	visual.add_child(_piece(Vector3(0.30, 0.18, 0.34),
		Vector3(-0.40, 0.68, 0), accent))
	visual.add_child(_piece(Vector3(0.30, 0.18, 0.34),
		Vector3(0.40, 0.68, 0), accent))
	visual.add_child(_piece(Vector3(0.20, 0.20, 0.06),
		Vector3(0, 0.48, -0.24), accent))
	visual.add_child(_piece(Vector3(0.62, 0.28, 0.44),
		Vector3(0, -0.08, 0), id["primary"]))
	pieces += 4
	# Face detail pass: glowing accent eyes, brow, cheek blush,
	# pretty at distance, gendered lashes for female roster.
	visual.add_child(_piece(Vector3(0.09, 0.09, 0.05),
		Vector3(-0.11, 0.98, -0.24), accent))
	visual.add_child(_piece(Vector3(0.09, 0.09, 0.05),
		Vector3(0.11, 0.98, -0.24), accent))
	visual.add_child(_piece(Vector3(0.34, 0.05, 0.05),
		Vector3(0, 1.08, -0.24), hair))
	visual.add_child(_piece(Vector3(0.12, 0.07, 0.04),
		Vector3(-0.18, 0.88, -0.23), Color(0.95, 0.55, 0.50)))
	visual.add_child(_piece(Vector3(0.12, 0.07, 0.04),
		Vector3(0.18, 0.88, -0.23), Color(0.95, 0.55, 0.50)))
	pieces += 5
	if long_hair:
		visual.add_child(_piece(Vector3(0.13, 0.04, 0.04),
			Vector3(-0.11, 1.04, -0.25), Color(0.10, 0.08, 0.10)))
		visual.add_child(_piece(Vector3(0.13, 0.04, 0.04),
			Vector3(0.11, 1.04, -0.25), Color(0.10, 0.08, 0.10)))
		visual.add_child(_piece(Vector3(0.14, 0.05, 0.04),
			Vector3(0, 0.80, -0.24), Color(0.85, 0.30, 0.38)))
		pieces += 3
	# Gradient shading: dark base strip + light highlight strip,
	# complementary accent rim on shoulders.
	visual.add_child(_piece(Vector3(0.60, 0.20, 0.42),
		Vector3(0, 0.18, 0), id["primary"].darkened(0.35)))
	visual.add_child(_piece(Vector3(0.60, 0.16, 0.42),
		Vector3(0, 0.66, 0), id["primary"].lightened(0.30)))
	pieces += 2
	# Skin pass2: cape/mantle back layer, sash diagonal, trim hem.
	visual.add_child(_piece(Vector3(0.62, 0.85, 0.08),
		Vector3(0, 0.35, 0.30), id["primary"]))
	visual.add_child(_piece(Vector3(0.16, 0.75, 0.06),
		Vector3(0, 0.42, -0.25), accent, Vector3(0, 0, 0.6)))
	visual.add_child(_piece(Vector3(0.64, 0.10, 0.46),
		Vector3(0, -0.20, 0), accent))
	pieces += 3
	# Skin pass3: signature prop silhouette per gear family.
	visual.add_child(_piece(Vector3(0.08, 0.55, 0.08),
		Vector3(0.52, 0.45, 0.18), accent, Vector3(0.3, 0, -0.2)))
	visual.add_child(_piece(Vector3(0.18, 0.18, 0.18),
		Vector3(0.58, 0.78, 0.12), accent))
	pieces += 2
	match str(id["gear"]):
		"globe_crown":
			visual.add_child(_piece(Vector3(0.55, 0.12, 0.55),
				Vector3(0, 1.22, 0), accent))
			visual.add_child(_piece(Vector3(0.30, 0.30, 0.30),
				Vector3(0, 1.42, 0), Color(0.35, 0.65, 0.85)))
			pieces += 2
		"moon_circlet":
			visual.add_child(_piece(Vector3(0.50, 0.08, 0.50),
				Vector3(0, 1.16, 0), accent))
			visual.add_child(_piece(Vector3(0.10, 0.28, 0.06),
				Vector3(0, 1.36, -0.18), accent))
			pieces += 2
		"wind_scarf":
			visual.add_child(_piece(Vector3(0.14, 0.70, 0.30),
				Vector3(0.30, 0.75, 0.28), accent, Vector3(0.4, 0, -0.3)))
			visual.add_child(_piece(Vector3(0.52, 0.10, 0.52),
				Vector3(0, 1.14, 0), accent))
			visual.add_child(_piece(Vector3(0.10, 0.34, 0.06),
				Vector3(-0.28, 1.30, 0), accent, Vector3(0, 0, 0.5)))
			pieces += 3
		"forge_goggles":
			visual.add_child(_piece(Vector3(0.46, 0.14, 0.10),
				Vector3(0, 1.02, -0.22), accent))
			visual.add_child(_piece(Vector3(0.40, 0.34, 0.12),
				Vector3(0, 0.72, -0.24), hair))
			visual.add_child(_piece(Vector3(0.56, 0.16, 0.44),
				Vector3(0, 0.62, 0), accent))
			pieces += 3
		"wizard_hat":
			visual.add_child(_piece(Vector3(0.70, 0.08, 0.70),
				Vector3(0, 1.18, 0), id["primary"]))
			visual.add_child(_piece(Vector3(0.34, 0.62, 0.34),
				Vector3(0.06, 1.50, 0), id["primary"], Vector3(0, 0, 0.18)))
			pieces += 2
		"hearth_wreath":
			visual.add_child(_piece(Vector3(0.54, 0.10, 0.54),
				Vector3(0, 1.18, 0), Color(0.35, 0.60, 0.30)))
			visual.add_child(_piece(Vector3(0.12, 0.12, 0.12),
				Vector3(0, 1.30, -0.22), accent))
			pieces += 2
		"bat_wings":
			visual.add_child(_piece(Vector3(0.85, 0.45, 0.06),
				Vector3(-0.55, 0.85, 0.30), id["primary"],
				Vector3(0, 0.5, 0.45)))
			visual.add_child(_piece(Vector3(0.85, 0.45, 0.06),
				Vector3(0.55, 0.85, 0.30), id["primary"],
				Vector3(0, -0.5, -0.45)))
			pieces += 2
		"golden_circlet":
			visual.add_child(_piece(Vector3(0.50, 0.10, 0.50),
				Vector3(0, 1.14, 0), accent))
			visual.add_child(_piece(Vector3(0.10, 0.45, 0.10),
				Vector3(0.34, 0.70, 0.30), hair, Vector3(0.7, 0, -0.5)))
			pieces += 2
		"sun_halo":
			visual.add_child(_piece(Vector3(0.62, 0.07, 0.62),
				Vector3(0, 1.38, 0), accent))
			visual.add_child(_piece(Vector3(0.10, 0.30, 0.06),
				Vector3(0, 1.58, 0), accent))
			visual.add_child(_piece(Vector3(0.70, 0.50, 0.08),
				Vector3(0, 0.55, 0.28), accent))
			pieces += 3
	return pieces

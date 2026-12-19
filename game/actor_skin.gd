extends RefCounted
## Actor skins from the Hero character creator presets
## (Micheal, 2026-12-18: "If you love it, send it. I love it.").
## All nine pantheon classes wear their creator preset, player
## and rivals alike; the default/farm body wears scavenger.
## Creator vendored whole in addons/character_creator (with
## its ui_kit dependency); this adapter is the only seam.
##
## Lag law: creator bodies are ~93-125 meshes at low tier vs
## ~40 for the old primitive skin, so rivals build low, the
## one player body builds medium, shadows stay OFF on actor
## parts (blob shadows ground them, same as the old skin),
## and small detail parts cull at 20 m, mid parts at 32 m.
## Act-build culling still caps whole actors at 44 m.

const Creator := preload(
	"res://addons/character_creator/character_creator.gd")

const PRESET_FOR := {
	"shield": "atlas", "archer": "artemis", "climber": "zephyr",
	"bomber": "vulcan", "mage": "merlin", "healer": "vesta",
	"phantom": "lilith", "monk": "wukong", "starfall": "hyperion",
}
## Actors stand at creator-native scale, sized to the
## farm they live on (Micheal, 2026-12-18: "the scaling
## is still minime... scale me to the door and mailbox
## and plot"). At 0.85 the farm body topped out at
## 1.61 m against a mailbox top at 1.43 m, a 1.0 m
## fence, a 1.4 m plot bed, and a 2.2 m wide hut door
## under a 3.4-3.8 m wall: a mini-me among props. At
## 1.0 the farm body stands ~1.90 m, mailbox top at the
## shoulder, fence at the hip, plot bed at the knee,
## door a door. Rival HP bars at 2.15 m stay clear of
## heads. Feet stay at body ground: visual origin +0.85.
const ACTOR_SCALE := 1.0
const VISUAL_LIFT := 0.85
## Proportions (Micheal, 2026-12-18, corrected same day):
## every actor, player and rivals in matches and the farm
## body alike, keeps the original character size with a
## bit more body, shoulders, and hips, and shorter legs.
## Creator "height" is a uniform root scale, so touching
## it shrinks the whole person; it stays untouched here.
## Leg length has its own factor, separate from limb, so
## arms, torso, and head keep their original size.
const LEG_FACTOR := 0.88
const BUILD_FACTOR := 1.08
const SHOULDER_FACTOR := 1.10
const HIP_FACTOR := 1.10

static func proportioned(data: Dictionary) -> Dictionary:
	var d := Creator.normalize(data)
	var body: Dictionary = d["body"]
	body["leg"] = float(body["leg"]) * LEG_FACTOR
	body["build"] = float(body["build"]) * BUILD_FACTOR
	body["shoulder"] = float(body["shoulder"]) \
		* SHOULDER_FACTOR
	body["hip"] = float(body["hip"]) * HIP_FACTOR
	return Creator.normalize(d)

static func preset_for(archetype: String) -> String:
	return str(PRESET_FOR.get(archetype, ""))

## Build the preset body under visual (the +0.85 origin node
## player/rival already turn toward facing). Returns the
## Character root for LimbAnim.rig, or null for archetypes
## with no preset (grunt keeps the primitive skin).
static func apply(visual: Node3D, archetype: String,
		tier: String = "low") -> Node3D:
	var preset := preset_for(archetype)
	if preset == "":
		return null
	return apply_preset(visual, preset, tier)

static func apply_preset(visual: Node3D, preset: String,
		tier: String = "low") -> Node3D:
	return apply_data(visual, Creator.preset_data(preset),
		tier, preset)

## Build from creator data directly: the vessel and mantle
## path (game/vessel.gd). Same lag bounds as presets.
static func apply_data(visual: Node3D, data: Dictionary,
		tier: String = "low", tag: String = "") -> Node3D:
	var shaped := proportioned(data)
	var body: Node3D = Creator.build(shaped, tier)
	body.name = "Character"
	body.position.y = -VISUAL_LIFT
	body.scale = body.scale * ACTOR_SCALE
	body.set_meta("actor_preset", tag)
	body.set_meta("actor_tier", tier)
	body.set_meta("actor_data", shaped)
	visual.add_child(body)
	_bound_render_cost(body)
	return body

## Shadow off everywhere on the actor; detail culling by part
## size so a converged center does not draw every rivet at
## 40 m. Big silhouette parts keep the full actor range.
## Cape/scarf/ribbon sheets are silhouette, never detail:
## their thin AABBs culled Vex's wings at close range on
## phone (Micheal 2026-12-19). Every part also carries a
## frustum margin so a rotated joint never pops a limb.
static func _bound_render_cost(body: Node3D) -> void:
	var stack: Array = [body]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			mi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = maxf(mi.extra_cull_margin, 1.5)
			# Sibling sheets auto-rename (WindRibbon2...),
			# so match the prefix, never the exact name.
			if str(mi.name).begins_with("WindRibbon") \
					or str(mi.name) in ["ScarfTail", "Cape"]:
				mi.visibility_range_end = 0.0
			elif mi.mesh != null:
				var size: Vector3 = mi.mesh.get_aabb().size \
					* mi.scale.abs() * ACTOR_SCALE
				var biggest := maxf(size.x, maxf(size.y, size.z))
				if biggest < 0.18:
					mi.visibility_range_end = 20.0
					mi.visibility_range_end_margin = 4.0
				elif biggest < 0.45:
					mi.visibility_range_end = 32.0
					mi.visibility_range_end_margin = 6.0
		stack.append_array(node.get_children())

static func mesh_count(body: Node) -> int:
	var n := 0
	var stack: Array = [body]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			n += 1
		stack.append_array(node.get_children())
	return n

extends SceneTree
## Micheal 2026-12-18, corrected same day: all actors
## (player and rivals in matches, farm body same across
## the board) keep the original character size, gain a
## bit more body, shoulders, and hips, and get shorter
## legs. Creator "height" is a uniform root scale and
## must stay untouched; shrinking it shrank everybody.
## Scale law (same day, later): actors stand at creator
## scale 1.0, sized to the farm props: mailbox top
## 1.43 m at the shoulder, 1.0 m fence at the hip,
## 1.4 m plot bed at the knee, 2.2 m hut door a door.
## At 0.85 the farm body was 1.61 m, a mini-me.
## Run: godot --headless -s tests/test_actor_proportions.gd

const ActorSkin := preload("res://game/actor_skin.gd")
const Creator := preload(
	"res://addons/character_creator/character_creator.gd")
const Vessel := preload("res://game/vessel.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _aabb(node: Node) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D \
				and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			var box: AABB = mi.global_transform \
				* mi.mesh.get_aabb()
			out = box if first else out.merge(box)
			first = false
		stack.append_array(n.get_children())
	return out

func _init() -> void:
	await process_frame
	check("actors at creator scale, no mini-me shrink",
		is_equal_approx(ActorSkin.ACTOR_SCALE, 1.0))
	check("factors shorter legs broader body",
		ActorSkin.LEG_FACTOR < 1.0
		and ActorSkin.BUILD_FACTOR > 1.0
		and ActorSkin.SHOULDER_FACTOR > 1.0
		and ActorSkin.HIP_FACTOR > 1.0)
	# Every preset and the plain farm vessel shape the same:
	# original height and limb (arms), shorter legs, wider
	# build, shoulders, and hips.
	var shaped_ok := true
	var detail := []
	for preset in Creator.PRESETS:
		var raw: Dictionary = Creator.normalize(
			Creator.preset_data(preset))["body"]
		var shaped: Dictionary = ActorSkin.proportioned(
			Creator.preset_data(preset))["body"]
		if not (is_equal_approx(float(shaped["height"]),
					float(raw["height"]))
				and is_equal_approx(float(shaped["limb"]),
					float(raw["limb"]))
				and float(shaped["leg"]) < float(raw["leg"])
				and float(shaped["build"]) > float(raw["build"])
				and float(shaped["shoulder"])
					> float(raw["shoulder"])
				and float(shaped["hip"]) > float(raw["hip"])):
			shaped_ok = false
			detail.append([preset, raw, shaped])
	var farm_raw: Dictionary = Creator.normalize(
		Vessel.farm_data({}))["body"]
	var farm_shaped: Dictionary = ActorSkin.proportioned(
		Vessel.farm_data({}))["body"]
	check("all presets and farm vessel original size short legs",
		shaped_ok
		and is_equal_approx(float(farm_shaped["height"]),
			float(farm_raw["height"]))
		and is_equal_approx(float(farm_shaped["limb"]),
			float(farm_raw["limb"]))
		and float(farm_shaped["leg"]) < float(farm_raw["leg"])
		and float(farm_shaped["build"])
			> float(farm_raw["build"]),
		detail)
	# Built body: root scale is the original character size
	# (raw height times the standing actor scale, no extra
	# shrink), hip joint sits lower on shorter legs, arm
	# joints sit wider (shoulders), leg joints wider
	# (hips), feet still at visual ground.
	var visual := Node3D.new()
	visual.position.y = 0.85
	root.add_child(visual)
	var body := ActorSkin.apply(visual, "shield", "low")
	var raw_body: Node3D = Creator.build(
		Creator.preset_data("atlas"), "low")
	var arm_x: float = body.get_node("Rig/ArmR").position.x
	var raw_arm_x: float = raw_body.get_node(
		"Rig/ArmR").position.x
	var leg_x: float = body.get_node("Rig/LegR").position.x
	var raw_leg_x: float = raw_body.get_node(
		"Rig/LegR").position.x
	var hip_y: float = body.get_node("Rig/LegR").position.y
	var raw_hip_y: float = raw_body.get_node(
		"Rig/LegR").position.y
	check("built body original size short legs wider",
		is_equal_approx(body.scale.y,
			raw_body.scale.y * ActorSkin.ACTOR_SCALE)
		and is_equal_approx(body.scale.x,
			raw_body.scale.x * ActorSkin.ACTOR_SCALE)
		and hip_y < raw_hip_y
		and arm_x > raw_arm_x and leg_x > raw_leg_x,
		[body.scale, raw_body.scale, hip_y, raw_hip_y,
			arm_x, raw_arm_x, leg_x, raw_leg_x])
	check("feet stay at ground",
		is_equal_approx(body.position.y, -ActorSkin.VISUAL_LIFT)
		and is_equal_approx(
			visual.position.y + body.position.y, 0.0))
	# Sized to the farm: the farm body stands ~1.9 m, so
	# the mailbox top (1.43 m) lands at the shoulder, the
	# fence top (1.0 m) at the hip, and the head clears
	# both with room under the 2.15 m rival HP bar.
	var farm_visual := Node3D.new()
	farm_visual.position.y = 0.85
	root.add_child(farm_visual)
	var farm_body := ActorSkin.apply_data(farm_visual,
		Vessel.farm_data({}), "medium")
	await process_frame
	var farm_box := _aabb(farm_body)
	check("farm body sized to door mailbox plot",
		farm_box.end.y > 1.80 and farm_box.end.y < 2.05
		and farm_box.end.y - 1.425 > 0.35
		and farm_box.position.y > -0.08
		and farm_box.position.y < 0.02,
		[farm_box.end.y, farm_box.position.y])
	print("FAILURES ", failures)
	quit(1 if failures else 0)

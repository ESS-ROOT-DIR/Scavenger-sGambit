extends SceneTree
## Micheal 2026-12-18: all actors (player and rivals in
## matches, farm body same across the board) a touch
## shorter, a bit more body, shoulders, and hips.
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

func _init() -> void:
	check("factors shorter broader",
		ActorSkin.HEIGHT_FACTOR < 1.0
		and ActorSkin.BUILD_FACTOR > 1.0
		and ActorSkin.SHOULDER_FACTOR > 1.0
		and ActorSkin.HIP_FACTOR > 1.0)
	# Every preset and the plain farm vessel shape the same.
	var shaped_ok := true
	var detail := []
	for preset in Creator.PRESETS:
		var raw: Dictionary = Creator.normalize(
			Creator.preset_data(preset))["body"]
		var shaped: Dictionary = ActorSkin.proportioned(
			Creator.preset_data(preset))["body"]
		if not (float(shaped["height"]) < float(raw["height"])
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
	check("all presets and farm vessel shorter broader",
		shaped_ok
		and float(farm_shaped["height"])
			< float(farm_raw["height"])
		and float(farm_shaped["build"])
			> float(farm_raw["build"]),
		detail)
	# Built body: root scale carries the shorter height, arm
	# joints sit wider (shoulders), leg joints wider (hips),
	# feet still at visual ground.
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
	check("built body shorter shoulders hips wider",
		body.scale.y < raw_body.scale.y * ActorSkin.ACTOR_SCALE
		and arm_x > raw_arm_x and leg_x > raw_leg_x,
		[body.scale.y, raw_body.scale.y, arm_x, raw_arm_x,
			leg_x, raw_leg_x])
	check("feet stay at ground",
		is_equal_approx(body.position.y, -ActorSkin.VISUAL_LIFT)
		and is_equal_approx(
			visual.position.y + body.position.y, 0.0))
	print("FAILURES ", failures)
	quit(1 if failures else 0)

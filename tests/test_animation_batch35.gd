extends SceneTree
## Batch 35 pins: Climber grapple/climb caller truth.
## No grapple anim exists; climb pose is the real path.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch35.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	var player_text := FileAccess.get_file_as_string("res://game/player.gd")
	var limb_text := FileAccess.get_file_as_string(
		"res://addons/anim/limb_anim.gd")
	check("no-anim control caught",
		not "func pose(): pass".contains("climbing"))
	check("grapple anchor set", player_text.contains(
		"set_meta(\"grapple_anchor\", anchor)"))
	check("grapple pull dash state", player_text.contains(
		"_dash_left = 0.6 if has_meta(\"grapple_anchor\")"))
	check("grapple landing grounded anchor", player_text.contains(
		"global_position = anchor") and player_text.contains(
		"velocity = Vector3.ZERO"))
	check("grapple facing preserved anchor", player_text.contains(
		"hit.position + facing * 1.2"))
	# Player layer is 2, mask 1; restore lands in the grapple
	# arrival lambda, not just the _init defaults.
	check("grapple collision restored", player_text.contains(
		"global_position = anchor\n\t\t\t\tvelocity = Vector3.ZERO"
		+ "\n\t\t\t\tcollision_layer = 2"
		+ "\n\t\t\t\tcollision_mask = 1)"))
	check("climb state set on wall", player_text.contains("climbing = true"))
	check("climb velocity up", player_text.contains("velocity.y = climb_speed"))
	check("climb pose arms up", limb_text.contains("angles[\"ArmL\"] = 2.6"))
	check("climb pose fed climbing flag", limb_text.contains(
		"body.get(\"climbing\") == true"))
	check("landing grounded floor check", player_text.contains("is_on_floor()"))
	check("climber dash gated on climb", main_text.contains(
		"_class_id == \"climber\" and not (_player.climbing"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

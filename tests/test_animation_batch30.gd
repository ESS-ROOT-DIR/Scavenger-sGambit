extends SceneTree
## Batch 30 pins: death/dash animation caller truth.
## No-caller positive control caught.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch30.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	var player_text := FileAccess.get_file_as_string("res://game/player.gd")
	check("no-caller control caught",
		not "func _on_dash(): pass".contains("press_dash()"))
	check("rival death fall caller",
		main_text.contains("rival_anim.start_death_fall()"))
	check("creature death fall caller",
		main_text.contains("creature_anim.start_death_fall()"))
	check("player death fall caller",
		main_text.contains("anim.start_death_fall(0.6)"))
	check("dash touch caller", main_text.contains(
		"_touch.dash_pressed.connect(_on_dash)"))
	check("dash press caller", main_text.contains("_player.press_dash()"))
	check("dash state in player", player_text.contains(
		"dashing = _dash_left > 0.0"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

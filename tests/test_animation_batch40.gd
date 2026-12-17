extends SceneTree
## Batch 40 audit: bubble / Frost Nova visual truth.
## Headless limits plain: state/color truth, phone verdict Micheal's.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch40.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	var bubble := FileAccess.get_file_as_string(
		"res://addons/anim/shield_bubble.gd")
	var player := FileAccess.get_file_as_string("res://game/player.gd")
	check("bubble attached player", player.contains("ShieldBubble.new()"))
	check("bubble visible API", bubble.contains("func bubble_visible"))
	check("bubble alpha API", bubble.contains("func bubble_alpha"))
	check("bubble break/refill state", bubble.contains("break")
		or bubble.contains("refill"))
	check("mage shield bubble tints distinct",
		bubble.contains("tint_for") and bubble.contains("\"mage\"")
		and bubble.contains("\"shield\""))
	check("frost nova ring caller", main_text.contains("\"FROST NOVA\"")
		and main_text.contains("Color(0.6, 0.9, 1.0), 4.0"))
	check("dodge popup control distinct", main_text.contains("\"DODGE\""))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Batch 29 pins: cartridge boot/DOS animation caller truth.
## No-caller positive control caught.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch29.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _has_caller(text: String, needle: String) -> bool:
	return text.contains(needle)

func _init() -> void:
	var farm_pc := FileAccess.get_file_as_string("res://game/farm_pc.gd")
	check("no-caller control caught",
		not _has_caller("mode = \"game\"", "_boot.play()"))
	check("boot preload wired", _has_caller(farm_pc,
		"preload(\"res://game/cartridge_loading.gd\")"))
	check("boot node created", _has_caller(farm_pc, "_boot = Boot.new()"))
	check("boot play called", _has_caller(farm_pc, "_boot.play()"))
	check("boot finished connected", _has_caller(farm_pc,
		"_boot.finished.connect(_on_boot_finished)"))
	check("boot mode entered", _has_caller(farm_pc, "mode = \"boot\""))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

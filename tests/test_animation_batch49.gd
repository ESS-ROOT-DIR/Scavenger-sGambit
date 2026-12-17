extends SceneTree
## Batch 49 pins: Vulcan firing sound/projectile visuals audit.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch49.gd

const Projectile := preload("res://addons/combat/projectile.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	check("firecracker red kind", Projectile.visual_kind("Firecracker")
		== "firecracker" and Projectile.trail_color("firecracker").r > 0.9)
	check("bomb black sphere kind", Projectile.visual_kind("Iron Bomb")
		== "bomb")
	check("rocket flame kind", Projectile.visual_kind("Mithril Rocket")
		== "rocket" and Projectile.trail_color("rocket").g < 0.6)
	check("bow arrow", Projectile.visual_kind("Bow") == "arrow"
		and Projectile.visual_kind("Ironwood Bow") == "arrow")
	check("staff bolts", Projectile.visual_kind("Wooden Staff")
		== "staff_bolt" and Projectile.visual_kind("Arc Staff")
		== "arc_orb")
	check("chakram spin variants",
		Projectile.visual_kind("Mithril Chakram") == "chakram")
	var synth := FileAccess.get_file_as_string(
		"res://addons/audio/synth.gd")
	for id in ["firecracker_fuse", "firecracker_pop", "bomb_fuse",
			"bomb_boom", "rocket_whoosh"]:
		check("sound preset %s" % id, synth.contains("\"%s\":" % id))
	var bank := FileAccess.get_file_as_string(
		"res://addons/audio/sound_bank.gd")
	check("sound bank ids", bank.contains("rocket_whoosh")
		and bank.contains("bomb_boom"))
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("firing sound by title", main_text.contains("firecracker_fuse")
		and main_text.contains("rocket_whoosh"))
	check("heft toss pose", main_text.contains("_pose(\"bomb_drop\", 0.35)"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

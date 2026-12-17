extends SceneTree
## Batch 54 pins: skin pass2+3, anim/weapon/ability audit list.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch54.gd

const Pantheon := preload("res://addons/anim/pantheon_identity.gd")
const Projectile := preload("res://addons/combat/projectile.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	for class_id in Pantheon.ROSTER:
		var visual := Node3D.new()
		root.add_child(visual)
		var pieces: int = Pantheon.attach(visual, class_id)
		check("%s pass3 pieces>=22" % class_id, pieces >= 22, pieces)
	var limb := FileAccess.get_file_as_string(
		"res://addons/anim/limb_anim.gd")
	for flag in ["trap_place", "disengage", "bomb_drop", "rocket_tuck",
			"shield_slam", "climber_slam"]:
		check("ability pose %s" % flag, limb.contains("\"%s\":" % flag))
	for title in ["Firecracker", "Iron Bomb", "Mithril Rocket", "Bow",
			"Arc Staff", "Mithril Chakram"]:
		check("weapon visual %s" % title,
			Projectile.visual_kind(title) != "tracer")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

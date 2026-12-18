extends SceneTree
## Rival level badge (Micheal 2026-12-18): gold circle with a
## purple level number, screen-left of the HP bar, no names.
## Run: godot --headless -s tests/test_rival_level_badge.gd
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	var rival: Node = load("res://game/rival.gd").new()
	rival.setup("Nyx", Color(0.55, 0.6, 0.9), "phantom", 0)
	root.add_child(rival)
	await process_frame
	cam.position = Vector3(0, 2.15, -6)
	cam.look_at(Vector3(0, 2.15, 0))
	cam.current = true
	rival.set_physics_process(false)
	rival.brain.enabled = false
	rival.global_position = Vector3.ZERO
	rival.set_meta("level", 7)
	rival.health = 65.0
	rival.refresh_label()
	var badge: Node3D = rival._level_badge
	var ring: MeshInstance3D = badge.get_node_or_null("LevelBadgeGold")
	var face: MeshInstance3D = badge.get_node_or_null("LevelBadgeFace")
	check("badge exists with gold ring and face",
		badge != null and ring != null and face != null)
	check("ring is gold",
		ring != null and (ring.material_override as StandardMaterial3D) \
			.albedo_color == rival.LEVEL_BADGE_GOLD,
		(ring.material_override as StandardMaterial3D).albedo_color \
			if ring != null else "no ring")
	check("number is purple level 7",
		rival._level_label.text == "7"
		and rival._level_label.modulate == rival.LEVEL_BADGE_PURPLE,
		[rival._level_label.text, rival._level_label.modulate])
	# Camera at -Z looking +Z: camera right is world -X, so
	# screen-left is world +X. Badge x +offset is correct.
	check("badge screen-left of hp bar at bar height",
		absf(badge.global_position.x - rival.LEVEL_BADGE_OFFSET) < 0.001
		and absf(badge.global_position.y - 2.15) < 0.001
		and badge.global_position.x > rival._hp_bg.global_position.x + 0.5,
		badge.global_position)
	var to_cam: Vector3 = cam.global_position - badge.global_position
	check("face and number toward camera, not behind ring",
		(face.global_position - badge.global_position).dot(to_cam) > 0.0
		and (rival._level_label.global_position \
			- badge.global_position).dot(to_cam) > 0.0,
		[face.global_position, rival._level_label.global_position])
	# Level change with unchanged HP still updates the number:
	# the HP fraction early-return must not eat it.
	rival.set_meta("level", 10)
	rival.refresh_label()
	check("level up updates number at same hp",
		rival._level_label.text == "10", rival._level_label.text)
	# Camera on the other side: badge stays screen-left.
	cam.position = Vector3(0, 2.15, 6)
	cam.look_at(Vector3(0, 2.15, 0))
	rival.refresh_label()
	# Camera at +Z looking -Z: right is world +X, screen-left
	# is world -X.
	check("badge follows camera to stay screen-left",
		badge.global_position.x < -0.5, badge.global_position)
	to_cam = cam.global_position - badge.global_position
	check("face and number toward camera from other side",
		(face.global_position - badge.global_position).dot(to_cam) > 0.0
		and (rival._level_label.global_position \
			- badge.global_position).dot(to_cam) > 0.0,
		[face.global_position, rival._level_label.global_position])
	# Stealth hides the whole rival, badge included.
	rival.visible = false
	check("stealth hides badge", not badge.is_visible_in_tree())
	rival.visible = true
	# Death hides the badge; respawn brings it back.
	rival.health = 0.0
	rival.refresh_label()
	check("death hides badge", not badge.visible)
	rival.respawn(Vector3.ZERO)
	check("respawn shows badge", badge.visible and badge.is_visible_in_tree())
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)

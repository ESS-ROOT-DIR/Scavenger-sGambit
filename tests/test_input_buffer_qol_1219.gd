extends SceneTree
## Jump buffer: press just before landing fires on land;
## press too early expires. Grounded press still instant.
const Player := preload("res://game/player.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _floor() -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	root.add_child(body)
	return body
func _init() -> void:
	_floor()
	var player = Player.new()
	player.position = Vector3(0, 0.05, 0)
	root.add_child(player)
	for i in 30:
		await physics_frame
	check(player.is_on_floor(), "player grounded staging")
	player.press_jump()
	check(player.velocity.y > 3.0, "grounded jump instant")
	# Wait until falling near ground, press early.
	var pressed := false
	for i in 90:
		await physics_frame
		if not pressed and player.velocity.y < 0.0 \
				and player.position.y < 0.45:
			player.air_jumps = 0
			player.set("_air_jumps_left", 0)
			player.press_jump()
			pressed = true
		if pressed and player.velocity.y > 3.0:
			break
	check(pressed and player.velocity.y > 3.0,
		"buffered jump fires on landing")
	# Expiry: buffer set, decay past window, no fire.
	for i in 90:
		await physics_frame
		if player.is_on_floor():
			break
	player.velocity.y = 0.0
	player.set("jump_buffer_left", 0.15)
	for i in 20:
		await physics_frame
	check(player.velocity.y <= 0.5,
		"expired buffer does not fire late")
	print("failures: ", failures)
	quit(1 if failures else 0)

extends SceneTree
## Round sixty-four (Micheal 2026-12-21 07:21 EST):
## "really need to figure out why everyone just
## bounces around after act one." 07:22: terrain
## tweak allowed if root requires, NO bandaids.
## 07:29: filling can still upside down.
## Root: ridged noise 1-|n| kinked the gradient at
## every crest and valley carve kinked at channel
## centre; bodies faithfully rode Act 2+ crest lines
## flipping vertical velocity. Smooth ridge/valley,
## ridge weights cut, downhill speed discipline.
const Heightmap := preload("res://addons/heightmap/heightmap.gd")
const NemesisToolkit := preload(
	"res://addons/nemesis_toolkit/nemesis_toolkit.gd")
const Traversal := preload("res://game/terrain_traversal.gd")
const Motor := preload(
	"res://addons/hero_controller/hero_motor_3d.gd")
const Player := preload("res://game/player.gd")
var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	_run.call_deferred()
func _terrain(act: int):
	var profile: Array = NemesisToolkit.terrain_profile(act)
	var biome: String = ["meadow", "forest", "desert",
		"snow"][act]
	var t = Heightmap.new(99991, 120.0, biome)
	t.set_shaping(profile[0], profile[1], 4)
	t.set_features(profile[2], profile[3], profile[4],
		profile[5])
	return t
func _run() -> void:
	await process_frame
	# Analytic walk lines: vy flips were 10/57/129/82
	# per 8 lines before the smooth ridge; Act 3 vy
	# RMS 6.39, 40% of ground over 45 degrees.
	var flip_caps := [4, 6, 12, 6]
	var rms_caps := [1.0, 1.8, 3.2, 2.2]
	var steep_caps := [0.02, 0.04, 0.14, 0.06]
	for act in 4:
		var t = _terrain(act)
		var over45 := 0
		var n := 0
		for ix in range(-55, 56):
			for iz in range(-55, 56):
				if rad_to_deg(atan(t.slope_at(ix, iz))) > 45.0:
					over45 += 1
				n += 1
		var flips := 0
		var vy2 := 0.0
		var samples := 0
		for dir_i in 8:
			var ang := TAU * dir_i / 8.0 + 0.4
			var dir := Vector2(cos(ang), sin(ang))
			var prev_h := 0.0
			var prev_vy := 0.0
			for i in 600:
				var p := -dir * 45.0 \
					+ dir * (6.0 * i / 60.0)
				var h: float = t.height_at(p.x, p.y)
				if i > 0:
					var vy := (h - prev_h) * 60.0
					if (prev_vy > 1.0 and vy < -1.0) \
							or (prev_vy < -1.0 and vy > 1.0):
						flips += 1
					vy2 += vy * vy
					samples += 1
					prev_vy = vy
				prev_h = h
		var rms := sqrt(vy2 / samples)
		check("act %d vy flips tamed" % (act + 1),
			flips <= flip_caps[act], flips)
		check("act %d vy rms tamed" % (act + 1),
			rms <= rms_caps[act], rms)
		check("act %d steep share tamed" % (act + 1),
			float(over45) / n <= steep_caps[act],
			float(over45) / n)
	# Downhill speed discipline, uphill unchanged.
	check("downhill gentle near full",
		Traversal.slope_speed_mult(-0.10) == 1.0)
	check("downhill walkable eased",
		absf(Traversal.slope_speed_mult(-0.45) - 0.85) < 0.001,
		Traversal.slope_speed_mult(-0.45))
	check("downhill steep eased not launched",
		absf(Traversal.slope_speed_mult(-0.90) - 0.65) < 0.001
		and Traversal.slope_speed_mult(-1.4) >= 0.40
		and Traversal.slope_speed_mult(-1.4) <= 0.50,
		Traversal.slope_speed_mult(-1.4))
	check("uphill law unchanged",
		absf(Traversal.slope_speed_mult(0.45) - 0.65) < 0.001
		and absf(Traversal.slope_speed_mult(0.90) - 0.32) < 0.001)
	var n := Vector3(0.6, 0.8, 0).normalized()
	check("signed grade downhill negative",
		Traversal.signed_grade(n, Vector3(-1, 0, 0)) > 0.5
		and Traversal.signed_grade(n, Vector3(1, 0, 0)) < -0.5
		and Traversal.uphill_grade(n, Vector3(1, 0, 0)) == 0.0)
	# Physics: Act 3 real terrain, rival motor and
	# player walk two lines, glued, no vy flips.
	var t3 = _terrain(2)
	var ground: StaticBody3D = t3.build(root)
	await physics_frame
	for dir_i in 2:
		var ang := TAU * dir_i / 4.0 + 0.4
		var dir := Vector2(cos(ang), sin(ang))
		var start := -dir * 35.0
		var motor: CharacterBody3D = Motor.new()
		motor.feel = preload(
			"res://addons/hero_controller/hero_feel.gd").new()
		motor.feel.max_slope_degrees = 75.0
		var ab = load(
			"res://addons/hero_controller/abilities.gd").new()
		ab.can_climb = false
		motor.abilities = ab
		var sh := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.35
		cap.height = 1.7
		sh.shape = cap
		sh.position.y = 0.85
		motor.add_child(sh)
		motor.collision_layer = 4
		motor.collision_mask = 1
		root.add_child(motor)
		var player: CharacterBody3D = Player.new()
		player.floor_max_angle = deg_to_rad(75.0)
		root.add_child(player)
		var side := Vector2(-dir.y, dir.x) * 2.0
		motor.global_position = Vector3(start.x + side.x,
			t3.height_at(start.x + side.x, start.y + side.y) + 0.3,
			start.y + side.y)
		player.global_position = Vector3(start.x - side.x,
			t3.height_at(start.x - side.x, start.y - side.y) + 0.3,
			start.y - side.y)
		player.move_yaw = atan2(-dir.x, -dir.y)
		player.facing_yaw = player.move_yaw
		var air := [0, 0]
		var flips := [0, 0]
		var prev_vy := [0.0, 0.0]
		var max_dy := [0.0, 0.0]
		var prev_y := [motor.global_position.y,
			player.global_position.y]
		for i in 360:
			motor.move_input = Vector2(dir.x, dir.y)
			player.move_input = Vector2(0, 1)
			await physics_frame
			var bodies := [motor, player]
			for bi in 2:
				var b: CharacterBody3D = bodies[bi]
				if i > 20:
					if not b.is_on_floor():
						air[bi] += 1
					var vy := b.velocity.y
					if (prev_vy[bi] > 2.0 and vy < -2.0) \
							or (prev_vy[bi] < -2.0 and vy > 2.0):
						flips[bi] += 1
					prev_vy[bi] = vy
					max_dy[bi] = maxf(max_dy[bi],
						absf(b.global_position.y - prev_y[bi]))
				prev_y[bi] = b.global_position.y
		check("act3 dir%d motor glued no bounce" % dir_i,
			air[0] < 15 and flips[0] == 0 and max_dy[0] < 0.30,
			[air[0], flips[0], max_dy[0]])
		check("act3 dir%d player glued no bounce" % dir_i,
			air[1] < 15 and flips[1] == 0 and max_dy[1] < 0.30,
			[air[1], flips[1], max_dy[1]])
		motor.queue_free()
		player.queue_free()
		await process_frame
		await process_frame
	ground.queue_free()
	await process_frame
	# Fill can right side up: spout rises to rose,
	# handle arch vertical, fill stream silent.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 6:
		await process_frame
	farm.water_plot = -1
	farm._show_tool("watering_can", 999.0)
	farm._update_tool(0.0)
	var spout: Node3D = null
	var rose: Node3D = null
	var handle: Node3D = null
	for child in farm.tool.get_children():
		if child is MeshInstance3D:
			if absf(child.rotation.z) > 1.0:
				handle = child
			elif child.rotation.x < -0.5:
				if rose == null or child.position.y > rose.position.y:
					spout = rose if rose != null else spout
					rose = child
				else:
					spout = child
	check("can spout rises forward",
		spout != null and spout.rotation.x < -0.5
		and rose != null and rose.position.y > spout.position.y
		and rose.position.z < spout.position.z,
		[spout.rotation if spout else null,
			rose.position if rose else null])
	check("can handle arch vertical",
		handle != null
		and absf(absf(handle.rotation.z) - PI / 2.0) < 0.01
		and handle.position.y > 0.0,
		handle.rotation if handle else null)
	var stream: GPUParticles3D = farm.tool.get_node_or_null(
		"WaterStream")
	check("fill can no stream",
		stream == null or not stream.emitting)
	farm.queue_free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

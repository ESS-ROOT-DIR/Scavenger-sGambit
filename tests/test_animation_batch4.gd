extends SceneTree
## Animation batch 4 pins: class signatures, class trim, burst pool.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch4.gd

const PlayerScript := preload("res://game/player.gd")
const Projectile := preload("res://addons/combat/projectile.gd")
const LimbAnim := preload("res://addons/anim/limb_anim.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Player physics reads "jump" while falling; main
	# normally registers it via InputCompliance, this
	# standalone pin must register it itself.
	if not InputMap.has_action("jump"):
		InputMap.add_action("jump")
	var player: CharacterBody3D = PlayerScript.new()
	root.add_child(player)
	await process_frame
	check("signatures node attached", player.get_node_or_null("ClassSignatures") != null)
	var sig: Node = player.get_node("ClassSignatures")

	# Class trim: skin swaps, rig exists, class recorded.
	for id in ["shield", "archer", "climber", "mage", "bomber", "monk", "healer", "starfall", "phantom"]:
		player.set_class(id)
		await process_frame
		check("set_class " + id, player.class_id == id
			and player._visual.get_node_or_null("Character/Rig") != null)

	# Climber knives: 10 radial blades spawned.
	player.set_class("climber")
	await process_frame
	var before: int = sig._effects.size()
	sig.fan_of_knives()
	check("fan spawns 10 knives", sig._effects.size() == before + 10,
		sig._effects.size() - before)

	# Mage blink: ghost + beam.
	before = sig._effects.size()
	sig.blink_fx(Vector3.ZERO, Vector3(6, 0, 0))
	check("blink spawns ghost and beam", sig._effects.size() == before + 2)

	# Monk ribbon.
	before = sig._effects.size()
	sig.monk_ribbon()
	check("monk ribbon spawns", sig._effects.size() == before + 1)

	# Shield slam cracks.
	before = sig._effects.size()
	sig.shield_slam_fx()
	check("shield slam cracks spawn", sig._effects.size() == before + 6,
		sig._effects.size() - before)

	# Bomber rocket smoke + scorch.
	sig.rocket_fx()
	check("bomber smoke emitting", sig._smoke != null and sig._smoke.emitting)

	# Glide and monk poses through LimbAnim.
	# Creator body: Character root is the rig, joints under Rig.
	var rig: Node3D = player._visual.get_node("Character")
	var anim: Node = LimbAnim.new()
	anim.body = player
	anim.rig = rig
	player.add_child(anim)
	anim._rig_base_ready = true
	player.gliding = true
	anim.pose(4.0, 0.0, "punch", 1.0, false, true)
	check("glide arms spread",
		rig.get_node("Rig/ArmL").rotation.z < -1.0 and rig.get_node("Rig/ArmR").rotation.z > 1.0,
		[rig.get_node("Rig/ArmL").rotation.z, rig.get_node("Rig/ArmR").rotation.z])
	player.gliding = false
	player.monk_spinning = true
	anim.pose(0.0, 0.0, "punch", 1.0, false, false)
	check("monk spin arms extended",
		absf(rig.get_node("Rig/ArmL").rotation.x - PI * 0.5) < 0.01,
		rig.get_node("Rig/ArmL").rotation.x)
	player.monk_spinning = false

	# Burst pool: reuse and cap.
	var host := Node3D.new()
	root.add_child(host)
	var shot: Node3D = Projectile.new()
	shot.setup(load("res://data/weapons/repeater_crossbow.tres"),
		Vector3(0, 0, -1), null, "player", 1.0)
	host.add_child(shot)
	await process_frame
	await process_frame
	var pool_after_muzzle := Projectile.burst_pool_size()
	check("muzzle uses pool", pool_after_muzzle >= 1, pool_after_muzzle)
	for i in 30:
		shot._burst_at(Vector3(i, 0, 0), Color.RED, 8, 3.0)
	check("burst pool capped", Projectile.burst_pool_size() <= Projectile.BURST_POOL_MAX,
		Projectile.burst_pool_size())

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

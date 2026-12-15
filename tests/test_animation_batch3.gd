extends SceneTree
## Animation batch 3 pins: projectile visuals/trails/muzzle,
## creature gaits, delta-correct yaw.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch3.gd

const Projectile := preload("res://addons/combat/projectile.gd")
const LimbAnim := preload("res://addons/anim/limb_anim.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

class FakeBody:
	extends CharacterBody3D
	var climbing := false
	var dashing := false
	var facing := Vector3(0, 0, -1)

func _make_anim(kind: String) -> Dictionary:
	var body := FakeBody.new()
	root.add_child(body)
	var rig := Node3D.new()
	body.add_child(rig)
	for joint_name in ["ArmL", "ArmR", "LegL", "LegR", "LegFL", "LegFR", "LegBL", "LegBR", "Head"]:
		var joint := Node3D.new()
		joint.name = joint_name
		joint.set_meta("rest", Vector3.ZERO)
		rig.add_child(joint)
	var anim: Node = LimbAnim.new()
	anim.kind = kind
	anim.body = body
	anim.rig = rig
	body.add_child(anim)
	anim._rig_base_ready = true
	anim._rig_base_y = 0.0
	return {"body": body, "rig": rig, "anim": anim}

func _shot(title: String) -> Node3D:
	var weapon := Resource.new()
	weapon.set_meta("title", title)
	# Real weapon resources carry title as a property; use tres files
	# where they exist, else a scripted stand-in via load fallback.
	var paths := {
		"Arc Staff": "res://data/weapons/arc_staff.tres",
		"Chakram": "res://data/weapons/chakram.tres",
		"Repeater Crossbow": "res://data/weapons/repeater_crossbow.tres",
		"Bow": "res://data/weapons/bow.tres",
		"Turret": "res://data/weapons/turret.tres",
	}
	var res: Resource = load(paths[title])
	var shot: Node3D = Projectile.new()
	shot.setup(res, Vector3(0, 0, -1), null, "player", 1.0)
	root.add_child(shot)
	return shot

func _init() -> void:
	# Visual map: real titles distinct, old phantom titles tracer.
	check("arc staff visual", Projectile.visual_kind("Arc Staff") == "arc_orb")
	check("chakram visual", Projectile.visual_kind("Chakram") == "chakram")
	check("repeater visual", Projectile.visual_kind("Repeater Crossbow") == "bolt")
	check("bow visual", Projectile.visual_kind("Bow") == "arrow")
	check("turret visual", Projectile.visual_kind("Turret") == "shell")
	check("phantom wand tracer", Projectile.visual_kind("Wand") == "tracer")
	check("phantom crossbow tracer", Projectile.visual_kind("Crossbow") == "tracer")

	# Spawned shots carry trail and distinct parts.
	for title in ["Arc Staff", "Chakram", "Repeater Crossbow", "Bow", "Turret"]:
		var shot := _shot(title)
		await process_frame
		check(title + " has trail", shot.get_node_or_null("Trail") != null)
		check(title + " has visual parts", shot.get_child_count() >= 2,
			shot.get_child_count())
		shot.queue_free()
		await process_frame

	# Chakram spins.
	var chakram := _shot("Chakram")
	await process_frame
	var spin_before: float = chakram._spin_node.rotation.z
	chakram._physics_process(1.0 / 60.0)
	check("chakram spins", chakram._spin_node.rotation.z > spin_before)
	chakram.queue_free()

	# Gaits.
	var rabbit := _make_anim("rabbit")
	rabbit.anim.pose(4.0, PI / 2.0, "punch", 1.0, false, false)
	check("rabbit hops", rabbit.rig.position.y > 0.1, rabbit.rig.position.y)
	var rat := _make_anim("rat")
	rat.anim.pose(4.0, PI / 4.0, "punch", 1.0, false, false)
	check("rat head bobs", absf(rat.rig.get_node("Head").rotation.x) > 0.05,
		rat.rig.get_node("Head").rotation.x)
	var beast := _make_anim("beast")
	beast.anim.pose(4.0, PI / 2.0, "punch", 1.0, false, false)
	check("beast shoulder rolls", absf(beast.rig.rotation.z) > 0.03, beast.rig.rotation.z)
	var turret := _make_anim("turret")
	turret.anim.pose(4.0, PI / 2.0, "punch", 1.0, false, false)
	check("turret legs still",
		absf(turret.rig.get_node("LegFL").rotation.x) < 0.001)
	var human := _make_anim("")
	human.anim._idle_phase = PI / 3.6
	human.anim.pose(0.0, 0.0, "punch", 1.0, false, false)
	check("humanoid idle breathing",
		absf(human.rig.get_node("ArmL").rotation.z) > 0.03,
		human.rig.get_node("ArmL").rotation.z)

	# Delta yaw: same elapsed time, 30 vs 60 fps, same turn.
	var rate := 14.0
	var yaw30 := 0.0
	for i in 30:
		yaw30 = lerp_angle(yaw30, 1.0, 1.0 - exp(-(1.0 / 30.0) * rate))
	var yaw60 := 0.0
	for i in 60:
		yaw60 = lerp_angle(yaw60, 1.0, 1.0 - exp(-(1.0 / 60.0) * rate))
	check("delta yaw frame-rate independent", absf(yaw30 - yaw60) < 0.001,
		[yaw30, yaw60])
	var creature_src := FileAccess.get_file_as_string("res://game/creature.gd")
	var rival_src := FileAccess.get_file_as_string("res://game/rival.gd")
	check("creature yaw delta-correct", creature_src.contains("1.0 - exp(-delta * turn_rate)"))
	check("rival yaw delta-correct", rival_src.contains("1.0 - exp(-delta * 14.0)"))
	check("no fixed 0.25 yaw left",
		not creature_src.contains("target_yaw, 0.25")
		and not rival_src.contains("target_yaw, 0.25"))

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

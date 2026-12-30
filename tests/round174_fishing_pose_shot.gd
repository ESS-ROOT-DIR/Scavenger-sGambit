extends SceneTree
## Round174 fishing pose eyes: synthetic angler,
## pole tucked right, left hand cranking the reel
## close to the pole. Run before and after the
## catalog sync; same pose, same frame.
## xvfb-run godot --resolution 1280x720 -s \
##   tests/round174_fishing_pose_shot.gd -- after
const FishingPose := preload(
	"res://addons/fishing_pose/fishing_pose.gd")

class Angler:
	extends Node3D
	var facing_yaw := 0.0

func _box(parent: Node3D, pos: Vector3,
		size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi

func _limb(parent: Node3D, length: float,
		color: Color) -> void:
	_box(parent, Vector3(0, -length * 0.5, 0),
		Vector3(0.09, length, 0.09), color)

func _init() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.35, 0.5, 0.62)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.85, 0.9)
	e.ambient_light_energy = 0.9
	env.environment = e
	world.add_child(env)
	_box(world, Vector3(0, -0.05, 0),
		Vector3(30, 0.1, 30), Color(0.3, 0.42, 0.3))
	_box(world, Vector3(0, 0.02, -4),
		Vector3(30, 0.05, 6), Color(0.15, 0.35, 0.55))

	var player := Angler.new()
	world.add_child(player)
	_box(player, Vector3(0, 1.05, 0),
		Vector3(0.42, 0.75, 0.24), Color(0.55, 0.35, 0.2))
	_box(player, Vector3(0, 1.62, 0),
		Vector3(0.26, 0.3, 0.26), Color(0.85, 0.65, 0.5))
	for arm_name in ["ArmL", "ArmR"]:
		var arm := Node3D.new()
		arm.name = arm_name
		arm.position = Vector3(
			-0.27 if arm_name == "ArmL" else 0.27,
			1.38, 0)
		player.add_child(arm)
		_limb(arm, 0.32, Color(0.55, 0.35, 0.2))
		var elbow := Node3D.new()
		elbow.name = "Elbow"
		elbow.position = Vector3(0, -0.32, 0)
		arm.add_child(elbow)
		_limb(elbow, 0.30, Color(0.85, 0.65, 0.5))
		var hand := Node3D.new()
		hand.name = "Hand"
		hand.position = Vector3(0, -0.30, 0)
		elbow.add_child(hand)
		_box(hand, Vector3.ZERO,
			Vector3(0.1, 0.1, 0.1), Color(0.85, 0.65, 0.5))

	var pole := Node3D.new()
	pole.position = Vector3(0.35, 0.92, -0.55)
	pole.rotation.x = -0.7
	world.add_child(pole)
	var shaft := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.012
	cyl.bottom_radius = 0.02
	cyl.height = 2.6
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.4, 0.28, 0.15)
	cyl.material = pmat
	shaft.mesh = cyl
	shaft.rotation.x = PI * 0.5
	shaft.position = Vector3(0, 0, -0.9)
	pole.add_child(shaft)
	var reel := Node3D.new()
	reel.name = "ReelSpin"
	reel.position = Vector3(0.06, -0.12, -0.05)
	pole.add_child(reel)
	_box(reel, Vector3.ZERO, Vector3(0.05, 0.16, 0.05),
		Color(0.75, 0.6, 0.2))
	_box(reel, Vector3(0, 0.09, 0),
		Vector3(0.09, 0.04, 0.09), Color(0.2, 0.2, 0.2))

	await process_frame
	var pose = FishingPose.new()
	var out: Dictionary = {}
	for i in 12:
		out = pose.apply(player, pole, "reeling",
			true, 0.05)

	var cam := Camera3D.new()
	cam.position = Vector3(1.7, 1.65, 2.0)
	world.add_child(cam)
	cam.look_at(Vector3(0.15, 1.05, -0.35))
	cam.current = true
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var tag := "after"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		tag = args[0]
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/round174_fishing_"
		+ tag + ".png")
	print("ROUND174 SHOT ", img.get_size(), " ", out)
	quit(0)

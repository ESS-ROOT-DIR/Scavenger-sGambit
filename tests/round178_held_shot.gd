extends SceneTree
## Round178 held_weapon eyes before/after sync:
## signature weapons on identical rigs, detailed
## row over box row, last box faded 0.65 stealth.
## Fixed rigs/camera so pixels compare.
## xvfb-run godot --resolution 2400x1080 -s \
##   tests/round178_held_shot.gd -- before
const TITLES := [
	"Iron Dagger", "Mithril Double Daggers", "Axe",
	"Repeater Crossbow", "Mithril Rocket",
	"Greatsword", "Hunting Bow", "Heartwood Staff",
	"Mithril Chakram", "Sword",
]

func _box(parent: Node3D, size: Vector3, pos: Vector3,
		color: Color) -> void:
	var mesh_node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_node.mesh = box
	mesh_node.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh_node.material_override = mat
	parent.add_child(mesh_node)

func _rig() -> Node3D:
	var root := Node3D.new()
	_box(root, Vector3(0.55, 0.85, 0.3), Vector3(0, 1.05, -0.14),
		Color(0.35, 0.42, 0.55))
	_box(root, Vector3(0.34, 0.34, 0.34), Vector3(0, 1.72, -0.14),
		Color(0.85, 0.68, 0.52))
	for side in ["L", "R"]:
		var arm := Node3D.new()
		arm.name = "Arm" + side
		arm.position = Vector3(-0.38 if side == "L" else 0.38,
			1.42, 0)
		_box(arm, Vector3(0.14, 0.62, 0.14), Vector3(0, -0.28, -0.14),
			Color(0.75, 0.55, 0.42))
		var elbow := Node3D.new()
		elbow.name = "Elbow"
		elbow.position = Vector3(0, -0.3, 0)
		var hand := Node3D.new()
		hand.name = "Hand"
		hand.position = Vector3(0, -0.26, 0)
		elbow.add_child(hand)
		arm.add_child(elbow)
		root.add_child(arm)
	return root

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var suffix := str(args[0]) if args.size() > 0 else "after"
	root.size = Vector2i(2400, 1080)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.13, 0.16, 0.12)
	environment.ambient_light_source = \
		Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.9, 0.9, 0.9)
	environment.ambient_light_energy = 0.9
	env.environment = environment
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -25, 0)
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.35, 7.5)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.9
	world.add_child(cam)
	cam.current = true
	var Held: Variant = load(
		"res://game/held_weapon_adapter.gd") \
		if ResourceLoader.exists(
			"res://game/held_weapon_adapter.gd") \
		else load("res://addons/held_weapon/held_weapon.gd")
	for i in TITLES.size():
		var title: String = TITLES[i]
		var rig := _rig()
		rig.position = Vector3(-4.4 + float(i % 5) * 2.2,
			1.0 if i < 5 else -1.35, 0)
		world.add_child(rig)
		var label := Label3D.new()
		label.text = title
		label.font_size = 64
		label.pixel_size = 0.0035
		label.position = Vector3(0, 2.05, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rig.add_child(label)
		var held: Variant = Held.make() \
			if Held.has_method("make") else Held.new()
		if i == TITLES.size() - 1:
			held.set_fade(0.65)
		var node: Variant = held.show(rig, title)
		var meshes := 0
		if node != null:
			meshes = node.find_children(
				"*", "MeshInstance3D", true, false).size()
		print("ROUND178_HELD ", title,
			" style=", Held.style_for(title),
			" hand=", Held.hand_side(title),
			" detailed=", Held.detailed_id(title),
			" node=", node.name if node != null else "null",
			" parent=", node.get_parent().name \
				if node != null else "-",
			" pos=", node.position if node != null else "-",
			" meshes=", meshes,
			" shown=", held.shown)
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round178_held_%s.png" % suffix)
	print("SHOT round178 held ", suffix)
	quit(0)

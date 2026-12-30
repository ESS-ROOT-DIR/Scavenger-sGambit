extends SceneTree
## Round171 eyes: shield bubbles per class tint/fit
## and blink ghost capsule, enlarged frame check.
##   xvfb-run godot --resolution 1600x900 \
##     -s tests/round171_anim_shot.gd
const Shield := preload(
	"res://addons/anim/shield_bubble.gd")
const Sig := preload(
	"res://addons/anim/class_signatures.gd")

class FakeBody:
	extends CharacterBody3D
	var class_id := ""
	var monk_spinning := false
	var gliding := false
	var spin_offset := 0.0

class FakeHealth:
	extends Node
	var shield := 10.0
	var shield_max := 20.0
	func bubble_total() -> float:
		return 10.0
	func bubble_cap() -> float:
		return 20.0

func _body(world: Node3D, at: Vector3,
		class_id: String, color: Color) -> void:
	var body := FakeBody.new()
	body.position = at
	body.class_id = class_id
	world.add_child(body)
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.32
	capsule.height = 1.7
	mesh.mesh = capsule
	mesh.position.y = 0.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	body.add_child(mesh)
	var health := FakeHealth.new()
	body.add_child(health)
	var bubble: Node3D = Shield.new()
	body.add_child(bubble)
	bubble.bind_health(health)
	bubble.set_meta("shot_class", class_id)

func _init() -> void:
	root.size = Vector2i(1600, 900)
	var world := Node3D.new()
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	world.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.18, 0.24)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.82, 0.85)
	e.ambient_light_energy = 0.8
	env.environment = e
	world.add_child(env)
	_body(world, Vector3(-2.4, 0, 0), "mage",
		Color(0.35, 0.2, 0.75))
	_body(world, Vector3(0, 0, 0), "shield",
		Color(0.72, 0.52, 0.2))
	_body(world, Vector3(2.4, 0, 0), "healer",
		Color(0.97, 0.96, 0.93))
	# Blink ghost capsule beside the mage.
	var ghost_body := FakeBody.new()
	ghost_body.class_id = "mage"
	ghost_body.position = Vector3(-4.4, 0, 0)
	world.add_child(ghost_body)
	var sig: Node = Sig.new()
	ghost_body.add_child(sig)
	var ghost: MeshInstance3D = sig._ghost(
		Color(0.8, 0.6, 1.0))
	ghost.position = Vector3(0, 0.85, 0)
	ghost_body.add_child(ghost)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.look_at_from_position(
		Vector3(-0.6, 1.6, 8.5), Vector3(-0.6, 1.0, 0))
	cam.current = true
	for i in 5:
		await process_frame
	for node in world.get_children():
		var bubble := node.get_node_or_null("ShieldBubble")
		if bubble == null:
			for child in node.get_children():
				if child.has_method("bubble_visible"):
					bubble = child
		if bubble != null:
			bubble.tick(0.016)
			print("SHOT171 ", bubble.get_meta("shot_class"),
				" visible=", bubble.bubble_visible(),
				" alpha=", bubble.bubble_alpha())
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round171_anim_shield.png")
	print("SHOT round171 anim shield")
	quit(0)

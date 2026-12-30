extends SceneTree
## Round175 beam pip eyes before/after catalog sync.
## xvfb-run godot --resolution 1280x720 -s \
##   tests/round175_beam_pips_shot.gd -- after
const BeamPips := preload(
	"res://addons/beam_stack_pips/beam_stack_pips.gd")

func _box(parent: Node3D, pos: Vector3, size: Vector3,
		color: Color) -> MeshInstance3D:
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

func _init() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.10, 0.16)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.8, 0.9)
	e.ambient_light_energy = 0.8
	env.environment = e
	world.add_child(env)
	_box(world, Vector3(0, -0.05, 0),
		Vector3(12, 0.1, 12), Color(0.16, 0.2, 0.18))
	_box(world, Vector3(0, 1.0, 0),
		Vector3(0.55, 1.5, 0.35), Color(0.42, 0.25, 0.55))
	_box(world, Vector3(0, 1.95, 0),
		Vector3(0.34, 0.34, 0.34), Color(0.85, 0.65, 0.5))
	var pips: Node3D = BeamPips.new()
	world.add_child(pips)
	await process_frame
	# Adapter value: catalog emission equals color, shipped
	# Merlin emission is deeper ice. Pre-sync already has it.
	for pip in pips.get_children():
		if pip is MeshInstance3D \
				and pip.material_override \
					is StandardMaterial3D:
			pip.material_override.emission = \
				Color(0.4, 0.8, 1.0)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.8, 4.2)
	world.add_child(cam)
	cam.look_at(Vector3(0, 1.55, 0))
	cam.current = true
	for i in 20:
		await process_frame
	pips.show_stacks(Vector3(0, 2.55, 0), 5)
	await process_frame
	await RenderingServer.frame_post_draw
	var tag := "after"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		tag = args[0]
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/round175_beam_pips_"
		+ tag + ".png")
	var mat: StandardMaterial3D = \
		pips.get_child(0).material_override
	print("ROUND175 BEAM SHOT ", img.get_size(),
		" lit=", pips.lit_count(),
		" emission=", mat.emission)
	quit(0)

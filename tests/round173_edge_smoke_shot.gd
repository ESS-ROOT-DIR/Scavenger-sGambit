extends SceneTree
## Round173 edge smoke eyes: match streams at rim
## 60.5 default alpha, camera inside looking out
## at the south stream. Run before and after the
## catalog sync; same seed, same frame. Harness
## disables visibility-range culling (it culled
## the streams whole under xvfb); shipped range
## 58 is pinned in the round173 pin instead.
## xvfb-run godot --resolution 1280x720 -s \
##   tests/round173_edge_smoke_shot.gd
const EdgeSmoke := preload(
	"res://addons/edge_smoke/edge_smoke.gd")

func _init() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.35, 0.45, 0.6)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.75, 0.85)
	e.ambient_light_energy = 0.8
	env.environment = e
	world.add_child(env)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(140, 140)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.25, 0.35, 0.25)
	plane.material = gmat
	ground.mesh = plane
	world.add_child(ground)
	var streams: Array = EdgeSmoke.build(
		world, 60.0, 340, 58.0)
	for p in streams:
		(p as GPUParticles3D).seed = 173
		(p as GPUParticles3D).visibility_range_end = 0.0
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.5, 50.0)
	world.add_child(cam)
	cam.look_at(Vector3(0, 2.0, 60.5))
	cam.current = true
	for i in 240:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(
		"res://docs/shots/round173_edge_smoke_after.png")
	print("ROUND173 SHOT ", img.get_size(),
		" streams=", streams.size())
	quit(0)

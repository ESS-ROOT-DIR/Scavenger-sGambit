extends SceneTree
## Round 116 eyes: real farm pest-marker builder over
## full plot-stage visuals. Pest image only, no
## plot-number box beside it. The full homestead is
## not rebuilt for this display check.
## xvfb-run godot --resolution 1600x900 \
##   -s tests/round116_pest_marker_shot.gd
const Farm := preload("res://game/farm.gd")
const PlotStages := preload(
	"res://game/plot_stage_visuals.gd")

func _init() -> void:
	root.size = Vector2i(1600, 900)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.35, 0.6, 0.95)
	sky_mat.sky_horizon_color = Color(0.8, 0.9, 1.0)
	sky_mat.ground_bottom_color = Color(0.25, 0.4, 0.2)
	sky_mat.ground_horizon_color = Color(0.8, 0.9, 1.0)
	sky.sky_material = sky_mat
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = \
		Environment.AMBIENT_SOURCE_SKY
	env.environment = environment
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(16, 10)
	ground.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.32, 0.62, 0.28)
	ground.material_override = ground_mat
	world.add_child(ground)
	var farm = Farm.new()
	var kinds := ["aphids", "blight", "moles"]
	farm.meta.farm_plots = []
	farm.plot_pos = []
	farm.pest_nodes = []
	var crop_refs: Array = []
	for i in kinds.size():
		var at := Vector3(-2.6 + float(i) * 2.6, 0, 0)
		farm.meta.farm_plots.append({
			"state": "full", "seed_kind": "herb",
			"pest": {"kind": kinds[i], "severity": 2}})
		farm.plot_pos.append(at)
		farm.pest_nodes.append(null)
		crop_refs.append(PlotStages.build(
			world, "full", at, "herb"))
		farm._refresh_pest_marker(i)
		var marker: Label3D = farm.pest_nodes[i]
		farm.remove_child(marker)
		world.add_child(marker)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 2.7, 6.4),
		Vector3(0, 1.05, 0))
	cam.current = true
	for frame in 24:
		var t := float(frame) * 0.08
		for i in kinds.size():
			var marker: Label3D = farm.pest_nodes[i]
			marker.position.y = farm.plot_pos[i].y + 2.2 \
				+ sin(t * 3.0 + i) * 0.12
			marker.scale = Vector3.ONE \
				* (1.0 + sin(t * 5.0 + i) * 0.15)
			PlotStages.animate(crop_refs[i], t)
		await process_frame
	await RenderingServer.frame_post_draw
	var out := "res://docs/shots/round116_pest_markers.png"
	root.get_texture().get_image().save_png(out)
	var texts: Array = []
	for i in kinds.size():
		texts.append(farm.pest_nodes[i].text)
	print("SHOT ", out, " texts=", texts)
	quit(0)

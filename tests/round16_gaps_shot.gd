extends SceneTree
## Round sixteen eyes-on: plots from a tampered save
## after SaveClean. Valid full herb stands, the junk
## row renders as an empty bed in its own spot, valid
## watered mint stands. Positions never shift.
## Phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round16_gaps_shot.gd
const Meta := preload("res://game/meta.gd")
const PlotStages := preload(
	"res://game/plot_stage_visuals.gd")
const Textures := preload("res://addons/skins/textures.gd")

func _init() -> void:
	var meta = Meta.new()
	meta.apply_parsed({"farm_wipe_v": 2, "gift_field_v": 3,
		"plot_count": 3, "farm_plots": [
			{"state": "full", "seed_kind": "herb",
				"planted_at": {"junk": 1},
				"pest": {"kind": "aphids", "severity": 2}},
			"not a plot",
			{"state": "watered", "seed_kind": "swift_mint",
				"watered": true}]}, 777)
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
	plane.size = Vector2(40, 30)
	ground.mesh = plane
	ground.material_override = Textures.material(
		"grass", Color(0.32, 0.62, 0.28), 0.9)
	world.add_child(ground)
	for i in meta.farm_plots.size():
		var plot: Dictionary = meta.farm_plots[i]
		PlotStages.build(world, str(plot.get("state", "empty")),
			Vector3(-2.6 + float(i) * 2.6, 0, 0),
			str(plot.get("seed_kind", "herb")))
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 3.0, 5.2),
		Vector3(0, 0.3, 0))
	cam.current = true
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round16_gaps.png")
	print("ROUND16 SHOT plots=", meta.farm_plots)
	quit(0)

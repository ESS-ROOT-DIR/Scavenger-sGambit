extends SceneTree
## Round forty-one eyes: talk bubbles runic/emoji,
## torch fire red core day + night, watering pour,
## HUD contexts pier/fence, no crafting button.
## xvfb-run godot --resolution 2400x1080 -s
## tests/round41_gaps_shot.gd
const TalkBubble := preload(
	"res://addons/talk_bubble/talk_bubble.gd")
const CookingStations := preload(
	"res://addons/cooking_stations/cooking_stations.gd")

func _shot(path: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)

func _init() -> void:
	root.size = Vector2i(2400, 1080)
	# --- Bubbles over simple heads, plain backdrop.
	var world := Node3D.new()
	root.add_child(world)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.9, 6.2)
	cam.look_at(Vector3(0, 1.7, 0))
	world.add_child(cam)
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	world.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.65, 0.85)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.85, 0.9)
	e.ambient_light_energy = 0.7
	env.environment = e
	world.add_child(env)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var contents := [
		{"kind": "runic", "text": TalkBubble.runic_line(rng) + "?"},
		{"kind": "laugh", "text": "🤣"},
		{"kind": "confusion", "text": "🤔??"},
		{"kind": "surprise", "text": "😲!"},
	]
	for i in contents.size():
		var head := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.32
		sph.height = 0.64
		head.mesh = sph
		var mat := StandardMaterial3D.new()
		mat.albedo_color = [Color(0.85, 0.6, 0.45),
			Color(0.5, 0.7, 0.9), Color(0.9, 0.5, 0.5),
			Color(0.6, 0.85, 0.55)][i]
		head.material_override = mat
		head.position = Vector3(-2.4 + float(i) * 1.6, 1.35, 0)
		world.add_child(head)
		var bubble := TalkBubble.build(head)
		bubble.position = Vector3(0, 0.95, 0)
		TalkBubble.show_content(bubble, contents[i], 0.0)
		TalkBubble.tick(bubble, 0.5)
	await _shot("res://docs/shots/round41_bubbles.png")
	# Cast words: Fair grey, Good yellow, Great green,
	# PERFECT purple gold border, screen center.
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var words := [["Fair", Color(0.62, 0.62, 0.66)],
		["Good", Color(1.0, 0.85, 0.15)],
		["Great!", Color(0.25, 0.9, 0.35)],
		["PERFECT!!", Color(0.62, 0.25, 0.95)]]
	for i in words.size():
		var w := Label.new()
		w.text = words[i][0]
		w.position = Vector2(60 + (i % 2) * 800, 100 + (i / 2) * 180)
		w.size = Vector2(440, 90)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		w.add_theme_font_size_override("font_size", 64)
		w.add_theme_color_override("font_color", words[i][1])
		w.add_theme_constant_override("outline_size", 14)
		w.add_theme_color_override("font_outline_color",
			Color(1.0, 0.78, 0.15) if i == 3
			else Color(0.25, 0.08, 0.35))
		w.add_theme_color_override("font_shadow_color",
			Color(0, 0, 0, 0.7))
		w.add_theme_constant_override("shadow_offset_x", 4)
		w.add_theme_constant_override("shadow_offset_y", 5)
		layer.add_child(w)
	await _shot("res://docs/shots/round41_cast_words.png")
	for w in layer.get_children():
		w.queue_free()
	var ladder := [["MINNOW", Color(0.62, 0.62, 0.66), false],
		["CARP", Color(0.25, 0.9, 0.35), false],
		["CATFISH", Color(0.30, 0.55, 1.0), false],
		["EMBER KOI", Color(0.62, 0.25, 0.95), true]]
	for i in ladder.size():
		var w2 := Label.new()
		w2.text = ladder[i][0]
		w2.position = Vector2(60 + (i % 2) * 800,
			100 + (i / 2) * 180)
		w2.size = Vector2(600, 90)
		w2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		w2.add_theme_font_size_override("font_size", 64)
		w2.add_theme_color_override("font_color", ladder[i][1])
		w2.add_theme_constant_override("outline_size", 14)
		w2.add_theme_color_override("font_outline_color",
			Color(1.0, 0.78, 0.15) if ladder[i][2]
			else Color(0.25, 0.08, 0.35))
		layer.add_child(w2)
	await _shot("res://docs/shots/round41_rarity_ladder.png")
	layer.queue_free()
	world.queue_free()
	for i in 4:
		await process_frame

	# Torch standalone day/night: pole + layered flame.
	var torch_world := Node3D.new()
	root.add_child(torch_world)
	var tcam := Camera3D.new()
	tcam.position = Vector3(0, 1.8, 4.2)
	torch_world.add_child(tcam)
	tcam.look_at_from_position(Vector3(0, 1.8, 4.2), Vector3(0, 1.5, 0))
	tcam.current = true
	var tsun := DirectionalLight3D.new()
	tsun.rotation_degrees = Vector3(-50, -30, 0)
	torch_world.add_child(tsun)
	var tenv := WorldEnvironment.new()
	var te := Environment.new()
	te.background_mode = Environment.BG_COLOR
	te.background_color = Color(0.45, 0.65, 0.85)
	te.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	te.ambient_light_color = Color(0.8, 0.85, 0.9)
	te.ambient_light_energy = 0.7
	tenv.environment = te
	torch_world.add_child(tenv)
	var refs := {"roots": {}, "spots": {}, "flames": [],
		"bubbles": [], "lights": [], "brew": null}
	var pole := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 0.05
	pcyl.bottom_radius = 0.07
	pcyl.height = 1.7
	pole.mesh = pcyl
	pole.position = Vector3(0, 0.85, 0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.42, 0.3, 0.18)
	pole.material_override = pmat
	torch_world.add_child(pole)
	CookingStations._flames(torch_world, Vector3(0, 2.05, 0), 0.85, refs)
	CookingStations.animate(refs, 1.37)
	await _shot("res://docs/shots/round41_torch_day.png")
	te.background_color = Color(0.03, 0.04, 0.10)
	te.ambient_light_energy = 0.12
	tsun.light_energy = 0.15
	CookingStations.animate(refs, 2.71)
	await _shot("res://docs/shots/round41_torch_night.png")
	quit(0)

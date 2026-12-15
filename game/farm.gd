extends Node3D
var player: CharacterBody3D
var cam: Camera3D
var meta = preload("res://game/meta.gd").new()
var status: Label
var selected := 0
var slots := ["Seed", "Water", "Meal"]
var crops: Array = []
var touch
var cam_yaw := 0.0
var cam_dist := 6.0
const FarmWeather := preload("res://game/farm_weather.gd")
const Mailbox := preload("res://game/mailbox.gd")
var farm_day := 0
var weather := "clear"
var phase := "day"
var mailbox_pos := Vector3(3, 0, 12)
func _ready() -> void:
	meta.load_meta()
	for a in ["jump","dash","move_forward","move_back","move_left","move_right"]:
		if not InputMap.has_action(a): InputMap.add_action(a)
	while meta.farm_plots.size() < meta.plot_count:
		meta.farm_plots.append({"state": "empty", "planted_at": 0})
	var now := int(Time.get_unix_time_from_system())
	farm_day = FarmWeather.day_index(now)
	weather = FarmWeather.weather_for(meta.world_seed, farm_day)
	var clock := Time.get_time_dict_from_system()
	var hour := float(clock.hour) + float(clock.minute) / 60.0
	phase = FarmWeather.phase_of(hour)
	Mailbox.daily(meta.mail, meta.rival_state, farm_day,
		FarmWeather.weather_for(meta.world_seed, farm_day + 1))
	if FarmWeather.effects(weather, phase).auto_water:
		for p in meta.farm_plots:
			if str(p.get("state", "")) == "growing":
				p.state = "ready"
	meta.save_meta()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(FarmWeather.sun_pitch(hour), -30, 0)
	sun.light_energy = FarmWeather.sun_energy(weather, phase)
	add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = FarmWeather.sky_color(weather, phase)
	env.environment = e
	add_child(env)
	_box(Vector3(10,-0.5,0), Vector3(40,1,60), Color(0.3,0.65,0.3), true, "grass")
	_box(Vector3(-20,-0.5,16), Vector3(20,1,28), Color(0.3,0.65,0.3), true, "grass")
	_box(Vector3(-14,-0.5,0), Vector3(8,1,4), Color(0.3,0.65,0.3), true, "grass")
	_box(Vector3(-17,-0.5,-3), Vector3(14,1,2), Color(0.3,0.65,0.3), true, "grass")
	_box(Vector3(-12,-0.5,-1), Vector3(4,1,2), Color(0.3,0.65,0.3), true, "grass")
	_box(Vector3(-15,-0.5,-5), Vector3(6,1,2), Color(0.3,0.65,0.3), true, "grass")
	_box(Vector3(-20,-0.5,-9), Vector3(10,1,2), Color(0.3,0.65,0.3), true, "grass")
	_box(Vector3(0,-0.8,0), Vector3(60,0.2,60), Color(0.01,0.05,0.2), true, "water")
	_box(Vector3(0,-0.35,0), Vector3(60,0.1,60), Color(0.3,0.65,0.95), false, "water")
	for i in 3:
		_box(Vector3(-14.5, -0.05, -8.0 + i * 1.5), Vector3(2.6, 0.25, 1.6), Color(0.55,0.38,0.22), true, "plank")
	_box(Vector3(-15.9, 0.45, -6.5), Vector3(0.18, 0.18, 4.2), Color(0.45,0.3,0.18), false, "bark")
	_box(Vector3(-13.1, 0.45, -6.5), Vector3(0.18, 0.18, 4.2), Color(0.45,0.3,0.18), false, "bark")
	_box(Vector3(-10,-0.45,-2), Vector3(3,0.3,3), Color(0.3,0.6,0.3), true, "grass")
	_box(Vector3(-9,-0.2,1), Vector3(3,0.4,3), Color(0.3,0.62,0.3), true, "grass")
	_box(Vector3(18,0.25,-8), Vector3(22,0.5,18), Color(0.32,0.66,0.3), true, "grass")
	_box(Vector3(8,0.12,-8), Vector3(4,0.25,10), Color(0.32,0.66,0.3), true, "grass")
	for p in [Vector3(-13,-0.5,-11),Vector3(-19,-0.55,-4),Vector3(-8,-0.45,-13),Vector3(-24,-0.6,-16),Vector3(-16,-0.5,0)]:
		_sphere(p, 0.9, Color(0.5,0.52,0.55))
	for i in 14:
		var a := float(i) * 0.9
		_cattail(Vector3(-22 + sin(a) * 5.0, -0.4, -20 + cos(a) * 4.0))
		_box(Vector3(-27 + (i % 5) * 2.4 + sin(i*2.3), -0.28, -26 + (i / 5) * 3.0 + cos(i*1.7)), Vector3(1.1,0.06,1.1), Color(0.2,0.6,0.28), false, "leaf")
	_box(Vector3(12,0.68,-8), Vector3(6,0.36,6), Color(0.4,0.25,0.12), true)
	preload("res://game/farm_visuals.gd").build_structures(self, {"hut_at": Vector2(20,12), "forge_at": Vector2(20,2), "dock_at": null, "furnace_built": meta.furnace})
	_box(mailbox_pos + Vector3(0,0.5,0), Vector3(0.18,1.0,0.18), Color(0.45,0.3,0.18))
	_box(mailbox_pos + Vector3(0,1.15,0), Vector3(0.9,0.55,0.6),
		Color(0.85,0.2,0.15) if Mailbox.unread_count(meta.mail) > 0 else Color(0.35,0.4,0.5))
	player = preload("res://game/player.gd").new()
	player.position = Vector3(0,0.1,8)
	add_child(player)
	cam = Camera3D.new()
	add_child(cam)
	var layer := CanvasLayer.new()
	add_child(layer)
	touch = preload("res://game/touch_controls.gd").new()
	touch.profile = "farm"
	layer.add_child(touch)
	touch.attack_pressed.connect(func() -> void: _on_button("Use"))
	touch.interact_pressed.connect(func() -> void: _on_button("Interact"))
	touch.craft_pressed.connect(func() -> void: _on_button("Bag"))
	touch.look_dragged.connect(func(rel: Vector2, _at: Vector2) -> void: cam_yaw -= rel.x * 0.005)
	touch.zoom_changed.connect(func(amount: float) -> void: cam_dist = clampf(cam_dist + amount, 6.0, 30.0))
	var b := Button.new()
	b.text = "Back to Hub"
	b.position = Vector2(20,20)
	b.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://game/hub.tscn"))
	layer.add_child(b)
	for i in 13:
		var x := 8.8 + i * 0.53
		_box(Vector3(x, 0.5, -11.2), Vector3(0.18, 1.0, 0.18), Color(0.85,0.8,0.7), false)
		_box(Vector3(x, 0.5, -4.8), Vector3(0.18, 1.0, 0.18), Color(0.85,0.8,0.7), false)
		var z := -11.2 + i * 0.53
		_box(Vector3(8.8, 0.5, z), Vector3(0.18, 1.0, 0.18), Color(0.85,0.8,0.7), false)
		_box(Vector3(15.2, 0.5, z), Vector3(0.18, 1.0, 0.18), Color(0.85,0.8,0.7), false)
	for i in 9:
		var crop := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.05
		cone.bottom_radius = 0.35
		cone.height = 1.0
		crop.mesh = cone
		crop.material_override = preload("res://addons/skins/textures.gd").material("leaf", Color(0.25,0.75,0.3), 0.8)
		crop.position = Vector3(10.5 + (i % 3) * 1.5, 1.3, -9.5 + (i / 3) * 1.5)
		add_child(crop)
		crops.append(crop)
	_refresh_crops()
	for i in 3:
		var slot := Button.new()
		slot.text = slots[i]
		slot.position = Vector2(430 + i * 110, 610)
		slot.size = Vector2(100, 70)
		var idx := i
		slot.pressed.connect(func() -> void: selected = idx; _say("Selected " + slots[idx] + " stays selected"))
		layer.add_child(slot)
	var label := Label.new()
	label.text = "Homestead Farm\nDay %d  %s  %s  Mail %d" % [farm_day, phase, weather, Mailbox.unread_count(meta.mail)]
	status = label
	label.position = Vector2(20,70)
	layer.add_child(label)
func _box(pos: Vector3, size: Vector3, color: Color, solid := true, kind := "") -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	m.mesh = box
	m.position = pos
	var Textures = preload("res://addons/skins/textures.gd")
	Textures.set_quality("best")
	if kind == "":
		kind = "grass" if color.g > 0.5 else "dirt" if color.g < 0.3 and color.r > 0.3 else "plank" if color.r > 0.5 else "stone"
	m.material_override = _water_mat(color) if kind == "water" else Textures.material(kind, color, 0.8)
	add_child(m)
	if not solid:
		return
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	add_child(body)
func _process(delta: float) -> void:
	var input: Vector2 = touch.stick if touch else Vector2.ZERO
	player.move_input = Vector2(input.x, -input.y)
	player.move_yaw = cam_yaw
	if input.length() > 0.1:
		var wish: Vector3 = player._wish_dir()
		player.facing_yaw = atan2(-wish.x, -wish.z)
	if (player.position.x > -12.0 or player.position.z > -3.5) and player.position.x < -8.0 and player.position.z < 0.0:
		player.position.y = maxf(player.position.y, -0.05)
	if absf(player.position.x+14.5)<1.8 and player.position.z > -10.0 and player.position.z < -3.0:
		player.position.y = maxf(player.position.y, 0.2)
	if absf(player.position.x-12)<3.6 and absf(player.position.z+8)<3.6:
		player.position.y = maxf(player.position.y, 1.25)
	cam.position = player.position + Vector3(sin(cam_yaw), 0.8, cos(cam_yaw)) * cam_dist
	cam.look_at(player.position + Vector3.UP)

func _say(t: String) -> void:
	status.text = "Homestead Farm\n" + t
func _refresh_crops() -> void:
	for i in crops.size():
		var st := str(meta.farm_plots[i].get("state", "empty"))
		crops[i].visible = st in ["growing", "ready"]
		crops[i].scale = Vector3.ONE * (1.4 if st == "ready" else 0.7)
func _nearest_plot() -> int:
	var best := -1
	var bd := 2.2
	for i in crops.size():
		var d := player.position.distance_to(crops[i].position)
		if d < bd:
			bd = d
			best = i
	return best
func _on_button(kind: String) -> void:
	if kind == "Bag":
		_show_bag()
		return
	var i := _nearest_plot()
	if player.position.distance_to(mailbox_pos) < 2.5:
		var m := Mailbox.read_next(meta.mail)
		if m.is_empty():
			_say("Mailbox empty. %s, %s." % [phase, weather])
		else:
			_say("%s mail from %s: %s (%d unread)" % [str(m.kind), str(m.sender),
				str(m.body), Mailbox.unread_count(meta.mail)])
	elif player.position.distance_to(Vector3(-18, 0, -14)) < 12.0:
		if meta.bait <= 0:
			_say("No bait")
			return
		meta.bait -= 1
		meta.fish_casts += 1
		meta.fish_stock["minnow"] = int(meta.fish_stock.get("minnow", 0)) + 1
		_say("Caught Minnow bait %d" % meta.bait)
	elif i >= 0:
		var plot: Dictionary = meta.farm_plots[i]
		if kind == "Interact" and str(plot.state) == "empty":
			plot.state = "tilled"
			_say("Tilled plot %d" % (i + 1))
		elif kind == "Use" and selected == 0 and str(plot.state) in ["empty", "tilled"] and meta.seeds > 0:
			meta.seeds -= 1
			plot.state = "growing"
			plot.planted_at = int(Time.get_unix_time_from_system())
			_say("Planted plot %d seeds %d" % [i + 1, meta.seeds])
		elif kind == "Use" and selected == 1 and str(plot.state) == "growing":
			plot.state = "ready"
			_say("Watered ready plot %d" % (i + 1))
		elif kind == "Interact" and str(plot.state) == "ready":
			plot.state = "empty"
			meta.farm_herbs += 2
			var got := randi_range(0, 3)
			meta.seeds += got
			_say("Harvested +2 herbs +%d seeds (seeds %d)" % [got, meta.seeds])
		else:
			_say("Plot %d %s" % [i + 1, str(plot.state)])
		meta.farm_plots[i] = plot
		_refresh_crops()
	else:
		_say("%s, %s. Mailbox by the hut path, %d unread." % [phase, weather, Mailbox.unread_count(meta.mail)])
	meta.save_meta()

func _water_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.metallic = 0.4
	mat.roughness = 0.15
	return mat

var bag_panel: PanelContainer
func _show_bag() -> void:
	if bag_panel:
		bag_panel.visible = not bag_panel.visible
		return
	bag_panel = PanelContainer.new()
	bag_panel.position = Vector2(340, 90)
	bag_panel.size = Vector2(600, 500)
	var grid := GridContainer.new()
	grid.columns = 4
	bag_panel.add_child(grid)
	for spec in [["Seeds", meta.seeds, "herb"], ["Herbs", meta.farm_herbs, "herb"], ["Bait", meta.bait, "meat"], ["Meals", meta.meals, "meat"], ["Potions", meta.potions, "bandage"], ["Shards", meta.shards, "iron"], ["Embers", meta.embers, "iron"], ["Plots", meta.plot_count, "wood"]]:
		var cell := VBoxContainer.new()
		var icon := TextureRect.new()
		icon.texture = load("res://assets/icons/%s.png" % spec[2])
		icon.custom_minimum_size = Vector2(90, 90)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cell.add_child(icon)
		var lab := Label.new()
		lab.text = "%s x%d" % [spec[0], spec[1]]
		cell.add_child(lab)
		grid.add_child(cell)
	get_child(get_child_count() - 1).add_child(bag_panel)

func _sphere(pos: Vector3, r: float, color: Color) -> void:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 1.4
	m.mesh = sm
	m.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	m.material_override = mat
	add_child(m)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = r
	col.shape = shape
	body.add_child(col)
	body.position = pos
	add_child(body)
func _cattail(pos: Vector3) -> void:
	_box(pos + Vector3(0,0.7,0), Vector3(0.08,1.4,0.08), Color(0.25,0.55,0.25), false, "leaf")
	_box(pos + Vector3(0,1.45,0), Vector3(0.16,0.5,0.16), Color(0.4,0.25,0.12), false, "bark")

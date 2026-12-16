extends Node3D
## Homestead Farm scene. The ground is the shared Heightmap (see
## farm_layout.gd for the pads, plot grid, pond and pier); this file
## dresses it, wires the player, and runs the plot/fishing/mail
## interactions. Everything sits on terrain height queries, there are
## no hand-placed ground boxes and no player y patches.
var player: CharacterBody3D
var cam: Camera3D
var meta = preload("res://game/meta.gd").new()
var status: Label
var selected := 0
var slot_buttons: Array = []
var slots := ["Seed", "Water", "Meal"]
var touch
var cam_yaw := 0.0
var cam_dist := 6.0
const FarmWeather := preload("res://game/farm_weather.gd")
const FarmLayout := preload("res://game/farm_layout.gd")
const FarmVisuals := preload("res://game/farm_visuals.gd")
const PlotStages := preload("res://game/plot_stage_visuals.gd")
const Mailbox := preload("res://game/mailbox.gd")
const FarmInterior := preload("res://game/farm_interior_visuals.gd")
const FarmPc := preload("res://game/farm_pc.gd")
const Textures := preload("res://addons/skins/textures.gd")
var farm_day := 0
var weather := "clear"
var phase := "day"
var mailbox_pos := Vector3(3, 0, 12)
var layout: Dictionary = {}
var terrain: RefCounted
var plot_pos: Array = []      ## Vector3 per plot, ground height included
var crop_nodes: Array = []    ## Node3D or null per plot
var crop_stage: Array = []    ## stage string currently built per plot
var crop_refs: Array = []     ## PlotStageVisuals refs per plot
var pond_refs: Dictionary = {}
var interior_refs: Dictionary = {}
var farm_pc: Node3D
var pond_pos := Vector3.ZERO
var ui: CanvasLayer
var _t := 0.0
var _refresh_clock := 0.0

func _ready() -> void:
	meta.load_meta()
	Textures.set_quality("ultra")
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
	# Timers OFF: stages advance by action only. Legacy clock
	# states normalize onto the five stage looks on entry, so a
	# crop stuck "growing" becomes seeded/watered and can move.
	for p in meta.farm_plots:
		p.state = PlotStages.stage_for(p)
	meta.save_meta()
	_build_sky(hour)
	_build_world()
	_build_player()
	_build_ui()
	_refresh_crops()

func _build_sky(hour: float) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(FarmWeather.sun_pitch(hour), -30, 0)
	sun.light_energy = FarmWeather.sun_energy(weather, phase)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = FarmWeather.sky_color(weather, phase)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.62, 0.75)
	e.ambient_light_energy = 0.55 if phase == "night" else 0.35
	env.environment = e
	add_child(env)

# --- world ---------------------------------------------------------

func _build_world() -> void:
	layout = FarmLayout.build(int(meta.world_seed), meta.plot_count)
	terrain = layout["terrain"]
	var ground_mat: StandardMaterial3D = Textures.material("grass", Color.WHITE, 0.32).duplicate()
	ground_mat.vertex_color_use_as_albedo = true
	terrain.build(self, ground_mat)
	_build_bounds()
	_build_pond()
	_build_pier()
	_build_field()
	FarmVisuals.build_structures(self, {"hut_at": FarmLayout.hut_at(),
		"forge_at": FarmLayout.forge_at(), "dock_at": null,
		"furnace_built": meta.furnace, "seed": int(meta.world_seed)})
	_build_hut_interior()
	_build_mailbox()
	_build_dressing()
	for item in FarmLayout.scatter(terrain, int(meta.world_seed), layout["keepouts"]):
		if item["kind"] == "tree":
			_tree(item["at"], float(item["scale"]))
		else:
			_rock(item["at"], float(item["scale"]), float(item["yaw"]))

## The map is 80m with a flat rim; invisible walls keep the player on it.
func _build_bounds() -> void:
	var edge := FarmLayout.SIZE * 0.5 - 1.0
	for side in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		var along := Vector3(absf(side.z), 0, absf(side.x))
		shape.size = Vector3(1, 12, 1) + along * (FarmLayout.SIZE - 1.0)
		col.shape = shape
		body.add_child(col)
		body.position = side * (edge + 0.5) + Vector3(0, 5, 0)
		add_child(body)

func _build_pond() -> void:
	var water_r: float = layout["water_r"]
	pond_pos = Vector3(FarmLayout.POND_AT.x, FarmLayout.WATER_Y, FarmLayout.POND_AT.y)
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = water_r + 0.3
	disc.bottom_radius = water_r + 0.3
	disc.height = 0.05
	disc.radial_segments = 40
	water.mesh = disc
	water.material_override = _water_mat(Color(0.3, 0.65, 0.95))
	water.position = pond_pos
	add_child(water)
	pond_refs = FarmVisuals.dress_pond(self, pond_pos, water_r, int(meta.world_seed))

## Short plank pier from the dry landing pad out over the water.
## Its top matches the pad height, so the walk on is flush.
## Hut interior inside the existing hut shell, no double room:
## furniture + PC desk only, terminal loads hidden until used.
func _build_hut_interior() -> void:
	var hut := FarmLayout.hut_at()
	var origin := Vector3(hut.x, 0.05, hut.y)
	var hut_yaw := FarmVisuals.facing_toward(hut, Vector2.ZERO)
	# PC is present and usable in the house: hiding it
	# behind an unlanded gift flag left Micheal with a
	# room and no interactable. Free-play shelf until
	# cartridges are owned.
	meta.has_home_pc = true
	interior_refs = FarmInterior.build(self, {
		"pc_state": "installed",
		"phase": phase, "origin": origin, "shell": false,
		"yaw": hut_yaw})
	farm_pc = FarmPc.new()
	farm_pc.position = origin
	farm_pc.rotation.y = hut_yaw
	add_child(farm_pc)
	farm_pc.setup(interior_refs, meta.owned_cartridges,
		meta.owned_cartridges.is_empty(), true)

func _build_pier() -> void:
	var pier: Dictionary = layout["pier"]
	var landing: Vector2 = pier["landing"]
	var dir: Vector2 = pier["dir"]
	var length: float = pier["length"]
	var width: float = pier["width"]
	var start := landing - dir * 0.8
	var mid := start + dir * (length * 0.5)
	_box(Vector3(mid.x, FarmLayout.PIER_TOP - 0.125, mid.y),
		Vector3(length, 0.25, width), Color(0.55, 0.38, 0.22), true, "plank")
	for k in 3:
		var at := start + dir * (length * float(k) / 2.0)
		for side in [-1.0, 1.0]:
			var post_h: float = FarmLayout.PIER_TOP - FarmLayout.POND_FLOOR + 0.7
			_box(Vector3(at.x, FarmLayout.POND_FLOOR + post_h * 0.5, at.y + side * (width * 0.5 - 0.1)),
				Vector3(0.22, post_h, 0.22), Color(0.45, 0.3, 0.18), false, "bark")

func _build_field() -> void:
	var positions: Array = layout["plots"]
	for i in positions.size():
		var p: Vector2 = positions[i]
		var y: float = terrain.height_at(p.x, p.y)
		plot_pos.append(Vector3(p.x, y, p.y))
		crop_nodes.append(null)
		crop_stage.append("")
		crop_refs.append({})
	_build_fence()

## Fence round the beds with a gate gap facing the spawn side.
func _build_fence() -> void:
	var f: float = float(layout["field_half"]) + 0.9
	var c := FarmLayout.FIELD_AT
	var x0 := c.x - f
	var x1 := c.x + f
	var z0 := c.y - f
	var z1 := c.y + f
	var gap := 1.2
	_fence_run(Vector2(x0, z0), Vector2(x1, z0))
	_fence_run(Vector2(x0, z0), Vector2(x0, z1))
	_fence_run(Vector2(x1, z0), Vector2(x1, z1))
	_fence_run(Vector2(x0, z1), Vector2(c.x - gap, z1))
	_fence_run(Vector2(c.x + gap, z1), Vector2(x1, z1))

func _fence_run(a: Vector2, b: Vector2) -> void:
	var length := a.distance_to(b)
	if length < 0.1:
		return
	var posts := maxi(2, int(ceil(length / 1.2)) + 1)
	for k in posts:
		var p := a.lerp(b, float(k) / float(posts - 1))
		var y: float = terrain.height_at(p.x, p.y)
		_box(Vector3(p.x, y + 0.5, p.y), Vector3(0.14, 1.0, 0.14), Color(0.85, 0.8, 0.7), false, "plank")
	var mid := (a + b) * 0.5
	var y_mid: float = terrain.height_at(mid.x, mid.y)
	var yaw := atan2(-(b.y - a.y), b.x - a.x)
	for rail_y in [0.45, 0.85]:
		var rail := _box(Vector3(mid.x, y_mid + rail_y, mid.y), Vector3(length, 0.07, 0.06),
			Color(0.8, 0.75, 0.65), false, "plank")
		rail.rotation.y = yaw

func _build_mailbox() -> void:
	var y: float = terrain.height_at(mailbox_pos.x, mailbox_pos.z)
	mailbox_pos.y = y
	_box(Vector3(mailbox_pos.x, y + 0.5, mailbox_pos.z), Vector3(0.18, 1.0, 0.18), Color(0.45, 0.3, 0.18), false, "bark")
	_box(Vector3(mailbox_pos.x, y + 1.15, mailbox_pos.z), Vector3(0.9, 0.55, 0.6),
		Color(0.85, 0.2, 0.15) if Mailbox.unread_count(meta.mail) > 0 else Color(0.35, 0.4, 0.5), false, "stone")

## Sexy farm dressing: grass tufts, flowers, bushes, path stones,
## extra trees round the rim. Seeded, keepouts respected by hand.
func _build_dressing() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(meta.world_seed) ^ 0xFA12
	var leaf := Textures.material("leaf", Color(0.3, 0.68, 0.3), 0.8)
	var leaf2 := Textures.material("leaf", Color(0.45, 0.78, 0.35), 0.8)
	var stone := Textures.material("stone", Color(0.62, 0.6, 0.55), 0.8)
	var flower_cols := [Color(0.95, 0.55, 0.7), Color(0.98, 0.85, 0.35),
		Color(0.75, 0.6, 0.95), Color(0.98, 0.95, 0.9)]
	var centers := [FarmLayout.POND_AT, FarmLayout.FIELD_AT, FarmLayout.SPAWN_AT,
		FarmLayout.hut_at(), FarmLayout.forge_at()]
	var placed := 0
	var tries := 0
	while placed < 420 and tries < 3000:
		tries += 1
		var p := Vector2(rng.randf_range(-37, 37), rng.randf_range(-37, 37))
		var clear := true
		for c in centers:
			if p.distance_to(c) < 7.0:
				clear = false
		if not clear:
			continue
		var y: float = terrain.height_at(p.x, p.y)
		if y < -0.2:
			continue
		var roll := rng.randf()
		var m := MeshInstance3D.new()
		if roll < 0.62: # grass tuft
			var cone := CylinderMesh.new()
			cone.top_radius = 0.02
			cone.bottom_radius = rng.randf_range(0.16, 0.3)
			cone.height = rng.randf_range(0.35, 0.7)
			cone.radial_segments = 6
			m.mesh = cone
			m.material_override = leaf if placed % 2 == 0 else leaf2
			m.position = Vector3(p.x, y + cone.height * 0.5, p.y)
		elif roll < 0.8: # flower
			var ball := SphereMesh.new()
			ball.radius = 0.11
			ball.height = 0.16
			ball.radial_segments = 8
			ball.rings = 4
			m.mesh = ball
			m.material_override = Textures.material("cloth",
				flower_cols[placed % flower_cols.size()], 0.8)
			m.position = Vector3(p.x, y + 0.32, p.y)
		elif roll < 0.93: # bush
			var ball := SphereMesh.new()
			ball.radius = rng.randf_range(0.45, 0.8)
			ball.height = ball.radius * 1.3
			ball.radial_segments = 10
			ball.rings = 6
			m.mesh = ball
			m.material_override = leaf2
			m.position = Vector3(p.x, y + ball.radius * 0.55, p.y)
		else: # path stone
			var ball := SphereMesh.new()
			ball.radius = rng.randf_range(0.25, 0.45)
			ball.height = ball.radius * 0.7
			ball.radial_segments = 8
			ball.rings = 5
			m.mesh = ball
			m.material_override = stone
			m.position = Vector3(p.x, y + 0.05, p.y)
		m.rotation.y = rng.randf() * TAU
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		placed += 1
	for i in 26: # rim trees, fake forest wall
		var a := TAU * float(i) / 26.0 + rng.randf_range(-0.06, 0.06)
		var r := rng.randf_range(33.0, 37.5)
		var p := Vector2(cos(a) * r, sin(a) * r)
		_tree(Vector3(p.x, terrain.height_at(p.x, p.y), p.y),
			rng.randf_range(1.2, 1.9))

func _tree(at: Vector3, s: float) -> void:
	var trunk_h := 2.2 * s
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.16 * s
	tm.bottom_radius = 0.26 * s
	tm.height = trunk_h
	tm.radial_segments = 8
	trunk.mesh = tm
	trunk.material_override = Textures.material("bark", Color(0.45, 0.32, 0.2), 0.8)
	trunk.position = at + Vector3(0, trunk_h * 0.5, 0)
	add_child(trunk)
	var leaf_mat := Textures.material("leaf", Color(0.28, 0.58, 0.28), 0.8)
	for k in 3:
		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = (1.25 - float(k) * 0.28) * s
		sm.height = sm.radius * 1.7
		crown.mesh = sm
		crown.material_override = leaf_mat
		crown.position = at + Vector3(0, trunk_h + float(k) * 0.8 * s - 0.2, 0)
		add_child(crown)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.28 * s
	shape.height = trunk_h
	col.shape = shape
	body.add_child(col)
	body.position = at + Vector3(0, trunk_h * 0.5, 0)
	add_child(body)

func _rock(at: Vector3, s: float, yaw: float) -> void:
	var r := 0.7 * s
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 1.3
	sm.radial_segments = 10
	sm.rings = 6
	m.mesh = sm
	m.material_override = Textures.material("stone", Color(0.5, 0.52, 0.55), 0.8)
	m.position = at + Vector3(0, r * 0.25, 0)
	m.rotation.y = yaw
	add_child(m)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = r * 0.85
	col.shape = shape
	body.add_child(col)
	body.position = at + Vector3(0, r * 0.2, 0)
	add_child(body)

func _box(pos: Vector3, size: Vector3, color: Color, solid := true, kind := "") -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	m.mesh = box
	m.position = pos
	if kind == "":
		kind = "grass" if color.g > 0.5 else "dirt" if color.g < 0.3 and color.r > 0.3 else "plank" if color.r > 0.5 else "stone"
	m.material_override = Textures.material(kind, color, 0.8)
	add_child(m)
	if solid:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		body.position = pos
		add_child(body)
	return m

func _water_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.metallic = 0.4
	mat.roughness = 0.15
	return mat

# --- player, camera, ui --------------------------------------------

func _build_player() -> void:
	player = preload("res://game/player.gd").new()
	player.position = terrain.ground_position(FarmLayout.SPAWN_AT.x, FarmLayout.SPAWN_AT.y, 0.1)
	player.allow_climb = false
	player.floor_max_angle = deg_to_rad(42.0) # walk slopes and ramps
	add_child(player)
	cam = Camera3D.new()
	add_child(cam)

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	touch = preload("res://game/touch_controls.gd").new()
	touch.profile = "farm"
	ui.add_child(touch)
	touch.attack_pressed.connect(func() -> void: _on_button("Use"))
	touch.interact_pressed.connect(func() -> void: _on_button("Interact"))
	touch.craft_pressed.connect(func() -> void: _on_button("Bag"))
	touch.look_dragged.connect(func(rel: Vector2, _at: Vector2) -> void:
		if farm_pc == null or farm_pc.mode == "farm":
			cam_yaw -= rel.x * 0.005)
	touch.zoom_changed.connect(func(amount: float) -> void: cam_dist = clampf(cam_dist + amount, 6.0, 30.0))
	var test_b := Button.new()
	test_b.text = "Test Mode"
	test_b.position = Vector2(1120, 20)
	test_b.pressed.connect(_toggle_test_mode)
	ui.add_child(test_b)
	var b := Button.new()
	b.text = "Back to Hub"
	b.position = Vector2(20,20)
	b.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://game/hub.tscn"))
	ui.add_child(b)
	for i in 3:
		var slot := Button.new()
		slot.position = Vector2(415 + i * 122, 598)
		slot.size = Vector2(112, 88)
		slot.add_theme_font_size_override("font_size", 21)
		var idx := i
		slot.pressed.connect(func() -> void:
			selected = idx
			_refresh_slots()
			_say("Selected " + slots[idx] + " stays selected"))
		ui.add_child(slot)
		slot_buttons.append(slot)
	_refresh_slots()
	var label := Label.new()
	label.text = "Homestead Farm\nDay %d  %s  %s  Mail %d" % [farm_day, phase, weather, Mailbox.unread_count(meta.mail)]
	status = label
	label.position = Vector2(20,70)
	ui.add_child(label)

## Seed/Water/Meal hotbar: coloured, counted, selected glows.
func _refresh_slots() -> void:
	var icons := ["🌱", "💧", "🍲"]
	var cols := [Color(0.16, 0.42, 0.2), Color(0.12, 0.32, 0.55),
		Color(0.55, 0.3, 0.12)]
	var counts := [meta.seeds, meta.water_can, meta.meals]
	for i in slot_buttons.size():
		var slot: Button = slot_buttons[i]
		slot.text = "%s\n%s  ×%d" % [icons[i], slots[i], int(counts[i])]
		var on := i == selected
		var style := StyleBoxFlat.new()
		style.bg_color = cols[i].lightened(0.35 if on else 0.0)
		style.bg_color.a = 0.95 if on else 0.78
		style.corner_radius_top_left = 18
		style.corner_radius_top_right = 18
		style.corner_radius_bottom_left = 18
		style.corner_radius_bottom_right = 18
		style.border_width_left = 4 if on else 2
		style.border_width_right = 4 if on else 2
		style.border_width_top = 4 if on else 2
		style.border_width_bottom = 4 if on else 2
		style.border_color = Color(1, 0.95, 0.55) if on else Color(0, 0, 0, 0.45)
		style.shadow_color = Color(0, 0, 0, 0.5)
		style.shadow_size = 6
		slot.add_theme_stylebox_override("normal", style)
		slot.add_theme_stylebox_override("hover", style)
		slot.add_theme_stylebox_override("pressed", style)
		slot.add_theme_color_override("font_color", Color.WHITE)

var _test_mode := false
var _pc_marker: MeshInstance3D
## PC visible/acquired test mode: gold ring + label over the PC,
## resources acquired (seeds/water/meals/bait full), daylight.
func _toggle_test_mode() -> void:
	_test_mode = not _test_mode
	if _test_mode:
		meta.seeds = maxi(meta.seeds, 99)
		meta.water_can = meta.water_can_capacity()
		meta.meals = maxi(meta.meals, 9)
		meta.bait = maxi(meta.bait, 99)
		if _pc_marker == null:
			var torus := TorusMesh.new()
			torus.inner_radius = 0.55
			torus.outer_radius = 0.7
			torus.rings = 24
			torus.ring_segments = 6
			_pc_marker = MeshInstance3D.new()
			_pc_marker.mesh = torus
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(1, 0.85, 0.25)
			mat.emission_enabled = true
			mat.emission = Color(1, 0.75, 0.2)
			mat.emission_energy_multiplier = 1.5
			_pc_marker.material_override = mat
			_pc_marker.position = farm_pc.DESK \
				+ Vector3(-0.25, -1.12, 0.9)
			farm_pc.add_child(_pc_marker)
			var tag := Label3D.new()
			tag.text = "PC"
			tag.position = farm_pc.DESK \
				+ Vector3(0, 1.6, 0.4)
			tag.font_size = 64
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.modulate = Color(1, 0.9, 0.4)
			tag.outline_size = 10
			farm_pc.add_child(tag)
			_pc_marker.set_meta("tag", tag)
		_pc_marker.visible = true
		(_pc_marker.get_meta("tag") as Node3D).visible = true
		if farm_pc and not farm_pc.acquired:
			meta.has_home_pc = true
			farm_pc.acquire()
			interior_refs = farm_pc._interior
		_say("Test mode ON: PC marked, home PC acquired, resources acquired")
	else:
		if _pc_marker:
			_pc_marker.visible = false
			(_pc_marker.get_meta("tag") as Node3D).visible = false
		_say("Test mode OFF")
	_refresh_slots()

func _process(delta: float) -> void:
	_t += delta
	var pc_open: bool = farm_pc != null \
		and farm_pc.mode != "farm"
	# Separate scene feel: farm UI/buttons/touch fully
	# gone while PC open, restored on exit.
	if ui and ui.visible == pc_open:
		ui.visible = not pc_open
	if touch and touch.visible == pc_open:
		touch.visible = not pc_open
	var input: Vector2 = Vector2.ZERO if pc_open \
		else (touch.stick if touch else Vector2.ZERO)
	player.move_input = Vector2(input.x, -input.y)
	player.move_yaw = cam_yaw
	if input.length() > 0.1:
		var wish: Vector3 = player._wish_dir()
		player.facing_yaw = atan2(-wish.x, -wish.z)
	if player.position.y < -6.0:
		player.position = terrain.ground_position(FarmLayout.SPAWN_AT.x, FarmLayout.SPAWN_AT.y, 0.1)
		player.velocity = Vector3.ZERO
	var target := player.position + Vector3(0, 1.4, 0)
	var hut := FarmLayout.hut_at()
	var hut_yaw := FarmVisuals.facing_toward(hut, Vector2.ZERO)
	var local := Vector2(player.position.x - hut.x,
		player.position.z - hut.y).rotated(-hut_yaw)
	var inside_house := absf(local.x) < 4.6 \
		and absf(local.y) < 4.0
	var eff_dist := minf(cam_dist, 3.4) if inside_house \
		else cam_dist
	var eff_height := 0.42 if inside_house else 0.8
	var desired := player.position \
		+ Vector3(sin(cam_yaw), eff_height, cos(cam_yaw)) \
		* eff_dist
	cam.position = _camera_clear(target, desired, delta)
	cam.look_at(target)
	for i in crop_refs.size():
		if not crop_refs[i].is_empty():
			PlotStages.animate(crop_refs[i], _t)
	if not pond_refs.is_empty():
		FarmVisuals.animate_pond(pond_refs, _t)
	if not interior_refs.is_empty():
		FarmInterior.animate(interior_refs, _t)
	# Timers OFF: no clock refresh. Stages change on action only.

## Pull camera inside walls/roofs so interiors are visible.
var _cam_pos := Vector3.ZERO
func _camera_clear(target: Vector3, desired: Vector3, delta: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(target, desired, 1)
	var hit := space.intersect_ray(query)
	var goal := desired
	if not hit.is_empty():
		var d := target.distance_to(hit.position)
		goal = target + (desired - target).normalized() * clampf(d - 0.35, 1.8, cam_dist)
	if _cam_pos == Vector3.ZERO:
		_cam_pos = goal
	_cam_pos = _cam_pos.lerp(goal, minf(delta * 10.0, 1.0))
	return _cam_pos

func _say(t: String) -> void:
	status.text = "Homestead Farm\n" + t

## One plot visual per stage, bed included: empty looks empty,
## seeded, watered, half, full. Rebuilt only when stage changes.
func _refresh_crops() -> void:
	for i in crop_nodes.size():
		var plot: Dictionary = meta.farm_plots[i]
		var want := PlotStages.stage_for(plot)
		if want == crop_stage[i] and crop_nodes[i]:
			continue
		if crop_nodes[i]:
			crop_nodes[i].queue_free()
			crop_nodes[i] = null
		crop_stage[i] = want
		var refs := PlotStages.build(self, want, plot_pos[i])
		crop_nodes[i] = refs["root"]
		crop_refs[i] = refs

func _nearest_plot() -> int:
	var best := -1
	var bd := 2.2
	for i in plot_pos.size():
		var d := Vector2(player.position.x - plot_pos[i].x, player.position.z - plot_pos[i].z).length()
		if d < bd:
			bd = d
			best = i
	return best

func _on_button(kind: String) -> void:
	# Near the house PC, Interact/Use opens the computer.
	if kind in ["Interact", "Use"] and farm_pc \
			and farm_pc.mode == "farm" \
			and player.position.distance_to(
				farm_pc.to_global(farm_pc.DESK)) < 9.0:
		farm_pc.open_terminal()
		return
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
	elif player.position.distance_to(pond_pos) < float(layout["water_r"]) + 5.0:
		if selected == 1:
			# Filling the can is its own action: no bait spent,
			# no fish caught. Fallthrough here drove bait negative.
			meta.water_can = meta.water_can_capacity()
			_say("Filled watering can at the pond (%d/%d)" % [meta.water_can, meta.water_can_capacity()])
		elif meta.bait <= 0:
			meta.bait = 0
			_say("No bait")
		else:
			meta.bait = maxi(meta.bait - 1, 0)
			meta.fish_casts += 1
			meta.fish_stock["minnow"] = int(meta.fish_stock.get("minnow", 0)) + 1
			_say("Caught Minnow bait %d" % meta.bait)
	elif i >= 0:
		var plot: Dictionary = meta.farm_plots[i]
		var stage := PlotStages.stage_for(plot)
		# Timers OFF, motions instant: plant, water, tend, tend,
		# harvest clears to empty. Water slot and Interact tend
		# both advance watered/half so it is checkable either way.
		if kind == "Use" and selected == 0 and stage == "empty":
			if meta.seeds <= 0:
				_say("No seeds")
			else:
				meta.seeds -= 1
				plot.state = PlotStages.advance(stage, "plant")
				plot.planted_at = int(Time.get_unix_time_from_system())
				plot["watered"] = false
				_say("Seeded plot %d (seeds %d). Water it." % [i + 1, meta.seeds])
		elif kind == "Use" and selected == 1 and stage in ["seeded", "watered", "half"]:
			if meta.water_can <= 0:
				_say("Can is empty. Fill it at the pond.")
			else:
				meta.water_can -= 1
				plot.state = PlotStages.advance(stage, "water")
				plot["watered"] = true
				_say("Plot %d %s (can %d/%d)" % [i + 1, plot.state,
					meta.water_can, meta.water_can_capacity()])
		elif kind == "Interact" and stage in ["watered", "half"]:
			plot.state = PlotStages.advance(stage, "tend")
			_say("Plot %d %s" % [i + 1, plot.state])
		elif kind == "Interact" and stage == "full":
			plot.state = PlotStages.advance(stage, "harvest")
			plot["watered"] = false
			meta.farm_herbs += 2
			var got := randi_range(0, 3)
			meta.seeds += got
			_say("Harvested +2 herbs +%d seeds (seeds %d). Plot empty." % [got, meta.seeds])
		elif stage == "empty":
			_say("Plot %d empty. Select Seed and Use to plant." % (i + 1))
		elif stage == "seeded":
			_say("Plot %d seeded. Select Water and Use." % (i + 1))
		elif stage == "full":
			_say("Plot %d full grown. Interact to harvest." % (i + 1))
		else:
			_say("Plot %d %s. Tend or water it." % [i + 1, stage])
		meta.farm_plots[i] = plot
		_refresh_crops()
	else:
		_say("%s, %s. Mailbox by the hut path, %d unread." % [phase, weather, Mailbox.unread_count(meta.mail)])
	meta.save_meta()
	_refresh_slots()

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
	ui.add_child(bag_panel)

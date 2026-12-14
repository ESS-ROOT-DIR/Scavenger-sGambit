extends Node3D
## Scavenger's Gambit composition root. One script wires the modules
## into a run: heightmap terrain, act clock and lighting, spawn ring,
## shrine pad, resource scatter, player body, camera, HUD.
##
## Scaffold scope, stated plainly: terrain, movement, act clock, and
## phase lighting are real. Rivals are colored capsules on their spawn
## pads, resources are markers, and there is no Brain, crafting, or
## combat yet. Keys 1-4 jump acts for inspection; WASD moves, Space
## jumps, Shift dashes, right-drag orbits, wheel zooms.
##
## Run seed: --seed=ABC234 (code) or --seed=12345 (number) after --.
## Same seed, same terrain, spawns, and scatter on every device.

const Heightmap := preload("res://addons/heightmap/heightmap.gd")
const Textures := preload("res://addons/skins/textures.gd")
const Player := preload("res://game/player.gd")
const TouchControls := preload("res://game/touch_controls.gd")

const MAP_SIZE := 120.0
const SPAWN_RING_RADIUS := 36.0
const RIVAL_COUNT := 7

var run_seed := 1
var _texture_quality := "best"
var act := 0
var elapsed := 0.0
var phase := ""

var _world: Node3D
var _player: CharacterBody3D
var _camera: Camera3D
var _sun: DirectionalLight3D
var _env: WorldEnvironment
var _hud: Label
var _touch: Control
var _toast := ""
var _toast_left := 0.0
var _terrain: RefCounted
var _cam_yaw := 0.0
var _cam_pitch := 0.55
var _cam_dist := 14.0

const PHASE_LIGHT := {
	"day": {"sun": 1.05, "sun_color": Color(1.0, 0.97, 0.9), "sun_rot": Vector3(-55, -30, 0),
		"bg": Color(0.35, 0.5, 0.68), "ambient": Color(0.45, 0.5, 0.6), "ambient_energy": 0.85},
	"dusk": {"sun": 0.55, "sun_color": Color(1.0, 0.62, 0.38), "sun_rot": Vector3(-22, -55, 0),
		"bg": Color(0.32, 0.2, 0.28), "ambient": Color(0.42, 0.32, 0.4), "ambient_energy": 0.7},
	"night": {"sun": 0.16, "sun_color": Color(0.55, 0.68, 1.0), "sun_rot": Vector3(-65, 40, 0),
		"bg": Color(0.03, 0.05, 0.12), "ambient": Color(0.22, 0.28, 0.45), "ambient_energy": 0.65},
	"eclipse": {"sun": 0.35, "sun_color": Color(0.85, 0.45, 0.55), "sun_rot": Vector3(-80, 0, 0),
		"bg": Color(0.10, 0.04, 0.10), "ambient": Color(0.35, 0.22, 0.32), "ambient_energy": 0.6},
}

func _ready() -> void:
	_parse_args()
	# Best tier by default: measured cold boot 6.5s, warm 2.4s on the
	# VM, against maximum at 30s cold. Maximum stays one arg away
	# (--texture-quality=maximum) and hot-loads behind the game.
	Textures.set_quality(_texture_quality)
	Textures.warm_async(["grass", "dirt", "sand", "snow", "stone",
		"cobble", "bark", "leaf", "cloth", "metal"])
	_ensure_input_actions()
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	add_child(_sun)
	_env = WorldEnvironment.new()
	_env.environment = Environment.new()
	_env.environment.background_mode = Environment.BG_COLOR
	_env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.environment.fog_enabled = true
	_env.environment.fog_density = 0.005
	add_child(_env)
	_world = Node3D.new()
	_world.name = "World"
	add_child(_world)
	_player = Player.new()
	_player.name = "Player"
	add_child(_player)
	_camera = Camera3D.new()
	_camera.far = 300.0
	add_child(_camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Label.new()
	_hud.position = Vector2(16, 12)
	_hud.add_theme_font_size_override("font_size", 20)
	_hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_hud.add_theme_constant_override("shadow_offset_x", 2)
	_hud.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_hud)
	_touch = TouchControls.new()
	_touch.name = "TouchControls"
	layer.add_child(_touch)
	_touch.jump_pressed.connect(func() -> void: _player.press_jump())
	_touch.dash_pressed.connect(func() -> void: _player.press_dash())
	_touch.attack_pressed.connect(_on_attack)
	_touch.craft_pressed.connect(func() -> void: _show_toast("Craft: recipes land with the eco-race"))
	_touch.interact_pressed.connect(func() -> void: _show_toast("Use: shrine draft lands next"))
	_touch.look_dragged.connect(func(relative: Vector2) -> void:
		_cam_yaw -= relative.x * 0.005
		_cam_pitch = clampf(_cam_pitch + relative.y * 0.005, 0.08, 1.35))
	_touch.zoom_changed.connect(func(amount: float) -> void:
		_cam_dist = clampf(_cam_dist + amount, 6.0, 30.0))
	build_act(act)

func _on_attack() -> void:
	if _player.press_attack():
		_show_toast("Fists. Combat lands with the Brain.")

func _show_toast(text: String) -> void:
	_toast = text
	_toast_left = 2.5

func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			var value := arg.trim_prefix("--seed=")
			var parsed := RunConfig.parse_seed_code(value)
			run_seed = parsed if parsed >= 0 else absi(int(value))
		elif arg.begins_with("--texture-quality="):
			_texture_quality = arg.trim_prefix("--texture-quality=")
		elif arg.begins_with("--act="):
			act = clampi(int(arg.trim_prefix("--act=")) - 1, 0, RunConfig.ACTS.size() - 1)

func _ensure_input_actions() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE], "dash": [KEY_SHIFT],
		"interact": [KEY_E], "craft": [KEY_C], "attack": [KEY_F],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in keys[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)

## Build one act: terrain from the derived seed, spawn ring pads,
## shrine pad at center, rivals on their pads, seeded scatter.
func build_act(new_act: int) -> void:
	act = clampi(new_act, 0, RunConfig.ACTS.size() - 1)
	elapsed = 0.0
	phase = ""
	for child in _world.get_children():
		child.queue_free()
	var info: Dictionary = RunConfig.ACTS[act]
	var act_seed := RunConfig.derive_seed(run_seed, act)
	_terrain = Heightmap.new(act_seed, MAP_SIZE, str(info["scaffold_biome"]))
	# Chaos profile per act: amplitude, wavelength, ridge, valley,
	# warp, steepness. Wilder than the toolbox defaults on purpose;
	# the walkable-path gate below still owns the final steepness.
	var profile: Array = [
		[2.6, 34.0, 0.45, 0.35, 7.0, 1.35],
		[3.4, 30.0, 0.65, 0.55, 9.0, 1.60],
		[4.2, 28.0, 0.85, 0.35, 11.0, 1.90],
		[3.8, 26.0, 0.75, 0.50, 9.0, 1.75],
	][act]
	_terrain.set_shaping(profile[0], profile[1], 4)
	var steep: float = profile[5]
	_terrain.set_features(profile[2], profile[3], profile[4], steep)
	# Generation gate: shipped country must cross corner to corner.
	# Wilder acts back steepness off until it does, deterministically.
	while steep > 1.0 and not _terrain.has_walkable_path(2.0):
		steep = maxf(1.0, steep - 0.15)
		_terrain.set_features(profile[2], profile[3], profile[4], steep)
	var spawns: Array[Vector2] = []
	for i in RIVAL_COUNT + 1:
		var angle := TAU * float(i) / float(RIVAL_COUNT + 1)
		var at := Vector2(cos(angle), sin(angle)) * SPAWN_RING_RADIUS
		spawns.append(at)
		_terrain.add_pad(at, 4.0, 6.0)
	_terrain.add_pad(Vector2.ZERO, 6.0, 7.0)
	Textures.release_stale()
	_terrain.build(_world, _ground_material(str(info["scaffold_biome"])))
	_build_shrine()
	_scatter(act_seed)
	_spires(act_seed)
	_player.global_position = _terrain.ground_position(spawns[0].x, spawns[0].y, 0.2)
	_player.velocity = Vector3.ZERO
	_cam_yaw = atan2(spawns[0].x, spawns[0].y)
	for i in range(1, spawns.size()):
		_rival_marker(spawns[i], i)
	_update_phase(true)

func _build_shrine() -> void:
	var altar := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.4, 1.0, 2.4)
	altar.mesh = box
	altar.position = _terrain.ground_position(0, 0, 0.5)
	altar.material_override = Textures.material("cobble", Color(0.62, 0.58, 0.72), 0.8)
	_world.add_child(altar)
	var gem := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.7, 1.4, 0.7)
	gem.mesh = prism
	gem.position = _terrain.ground_position(0, 0, 2.2)
	gem.rotation_degrees = Vector3(0, 45, 180)
	gem.material_override = Textures.material("metal", Color(0.85, 0.35, 0.68), 1.2)
	gem.name = "ShrineGem"
	_world.add_child(gem)

func _rival_marker(at: Vector2, index: int) -> void:
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.35
	mesh.height = 1.7
	body.mesh = mesh
	body.position = _terrain.ground_position(at.x, at.y, 0.85)
	body.material_override = Textures.material("cloth", Color.from_hsv(float(index) / 8.0, 0.65, 0.95), 1.4, false)
	body.name = "Rival%d" % index
	_world.add_child(body)

func _scatter(act_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = act_seed + 999
	var placed := 0
	var tries := 0
	while placed < 110 and tries < 900:
		tries += 1
		var x := rng.randf_range(-54.0, 54.0)
		var z := rng.randf_range(-54.0, 54.0)
		if Vector2(x, z).length() < 9.0:
			continue
		if not _terrain.placeable(x, z):
			continue
		if placed % 3 == 2:
			var rock := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.8
			sphere.height = 1.1
			rock.mesh = sphere
			rock.position = _terrain.ground_position(x, z, 0.35)
			rock.material_override = Textures.material("stone", Color(0.62, 0.62, 0.68), 0.9)
			_world.add_child(rock)
		else:
			var trunk := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.16
			cyl.bottom_radius = 0.22
			cyl.height = 1.6
			trunk.mesh = cyl
			trunk.position = _terrain.ground_position(x, z, 0.8)
			trunk.material_override = Textures.material("bark", Color(0.55, 0.4, 0.28), 0.8)
			_world.add_child(trunk)
			var canopy := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.05
			cone.bottom_radius = 1.15
			cone.height = 2.6
			canopy.mesh = cone
			canopy.position = _terrain.ground_position(x, z, 2.8)
			canopy.material_override = Textures.material("leaf", Color(0.3, 0.58, 0.34), 0.9)
			_world.add_child(canopy)
		placed += 1

## Rock spires on the steep country: chaos silhouette where the
## slope contract already says climb or go around. Scenery, not
## resources, so they may stand on climbable and blocked ground,
## never on pads.
func _spires(act_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = act_seed + 4242
	var placed := 0
	var tries := 0
	while placed < 26 and tries < 500:
		tries += 1
		var x := rng.randf_range(-56.0, 56.0)
		var z := rng.randf_range(-56.0, 56.0)
		if Vector2(x, z).length() < 11.0:
			continue
		if _terrain.slope_at(x, z) < 0.35:
			continue
		var spire := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.08
		cone.bottom_radius = rng.randf_range(0.9, 1.8)
		cone.height = rng.randf_range(3.0, 7.0)
		spire.mesh = cone
		spire.position = _terrain.ground_position(x, z, cone.height * 0.32)
		spire.rotation_degrees = Vector3(rng.randf_range(-7, 7), rng.randf_range(0, 360),
			rng.randf_range(-7, 7))
		spire.material_override = Textures.material("stone", Color(0.55, 0.54, 0.6), 0.55)
		_world.add_child(spire)
		placed += 1

## Terrain material: procedural pattern multiplied by the heightmap
## vertex colors, so biome tint and slope shading survive texturing.
func _ground_material(biome: String) -> StandardMaterial3D:
	var kind: String = {"meadow": "grass", "forest": "dirt",
		"desert": "sand", "snow": "snow"}.get(biome, "ground")
	var mat: StandardMaterial3D = Textures.material(kind, Color.WHITE, 0.32).duplicate()
	mat.vertex_color_use_as_albedo = true
	return mat

func _update_phase(force: bool = false) -> void:
	var now := RunConfig.phase_at(act, elapsed)
	if force or now != phase:
		phase = now
		var light: Dictionary = PHASE_LIGHT[phase]
		_sun.light_energy = light["sun"]
		_sun.light_color = light["sun_color"]
		_sun.rotation_degrees = light["sun_rot"]
		_sun.shadow_enabled = phase != "night"
		_env.environment.background_color = light["bg"]
		_env.environment.ambient_light_color = light["ambient"]
		_env.environment.ambient_light_energy = light["ambient_energy"]
		_env.environment.fog_light_color = light["bg"]
	var info: Dictionary = RunConfig.ACTS[act]
	var biome_note := str(info["biome"])
	if biome_note != str(info["scaffold_biome"]):
		biome_note += " (scaffold: " + str(info["scaffold_biome"]) + ")"
	_hud.text = "Act %d: %s [%s]  %s  %ds  seed %s\nStick move  drag look  Attack/Jump/Dash  WASD+Space+Shift  1-4 acts%s" % [
		act + 1, info["name"], biome_note, phase.capitalize(), int(elapsed),
		RunConfig.seed_code(run_seed),
		("\n" + _toast) if _toast_left > 0.0 else ""]

func _process(delta: float) -> void:
	Textures.poll_async()
	elapsed += delta
	_toast_left = maxf(_toast_left - delta, 0.0)
	_update_phase()
	var input := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_forward") - Input.get_action_strength("move_back"))
	# Stick y is down-screen; move_input y is forward.
	input += Vector2(_touch.stick.x, -_touch.stick.y)
	_player.move_input = input.limit_length(1.0)
	_player.facing_yaw = _cam_yaw
	if Input.is_action_just_pressed("jump"):
		_player.press_jump()
	if Input.is_action_just_pressed("dash"):
		_player.press_dash()
	if Input.is_action_just_pressed("attack"):
		_on_attack()
	if Input.is_action_just_pressed("craft"):
		_show_toast("Craft: recipes land with the eco-race")
	if Input.is_action_just_pressed("interact"):
		_show_toast("Use: shrine draft lands next")
	for i in RunConfig.ACTS.size():
		if Input.is_key_pressed(KEY_1 + i) and act != i:
			build_act(i)
	var target := _player.global_position + Vector3(0, 1.6, 0)
	var offset := Vector3(sin(_cam_yaw) * cos(_cam_pitch), sin(_cam_pitch),
		cos(_cam_yaw) * cos(_cam_pitch)) * _cam_dist
	_camera.global_position = target + offset
	_camera.look_at(target)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_cam_yaw -= event.relative.x * 0.005
		_cam_pitch = clampf(_cam_pitch + event.relative.y * 0.005, 0.08, 1.35)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_dist = clampf(_cam_dist - 1.5, 6.0, 30.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_dist = clampf(_cam_dist + 1.5, 6.0, 30.0)

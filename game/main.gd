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
const Player := preload("res://game/player.gd")

const MAP_SIZE := 120.0
const SPAWN_RING_RADIUS := 36.0
const RIVAL_COUNT := 7

var run_seed := 1
var act := 0
var elapsed := 0.0
var phase := ""

var _world: Node3D
var _player: CharacterBody3D
var _camera: Camera3D
var _sun: DirectionalLight3D
var _env: WorldEnvironment
var _hud: Label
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
	_ensure_input_actions()
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	add_child(_sun)
	_env = WorldEnvironment.new()
	_env.environment = Environment.new()
	_env.environment.background_mode = Environment.BG_COLOR
	_env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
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
	build_act(act)

func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			var value := arg.trim_prefix("--seed=")
			var parsed := RunConfig.parse_seed_code(value)
			run_seed = parsed if parsed >= 0 else absi(int(value))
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
	var features: Array = [[0.15, 0.15, 4.0, 1.0], [0.5, 0.4, 6.0, 1.3],
		[0.8, 0.2, 8.0, 1.6], [0.6, 0.3, 5.0, 1.4]][act]
	var steep: float = features[3]
	_terrain.set_features(features[0], features[1], features[2], steep)
	# Generation gate: shipped country must cross corner to corner.
	# Wilder acts back steepness off until it does, deterministically.
	while steep > 1.0 and not _terrain.has_walkable_path(2.0):
		steep = maxf(1.0, steep - 0.15)
		_terrain.set_features(features[0], features[1], features[2], steep)
	var spawns: Array[Vector2] = []
	for i in RIVAL_COUNT + 1:
		var angle := TAU * float(i) / float(RIVAL_COUNT + 1)
		var at := Vector2(cos(angle), sin(angle)) * SPAWN_RING_RADIUS
		spawns.append(at)
		_terrain.add_pad(at, 4.0, 6.0)
	_terrain.add_pad(Vector2.ZERO, 6.0, 7.0)
	_terrain.build(_world)
	_build_shrine()
	_scatter(act_seed)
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
	altar.material_override = _mat(Color(0.45, 0.4, 0.55))
	_world.add_child(altar)
	var gem := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.7, 1.4, 0.7)
	gem.mesh = prism
	gem.position = _terrain.ground_position(0, 0, 2.2)
	gem.rotation_degrees = Vector3(0, 45, 180)
	gem.material_override = _mat(Color(0.69, 0.29, 0.54))
	gem.name = "ShrineGem"
	_world.add_child(gem)

func _rival_marker(at: Vector2, index: int) -> void:
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.35
	mesh.height = 1.7
	body.mesh = mesh
	body.position = _terrain.ground_position(at.x, at.y, 0.85)
	body.material_override = _mat(Color.from_hsv(float(index) / 8.0, 0.65, 0.9))
	body.name = "Rival%d" % index
	_world.add_child(body)

func _scatter(act_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = act_seed + 999
	var placed := 0
	var tries := 0
	while placed < 70 and tries < 600:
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
			rock.material_override = _mat(Color(0.5, 0.5, 0.55))
			_world.add_child(rock)
		else:
			var trunk := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.16
			cyl.bottom_radius = 0.22
			cyl.height = 1.6
			trunk.mesh = cyl
			trunk.position = _terrain.ground_position(x, z, 0.8)
			trunk.material_override = _mat(Color(0.4, 0.28, 0.18))
			_world.add_child(trunk)
			var canopy := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.05
			cone.bottom_radius = 1.15
			cone.height = 2.6
			canopy.mesh = cone
			canopy.position = _terrain.ground_position(x, z, 2.8)
			canopy.material_override = _mat(Color(0.2, 0.45, 0.25))
			_world.add_child(canopy)
		placed += 1

func _mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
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
	var info: Dictionary = RunConfig.ACTS[act]
	var biome_note := str(info["biome"])
	if biome_note != str(info["scaffold_biome"]):
		biome_note += " (scaffold: " + str(info["scaffold_biome"]) + ")"
	_hud.text = "Act %d: %s [%s]  %s  %ds  seed %s\nWASD move  Space jump  Shift dash  right-drag orbit  1-4 acts" % [
		act + 1, info["name"], biome_note, phase.capitalize(), int(elapsed),
		RunConfig.seed_code(run_seed)]

func _process(delta: float) -> void:
	elapsed += delta
	_update_phase()
	var input := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_forward") - Input.get_action_strength("move_back"))
	_player.move_input = input
	_player.facing_yaw = _cam_yaw
	if Input.is_action_just_pressed("jump"):
		_player.press_jump()
	if Input.is_action_just_pressed("dash"):
		_player.press_dash()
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
	elif event is InputEventScreenDrag:
		_cam_yaw -= event.relative.x * 0.005
		_cam_pitch = clampf(_cam_pitch + event.relative.y * 0.005, 0.08, 1.35)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_dist = clampf(_cam_dist - 1.5, 6.0, 30.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_dist = clampf(_cam_dist + 1.5, 6.0, 30.0)

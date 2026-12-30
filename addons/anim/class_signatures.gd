extends Node

const Haptics := preload("res://addons/anim/haptics.gd")
## Class signature VFX, self-detecting so main only needs one hook:
## player.set_class(class_id) at run start. Events are read off the
## body itself: teleport jump (Mage blink), velocity spike (Bomber
## rocket), fan_left meta reset (Climber), spin_offset (Monk),
## glide state (Archer), hard landing (Shield).

var player: CharacterBody3D
var _prev_pos := Vector3.ZERO
var _prev_vel_y := 0.0
var _was_airborne := false
var _prev_fan := 6.0
var _effects: Array = []
var _smoke: GPUParticles3D
var _smoke_left := 0.0
var _wind: GPUParticles3D

## Caller tuning. Particle counts ship at the
## halved phone-lag defaults; raise them per
## game if the budget allows. The blink ghost
## is body-shaped, not a box.
var ghost_radius := 0.27
var ghost_height := 1.6
var smoke_amount := 18
var smoke_lifetime := 0.5
var dust_amount := 18
var dust_lifetime := 0.4
var wind_amount := 12
var wind_lifetime := 0.3

const CLASS_COLORS := {
	"shield": Color(1.0, 0.8, 0.4), "archer": Color(0.45, 0.9, 0.5),
	"climber": Color(1.0, 0.85, 0.4), "mage": Color(0.8, 0.6, 1.0),
	"bomber": Color(1.0, 0.55, 0.2), "monk": Color(1.0, 0.7, 0.3),
	"healer": Color(0.4, 1.0, 0.55), "starfall": Color(0.65, 0.75, 1.0),
	"phantom": Color(0.65, 0.7, 1.0),
}

func _ready() -> void:
	player = get_parent()
	_prev_pos = player.global_position

func _mat(color: Color, alpha: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(color, alpha)
	return mat

func _host() -> Node:
	return player.get_parent() if player.get_parent() != null else get_tree().root

func _spawn(node: Node3D, at: Vector3, life: float, vel := Vector3.ZERO, spin := 0.0) -> void:
	_host().add_child(node)
	node.global_position = at
	_effects.append({"node": node, "left": life, "life": life, "vel": vel, "spin": spin})

func _box(size: Vector3, color: Color, alpha: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = _mat(color, alpha)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

## Climber: radial knives.
func fan_of_knives() -> void:
	Haptics.play("fan")
	var color: Color = CLASS_COLORS["climber"]
	for i in 10:
		var angle := TAU * float(i) / 10.0
		var dir := Vector3(sin(angle), 0, cos(angle))
		var knife := _box(Vector3(0.05, 0.05, 0.42), Color(0.9, 0.92, 1.0), 0.95)
		knife.rotation.y = atan2(-dir.x, -dir.z)
		_spawn(knife, player.global_position + Vector3(0, 1.1, 0) + dir * 0.6,
			0.45, dir * 11.0, 18.0)

## Body-shaped afterimage: a capsule, not a box,
## so the ghost reads as the body that left.
## Junk sizes clamp positive.
func _ghost(color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = maxf(ghost_radius, 0.01)
	capsule.height = maxf(ghost_height,
		capsule.radius * 2.0)
	capsule.radial_segments = 16
	node.mesh = capsule
	node.material_override = _mat(color, 0.45)
	node.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

## Mage: afterimage at origin, beam to destination.
func blink_fx(from: Vector3, to: Vector3) -> void:
	Haptics.play("blink")
	var color: Color = CLASS_COLORS.get(player.class_id, Color(0.8, 0.6, 1.0))
	var ghost := _ghost(color)
	_spawn(ghost, from + Vector3(0, 0.85, 0), 0.4)
	var mid := (from + to) * 0.5 + Vector3(0, 1.0, 0)
	var length := from.distance_to(to)
	var beam := _box(Vector3(0.14, 0.14, length), color, 0.6)
	_spawn(beam, mid, 0.3)
	beam.look_at(to + Vector3(0, 1.0, 0))

## Bomber: smoke trail while rising, scorch ring at launch.
func rocket_fx() -> void:
	Haptics.play("rocket")
	if _smoke == null:
		_smoke = _particles(Color(0.35, 0.33, 0.32),
			maxi(smoke_amount, 1),
			maxf(smoke_lifetime, 0.05), 0.3)
		player.add_child(_smoke)
		_smoke.position = Vector3(0, 0.2, 0)
	_smoke.emitting = true
	_smoke_left = 0.55
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.8
	torus.outer_radius = 1.0
	ring.mesh = torus
	ring.material_override = _mat(Color(0.12, 0.1, 0.09), 0.7)
	ring.scale = Vector3(2.2, 0.25, 2.2)
	_spawn(ring, player.global_position + Vector3(0, 0.08, 0), 0.8)

## Shield: directional dust and ground cracks on slam landing.
func shield_slam_fx() -> void:
	Haptics.play("slam")
	var dust := _particles(Color(0.85, 0.65, 0.4),
		maxi(dust_amount, 1),
		maxf(dust_lifetime, 0.05), 5.0)
	dust.process_mode = Node.PROCESS_MODE_PAUSABLE
	_host().add_child(dust)
	dust.global_position = player.global_position + Vector3(0, 0.25, 0)
	dust.one_shot = true
	dust.explosiveness = 0.95
	dust.emitting = true
	get_tree().create_timer(0.9, false) \
		.timeout.connect(dust.queue_free)
	for i in 6:
		var angle := TAU * float(i) / 6.0 + 0.3
		var dir := Vector3(sin(angle), 0, cos(angle))
		var crack := _box(Vector3(0.09, 0.03, 1.7), Color(0.15, 0.12, 0.1), 0.8)
		crack.rotation.y = atan2(-dir.x, -dir.z)
		_spawn(crack, player.global_position + dir * 1.5 + Vector3(0, 0.05, 0), 0.9)

## Monk: expanding wind ribbon while spinning.
func monk_ribbon() -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.0
	ring.mesh = torus
	ring.material_override = _mat(CLASS_COLORS["monk"], 0.65)
	ring.scale = Vector3(0.7, 0.5, 0.7)
	_spawn(ring, player.global_position + Vector3(0, 1.0, 0), 0.4, Vector3.ZERO, 6.0)

## Monk whiff: dull grey ring, half size, fast fade.
func monk_whiff() -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.0
	ring.mesh = torus
	ring.material_override = _mat(Color(0.55, 0.55, 0.58), 0.4)
	ring.scale = Vector3(0.4, 0.3, 0.4)
	_spawn(ring, player.global_position + Vector3(0, 1.0, 0), 0.25)

func _particles(color: Color, amount: int, lifetime: float, speed: float) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.local_coords = false
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 70.0
	mat.initial_velocity_min = speed * 0.3
	mat.initial_velocity_max = speed
	mat.gravity = Vector3(0, -2.0, 0) if speed > 1.0 else Vector3.ZERO
	mat.scale_min = 0.7
	mat.scale_max = 1.4
	mat.color = color
	particles.process_material = mat
	var quad := QuadMesh.new()
	quad.size = Vector2(0.24, 0.24)
	var qmat := _mat(color, 0.75)
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = qmat
	particles.draw_pass_1 = quad
	particles.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	return particles

func _process(delta: float) -> void:
	if player == null:
		return
	var pos := player.global_position
	# Mage blink: position jumped farther than any run step.
	if _prev_pos.distance_to(pos) > 3.0 and player.class_id in ["mage", "starfall", "phantom"]:
		blink_fx(_prev_pos, pos)
	# Bomber rocket: upward velocity spike.
	if player.class_id == "bomber" and player.velocity.y > 8.0 and _prev_vel_y <= 8.0:
		rocket_fx()
	if _smoke_left > 0.0:
		_smoke_left -= delta
		if _smoke_left <= 0.0 and _smoke != null:
			_smoke.emitting = false
	# Climber fan: meta timer reset means it just fired.
	if player.class_id == "climber":
		var fan := float(player.get_meta("fan_left", 6.0))
		if fan > _prev_fan + 1.0:
			fan_of_knives()
		_prev_fan = fan
	# Monk spin.
	var spinning: bool = player.class_id == "monk" and absf(player.spin_offset) > 0.4
	if spinning and not player.monk_spinning:
		var hit_any := false
		for foe in get_tree().get_nodes_in_group("targets"):
			if foe != player and foe is Node3D \
					and foe.global_position.distance_to(player.global_position) < 2.8:
				hit_any = true
				break
		# Contact: gold ribbon + buzz. Whiff: small grey puff ring,
		# no buzz, no gold. The old code buzzed on whiffs.
		Haptics.monk_feedback(hit_any)
		if hit_any:
			monk_ribbon()
		else:
			monk_whiff()
	player.monk_spinning = spinning
	# Archer glide state for pose + wind streaks.
	player.gliding = player.class_id == "archer" and not player.is_on_floor() \
		and player.velocity.y < 0.5 and InputMap.has_action("jump") and Input.is_action_pressed("jump")
	if player.gliding:
		if _wind == null:
			_wind = _particles(Color(0.9, 0.97, 1.0),
				maxi(wind_amount, 1),
				maxf(wind_lifetime, 0.05), 0.4)
			player.add_child(_wind)
			_wind.position = Vector3(0, 1.0, 0)
		_wind.emitting = true
	elif _wind != null:
		_wind.emitting = false
	# Shield hard landing.
	var airborne := not player.is_on_floor()
	if _was_airborne and not airborne and player.class_id == "shield" and _prev_vel_y < -6.0:
		shield_slam_fx()
	_was_airborne = airborne
	_prev_vel_y = player.velocity.y
	_prev_pos = pos
	# Tick transient effects.
	for entry in _effects.duplicate():
		entry["left"] = float(entry["left"]) - delta
		var node: Node3D = entry["node"]
		if not is_instance_valid(node) or float(entry["left"]) <= 0.0:
			if is_instance_valid(node):
				node.queue_free()
			_effects.erase(entry)
			continue
		node.global_position += entry["vel"] * delta
		if float(entry["spin"]) != 0.0:
			node.rotation.z += float(entry["spin"]) * delta
			var grow := 1.0 + delta * 5.0
			node.scale = Vector3(node.scale.x * grow, node.scale.y, node.scale.z * grow)
		var mat: StandardMaterial3D = node.material_override
		if mat != null:
			mat.albedo_color.a = clampf(float(entry["left"]) / float(entry["life"]), 0.0, 1.0) * 0.85

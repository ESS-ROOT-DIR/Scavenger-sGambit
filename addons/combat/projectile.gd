extends Node3D
## Sweeps a ray each tick, so a fast bullet cannot tunnel through a
## solid body it crosses. Limits: areas are ignored (the ray hits
## bodies only), the mask is all layers so any body frees the shot
## (a same-team body blocks it too; Health has no same-team block),
## and a shot spawned already inside a body can pass its surface.

var _weapon: Resource
var _velocity := Vector3.ZERO
var _exclude: Array[RID] = []
var _life := 3.0
var _team := ""
var _damage_scale := 1.0
var _shooter: Node

func setup(weapon: Resource, direction: Vector3, shooter: Node, team := "", damage_scale := 1.0) -> void:
	_team = team
	_weapon = weapon
	_damage_scale = damage_scale
	_shooter = shooter
	var speed_scale := 1.0
	if shooter != null and is_instance_valid(shooter) and shooter.get("abilities") != null:
		speed_scale = float(shooter.get("abilities").get("projectile_speed_scale"))
	_velocity = direction * weapon.speed * speed_scale
	if shooter is CollisionObject3D:
		_exclude.append(shooter.get_rid())

static var _shared_mesh: BoxMesh
static var _shared_material: StandardMaterial3D

func _ready() -> void:
	add_to_group("projectiles")
	if _shared_mesh == null:
		_shared_mesh = BoxMesh.new()
		_shared_mesh.size = Vector3(0.12, 0.12, 0.5)
		_shared_material = StandardMaterial3D.new()
		_shared_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_material.albedo_color = Color(1.0, 0.9, 0.6)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _shared_mesh
	mesh.material_override = _shared_material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shot looks like its weapon: wand and staff fire a
	# glowing orb, the crossbow a slim bolt, everything else the
	# plain tracer.
	var title := str(_weapon.get("title")) if _weapon != null else ""
	if title in ["Wand", "Staff"]:
		var orb := SphereMesh.new()
		orb.radius = 0.14
		orb.height = 0.28
		orb.radial_segments = 10
		orb.rings = 6
		mesh.mesh = orb
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.76, 0.18) if title == "Wand" else Color(0.7, 0.45, 1.0)
		mesh.material_override = mat
	elif title == "Crossbow":
		var bolt := BoxMesh.new()
		bolt.size = Vector3(0.05, 0.05, 0.62)
		mesh.mesh = bolt
	add_child(mesh)

func _physics_process(delta: float) -> void:
	_velocity.y -= _weapon.drop * delta
	var next := global_position + _velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, next, 0xFFFFFFFF, _exclude)
	var found := get_world_3d().direct_space_state.intersect_ray(query)
	if found:
		var health: Node = found.collider.get_node_or_null("Health")
		if health and not (_team != "" and health.team == _team):
			health.take_hit({"damage": ceilf(_weapon.damage * _damage_scale), "kind": _weapon.kind, "mode": _weapon.mode, "direction": _velocity.normalized(), "knockback": _weapon.knockback, "team": _team, "from": _shooter, "weapon": _weapon})
		queue_free()
		return
	global_position = next
	if _velocity.length() > 0.1 and absf(_velocity.normalized().y) < 0.99:
		look_at(next + _velocity)
	_life -= delta
	if _life <= 0.0:
		queue_free()

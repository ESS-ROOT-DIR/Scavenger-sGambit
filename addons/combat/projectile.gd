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
## Flat armor ignored per hit (Artemis bow pen tiers
## 1/2/3, Micheal 2026-12-19), carried from the
## attacker's weapon pen plus bonus at setup.
var _armor_pen := 0.0
var _shooter: Node
## Hyperion chakram (Micheal): flies out damaging any hostile
## it hits, then returns to the player's current position,
## damaging any hostile on the way back, caught on arrival.
var _returning := false
var _return_pass := false
var _origin := Vector3.ZERO
var _origin_set := false
var _speed := 0.0
var _hit_this_pass := {}
var _return_damage_mult := 1.0
## Heirloom shot flags, read off the shooter at setup:
## Long Memory pierces one extra foe; Second Opinion's
## fifth repeater bolt bursts on impact.
var _pierce_left := 0
var _explosive := false
## Artemis arrows pass through bonded rabbits
## (Micheal 2026-12-23): they gather at her
## feet, and a flat arrow downrange still
## clipped the one standing in the line.
var _spare_rabbits := false
## Damage tolerance around the swept segment, metres. This is
## the damage hitbox, deliberately NOT the body-separation
## radius: capsule 0.35 + projectile visual ~0.15. Ammo that
## visually misses by more than this does no damage.
const DAMAGE_TOLERANCE := 0.5
## Chakram donut (Micheal): diameter and hit detection both
## 3 fold. Was inner 0.13 / outer 0.22 (0.44 across) with
## 0.5 tolerance; now 1.32 across, 1.5 tolerance, still a
## donut ring, never a disc.
const CHAKRAM_INNER_RADIUS := 0.39
const CHAKRAM_OUTER_RADIUS := 0.66
const CHAKRAM_TOLERANCE := DAMAGE_TOLERANCE * 3.0
## Hyperion chakram slow (Micheal 2026-12-18): every hit
## slows movement 20% for 0.5s, stacking. Each stack has
## its own timer and multiplies movement by 0.8, so two
## fresh stacks move at 0.64x, three at 0.512x.
const CHAKRAM_SLOW_MULT := 0.8
const CHAKRAM_SLOW_TIME := 0.5
const CHAKRAM_SLOW_CAP := 3 ## stacks cap at 3 (0.512x floor)

static func apply_chakram_slow(body: Node) -> void:
	var stacks: Array = body.get_meta("chakram_slow_stacks", [])
	stacks.append(CHAKRAM_SLOW_TIME)
	while stacks.size() > CHAKRAM_SLOW_CAP:
		stacks.pop_front()
	body.set_meta("chakram_slow_stacks", stacks)

## Age every stack, drop expired ones, return the movement
## multiplier main applies this tick.
static func tick_chakram_slow(body: Node, delta: float) -> float:
	var stacks: Array = body.get_meta("chakram_slow_stacks", [])
	if stacks.is_empty():
		return 1.0
	var live: Array = []
	for left in stacks:
		var aged := float(left) - delta
		if aged > 0.0:
			live.append(aged)
	body.set_meta("chakram_slow_stacks", live)
	return pow(CHAKRAM_SLOW_MULT, live.size())

func _tolerance() -> float:
	return CHAKRAM_TOLERANCE if _returning else DAMAGE_TOLERANCE

func setup(weapon: Resource, direction: Vector3, shooter: Node, team := "", damage_scale := 1.0, armor_pen := 0.0, spare_rabbits := false) -> void:
	_spare_rabbits = spare_rabbits
	# Pausable own mode: shots parent to the ALWAYS main
	# scene and must freeze in pause, never hit behind
	# a panel (round fifteen).
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_team = team
	_weapon = weapon
	_damage_scale = damage_scale
	_armor_pen = armor_pen
	_shooter = shooter
	var speed_scale := 1.0
	if shooter != null and is_instance_valid(shooter) and shooter.get("abilities") != null:
		speed_scale = float(shooter.get("abilities").get("projectile_speed_scale"))
	_velocity = direction.normalized() * weapon.speed * speed_scale
	_speed = _velocity.length()
	_returning = visual_kind(str(weapon.get("title"))) == "chakram"
	if shooter != null and is_instance_valid(shooter):
		_return_damage_mult = float(shooter.get_meta(
			"chakram_return_mult", 1.0))
		_pierce_left = int(shooter.get_meta(
			"projectile_pierce", 0))
		_explosive = bool(shooter.get_meta(
			"explosive_bolt", false))
	if shooter is CollisionObject3D:
		_exclude.append(shooter.get_rid())

var _spin_node: MeshInstance3D
var _visual_kind := "tracer"
var _pulse := 0.0

## Real shipped titles to visuals. The old map checked Wand/Staff/
## Crossbow, none of which exist, so everything was a tracer box.
static func visual_kind(title: String) -> String:
	match title:
		"Firecracker": return "firecracker"
		"Iron Bomb", "Cluster Bomb": return "bomb"
		"Mithril Rocket": return "rocket"
		"Arc Staff": return "arc_orb"
		"Wooden Staff", "Heartwood Staff", "Acolyte Staff", "Ironwood Staff": return "staff_bolt"
		"Chakram", "Stone Chakram", "Iron Chakram", "Mithril Chakram": return "chakram"
		"Repeater Crossbow": return "bolt"
		"Bow", "Shortbow", "Ironwood Bow": return "arrow"
		"Turret": return "shell"
		"Sling": return "stone"
		"Blowgun": return "dart"
		"Blaster": return "blaster"
		_: return "tracer"

static func trail_color(kind: String) -> Color:
	match kind:
		"firecracker": return Color(1.0, 0.25, 0.15)
		"bomb": return Color(1.0, 0.65, 0.20)
		"rocket": return Color(1.0, 0.45, 0.10)
		"staff_bolt": return Color(0.45, 0.85, 0.55)
		"arc_orb": return Color(0.7, 0.45, 1.0)
		"chakram": return Color(0.85, 0.9, 1.0)
		"bolt", "arrow", "dart": return Color(1.0, 0.9, 0.6)
		"shell": return Color(1.0, 0.55, 0.25)
		"blaster": return Color(0.4, 0.9, 1.0)
		_: return Color(0.8, 0.8, 0.8)

func _mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	return mat

func _part(mesh: Mesh, color: Color, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat(color)
	node.position = at
	node.rotation = rot
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh

func _ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	return mesh

func _ready() -> void:
	add_to_group("projectiles")
	var title := str(_weapon.get("title")) if _weapon != null else ""
	_visual_kind = visual_kind(title)
	match _visual_kind:
		"firecracker":
			_part(_box(Vector3(0.14, 0.14, 0.42)), Color(0.85, 0.12, 0.10))
			_part(_ball(0.09), Color(1.0, 0.75, 0.25), Vector3(0, 0, 0.28))
		"bomb":
			_part(_ball(0.22), Color(0.08, 0.08, 0.12))
			_part(_box(Vector3(0.05, 0.22, 0.05)), Color(0.55, 0.38, 0.20), Vector3(0, 0.26, 0))
			_part(_ball(0.07), Color(1.0, 0.75, 0.25), Vector3(0, 0.40, 0))
		"rocket":
			_part(_box(Vector3(0.20, 0.20, 0.62)), Color(0.75, 0.78, 0.85))
			_part(_ball(0.16), Color(0.85, 0.20, 0.15), Vector3(0, 0, -0.36))
			_part(_ball(0.20), Color(1.0, 0.50, 0.10), Vector3(0, 0, 0.42))
		"staff_bolt":
			_spin_node = _part(_ball(0.14), Color(0.45, 0.85, 0.55))
		"arc_orb":
			_spin_node = _part(_ball(0.15), Color(0.7, 0.45, 1.0))
			_part(_ball(0.08), Color(1, 1, 1))
		"chakram":
			var ring := TorusMesh.new()
			ring.inner_radius = CHAKRAM_INNER_RADIUS
			ring.outer_radius = CHAKRAM_OUTER_RADIUS
			_spin_node = _part(ring, Color(0.85, 0.9, 1.0), Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
		"bolt":
			_part(_box(Vector3(0.05, 0.05, 0.62)), Color(0.75, 0.77, 0.82))
		"arrow":
			_part(_box(Vector3(0.04, 0.04, 0.7)), Color(0.55, 0.38, 0.22))
			_part(_box(Vector3(0.09, 0.09, 0.16)), Color(0.85, 0.87, 0.9), Vector3(0, 0, -0.4))
			_part(_box(Vector3(0.16, 0.02, 0.14)), Color(0.9, 0.3, 0.25), Vector3(0, 0, 0.3))
			_part(_box(Vector3(0.02, 0.16, 0.14)), Color(0.9, 0.3, 0.25), Vector3(0, 0, 0.3))
		"shell":
			_part(_ball(0.13), Color(1.0, 0.55, 0.25))
		"stone":
			_part(_ball(0.11), Color(0.55, 0.53, 0.5))
		"dart":
			_part(_box(Vector3(0.03, 0.03, 0.45)), Color(0.8, 0.85, 0.6))
		"blaster":
			_part(_box(Vector3(0.1, 0.1, 0.55)), Color(0.4, 0.9, 1.0))
		_:
			_part(_box(Vector3(0.12, 0.12, 0.5)), Color(1.0, 0.9, 0.6))
	_add_trail()
	if _visual_kind in ["bolt", "shell", "blaster", "arc_orb"]:
		_muzzle_flash()

func _add_trail() -> void:
	var particles := GPUParticles3D.new()
	particles.name = "Trail"
	particles.amount = 6
	particles.lifetime = 0.16
	particles.local_coords = false
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3.ZERO
	mat.spread = 180.0
	mat.initial_velocity_min = 0.0
	mat.initial_velocity_max = 0.15
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.5
	mat.scale_max = 1.0
	mat.color = trail_color(_visual_kind)
	particles.process_material = mat
	var quad := QuadMesh.new()
	quad.size = Vector2(0.42, 0.42) if _visual_kind == "chakram" else Vector2(0.14, 0.14)
	var qmat := _mat(trail_color(_visual_kind))
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = qmat
	particles.draw_pass_1 = quad
	particles.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	add_child(particles)

## Burst pool: muzzle/impact particles are reused, capped at 12.
## Pool lives on the scene root so it survives individual shots.
const BURST_POOL_MAX := 6
static var _burst_pool: Array = []

static func burst_pool_size() -> int:
	var alive := 0
	for entry in _burst_pool:
		if is_instance_valid(entry):
			alive += 1
	return alive

func _acquire_burst() -> GPUParticles3D:
	# Act cleanup frees parented particles; stale static entries
	# must not accumulate across acts.
	_burst_pool = _burst_pool.filter(func(e): return is_instance_valid(e))
	for entry in _burst_pool:
		if is_instance_valid(entry) and not entry.emitting:
			return entry
	if burst_pool_size() >= BURST_POOL_MAX:
		return null
	var particles := GPUParticles3D.new()
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.lifetime = 0.28
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 80.0
	mat.gravity = Vector3(0, -4.0, 0)
	mat.scale_min = 0.5
	mat.scale_max = 1.0
	particles.process_material = mat
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	var qmat := StandardMaterial3D.new()
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = qmat
	particles.draw_pass_1 = quad
	particles.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	_burst_pool.append(particles)
	return particles

func _burst_at(at: Vector3, color: Color, amount: int, speed: float) -> void:
	var host: Node = get_parent()
	if host == null:
		return
	var particles := _acquire_burst()
	if particles == null:
		return
	particles.amount = amount
	var mat: ParticleProcessMaterial = particles.process_material
	mat.initial_velocity_min = speed * 0.4
	mat.initial_velocity_max = speed
	mat.color = color
	var quad: QuadMesh = particles.draw_pass_1
	(quad.material as StandardMaterial3D).albedo_color = color
	if particles.get_parent() != host:
		if particles.get_parent() != null:
			particles.get_parent().remove_child(particles)
		host.add_child.call_deferred(particles)
	particles.set_deferred("global_position", at)
	particles.set_deferred("emitting", true)

func _muzzle_flash() -> void:
	_burst_at(global_position, trail_color(_visual_kind), 5, 2.5)

## Distance from a point to a segment. Pure, pin-testable.
static func segment_distance(point: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := 0.0
	if ab.length_squared() > 0.0001:
		t = clampf((point - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return point.distance_to(a + ab * t)

## Swept-tolerance gate (adoption slice five):
## does a body at body_pos count as hit by the
## segment from->to? Aim point sits aim_height
## above the body origin. Tolerance zero or less
## never counts. Predicate only: first-hit order,
## resource/rabbit pass-through, and the settled
## 0.5/1.5 tolerances stay in the caller.
static func swept_within(body_pos: Vector3,
		from: Vector3, to: Vector3, tolerance: float,
		aim_height: float = 1.0) -> bool:
	if tolerance <= 0.0:
		return false
	return segment_distance(
		body_pos + Vector3(0.0, aim_height, 0.0),
		from, to) <= tolerance

## Blast splash around an impact: every hostile body in
## radius except the primary target and same team takes
## blast damage, falloff to half at the rim. Resource
## nodes never splash (projectiles do not farm). Shared
## by weapon bombs and the Second Opinion explosive bolt.
func _splash(at: Vector3, primary: Node3D, damage: float,
		radius: float, heirloom: bool) -> void:
	_burst_at(at, Color(1.0, 0.55, 0.2), 40, 8.0)
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis(), at)
	query.collision_mask = 0xFFFFFFFF
	query.exclude = _exclude
	for found in get_world_3d().direct_space_state.intersect_shape(query, 16):
		var other: Node3D = found.collider
		if other == primary or other.has_meta("resource_kind"):
			continue
		var other_health: Node = other.get_node_or_null("Health")
		if other_health == null or (_team != "" \
				and other_health.team == _team):
			continue
		var dist := other.global_position.distance_to(at)
		var falloff := 1.0 - 0.5 * clampf(dist / radius, 0.0, 1.0)
		other_health.take_hit({"damage": damage * falloff,
			"kind": "fire", "mode": "melee",
			"team": _team, "from": _shooter,
			"chain": true, "blast": true,
			"fire_dot_seconds": float(_weapon.get("fire_dot_seconds")) if _weapon != null else 0.0,
			"heirloom": heirloom})

func _damage_body(body: Node3D, at: Vector3) -> bool:
	if _spare_rabbits and str(body.get("kind")) == "rabbit":
		return false
	var health: Node = body.get_node_or_null("Health")
	if health == null or (_team != "" and health.team == _team):
		return false
	var key := int(body.get_instance_id())
	if _returning and _hit_this_pass.has(key):
		return false
	_hit_this_pass[key] = true
	_burst_at(at, trail_color(_visual_kind), 8, 3.5)
	var mult := _return_damage_mult if _return_pass else 1.0
	var was_invulnerable: bool = bool(health.get("invulnerable"))
	var hit := {"damage": ceilf(_weapon.damage * _damage_scale * mult),
		"kind": "fire" if float(_weapon.get("fire_dot_seconds")) > 0.0 else _weapon.kind,
		"blast": float(_weapon.get("splash_radius")) > 0.0,
		"fire_dot_seconds": float(_weapon.get("fire_dot_seconds")),
		"mode": _weapon.mode,
		"direction": _velocity.normalized(),
		"knockback": _weapon.knockback, "team": _team,
		"from": _shooter, "weapon": _weapon,
		"armor_pen": _armor_pen,
		"chakram_return": _return_pass}
	health.take_hit(hit)
	if _explosive:
		_explosive = false
		_splash(at, body, 12.0, 3.0, true)
	elif float(_weapon.get("splash_radius")) > 0.0:
		_splash(at, body,
			ceilf(_weapon.damage
				* float(_weapon.get("splash_frac"))),
			float(_weapon.get("splash_radius")), false)
	# A connected chakram hit slows, shield soak included;
	# a dodge or invulnerable body was never touched.
	if _returning and not was_invulnerable \
			and not bool(hit.get("dodged", false)):
		apply_chakram_slow(body)
	return true

func _start_return() -> void:
	_return_pass = true
	_hit_this_pass.clear()
	_life = maxf(_life, 2.0)

func _physics_process(delta: float) -> void:
	_pulse += delta
	if _spin_node != null and _visual_kind == "chakram":
		_spin_node.rotation.z += delta * 28.0
	elif _spin_node != null and _visual_kind == "arc_orb":
		var pulse := 1.0 + sin(_pulse * 18.0) * 0.18
		_spin_node.scale = Vector3(pulse, pulse, pulse)
	if not _origin_set:
		_origin = global_position
		_origin_set = true
	if _returning and _return_pass:
		if _shooter == null or not is_instance_valid(_shooter):
			queue_free()
			return
		var target: Vector3 = (_shooter as Node3D).global_position \
			+ Vector3(0, 1.2, 0)
		var to_target := target - global_position
		if to_target.length() <= maxf(0.8, _speed * delta):
			queue_free()  # caught
			return
		_velocity = to_target.normalized() * _speed
	else:
		_velocity.y -= _weapon.drop * delta
	var next := global_position + _velocity * delta
	# Farmable resources are not cover and cannot be farmed by
	# projectiles: pass through them, keep sweeping for a foe.
	var ray_exclude := _exclude.duplicate()
	var found := {}
	for i in 16:
		var query := PhysicsRayQueryParameters3D.create(global_position, next, 0xFFFFFFFF, ray_exclude)
		found = get_world_3d().direct_space_state.intersect_ray(query)
		if found.is_empty():
			break
		if found.collider.has_meta("resource_kind") \
				or (_spare_rabbits
				and str(found.collider.get("kind")) == "rabbit"):
			ray_exclude.append(found.collider.get_rid())
			found = {}
			continue
		if _returning:
			var found_health: Node = found.collider.get_node_or_null("Health")
			if found_health != null and ((_team != "" and found_health.team == _team)
					or _hit_this_pass.has(int(found.collider.get_instance_id()))):
				ray_exclude.append(found.collider.get_rid())
				found = {}
				continue
		if _returning and found.collider.get_node_or_null("Health") == null:
			# Return pass flies home over/through structure;
			# only bodies with Health stop or take the hit.
			ray_exclude.append(found.collider.get_rid())
			found = {}
			continue
		break
	if found:
		var hit_body: Node3D = found.collider
		var damaged := _damage_body(hit_body, found.position)
		if not _returning:
			if damaged and _pierce_left > 0:
				# Long Memory: through this foe, on to one
				# more. Exclude the body so it cannot re-hit.
				_pierce_left -= 1
				_exclude.append(hit_body.get_rid())
				global_position = found.position \
					+ _velocity.normalized() * 0.6
				return
			if not damaged:
				if float(_weapon.get("splash_radius")) > 0.0:
					# Bomb on ground/structure still goes off.
					_splash(found.position, null,
						ceilf(_weapon.damage * float(_weapon.get("splash_frac"))),
						float(_weapon.get("splash_radius")), false)
				else:
					_burst_at(found.position, trail_color(_visual_kind), 8, 3.5)
			queue_free()
			return
		if not damaged and not _return_pass:
			# Structure outbound: turn home instead of dying.
			_burst_at(found.position, trail_color(_visual_kind), 8, 3.5)
			_start_return()
			global_position = found.position
			return
	# Vertical tolerance: a thin ray threads under/over a flying
	# bat whose capsule center sits off the aim line. Bodies with
	# Health within DAMAGE_TOLERANCE of the swept segment count.
	# Chakram damages every hostile in the sweep, once per pass.
	var sphere := SphereShape3D.new()
	sphere.radius = _tolerance() + 0.1
	var shape_query := PhysicsShapeQueryParameters3D.new()
	shape_query.shape = sphere
	shape_query.transform = Transform3D(Basis(), next)
	shape_query.collision_mask = 0xFFFFFFFF
	shape_query.exclude = _exclude
	for hit in get_world_3d().direct_space_state.intersect_shape(shape_query, 16):
		var body: Node3D = hit.collider
		if body.has_meta("resource_kind") \
				or (_spare_rabbits
				and str(body.get("kind")) == "rabbit"):
			continue
		if swept_within(body.global_position,
				global_position, next, _tolerance()):
			if _damage_body(body, next) and not _returning:
				if _pierce_left > 0:
					_pierce_left -= 1
					_exclude.append(body.get_rid())
					continue
				queue_free()
				return
	global_position = next
	if _velocity.length() > 0.1 and absf(_velocity.normalized().y) < 0.99:
		look_at(next + _velocity)
	if _returning and not _return_pass \
			and global_position.distance_to(_origin) >= float(_weapon.reach):
		_start_return()
	_life -= delta
	if _life <= 0.0:
		if _returning and not _return_pass:
			_start_return()
		else:
			if float(_weapon.get("splash_radius")) > 0.0:
				_splash(global_position, null,
					ceilf(_weapon.damage
						* float(_weapon.get("splash_frac"))),
					float(_weapon.get("splash_radius")), false)
			queue_free()

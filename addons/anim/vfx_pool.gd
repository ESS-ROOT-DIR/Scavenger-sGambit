extends Node
## Pooled burst/ring VFX. Scene wiring is two call sites:
##   var vfx := VfxPool.new(); add_child(vfx)
##   vfx.burst(at, color, amount, speed)   # replaces _burst body
##   vfx.ring(at, color, radius)           # replaces _ring body
## Nodes are reused, capped per kind, oldest live entry is recycled
## when the cap is hit, and stats prove pooling actually happens.

const CAPS := {"burst": 12, "ring": 8}
const BURST_LIFE := 0.85
const RING_LIFE := 0.45

var _free := {"burst": [], "ring": []}
var _live: Array = []
var _stats := {"hits": 0, "misses": 0, "expired": 0, "recycled": 0, "released": 0}

func stats() -> Dictionary:
	var out := _stats.duplicate()
	out["live"] = _live.size()
	out["free_burst"] = _free["burst"].size()
	out["free_ring"] = _free["ring"].size()
	return out

## Ring scale rule: radius grows in XZ only, thickness stays thin.
## The old uniform Vector3(r, r, r) fattened the torus as it grew.
static func ring_scale(radius: float, t: float) -> Vector3:
	var r := lerpf(0.3, radius, clampf(t, 0.0, 1.0))
	return Vector3(r, 0.22, r)

func burst(at: Vector3, color: Color, amount: int, speed: float) -> GPUParticles3D:
	var node: GPUParticles3D = acquire("burst")
	node.amount = clampi(amount, 6, 96)
	var mat: ParticleProcessMaterial = node.process_material
	mat.initial_velocity_min = speed * 0.4
	mat.initial_velocity_max = speed
	mat.color = color
	var quad: QuadMesh = node.draw_pass_1
	var qmat: StandardMaterial3D = quad.material
	qmat.albedo_color = color
	qmat.emission = color
	node.global_position = at
	node.restart()
	node.emitting = true
	_track(node, "burst", BURST_LIFE, color, 0.0)
	return node

func ring(at: Vector3, color: Color, radius: float) -> MeshInstance3D:
	var node: MeshInstance3D = acquire("ring")
	var mat: StandardMaterial3D = node.material_override
	mat.albedo_color = Color(color, 0.85)
	mat.emission = color
	node.global_position = at
	node.scale = ring_scale(radius, 0.0)
	node.visible = true
	_track(node, "ring", RING_LIFE, color, radius)
	return node

func acquire(kind: String) -> Node3D:
	if not _free[kind].is_empty():
		_stats["hits"] += 1
		return _free[kind].pop_back()
	var total: int = _free[kind].size() + _live_count(kind)
	if total >= int(CAPS[kind]):
		# Cap hit: recycle the oldest live entry of this kind.
		for entry in _live:
			if entry["kind"] == kind:
				_stats["recycled"] += 1
				_stats["hits"] += 1
				_live.erase(entry)
				return entry["node"]
	_stats["misses"] += 1
	var node := _make_burst() if kind == "burst" else _make_ring()
	add_child(node)
	return node

func release(node: Node3D) -> void:
	for entry in _live.duplicate():
		if entry["node"] == node:
			_live.erase(entry)
			_retire(entry)
			_stats["released"] += 1
			return

func _live_count(kind: String) -> int:
	var count := 0
	for entry in _live:
		if entry["kind"] == kind:
			count += 1
	return count

func _track(node: Node3D, kind: String, life: float, color: Color, radius: float) -> void:
	_live.append({"node": node, "kind": kind, "left": life, "life": life,
		"color": color, "radius": radius})

func _retire(entry: Dictionary) -> void:
	var node: Node3D = entry["node"]
	if entry["kind"] == "burst":
		(node as GPUParticles3D).emitting = false
	else:
		node.visible = false
	_free[entry["kind"]].append(node)

func _process(delta: float) -> void:
	tick(delta)

## Advance lifetimes. Separate from _process so pins can drive time.
func tick(delta: float) -> void:
	for entry in _live.duplicate():
		entry["left"] = float(entry["left"]) - delta
		var node: Node3D = entry["node"]
		if entry["kind"] == "ring" and is_instance_valid(node):
			var t := 1.0 - clampf(float(entry["left"]) / RING_LIFE, 0.0, 1.0)
			node.scale = ring_scale(float(entry["radius"]), t)
			var mat: StandardMaterial3D = node.material_override
			mat.albedo_color = Color(entry["color"], 0.85 * (1.0 - t))
		if float(entry["left"]) <= 0.0:
			_live.erase(entry)
			_retire(entry)
			_stats["expired"] += 1

func _make_burst() -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.lifetime = 0.7
	particles.one_shot = true
	particles.explosiveness = 0.92
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 70.0
	mat.gravity = Vector3(0, -6.0, 0)
	mat.scale_min = 0.08
	mat.scale_max = 0.30
	particles.process_material = mat
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.22)
	var qmat := StandardMaterial3D.new()
	qmat.emission_enabled = true
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = qmat
	particles.draw_pass_1 = quad
	particles.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	particles.emitting = false
	return particles

func _make_ring() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.82
	torus.outer_radius = 1.0
	node.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	return node

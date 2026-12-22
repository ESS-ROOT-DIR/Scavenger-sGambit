extends Node
## Pooled burst/ring VFX, the single owner for match bursts
## and shockwave rings. Scene wiring is two call sites:
##   var vfx := VfxPool.new(); add_child(vfx)
##   vfx.burst(at, color, amount, speed)   # replaces _burst body
##   vfx.ring(at, color, radius)           # replaces _ring body
## Nodes are reused and capped per kind. Stats prove pooling
## actually happens; a preload with no instance proves nothing.
##
## Burst amount is tiered, never flat-clamped (SG8-24: the old
## main pool clamped every burst to 16 in a pool of 8, so an
## 80-particle explosion read exactly like a 10-particle farm
## spark, and the comment claiming cap 24 was a lie). Small
## bursts keep their exact count; big moments compress
## sublinearly to a hard ceiling, so the worst-case live
## particle budget stays bounded and known:
## CAPS.burst * AMOUNT_MAX.
##
## Cap policy is priority-aware: at cap, a burst recycles the
## smallest live burst (oldest on a tie) only when it is at
## least that big. A farm spark never kills a live explosion;
## it is dropped and counted in stats()["dropped"] instead.

const CAPS := {"burst": 12, "ring": 16}
const BURST_LIFE := 0.6
const RING_LIFE := 0.45
const AMOUNT_EXACT_MAX := 24
const AMOUNT_MAX := 48

var _free := {"burst": [], "ring": []}
var _live: Array = []
var _stats := {"hits": 0, "misses": 0, "expired": 0,
	"recycled": 0, "released": 0, "dropped": 0, "cleared": 0}

## Requested count -> spawned count. Exact up to 24, then
## half-rate compression to the 48 ceiling: 36->30, 48->36,
## 64->44, 80->48. Monotonic, so bigger asks always read
## bigger, and the budget ceiling is exact.
static func burst_amount(requested: int) -> int:
	if requested <= AMOUNT_EXACT_MAX:
		return maxi(requested, 4)
	return mini(AMOUNT_EXACT_MAX + (requested - AMOUNT_EXACT_MAX) / 2,
		AMOUNT_MAX)

func stats() -> Dictionary:
	var out := _stats.duplicate()
	out["live"] = _live.size()
	out["live_burst"] = _live_count("burst")
	out["live_ring"] = _live_count("ring")
	out["live_amount"] = 0
	for entry in _live:
		if entry["kind"] == "burst":
			out["live_amount"] = int(out["live_amount"]) \
				+ int(entry.get("amount", 0))
	out["free_burst"] = _free["burst"].size()
	out["free_ring"] = _free["ring"].size()
	return out

## Ring scale rule: radius grows in XZ only, thickness stays thin.
## The old uniform Vector3(r, r, r) fattened the torus as it grew.
static func ring_scale(radius: float, t: float) -> Vector3:
	var r := lerpf(0.3, radius, clampf(t, 0.0, 1.0))
	return Vector3(r, 0.22, r)

## Returns the burst node, or null when the pool is full of
## bursts at least as big (dropped spark, counted).
func burst(at: Vector3, color: Color, amount: int,
		speed: float) -> GPUParticles3D:
	var spawned := burst_amount(amount)
	var node: GPUParticles3D = acquire("burst", spawned)
	if node == null:
		return null
	# Writing amount can rebuild the particle buffer.
	if node.amount != spawned:
		node.amount = spawned
	var mat: ParticleProcessMaterial = node.process_material
	mat.initial_velocity_min = speed * 0.4
	mat.initial_velocity_max = speed
	mat.color = color
	var quad: QuadMesh = node.draw_pass_1
	var qmat: StandardMaterial3D = quad.material
	qmat.albedo_color = color
	qmat.emission = color
	_place(node, at)
	node.visible = true
	node.restart()
	node.emitting = true
	_track(node, "burst", BURST_LIFE, color, 0.0, spawned)
	return node

func ring(at: Vector3, color: Color, radius: float) -> MeshInstance3D:
	var node: MeshInstance3D = acquire("ring")
	if node == null:
		return null
	var mat: StandardMaterial3D = node.material_override
	mat.albedo_color = Color(color, 0.85)
	mat.emission = color
	_place(node, at)
	node.scale = ring_scale(radius, 0.0)
	node.visible = true
	_track(node, "ring", RING_LIFE, color, radius, 0)
	return node

## Global placement when in tree; local before first frame
## (pool sits at the scene origin) instead of erroring on
## get_global_transform outside the tree.
func _place(node: Node3D, at: Vector3) -> void:
	if node.is_inside_tree():
		node.global_position = at
	else:
		node.position = at

## priority is the spawned burst amount (0 for rings, which
## always recycle their oldest). Null means dropped.
func acquire(kind: String, priority: int = 0) -> Node3D:
	# Stale free entries (parent freed under us) never hand out.
	_free[kind] = _free[kind].filter(
		func(n): return is_instance_valid(n))
	if not _free[kind].is_empty():
		_stats["hits"] += 1
		return _free[kind].pop_back()
	var total: int = _free[kind].size() + _live_count(kind)
	if total >= int(CAPS[kind]):
		var victim: Dictionary = {}
		for entry in _live:
			if entry["kind"] != kind:
				continue
			if victim.is_empty() or int(entry.get("amount", 0)) \
					< int(victim.get("amount", 0)):
				victim = entry
		if victim.is_empty() or priority \
				< int(victim.get("amount", 0)):
			_stats["dropped"] += 1
			return null
		_stats["recycled"] += 1
		_stats["hits"] += 1
		_live.erase(victim)
		return victim["node"]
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

## Act cleanup: every live burst/ring retires to the free
## list, hidden. Pool nodes survive across acts by design;
## freeing them left invalid entries and bursts died after
## Act 2 (the old main-pool lag bug).
func clear_live() -> void:
	for entry in _live.duplicate():
		_live.erase(entry)
		_retire(entry)
		_stats["cleared"] += 1

func _live_count(kind: String) -> int:
	var count := 0
	for entry in _live:
		if entry["kind"] == kind:
			count += 1
	return count

func _track(node: Node3D, kind: String, life: float,
		color: Color, radius: float, amount: int) -> void:
	_live.append({"node": node, "kind": kind, "left": life,
		"life": life, "color": color, "radius": radius,
		"amount": amount})

func _retire(entry: Dictionary) -> void:
	var node: Node3D = entry["node"]
	if not is_instance_valid(node):
		return
	if entry["kind"] == "burst":
		(node as GPUParticles3D).emitting = false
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
	particles.lifetime = 0.45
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
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.emitting = false
	particles.visible = false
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

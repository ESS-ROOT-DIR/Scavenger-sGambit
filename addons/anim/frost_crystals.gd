extends Node3D
## Frost crystals: crystal shards erupt in a ring around
## a caster, lock around a hit target's feet for a hold
## duration, then shatter. The game owns what a freeze
## means; this node owns only the visual and its clock.
##
## Caller look: tint is the crystal color, counts, radii
## and hold_seconds are caller vars shipping the settled
## defaults (ring 14 at 3.2, 7 feet shards, 3s hold).
## Junk counts/radii/durations clamp, a missing target
## is inert, and rng_seed makes shard heights repeatable.

@export var tint := Color(0.55, 0.85, 1.0)
@export var hold_seconds := 3.0
@export var erupt_count := 14
@export var erupt_radius := 3.2
@export var feet_shards := 7
@export var feet_radius := 0.55
@export var auto_free := true
@export var rng_seed := 0

var stats := {"eruptions": 0, "feet_attached": 0,
	"shatters": 0}
var _feet: Array = []  # {target, left, shards}
var _active := false
var _rng := RandomNumberGenerator.new()

## Pausable: a parent running PROCESS_MODE_ALWAYS would
## thaw the crystals visually during pause while the
## hold itself stayed frozen.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()

static func _clean(v: float, fallback: float,
		lo: float, hi: float) -> float:
	if not is_finite(v):
		return fallback
	return clampf(v, lo, hi)

func _crystal(height: float) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.28,
		_clean(height, 0.9, 0.05, 10.0), 0.28)
	mesh.mesh = prism
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 0.8
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material_override = mat
	mesh.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

## Ring of crystals erupting around a center. Negative
## radius/count read the caller vars; junk clamps.
## Returns how many shards spawned.
func erupt(center: Vector3, radius: float = -1.0,
		count: int = -1) -> int:
	var n := clampi(erupt_count if count < 0 else count,
		0, 64)
	var r := _clean(erupt_radius if radius < 0.0 else radius,
		3.2, 0.0, 50.0)
	if n == 0:
		return 0
	stats["eruptions"] += 1
	_active = true
	for i in n:
		var angle := TAU * float(i) / float(n)
		var crystal := _crystal(_rng.randf_range(0.9, 1.8))
		add_child(crystal)
		crystal.global_position = center + Vector3(
			cos(angle) * r, 0.5, sin(angle) * r)
		crystal.rotation = Vector3(
			_rng.randf_range(-0.35, 0.35), angle,
			_rng.randf_range(-0.35, 0.35))
		var tween := create_tween()
		tween.tween_property(crystal, "scale",
			Vector3.ONE * 1.25, 0.18)
		tween.tween_interval(0.55)
		tween.tween_property(crystal, "scale",
			Vector3(1.0, 0.05, 1.0), 0.3)
		tween.tween_callback(crystal.queue_free)
	return n

## Crystals locked around a target's feet for the hold.
## Missing target is inert; negative duration reads the
## caller hold_seconds. Returns shards attached.
func attach_feet(target: Node3D,
		duration: float = -1.0) -> int:
	if target == null or not is_instance_valid(target):
		return 0
	var n := clampi(feet_shards, 1, 32)
	var r := _clean(feet_radius, 0.55, 0.0, 10.0)
	var left := _clean(
		hold_seconds if duration < 0.0 else duration,
		3.0, 0.05, 60.0)
	stats["feet_attached"] += 1
	_active = true
	var shards: Array = []
	for i in n:
		var angle := TAU * float(i) / float(n)
		var crystal := _crystal(_rng.randf_range(0.55, 1.0))
		target.add_child(crystal)
		crystal.position = Vector3(cos(angle) * r, 0.3,
			sin(angle) * r)
		crystal.rotation = Vector3(
			_rng.randf_range(-0.3, 0.3), angle,
			_rng.randf_range(-0.3, 0.3))
		shards.append(crystal)
	_feet.append({"target": target, "left": left,
		"shards": shards})
	return shards.size()

func feet_count() -> int:
	return _feet.size()

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	for entry in _feet.duplicate():
		entry["left"] = float(entry["left"]) - delta
		if float(entry["left"]) <= 0.0:
			shatter(entry)
	# Self-free once eruption shards and feet shards are
	# done; before this, one empty node leaked per cast.
	if auto_free and _active and _feet.is_empty() \
			and get_child_count() == 0:
		queue_free()

## Hold over: shards burst outward and free. Junk or
## already-shattered entries are inert.
func shatter(entry: Dictionary) -> void:
	if entry not in _feet:
		return
	stats["shatters"] += 1
	for crystal in entry.get("shards", []):
		if is_instance_valid(crystal):
			var tween: Tween = crystal.create_tween()
			tween.tween_property(crystal, "scale",
				Vector3(1.6, 0.1, 1.6), 0.22)
			tween.tween_callback(crystal.queue_free)
	_feet.erase(entry)

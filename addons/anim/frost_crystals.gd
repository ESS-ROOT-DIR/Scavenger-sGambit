extends Node3D
## Frost crystals, Micheal's Frost Nova animation: blue frozen
## crystals erupt around the Mage on cast, hit characters get
## crystals around their feet showing locked to ground for the
## freeze duration, shatter on thaw.

const FREEZE_SECONDS := 3.0
const ICE := Color(0.55, 0.85, 1.0)

var stats := {"eruptions": 0, "feet_attached": 0, "shatters": 0}

## Pausable: main is PROCESS_MODE_ALWAYS, and inheriting it
## thawed the crystals visually during pause while the
## freeze itself stayed frozen (round fourteen audit).
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
var _feet: Array = []  # {node, left, shards}

func _crystal(height: float) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.28, height, 0.28)
	mesh.mesh = prism
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(ICE.r, ICE.g, ICE.b, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = ICE
	mat.emission_energy_multiplier = 0.8
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

## Ring of crystals erupting around the caster.
func erupt(center: Vector3, radius: float = 3.2, count: int = 14) -> int:
	stats["eruptions"] += 1
	for i in count:
		var angle := TAU * float(i) / float(count)
		var crystal := _crystal(randf_range(0.9, 1.8))
		add_child(crystal)
		crystal.global_position = center + Vector3(
			cos(angle) * radius, 0.5, sin(angle) * radius)
		crystal.rotation = Vector3(randf_range(-0.35, 0.35), angle,
			randf_range(-0.35, 0.35))
		var tween := create_tween()
		tween.tween_property(crystal, "scale", Vector3.ONE * 1.25, 0.18)
		tween.tween_interval(0.55)
		tween.tween_property(crystal, "scale", Vector3(1.0, 0.05, 1.0), 0.3)
		tween.tween_callback(crystal.queue_free)
	return count

## Crystals locked around a hit target's feet for the freeze.
func attach_feet(target: Node3D, duration: float = FREEZE_SECONDS) -> int:
	stats["feet_attached"] += 1
	var shards: Array = []
	for i in 7:
		var angle := TAU * float(i) / 7.0
		var crystal := _crystal(randf_range(0.55, 1.0))
		target.add_child(crystal)
		crystal.position = Vector3(cos(angle) * 0.55, 0.3, sin(angle) * 0.55)
		crystal.rotation = Vector3(randf_range(-0.3, 0.3), angle,
			randf_range(-0.3, 0.3))
		shards.append(crystal)
	_feet.append({"target": target, "left": duration, "shards": shards})
	return shards.size()

func feet_count() -> int:
	return _feet.size()

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	for entry in _feet.duplicate():
		entry["left"] = float(entry["left"]) - delta
		if float(entry["left"]) <= 0.0:
			shatter(entry)
	# Self-free once erupt crystals and feet shards are
	# done; before this, one empty node leaked per cast.
	if _feet.is_empty() and get_child_count() == 0 \
			and int(stats["eruptions"]) > 0:
		queue_free()

## Thaw: shards burst outward and free.
func shatter(entry: Dictionary) -> void:
	stats["shatters"] += 1
	for crystal in entry["shards"]:
		if is_instance_valid(crystal):
			var tween: Tween = crystal.create_tween()
			tween.tween_property(crystal, "scale", Vector3(1.6, 0.1, 1.6), 0.22)
			tween.tween_callback(crystal.queue_free)
	_feet.erase(entry)

extends Node
## Procedural life for a capsule placeholder: lean into the run, bob on
## the floor, squash on landing, a swing on attack. No rig needed.

var body: Node
var visual: Node3D
var _t := 0.0
var _squash := 0.0
var _swing := 0.0
var _crouch := 0.0
var _base_y := 0.0
var _base_scale := Vector3.ONE

func _ready() -> void:
	if visual == null:
		for child in get_parent().get_children():
			if child is MeshInstance3D:
				visual = child
				break
	if visual:
		_base_y = visual.position.y
		_base_scale = visual.scale

func play_attack() -> void:
	_swing = 1.0

func on_landed() -> void:
	_squash = 1.0

func set_crouch(on: bool) -> void:
	_crouch = 1.0 if on else 0.0

func _process(delta: float) -> void:
	if body == null or visual == null:
		return
	_t += delta
	_squash = maxf(_squash - delta * 6.0, 0.0)
	_swing = maxf(_swing - delta * 4.0, 0.0)
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	var on_floor: bool = body.is_on_floor()
	var climbing: bool = body.climbing
	var lean := 0.0
	var bob := 0.0
	if on_floor and not climbing and speed > 0.5:
		lean = minf(speed * 0.02, 0.2)
		bob = absf(sin(_t * speed * 1.5)) * 0.05
	visual.rotation.x = lean + _swing * 0.35
	visual.position.y = _base_y + bob - _squash * 0.12 - _crouch * 0.25
	visual.scale = Vector3(_base_scale.x * (1.0 + _squash * 0.15), _base_scale.y * (1.0 - _squash * 0.25 - _crouch * 0.4), _base_scale.z * (1.0 + _squash * 0.15))

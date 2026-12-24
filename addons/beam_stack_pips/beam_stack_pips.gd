extends Node3D
## Merlin beam stack pips (SG1-137 residual): stacks
## paid +10% each cap 5 but nothing showed them.
## Five pooled ice orbs in a row over the beamed foe,
## no words (floating-text law). Caller calls
## show_stacks every beam tick; pips hide themselves
## 0.3s after the last call, so decay/off-beam reads
## as pips going out. Bounded: five meshes, built once.
const MAX_PIPS := 5
const HOLD_SECONDS := 0.3

var _pips: Array = []
var _hold_left := 0.0

func _ready() -> void:
	# Pausable: child of ALWAYS main; hold timer must not
	# hide pips during pause while stacks stay frozen.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var mesh := SphereMesh.new()
	mesh.radius = 0.11
	mesh.height = 0.22
	mesh.radial_segments = 12
	mesh.rings = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.88, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.4, 0.8, 1.0)
	mat.emission_energy_multiplier = 2.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in MAX_PIPS:
		var pip := MeshInstance3D.new()
		pip.mesh = mesh
		pip.material_override = mat
		pip.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pip.position = Vector3(
			(float(i) - 2.0) * 0.28, 0.0, 0.0)
		pip.visible = false
		add_child(pip)
		_pips.append(pip)

func show_stacks(at: Vector3, stacks: int) -> void:
	if not at.is_finite():
		return
	if _pips.is_empty():
		_ready()
	global_position = at
	var lit := clampi(stacks, 0, MAX_PIPS)
	for i in _pips.size():
		_pips[i].visible = i < lit
	_hold_left = HOLD_SECONDS if lit > 0 else 0.0

func lit_count() -> int:
	var n := 0
	for pip in _pips:
		if pip.visible:
			n += 1
	return n

func _process(delta: float) -> void:
	if _hold_left <= 0.0 or delta <= 0.0 \
			or not is_finite(delta):
		return
	_hold_left -= delta
	if _hold_left <= 0.0:
		for pip in _pips:
			pip.visible = false

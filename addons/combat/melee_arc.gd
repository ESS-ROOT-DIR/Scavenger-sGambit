extends MeshInstance3D
## Melee sector swoosh: radius and angle come straight from the
## weapon, so the visual tells the truth about the hit area.
## Built around -z forward; caller yaws the node to the swing.

var radius := 2.2
var arc_degrees := 100.0
var life := 0.16
var sweep_side := 1.0
var _left := 0.0
var _base_yaw := 0.0
var _mat: StandardMaterial3D
var _color := Color(0.85, 0.92, 1.0)
var _base_alpha := 0.5

const KIND_COLORS := {
	"slash": Color(0.85, 0.92, 1.0),
	"chop": Color(1.0, 0.62, 0.3),
	"blunt": Color(1.0, 0.85, 0.4),
	"mine": Color(0.75, 0.75, 0.8),
	"pierce": Color(0.55, 0.9, 1.0),
}

func setup(weapon: Resource, direction: Vector3, side: float, duration: float, alpha: float = 0.5) -> void:
	# Pausable own mode: arcs parent to the ALWAYS main
	# scene and must freeze in pause (round fifteen).
	process_mode = Node.PROCESS_MODE_PAUSABLE
	radius = float(weapon.get("reach"))
	arc_degrees = float(weapon.get("arc_degrees"))
	life = maxf(duration, 0.08)
	_base_alpha = clampf(alpha, 0.05, 1.0)
	_left = life
	sweep_side = side
	_color = KIND_COLORS.get(str(weapon.get("kind")), Color(0.85, 0.92, 1.0))
	var forward := Vector3(direction.x, 0, direction.z)
	if forward.length() < 0.01:
		forward = Vector3(0, 0, -1)
	_base_yaw = atan2(-forward.x, -forward.z)
	rotation.y = _base_yaw - sweep_side * deg_to_rad(arc_degrees) * 0.35
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _sector_mesh()
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_mat.albedo_color = Color(_color, _base_alpha)
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.no_depth_test = false
	material_override = _mat

func _sector_mesh() -> ImmediateMesh:
	var im := ImmediateMesh.new()
	var half := deg_to_rad(arc_degrees) * 0.5
	var segments := 16
	var inner := radius * 0.32
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segments:
		var a0 := lerpf(-half, half, float(i) / segments)
		var a1 := lerpf(-half, half, float(i + 1) / segments)
		var fade0 := 1.0 - absf(a0) / maxf(half, 0.01) * 0.55
		var fade1 := 1.0 - absf(a1) / maxf(half, 0.01) * 0.55
		var p00 := Vector3(sin(a0) * inner, 0, -cos(a0) * inner)
		var p01 := Vector3(sin(a0) * radius, 0, -cos(a0) * radius)
		var p10 := Vector3(sin(a1) * inner, 0, -cos(a1) * inner)
		var p11 := Vector3(sin(a1) * radius, 0, -cos(a1) * radius)
		im.surface_set_color(Color(1, 1, 1, 0.12 * fade0))
		im.surface_add_vertex(p00)
		im.surface_set_color(Color(1, 1, 1, 0.85 * fade0))
		im.surface_add_vertex(p01)
		im.surface_set_color(Color(1, 1, 1, 0.12 * fade1))
		im.surface_add_vertex(p10)
		im.surface_set_color(Color(1, 1, 1, 0.12 * fade1))
		im.surface_add_vertex(p10)
		im.surface_set_color(Color(1, 1, 1, 0.85 * fade0))
		im.surface_add_vertex(p01)
		im.surface_set_color(Color(1, 1, 1, 0.85 * fade1))
		im.surface_add_vertex(p11)
	im.surface_end()
	return im

func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	var t := 1.0 - _left / life
	rotation.y = _base_yaw + sweep_side * deg_to_rad(arc_degrees) * lerpf(-0.35, 0.35, t)
	var s := lerpf(0.82, 1.0, minf(t * 2.2, 1.0))
	scale = Vector3(s, 1.0, s)
	if _mat != null:
		_mat.albedo_color = Color(_color, _base_alpha * (1.0 - t))

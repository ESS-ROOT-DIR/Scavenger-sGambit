extends Node3D
var player: CharacterBody3D
var cam: Camera3D
func _ready() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.7, 0.95)
	env.environment = e
	add_child(env)
	_box(Vector3(0,-0.5,0), Vector3(60,1,60), Color(0.3,0.65,0.3))
	_box(Vector3(-12,0.1,-8), Vector3(12,0.2,8), Color(0.15,0.4,0.8))
	_box(Vector3(12,0.2,-8), Vector3(12,0.4,8), Color(0.4,0.25,0.12))
	_box(Vector3(12,2,8), Vector3(6,4,5), Color(0.8,0.35,0.1))
	_box(Vector3(-12,2.5,8), Vector3(8,5,6), Color(0.6,0.45,0.3))
	player = CharacterBody3D.new()
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.6
	col.shape = cap
	col.position.y = 0.8
	player.add_child(col)
	var body := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.4
	cm.height = 1.6
	body.mesh = cm
	body.position.y = 0.8
	player.add_child(body)
	player.position = Vector3(0,0.1,8)
	add_child(player)
	cam = Camera3D.new()
	add_child(cam)
	var layer := CanvasLayer.new()
	add_child(layer)
	var b := Button.new()
	b.text = "Back to Hub"
	b.position = Vector2(20,20)
	b.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://game/hub.tscn"))
	layer.add_child(b)
	var label := Label.new()
	label.text = "Homestead Farm\nPond  Plots  Furnace  Hut"
	label.position = Vector2(20,70)
	layer.add_child(label)
func _box(pos: Vector3, size: Vector3, color: Color) -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	m.mesh = box
	m.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	add_child(m)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	add_child(body)
func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left","move_right","move_back","move_forward")
	player.velocity = Vector3(input.x, -2, -input.y) * 6.0
	player.move_and_slide()
	cam.position = player.position + Vector3(0,14,12)
	cam.look_at(player.position)

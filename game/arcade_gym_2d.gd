extends Node2D
## Test gym for the 2D sibling (demo/main_2d.tscn, not the shipped
## main scene). It wires the 2D addons into a gray-box room: floor,
## three platforms, and a wall, with background bands, a 2D hero,
## camera, bindings, and touch input. Falling below the room resets
## the hero to START. The addons are the keepers; this is the demo.

const Motor2D := preload("res://addons/hero_controller_2d/hero_motor_2d.gd")
const Camera2DScript := preload("res://addons/hero_controller_2d/camera_2d.gd")
const RoomKit := preload("res://addons/hero_controller_2d/room_kit.gd")
const HeroInput2D := preload("res://addons/hero_controller_2d/hero_input_2d.gd")
const Bindings := preload("res://addons/input/bindings.gd")

## The 2D hero body, its camera, touch input, and the room.
var hero: CharacterBody2D
var camera: Camera2D
var input: Control
var room: Node2D
var _bindings: Resource

const START := Vector2(100, 400)

func _ready() -> void:
	_bindings = Bindings.new()
	_bindings.load_bindings()
	room = RoomKit.new()
	room.name = "Room"
	add_child(room)
	# Floor, three platforms, and a wall. Pixels, y down.
	room.build([
		Rect2(-400, 560, 1600, 80),
		Rect2(200, 420, 240, 32),
		Rect2(620, 300, 240, 32),
		Rect2(1040, 420, 240, 32),
		Rect2(1200, 200, 40, 440),
	])
	room.background([Color(0.16, 0.18, 0.26), Color(0.12, 0.14, 0.2), Color(0.09, 0.1, 0.16)])
	hero = Motor2D.new()
	hero.name = "Hero"
	hero.position = START
	hero.feel = load("res://data/feel_2d.tres")
	hero.collision_layer = 2
	hero.collision_mask = 1
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 16
	capsule.height = 56
	shape.shape = capsule
	hero.add_child(shape)
	var visual := Polygon2D.new()
	visual.name = "Visual"
	visual.polygon = PackedVector2Array([
		Vector2(-16, -28), Vector2(16, -28), Vector2(16, 28), Vector2(-16, 28)])
	visual.color = Color(0.95, 0.75, 0.2)
	hero.add_child(visual)
	add_child(hero)
	camera = Camera2DScript.new()
	camera.target = hero
	camera.limits = room.bounds()
	add_child(camera)
	var ui := CanvasLayer.new()
	add_child(ui)
	input = HeroInput2D.new()
	input.motor = hero
	input.bindings = _bindings
	ui.add_child(input)

func _physics_process(_delta: float) -> void:
	if hero.position.y > 1200:
		hero.position = START
		hero.velocity = Vector2.ZERO

extends Node3D
## One rival scavenger. Same rules as the player: fists at spawn,
## auto-farms nodes, crafts from its own bag, fights with what it
## built. Main drives the brain tick; this node owns body and state.

const Inventory := preload("res://addons/inventory/inventory.gd")
const Abilities := preload("res://game/abilities.gd")
const Textures := preload("res://addons/skins/textures.gd")

var rival_name := "Rival"
var health := 100.0
var max_health := 100.0
var bag: Node
var abilities: Resource
var alive := true
var respawn_left := 0.0
var target_node: Node3D
var farm_cooldown := 0.0
var attack_cooldown := 0.0
var think_cooldown := 0.0
var brain_action := "farm"
var brain_scores := {}
var hurt_timer := 0.0
var speed := 4.6
var _label: Label3D
var _visual: MeshInstance3D

func setup(display_name: String, color: Color, fists: Resource) -> void:
	rival_name = display_name
	bag = Inventory.new()
	bag.name = "Inventory"
	add_child(bag)
	abilities = Abilities.new()
	abilities.weapons = [fists]
	_visual = MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.35
	mesh.height = 1.7
	_visual.mesh = mesh
	_visual.position.y = 0.85
	_visual.material_override = Textures.material("cloth", color, 1.4, false)
	add_child(_visual)
	_label = Label3D.new()
	_label.position.y = 2.15
	_label.font_size = 42
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.modulate = Color(1, 1, 1, 0.92)
	_label.outline_size = 8
	add_child(_label)
	refresh_label()

func refresh_label() -> void:
	if _label:
		_label.text = "%s  %d HP\n%s" % [rival_name, int(ceil(health)),
			str(abilities.best_weapon().title)]

func take_damage(amount: float) -> bool:
	if not alive:
		return false
	health -= amount
	hurt_timer = 4.0
	refresh_label()
	if health <= 0.0:
		alive = false
		respawn_left = 12.0
		visible = false
		return true
	return false

func respawn(at: Vector3) -> void:
	health = max_health
	alive = true
	visible = true
	global_position = at
	refresh_label()

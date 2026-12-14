extends Node3D
## One rival scavenger. Same rules as the player: fists at spawn,
## auto-farms nodes, crafts from its own bag, fights with what it
## built. Main drives the brain tick; this node owns body and state.

const Inventory := preload("res://addons/inventory/inventory.gd")
const Abilities := preload("res://game/abilities.gd")
const BodySkin := preload("res://addons/skins/skin.gd")
const WeaponVisual := preload("res://addons/skins/weapon_visual.gd")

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
var _visual: Node3D
var _weapon_node: Node3D

const SKIN_IDS := ["grunt", "climber", "archer", "mage", "healer", "shield", "bomber"]

func setup(display_name: String, color: Color, fists: Resource, skin_index: int = 0) -> void:
	rival_name = display_name
	bag = Inventory.new()
	bag.name = "Inventory"
	add_child(bag)
	abilities = Abilities.new()
	abilities.weapons = [fists]
	_visual = Node3D.new()
	_visual.position.y = 0.85
	add_child(_visual)
	BodySkin.set_quality("best")
	BodySkin.apply(_visual, SKIN_IDS[skin_index % SKIN_IDS.size()], color, skin_index + 1)
	_label = Label3D.new()
	_label.position.y = 2.15
	_label.font_size = 42
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.modulate = Color(1, 1, 1, 0.92)
	_label.outline_size = 8
	add_child(_label)
	refresh_label()
	refresh_weapon_visual()

func refresh_weapon_visual() -> void:
	if _weapon_node != null and is_instance_valid(_weapon_node):
		_weapon_node.queue_free()
		_weapon_node = null
	var title := str(abilities.best_weapon().title).to_lower().replace(" ", "_")
	var joint: Node3D = _visual.get_node_or_null("Rig/ArmR")
	if joint != null and title != "fists":
		WeaponVisual.set_quality("best")
		_weapon_node = WeaponVisual.attach(joint, title)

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

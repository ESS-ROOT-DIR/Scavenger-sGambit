extends Node3D
## Wildlife and defenses, skinned from the Hero3D toolbox.
## Bat: flies, dives at the player at dusk and night.
## Rat: the rabbit body turned rat; grazes, flees, and bites hard
## when cornered at low health. Beast: a real beast, charges and
## mauls. Turret: shrine defense, shoots rivals and creatures,
## never the player. Drops feed the bag: hide and meat.

const BodySkin := preload("res://addons/skins/skin.gd")

var kind := "rat"
var health := 30.0
var max_health := 30.0
var damage := 4.0
var speed := 3.5
var alive := true
var attack_cooldown := 0.0
var wander_target := Vector3.ZERO
var wander_left := 0.0
var _label: Label3D
var _visual: Node3D

const SPECS := {
	"bat": {"skin": "bat", "hp": 25.0, "damage": 5.0, "speed": 6.5,
		"color": Color(0.35, 0.3, 0.5), "title": "Bat"},
	"rat": {"skin": "critter", "hp": 30.0, "damage": 4.0, "speed": 4.2,
		"color": Color(0.45, 0.42, 0.4), "title": "Rat"},
	"beast": {"skin": "beast", "hp": 160.0, "damage": 14.0, "speed": 4.8,
		"color": Color(0.4, 0.28, 0.2), "title": "Beast"},
	"turret": {"skin": "turret", "hp": 120.0, "damage": 9.0, "speed": 0.0,
		"color": Color(0.55, 0.58, 0.65), "title": "Turret"},
}

func setup(creature_kind: String) -> void:
	kind = creature_kind
	var spec: Dictionary = SPECS[kind]
	health = spec["hp"]
	max_health = spec["hp"]
	damage = spec["damage"]
	speed = spec["speed"]
	_visual = Node3D.new()
	_visual.position.y = 0.85
	add_child(_visual)
	BodySkin.set_quality("best")
	BodySkin.apply(_visual, spec["skin"], spec["color"])
	if kind == "rat":
		# Rat, not rabbit: grey, low, long tail reads in motion.
		_visual.scale = Vector3(1.15, 0.8, 1.3)
	_label = Label3D.new()
	_label.position.y = 2.0
	_label.font_size = 38
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.modulate = Color(1, 0.9, 0.8, 0.9)
	_label.outline_size = 8
	add_child(_label)
	refresh_label()

func refresh_label() -> void:
	if _label:
		_label.text = "%s %d" % [SPECS[kind]["title"], int(ceil(health))]

func take_damage(amount: float) -> bool:
	if not alive:
		return false
	health -= amount
	refresh_label()
	if health <= 0.0:
		alive = false
		visible = false
		return true
	return false

## Rat bite rule: cornered and hurt, the bite triples.
func bite_damage() -> float:
	if kind == "rat" and health < max_health * 0.35:
		return damage * 3.0
	return damage

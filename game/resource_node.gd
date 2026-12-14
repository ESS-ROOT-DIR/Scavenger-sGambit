extends StaticBody3D
## One farmable node: tree, rock, iron vein, herb patch.
## A Health target with kind multipliers, so the real Attacker
## and Brain farm it: axe chop and pickaxe mine bite harder.
## Walk up and it auto-farms; hits yield into the attacker's bag.

const Health := preload("res://addons/combat/health.gd")

var kind := "tree"
var item: Resource
var health_node: Node
var respawn_left := 0.0
var _shake := 0.0
var _base_scale := Vector3.ONE

const RESPAWN_SECONDS := 45.0

func setup(node_kind: String, item_resource: Resource, hits: int) -> void:
	kind = node_kind
	item = item_resource
	collision_layer = 16
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.7
	cyl.height = 2.4
	shape.shape = cyl
	shape.position.y = 1.2
	add_child(shape)
	health_node = Health.new()
	health_node.name = "Health"
	health_node.max_health = float(hits) * 6.0
	health_node.team = ""
	health_node.multipliers = {"chop": 2.0 if kind == "tree" else 0.6,
		"mine": 2.0 if kind in ["rock", "iron"] else 0.6,
		"blunt": 0.8, "slash": 1.0, "pierce": 0.5}
	add_child(health_node)
	add_to_group("targets")
	set_meta("resource_kind", kind)
	set_meta("foe_type", kind)

func depleted() -> bool:
	return health_node == null or health_node.health <= 0.0

func _ready() -> void:
	_base_scale = scale

func _process(delta: float) -> void:
	if depleted() and respawn_left > 0.0:
		respawn_left -= delta
		if respawn_left <= 0.0:
			health_node.health = health_node.max_health
			visible = true
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 6.0, 0.0)
		var wobble := 1.0 + sin(_shake * 22.0) * 0.05 * _shake
		scale = _base_scale * Vector3(wobble, 2.0 - wobble, wobble)

func shake() -> void:
	_shake = 1.0

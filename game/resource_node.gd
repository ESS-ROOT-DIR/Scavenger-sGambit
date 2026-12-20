extends StaticBody3D
## One farmable node: tree, rock, iron vein, gold vein, herb patch.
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

## Gold one-and-done (Micheal 2026-12-20 08:59):
## gold nodes never respawn, like chests.
static func respawns(node_kind: String) -> bool:
	return node_kind != "gold"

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
	health_node.projectile_immune = true
	# Right tool easy, wrong tool really hard: 12x spread.
	health_node.multipliers = {"chop": 3.0 if kind == "tree" else 0.25,
		"mine": 3.0 if kind in ["rock", "iron", "gold"] else 0.25,
		"blunt": 0.4, "slash": 1.5 if kind == "herb" else 0.35,
		"pierce": 0.2}
	add_child(health_node)
	add_to_group("targets")
	set_meta("resource_kind", kind)
	set_meta("foe_type", kind)

func depleted() -> bool:
	return health_node == null or health_node.health <= 0.0

func _ready() -> void:
	_base_scale = scale
	set_process(false) # idle nodes cost zero per frame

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
	if _shake <= 0.0 and not (depleted() and respawn_left > 0.0):
		scale = _base_scale
		set_process(false)

func shake() -> void:
	if _shake <= 0.0:
		_base_scale = scale
	_shake = 1.0
	set_process(true)

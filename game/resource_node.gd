extends Node3D
## One farmable node: tree, rock, iron vein, or herb patch.
## Walk up and it auto-farms; no clicking a tree. Hits yield items
## into the farmer's bag, the node depletes, then regrows.

var kind := "tree"  ## tree, rock, iron, herb
var item: Resource
var hp := 5
var max_hp := 5
var yield_per_hit := 1
var respawn_left := 0.0
var _shake := 0.0
var _base_scale := Vector3.ONE

const RESPAWN_SECONDS := 45.0

func setup(node_kind: String, item_resource: Resource, hits: int) -> void:
	kind = node_kind
	item = item_resource
	hp = hits
	max_hp = hits

func depleted() -> bool:
	return hp <= 0

## One swing. Returns items yielded (0 when depleted).
func hit(power: int = 1) -> int:
	if depleted():
		return 0
	hp -= power
	_shake = 1.0
	if depleted():
		respawn_left = RESPAWN_SECONDS
		visible = false
	return yield_per_hit

func _ready() -> void:
	_base_scale = scale

func _process(delta: float) -> void:
	if depleted() and respawn_left > 0.0:
		respawn_left -= delta
		if respawn_left <= 0.0:
			hp = max_hp
			visible = true
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 6.0, 0.0)
		var wobble := 1.0 + sin(_shake * 22.0) * 0.05 * _shake
		scale = _base_scale * Vector3(wobble, 2.0 - wobble, wobble)

extends Node
var stacks := {}
var _dps := {}
var _left := {}
func apply_stack(kind: String, dps: float, duration: float, from: Node = null, cap: int = 5) -> void:
	stacks[kind] = mini(cap, int(stacks.get(kind, 0)) + 1)
	_dps[kind] = dps
	_left[kind] = duration
	var parent := get_parent()
	if parent:
		parent.set_meta("slow_mult", 0.85)
func _process(delta: float) -> void:
	for kind in stacks.keys():
		if int(stacks[kind]) <= 0:
			continue
		_left[kind] = float(_left.get(kind, 0.0)) - delta
		var health: Node = get_parent().get_node_or_null("Health") if get_parent() else null
		if health:
			health.health = maxf(0.0, float(health.health) - float(_dps.get(kind, 1.0)) * float(stacks[kind]) * delta)
		if float(_left[kind]) <= 0.0:
			stacks[kind] = 0
			if get_parent():
				get_parent().set_meta("slow_mult", 1.0)

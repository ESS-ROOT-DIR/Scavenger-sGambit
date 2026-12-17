extends Node
var stacks := {}
func apply_stack(kind: String, dps: float, duration: float, from: Node = null, cap: int = 5) -> void:
	stacks[kind] = mini(cap, int(stacks.get(kind, 0)) + 1)

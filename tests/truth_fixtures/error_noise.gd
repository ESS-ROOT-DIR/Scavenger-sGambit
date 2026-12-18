extends SceneTree
## Positive control: engine ERROR noise is not free. Only
## exit-leak lines are allowlisted; this must go red.
func _init() -> void:
	print("PASS control one")
	push_error("control deliberate error noise")
	print("PASS control two")
	print("failures: 0")
	quit(0)

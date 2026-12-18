extends SceneTree
## Positive control: a real FAIL must go red.
func _init() -> void:
	print("PASS control one")
	print("FAIL control deliberate")
	print("failures: 1")
	quit(1)

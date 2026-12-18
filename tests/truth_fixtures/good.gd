extends SceneTree
## Positive control: a truthful green run.
func _init() -> void:
	print("PASS control one")
	print("PASS control two")
	print("failures: 0")
	quit(0)

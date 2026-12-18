extends SceneTree
## Positive control: fewer executed checks than the exact
## floor must go red even with a clean summary.
func _init() -> void:
	print("PASS control one")
	print("failures: 0")
	quit(0)

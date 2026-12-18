extends SceneTree
## Positive control: a hang must go red by timeout, never
## pass on the PASS lines printed before it wedged.
func _init() -> void:
	print("PASS control one")
	print("PASS control two")
	print("failures: 0")
	while true:
		pass

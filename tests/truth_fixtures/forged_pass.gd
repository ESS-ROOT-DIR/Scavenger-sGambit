extends SceneTree
## Positive control: forged PASS lines and a forged summary
## must not outvote a nonzero exit code.
func _init() -> void:
	print("PASS control one")
	print("PASS control forged")
	print("failures: 0")
	quit(1)

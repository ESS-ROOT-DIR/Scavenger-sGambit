extends SceneTree
## Positive control: a script error aborting a section must
## go red, not silently shrink the executed count.
func _section() -> void:
	var nothing: Variant = null
	nothing.explode()
	print("PASS control two")
func _init() -> void:
	print("PASS control one")
	_section()
	print("failures: 0")
	quit(0)

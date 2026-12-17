extends SceneTree
func _init() -> void:
	var t := FileAccess.get_file_as_string("res://game/player.gd")
	var ok: bool = t.contains("PhysicsRayQueryParameters3D") and t.contains('is_in_group("climbable")') and t.contains("collision_mask = 0")
	print("PASS grapple rays" if ok else "FAIL grapple rays")
	print("failures: ", 0 if ok else 1)
	quit(0 if ok else 1)

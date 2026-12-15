extends Node
## Player side: nearest interactable strictly inside its range,
## prompt, use on key. body must be set or the physics step
## crashes. use() acts on the last computed current, which can be
## stale if the body moved since the last physics frame. The use
## key comes from the shared bindings resource ("interact", G by
## default, beside the ESDF move keys); with no bindings given it
## falls back to G so the addon stands alone.

var body: Node3D
var prompt_label: Label
var bindings: Resource
var current: Node3D
var _key_was := false

func _interact_key() -> Key:
	if bindings != null:
		return bindings.key("interact")
	return KEY_G

func _physics_process(_delta: float) -> void:
	current = null
	var best := INF
	for node in get_tree().get_nodes_in_group("interactables"):
		var d := body.global_position.distance_to(node.global_position)
		if d < node.range and d < best:
			best = d
			current = node
	var k := _interact_key()
	if prompt_label:
		prompt_label.text = (OS.get_keycode_string(k) + ": " + current.prompt) if current else ""
	var pressed := k != KEY_NONE and Input.is_physical_key_pressed(k)
	if current and pressed and not _key_was:
		use()
	_key_was = pressed

func use() -> bool:
	if current == null:
		return false
	current.interact(body)
	return true

extends Node
## Player side: nearest interactable strictly inside its range,
## prompt, use on key. With no body set the physics step idles.
## A junk range (NAN, INF, zero, negative) is never in range and
## a junk prompt reads "Use". use() acts on the last computed
## current, which can be stale
## if the body moved since the last physics frame. The use
## key comes from the shared bindings resource ("interact", G by
## default, beside the ESDF move keys); with no bindings given it
## falls back to G so the addon stands alone.

var body: Node3D
var prompt_label: Label
var bindings: Resource
var current: Node3D
var _key_was := false

func _interact_key() -> Key:
	if bindings != null and is_instance_valid(bindings) \
			and bindings.has_method("key"):
		var k: Variant = bindings.key("interact")
		if typeof(k) == TYPE_INT and k >= 0 and k < 10000000:
			return k as Key
		return KEY_NONE
	return KEY_G

func _physics_process(_delta: float) -> void:
	current = null
	if body == null or not is_instance_valid(body):
		if prompt_label != null and is_instance_valid(prompt_label):
			prompt_label.text = ""
		return
	var best := INF
	for node in get_tree().get_nodes_in_group("interactables"):
		if not node is Node3D or not is_instance_valid(node):
			continue
		var r: Variant = node.get("range")
		if not (typeof(r) == TYPE_INT or typeof(r) == TYPE_FLOAT) \
				or not is_finite(float(r)) or float(r) <= 0.0:
			continue
		var d := body.global_position.distance_to(node.global_position)
		if is_finite(d) and d < float(r) and d < best:
			best = d
			current = node
	var k := _interact_key()
	if prompt_label != null and is_instance_valid(prompt_label):
		var prompt := "Use"
		if current:
			var pv: Variant = current.get("prompt")
			if pv is String and pv.strip_edges() != "":
				prompt = pv
		prompt_label.text = (OS.get_keycode_string(k) + ": " + prompt) if current else ""
	var pressed := k != KEY_NONE and Input.is_physical_key_pressed(k)
	if current and pressed and not _key_was:
		use()
	_key_was = pressed

func use() -> bool:
	if current == null or not is_instance_valid(current) \
			or not current.has_method("interact"):
		current = null
		return false
	current.interact(body)
	return true

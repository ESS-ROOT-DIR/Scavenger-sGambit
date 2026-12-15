extends SceneTree
## Pins for the vendored quest interactables (addons/quest/).
## Separate from test_scaffold.gd so the farm wiring can land
## without touching the scaffold floor.
## Run: godot --headless --fixed-fps 60 -s tests/test_interaction.gd

const Interactable := preload("res://addons/quest/interactable.gd")
const Interaction := preload("res://addons/quest/interaction.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _make(prompt: String, at: Vector3, range_: float = 2.5, one_shot: bool = false) -> Node3D:
	var node: Node3D = Interactable.new()
	node.prompt = prompt
	node.range = range_
	node.one_shot = one_shot
	node.position = at
	root.add_child(node)
	return node

func _init() -> void:
	var body := Node3D.new()
	body.position = Vector3.ZERO
	root.add_child(body)
	var label := Label.new()
	root.add_child(label)
	var interaction: Node = Interaction.new()
	interaction.body = body
	interaction.prompt_label = label
	root.add_child(interaction)

	var mailbox := _make("Mailbox", Vector3(0, 0, -2))
	var door := _make("Hut Door", Vector3(0, 0, -1))
	var fired: Array = []
	mailbox.interacted.connect(func(by: Node3D) -> void: fired.append(["mailbox", by]))
	door.interacted.connect(func(by: Node3D) -> void: fired.append(["door", by]))
	await physics_frame
	await physics_frame

	# Nearest in range wins, prompt names it with the G fallback key.
	check("nearest interactable wins", interaction.current == door, interaction.current)
	check("prompt names nearest with key", label.text == "G: Hut Door", label.text)
	check("use fires nearest only", interaction.use() and fired.size() == 1
		and fired[0][0] == "door" and fired[0][1] == body, fired)

	# Out of range: no current, empty prompt, use is a clean false.
	body.position = Vector3(0, 0, 10)
	await physics_frame
	await physics_frame
	check("out of range has no current", interaction.current == null, interaction.current)
	check("out of range prompt empty", label.text == "", label.text)
	check("out of range use returns false", not interaction.use() and fired.size() == 1, fired)

	# Strictly inside range: exactly at range does not count.
	door.position = Vector3(0, 0, -50)
	body.position = Vector3(0, 0, 0.5)  # 2.5 from mailbox at z=-2
	await physics_frame
	await physics_frame
	check("exactly at range is out", interaction.current == null, interaction.current)
	body.position = Vector3(0, 0, 0.4)
	await physics_frame
	await physics_frame
	check("just inside range is in", interaction.current == mailbox, interaction.current)
	check("prompt follows current", label.text == "G: Mailbox", label.text)

	# one_shot leaves the group after first use; direct interact
	# still emits, per the module contract.
	var chest := _make("Chest", Vector3(0, 0, 0), 2.5, true)
	var chest_fired := [0]
	chest.interacted.connect(func(_by: Node3D) -> void: chest_fired[0] += 1)
	await physics_frame
	await physics_frame
	check("one_shot is current when nearest", interaction.current == chest, interaction.current)
	check("one_shot use fires", interaction.use() and chest_fired[0] == 1, chest_fired)
	await physics_frame
	await physics_frame
	check("one_shot leaves group after use", not chest.is_in_group("interactables")
		and interaction.current != chest, interaction.current)
	chest.interact(body)
	check("one_shot direct interact still emits", chest_fired[0] == 2, chest_fired)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

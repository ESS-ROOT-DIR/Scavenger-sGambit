extends SceneTree
## Farm PC pins: DOS terminal text, flashing cursor,
## cartridge list honesty, interactable -> terminal ->
## game -> back -> back chain, touch frame.
## Run: godot --headless -s tests/test_farm_pc.gd

const Terminal := preload("res://game/pc_terminal.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_terminal_model()
	_farm_pc_chain()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _terminal_model() -> void:
	var state := Terminal.new_state(["bubble_trappers"], false)
	var boot := Terminal.render(state, 0.1)
	check("boot starts with BIOS line",
		str(boot[0]).begins_with("SCAVENGER BIOS"))
	var lines := Terminal.render(state, 5.0)
	var text := "\n".join(lines)
	check("DIR lists owned cartridge by DOS name",
		"BUBBLE_TRAPP" in text,
		text)
	check("unowned cartridges list as ????????",
		"????????" in text)
	check("prompt shows C:\\> RUN command",
		"C:\\>RUN" in text, text)
	check("cursor flashes on DOS period",
		Terminal.cursor_visible(0.1)
		and not Terminal.cursor_visible(0.8)
		and Terminal.cursor_visible(1.2))
	var on := "\n".join(Terminal.render(state, 5.0))
	var off := "\n".join(Terminal.render(state, 5.8))
	check("rendered cursor block blinks",
		("█" in on) != ("█" in off))
	Terminal.move(state, 1)
	check("cursor moves down the list",
		int(state["cursor"]) == 1)
	Terminal.move(state, -2)
	check("cursor wraps to the bottom",
		int(state["cursor"])
			== state["entries"].size() - 1)
	# Unowned entry refuses honestly.
	state["cursor"] = state["entries"].size() - 1
	var out := Terminal.activate(state)
	check("unowned cartridge refuses",
		out["action"] == "message"
		and "NOT FOUND" in str(out["message"]))
	# Owned collectible with no program refuses honestly.
	var s2 := Terminal.new_state(["pond_hopper"], false)
	for i in s2["entries"].size():
		if s2["entries"][i]["id"] == "pond_hopper":
			s2["cursor"] = i
	var out2 := Terminal.activate(s2)
	check("shelf cartridge says NO PROGRAM",
		out2["action"] == "message"
		and "NO PROGRAM" in str(out2["message"]))
	# Owned playable launches.
	var s3 := Terminal.new_state(["bubble_trappers"], false)
	var out3 := Terminal.activate(s3)
	check("owned playable launches",
		out3["action"] == "launch"
		and out3["game_id"] == "bubble_trappers")

func _farm_pc_chain() -> void:
	var scene = load("res://game/farm_pc.tscn").instantiate()
	root.add_child(scene)
	scene.setup(null, [], true)
	check("demo builds interior + interactable",
		scene.get_node_or_null("HutInterior") != null
		and scene.get_node_or_null("PcInteractable") != null)
	var interactable = scene.get_node("PcInteractable")
	check("interactable prompt and range set",
		interactable.prompt == "Use PC"
		and interactable.range > 0.0)
	check("starts in farm mode with prompt up",
		scene.mode == "farm"
		and scene.get_node("PcPrompt").visible)
	interactable.interact(scene)
	check("interact opens DOS terminal",
		scene.mode == "terminal")
	var terminal = scene.get_node("PcOverlay/PcTerminal")
	check("terminal visible with entries",
		terminal.visible
		and terminal.state["entries"].size() >= 17,
		terminal.state["entries"].size())
	terminal._do("run")
	check("RUN launches Bubble Trappers",
		scene.mode == "game")
	var touch = scene.get_node("PcOverlay/ArcadeTouch")
	check("touch controls up in game",
		touch.visible)
	touch.hold("right", true)
	touch.hold("a", true)
	var frame: Dictionary = touch.frame()
	check("touch frame is canonical with edges",
		frame["dir"] == Vector2i.RIGHT
		and frame["a"] and frame["a_pressed"])
	touch.hold("right", false)
	touch.hold("a", false)
	scene.back()
	check("BACK returns game -> terminal",
		scene.mode == "terminal" and terminal.visible)
	scene.back()
	check("BACK returns terminal -> farm",
		scene.mode == "farm"
		and scene.get_node("PcPrompt").visible)
	scene.queue_free()

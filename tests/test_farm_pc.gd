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
	# Scenes added during _init are not inside the tree
	# yet: cartridge loading then errors on
	# get_viewport_rect / video play. Wait one frame and
	# host under a Node3D (parent is not Window, so the
	# demo _ready autostart does not preempt setup()).
	await process_frame
	_terminal_model()
	_farm_pc_chain()
	_click_reachable()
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
	check("unowned cartridges do not list at all",
		"????????" not in text
		and "SERPENT" not in text
		and state["entries"].size() == 1)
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
	var multi := Terminal.new_state(
		["bubble_trappers", "serpent_trail",
			"pond_hopper"], false)
	check("list populates from owned cartridges",
		multi["entries"].size() == 3)
	Terminal.move(multi, 1)
	check("arrow cursor moves down the list",
		int(multi["cursor"]) == 1)
	Terminal.move(multi, -2)
	check("cursor wraps to the bottom",
		int(multi["cursor"]) == 2)
	# Typing filters; mock keyboard feeds type_char.
	for ch in "SERP":
		Terminal.type_char(multi, ch)
	check("typing filters the DOS list",
		Terminal.visible_entries(multi).size() == 1
		and Terminal.selected(multi)["id"]
			== "serpent_trail")
	check("typed text rides after C:\\>",
		"C:\\>SERP" in "\n".join(
			Terminal.render(multi, 5.0)))
	Terminal.backspace(multi)
	check("backspace untypes",
		str(multi["typed"]) == "SER")
	# Empty shelf reads honest DOS.
	var empty := Terminal.new_state([], false)
	var out := Terminal.activate(empty)
	check("empty list refuses honestly",
		out["action"] == "message"
		and "NO CARTRIDGES" in str(out["message"])
		and "NO CARTRIDGES FOUND" in "\n".join(
			Terminal.render(empty, 5.0)))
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

func _pc_scene() -> Node:
	var host := Node3D.new()
	root.add_child(host)
	var scene = load("res://game/farm_pc.tscn").instantiate()
	host.add_child(scene)
	return scene

func _farm_pc_chain() -> void:
	var scene = _pc_scene()
	scene.setup(null, [], true, true)
	check("demo builds interior + interactable",
		scene.get_node_or_null("HutInterior") != null
		and scene.get_node_or_null("PcInteractable") != null)
	var interactable = scene.get_node("PcInteractable")
	check("interactable prompt and range set",
		interactable.prompt == "Use PC"
		and interactable.range > 0.0)
	check("starts in farm mode no floating prompt",
		scene.mode == "farm"
		and scene.get_node_or_null("PcPrompt") == null
		and scene.get_node_or_null("PcRing") == null)
	interactable.interact(scene)
	check("interact opens DOS terminal",
		scene.mode == "terminal")
	var terminal = scene.get_node("PcOverlay/PcTerminal")
	check("terminal visible with entries",
		terminal.visible
		and terminal.state["entries"].size() == 9,
		terminal.state["entries"].size())
	terminal._do("run")
	check("RUN boots loading screen first",
		scene.mode == "boot")
	scene.get_node("PcOverlay/CartridgeLoading").skip()
	scene.get_node("PcOverlay/CartridgeLoading").skip()
	check("boot finish launches Bubble Trappers",
		scene.mode == "game")
	var touch = scene.get_node("PcOverlay/ArcadeTouch")
	check("flagship Bubble scene up in game",
		scene.get_node("PcOverlay/BubbleFlagship").visible)
	check("full-screen backdrop up in game",
		scene.get_node("PcOverlay/PcBackdrop").visible)
	touch.hold("right", true)
	touch.hold("a", true)
	var frame: Dictionary = touch.frame()
	check("touch frame is canonical with edges",
		frame["dir"] == Vector2i.RIGHT
		and frame["a"] and frame["a_pressed"])
	touch.hold("right", false)
	touch.hold("a", false)
	var view := Vector2(1280, 720)
	var layout: Dictionary = touch.buttons(view)
	check("dpad left, select/start bottom middle, A/B right",
		layout["left"][0].x < view.x * 0.3
		and absf(layout["select"][0].x
			- view.x * 0.5) < view.x * 0.2
		and absf(layout["start"][0].x
			- view.x * 0.5) < view.x * 0.2
		and layout["select"][0].y > view.y * 0.7
		and layout["a"][0].x > view.x * 0.7
		and layout["b"][0].x > view.x * 0.7)
	touch.hold("start", true)
	var start_frame: Dictionary = touch.frame()
	check("start button feeds canonical frame",
		start_frame["start"] and start_frame["start_pressed"])
	touch.hold("start", false)
	scene.back()
	check("BACK returns game -> terminal",
		scene.mode == "terminal" and terminal.visible)
	scene.back()
	check("BACK returns terminal -> farm",
		scene.mode == "farm"
		and scene.get_node_or_null("PcPrompt") == null)
	scene.queue_free()
	_hidden_until_acquired()


func _hidden_until_acquired() -> void:
	var scene = _pc_scene()
	scene.setup(null, ["bubble_trappers"], false, false)
	check("PC hidden before acquisition",
		not scene.acquired
		and scene.get_node_or_null("PcPrompt") == null
		and not scene.get_node("PcInteractable").visible
		and not scene.get_node("PcInteractable") \
			.is_in_group("interactables"))
	scene.open_terminal()
	check("terminal unreachable before acquisition",
		scene.mode == "farm")
	scene.acquire()
	check("acquire reveals PC no floating prompt",
		scene.acquired
		and scene.get_node_or_null("PcPrompt") == null
		and scene.get_node("PcInteractable") \
			.is_in_group("interactables"))
	scene.open_terminal()
	var terminal = scene.get_node("PcOverlay/PcTerminal")
	check("DOS list shows only the owned cartridge",
		scene.mode == "terminal"
		and terminal.state["entries"].size() == 1
		and terminal.state["entries"][0]["id"] \
			== "bubble_trappers")
	terminal._press_key("B")
	terminal._press_key("U")
	check("mock keyboard types and filters",
		str(terminal.state["typed"]) == "BU"
		and Terminal.visible_entries(
			terminal.state).size() == 1)
	scene.queue_free()


func _click_reachable() -> void:
	var scene = _pc_scene()
	scene.setup(null, ["bubble_trappers"], false, true)
	var area = scene.get_node("PcClickArea")
	check("PC has a big click target, pickable",
		area != null and area.input_ray_pickable)
	check("no gold ring indicator at desk",
		scene.get_node_or_null("PcRing") == null)
	check("no floating prompt through roof",
		scene.get_node_or_null("PcPrompt") == null)
	var button = scene.get_node("PcOverlay/UsePcButton")
	check("Use PC button exists for touch",
		button != null and button.text == "Use PC")
	button.pressed.emit()
	check("Use PC button actually opens terminal",
		scene.mode == "terminal")
	scene.queue_free()

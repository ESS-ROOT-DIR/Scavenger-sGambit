extends SceneTree
## Bubble Trappers pins: trap/pop/chain/escape, co-op downed
## and revive, AI partner, determinism, snapshot, hostile
## frames, runner scene step.
## Run: godot --headless -s tests/test_bubble_trappers.gd

const Bubble := preload("res://game/bubble_trappers.gd")
const Session := preload("res://game/arcade_session.gd")

var failures := 0
const DT := 1.0 / 60.0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func frame(dir := Vector2i.ZERO, a := false,
		b := false) -> Dictionary:
	return {"dir": dir, "a": a, "b": b,
		"a_pressed": a, "b_pressed": b}

func run(state: Dictionary, frames: Array,
		ticks: int) -> Array:
	var events: Array = []
	for i in ticks:
		var out := Bubble.tick(state, frames, DT)
		events.append_array(out["events"])
	return events

func _init() -> void:
	_descriptor()
	_trap_pop_chain()
	_escape_angry()
	_coop()
	_ai_partner()
	_determinism_snapshot()
	_runner()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _descriptor() -> void:
	check("descriptor passes session contract",
		Session.validate_descriptor(
			Bubble.descriptor()).is_empty())
	var solo := Bubble.new_game(7, "normal", 1, false)
	var coop := Bubble.new_game(7, "normal", 2, false)
	check("co-op scales enemy count +2",
		coop["enemies"].size() == solo["enemies"].size() + 2,
		[solo["enemies"].size(), coop["enemies"].size()])

func _trap_pop_chain() -> void:
	var state := Bubble.new_game(7, "normal", 1, false)
	# Stage: player left of an enemy on the floor, blow right.
	state["players"][0]["pos"] = Vector2(300, 588)
	state["players"][0]["facing"] = 1
	state["enemies"][0]["pos"] = Vector2(380, 588)
	state["enemies"][0]["state"] = "free"
	for i in range(1, state["enemies"].size()):
		state["enemies"][i]["pos"] = Vector2(80, 100)
	Bubble.tick(state, [frame(Vector2i.ZERO, true)], DT)
	check("blow creates a bubble",
		state["bubbles"].size() == 1)
	run(state, [frame()], 30)
	var trapped: Array = state["enemies"].filter(
		func(e: Dictionary) -> bool:
			return e["state"] == "trapped")
	check("bubble traps the enemy", trapped.size() == 1,
		state["enemies"].map(func(e: Dictionary) -> String:
			return e["state"]))
	# Walk into the trapped bubble to pop it.
	if not state["bubbles"].is_empty():
		state["players"][0]["pos"] = state["bubbles"][0]["pos"] + Vector2(33, 0)
	var events := run(state, [frame()], 2)
	var scored := events.filter(func(e: Dictionary) -> bool:
		return e.get("kind") == "score")
	check("pop scores and drops fruit",
		not scored.is_empty()
		and int(state["players"][0]["score"]) >= 100
		and state["fruits"].size() >= 1,
		[state["players"][0]["score"], state["fruits"].size()])
	# Chain: two trapped bubbles near each other pop together.
	var s2 := Bubble.new_game(7, "normal", 1, false)
	s2["bubbles"] = [
		{"pos": Vector2(300, 300), "vel": Vector2.ZERO,
			"phase": "float", "age": 0.0, "trapped": 0,
			"owner": 0},
		{"pos": Vector2(360, 300), "vel": Vector2.ZERO,
			"phase": "float", "age": 0.0, "trapped": 1,
			"owner": 0}]
	s2["enemies"][0]["state"] = "trapped"
	s2["enemies"][1]["state"] = "trapped"
	s2["players"][0]["pos"] = Vector2(300, 300)
	var ev2 := run(s2, [frame()], 2)
	var chain_score := 0
	for e in ev2:
		if e.get("kind") == "score":
			chain_score = maxi(chain_score,
				int(e.get("points", 0)))
	check("chain pop pays double",
		chain_score >= 200, chain_score)

func _escape_angry() -> void:
	var state := Bubble.new_game(7, "normal", 1, false)
	state["bubbles"] = [{"pos": Vector2(300, 200),
		"vel": Vector2.ZERO, "phase": "float",
		"age": Bubble.TRAP_ESCAPE - DT * 2.0,
		"trapped": 0, "owner": 0}]
	state["enemies"][0]["state"] = "trapped"
	state["players"][0]["pos"] = Vector2(100, 588)
	run(state, [frame()], 5)
	check("un-popped enemy escapes angry",
		state["enemies"][0]["state"] == "free"
		and state["enemies"][0]["mode"] == "angry")

func _coop() -> void:
	var state := Bubble.new_game(7, "normal", 2, false)
	# Enemy touches P1 while P2 alive: downed, not dead.
	state["players"][0]["pos"] = Vector2(300, 588)
	state["players"][0]["invuln"] = 0.0
	state["enemies"][0]["pos"] = Vector2(305, 588)
	run(state, [frame(), frame()], 2)
	check("co-op hit downs instead of killing",
		state["players"][0]["state"] == "downed"
		and int(state["players"][0]["lives"]) == 3)
	# Partner touches the rescue bubble: revive.
	state["players"][1]["pos"] = state["players"][0]["pos"]
	state["enemies"][0]["pos"] = Vector2(80, 100)
	run(state, [frame(), frame()], 2)
	check("partner touch revives",
		state["players"][0]["state"] == "alive")
	# Downed timer expires: life lost, respawn.
	state["players"][0]["state"] = "downed"
	state["players"][0]["downed_left"] = DT
	state["players"][1]["pos"] = Vector2(700, 588)
	var events := run(state, [frame(), frame()], 3)
	check("revive timer expiry costs a life",
		int(state["players"][0]["lives"]) == 2
		and events.any(func(e: Dictionary) -> bool:
			return e.get("kind") == "life_lost"))
	# Solo hit costs a life directly.
	var solo := Bubble.new_game(7, "normal", 1, false)
	solo["players"][0]["pos"] = Vector2(300, 588)
	solo["players"][0]["invuln"] = 0.0
	solo["enemies"][0]["pos"] = Vector2(305, 588)
	run(solo, [frame()], 2)
	check("solo hit costs a life",
		int(solo["players"][0]["lives"]) == 2)

func _ai_partner() -> void:
	var state := Bubble.new_game(11, "normal", 1, true)
	check("AI partner joins as player 2",
		state["players"].size() == 2
		and state["players"][1]["ai"])
	var start_x: float = state["players"][1]["pos"].x
	run(state, [frame()], 240)
	var moved := absf(state["players"][1]["pos"].x - start_x) > 20.0
	check("AI partner actually plays (moves/hunts)",
		moved or state["bubbles"].size() > 0
		or int(state["players"][1]["score"]) > 0,
		state["players"][1]["pos"])

func _determinism_snapshot() -> void:
	var a := Bubble.new_game(99, "normal", 2, false)
	var b := Bubble.new_game(99, "normal", 2, false)
	var frames := [frame(Vector2i.RIGHT, true),
		frame(Vector2i.LEFT)]
	for i in 300:
		Bubble.tick(a, frames, DT)
		Bubble.tick(b, frames, DT)
	check("same seed + frames = same snapshot",
		JSON.stringify(Bubble.snapshot(a))
			== JSON.stringify(Bubble.snapshot(b)))
	var parsed: Variant = JSON.parse_string(
		JSON.stringify(Bubble.snapshot(a)))
	check("snapshot is JSON-safe for net broadcast",
		parsed is Dictionary
		and parsed["players"].size() == 2)
	var hostile := Bubble.sanitize_frame(
		{"dir": [40, -99], "a": "yes", "a_pressed": true})
	check("hostile client frame clamped",
		hostile["dir"] == Vector2i(1, -1)
		and hostile["a"] == false
		and hostile["a_pressed"] == true)
	check("garbage frame reads neutral",
		Bubble.sanitize_frame("junk")["dir"] == Vector2i.ZERO)

func _runner() -> void:
	var scene = load("res://game/arcade_runner.tscn") \
		.instantiate()
	root.add_child(scene)
	scene.start("bubble_trappers", 2, false, 42)
	var applied: Array = []
	for i in 120:
		applied.append_array(scene.step(
			[frame(Vector2i.RIGHT, i == 10), frame()], DT))
	var pres: Dictionary = scene.presentation()
	check("runner steps sim and presents draw list",
		pres["draw"].size() > 5
		and pres["scores"].size() == 2, pres["draw"].size())
	scene.start("serpent_trail", 1, false, 42)
	for i in 60:
		scene.step([frame(Vector2i.DOWN)], DT)
	check("runner swaps cartridges",
		scene.presentation()["draw"].size() > 3)
	scene.queue_free()

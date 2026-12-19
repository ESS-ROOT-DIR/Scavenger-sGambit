extends SceneTree
## Transition orchestration pin (modular extraction,
## 2026-12-18): queue, countdown, budget drivers, freeze,
## and reveal gate moved from main.gd into the
## transition_toolkit addon, no behavior change. Fake
## step hooks in, exact sequencing out. Chunked-build
## identity stays pinned in test_transition_chunking.gd.
const Kit := preload(
	"res://addons/transition_toolkit/transition_toolkit.gd")

var failures := 0

class FakeBrain:
	extends RefCounted
	var enabled := true

class FakeBody:
	extends CharacterBody3D
	var brain := FakeBrain.new()

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Begin state: armed, full countdown, queue in order,
	# fresh queue each call.
	var begun := Kit.begin(2)
	check("begin state exact",
		int(begun["stage"]) == 0
		and float(begun["left"]) == 5.0
		and int(begun["pending_act"]) == 2
		and begun["queue"] == ["setup", "terrain",
			"structures", "resources", "spires", "actors",
			"textures", "cleanup"], begun)
	begun["queue"].pop_front()
	check("begin queue fresh each call",
		Kit.begin(0)["queue"].size() == 8)
	check("countdown text holds at one",
		Kit.countdown_text(5.0) == "5"
		and Kit.countdown_text(4.2) == "5"
		and Kit.countdown_text(1.0) == "1"
		and Kit.countdown_text(0.0) == "1"
		and Kit.countdown_text(-3.0) == "1")

	# Budgeted driver: at least one step, stops at done,
	# stops when budget spent, invalid step cannot wedge.
	var calls := [0]
	var done_at_three := func() -> bool:
		calls[0] += 1
		return calls[0] >= 3
	check("budgeted runs to done",
		Kit.budgeted(done_at_three) and calls[0] == 3, calls)
	calls[0] = 0
	var never := func() -> bool:
		calls[0] += 1
		return false
	check("budgeted stops at budget after one step",
		not Kit.budgeted(never, 0) and calls[0] == 1, calls)
	check("budgeted invalid step inert",
		Kit.budgeted(Callable()))
	calls[0] = 0
	check("terrain budgeted slices to done",
		Kit.terrain_budgeted(done_at_three) and calls[0] == 3,
		calls)
	check("terrain budgeted invalid step inert",
		Kit.terrain_budgeted(Callable()))

	# Freeze: velocity, layers, process, brain all off.
	var body := FakeBody.new()
	get_root().add_child(body)
	body.velocity = Vector3(1, 2, 3)
	body.collision_layer = 4
	body.collision_mask = 1
	Kit.freeze_bodies([body])
	check("freeze body exact",
		body.velocity == Vector3.ZERO
		and body.collision_layer == 0
		and body.collision_mask == 0
		and body.process_mode == Node.PROCESS_MODE_DISABLED
		and not body.brain.enabled)
	body.free()

	# Tick: idle stage owns nothing.
	var state := {"stage": -1, "left": 5.0, "queue": [],
		"pending_act": 0}
	check("idle tick not owned",
		not Kit.tick(0.04, state, {})
		and float(state["left"]) == 5.0)

	# Tick sequencing: countdown clamped per tick, one
	# step per tick, unfinished step holds the queue,
	# on_tick sees the clamped left, reveal only when
	# countdown and queue both end.
	var log: Array = []
	var setup_calls := [0]
	var hooks := {
		"setup": func() -> bool:
			setup_calls[0] += 1
			log.append("setup")
			return setup_calls[0] >= 2,
		"terrain": func() -> bool:
			log.append("terrain")
			return true,
		"on_tick": func(left: float) -> void:
			log.append("tick %.4f" % left),
		"on_reveal": func() -> void: log.append("reveal"),
	}
	state = Kit.begin(1)
	state["queue"] = ["setup", "terrain"]
	check("tick owned countdown clamped",
		Kit.tick(1.0, state, hooks)
		and absf(float(state["left"]) - (5.0 - 1.0 / 30.0)) < 0.0001
		and state["queue"] == ["setup", "terrain"], [state, log])
	Kit.tick(0.04, state, hooks)
	check("step done pops next step waits a tick",
		state["queue"] == ["terrain"] and log == ["setup",
			"tick %.4f" % (5.0 - 1.0 / 30.0), "setup",
			"tick %.4f" % (5.0 - 2.0 / 30.0)], log)
	state["left"] = 0.01
	Kit.tick(0.04, state, hooks)
	check("reveal gate queue empty countdown done",
		int(state["stage"]) == -1
		and log[-2] == "tick %.4f" % (0.01 - 1.0 / 30.0)
		and log[-1] == "reveal", log)

	# Long build holds reveal past countdown zero.
	state = Kit.begin(1)
	state["queue"] = ["setup"]
	state["left"] = 0.0
	setup_calls[0] = 0
	log.clear()
	Kit.tick(0.04, state, hooks)
	check("long build holds reveal",
		int(state["stage"]) == 0 and not ("reveal" in log), log)

	# Missing step hook pops instead of wedging; missing
	# on_tick/on_reveal still completes the gate.
	state = Kit.begin(1)
	state["queue"] = ["setup", "cleanup"]
	state["left"] = 0.0
	Kit.tick(0.04, state, {})
	check("missing hook pops queue cannot wedge",
		state["queue"] == ["cleanup"]
		and int(state["stage"]) == 0, state)
	Kit.tick(0.04, state, {})
	check("missing hooks gate still completes",
		state["queue"].is_empty()
		and int(state["stage"]) == -1, state)

	# Isolation and main dispatch only.
	var kit_src := FileAccess.get_file_as_string(
		"res://addons/transition_toolkit/transition_toolkit.gd")
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("toolkit isolated main dispatch only",
		kit_src.find("res://game") == -1
		and main_src.find("TransitionToolkit.tick") != -1
		and main_src.find("TransitionToolkit.begin") != -1
		and main_src.find("minf(delta, 1.0 / 30.0)") == -1
		and main_src.find("body.process_mode") == -1)
	print("failures: ", failures)
	quit(1 if failures else 0)

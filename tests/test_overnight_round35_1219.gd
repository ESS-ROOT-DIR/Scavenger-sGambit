extends SceneTree
## Round thirty-five (Micheal 2026-12-20 04:49):
## same friendship cap and hearts for every rival,
## hub Classes popup framed on phone aspects, and
## earned relics are kept, period.
const RivalState := preload("res://game/rival_state.gd")
const RivalCard := preload("res://game/rival_card.gd")
var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)

func _init() -> void:
	root.size = Vector2i(1280, 720)
	for kind in ["friendly", "neutral", "enemy", "nemesis"]:
		var e := RivalState.fresh(kind, 1)
		check("cap 1000 " + kind,
			RivalState.cap_of(e) == 1000, RivalState.cap_of(e))
		var card := RivalCard.build(
			{"name": "Iris", "title": "", "archetype": "shield"},
			e, {})
		check("ten hearts " + kind,
			int(card["max_hearts"]) == 10
			and int(card["friendship_cap"]) == 1000, card)
	var betrayed := RivalState.fresh("friendly", 1)
	betrayed["friendship"] = 900
	RivalState.betray(betrayed)
	check("betrayal step only cap stays",
		str(betrayed["disposition"]) == "neutral"
		and RivalState.cap_of(betrayed) == 1000
		and int(betrayed["friendship"]) == 900, betrayed)
	var enemy := RivalState.fresh("enemy", 1)
	RivalState.add_friendship(enemy, 100)
	check("enemy flips neutral at 100 control",
		str(enemy["disposition"]) == "neutral", enemy)
	var nem := RivalState.fresh("nemesis", 1)
	check("nemesis gifts refused control",
		RivalState.add_friendship(nem, 500) == 0
		and int(nem["friendship"]) == 0, nem)
	var card_text := "\n".join(RivalCard.lines(RivalCard.build(
		{"name": "Iris", "title": "", "archetype": "shield"},
		RivalState.fresh("enemy", 1), {})))
	check("card plain hearts x of 10",
		card_text.find("0/10") >= 0
		and card_text.find("0/1000") >= 0, card_text)

	# Hub Classes popup framed at phone aspects.
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 20:
		await process_frame
	for size in [Vector2i(1280, 720), Vector2i(2400, 1080),
			Vector2i(1920, 1080), Vector2i(1600, 720)]:
		root.size = size
		for i in 5:
			await process_frame
		if hub._classes_panel == null \
				or not hub._classes_panel.visible:
			hub._toggle_classes()
		hub._fit_classes_panel()
		hub._refresh_classes()
		for i in 5:
			await process_frame
		var rect: Rect2 = hub._classes_panel.get_global_rect()
		check("classes framed %dx%d" % [size.x, size.y],
			rect.position.x >= 0.0 and rect.position.y >= 0.0
			and rect.end.x <= float(size.x)
			and rect.end.y <= float(size.y), rect)
	hub.queue_free()
	await process_frame

	# Earned relic kept through death and new run.
	root.size = Vector2i(1280, 720)
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._meta.class_relics = {}
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.kept_relics_by_class = {}
	main._start_run("shield")
	finish_transition(main)
	var blood: Resource = main._relics_by_id()["blood_pact"]
	check("earn relic act one", main._grant_relic(blood))
	main._end_run(false)
	check("death keeps earned relic",
		"blood_pact" in main._run_relics
		and "blood_pact" in main._meta.relics_for_class("shield"),
		[main._run_relics, main._meta.class_relics])
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	check("act one clean earned waits",
		main._owned_relic_ids().is_empty(), main._owned_relic_ids())
	main._advance_act()
	check("earned joins act two new run",
		"blood_pact" in main._owned_relic_ids(),
		main._owned_relic_ids())
	var feather: Resource = main._relics_by_id()["feather_step"]
	main.act = 2
	check("earn relic act three", main._grant_relic(feather))
	main._end_run(false)
	check("incomplete keeps act three relic",
		"feather_step" in main._meta.relics_for_class("shield")
		and "blood_pact" in main._meta.relics_for_class("shield"),
		main._meta.class_relics)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

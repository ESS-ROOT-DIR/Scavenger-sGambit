extends SceneTree
## Classes page lifetime stats + home buttons (Micheal
## 2026-12-18, economy 2026-12-19): damage/healing/kills/
## deaths and gold/shards/premium earned per class, relic
## equipped, Play/Classes boxes same size/height top-right
## (Farm lives in its live hub panel). Cards hidden until
## owned.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	# Pure state: clean drops junk, record accumulates.
	var ClassStats = load("res://game/class_stats.gd")
	var state: Dictionary = ClassStats.clean({
		"monk": {"damage": 10, "kills": -3, "junk": 9},
		"bogus": {"damage": 5}})
	check("clean keeps known, clamps negative",
		int(state["monk"]["damage"]) == 10
		and int(state["monk"]["kills"]) == 0
		and not state.has("bogus"))
	ClassStats.record(state, "monk", "damage", 7.4)
	ClassStats.record(state, "monk", "deaths", 1)
	check("record accumulates rounded",
		int(state["monk"]["damage"]) == 17
		and int(state["monk"]["deaths"]) == 1)

	# Live recording at scoreboard points.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.class_stats = {}
	main._reset_run(false)
	main._start_run("monk")
	finish_transition(main)
	var foe: Node3D = main._rivals[0]
	main._score_damage(25.0, {"from": main._player}, foe)
	main._player_health.health = 10.0
	main._health = 10.0
	main._heal_player(30.0)
	main._record_rival_kill(foe)
	var row: Dictionary = main._meta.class_stats["monk"]
	check("live damage/healing/kills recorded",
		int(row["damage"]) == 25 and int(row["healing"]) == 30
		and int(row["kills"]) == 1, row)
	main._on_player_died()
	main._on_player_died()
	check("death recorded once",
		int(main._meta.class_stats["monk"]["deaths"]) == 1,
		main._meta.class_stats["monk"])
	# Persistence roundtrip + wipe clears.
	main._meta.save_meta()
	var Meta = load("res://game/meta.gd")
	var back = Meta.new()
	back.load_meta()
	check("lifetime persists save/load",
		int(back.class_stats["monk"]["damage"]) == 25
		and int(back.class_stats["monk"]["deaths"]) == 1,
		back.class_stats)
	back.wipe(0, false)
	check("new game wipe clears lifetime", back.class_stats.is_empty())

	# Hub: Play/Classes boxes same size/height top-right,
	# Classes page cards with stats + relic equipped.
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 12:
		await process_frame
	var box: VBoxContainer = hub.get_node("HubPrimaryButtons")
	var primaries: Array = []
	for child in box.get_children():
		if child is Button and child.text in [
				"Play", "Classes"]:
			primaries.append(child)
	check("two primary home boxes", primaries.size() == 2,
		primaries.size())
	var same := primaries.size() == 2
	for b in primaries:
		same = same and b.custom_minimum_size == Vector2(250, 56)
	check("primary boxes same size/height", same)
	check("primary buttons top-right anchored",
		box.anchor_left == 1.0 and box.anchor_top == 0.0
		and box.anchor_right == 1.0 and box.offset_top == 20.0
		and box.offset_right == 0.0)
	hub._meta.class_stats = {"monk": {"damage": 100,
		"damage_taken": 55, "healing": 40, "kills": 9,
		"deaths": 2, "runs": 6, "victories": 1,
		"acts_cleared": 14, "gold_earned": 900,
		"shards_earned": 77, "premium_earned": 5}}
	hub._meta.kept_relics_by_class = {
		"monk": {"id": "feather_step", "level": 3}}
	# Unowned classes have no card at all, stats or not:
	# only the free Atlas / Artemis show on a fresh save.
	hub._meta.unlocks = []
	hub._toggle_classes()
	for i in 6:
		await process_frame
	var fresh: Array = []
	for node in hub.find_children("ClassCard_*", "PanelContainer",
			true, false):
		fresh.append(str(node.name))
	check("cards hidden until owned",
		fresh.size() == 2 and "ClassCard_shield" in fresh
		and "ClassCard_archer" in fresh
		and "ClassCard_monk" not in fresh, fresh)
	# Owning Wukong reveals his card on refresh.
	hub._meta.unlocks = ["class_monk"]
	hub._toggle_classes()
	hub._toggle_classes()
	for i in 6:
		await process_frame
	var cards := 0
	var monk_lines: Array = []
	for node in hub.find_children("ClassCard_*", "PanelContainer",
			true, false):
		cards += 1
		if node.name == "ClassCard_monk":
			for l in node.find_children("*", "Label", true, false):
				monk_lines.append(l.text)
	check("owned cards only after unlock", cards == 3, cards)
	# Exact card lines as displayed, economy included.
	check("monk card lifetime + relic equipped",
		"Damage 100   Taken 55" in monk_lines
		and "Healing 40   Kills 9   Deaths 2" in monk_lines
		and "Runs 6   Victories 1   Acts 14" in monk_lines
		and "Gold 900   Shards 77   Premium 5" in monk_lines
		and "Relic: Feather Step Lv3" in monk_lines, monk_lines)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

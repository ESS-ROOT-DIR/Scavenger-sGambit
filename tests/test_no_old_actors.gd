extends SceneTree
## Roster counts 3/5/7/9 one class each, no old actors/skins,
## mithril rock-sized, Act1 gold cut.
const Roster := preload("res://game/rival_roster.gd")
const Loops := preload("res://game/match_loops.gd")
var _pass := 0
var _fail := 0
func check(name: String, ok: bool) -> void:
	if ok: _pass += 1
	else: _fail += 1; print("FAIL ", name)

func _init() -> void:
	for d in 4:
		var arch := Roster.archetypes_for(d)
		var uniq := {}
		for a in arch: uniq[a] = true
		check("difficulty %d count %d one each" % [d, [3, 5, 7, 9][d]],
			arch.size() == [3, 5, 7, 9][d] and uniq.size() == arch.size())
	check("normal is atlas artemis zephyr only",
		Roster.titles_for(0) == ["Atlas", "Artemis", "Zephyr"])
	for path in ["res://game/rival.gd", "res://game/player.gd"]:
		var src := FileAccess.get_file_as_string(path)
		check(path + " no primitive skin", not src.contains("BodySkin"))
		check(path + " no pantheon attach", not src.contains("Pantheon.attach"))
	var main_src := FileAccess.get_file_as_string("res://game/main.gd")
	check("no raider actors spawn", not main_src.contains('"raider_'))
	check("mithril tier scale rock-sized",
		main_src.contains("1.12 if tier >= 3") and not main_src.contains("2.2 if tier >= 3"))
	check("act1 gold gated, bands after", Loops.gold_chance(0) == 0.0
		and Loops.gold_chance(1) == 0.005 and Loops.gold_chance(3) == 0.02)
	# Live: Normal match rivals are exactly the three, creator bodies.
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._reset_run(false)
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	check("live normal 3 rivals", main._rivals.size() == 3)
	var creator := 0
	for rival in main._rivals:
		if rival._visual.get_node_or_null("Character") != null:
			creator += 1
	check("live rivals creator bodies", creator == 3)
	var raiders := 0
	for c in main._creatures:
		if str(c.kind).begins_with("raider"): raiders += 1
	check("live no raiders", raiders == 0)
	print("NO OLD ACTORS ", _pass, " PASS / ", _fail, " FAIL")
	quit(1 if _fail > 0 else 0)

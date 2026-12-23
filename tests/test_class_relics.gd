extends SceneTree
## Class relics: earn Atlas, switch Artemis none, switch back active.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	# Legacy migration: shared save assigns to last-played class, no loss.
	var MetaScript := load("res://game/meta.gd")
	var meta: RefCounted = MetaScript.new()
	meta.apply_parsed({"last_class": "shield", "drafted_relics": ["blood_pact", "feather_step"], "kept_relic": {"id": "dash_nova", "upgraded": true}}, 12345)
	check("legacy migrate Atlas archive one kept", meta.relics_for_class("shield").size() == 3 and str(meta.kept_relic_for("shield")["id"]) == "dash_nova", meta.class_relics)
	check("legacy union preserved", meta.all_relic_ids().size() == 3 and meta.to_dict()["class_relics"]["shield"].size() == 3, meta.to_dict()["class_relics"])
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._meta.class_relics = {}
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.kept_relics_by_class = {}
	main._meta.relic_mastery = {}
	main._meta.vault_relics = []
	main._start_run("shield")
	finish_transition(main)
	var blood: Resource = main._relics_by_id()["blood_pact"]
	check("earn Atlas relic", main._grant_relic(blood) and main._skill_tree.is_unlocked("blood_pact") and main._effect("blood_pact") == 1.0)
	check("Atlas bag shows run relic", main._owned_relic_titles() == ["Blood Pact"] and "Blood Pact" in main._owned_relic_lines()[0], main._owned_relic_lines())
	main._reset_run(false)
	main._start_run("archer")
	finish_transition(main)
	check("Artemis none inactive", main._owned_relic_ids().is_empty() and main._owned_relic_lines().is_empty() and not main._skill_tree.is_unlocked("blood_pact") and main._effect("blood_pact") == 0.0, [main._owned_relic_ids(), main._effect("blood_pact")])
	check("earned relic saved class owned", main._owned_relic_ids("shield") == ["blood_pact"], main._meta.class_relics)
	check("Artemis can earn same relic own run", main._grant_relic(blood) and main._owned_relic_ids() == ["blood_pact"] and main._skill_tree.is_unlocked("blood_pact"))
	check("draw unique within Artemis", main._draw_relic().id != "blood_pact")
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	check("switch back Atlas earned waits act two", main._owned_relic_ids().is_empty() and not main._skill_tree.is_unlocked("blood_pact"))
	# Rival archetype collections are independent and unique within class.
	main._rival_relics = [["blood_pact"], ["blood_pact"], []]
	main._advance_act()
	check("rival class collections unique own", main._rival_relics[0].count("blood_pact") == 1 and main._rival_relics[1].count("blood_pact") == 1 and main._rival_relics[0].size() == 2 and main._rival_relics[1].size() == 2, main._rival_relics)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

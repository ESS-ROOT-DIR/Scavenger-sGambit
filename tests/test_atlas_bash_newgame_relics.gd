extends SceneTree
## Micheal: Atlas shield bash stun gone, restore dash bash;
## stomp only on heroic leap landing, distinct. New Game
## didn't remove relics: wipe clears every class collection.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	# New Game wipe: every class collection, legacy union, kept.
	var MetaScript := load("res://game/meta.gd")
	var meta: RefCounted = MetaScript.new()
	meta.class_relics = {"shield": ["blood_pact"], "archer": ["feather_step", "dash_nova"], "phantom": ["glass_cannon"]}
	meta.drafted_relics = ["blood_pact", "feather_step", "dash_nova", "glass_cannon"]
	meta.kept_relic = {"id": "blood_pact", "upgraded": true}
	meta.wipe(0, false)
	check("wipe clears all class relics", meta.class_relics.is_empty() and meta.relics_for_class("shield").is_empty() and meta.relics_for_class("archer").is_empty() and meta.relics_for_class("phantom").is_empty(), meta.class_relics)
	check("wipe clears legacy and kept relics", meta.drafted_relics.is_empty() and meta.kept_relic.is_empty() and meta.all_relic_ids().is_empty())
	check("wipe save dict relics empty", meta.to_dict()["class_relics"].is_empty() and meta.to_dict()["drafted_relics"].is_empty() and meta.to_dict()["kept_relic"].is_empty() and meta.to_dict()["kept_relics_by_class"].is_empty())
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._meta.class_relics = {"shield": ["blood_pact"], "archer": ["feather_step"]}
	main._meta.drafted_relics = ["blood_pact", "feather_step"]
	main._meta.kept_relic = {"id": "blood_pact", "upgraded": true}
	main._start_run("shield")
	finish_transition(main)
	check("relic active before new game", main._skill_tree.is_unlocked("blood_pact") and main._effect("blood_pact") == 1.25)
	main._meta.wipe(0, false)
	main._rival_relics = [[], [], [], [], [], [], []]
	main._restore_owned_relics()
	main._recompute_stats(false)
	check("new game relic inactive live", main._owned_relic_ids().is_empty() and main._owned_relic_ids("archer").is_empty() and not main._skill_tree.is_unlocked("blood_pact") and main._effect("blood_pact") == 0.0, [main._meta.class_relics, main._effect("blood_pact")])
	# Atlas dash shield bash stuns; far foe untouched control.
	main._level = 3
	main._player._dash_cooldown = 0.0
	var foe = main._rivals[0]
	# Bash/stomp spare a friendly rival by law; disposition
	# rolls with world seed, so pin enemy.
	main._rival_entry(foe.rival_name)["disposition"] = "enemy"
	foe.alive = true
	foe.health = 200.0
	foe.health_node.health = 200.0
	foe.set_meta("stun_left", 0.0)
	if foe.brain: foe.brain.enabled = true
	foe.global_position = main._player.global_position + Vector3(2, 0, 0)
	var far = main._rivals[1]
	far.alive = true
	far.set_meta("stun_left", 0.0)
	far.global_position = main._player.global_position + Vector3(30, 0, 0)
	var hp_before: float = foe.health_node.health
	main._on_dash()
	await create_timer(0.35).timeout
	check("dash shield bash damages", foe.health_node.health < hp_before, [hp_before, foe.health_node.health])
	check("dash shield bash stuns 1s", float(foe.get_meta("stun_left", 0.0)) > 0.5 and foe.brain != null and not foe.brain.enabled, foe.get_meta("stun_left", 0.0))
	check("bash far foe not stunned", float(far.get_meta("stun_left", 0.0)) == 0.0)
	# Stomp distinct: plain landing no stomp, leap landing stomps.
	foe.global_position = main._player.global_position + Vector3(2, 0, 0)
	foe.set_meta("stun_left", 0.0)
	if foe.brain: foe.brain.enabled = true
	main._leap_was_active = false
	main._fall_peak = main._player.global_position.y + 1.0
	main._process(0.016)
	check("plain landing no stomp", float(foe.get_meta("stun_left", 0.0)) == 0.0, foe.get_meta("stun_left", 0.0))
	# Stun gate freedom window from the bash would eat
	# the leap stun; stage it expired.
	foe.set_meta("stun_icd_left", 0.0)
	main._leap_was_active = true
	main._fall_peak = main._player.global_position.y + 1.0
	main._process(0.016)
	check("leap landing stomp stuns", float(foe.get_meta("stun_left", 0.0)) > 0.5, foe.get_meta("stun_left", 0.0))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

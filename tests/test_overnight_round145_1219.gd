extends SceneTree
## Round one hundred forty-five (Micheal
## 2026-12-23 07:41 EST): after the Wisp/Orby
## beam fix he is not sure he is getting the
## Wisp heal or stacking bubble. Law: Wisp
## always mends on CD 10, heal 5% max HP no
## overheal, bubble adds 10% max HP stacking
## to a 20% cap in its own pool, never shoots.
## Audit: full HP, damaged, repeated mends,
## bubble soak and refill, act start, stealth
## companion state, rival parity, feedback.

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.01

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	var hp: Node = main._player_health
	var max_hp: float = main._max_health
	var ten := max_hp * 0.10
	var twenty := max_hp * 0.20
	var five := max_hp * 0.05

	# Full HP: heal cannot overheal, first mend
	# adds one 10% stack, not the whole cap.
	hp.health = max_hp
	hp.reset_bubbles_act_clean()
	main.set_meta("sprite_next", 0.0)
	main._popups.clear()
	main._tick_sprite_mend("sprite")
	check("full hp mend no overheal",
		near(hp.health, max_hp), hp.health)
	check("first mend adds 10pct stack",
		near(hp.bubble_pool("wisp"), ten),
		[hp.bubble_pool("wisp"), ten])
	# Feedback: a green number-only popup names
	# what landed, no words, no icon.
	var popup_text := ""
	for e in main._popups:
		if float(e.get("left", 0.0)) > 0.0:
			popup_text = str(e["node"].text)
	check("mend feedback popup shows gain",
		popup_text.begins_with("+"),
		popup_text)

	# CD gate: an immediate second tick mends
	# nothing.
	main._tick_sprite_mend("sprite")
	check("mend cd10 gate holds",
		near(hp.bubble_pool("wisp"), ten),
		hp.bubble_pool("wisp"))

	# Damaged: heal exactly 5%, bubble stacks
	# to the 20% cap on the second mend.
	hp.health = max_hp - five * 3.0
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	check("damaged mend heals 5pct",
		near(hp.health, max_hp - five * 2.0),
		[hp.health, max_hp - five * 2.0])
	check("second mend stacks to 20pct cap",
		near(hp.bubble_pool("wisp"), twenty),
		[hp.bubble_pool("wisp"), twenty])

	# Third mend at cap: bubble never passes
	# 20%, heal still lands.
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	check("third mend holds 20pct cap",
		near(hp.bubble_pool("wisp"), twenty)
		and near(hp.health, max_hp - five),
		[hp.bubble_pool("wisp"), hp.health])

	# Bubble soak: a hostile hit eats the Wisp
	# pool, next mend refills one 10% stack
	# toward cap, never past it.
	var hp_before: float = hp.health
	hp.take_hit({"damage": ten * 1.5,
		"kind": "slash", "team": "rival",
		"from": null, "chain": true})
	check("hit soaks wisp bubble first",
		hp.bubble_pool("wisp") < twenty
		and hp.health <= hp_before,
		[hp.bubble_pool("wisp"), hp.health])
	var soaked: float = hp.bubble_pool("wisp")
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	check("mend refills one stack toward cap",
		near(hp.bubble_pool("wisp"),
			minf(twenty, soaked + ten)),
		[hp.bubble_pool("wisp"), soaked])

	# Act start clean: Wisp pool clears with
	# the other temporary pools, mend timer
	# resets, first mend of the act lands.
	main._clear_act_transients()
	check("act start clears wisp pool",
		near(hp.bubble_pool("wisp"), 0.0)
		and near(hp.health, hp.max_health),
		[hp.bubble_pool("wisp"), hp.health])
	main._tick_sprite_mend("sprite")
	check("act start first mend lands",
		near(hp.bubble_pool("wisp"), ten),
		hp.bubble_pool("wisp"))

	# Stealth companion state: mend is not
	# fire. A stealthed Lilith still mends;
	# only damage autos hold.
	main._class_id = "phantom"
	main._phantom_veil = 9999.0
	hp.health = max_hp - five * 2.0
	hp.reset_bubbles_act_clean()
	main.set_meta("sprite_next", 0.0)
	main._meta.companion_choice = "sprite"
	if not main._meta.has_unlock("companion"):
		main._meta.unlocks.append("companion")
	var wisp := Node3D.new()
	wisp.name = "Wisp"
	main.add_child(wisp)
	main._orbitals = [wisp]
	main._tick_player_autos(0.016)
	check("stealthed owner still mends",
		near(hp.health, max_hp - five)
		and near(hp.bubble_pool("wisp"), ten),
		[hp.health, hp.bubble_pool("wisp")])
	main._phantom_veil = 0.0
	main._class_id = "shield"

	# Rival parity: a Nightmare rival Wisp
	# heals 5% and stacks 10% toward 20%.
	main._meta.difficulty = 3
	var sprite_entry: Dictionary = {}
	for seed_try in 200:
		main.run_seed = seed_try * 7919
		main._sync_rival_companions()
		for entry in main._rival_companions:
			if str(entry["kind"]) == "sprite":
				sprite_entry = entry
				break
		if not sprite_entry.is_empty():
			break
	check("nightmare rival wisp exists",
		not sprite_entry.is_empty())
	if not sprite_entry.is_empty():
		var owner: Node3D = sprite_entry["owner"]
		owner.alive = true
		owner.visible = true
		var ohp: Node = owner.health_node
		var omax: float = ohp.max_health
		ohp.health = omax * 0.5
		ohp.reset_bubbles_act_clean()
		sprite_entry["next"] = 0.0
		main._tick_rival_companions(0.016)
		check("rival wisp heals 5pct stacks 10pct",
			near(ohp.health, omax * 0.55)
			and near(ohp.bubble_pool("wisp"),
				omax * 0.10),
			[ohp.health, ohp.bubble_pool("wisp"),
				omax])

	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)

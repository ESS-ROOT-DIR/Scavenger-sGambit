extends SceneTree
## Round one hundred twenty-one (Micheal 2026-12-22):
## "I think Hyperion stuns himself when he kills a
## rival." Pip guard was hp polling: prev_hp froze
## while the owner was dead or Pip was on ICD, and
## last_attacker never expired, so a later hp drop
## (DoT tick, recompute) stunned a stale killer.
## Guard is event-true now: a live owner taking a
## real hit stuns that hit's attacker; a killing
## blow stuns nobody, either side.
var failures := 0
var passes := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._meta.victories_by_difficulty = {"0": 1, "1": 1, "2": 1}
	main._meta.difficulty = 3
	main._reset_run(false)
	main._start_run("starfall")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._tick_rival_companions(0.016)
	for rival in main._rivals:
		rival.health_node.invulnerable = false
	main._player_health.invulnerable = false
	var sol: Node3D = null
	var owner: Node3D = null
	for rival in main._rivals:
		if str(rival.get_meta("archetype")) == "starfall":
			sol = rival
	for entry in main._rival_companions:
		if str(entry["kind"]) == "pet" \
				and entry["owner"] != sol:
			owner = entry["owner"]
			break
	check("nightmare pet owner and Sol present",
		sol != null and owner != null)
	if sol == null or owner == null:
		print("passes: ", passes, " failures: ", failures)
		quit(1)
		return
	# Stale killer: owner hp drops with no fresh hit
	# from Sol (DoT/recompute shape). Old polling
	# stunned Sol off the stale last_attacker.
	owner.health_node.health = owner.health_node.max_health
	owner.health_node.last_attacker = sol
	sol.set_meta("stun_left", 0.0)
	sol.set_meta("stun_icd_left", 0.0)
	owner.health_node.health -= 10.0
	main._tick_rival_companions(0.016)
	check("stale hp drop stuns nobody",
		float(sol.get_meta("stun_left", 0.0)) <= 0.0,
		sol.get_meta("stun_left", 0.0))
	# Non-lethal real hit: Pip guards, attacker stunned.
	owner.health_node.health = owner.health_node.max_health
	owner.health_node.shield = 0.0
	sol.set_meta("stun_left", 0.0)
	sol.set_meta("stun_icd_left", 0.0)
	owner.health_node.take_hit({"damage": 5.0,
		"kind": "blunt", "mode": "projectile",
		"team": sol.health_node.team, "from": sol})
	check("live owner hit stuns attacker",
		float(sol.get_meta("stun_left", 0.0)) > 0.0,
		sol.get_meta("stun_left", 0.0))
	# Killing blow: dead owner's Pip stuns nobody.
	# Wait out Pip ICD by rewinding entry clocks.
	for entry in main._rival_companions:
		entry["next"] = 0.0
	owner.health_node.health = 3.0
	owner.health_node.shield = 0.0
	sol.set_meta("stun_left", 0.0)
	sol.set_meta("stun_icd_left", 0.0)
	owner.health_node.take_hit({"damage": 50.0,
		"kind": "blunt", "mode": "projectile",
		"team": sol.health_node.team, "from": sol})
	main._tick_rival_companions(0.016)
	check("killing blow stuns nobody",
		not owner.alive
		and float(sol.get_meta("stun_left", 0.0)) <= 0.0,
		[owner.alive, sol.get_meta("stun_left", 0.0)])
	# Player side parity: Pip companion, killing blow
	# on the player stuns nobody; live hit guards.
	main._meta.unlocks.append("companion")
	main._meta.companion_choice = "pet"
	main._player_health.health = 3.0
	main._player_health.shield = 0.0
	main.set_meta("pet_next", 0.0)
	sol.set_meta("stun_left", 0.0)
	sol.set_meta("stun_icd_left", 0.0)
	main._player_health.take_hit({"damage": 50.0,
		"kind": "blunt", "mode": "projectile",
		"team": sol.health_node.team, "from": sol})
	check("player killing blow stuns nobody",
		main._player_health.health <= 0.0
		and float(sol.get_meta("stun_left", 0.0)) <= 0.0,
		[main._player_health.health,
			sol.get_meta("stun_left", 0.0)])
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)

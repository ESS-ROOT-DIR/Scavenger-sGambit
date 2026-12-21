extends SceneTree
## Round seventy-six (Micheal 2026-12-21 11:34 EST):
## "why is the spinning spectral blades shooting
## things?" Orbiting Blade Storm promises circle and
## shred nearby foes, nothing about shooting. The
## shot is Orby's; blades inherited it through the
## shared orbitals array. Blades never shoot, either
## side. Orby keeps his shot.
const Autos := preload(
	"res://addons/player_autos_toolkit/player_autos_toolkit.gd")
const Procs := preload(
	"res://addons/rival_relic_procs/rival_relic_procs.gd")

var failures := 0

class FakeHealth:
	extends RefCounted
	var team := "rival"
	var health := 100.0
	var hits: Array = []
	func grant_bubble(_amount: float, _source: String = "") -> void: pass
	func top_up_bubble(_cap: float, _source: String = "") -> void: pass
	func take_hit(hit: Dictionary) -> void:
		hits.append(hit)

class FakeBody:
	extends Node3D
	var alive := true
	var health := 100.0
	var kind := "rival"
	var health_node := FakeHealth.new()

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func body_at(x: float) -> FakeBody:
	var b := FakeBody.new()
	get_root().add_child(b)
	b.position = Vector3(x, 0.0, 0.0)
	return b

func state_for(companion: bool, kind: String) -> Dictionary:
	return {
		"orbitals": [], "pending_hits": [],
		"auto_timers": {}, "orbital_shot": 0.0,
		"orb_recoil": 0.0, "storm_timer": 3.0,
		"shake": 0.0, "companion": companion,
		"companion_kind": kind,
		"fan_unlocked": false, "started": true,
		"run_over": false, "class_id": "shield",
		"cam_yaw": 0.0, "max_health": 100.0,
		"player_health": FakeHealth.new(),
	}

func hooks_for(effects: Dictionary, foes: Array,
		log: Array, parent: Node3D) -> Dictionary:
	return {
		"effect": func(name: String) -> float:
			return float(effects.get(name, 0.0)),
		"behavior": func(_id: String) -> Dictionary:
			return {"extra_blades": 0, "proc_mult": 1.0,
				"radius_mult": 1.0, "heal_cap_mult": 1.0},
		"foe_candidates": func(_p: Node3D) -> Array:
			return foes,
		"stealthed": func() -> bool: return false,
		"set_suppress_relic_vfx": func(_v: bool) -> void: pass,
		"burst": func(_a: Vector3, _c: Color, _n: int,
				_s: float) -> void: pass,
		"ring": func(_a: Vector3, _c: Color,
				_r: float) -> void: pass,
		"play": func(name: String) -> void:
			log.append(["play", name]),
		"play_at": func(_n: String, _a: Vector3) -> void: pass,
		"heal_player": func(_a: float) -> void: pass,
		"parent": parent,
		"make_blade": func() -> Node3D: return Node3D.new(),
		"make_familiar": func() -> Node3D: return Node3D.new(),
		"orbit_speed": 3.2, "orbit_radius": 2.0,
		"orbit_height": 1.2,
	}

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var parent := Node3D.new()
	get_root().add_child(parent)
	var player := body_at(0.0)

	# Blades alone, foe in shot range, timer expired:
	# no shot, no tracer, no shoot sound.
	var foe := body_at(5.0)
	var log: Array = []
	var state := state_for(false, "orby")
	Autos.tick(player, state,
		hooks_for({"orbitals": 3.0}, [foe], log, parent), 0.1)
	check("blades alone never shoot",
		foe.health_node.hits.is_empty()
		and state["pending_hits"].is_empty()
		and ["play", "shoot"] not in log,
		[foe.health_node.hits, log])

	# Positive control: blades still shred on contact.
	var orbitals: Array = state["orbitals"]
	foe.position = orbitals[0].global_position
	Autos.tick(player, state,
		hooks_for({"orbitals": 3.0}, [foe], log, parent), 0.0)
	check("blades still shred contact 6",
		foe.health_node.hits.size() >= 1
		and foe.health_node.hits[0]["damage"] == 6.0
		and foe.health_node.hits[0]["mode"] == "melee",
		foe.health_node.hits)

	# Pip plus blades: Pip deals no damage, blades
	# do not shoot for him.
	var pip_foe := body_at(5.0)
	var pip_log: Array = []
	var pip_state := state_for(true, "pet")
	Autos.tick(player, pip_state,
		hooks_for({"orbitals": 3.0}, [pip_foe], pip_log,
			parent), 0.1)
	check("pip plus blades never shoot",
		pip_foe.health_node.hits.is_empty()
		and pip_state["pending_hits"].is_empty()
		and ["play", "shoot"] not in pip_log,
		[pip_foe.health_node.hits, pip_log])

	# Wisp plus blades: same.
	var wisp_foe := body_at(5.0)
	var wisp_state := state_for(true, "sprite")
	Autos.tick(player, wisp_state,
		hooks_for({"orbitals": 3.0}, [wisp_foe], [],
			parent), 0.1)
	check("wisp plus blades never shoot",
		wisp_foe.health_node.hits.is_empty()
		and wisp_state["pending_hits"].is_empty(),
		wisp_foe.health_node.hits)

	# Positive control: Orby shoots, blades or not.
	var orby_foe := body_at(5.0)
	var orby_log: Array = []
	var orby_state := state_for(true, "orby")
	Autos.tick(player, orby_state,
		hooks_for({"orbitals": 3.0}, [orby_foe], orby_log,
			parent), 0.1)
	check("orby plus blades shoots 9 pierce",
		orby_foe.health_node.hits.size() == 1
		and orby_foe.health_node.hits[0]["damage"] == 9.0
		and orby_foe.health_node.hits[0]["mode"] == "projectile"
		and orby_state["pending_hits"].size() == 1
		and ["play", "shoot"] in orby_log,
		[orby_foe.health_node.hits, orby_log])

	var solo_foe := body_at(5.0)
	var solo_state := state_for(true, "orby")
	Autos.tick(player, solo_state,
		hooks_for({}, [solo_foe], [], parent), 0.1)
	check("orby alone shoots 9 pierce",
		solo_foe.health_node.hits.size() == 1
		and solo_foe.health_node.hits[0]["damage"] == 9.0,
		solo_foe.health_node.hits)

	# Rival blades: contact only, never a shot, even
	# with the old shot timer long expired.
	var rival := body_at(0.0)
	rival.kind = ""
	var rival_foe := body_at(5.0)
	rival_foe.kind = ""
	var rival_hooks := {
		"foe_candidates": func(_r: Node3D) -> Array:
			return [rival_foe],
		"stealthed": func(_b: Node3D) -> bool: return false,
		"burst": func(_a: Vector3, _c: Color, _n: int,
				_s: float) -> void: pass,
		"ring": func(_a: Vector3, _c: Color,
				_r: float) -> void: pass,
		"parent": parent,
		"make_blade": func() -> Node3D: return Node3D.new(),
		"orbit_speed": 3.2, "orbit_radius": 2.0,
		"orbit_height": 1.2,
	}
	rival.set_meta("relic_orbital_shot", 0.0)
	Procs.tick_orbitals(rival, ["orbiting_blades"], 0.1,
		rival_hooks)
	check("rival blades never shoot",
		rival_foe.health_node.hits.is_empty(),
		rival_foe.health_node.hits)
	var blades: Array = rival.get_meta("relic_blades", [])
	rival_foe.position = blades[0].global_position
	Procs.tick_orbitals(rival, ["orbiting_blades"], 0.0,
		rival_hooks)
	check("rival blades still shred contact 6",
		rival_foe.health_node.hits.size() >= 1
		and rival_foe.health_node.hits[0]["damage"] == 6.0,
		rival_foe.health_node.hits)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

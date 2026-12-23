extends SceneTree
## Round one hundred forty-three (Micheal
## 2026-12-22 19:51 EST): "wisp is Orby
## shooting, but across the map (mine)."
## Wisp never shoots. The beam render anchored
## every tracer to orbitals[0], the player's
## own companion, so a rival Orby's shot drew
## its beam from Micheal's Wisp across the map
## to the rival's target. A tracer belongs to
## its shooter: the pending entry carries the
## source node and last source position, and
## the render reads those, never orbitals[0].
const Autos := preload(
	"res://addons/player_autos_toolkit/player_autos_toolkit.gd")

var failures := 0
var passes := 0

class FakeHealth:
	extends RefCounted
	var team := "rival"
	var health := 100.0
	var hits: Array = []
	func grant_bubble(_amount: float,
			_source: String = "") -> void: pass
	func top_up_bubble(_cap: float,
			_source: String = "") -> void: pass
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
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func body_at(x: float) -> FakeBody:
	var b := FakeBody.new()
	get_root().add_child(b)
	b.position = Vector3(x, 0.0, 0.0)
	return b

func state_for(kind: String) -> Dictionary:
	return {
		"orbitals": [], "pending_hits": [],
		"auto_timers": {}, "orbital_shot": 0.0,
		"orb_recoil": 0.0, "storm_timer": 3.0,
		"shake": 0.0, "companion": true,
		"companion_kind": kind,
		"fan_unlocked": false, "started": true,
		"run_over": false, "class_id": "shield",
		"cam_yaw": 0.0, "max_health": 100.0,
		"player_health": FakeHealth.new(),
	}

func hooks_for(foes: Array, parent: Node3D) -> Dictionary:
	return {
		"effect": func(_name: String) -> float:
			return 0.0,
		"behavior": func(_id: String) -> Dictionary:
			return {"extra_blades": 0,
				"proc_mult": 1.0, "radius_mult": 1.0,
				"heal_cap_mult": 1.0},
		"foe_candidates": func(_p: Node3D) -> Array:
			return foes,
		"stealthed": func() -> bool: return false,
		"set_suppress_relic_vfx":
			func(_v: bool) -> void: pass,
		"burst": func(_a: Vector3, _c: Color,
				_n: int, _s: float) -> void: pass,
		"ring": func(_a: Vector3, _c: Color,
				_r: float) -> void: pass,
		"play": func(_name: String) -> void: pass,
		"play_at": func(_n: String,
				_a: Vector3) -> void: pass,
		"heal_player": func(_a: float) -> void: pass,
		"parent": parent,
		"make_blade": func() -> Node3D:
			return Node3D.new(),
		"make_familiar": func() -> Node3D:
			return Node3D.new(),
		"orbit_speed": 3.2, "orbit_radius": 2.0,
		"orbit_height": 1.2,
	}

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var parent := Node3D.new()
	get_root().add_child(parent)
	var player := body_at(0.0)

	# Wisp beside a foe in Orby range, shot timer
	# expired: no hit, no tracer. Wisp mends only.
	var wisp_foe := body_at(5.0)
	var wisp_state := state_for("sprite")
	Autos.tick(player, wisp_state,
		hooks_for([wisp_foe], parent), 0.1)
	check("wisp never shoots",
		wisp_foe.health_node.hits.is_empty()
		and wisp_state["pending_hits"].is_empty(),
		[wisp_foe.health_node.hits,
			wisp_state["pending_hits"].size()])

	# Positive control: Orby shoots 9 pierce and
	# leaves exactly one tracer entry.
	var orby_foe := body_at(5.0)
	var orby_state := state_for("orby")
	Autos.tick(player, orby_state,
		hooks_for([orby_foe], parent), 0.1)
	check("orby still shoots 9 pierce",
		orby_foe.health_node.hits.size() == 1
		and orby_foe.health_node.hits[0]["damage"] == 9.0
		and orby_state["pending_hits"].size() == 1,
		[orby_foe.health_node.hits,
			orby_state["pending_hits"].size()])

	# The entry names its shooter, so the render
	# can anchor the beam there and nowhere else.
	var entry: Dictionary = \
		orby_state["pending_hits"][0] \
		if not orby_state["pending_hits"].is_empty() \
		else {}
	var familiar: Variant = \
		orby_state["orbitals"][0] \
		if not orby_state["orbitals"].is_empty() \
		else null
	check("orby tracer entry names its shooter",
		entry.get("from_node", null) != null
		and entry.get("from_node", null) == familiar,
		entry.keys())
	var from_pos: Vector3 = entry.get("from_pos",
		Vector3(999.0, 999.0, 999.0))
	var tracer_node: Variant = entry.get("tracer", null)
	check("orby tracer entry carries source position",
		tracer_node != null
		and from_pos.distance_to(
			tracer_node.global_position) < 0.01,
		from_pos)

	# Live render: rival Orby across the map, his
	# target beside him, Micheal's Wisp in
	# orbitals[0]. The beam must span shooter to
	# target, never Wisp to target.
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
	var base: Vector3 = main._player.global_position
	var wisp := Node3D.new()
	wisp.name = "Wisp"
	main.add_child(wisp)
	wisp.global_position = base + Vector3(0, 1.5, 0)
	main._orbitals = [wisp]
	var source := Node3D.new()
	source.name = "Orby"
	main.add_child(source)
	source.global_position = base + Vector3(40, 2, 0)
	var target := Node3D.new()
	main.add_child(target)
	target.global_position = base + Vector3(45, 0, 0)
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.035
	cyl.bottom_radius = 0.035
	cyl.height = 1.0
	beam.mesh = cyl
	main.add_child(beam)
	beam.global_position = source.global_position
	main._pending_hits = [{
		"left": 0.45, "damage": 0.0,
		"tracer": beam, "target": target,
		"from_node": source,
		"from_pos": source.global_position}]
	main._tick_orbitals(0.016)
	var want_mid: Vector3 = (source.global_position
		+ target.global_position
		+ Vector3(0, 1, 0)) * 0.5
	check("rival beam anchors at rival orby",
		beam.global_position.distance_to(want_mid)
			< 0.01,
		[beam.global_position, want_mid])
	var want_len := source.global_position.distance_to(
		target.global_position + Vector3(0, 1, 0))
	check("rival beam length is shooter to target",
		absf(beam.scale.y - want_len) < 0.01,
		[beam.scale.y, want_len])

	# Shooter freed mid-beam: the beam holds its
	# last source position, it does not jump to
	# the Wisp or the player.
	source.queue_free()
	await process_frame
	main._tick_orbitals(0.016)
	check("freed shooter beam holds last source",
		beam.global_position.distance_to(want_mid)
			< 0.01
		and absf(beam.scale.y - want_len) < 0.01,
		[beam.global_position, beam.scale.y])

	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)

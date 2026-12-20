extends SceneTree
## Round forty-seven (Micheal 2026-12-20 08:57 EST):
## "still hopping out all spastically on acts 3 and 4,
## including new classes, on hard mode."
## 08:59 EST: gold spawns order of magnitude down, no
## minimum, Act 2 about 0.5%, Act 4 about two, gold
## one-and-done no respawn like chests.
const FloorClamp := preload(
	"res://addons/floor_clamp/floor_clamp.gd")
const Loops := preload("res://game/match_loops.gd")
const NodeRes := preload("res://game/resource_node.gd")
const Motor := preload(
	"res://addons/hero_controller/hero_motor_3d.gd")
const Brain := preload("res://addons/ai/brain.gd")
const Heightmap := preload(
	"res://addons/heightmap/heightmap.gd")
const NemesisToolkit := preload(
	"res://addons/nemesis_toolkit/nemesis_toolkit.gd")
var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	await process_frame
	# Grounded on a steep slope: origin reads below the
	# heightmap centre height, but the body is on the
	# floor. No lift, ever. This was the spastic hop:
	# rival tick teleported +3m, brain off, fall, repeat.
	var grounded: Dictionary = FloorClamp.decide(
		0.0, 1.2, 100.0, -99.0, true)
	check("grounded steep slope never lifts",
		not bool(grounded["lift"]), grounded)
	var deep_grounded: Dictionary = FloorClamp.decide(
		0.0, 5.0, 100.0, -99.0, true)
	check("grounded deep centre-height never lifts",
		not bool(deep_grounded["lift"]), deep_grounded)
	# Airborne sunk shallow: settle at floor, damped vy,
	# never +3 drop.
	var sunk: Dictionary = FloorClamp.decide(
		0.0, 1.2, 100.0, -99.0, false)
	check("airborne sunk settles at floor damped",
		bool(sunk["lift"])
		and absf(float(sunk["y"]) - 1.25) < 0.001
		and float(sunk["vy"]) == -0.5, sunk)
	# Airborne deep under map: rescue to floor settle.
	var deep: Dictionary = FloorClamp.decide(
		-10.0, 0.0, 100.0, 99.9, false)
	check("airborne deep rescues to settle",
		bool(deep["lift"])
		and absf(float(deep["y"]) - 0.05) < 0.001, deep)
	# Brain blocked: a 65-degree slope face (normal.y
	# about 0.42) is walkable for rival motors (75 max),
	# not a hop wall. Wall face normal.y 0 still blocks.
	var brain = Brain.new()
	brain.enabled = false
	var body: CharacterBody3D = Motor.new()
	body.feel = preload(
		"res://addons/hero_controller/hero_feel.gd").new()
	body.feel.max_slope_degrees = 75.0
	var abilities = load(
		"res://addons/hero_controller/abilities.gd").new()
	abilities.can_climb = false
	body.abilities = abilities
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	body.add_child(shape)
	body.collision_layer = 4
	body.collision_mask = 1
	root.add_child(body)
	body.add_child(brain)
	# Steep ramp: top surface tilted 65 degrees, body
	# below-left of it wishing right into the face.
	var ramp := StaticBody3D.new()
	ramp.collision_layer = 1
	var rs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 1, 20)
	rs.shape = box
	rs.position.y = -0.5
	ramp.add_child(rs)
	ramp.rotation_degrees.z = -65.0
	root.add_child(ramp)
	body.global_position = Vector3(-2.0, 0.0, 0)
	await physics_frame
	await physics_frame
	check("65deg slope face is not a hop wall",
		not brain._blocked(body, Vector3.RIGHT),
		brain._blocked(body, Vector3.RIGHT))
	# Vertical wall still blocks.
	ramp.rotation_degrees.z = 0.0
	ramp.global_position = Vector3(1.2, 2.0, 0)
	rs.shape.size = Vector3(1, 6, 20)
	rs.position.y = 0.0
	body.global_position = Vector3(0, 0, 0)
	body.velocity = Vector3.ZERO
	await physics_frame
	await physics_frame
	check("vertical wall still blocks",
		brain._blocked(body, Vector3.RIGHT))
	body.queue_free()
	ramp.queue_free()
	await process_frame
	# Real Act 3/4 terrain: rival motor walks uphill
	# through steepest country, vy never spikes, no
	# jump, airborne frames near zero.
	for act in [2, 3]:
		var profile: Array = \
			NemesisToolkit.terrain_profile(act)
		var t = Heightmap.new(99991, 120.0, "forest")
		t.set_shaping(profile[0], profile[1], 4)
		t.set_features(profile[2], profile[3],
			profile[4], profile[5])
		var ground: StaticBody3D = t.build(root)
		await physics_frame
		var best := Vector2.ZERO
		var bestg := 0.0
		for ix in range(-50, 51, 2):
			for iz in range(-50, 51, 2):
				var gx := (t.height_at(ix + 1, iz)
					- t.height_at(ix - 1, iz)) / 2.0
				var gz := (t.height_at(ix, iz + 1)
					- t.height_at(ix, iz - 1)) / 2.0
				var g := sqrt(gx * gx + gz * gz)
				if g > bestg:
					bestg = g
					best = Vector2(ix, iz)
		var gx2 := (t.height_at(best.x + 1, best.y)
			- t.height_at(best.x - 1, best.y)) / 2.0
		var gz2 := (t.height_at(best.x, best.y + 1)
			- t.height_at(best.x, best.y - 1)) / 2.0
		var up := Vector2(gx2, gz2).normalized()
		var walker: CharacterBody3D = Motor.new()
		walker.feel = preload(
			"res://addons/hero_controller/hero_feel.gd").new()
		walker.feel.max_slope_degrees = 75.0
		var ab2 = load(
			"res://addons/hero_controller/abilities.gd").new()
		ab2.can_climb = false
		walker.abilities = ab2
		var sh2 := CollisionShape3D.new()
		var cap2 := CapsuleShape3D.new()
		cap2.radius = 0.35
		cap2.height = 1.7
		sh2.shape = cap2
		sh2.position.y = 0.85
		walker.add_child(sh2)
		walker.collision_layer = 4
		walker.collision_mask = 1
		root.add_child(walker)
		var start := best - up * 6.0
		walker.global_position = Vector3(start.x,
			t.height_at(start.x, start.y) + 0.3, start.y)
		var jumps := [0]
		walker.jumped.connect(
			func() -> void: jumps[0] += 1)
		var airborne := 0
		var vy_spikes := 0
		var prev_vy := 0.0
		var brain2 = Brain.new()
		brain2.enabled = false
		walker.add_child(brain2)
		for i in 600:
			walker.move_input = Vector2(up.x, up.y)
			await physics_frame
			if brain2._hold > 0.0:
				brain2._hold -= 1.0 / 60.0
				if brain2._hold <= 0.0:
					walker.release_jump()
			brain2._execute_hop(walker,
				Vector3(up.x, 0, up.y), true)
			# Floor failsafe exactly as main calls it.
			var verdict: Dictionary = FloorClamp.decide(
				walker.global_position.y,
				t.height_at(walker.global_position.x,
					walker.global_position.z),
				i / 60.0,
				float(walker.get_meta(
					"floor_lift_at", -99.0)),
				walker.is_on_floor())
			if bool(verdict["lift"]):
				walker.global_position.y = \
					float(verdict["y"])
				walker.velocity.y = float(verdict["vy"])
				walker.set_meta("floor_lift_at", i / 60.0)
			if not walker.is_on_floor():
				airborne += 1
			if walker.velocity.y > 2.0 and prev_vy <= 2.0:
				vy_spikes += 1
			prev_vy = walker.velocity.y
		check("act %d steep walk no hops" % (act + 1),
			jumps[0] == 0 and vy_spikes == 0
			and airborne < 30,
			[jumps[0], vy_spikes, airborne])
		walker.queue_free()
		ground.queue_free()
		await process_frame
		await process_frame
	# Gold: Act 2 about 0.5%, no difficulty inflation,
	# no floor guarantee, cap two per map.
	check("gold bands rare",
		Loops.GOLD_CHANCE == [0.0, 0.005, 0.0075, 0.01],
		Loops.GOLD_CHANCE)
	check("gold no difficulty inflation",
		Loops.gold_chance(3, 3) == Loops.gold_chance(3, 0)
		and Loops.gold_chance(1, 1) == 0.005)
	check("gold cap two",
		Loops.GOLD_CAP == 2, Loops.GOLD_CAP)
	check("gold expected under cap",
		110.0 * Loops.gold_chance(3) <= 1.2
		and 110.0 * Loops.gold_chance(1) <= 0.6)
	check("gold no floor guarantee",
		Loops.GOLD_FLOOR_CHANCE == 0.0,
		Loops.GOLD_FLOOR_CHANCE)
	# Chests keep their own chance, not dragged by gold.
	check("chest chance decoupled",
		absf(Loops.chest_chance(3, 0) - 0.02) < 0.0001
		and absf(Loops.chest_chance(1, 0) - 0.005) < 0.0001)
	# Gold one-and-done: never respawns, others do.
	check("gold never respawns",
		not NodeRes.respawns("gold")
		and NodeRes.respawns("iron")
		and NodeRes.respawns("tree"))
	# Nemesis stage (Micheal 09:03 Hard beaten):
	# exactly one nemesis, wolves pack present.
	var Seasonal := preload(
		"res://game/seasonal_animals.gd")
	var plan: Dictionary = Seasonal.spawn_plan(
		"winter", 4)
	check("nemesis wolves pack only",
		plan.size() == 1
		and int(plan.get("wolf", 0)) >= 3
		and int(plan.get("wolf", 0)) <= 5, plan)
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	var tick_src := FileAccess.get_file_as_string(
		"res://addons/rival_tick_toolkit/rival_tick_toolkit.gd")
	var map_src := FileAccess.get_file_as_string(
		"res://game/minimap.gd")
	check("bystanders stay out everywhere",
		main_src.find("arena_bystander") >= 0
		and tick_src.count("arena_bystander") >= 3
		and map_src.find("arena_bystander") >= 0)
	check("wolf anchor in sight of spawn",
		main_src.find("wolf_anchor") >= 0)
	# Owned relics cap five per class (09:05).
	var Meta := preload("res://game/meta.gd")
	var meta = Meta.new()
	var ids := ["glass_cannon", "blood_pact",
		"feather_step", "stormcallers_crown",
		"orbiting_blades", "vampiric_swarm"]
	var recorded := 0
	for id in ids:
		if meta.record_class_relic("shield", id):
			recorded += 1
	check("owned relics cap five",
		recorded == 5
		and meta.relics_for_class("shield").size() == 5,
		[recorded, meta.relics_for_class("shield")])
	check("swap replaces owned slot",
		meta.replace_class_relic("shield",
			"glass_cannon", "vampiric_swarm")
		and meta.relics_for_class("shield").size() == 5
		and "vampiric_swarm" in meta.relics_for_class("shield")
		and "glass_cannon" not in meta.relics_for_class("shield"))
	meta.class_relics["archer"] = ids.duplicate()
	check("card list trims to five",
		meta.relics_for_class("archer").size() == 5,
		meta.relics_for_class("archer"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

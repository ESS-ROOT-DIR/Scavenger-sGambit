extends SceneTree
## Rival class dispatch pin (modular extraction,
## 2026-12-18): the applying mass moved from main.gd
## into the rival_class_abilities toolkit, no behavior
## change. Fake bodies + hooks in, exact hits/heals/
## stuns/velocities/VFX-hook calls out for all nine
## kits, missing-hook safety, isolation, main dispatch
## only. Plan/gates stay pinned in
## test_rival_parity_icons_safe.gd.
const Kit := preload(
	"res://addons/rival_class_abilities/rival_class_abilities.gd")

var failures := 0

class FakeHealth:
	extends RefCounted
	var health := 100.0
	var max_health := 100.0
	var invulnerable := false
	var bubble := 0.0
	var hits: Array = []
	func add_bubble_no_regen(amount: float, _source: String = "") -> void:
		bubble += amount
	func take_hit(hit: Dictionary) -> void:
		hits.append(hit)

class FakeBrain:
	extends RefCounted
	var enabled := true

class FakeBody:
	extends CharacterBody3D
	var alive := true
	var rival_name := "Iris"
	var facing := Vector3(0, 0, -1)
	var brain := FakeBrain.new()
	var health_node := FakeHealth.new()

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.001

func body_at(x: float, z: float = 0.0) -> FakeBody:
	var b := FakeBody.new()
	get_root().add_child(b)
	b.position = Vector3(x, 0.0, z)
	return b

func rival_at(x: float, level: int) -> FakeBody:
	var r := body_at(x)
	r.set_meta("level", level)
	return r

func hooks_for(foes: Array, log: Array,
		disp: String = "enemy") -> Dictionary:
	return {
		"foe_candidates": func(_r: Node3D) -> Array: return foes,
		"disposition": func(_r: Node3D) -> String: return disp,
		"ring": func(at: Vector3, _c: Color, r: float) -> void:
			log.append(["ring", at, r]),
		"burst": func(at: Vector3, _c: Color, n: int,
				s: float) -> void:
			log.append(["burst", at, n, s]),
		"add_zone": func(zone: Dictionary) -> void:
			log.append(["zone", zone]),
		"shield": func(body: Node3D, amount: float) -> void:
			log.append(["shield", body, amount]),
		"set_stealth": func(body: Node3D, on: bool) -> void:
			log.append(["stealth", body, on]),
		"monk_slow": func(foe: Node3D) -> void:
			log.append(["monk_slow", foe]),
		"ground": func(dest: Vector3) -> Vector3:
			return Vector3(dest.x, 0.1, dest.z),
		"bomb_material": func() -> Material:
			return StandardMaterial3D.new(),
		"parent": get_root(),
	}

func logged(log: Array, kind: String) -> Array:
	var out: Array = []
	for row in log:
		if row[0] == kind:
			out.append(row)
	return out

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	# Bash: 18 blunt chain, stun 1, brain off, cd 3.
	var log: Array = []
	var foe := body_at(3.0)
	var r := rival_at(0.0, 3)
	Kit.fire(r, "shield", hooks_for([foe], log))
	var hit: Dictionary = foe.health_node.hits[0]
	check("bash hit stun cooldown ring",
		hit["damage"] == 18.0 and hit["kind"] == "blunt"
		and hit["mode"] == "melee" and hit["team"] == "rival"
		and hit["from"] == r and bool(hit["chain"])
		and float(foe.get_meta("stun_left")) == 1.0
		and not foe.brain.enabled
		and float(r.get_meta("kit_cd")) == 3.0
		and str(r.get_meta("kit_last_action")) == "bash"
		and logged(log, "ring")[0][2] == 7.5)
	# Leap: velocity at foe, slam armed, never shields/hits.
	log = []
	foe = body_at(8.0)
	r = rival_at(0.0, 5)
	Kit.fire(r, "shield", hooks_for([foe], log))
	check("leap velocity slam armed no hit",
		near(r.velocity.x, 8.0 / 0.85) and r.velocity.y == 9.0
		and bool(r.get_meta("kit_leap_slam"))
		and r.get_meta("synergy_leap_ally") == foe
		and near(float(r.get_meta("synergy_leap_left")), 0.85)
		and foe.health_node.hits.is_empty()
		and float(r.get_meta("kit_cd")) == 10.0)
	# Trap L1 rope, L5 vines: zone exact, hop away.
	log = []
	foe = body_at(3.0)
	r = rival_at(0.0, 1)
	Kit.fire(r, "archer", hooks_for([foe], log))
	var zone: Dictionary = logged(log, "zone")[0][1]
	check("rope trap zone hop ring",
		zone["kind"] == "rope_trap" and zone["radius"] == 2.5
		and zone["left"] == 12.0 and zone["owner"] == "rival"
		and near(r.velocity.x, -10.0)
		and logged(log, "ring")[0][2] == 2.5
		and float(r.get_meta("kit_cd")) == 20.0)
	log = []
	r = rival_at(0.0, 5)
	Kit.fire(r, "archer", hooks_for([foe], log))
	zone = logged(log, "zone")[0][1]
	check("vines trap zone ring cooldown",
		zone["kind"] == "vines_trap"
		and logged(log, "ring")[0][2] == 5.0
		and float(r.get_meta("kit_cd")) == 15.0)
	# Grapple: 14 toward foe, arrival zero stun.
	foe = body_at(4.0)
	r = rival_at(0.0, 3)
	Kit.fire(r, "climber", hooks_for([foe], []))
	check("grapple velocity arrival zero stun",
		near(r.velocity.x, 14.0) and r.velocity.y == 7.0
		and float(foe.get_meta("stun_left", 0.0)) == 0.0
		and foe.brain.enabled)
	# Rocket: hop, burst 48, slow decay, 15 blunt.
	log = []
	foe = body_at(2.5)
	r = rival_at(0.0, 3)
	Kit.fire(r, "bomber", hooks_for([foe], log))
	hit = foe.health_node.hits[0]
	check("rocket hop burst slow hit",
		r.velocity.y == 9.0
		and logged(log, "burst")[0][2] == 48
		and float(foe.get_meta("slow_left")) == 5.0
		and bool(foe.get_meta("slow_decay"))
		and hit["damage"] == 15.0)
	# Big bomb: mesh planted under parent, ring 6, cd 24.
	# Fuse itself is the player's 5s; pin does not wait it.
	log = []
	foe = body_at(6.0)
	r = rival_at(0.0, 5)
	var before := get_root().get_child_count()
	Kit.fire(r, "bomber", hooks_for([foe], log))
	check("big bomb planted ring cooldown",
		get_root().get_child_count() == before + 1
		and logged(log, "ring")[0][2] == 6.0
		and float(r.get_meta("kit_cd")) == 24.0
		and foe.health_node.hits.is_empty())
	# Frost: 20 blast, slow 3 full, ring 4, burst 64.
	log = []
	foe = body_at(3.0)
	r = rival_at(0.0, 5)
	Kit.fire(r, "mage", hooks_for([foe], log))
	hit = foe.health_node.hits[0]
	check("frost blast slow vfx",
		hit["damage"] == 20.0 and bool(hit["blast"])
		and float(foe.get_meta("slow_left")) == 3.0
		and float(foe.get_meta("slow_amount")) == 1.0
		and logged(log, "ring")[0][2] == 4.0
		and logged(log, "burst")[0][2] == 64)
	# Blink: 7.56 away, ground hook, phase invulnerable.
	foe = body_at(4.0)
	r = rival_at(0.0, 3)
	Kit.fire(r, "mage", hooks_for([foe], []))
	check("blink dest ground phase",
		near(r.global_position.x, -7.56)
		and near(r.global_position.y, 0.1)
		and r.health_node.invulnerable
		and float(r.get_meta("phase_until")) > 0.0)
	# Hearth: heal 20% max, shield 50 hook, knockback 12.
	log = []
	foe = body_at(3.0)
	r = rival_at(0.0, 3)
	r.health_node.health = 50.0
	Kit.fire(r, "healer", hooks_for([foe], log))
	check("hearth heal shield knockback",
		near(r.health_node.health, 70.0)
		and logged(log, "shield")[0][2] == 50.0
		and near(foe.velocity.x, 12.0)
		and logged(log, "ring")[0][2] == 4.5)
	# Veil enemy only; neutral never fires.
	log = []
	foe = body_at(8.0)
	r = rival_at(0.0, 3)
	Kit.fire(r, "phantom", hooks_for([foe], log))
	var r2 := rival_at(0.0, 3)
	Kit.fire(r2, "phantom", hooks_for([foe], log, "neutral"))
	check("veil enemy neutral holds",
		logged(log, "stealth").size() == 1
		and logged(log, "stealth")[0][1] == r
		and bool(logged(log, "stealth")[0][2])
		and not r2.has_meta("kit_cd"))
	# Shadow step: behind foe, stun 3, stealth on.
	log = []
	foe = body_at(8.0)
	r = rival_at(0.0, 5)
	Kit.fire(r, "phantom", hooks_for([foe], log))
	check("shadow step behind stun stealth",
		near(r.global_position.x, 8.0)
		and near(r.global_position.y, 0.1) # terrain-clear landing, round 78/80
		and near(r.global_position.z, 1.5)
		and float(foe.get_meta("stun_left")) == 3.0
		and not foe.brain.enabled
		and logged(log, "stealth").size() == 1)
	# Kick radius 5 slow hook; FoF radius 3.6 hop.
	log = []
	foe = body_at(4.0)
	r = rival_at(0.0, 3)
	Kit.fire(r, "monk", hooks_for([foe], log))
	check("kick ring slow hit",
		logged(log, "ring")[0][2] == 5.0
		and logged(log, "monk_slow").size() == 1
		and foe.health_node.hits[0]["damage"] == 20.0)
	log = []
	foe = body_at(3.0)
	r = rival_at(0.0, 5)
	Kit.fire(r, "monk", hooks_for([foe], log))
	check("fof ring hop hit",
		logged(log, "ring")[0][2] == 3.6 and r.velocity.y == 9.0
		and foe.health_node.hits[0]["damage"] == 20.0)
	# Flash: heal/bubble 20% max, foe stun 5 in 10m.
	log = []
	foe = body_at(8.0)
	r = rival_at(0.0, 5)
	r.health_node.health = 50.0
	Kit.fire(r, "starfall", hooks_for([foe], log))
	check("flash heal bubble stun vfx",
		near(r.health_node.health, 70.0)
		and near(r.health_node.bubble, 20.0)
		and float(foe.get_meta("stun_left")) == 5.0
		and not foe.brain.enabled
		and logged(log, "ring")[0][2] == 10.0
		and logged(log, "burst")[0][2] == 64)
	# Blink out: 8 away, clamped to map bound, grounded.
	foe = body_at(50.0)
	r = rival_at(55.0, 3)
	Kit.fire(r, "starfall", hooks_for([foe], []))
	check("blink out clamped grounded",
		near(r.global_position.x, 58.5)
		and near(r.global_position.y, 0.1))
	# No foe and missing hooks: inert, no cooldown spent.
	r = rival_at(0.0, 5)
	Kit.fire(r, "shield", hooks_for([], []))
	Kit.fire(r, "shield", {})
	check("no foe missing hooks inert",
		not r.has_meta("kit_cd"))
	# Isolation and main dispatch only.
	var kit_src := FileAccess.get_file_as_string(
		"res://addons/rival_class_abilities/rival_class_abilities.gd")
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("toolkit isolated main dispatch only",
		not kit_src.contains("res://game")
		and main_src.contains("RivalClassAbilities.fire")
		and not main_src.contains("kit_last_action")
		and not main_src.contains("\"big_bomb\":"))
	print("failures: ", failures)
	quit(1 if failures else 0)

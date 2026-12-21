extends SceneTree
## Overnight round twenty-one (2026-12-19 night):
## dead auto keys rival-side (auto trio, fan, fire
## trail, revive grace), relic move-speed overwritten
## on non-archers, .bak same-data mirror destroying
## previous good, ad ready-light cooldown-blind,
## farm boost resetting instead of stacking,
## scoreboard sub-44 tap rows, meal row name clipped
## by uncapped right label. Positive controls paired.
const Meta := preload("res://game/meta.gd")
const AutoLevels := preload("res://game/auto_levels.gd")
const Procs := preload(
	"res://addons/rival_relic_procs/rival_relic_procs.gd")
const Kit := preload(
	"res://addons/rival_class_abilities/rival_class_abilities.gd")
const Scoreboard := preload(
	"res://addons/scoreboard_toolkit/scoreboard_toolkit.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.001

class FakeHealth:
	extends RefCounted
	var health := 100.0
	var max_health := 100.0
	var team := "rival"
	var invulnerable := false
	var hits: Array = []
	func take_hit(hit: Dictionary) -> void:
		hits.append(hit)
	func add_shield(_a: float, _source: String = "") -> void:
		pass
	func add_bubble_no_regen(_a: float, _source: String = "") -> void:
		pass

class FakeBrain:
	extends RefCounted
	var enabled := true

class FakeBody:
	extends CharacterBody3D
	var alive := true
	var kind := ""
	var rival_name := "Fake"
	var facing := Vector3(0, 0, -1)
	var brain := FakeBrain.new()
	var health_node := FakeHealth.new()
	func refresh_label() -> void:
		pass

func body_at(x: float, kind: String = "") -> FakeBody:
	var b := FakeBody.new()
	b.kind = kind
	root.add_child(b)
	b.position = Vector3(x, 0.0, 0.0)
	return b

func rival_at(x: float, arch: String, level: int) -> FakeBody:
	var r := body_at(x)
	r.set_meta("archetype", arch)
	r.set_meta("level", level)
	return r

func hooks_for(foes: Array, zones: Array) -> Dictionary:
	return {
		"foe_candidates": func(_r: Node3D) -> Array: return foes,
		"disposition": func(_r: Node3D) -> String: return "enemy",
		"ring": func(_at: Vector3, _c: Color, _r: float) -> void: pass,
		"burst": func(_at: Vector3, _c: Color, _n: int,
				_s: float) -> void: pass,
		"add_zone": func(zone: Dictionary) -> void:
			zones.append(zone),
		"stealthed": func(_r: Node3D) -> bool: return false,
		"auto_effect": func(arch: String, level: int,
				key: String) -> float:
			return AutoLevels.effect(arch, level, key),
		"weapon_damage": func(_r: Node3D) -> float: return 10.0,
		"parent": root,
	}

func tick(rival: FakeBody, owned: Array, foes: Array,
		zones: Array, seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		var step := minf(0.5, left)
		Procs.tick_all([rival], [owned], step,
			hooks_for(foes, zones))
		left -= step

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var zones: Array = []

	# --- Auto trio rival-side: passive alone fires.
	var foe := body_at(10.0)
	var r := rival_at(0.0, "starfall", 5)
	tick(r, [], [foe], zones, 8.5)
	check("rival starfall L5 auto volley 10 no relic",
		foe.health_node.hits.size() == 1
		and near(float(foe.health_node.hits[0]["damage"]), 10.0),
		foe.health_node.hits)
	foe = body_at(10.0)
	r = rival_at(0.0, "starfall", 4)
	tick(r, [], [foe], zones, 8.5)
	check("control starfall L4 no volley",
		foe.health_node.hits.is_empty())
	foe = body_at(10.0)
	r = rival_at(0.0, "starfall", 5)
	tick(r, ["auto_volley"], [foe], zones, 8.5)
	check("auto plus drafted volley fires once not twice",
		foe.health_node.hits.size() == 1,
		foe.health_node.hits)
	foe = body_at(5.0)
	r = rival_at(0.0, "mage", 10)
	tick(r, [], [foe], zones, 8.5)
	check("control mage nova not yet at 8.5s",
		foe.health_node.hits.is_empty())
	tick(r, [], [foe], zones, 0.5)
	check("rival mage L10 nova 22 by 9s mage proc rate",
		foe.health_node.hits.size() == 1
		and near(float(foe.health_node.hits[0]["damage"]), 22.0),
		foe.health_node.hits)

	# --- Fan of knives rival-side.
	foe = body_at(5.0)
	var rat := body_at(4.0, "rat")
	r = rival_at(0.0, "climber", 10)
	tick(r, [], [foe, rat], zones, 30.5)
	check("rival climber L10 fan 14 rat spared",
		foe.health_node.hits.size() == 1
		and near(float(foe.health_node.hits[0]["damage"]), 14.0)
		and rat.health_node.hits.is_empty(),
		foe.health_node.hits)
	foe = body_at(5.0)
	r = rival_at(0.0, "climber", 9)
	tick(r, [], [foe], zones, 30.5)
	check("control climber L9 no fan",
		foe.health_node.hits.is_empty())

	# --- Fire trail: plan, emitter, radius, burn, owner.
	check("bomber plan rocket close at L6 trail reachable",
		str(Kit.plan("bomber", 6, 3.0, 1.0, "enemy")
			.get("action", "")) == "rocket")
	check("control bomber plan big bomb mid range L6",
		str(Kit.plan("bomber", 6, 6.0, 1.0, "enemy")
			.get("action", "")) == "big_bomb")
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)
	floor_body.position = Vector3(0, -0.5, 0)
	r = rival_at(0.0, "bomber", 6)
	var cap := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	cap.shape = capsule
	r.add_child(cap)
	r.position = Vector3(0, 0.95, 0)
	for i in 40:
		r.velocity = Vector3(0, -9, 0)
		r.move_and_slide()
		await physics_frame
		if r.is_on_floor():
			break
	foe = body_at(3.0)
	zones = []
	Kit.fire(r, "bomber", hooks_for([foe], zones))
	tick(r, [], [foe], zones, 0.5)
	var fire_zones := zones.filter(
		func(z: Dictionary) -> bool:
			return str(z.get("kind", "")) == "fire")
	check("rival bomber L6 fire trail zones owner rival",
		not fire_zones.is_empty()
		and fire_zones[0].get("owner_body") == r,
		[zones, r.is_on_floor(), r.position,
			r.get_meta("rocket_until", -1),
			r.get_meta("fire_trail_next", -1)])
	check("fire trail radius 2.1 burn x1.75 at L6",
		not fire_zones.is_empty()
		and near(float(fire_zones[0].get("radius", 0.0)), 2.1)
		and near(float(fire_zones[0].get("burn_mult", 0.0)),
			1.75),
		fire_zones)

	# --- Revive grace decision parity.
	check("revive grace healer L10 unused applies",
		Procs.new().has_method("revive_grace_applies")
		and bool(Procs.new().call("revive_grace_applies", "healer", 10,
			false, AutoLevels.effect("healer", 10,
				"revive_grace"))))
	check("control revive grace L9 and used refuse",
		Procs.new().has_method("revive_grace_applies")
		and not bool(Procs.new().call("revive_grace_applies", "healer", 9,
			false, AutoLevels.effect("healer", 9,
				"revive_grace")))
		and not bool(Procs.new().call("revive_grace_applies", "healer", 10,
			true, 1.0)))

	# --- .bak previous-good rotation and recovery.
	var path := "user://round21_save_test.json"
	for suffix in ["", ".bak", ".corrupt"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(
				ProjectSettings.globalize_path(path + suffix))
	var m = Meta.new()
	m.gold = 111
	m.save_meta(path)
	m.gold = 222
	m.save_meta(path)
	var m2 = Meta.new()
	m2.load_meta(path)
	check("control normal load yields latest save",
		m2.gold == 222, m2.gold)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("not json{{{")
	f.close()
	var m3 = Meta.new()
	m3.load_meta(path)
	check("corrupt primary recovers previous good not mirror",
		m3.gold == 111, m3.gold)
	# Missing primary recovers bak.
	m.gold = 333
	m.save_meta(path)
	m.gold = 444
	m.save_meta(path)
	DirAccess.remove_absolute(
		ProjectSettings.globalize_path(path))
	var m4 = Meta.new()
	m4.load_meta(path)
	check("missing primary recovers bak",
		m4.gold == 333, m4.gold)
	# Empty versionless primary recovers bak.
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	var m5 = Meta.new()
	m5.load_meta(path)
	check("empty primary recovers bak not defaults",
		m5.gold == 333, m5.gold)
	# Wipe cannot resurrect pre-wipe via rotation.
	m.gold = 999
	m.save_meta(path)
	m.wipe(0, false)
	m.save_meta(path)
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("broken")
	f.close()
	var m6 = Meta.new()
	m6.load_meta(path)
	check("post-wipe corrupt does not resurrect pre-wipe",
		m6.gold == 0, m6.gold)

	# --- Ad claimable cooldown predicate + boost stacking.
	var am = Meta.new()
	var now := int(Time.get_unix_time_from_system())
	var claim: Dictionary = am.claim_ad_reward(
		"farm_gold", "farm", "sdk:round21a", now)
	check("control ad claim pays fresh", bool(claim.get("ok", false)),
		claim)
	check("ad claimable false on cooldown claims left",
		am.has_method("ad_claimable")
		and not bool(am.ad_claimable("farm_gold", now + 60))
		and am.ad_claims_left("farm_gold") > 0)
	check("ad claimable true after cooldown",
		am.has_method("ad_claimable")
		and bool(am.ad_claimable("farm_gold", now + 3600)))
	var bm = Meta.new()
	bm.claim_ad_reward("farm_boost", "farm",
		"sdk:round21b", now)
	bm.claim_ad_reward("gemstore_boost", "hub",
		"sdk:round21c", now + 60)
	check("farm boost stacks like fishing not reset",
		bm.ad_boost_until == now + 1200, bm.ad_boost_until)
	var dict: Dictionary = bm.to_dict()
	dict["ad_boost_until"] = now + 1200
	var bm2 = Meta.new()
	bm2.apply_parsed(dict)
	check("stacked boost survives load clamp",
		bm2.ad_boost_until >= now + 1190, bm2.ad_boost_until)

	# --- Scoreboard tap rows fat finger.
	var box2 := VBoxContainer.new()
	root.add_child(box2)
	Scoreboard.build(box2, {"Act 1": {
		"rival_damage": 10.0, "player_damage": 20.0,
		"healing": 0.0, "rival_kills": 1,
		"rivals": {"Iris": {"dealt": 10.0, "taken": 20.0,
			"kills": 1, "archetype": "shield",
			"name": "Iris", "title": "Atlas"}}}},
		"Atlas", func(_a: String) -> void: pass,
		func(_a: String) -> Dictionary:
			return {"name": "Iris", "title": "Atlas"})
	await process_frame
	var tap_ok := false
	for node in box2.find_children("", "Button", true, false):
		if "Iris" in node.text:
			tap_ok = node.custom_minimum_size.y >= 44.0
	check("scoreboard rival name tap row 44 tall", tap_ok)
	var icon_ok := false
	for node in box2.find_children("", "TextureButton", true, false):
		if node.tooltip_text.begins_with("Iris"):
			icon_ok = node.custom_minimum_size.y >= 44.0
	check("scoreboard rival icon tap row 44 tall", icon_ok)

	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)

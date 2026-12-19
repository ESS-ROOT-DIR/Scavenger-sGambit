extends SceneTree
## Open batch 2 (2026-12-18 night): SG1-126 dagger crit
## family, SG1-127 mithril double daggers hit twice,
## SG1-95 premium gold payout live, SG8-19 export bloat
## (1600px generation-source webp/json kept in repo, never
## shipped; 512 painted PNGs stay per fidelity law).
## Run: godot --headless --fixed-fps 60 -s tests/test_open_batch2_1218.gd
const Crit := preload("res://game/crit_table.gd")
const ResourceDrops := preload("res://game/resource_drops.gd")
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_run.call_deferred()

func _body(pos: Vector3, team: String) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	body.add_child(shape)
	var health: Node = load("res://addons/combat/health.gd").new()
	health.name = "Health"
	health.max_health = 1000.0
	health.team = team
	body.add_child(health)
	root.add_child(body)
	return body

func _run() -> void:
	# SG1-126: every shipped dagger title earns the bonus;
	# a sword does not (positive control both ways).
	for title in ["Stone Dagger", "Iron Dagger",
			"Mithril Double Daggers", "Dagger"]:
		check("dagger crit bonus " + title,
			absf(float(Crit.row("player", "climber", title)["chance"])
				- 0.20) < 0.0001,
			Crit.row("player", "climber", title))
	check("sword no dagger bonus",
		absf(float(Crit.row("player", "climber", "Sword")["chance"])
			- 0.15) < 0.0001)
	check("rival dagger crit bonus over rival row",
		absf(float(Crit.row("rival", "phantom",
			"Iron Dagger")["chance"]) - 0.35) < 0.0001,
		Crit.row("rival", "phantom", "Iron Dagger"))
	# SG1-127: data says two strikes, iron stays one and
	# double-dagger swing total beats iron per swing.
	var mithril: Resource = load(
		"res://data/weapons/mithril_double_daggers.tres")
	var iron: Resource = load("res://data/weapons/iron_dagger.tres")
	check("mithril double daggers hits 2 iron hits 1",
		int(mithril.get("hits")) == 2 and int(iron.get("hits")) == 1)
	check("double swing total beats iron",
		float(mithril.damage) * int(mithril.get("hits"))
			> float(iron.damage))
	# Live melee: one swing, two damaged signals on a teamed
	# foe; teamless resource body takes exactly one.
	var host := _body(Vector3.ZERO, "player")
	var atk: Node = load("res://addons/combat/attacker.gd").new()
	host.add_child(atk)
	atk.weapon = mithril
	var foe := _body(Vector3(1.2, 0, 0), "enemy")
	var node_body := _body(Vector3(0, 0, 1.2), "")
	var foe_hits := [0]
	var node_hits := [0]
	foe.get_node("Health").damaged.connect(
		func(_a: float, _h: Dictionary) -> void: foe_hits[0] += 1)
	node_body.get_node("Health").damaged.connect(
		func(_a: float, _h: Dictionary) -> void: node_hits[0] += 1)
	await physics_frame
	await physics_frame
	atk._melee(Vector3.RIGHT, mithril, 1.0)
	check("one swing two strikes on foe", foe_hits[0] == 2, foe_hits)
	atk._melee(Vector3.BACK, mithril, 1.0)
	check("resource body one strike farming never doubles",
		node_hits[0] == 1, node_hits)
	# SG1-95: payout ranges and rates, seeded.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1218
	var gold_ok := true
	var gold_total := 0
	for i in 400:
		var pay := ResourceDrops.gold_payout("gold", rng)
		gold_ok = gold_ok and pay >= 80 and pay <= 120
		gold_total += pay
	check("gold payout 80-120 avg near old fixed 100",
		gold_ok and absf(float(gold_total) / 400.0 - 100.0) < 6.0,
		float(gold_total) / 400.0)
	var mithril_pays := 0
	var mithril_ok := true
	var heart_pays := 0
	var heart_ok := true
	for i in 1000:
		var mp := ResourceDrops.gold_payout("mithril", rng)
		mithril_ok = mithril_ok and (mp == 0 or (mp >= 10 and mp <= 30))
		mithril_pays += 1 if mp > 0 else 0
		var hp := ResourceDrops.gold_payout("heartwood", rng)
		heart_ok = heart_ok and (hp == 0 or (hp >= 5 and hp <= 15))
		heart_pays += 1 if hp > 0 else 0
	check("mithril premium 20pct 10-30",
		mithril_ok and mithril_pays > 140 and mithril_pays < 260,
		mithril_pays)
	check("heartwood premium 20pct 5-15",
		heart_ok and heart_pays > 140 and heart_pays < 260,
		heart_pays)
	check("plain kinds pay no premium",
		ResourceDrops.gold_payout("rock", rng) == 0
		and ResourceDrops.gold_payout("tree", rng) == 0)
	# SG8-19: every preset excludes generation sources;
	# shipped painted PNGs are not excluded.
	var presets := FileAccess.get_file_as_string(
		"res://export_presets.cfg")
	check("all presets exclude icon webp sources",
		presets.count("assets/icons/*.webp") == 3)
	check("all presets exclude generation json",
		presets.count("assets/icons/*.json") == 3
		and presets.count("assets/*.json") == 3)
	check("painted png icons still ship",
		presets.find("assets/icons/*.png") < 0
		and FileAccess.file_exists("res://assets/icons/axe.png"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

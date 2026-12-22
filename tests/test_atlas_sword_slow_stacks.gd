extends SceneTree
## Atlas weapon damage slow stacks (Micheal 2026-12-18):
## sword-line hits slow movement 15% per stack, multiplicative,
## capped at 3 stacks. Dagger bleed never slows. Partial
## expiry drops stacks; full expiry clears.
## Run: godot --headless -s tests/test_atlas_sword_slow_stacks.gd
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func make_body(team: String) -> Node3D:
	var body := Node3D.new()
	root.add_child(body)
	var health: Node = load("res://addons/combat/health.gd").new()
	health.name = "Health"
	health.team = team
	health.max_health = 10000.0
	health.health = 10000.0
	body.add_child(health)
	return body

func hit(enemy: Node3D, attacker: Node3D, weapon_path: String,
		extra: Dictionary = {}) -> void:
	var weapon: Resource = load(weapon_path).duplicate()
	weapon.damage_variance = 0.0
	var h := {"damage": float(weapon.damage), "kind": "slash",
		"mode": "melee", "team": "player", "from": attacker,
		"weapon": weapon}
	h.merge(extra)
	enemy.get_node("Health").take_hit(h)

func slow_of(body: Node3D) -> float:
	return float(body.get_meta("slow_mult", 1.0))

func _init() -> void:
	await process_frame
	var attacker := make_body("player")
	var enemy := make_body("rival")
	hit(enemy, attacker, "res://data/weapons/wooden_sword.tres")
	check("stack 1 slows 15", is_equal_approx(slow_of(enemy), 0.85)
		and int(enemy.get_meta("slow_stacks", 0)) == 1,
		[slow_of(enemy), enemy.get_meta("slow_stacks", 0)])
	hit(enemy, attacker, "res://data/weapons/sword.tres")
	check("stack 2 slows 0.85^2",
		is_equal_approx(slow_of(enemy), 0.7225)
		and int(enemy.get_meta("slow_stacks", 0)) == 2,
		[slow_of(enemy), enemy.get_meta("slow_stacks", 0)])
	hit(enemy, attacker, "res://data/weapons/greatsword.tres")
	check("stack 3 slows 0.85^3",
		is_equal_approx(slow_of(enemy), 0.614125)
		and int(enemy.get_meta("slow_stacks", 0)) == 3,
		[slow_of(enemy), enemy.get_meta("slow_stacks", 0)])
	hit(enemy, attacker, "res://data/weapons/sword.tres")
	hit(enemy, attacker, "res://data/weapons/sword.tres")
	check("slow caps at 3 while bleed stacks to 5",
		is_equal_approx(slow_of(enemy), 0.614125)
		and int(enemy.get_meta("slow_stacks", 0)) == 3
		and int(enemy.get_meta("bleed_stacks", 0)) == 5,
		[slow_of(enemy), enemy.get_meta("slow_stacks", 0),
			enemy.get_meta("bleed_stacks", 0)])
	# Dagger hits never bleed (Micheal 2026-12-20):
	# no bleed stack, no slow stack.
	var mixed := make_body("rival")
	hit(mixed, attacker, "res://data/weapons/sword.tres")
	hit(mixed, attacker, "res://data/weapons/iron_dagger.tres")
	check("dagger bleed adds no slow stack",
		is_equal_approx(slow_of(mixed), 0.85)
		and int(mixed.get_meta("slow_stacks", 0)) == 1
		and int(mixed.get_meta("bleed_stacks", 0)) == 1,
		[slow_of(mixed), mixed.get_meta("slow_stacks", 0),
			mixed.get_meta("bleed_stacks", 0)])
	# Retaliation: max bleed stacks, one slow stack.
	var retaliated := make_body("rival")
	hit(retaliated, attacker, "res://data/weapons/sword.tres",
		{"bleed_stacks": 5, "slow_stacks": 1})
	check("retaliation max bleed, one slow stack",
		is_equal_approx(slow_of(retaliated), 0.85)
		and int(retaliated.get_meta("slow_stacks", 0)) == 1
		and int(retaliated.get_meta("bleed_stacks", 0)) == 5,
		[slow_of(retaliated), retaliated.get_meta("slow_stacks", 0),
			retaliated.get_meta("bleed_stacks", 0)])
	# Partial expiry drops a stack; full expiry clears.
	var expiring := make_body("rival")
	for i in 3:
		hit(expiring, attacker, "res://data/weapons/sword.tres")
	var se: Node = expiring.get_node("StatusEffects")
	se._entries["bleed"][0]["left"] = 0.05
	se._process(0.1)
	check("partial expiry drops to 2 stacks",
		is_equal_approx(slow_of(expiring), 0.7225)
		and int(expiring.get_meta("slow_stacks", 0)) == 2,
		[slow_of(expiring), expiring.get_meta("slow_stacks", 0)])
	for entry in se._entries["bleed"]:
		entry["left"] = 0.05
	se._process(0.1)
	check("full expiry clears slow",
		is_equal_approx(slow_of(expiring), 1.0)
		and int(expiring.get_meta("slow_stacks", 0)) == 0,
		[slow_of(expiring), expiring.get_meta("slow_stacks", 0)])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

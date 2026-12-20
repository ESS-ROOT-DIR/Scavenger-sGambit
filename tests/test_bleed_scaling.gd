extends SceneTree
## Micheal: bleed damage always scales weapon damage, all
## sources/classes/tiers. 10% weapon damage per stack.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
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
func bleed_dps_for(weapon_path: String, attacker: Node3D, extra: Dictionary = {}) -> float:
	var weapon: Resource = load(weapon_path).duplicate()
	weapon.damage_variance = 0.0
	var enemy := make_body("rival")
	var hit := {"damage": float(weapon.damage), "kind": "slash", "mode": "melee", "team": "player", "from": attacker, "weapon": weapon}
	hit.merge(extra)
	enemy.get_node("Health").take_hit(hit)
	var se: Node = enemy.get_node_or_null("StatusEffects")
	return float(se._dps.get("bleed", 0.0)) if se else -1.0
func _init() -> void:
	await process_frame
	var attacker := make_body("player")
	# Atlas swords: 8/14/26 damage -> 0.8/1.4/2.6 dps.
	check("wooden sword bleed scales", is_equal_approx(bleed_dps_for("res://data/weapons/wooden_sword.tres", attacker), 0.8))
	check("sword bleed scales", is_equal_approx(bleed_dps_for("res://data/weapons/sword.tres", attacker), 1.4))
	check("greatsword bleed scales", is_equal_approx(bleed_dps_for("res://data/weapons/greatsword.tres", attacker), 2.6))
	# Dagger hits zero bleed, all classes (Micheal
	# 2026-12-20 04:36 final).
	check("stone dagger zero bleed", bleed_dps_for("res://data/weapons/stone_dagger.tres", attacker) == -1.0)
	check("iron dagger zero bleed", bleed_dps_for("res://data/weapons/iron_dagger.tres", attacker) == -1.0)
	check("mithril dagger zero bleed", bleed_dps_for("res://data/weapons/mithril_double_daggers.tres", attacker) == -1.0)
	# Class bleed source (Zephyr landing slam) rides
	# bleed_stacks flag and scales the same base.
	check("bleed mult scales weapon", is_equal_approx(bleed_dps_for("res://data/weapons/iron_dagger.tres", attacker, {"bleed_mult": 5.0, "bleed_stacks": 1}), 4.5))
	# Flat override cannot unscale it.
	check("flat bleed_dps ignored", is_equal_approx(bleed_dps_for("res://data/weapons/sword.tres", attacker, {"bleed_dps": 99.0}), 1.4))
	# Non-bleed weapon control: fists no bleed.
	check("fists no bleed", bleed_dps_for("res://data/weapons/fists.tres", attacker) == -1.0)
	# Sword bleed slows, dagger hit no bleed no slow.
	var sword_enemy := make_body("rival")
	var sword: Resource = load("res://data/weapons/sword.tres").duplicate()
	sword.damage_variance = 0.0
	sword_enemy.get_node("Health").take_hit({"damage": 14.0, "kind": "slash", "mode": "melee", "team": "player", "from": attacker, "weapon": sword})
	check("sword bleed slows 15", is_equal_approx(float(sword_enemy.get_meta("slow_mult", 1.0)), 0.85))
	var dagger_enemy := make_body("rival")
	var dagger: Resource = load("res://data/weapons/iron_dagger.tres").duplicate()
	dagger.damage_variance = 0.0
	dagger_enemy.get_node("Health").take_hit({"damage": 9.0, "kind": "slash", "mode": "melee", "team": "player", "from": attacker, "weapon": dagger})
	check("dagger hit no bleed no slow", is_equal_approx(float(dagger_enemy.get_meta("slow_mult", 1.0)), 1.0))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Bleed damage numbers/blood over bleeding enemy only, never attacker, no word label.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func make_body(team: String) -> Node3D:
	var body := Node3D.new()
	root.add_child(body)
	var health: Node = load("res://addons/combat/health.gd").new()
	health.name = "Health"
	health.team = team
	health.max_health = 100.0
	health.health = 100.0
	body.add_child(health)
	return body

func _init() -> void:
	await process_frame
	var sword: Resource = load("res://addons/combat/weapon.gd").new()
	check("sword resource found", sword != null and str(sword.title) == "Sword")
	var attacker := make_body("player")
	var enemy := make_body("rival")
	enemy.get_node("Health").take_hit({"damage": 10.0, "kind": "slash", "mode": "melee", "team": "player", "from": attacker, "weapon": sword})
	check("enemy no bleed word label", enemy.get_node_or_null("BleedLabel") == null)
	var ese: Node = enemy.get_node_or_null("StatusEffects")
	check("enemy bleeding", ese != null and int(ese.stacks.get("bleed", 0)) >= 1)
	if ese:
		ese._process(2.0)
	var enum_label: Label3D = enemy.get_node_or_null("BleedDamage")
	check("enemy bleed damage number", enum_label != null and enum_label.text.is_valid_int(), enum_label.text if enum_label else "none")
	check("enemy blood splatter", enemy.get_node_or_null("BloodSplatter") != null)
	check("attacker no bleed label", attacker.get_node_or_null("BleedLabel") == null)
	check("attacker no bleed number", attacker.get_node_or_null("BleedDamage") == null)
	check("attacker no status effects", attacker.get_node_or_null("StatusEffects") == null)
	# Same-team and teamless resource: no bleed.
	var friend := make_body("player")
	friend.get_node("Health").take_hit({"damage": 10.0, "kind": "slash", "mode": "melee", "team": "player", "from": attacker, "weapon": sword})
	check("same team no bleed", friend.get_node_or_null("StatusEffects") == null)
	var tree := make_body("")
	tree.get_node("Health").take_hit({"damage": 10.0, "kind": "slash", "mode": "melee", "team": "player", "from": attacker, "weapon": sword})
	check("resource no bleed", tree.get_node_or_null("StatusEffects") == null)
	# Player actually bleeding from hostile rival: numbers allowed, no words.
	var rival := make_body("rival")
	attacker.get_node("Health").take_hit({"damage": 10.0, "kind": "slash", "mode": "melee", "team": "rival", "from": rival, "weapon": sword})
	var pse: Node = attacker.get_node_or_null("StatusEffects")
	check("player bleeding when hostile hit", pse != null and int(pse.stacks.get("bleed", 0)) >= 1)
	check("player no bleed word label", attacker.get_node_or_null("BleedLabel") == null)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

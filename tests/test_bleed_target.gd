extends SceneTree
## Bleed label/popups over bleeding enemy only, never attacker.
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
	var elabel: Label3D = enemy.get_node_or_null("BleedLabel")
	check("enemy bleed label visible", elabel != null and elabel.visible and elabel.text.begins_with("BLEED"), elabel.text if elabel else "none")
	check("attacker no bleed label", attacker.get_node_or_null("BleedLabel") == null)
	check("attacker no status effects", attacker.get_node_or_null("StatusEffects") == null)
	# Same-team and teamless resource: no bleed.
	var friend := make_body("player")
	friend.get_node("Health").take_hit({"damage": 10.0, "kind": "slash", "mode": "melee", "team": "player", "from": attacker, "weapon": sword})
	check("same team no bleed label", friend.get_node_or_null("BleedLabel") == null)
	var tree := make_body("")
	tree.get_node("Health").take_hit({"damage": 10.0, "kind": "slash", "mode": "melee", "team": "player", "from": attacker, "weapon": sword})
	check("resource no bleed label", tree.get_node_or_null("BleedLabel") == null)
	# Player actually bleeding from hostile rival: label allowed.
	var rival := make_body("rival")
	attacker.get_node("Health").take_hit({"damage": 10.0, "kind": "slash", "mode": "melee", "team": "rival", "from": rival, "weapon": sword})
	var plabel: Label3D = attacker.get_node_or_null("BleedLabel")
	check("player bleeding label when hostile hit", plabel != null and plabel.visible)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

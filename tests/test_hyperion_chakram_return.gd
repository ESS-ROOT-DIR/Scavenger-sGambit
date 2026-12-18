extends SceneTree
## Micheal 2026-12-18: Hyperion chakram returns to player
## position, damages any hit, both passes.
const Projectile := preload("res://addons/combat/projectile.gd")
const Health := preload("res://addons/combat/health.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func make_body(pos: Vector3, team: String) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	body.add_child(shape)
	var health: Node = Health.new()
	health.name = "Health"
	health.max_health = 1000.0
	health.team = team
	body.add_child(health)
	root.add_child(body)
	return body

func _init() -> void:
	await process_frame
	var player := make_body(Vector3(0, 0, 0), "player")
	var foe_a := make_body(Vector3(0, 0, -6), "enemy")
	var foe_b := make_body(Vector3(0, 0, -12), "enemy")
	var friend := make_body(Vector3(0, 0, -9), "player")
	await physics_frame
	var weapon: Resource = load("res://data/weapons/iron_chakram.tres")
	var shot: Node3D = Projectile.new()
	shot.setup(weapon, Vector3(0, 0, -1), player, "player", 1.0)
	root.add_child(shot)
	shot.global_position = Vector3(0, 1.2, 0)
	check("chakram returning", shot._returning)
	# Outbound pierces both foes, damages any hit, friend safe.
	for i in 90:
		await physics_frame
		if shot._return_pass:
			break
	check("outbound damages first foe", foe_a.get_node("Health").health < 1000.0,
		foe_a.get_node("Health").health)
	check("outbound pierces to second foe", foe_b.get_node("Health").health < 1000.0,
		foe_b.get_node("Health").health)
	check("friend not damaged", friend.get_node("Health").health == 1000.0,
		friend.get_node("Health").health)
	check("turns for return at reach", shot._return_pass)
	var a_after_out: float = foe_a.get_node("Health").health
	var b_after_out: float = foe_b.get_node("Health").health
	# Player moves: return homes to current player position.
	player.global_position = Vector3(1.5, 0, 2)
	for i in 240:
		await physics_frame
		if not is_instance_valid(shot):
			break
	check("return damages foes again",
		foe_a.get_node("Health").health < a_after_out
		or foe_b.get_node("Health").health < b_after_out,
		[a_after_out, foe_a.get_node("Health").health,
		b_after_out, foe_b.get_node("Health").health])
	check("caught at moved player position", not is_instance_valid(shot))
	# Non-chakram projectile still dies on first hit.
	var bow: Resource = load("res://data/weapons/bow.tres")
	var arrow: Node3D = Projectile.new()
	arrow.setup(bow, Vector3(0, 0, -1), player, "player", 1.0)
	root.add_child(arrow)
	arrow.global_position = Vector3(20, 1.2, 0)
	check("arrow not returning", not arrow._returning)
	print("FAILURES ", failures)
	quit(1 if failures else 0)

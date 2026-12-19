extends SceneTree
## Rival relic procs must damage the player: player body
## has a Health child, no health_node property.
const Procs := preload(
	"res://addons/rival_relic_procs/rival_relic_procs.gd")
const Health := preload("res://addons/combat/health.gd")
class RivalBody:
	extends Node3D
	var health_node: Node
	var alive := true
class PlayerBody:
	extends Node3D
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _body(with_prop: bool) -> Node3D:
	var body: Node3D = RivalBody.new() if with_prop else PlayerBody.new()
	var health := Health.new()
	health.name = "Health"
	health.max_health = 100.0
	health.team = "rival" if with_prop else "player"
	body.add_child(health)
	health.health = 100.0
	if with_prop:
		body.health_node = health
	root.add_child(body)
	return body
func _init() -> void:
	await process_frame
	var rival := _body(true)
	var player := _body(false)
	var phealth: Node = player.get_node("Health")
	Procs.proc_hit(rival, player, 18.0, "pierce", "projectile")
	check(float(phealth.health) < 100.0,
		"proc hit damages player")
	# Toughest-foe timed proc with player as only foe.
	phealth.health = 100.0
	var hooks := {"foe_candidates": func(_r: Node3D) -> Array:
		return [player]}
	Procs.fire_timed(rival, "storm_crown", hooks)
	check(float(phealth.health) < 100.0,
		"storm crown timed proc damages player")
	# Positive control: proc vs rival foe still lands.
	var foe := _body(true)
	Procs.proc_hit(rival, foe, 18.0, "pierce", "projectile")
	check(float(foe.health_node.health) < 100.0,
		"proc hit damages rival foe")
	print("failures: ", failures)
	quit(1 if failures else 0)

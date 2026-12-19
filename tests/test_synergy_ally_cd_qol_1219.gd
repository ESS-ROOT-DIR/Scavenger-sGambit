extends SceneTree
## Synergy: enemy allies never include the player's
## teammate; cooldown burns only on a real fire.
const Toolkit := preload(
	"res://addons/team_synergy_toolkit/team_synergy_toolkit.gd")
const TeamSynergy := preload("res://game/team_synergy.gd")
class Body:
	extends Node3D
	var alive := true
	var brain: Node
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	await process_frame
	var actor := Body.new()
	var friend := Body.new()
	var peer := Body.new()
	var ally := Body.new()
	for b in [actor, friend, peer, ally]:
		root.add_child(b)
	ally.set_meta("nemesis_ally", true)
	var disps := {actor: "enemy", friend: "friendly",
		peer: "enemy", ally: "enemy"}
	var hooks := {
		"rivals": [actor, friend, peer, ally],
		"disposition": func(b: Node3D) -> String:
			return str(disps.get(b, "enemy")),
		"ally_side": func(a: String, d: String) -> String:
			return TeamSynergy.ally_side(a, d),
		"is_friend_disposition": func(d: String) -> bool:
			return TeamSynergy.is_friend_disposition(d),
		"rope_trap_slow": 0.9, "rope_trap_slow_time": 2.0,
		"rope_trap_trigger_radius": 2.5,
		"synergy_for": func(a: String) -> Dictionary:
			return TeamSynergy.synergy_for(a),
	}
	var allies: Array = Toolkit.allies(actor, "shield", hooks)
	check(peer in allies, "enemy ally includes peer")
	check(friend not in allies, "enemy ally excludes teammate")
	check(ally not in allies, "enemy ally excludes nemesis ally")
	var vesta_allies: Array = Toolkit.allies(actor, "healer", hooks)
	check(friend in vesta_allies,
		"vesta heal-rival exception keeps friendly")
	# Cover trap with no pursuer: no fire, no cooldown burn.
	var artemis := Body.new()
	var player := Body.new()
	root.add_child(artemis)
	root.add_child(player)
	var fired = Toolkit.fire(artemis, "archer",
		player, [], hooks)
	check(fired == false, "cover trap no pursuer does not fire")
	var pursuer := Body.new()
	root.add_child(pursuer)
	pursuer.global_position = player.global_position + Vector3(2, 0, 0)
	var fired2 = Toolkit.fire(artemis, "archer",
		player, [pursuer], hooks)
	check(fired2 == true, "cover trap with pursuer fires")
	check(float(pursuer.get_meta("slow_left", 0.0)) > 0.0,
		"pursuer slowed by cover trap")
	print("failures: ", failures)
	quit(1 if failures else 0)

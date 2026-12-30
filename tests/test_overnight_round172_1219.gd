extends SceneTree
## Round one hundred seventy-two (Micheal 2026-12-29):
## Scavenger alignment slice twelve, ai alone, last
## generic candidate. brain.gd two-way merged by
## value: catalog junk guards and perf caches land
## (heal multiplier junk reads neutral, aggression
## threshold, deadline_weight generic ramp, pickup
## and heal scan caches, craft signature gate,
## guard distance precheck), shipped behavior stays
## exact (portal utility and ramp, tag-team focus,
## projectile farm ban and attack_farm cadence,
## crouch throttle, climb unstick timeouts, dead
## corpse gate, far decision cadence, melee reach
## horizontal, barefist penalty 25, slope hop gate).
## Catalog boot delay and dead _rel_hp not taken.
## Addon lands diverged-approved exact.
const Brain := preload("res://addons/ai/brain.gd")

class FakeBody:
	extends CharacterBody3D
	var abilities: Resource = null

class FakePickup:
	extends Node3D
	var item: Resource = null

class FakeHealth:
	extends Node
	var health := 50.0
	var max_health := 100.0
	var team := "rival"
	var multipliers := {}
	var default_multiplier := 1.0

class FakeItem:
	extends Resource
	var id := "bandage"
	var heal := 20.0
	var heal_percent := 0.0
	var heal_on_pickup := false

class FakeBag:
	extends Node
	var counts := {"bandage": 50}
	var items := {}
	func count(id: String) -> int:
		return int(counts.get(id, 0))
	func remove(id: String, n: int) -> bool:
		if count(id) < n:
			return false
		counts[id] = count(id) - n
		return true

class FakeAbilities:
	extends Resource
	var weapons: Array = []
	var can_climb := false

class FakeRecipe:
	extends Resource
	var id := "rope"
	var output: Resource = null
	var output_weapon: Resource = null
	var requires_skill := ""

class FakeCrafting:
	extends Node
	var calls := 0
	func can_craft(_r: Resource, _b: Node,
			_body: Node = null) -> bool:
		calls += 1
		return false
	func craft(_r: Resource, _b: Node,
			_body: Node = null) -> bool:
		return false

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func make_brain() -> Array:
	var body := CharacterBody3D.new()
	body.position = Vector3(10, 0, -5)
	root.add_child(body)
	var brain: Node = Brain.new()
	body.add_child(brain)
	return [body, brain]

func _init() -> void:
	await process_frame
	# Settled shipped decisions, seeded probe values.
	check("portal ramp shipped exact",
		Brain.portal_weight(61.0) == 0.0
		and Brain.portal_weight(60.0) == 45.0
		and Brain.portal_weight(45.0) == 67.5
		and Brain.portal_weight(30.0) == 90.0
		and Brain.portal_weight(15.0) == 220.0
		and Brain.portal_weight(0.0) == 360.0
		and Brain.portal_weight(-5.0) == 360.0)
	check("aggression shipped exact",
		not Brain.aggression_allows(false, 0.99)
		and Brain.aggression_allows(false, 1.0)
		and Brain.aggression_allows(true, 0.0))
	var made := make_brain()
	var body: CharacterBody3D = made[0]
	var brain: Node = made[1]
	brain.reseed(172172, 7)
	check("shipped weights exact",
		brain.w_focus == 30.0 and brain.u_farm == 40.0
		and brain.u_portal == 0.0
		and brain.think_interval == 0.1)
	var nodes: Array = []
	for i in 6:
		var n := Node3D.new()
		n.name = "cand%d" % i
		root.add_child(n)
		nodes.append(n)
	brain.target = nodes[4]
	brain.prior_target = nodes[5]
	var cands := [
		{"node": nodes[0], "dist": 5.0, "rel_hp": 1.0,
			"is_animal": false, "seen": true, "avoid": false},
		{"node": nodes[1], "dist": 20.0, "rel_hp": 1.0,
			"is_animal": false, "seen": true, "avoid": false,
			"focus": true},
		{"node": nodes[2], "dist": 3.0, "rel_hp": 0.2,
			"is_animal": true, "seen": true, "avoid": false},
		{"node": nodes[3], "dist": 2.0, "rel_hp": 1.0,
			"is_animal": false, "seen": false, "avoid": true},
		{"node": nodes[4], "dist": 15.0, "rel_hp": 0.8,
			"is_animal": true, "seen": true, "avoid": false},
		{"node": nodes[5], "dist": 8.0, "rel_hp": 1.0,
			"is_animal": false, "seen": true, "avoid": false},
	]
	var pick: Node3D = brain._pick_candidate(cands)
	check("seeded candidate pick exact",
		pick == nodes[4], pick.name if pick else "null")
	var rolls: Array = []
	for i in 8:
		rolls.append(snappedf(brain._rng.randf(), 0.000001))
	check("seeded rng stream exact",
		str(rolls) == str([0.606732, 0.342666, 0.535126,
			0.856136, 0.835457, 0.869298, 0.228949,
			0.892813]), rolls)
	# Focus alone outranks distance: tag-team law.
	var focus_pick: Node3D = brain._pick_candidate([
		cands[0], cands[1]])
	check("focus outranks nearer foe",
		focus_pick == nodes[1],
		focus_pick.name if focus_pick else "null")
	# Barefist penalty is 25, not a wall.
	var tree := Node3D.new()
	root.add_child(tree)
	var tree_health := FakeHealth.new()
	tree_health.name = "Health"
	tree_health.multipliers = {"chop": 1.0}
	tree.add_child(tree_health)
	var bare_body := FakeBody.new()
	root.add_child(bare_body)
	bare_body.abilities = FakeAbilities.new()
	check("barefist penalty shipped 25",
		brain._tool_penalty(tree, bare_body) == 25.0,
		brain._tool_penalty(tree, bare_body))

	# Catalog generic ramp: deadline_weight.
	check("deadline weight exists",
		brain.has_method("deadline_weight"))
	if brain.has_method("deadline_weight"):
		check("deadline default knots portal ramp",
			brain.call("deadline_weight", 61.0) == 0.0
			and brain.call("deadline_weight", 60.0) == 45.0
			and brain.call("deadline_weight", 45.0) == 67.5
			and brain.call("deadline_weight", 15.0) == 220.0
			and brain.call("deadline_weight", 0.0) == 360.0
			and brain.call("deadline_weight", -5.0) == 360.0)
		check("deadline drive and custom knots",
			brain.call("deadline_weight", 30.0, 2.0) == 180.0
			and brain.call("deadline_weight", 5.0, 1.0,
				[[10.0, 100.0], [0.0, 0.0]]) == 50.0)
		check("deadline junk knots no pull",
			brain.call("deadline_weight", 0.0, 1.0, []) == 0.0
			and brain.call("deadline_weight", 0.0, 1.0,
				[["x", null], 7]) == 0.0)
	# Aggression threshold is caller data now.
	var agg_args := -1
	for m in brain.get_method_list():
		if str(m.get("name", "")) == "aggression_allows":
			agg_args = (m.get("args", []) as Array).size()
	check("aggression threshold param", agg_args == 3, agg_args)
	if agg_args == 3:
		check("aggression custom threshold",
			brain.call("aggression_allows", false, 0.8, 0.75)
			and not brain.call("aggression_allows", false, 0.7, 0.75))

	# Heal multiplier junk reads neutral, zero is real.
	var heal_made := make_brain()
	var heal_body: CharacterBody3D = heal_made[0]
	var heal_brain: Node = heal_made[1]
	var health := FakeHealth.new()
	health.name = "Health"
	heal_body.add_child(health)
	var bag := FakeBag.new()
	bag.name = "Inventory"
	bag.items = {"bandage": FakeItem.new()}
	heal_body.add_child(bag)
	heal_brain.heal_policy = [{"id": "bandage", "below": 0.8}]
	for junk in [NAN, INF, -2.0, "junk", null, true]:
		health.health = 50.0
		heal_brain._heal_wait = 0.0
		heal_brain.heal_mult_finder = func() -> Variant:
			return junk
		heal_brain._use_heal_if_hurt()
		check("heal junk mult neutral %s" % str(junk),
			health.health == 70.0, health.health)
	health.health = 50.0
	heal_brain._heal_wait = 0.0
	heal_brain.heal_mult_finder = func() -> float: return 0.0
	heal_brain._use_heal_if_hurt()
	check("heal zero mult is real", health.health == 50.0,
		health.health)
	health.health = 50.0
	heal_brain._heal_wait = 0.0
	heal_brain.heal_mult_finder = func() -> float: return 1.5
	heal_brain._use_heal_if_hurt()
	check("heal real mult applies", health.health == 80.0,
		health.health)

	# Pickup scan cache on the think interval.
	check("pickup cache exists",
		brain.has_method("_nearest_pickup_cached"))
	if brain.has_method("_nearest_pickup_cached"):
		var drop := Node3D.new()
		root.add_child(drop)
		var finder_calls := [0]
		brain.pickup_finder = func() -> Node3D:
			finder_calls[0] += 1
			return drop
		brain._clock = 100.0
		var first: Node3D = brain._nearest_pickup_cached()
		var second: Node3D = brain._nearest_pickup_cached()
		check("pickup finder cached in interval",
			first == drop and second == drop
			and finder_calls[0] == 1, finder_calls)
		brain._clock = 200.0
		brain._nearest_pickup_cached()
		check("pickup finder rescans after interval",
			finder_calls[0] == 2, finder_calls)
	# Heal pickup scan cache, same interval trade.
	var heart_far := FakePickup.new()
	heart_far.position = body.global_position + Vector3(10, 0, 0)
	var heart_item := FakeItem.new()
	heart_item.heal_on_pickup = true
	heart_far.item = heart_item
	root.add_child(heart_far)
	heart_far.add_to_group("pickups")
	brain._clock = 300.0
	var heal_first: Node3D = brain._nearest_heal_pickup(body)
	var heart_near := FakePickup.new()
	heart_near.position = body.global_position + Vector3(2, 0, 0)
	heart_near.item = heart_item
	root.add_child(heart_near)
	heart_near.add_to_group("pickups")
	var heal_second: Node3D = brain._nearest_heal_pickup(body)
	check("heal scan cached in interval",
		heal_first == heart_far and heal_second == heart_far)
	brain._clock = 400.0
	check("heal scan rescans after interval",
		brain._nearest_heal_pickup(body) == heart_near)
	heart_far.remove_from_group("pickups")
	heart_near.remove_from_group("pickups")

	# Craft signature gate: same bag, no re-walk; loot
	# landing changes the signature and craft retries.
	var craft_made := make_brain()
	var craft_body: CharacterBody3D = craft_made[0]
	var craft_brain: Node = craft_made[1]
	var crafting := FakeCrafting.new()
	crafting.name = "Crafting"
	craft_body.add_child(crafting)
	var craft_bag := FakeBag.new()
	craft_bag.name = "Inventory"
	craft_bag.counts = {"hide": 1}
	craft_body.add_child(craft_bag)
	craft_brain.recipes = [FakeRecipe.new()]
	craft_brain.craft_priority = ["rope"]
	craft_brain._try_craft()
	var calls_first := crafting.calls
	craft_brain._try_craft()
	check("craft gate skips unchanged bag",
		calls_first > 0 and crafting.calls == calls_first,
		[calls_first, crafting.calls])
	craft_bag.counts["hide"] = 2
	craft_brain._try_craft()
	check("craft gate retries on loot change",
		crafting.calls > calls_first, crafting.calls)

	# Guard precheck: same answers, far guard no guard.
	var guard := Node3D.new()
	guard.set_meta("immobile", true)
	root.add_child(guard)
	var guard_health := FakeHealth.new()
	guard_health.name = "Health"
	guard_health.team = "player"
	guard.add_child(guard_health)
	guard.add_to_group("targets")
	var farm_node := Node3D.new()
	farm_node.position = Vector3.ZERO
	root.add_child(farm_node)
	guard.position = Vector3(10, 0, 0)
	check("near immobile guards",
		brain._guarded_by_immobile(farm_node, bare_body))
	guard.position = Vector3(30, 0, 0)
	check("far immobile does not guard",
		not brain._guarded_by_immobile(farm_node, bare_body))
	guard.remove_from_group("targets")

	# README and manifest land with the merge.
	var readme := FileAccess.get_file_as_string(
		"res://addons/ai/README.md")
	check("readme covers shipped surface",
		readme.find("portal") >= 0
		and readme.find("deadline_weight") >= 0
		and readme.find("focus") >= 0)
	var manifest: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(
			"res://docs/COMPLIANCE_MANIFEST.json"))
	var ai_row: Dictionary = manifest.get(
		"addons", {}).get("ai", {})
	check("manifest ai approved exact",
		str(ai_row.get("status", "")) == "diverged-approved"
		and str(ai_row.get("reason", "")).length() > 80,
		ai_row)

	print("ROUND172 ", passes, " PASS ", failures, " FAIL")
	quit(1 if failures > 0 else 0)

extends SceneTree
## Micheal 2026-12-18: bats that come down to fight must be
## melee-hittable (roosted bats stay unreachable), and the Gem
## Store Rewards button opens its own page where every ad
## option scrolls, not stuffed into the store panel.
## Run: godot --headless --fixed-fps 60 -s tests/test_bat_combat_gem_rewards.gd

const Attacker := preload("res://addons/combat/attacker.gd")
const Health := preload("res://addons/combat/health.gd")
const Creature := preload("res://game/creature.gd")
const AdRewards := preload("res://game/ad_rewards.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _swordsman(at: Vector3) -> Dictionary:
	var body := CharacterBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	body.add_child(shape)
	var health: Node = Health.new()
	health.name = "Health"
	health.max_health = 100.0
	health.health = 100.0
	health.team = "player"
	body.add_child(health)
	var attacker: Node3D = Attacker.new()
	attacker.name = "Attacker"
	attacker.position.y = 1.2
	attacker.weapon = load("res://data/weapons/wooden_sword.tres")
	body.add_child(attacker)
	body.position = at
	root.add_child(body)
	return {"body": body, "attacker": attacker}

func _init() -> void:
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	var gshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	gshape.shape = box
	gshape.position.y = -0.5
	ground.add_child(gshape)
	root.add_child(ground)

	# Descended combat height sits inside the Brain vertical
	# move gate (0.5), so a fighting bat settles in claw range
	# instead of flying through the player forever. Roost stays
	# high.
	check("descended bat inside brain vertical gate",
		Creature.bat_flight_height(true) <= 0.5
		and Creature.bat_flight_height(true) > 0.0,
		Creature.bat_flight_height(true))
	check("roosted bat stays high",
		Creature.bat_flight_height(false) >= 4.0,
		Creature.bat_flight_height(false))

	var bat: Node3D = Creature.new()
	bat.setup("bat")
	root.add_child(bat)
	if bat.brain:
		bat.brain.queue_free()
		bat.brain = null
	bat.set_physics_process(false)
	bat.set_process(false)
	var man := _swordsman(Vector3(0, 0, 0))

	# Same ground, descended to fight: sword lands.
	bat.position = Vector3(1.4, Creature.bat_flight_height(true), 0)
	await physics_frame
	await physics_frame
	var hp: float = bat.health
	man.attacker.attack(Vector3.RIGHT)
	for i in 30:
		bat.position = Vector3(1.4,
			Creature.bat_flight_height(true), 0)
		bat.velocity = Vector3.ZERO
		await physics_frame
	check("melee hits descended fighting bat", bat.health < hp,
		[hp, bat.health, bat.global_position])

	# Higher ground across a slope, descended: still lands.
	bat.health = bat.max_health
	var se: Node = bat.get_node_or_null("StatusEffects")
	if se:
		se.queue_free()
	man.body.global_position = Vector3(0, 0, 12)
	bat.position = Vector3(1.4,
		2.8 + Creature.bat_flight_height(true), 12)
	await physics_frame
	await physics_frame
	hp = bat.health
	man.attacker.attack(Vector3.RIGHT)
	for i in 30:
		bat.position = Vector3(1.4,
			2.8 + Creature.bat_flight_height(true), 12)
		bat.velocity = Vector3.ZERO
		await physics_frame
	check("melee hits descended bat across slope", bat.health < hp,
		[hp, bat.health, bat.global_position])

	# Roosted: not meant to melee, still unreachable.
	bat.health = bat.max_health
	se = bat.get_node_or_null("StatusEffects")
	if se:
		se.queue_free()
	bat.position = Vector3(1.4, Creature.bat_flight_height(false), 12)
	await physics_frame
	await physics_frame
	hp = bat.health
	man.attacker.attack(Vector3.RIGHT)
	for i in 30:
		bat.position = Vector3(1.4,
			Creature.bat_flight_height(false), 12)
		bat.velocity = Vector3.ZERO
		await physics_frame
	check("melee cannot hit roosted bat", bat.health == hp,
		[hp, bat.health])
	bat.queue_free()
	man.body.queue_free()
	await physics_frame

	# Every ad option exists in hub context with shared caps.
	var s := AdRewards.new_state()
	var t := 2000000
	check("gem store boost claims in hub",
		bool(AdRewards.claim(s, "gemstore_boost", "hub", "sdk:gb1",
			t, "2026-12-18", true)["ok"]))
	check("boost cap shared with farm",
		AdRewards.claims_left(s, "farm_boost", "2026-12-18") == 2
		and AdRewards.claims_left(s, "gemstore_boost", "2026-12-18") == 2)
	check("gem store meal claims once, farm meal then capped",
		bool(AdRewards.claim(s, "gemstore_meals", "hub", "sdk:gm1",
			t + 10, "2026-12-18", true)["ok"])
		and AdRewards.claims_left(s, "farm_meals", "2026-12-18") == 0)
	check("gem store fishing claims in hub",
		bool(AdRewards.claim(s, "gemstore_fishing", "hub", "sdk:gf1",
			t + 20, "2026-12-18", true)["ok"])
		and AdRewards.claims_left(s, "farm_fishing", "2026-12-18") == 1)

	# Gold is mining: pickaxe multiplier, mining swing speed,
	# never dagger speed. Lilith regression (Micheal).
	var ResourceNode := load("res://game/resource_node.gd")
	var gold_node: Node3D = ResourceNode.new()
	gold_node.setup("gold", null, 20)
	check("gold node weak to mine, not slash",
		float(gold_node.health_node.multipliers["mine"]) == 3.0
		and float(gold_node.health_node.multipliers["slash"]) < 1.0,
		gold_node.health_node.multipliers)
	gold_node.free()
	var main_script := load("res://game/main.gd")
	check("gold in mining node kinds",
		"gold" in main_script.MINING_NODE_KINDS
		and "rock" in main_script.MINING_NODE_KINDS
		and "iron" in main_script.MINING_NODE_KINDS)

	# Hub: store panel holds offers + Rewards button only; the
	# ad list lives on its own scrollable page.
	var hub: Node = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	hub._toggle_gem_store()
	await process_frame
	await process_frame
	check("gem store opens, rewards page hidden",
		hub._gem_store.visible and not hub._gem_rewards_page.visible)
	var rewards_b: Button = hub._gem_ad_buttons.get("rewards")
	check("rewards button on store panel",
		rewards_b != null and hub._gem_store.is_ancestor_of(rewards_b)
		and rewards_b.text.contains("Rewards"))
	var stuffed := false
	for placement in hub.GEM_REWARD_PLACEMENTS:
		var b: Button = hub._gem_ad_buttons.get(placement)
		if b == null or hub._gem_store.is_ancestor_of(b) \
				or not hub._gem_rewards_page.is_ancestor_of(b) \
				or not hub._gem_rewards_scroll.is_ancestor_of(b):
			stuffed = true
	check("all five ad options on rewards page scroll, none in store",
		not stuffed and hub.GEM_REWARD_PLACEMENTS.size() == 5)
	rewards_b.pressed.emit()
	await process_frame
	await process_frame
	await process_frame
	check("rewards button opens separate page",
		hub._gem_rewards_page.visible and not hub._gem_store.visible)
	var bar: VScrollBar = hub._gem_rewards_scroll.get_v_scroll_bar()
	check("rewards list actually scrolls",
		bar.max_value > bar.page and bar.page > 0.0,
		[bar.max_value, bar.page])
	hub._gem_rewards_scroll.scroll_vertical = int(bar.max_value)
	await process_frame
	await process_frame
	var last_b: Button = hub._gem_ad_buttons["gemstore_meals"]
	var scroll_rect: Rect2 = hub._gem_rewards_scroll.get_global_rect()
	var last_rect: Rect2 = last_b.get_global_rect()
	check("scroll reaches last ad option",
		scroll_rect.intersects(last_rect)
		and last_b.text.contains("Meal"),
		[scroll_rect, last_rect, last_b.text])
	var back_b: Button = hub._gem_rewards_page.find_child("RewardsBack", true, false)
	back_b.pressed.emit()
	await process_frame
	check("back returns to gem store",
		hub._gem_store.visible and not hub._gem_rewards_page.visible)
	hub._toggle_gem_store()
	await process_frame
	check("toggle closes store and rewards page",
		not hub._gem_store.visible and not hub._gem_rewards_page.visible)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

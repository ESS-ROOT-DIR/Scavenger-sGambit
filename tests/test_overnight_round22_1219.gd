extends SceneTree
## Overnight round twenty-two: scatter plan band,
## stealth-kill resets vanish, sanctuary/hearth/flash
## ally heal parity, prestige gift id, unknown
## consumable ids, ad boost cached water, results
## claimable, crafted stat, future ad/berry clamp,
## creator swatch clip, hub box math.
## Positive controls paired.
const Meta := preload("res://game/meta.gd")
const Kit := preload(
	"res://addons/rival_class_abilities/rival_class_abilities.gd")
const AutoLevels := preload("res://game/auto_levels.gd")
const AdRewards := preload("res://game/ad_rewards.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

class FakeHealth:
	extends RefCounted
	var health := 50.0
	var max_health := 100.0
	var shield := 0.0
	var team := "rival"
	var invulnerable := false
	var hits: Array = []
	func take_hit(hit: Dictionary) -> void:
		hits.append(hit)
	func add_shield(a: float, _source: String = "") -> void:
		shield += a
	func grant_bubble(a: float, _source: String = "") -> void:
		shield += a
	func top_up_bubble(cap: float, _source: String = "") -> void:
		shield = maxf(shield, cap)
	func add_bubble_no_regen(a: float, _source: String = "") -> void:
		shield += a

class FakeBrain:
	extends RefCounted
	var enabled := true

class FakeBody:
	extends CharacterBody3D
	var alive := true
	var kind := ""
	var rival_name := "Fake"
	var facing := Vector3(0, 0, -1)
	var brain := FakeBrain.new()
	var health_node := FakeHealth.new()
	func refresh_label() -> void:
		pass

func body_at(x: float) -> FakeBody:
	var b := FakeBody.new()
	root.add_child(b)
	b.position = Vector3(x, 0.0, 0.0)
	return b

func rival_at(x: float, arch: String, level: int) -> FakeBody:
	var r := body_at(x)
	r.set_meta("archetype", arch)
	r.set_meta("level", level)
	return r

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame

	# Scatter band: L5 foe at 8m scatters (9m dispatch),
	# control L4 does not, control close foe traps.
	var p: Dictionary = Kit.plan("archer", 5, 8.0, 1.0, "enemy")
	check("archer L5 scatter plan at 8m",
		str(p.get("action", "")) == "scatter", p)
	p = Kit.plan("archer", 4, 8.0, 1.0, "enemy")
	check("control archer L4 no scatter at 8m",
		str(p.get("action", "")) != "scatter", p)
	p = Kit.plan("archer", 5, 4.0, 1.0, "enemy")
	check("control archer close foe still traps",
		str(p.get("action", "")) == "trap", p)

	# Hearth ally heal: rival Vesta hearth heals ally
	# rival in 4.5m 20% + bubble, spares far ally.
	var vesta := rival_at(0.0, "healer", 5)
	var ally := body_at(3.0)
	var far_ally := body_at(9.0)
	var foe := body_at(3.5)
	var zones: Array = []
	var hooks := {
		"foe_candidates": func(_r: Node3D) -> Array:
			return [foe],
		"ally_candidates": func(_r: Node3D) -> Array:
			return [ally, far_ally],
		"disposition": func(_r: Node3D) -> String:
			return "enemy",
		"ring": func(_at: Vector3, _c: Color, _r: float) -> void:
			pass,
		"burst": func(_at: Vector3, _c: Color, _n: int,
				_s: float) -> void: pass,
		"add_zone": func(zone: Dictionary) -> void:
			zones.append(zone),
		"shield": func(body: Node3D, amount: float) -> void:
			body.health_node.add_shield(amount),
		"auto_effect": func(arch: String, level: int,
				key: String) -> float:
			return AutoLevels.effect(arch, level, key),
		"weapon_damage": func(_r: Node3D) -> float: return 10.0,
		"parent": root,
	}
	Kit.fire(vesta, "healer", hooks)
	check("rival hearth heals ally 20 and bubbles",
		ally.health_node.health == 70.0
		and ally.health_node.shield >= 50.0,
		[ally.health_node.health, ally.health_node.shield])
	check("control far ally unhealed",
		far_ally.health_node.health == 50.0)
	check("control foe unhealed by hearth",
		foe.health_node.health == 50.0)

	# Flash ally heal: rival Hyperion flash heals ally
	# 20% + bubble in radius, foe stunned not healed.
	var sol := rival_at(0.0, "starfall", 5)
	var ally2 := body_at(5.0)
	var foe2 := body_at(5.0)
	hooks["foe_candidates"] = func(_r: Node3D) -> Array:
		return [foe2]
	hooks["ally_candidates"] = func(_r: Node3D) -> Array:
		return [ally2]
	hooks["spin_radius"] = 10.0
	hooks["spin_heal_frac"] = 0.20
	hooks["spin_bubble_frac"] = 0.20
	hooks["spin_stun"] = 5.0
	Kit.fire(sol, "starfall", hooks)
	check("rival flash heals ally 20 and bubbles",
		ally2.health_node.health == 70.0
		and ally2.health_node.shield >= 20.0,
		[ally2.health_node.health, ally2.health_node.shield])
	check("control flash foe unhealed",
		foe2.health_node.health == 50.0)

	# Gift id migration + unknown consumables cleaned.
	var m = Meta.new()
	m.apply_parsed({"farm_wipe_v": 2, "gift_field_v": 3,
		"gift_stock": {"gilded_heartseed": 2, "heartseed": 1,
			"junk_gift": 5},
		"food_items": [{"tier": "basic", "rarity": "grey",
			"affixes": []},
			{"tier": "junk_food", "rarity": "grey",
				"affixes": []}],
		"recipe_items": [{"id": "herb_meal", "rarity": "grey",
			"affixes": []},
			{"id": "junk_recipe", "rarity": "grey",
				"affixes": []}],
		"potion_items": [{"id": "battle_elixir",
			"rarity": "grey", "affixes": []},
			{"id": "junk_potion", "rarity": "grey",
				"affixes": []}],
		"active_food": "junk_food",
		"active_recipe": "junk_recipe",
		"berry_picked": {"0": 9999999999, "1": 1000}})
	check("gilded heartseed migrates to heartseed",
		int(m.gift_stock.get("heartseed", 0)) == 3
		and not m.gift_stock.has("gilded_heartseed")
		and not m.gift_stock.has("junk_gift"), m.gift_stock)
	check("unknown consumable items dropped, known kept",
		m.food_items.size() == 1 and m.recipe_items.size() == 1
		and m.potion_items.size() == 1 and m.potions == 1,
		[m.food_items, m.recipe_items, m.potion_items])
	check("unknown active food/recipe cleared",
		m.active_food == "" and m.active_recipe == "",
		[m.active_food, m.active_recipe])
	var now := int(Time.get_unix_time_from_system())
	check("future berry timer clamped to now",
		int(m.berry_picked.get("0", 0)) <= now
		and int(m.berry_picked.get("1", 0)) == 1000,
		m.berry_picked)

	# Future ad state clamped: claim not bricked.
	var future_day := Time.get_date_string_from_unix_time(
		now + 86400 * 30)
	var cleaned: Dictionary = AdRewards.clean_state({
		"day": future_day, "counts": {},
		"last": {"farm_gold": now + 86400 * 30},
		"impressions": [], "last_claim_unix": now + 86400 * 30})
	check("future ad day/last clamped",
		str(cleaned.get("day", "")) <= Time.get_date_string_from_system()
		and int(cleaned["last"].get("farm_gold", 0)) <= now
		and int(cleaned.get("last_claim_unix", 0)) <= now,
		cleaned)

	# Ad boost cached water: expired boost in hub, new
	# claim recaches current can, expiry restores it.
	var bm = Meta.new()
	bm.water_can = 3
	bm.ad_boost_cached_water = 7
	bm.ad_boost_until = now - 10
	var claim: Dictionary = bm.claim_ad_reward(
		"gemstore_boost", "hub", "sdk:round22-boost", now)
	check("boost claim pays and recaches current can",
		bool(claim.get("ok", false))
		and bm.ad_boost_cached_water == 3,
		[claim, bm.ad_boost_cached_water])
	bm.ad_boost_until = now - 1
	bm.ad_boost_tick()
	check("boost expiry restores recached can",
		bm.water_can == 3, bm.water_can)

	# Source-level wiring checks (behavior seams in main
	# scenes are phone-verified; these pin the seams).
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("crafted stat increments on craft seams",
		main_src.count("_stats[\"crafted\"]") >= 4)
	check("stealth kill reset wired player and rival",
		main_src.find("stealth_kill_stamp") >= 0
		and main_src.find("nightmare_veil") >= 0)
	check("results ad button uses claimable predicate",
		main_src.find("ad_claimable(pid)") >= 0)
	var farm_src := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	check("prestige gift grants catalog heartseed id",
		farm_src.find("gift_stock[\"gilded_heartseed\"]") < 0
		and farm_src.find("gift_stock[\"heartseed\"]") >= 0)
	var hub_src := FileAccess.get_file_as_string(
		"res://game/hub.gd")
	check("hub secondary box math uses 48px rows",
		hub_src.find("secondary_count * 48") >= 0)
	var creator_src := FileAccess.get_file_as_string(
		"res://addons/character_creator/character_creator.gd")
	check("creator swatch grid fits scroll width",
		creator_src.find("swatches.columns = 6") >= 0)
	var kit_src := FileAccess.get_file_as_string(
		"res://addons/ui_kit/ui_kit.gd")
	check("ui_kit scrollbar is fat 48",
		kit_src.find("\"scrollbar_width\": 48") >= 0)

	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)

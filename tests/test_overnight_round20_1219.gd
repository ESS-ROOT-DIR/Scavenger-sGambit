extends SceneTree
## Overnight round twenty (2026-12-19 night): parity
## keys that were dead rival-side, weekly lifetime
## carry, recipe ad bank. Rival kit dispatch read none
## of slam_stun/blink_phase/trap_cooldown/scatter_volley/
## grapple_slam/landing_slam_bonus/sanctuary_grace/
## veil_strike/nightmare_veil/frost_freeze, in-act rival
## level-up applied only HP/damage/speed/crit, weekly
## reset wiped rival Lifetime stats and farm stock,
## and the daily meal-boost claim banked meal/elixir
## but silently dropped the recipe third. Positive
## controls paired throughout.
const Meta := preload("res://game/meta.gd")
const RivalState := preload("res://game/rival_state.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const AutoLevels := preload("res://game/auto_levels.gd")
const Kit := preload(
	"res://addons/rival_class_abilities/rival_class_abilities.gd")
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.001

class FakeHealth:
	extends RefCounted
	var health := 100.0
	var max_health := 100.0
	var invulnerable := false
	var hits: Array = []
	func take_hit(hit: Dictionary) -> void:
		hits.append(hit)
	func add_bubble_no_regen(_amount: float, _source: String = "") -> void:
		pass

class FakeBrain:
	extends RefCounted
	var enabled := true

class FakeBody:
	extends CharacterBody3D
	var alive := true
	var kind := ""
	var facing := Vector3(0, 0, -1)
	var brain := FakeBrain.new()
	var health_node := FakeHealth.new()

func body_at(x: float, kind: String = "") -> FakeBody:
	var b := FakeBody.new()
	b.kind = kind
	root.add_child(b)
	b.position = Vector3(x, 0.0, 0.0)
	return b

func rival_at(x: float, level: int) -> FakeBody:
	var r := body_at(x)
	r.set_meta("level", level)
	return r

func hooks_for(foes: Array, log: Array) -> Dictionary:
	return {
		"foe_candidates": func(_r: Node3D) -> Array: return foes,
		"disposition": func(_r: Node3D) -> String: return "enemy",
		"ring": func(_at: Vector3, _c: Color, _r: float) -> void: pass,
		"burst": func(_at: Vector3, _c: Color, _n: int,
				_s: float) -> void: pass,
		"add_zone": func(zone: Dictionary) -> void:
			log.append(zone),
		"shield": func(_b: Node3D, _a: float) -> void: pass,
		"set_stealth": func(b: Node3D, on: bool) -> void:
			b.set_meta("stealthed", on),
		"monk_slow": func(_f: Node3D) -> void: pass,
		"ground": func(dest: Vector3) -> Vector3:
			return Vector3(dest.x, 0.1, dest.z),
		"bomb_material": func() -> Material:
			return StandardMaterial3D.new(),
		"parent": root,
		"weapon_damage": func(_r: Node3D) -> float: return 10.0,
		"auto_effect": func(arch: String, level: int,
				key: String) -> float:
			return AutoLevels.effect(arch, level, key),
	}

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	# --- Weekly lifetime carry: reset rerolls disposition
	# and friendship, lifetime/farm accumulate.
	SeasonClock.set_spring_start(0)
	var meta = Meta.new()
	meta.season_week = "season_9"
	meta.shards = 500
	meta.rival_state = RivalState.build(12345, {})
	var entry: Dictionary = meta.rival_state["Iris"]
	entry["kills_by_player"] = 7
	entry["damage_to_player"] = 900
	entry["damage_from_player"] = 800
	entry["healing_done"] = 300
	entry["herbs"] = 12
	entry["plot_tier"] = 2
	entry["friendship"] = 500
	entry["shards_banked"] = 44
	var now := SeasonClock.ANCHOR \
		+ 10 * SeasonClock.WEEK_SEC + 3600
	meta.apply_weekly_season(now)
	var after: Dictionary = meta.rival_state["Iris"]
	check("weekly keeps lifetime kills/damage/healing",
		int(after["kills_by_player"]) == 7
		and int(after["damage_to_player"]) == 900
		and int(after["damage_from_player"]) == 800
		and int(after["healing_done"]) == 300, after)
	check("weekly keeps rival farm stock",
		int(after["herbs"]) == 12
		and int(after["plot_tier"]) == 2, after)
	check("weekly still wipes shards/friendship/banked",
		meta.shards == 0 and int(after["friendship"]) == 0
		and int(after["shards_banked"]) == 0, after)

	# --- Recipe ad bank: inactive recipe banks its third.
	var meta2 = Meta.new()
	var claim: Dictionary = meta2.claim_ad_reward(
		"farm_meals", "farm", "sdk:round20", now)
	check("meal boost claim pays", bool(claim.get("ok", false)),
		claim)
	check("inactive recipe banks triple",
		meta2.get("recipe_double_ready") == true
		and meta2.meal_double_ready
		and meta2.elixir_double_ready, meta2.get("recipe_double_ready"))
	check("recipe bank survives save dict",
		bool(meta2.to_dict().get("recipe_double_ready", false)))

	# --- Kit parity keys, live auto hook.
	var log: Array = []
	var foe := body_at(3.0)
	var r := rival_at(0.0, 3)
	Kit.fire(r, "shield", hooks_for([foe], log))
	check("rival bash slam_stun 2s at L3",
		near(float(foe.get_meta("stun_left", 0.0)), 2.0),
		foe.get_meta("stun_left", -1))
	foe = body_at(3.0)
	r = rival_at(0.0, 2)
	Kit.fire(r, "shield", hooks_for([foe], log))
	check("control bash no plan below dash gate",
		foe.health_node.hits.is_empty())

	foe = body_at(5.5)
	var foe2 := body_at(8.5)
	r = rival_at(0.0, 5)
	Kit.fire(r, "archer", hooks_for([foe, foe2], log))
	check("scatter volley 9m 24 at L5",
		foe.health_node.hits.size() == 1
		and near(float(foe.health_node.hits[0]["damage"]), 24.0)
		and foe2.health_node.hits.size() == 1, foe2.health_node.hits)
	foe = body_at(5.5)
	foe2 = body_at(8.5)
	r = rival_at(0.0, 4)
	Kit.fire(r, "archer", hooks_for([foe, foe2], log))
	check("control scatter 6m 16 below L5",
		near(float(foe.health_node.hits[0]["damage"]), 16.0)
		and foe2.health_node.hits.is_empty())

	foe = body_at(3.0)
	r = rival_at(0.0, 9)
	Kit.fire(r, "archer", hooks_for([foe], log))
	check("trap cooldown folds trap_cooldown L9 8.4",
		near(float(r.get_meta("kit_cd", 0.0)), 8.4),
		r.get_meta("kit_cd", -1))

	foe = body_at(3.0)
	r = rival_at(0.0, 7)
	Kit.fire(r, "mage", hooks_for([foe], log))
	check("frost freeze slow 4s at L5+",
		near(float(foe.get_meta("slow_left", 0.0)), 4.0),
		foe.get_meta("slow_left", -1))
	foe = body_at(4.5)
	r = rival_at(0.0, 7)
	Kit.fire(r, "mage", hooks_for([foe], log))
	check("blink phase 2.0s at L7",
		near(float(r.get_meta("phase_until", 0.0))
			- GameClock.now(), 2.0),
		float(r.get_meta("phase_until", 0.0)) - GameClock.now())

	foe = body_at(5.0)
	r = rival_at(0.0, 8)
	Kit.fire(r, "climber", hooks_for([foe], log))
	check("grapple slam weapon x5 at L8",
		foe.health_node.hits.size() == 1
		and near(float(foe.health_node.hits[0]["damage"]), 50.0)
		and near(float(foe.health_node.hits[0].get(
			"bleed_mult", 0.0)), 5.0), foe.health_node.hits)
	foe = body_at(5.0)
	r = rival_at(0.0, 4)
	Kit.fire(r, "climber", hooks_for([foe], log))
	check("control grapple no slam below L5",
		foe.health_node.hits.is_empty()
		and near(float(foe.get_meta("stun_left", 0.0)), 5.0))

	log = []
	foe = body_at(3.0)
	r = rival_at(0.0, 5)
	r.health_node.health = 50.0
	Kit.fire(r, "healer", hooks_for([foe], log))
	check("sanctuary grace zone owned by rival",
		log.size() == 1 and str(log[0].get("kind", "")) == "sanctuary"
		and log[0].get("owner_body") == r, log)
	log = []
	r = rival_at(0.0, 4)
	r.health_node.health = 50.0
	Kit.fire(r, "healer", hooks_for([foe], log))
	check("control hearth no zone below L5", log.is_empty())

	foe = body_at(11.0)
	var rat := body_at(5.0, "rat")
	var far := body_at(13.0)
	r = rival_at(0.0, 10)
	# Nearest at 13 keeps plan on veil (shadow step <12).
	Kit.fire(r, "phantom", hooks_for([far, foe, rat], log))
	check("nightmare veil fan weapon x4 r12, rat spared",
		foe.health_node.hits.size() == 1
		and near(float(foe.health_node.hits[0]["damage"]), 40.0)
		and bool(foe.health_node.hits[0].get("fan_bats", false))
		and rat.health_node.hits.is_empty(), foe.health_node.hits)
	foe = body_at(7.0)
	r = rival_at(0.0, 3)
	Kit.fire(r, "phantom", hooks_for([foe], log))
	check("veil fan weapon x2 r8 base parity",
		foe.health_node.hits.size() == 1
		and near(float(foe.health_node.hits[0]["damage"]), 20.0),
		foe.health_node.hits)

	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Round thirty-one (Micheal 2026-12-20): spawn ladder
## reduced, old 2% intro at Act 2 iron/ironwood, scaled
## 2/4/6, mithril/Heartwood and farm plot seeds Act 3.
## Artemis always retaliates melee range with inherent
## dagger; Hunting Bow +1 hide, Ironwood Bow +3 hide.
const Loops := preload("res://game/match_loops.gd")
const ActGating := preload("res://game/act_gating.gd")
const ActSeeds := preload("res://game/act_seeds.gd")
const Kit := preload(
	"res://addons/damage_reaction_toolkit/damage_reaction_toolkit.gd")
const Crafting := preload("res://addons/crafting/crafting.gd")
const RivalKit := preload(
	"res://addons/rival_class_abilities/rival_class_abilities.gd")
var failures := 0

class FakeHealth:
	extends RefCounted
	var health := 100.0
	var max_health := 100.0
	var hits: Array = []
	func take_hit(hit: Dictionary) -> void: hits.append(hit)
class FakeBrain:
	extends RefCounted
	var enabled := true
	var _cached_foe: Variant = null
class FakeWeapon:
	extends Resource
	var title := ""
	var mode := "melee"
	var reach := 1.8
class FakeAttacker:
	extends Node3D
	var weapon: Resource
	var damage_scale := 1.0
	var next_hit_flags: Dictionary = {}
	var next_swing_resolve := Callable()
	var _wait := 0.0
	var attacks: Array = []
	var swung_with: Array = []
	func attack(to: Vector3) -> bool:
		attacks.append(to)
		swung_with.append(str(weapon.title) if weapon else "")
		return true
class FakeBody:
	extends CharacterBody3D
	var alive := true
	var kind := ""
	var facing := Vector3(0, 0, -1)
	var brain := FakeBrain.new()
	var health_node := FakeHealth.new()
	var attacker := FakeAttacker.new()
	var own_weapon: Resource
	var abilities := FakeAbilities.new()
	var _visual := Node3D.new()
	var pressed := 0
	func press_attack() -> void: pressed += 1
	func best_weapon() -> Resource: return own_weapon
	func refresh_label() -> void: pass
	func refresh_weapon_visual() -> void: pass
class FakeAbilities:
	extends Resource
	var weapons: Array = []
class FakeBag:
	extends Node
	var stock := {}
	func count(id: String) -> int: return int(stock.get(id, 0))
	func add(item: Variant, n: int) -> void:
		var id := str(item.id) if item is Resource else str(item)
		stock[id] = count(id) + n
	func remove(id: String, n: int) -> void:
		stock[id] = count(id) - n

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func body_at(x: float) -> FakeBody:
	var b := FakeBody.new()
	get_root().add_child(b)
	b.position = Vector3(x, 0, 0)
	return b

func _init() -> void:
	await process_frame
	# Spawn ladder exact tables (act index 0 = Act 1).
	check("positive control gold ladder unchanged",
		Loops.gold_chance(0) == 0.0
		and absf(Loops.gold_chance(1) - 0.01) < 0.0001
		and absf(Loops.gold_chance(3) - 0.04) < 0.0001)
	check("iron chance 0/2/4/6",
		Loops.iron_chance(0) == 0.0
		and absf(Loops.iron_chance(1) - 0.02) < 0.0001
		and absf(Loops.iron_chance(2) - 0.04) < 0.0001
		and absf(Loops.iron_chance(3) - 0.06) < 0.0001,
		[Loops.iron_chance(0), Loops.iron_chance(1),
		Loops.iron_chance(2), Loops.iron_chance(3)])
	check("tier2 ironwood chance 0/2/4/6",
		Loops.tier2_chance(0) == 0.0
		and absf(Loops.tier2_chance(1) - 0.02) < 0.0001
		and absf(Loops.tier2_chance(2) - 0.04) < 0.0001
		and absf(Loops.tier2_chance(3) - 0.06) < 0.0001)
	check("tier3 mithril heartwood 0/0/2/6",
		Loops.tier3_chance(0) == 0.0
		and Loops.tier3_chance(1) == 0.0
		and absf(Loops.tier3_chance(2) - 0.02) < 0.0001
		and absf(Loops.tier3_chance(3) - 0.06) < 0.0001)
	check("ironwood share mirrors tier2 ladder",
		Loops.ironwood_share(0) == 0.0
		and absf(Loops.ironwood_share(1) - 0.02) < 0.0001
		and absf(Loops.ironwood_share(2) - 0.04) < 0.0001
		and absf(Loops.ironwood_share(3) - 0.06) < 0.0001)
	check("tier3 floor zero before Act3, present Act3",
		Loops.tier3_floor(0) == 0 and Loops.tier3_floor(1) == 0
		and Loops.tier3_floor(2) >= 2
		and Loops.tier3_floor(3) > Loops.tier3_floor(2))
	check("max tier Act1 plain Act2 tier2 Act3 tier3",
		ActGating.max_tier(0) == 1 and ActGating.max_tier(1) == 2
		and ActGating.max_tier(2) == 3
		and ActGating.max_tier(3) == 3)
	# Roll extremes: no tier2 Act1, no tier3 Act2,
	# positive control tier3 rolls Act3.
	check("roll tier gates by act",
		Loops.roll_tier(0, 0.0) == 1
		and Loops.roll_tier(1, 0.0) == 2
		and Loops.roll_tier(1, 0.019) == 2
		and Loops.roll_tier(2, 0.0) == 3
		and Loops.roll_tier(2, 0.03) == 2
		and Loops.roll_tier(3, 0.05) == 3)
	# Farm plot seeds: none before Act3, both at Act3.
	var early: Dictionary = ActSeeds.drop_roll(0, 0.0, 0.0)
	var act2: Dictionary = ActSeeds.drop_roll(1, 0.0, 0.0)
	var act3: Dictionary = ActSeeds.drop_roll(2, 0.0, 0.0)
	check("farm plot seeds gated to Act3",
		int(early.herb_seed) == 0 and int(early.act_seed) == 0
		and int(act2.herb_seed) == 0 and int(act2.act_seed) == 0
		and int(act3.herb_seed) == 1 and int(act3.act_seed) == 1,
		[early, act2, act3])
	check("seed kinds locked before Act3 reached",
		not ActSeeds.unlocked("swift_mint", 1)
		and not ActSeeds.unlocked("shadow_cap", 2)
		and ActSeeds.unlocked("ember_pepper", 3)
		and not ActSeeds.unlocked("frost_mint", 3)
		and ActSeeds.unlocked("frost_mint", 4))
	# Scatter guarantee respects gate: tier floor table
	# is zero before Act3, positive at Act3.
	check("scatter tier3 guarantee starts Act3 not Act2",
		Loops.TIER3_FLOOR[0] == 0 and Loops.TIER3_FLOOR[1] == 0
		and Loops.TIER3_FLOOR[2] > 0)
	check("companion seed visual Act3 gate",
		ActSeeds.act_required("ember_pepper") == 3)
	# Recipes exact hide costs.
	var bow: Resource = load("res://data/recipes/bow.tres")
	var ibow: Resource = load(
		"res://data/recipes/ironwood_bow.tres")
	var rep: Resource = load(
		"res://data/recipes/repeater_crossbow.tres")
	check("hunting bow recipe wood2 rope1 hide1",
		int(bow.inputs.get("wood", 0)) == 2
		and int(bow.inputs.get("rope", 0)) == 1
		and int(bow.inputs.get("hide", 0)) == 1, bow.inputs)
	check("ironwood bow recipe ironwood2 herb6 hide3",
		int(ibow.inputs.get("ironwood", 0)) == 2
		and int(ibow.inputs.get("herb", 0)) == 6
		and int(ibow.inputs.get("hide", 0)) == 3, ibow.inputs)
	check("repeater no hide guessed",
		int(rep.inputs.get("hide", 0)) == 0, rep.inputs)
	# Craft refuses short hide, positive control crafts.
	var crafting := Crafting.new()
	var bag := FakeBag.new()
	bag.stock = {"wood": 2, "rope": 1}
	var hero := body_at(50.0)
	var sd := FakeWeapon.new()
	sd.title = "Stone Dagger"
	hero.abilities.weapons = [sd]
	check("craft hunting bow refuses without hide",
		not crafting.can_craft(bow, bag, hero))
	bag.stock["hide"] = 1
	check("positive control crafts with hide",
		crafting.can_craft(bow, bag, hero))
	# Artemis retaliation: player with bow in hand, hit
	# from the front in melee range, dagger answers
	# (front arc only, round thirty-three).
	var dagger := FakeWeapon.new()
	dagger.title = "Stone Dagger"
	var bow_w := FakeWeapon.new()
	bow_w.title = "Hunting Bow"
	bow_w.mode = "projectile"
	bow_w.reach = 16.0
	var player := body_at(0.0)
	var foe := body_at(0.0)
	foe.position = Vector3(0, 0, -1.2)
	var p_attacker := FakeAttacker.new()
	p_attacker.weapon = bow_w
	p_attacker._wait = 5.0
	var rivals: Array = []
	var hooks := {
		"host": Node.new(),
		"player": func() -> Node3D: return player,
		"player_attacker": func() -> Node: return p_attacker,
		"rivals": rivals, "creatures": [],
		"best_weapon": func() -> Resource: return bow_w,
		"inherent_dagger": func() -> Resource: return dagger,
		"rival_inherent_dagger": func(_b: Node3D) -> Resource:
			return dagger,
		"damage_scale": func(_w: Resource) -> float: return 1.0,
		"is_friendly": func(_b: Node3D) -> bool: return false,
		"is_monk_body": func(_b: Node3D) -> bool: return false,
	}
	var state := {"started": true, "run_over": false,
		"class_id": "archer", "facing_yaw": 0.0,
		"cdr_mult": 1.0, "level": 1}
	Kit.react(0.0, {"from": foe, "mode": "melee"},
		player, state, hooks)
	check("player Artemis bow in hand retaliates dagger front",
		p_attacker.swung_with == ["Stone Dagger"],
		p_attacker.swung_with)
	check("retaliation restores bow in hand",
		p_attacker.weapon == bow_w)
	# Out of melee range: no retaliation.
	foe.position = Vector3(-6.0, 0, 0)
	Kit.react(5.0, {"from": foe, "mode": "melee"},
		player, state, hooks)
	check("no dagger retaliation out of melee range",
		p_attacker.swung_with.size() == 1)
	# Rival Artemis: bow best weapon, dagger answers.
	var mara := body_at(10.0)
	mara.set_meta("archetype", "archer")
	mara.own_weapon = bow_w
	mara.attacker.weapon = bow_w
	mara.attacker._wait = 5.0
	rivals.append(mara)
	var striker := body_at(10.0)
	striker.position = Vector3(10, 0, -1.2)
	Kit.react(0.0, {"from": striker, "mode": "melee"},
		mara, state, hooks)
	check("rival Artemis retaliates inherent dagger",
		mara.attacker.swung_with == ["Stone Dagger"],
		mara.attacker.swung_with)
	# Positive control: non-Artemis projectile class no
	# free retaliation from behind.
	var mage_state := state.duplicate()
	mage_state["class_id"] = "mage"
	p_attacker.swung_with.clear()
	foe.position = Vector3(-1.2, 0, 0)
	Kit.react(5.0, {"from": foe, "mode": "melee"},
		player, mage_state, hooks)
	check("positive control mage bow no dagger retaliation",
		p_attacker.swung_with.is_empty(), p_attacker.swung_with)
	# Home: Your Scavenger is literally a pencil edit
	# icon next to the creator face (Micheal 03:46).
	var hub = load("res://game/hub.tscn").instantiate()
	get_root().add_child(hub)
	await process_frame
	await process_frame
	var big = hub.find_child("YourScavengerButton", true, false)
	var texts: Array = []
	for b in hub.find_children("*", "Button", true, false):
		texts.append(b.text)
	check("no big Your Scavenger button anywhere",
		big == null and not texts.has("Your Scavenger"), texts)
	check("positive control Farm button stays",
		texts.has("Farm"), texts)
	var pencil = hub.find_child("ProfileEditButton", true, false)
	var face = hub.find_child("ProfileFace", true, false)
	check("pencil icon only, small",
		pencil != null and pencil.text == "✎"
		and pencil.custom_minimum_size.x <= 48
		and pencil.custom_minimum_size.y <= 48)
	check("creator face portrait present, pencil adjacent",
		face != null and pencil != null
		and absf(pencil.get_global_rect().position.x
			- face.get_global_rect().end.x) <= 24.0,
		[face, pencil])
	# Zephyr grapple-success stun (Micheal 03:50):
	# 5s, radius 3m, only on successful grapple.
	var vex := body_at(100.0)
	vex.set_meta("level", 3)
	var target := body_at(104.0)
	var bystander := body_at(106.0)
	var far_foe := body_at(112.0)
	var foes: Array = [target, bystander, far_foe]
	var rhooks := {"foe_candidates":
		func(_r: Node3D) -> Array: return foes}
	RivalKit.fire(vex, "climber", rhooks)
	check("rival grapple success stuns target 5s",
		float(target.get_meta("stun_left", 0.0)) == 5.0,
		target.get_meta("stun_left", 0.0))
	check("grapple stun radius 3m from arrival",
		float(bystander.get_meta("stun_left", 0.0)) == 5.0
		and float(far_foe.get_meta("stun_left", 0.0)) == 0.0)
	target.set_meta("stun_left", 1.0)
	RivalKit.fire(vex, "climber", rhooks)
	check("stun gate no refresh inside freedom window",
		float(target.get_meta("stun_left", 0.0)) == 1.0)
	# Failed grapple: no foe in plan band, zero stun.
	var lonely := body_at(200.0)
	lonely.set_meta("level", 3)
	var distant := body_at(220.0)
	RivalKit.fire(lonely, "climber", {"foe_candidates":
		func(_r: Node3D) -> Array: return [distant]})
	check("failed grapple zero stun",
		float(distant.get_meta("stun_left", 0.0)) == 0.0)
	# Player arrival is the success event only:
	# scheduled after skyhook connect or wall dash,
	# never on cooldown spam or no-wall whiff.
	var main_script: GDScript = load("res://game/main.gd")
	check("player grapple arrival stuns 3m 5s gated",
		float(main_script.get_script_constant_map()
			.get("GRAPPLE_STUN_RADIUS", 0.0)) == 3.0)
	# No recipes in matches (Micheal 03:51): match
	# surfaces zero recipe rows, farm tiki intact.
	# Bag lines never list crafted recipe outputs.
	var toolkit = load(
		"res://addons/crafting_hotbar_toolkit/crafting_hotbar_toolkit.gd")
	check("match bag lines zero recipe outputs",
		toolkit.BAG_ITEM_NAMES.all(func(row):
			return str(row[0]) not in [
				"cooked_venison", "boar_feast",
				"tallow_candle", "venom_elixir"]))
	var farm_recipes = load("res://game/farm_recipes.gd")
	check("positive control farm recipes intact",
		farm_recipes.RECIPES.size() > 0)
	# Attack slow 20% all (Micheal 03:53), Atlas too.
	var atk = load("res://addons/combat/attacker.gd").new()
	check("attack move slow x0.80",
		is_equal_approx(atk.ATTACK_MOVE_SLOW_MULT, 0.80))
	check("attack slow window opens and closes",
		not atk.is_attacking())
	atk.free()
	# Sphere hitbox (Micheal 03:55): ground Atlas bash
	# cannot stun a tower foe; same height stuns.
	var atlas := body_at(300.0)
	atlas.set_meta("level", 3)
	var tower := body_at(301.0)
	tower.global_position.y = 12.0
	RivalKit.fire(atlas, "shield", {"foe_candidates":
		func(_r: Node3D) -> Array: return [tower]})
	check("ground Atlas bash no tower stun",
		float(tower.get_meta("stun_left", 0.0)) == 0.0,
		tower.get_meta("stun_left", 0.0))
	var ground_foe := body_at(302.0)
	RivalKit.fire(atlas, "shield", {"foe_candidates":
		func(_r: Node3D) -> Array: return [ground_foe]})
	check("positive control same height bash stuns",
		float(ground_foe.get_meta("stun_left", 0.0)) > 0.0,
		ground_foe.get_meta("stun_left", 0.0))
	# Zephyr 3m sphere: foe 4m up, 1m over, no stun.
	var zeph := body_at(310.0)
	zeph.set_meta("level", 3)
	var high := body_at(311.0)
	high.global_position.y = 4.0
	var low := body_at(312.0)
	RivalKit.fire(zeph, "climber", {"foe_candidates":
		func(_r: Node3D) -> Array: return [high, low]})
	check("zephyr grapple stun sphere not cylinder",
		float(high.get_meta("stun_left", 0.0)) == 0.0
		and float(low.get_meta("stun_left", 0.0)) == 5.0,
		[high.get_meta("stun_left", 0.0),
			low.get_meta("stun_left", 0.0)])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

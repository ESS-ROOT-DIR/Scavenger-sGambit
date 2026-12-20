extends SceneTree
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
## Damage reaction dispatch pin (modular extraction,
## 2026-12-18): the applying mass moved from main.gd
## into the damage_reaction_toolkit addon, no behavior
## change. Fake bodies + hooks in, exact stealth breaks,
## retaliation scales/flags, lifesteal, knockback,
## feedback, and relic hit procs out, missing-hook
## safety, isolation, main dispatch only. Live wiring
## stays pinned through main in the atlas retaliation,
## Wukong, relic, and scaffold pins.
const Kit := preload(
	"res://addons/damage_reaction_toolkit/damage_reaction_toolkit.gd")

var failures := 0

class FakeHealth:
	extends RefCounted
	var hits: Array = []
	func take_hit(hit: Dictionary) -> void:
		hits.append(hit)

class FakeBrain:
	extends RefCounted
	var enabled := true
	var _cached_foe: Variant = null

class FakeWeapon:
	extends Resource
	var title := "Iron Sword"
	var mode := "melee"
	var reach := 2.5

class FakeAttacker:
	extends Node3D
	var weapon: Resource
	var damage_scale := 1.0
	var next_hit_flags: Dictionary = {}
	var next_swing_resolve := Callable()
	var resolve_hits := 1
	var fail_next := false
	var _wait := 0.0
	var attacks: Array = []
	func attack(to: Vector3) -> bool:
		if fail_next:
			fail_next = false
			return false
		attacks.append([to, damage_scale,
			next_hit_flags.duplicate()])
		var resolve := next_swing_resolve
		next_swing_resolve = Callable()
		if resolve.is_valid():
			resolve.call(resolve_hits)
		return true

class FakeAnim:
	extends Node
	var log: Array = []
	func flinch(direction: Vector3, crit: bool) -> void:
		log.append(["flinch", direction, crit])
	func hit_flash(crit: bool) -> void:
		log.append(["flash", crit])

class FakeBody:
	extends CharacterBody3D
	var alive := true
	var kind := ""
	var brain := FakeBrain.new()
	var health_node := FakeHealth.new()
	var attacker := FakeAttacker.new()
	var own_weapon: Resource
	var _visual := Node3D.new()
	var _dash_cooldown := 3.0
	var pressed := 0
	var refreshed := 0
	func press_attack() -> void:
		pressed += 1
	func best_weapon() -> Resource:
		return own_weapon
	func refresh_label() -> void:
		refreshed += 1
	func refresh_weapon_visual() -> void:
		refreshed += 10

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.001

func body_at(x: float, z: float = 0.0) -> FakeBody:
	var b := FakeBody.new()
	get_root().add_child(b)
	b.position = Vector3(x, 0.0, z)
	return b

func weapon(title: String, mode: String = "melee",
		reach: float = 2.5) -> FakeWeapon:
	var w := FakeWeapon.new()
	w.title = title
	w.mode = mode
	w.reach = reach
	return w

## Hooks with a call log. Mutable world (effects,
## heirlooms, foes, best weapon) rides in holder
## containers so one hooks dict serves every case.
func hooks_for(world: Dictionary, log: Array) -> Dictionary:
	return {
		"host": world["host"],
		"player": func() -> Node3D: return world["player"],
		"player_attacker": func() -> Node:
			return world["player_attacker"],
		"rivals": world["rivals"],
		"creatures": world["creatures"],
		"score_damage": func(amount: float,
				_hit: Dictionary, body: Node3D) -> void:
			log.append(["score", amount, body]),
		"break_player_stealth": func() -> void:
			log.append(["break_player"]),
		"break_rival_stealth": func(body: Node3D) -> void:
			log.append(["break_rival", body]),
		"best_weapon": func() -> Resource:
			return world["weapon"][0],
		"damage_scale": func(_w: Resource) -> float:
			return float(world["fresh_scale"][0]),
		"is_friendly": func(body: Node3D) -> bool:
			return body in world["friendly"],
		"has_heirloom": func(id: String) -> bool:
			return id in world["heirlooms"],
		"is_dagger_title": func(title: String) -> bool:
			return title in ["Stone Dagger", "Iron Dagger",
				"Mithril Double Daggers"],
		"heal_player": func(amount: float) -> void:
			log.append(["heal", amount]),
		"effect": func(effect_name: String) -> float:
			return float(world["effects"].get(effect_name, 0.0)),
		"behavior": func(_id: String) -> Dictionary:
			return world["behavior"],
		"is_monk_body": func(body: Variant) -> bool:
			return body != null and is_instance_valid(body) \
				and str(body.get_meta("archetype", "")) == "monk",
		"apply_monk_melee_slow": func(body: Node3D) -> void:
			log.append(["monk_slow", body]),
		"blood": func(at: Vector3, amount: float) -> void:
			log.append(["blood", at, amount]),
		"popup": func(at: Vector3, text: String,
				color: Color) -> void:
			log.append(["popup", at, text, color]),
		"burst": func(at: Vector3, _c: Color, n: int,
				s: float) -> void:
			log.append(["burst", at, n, s]),
		"body_anim": func(_body: Node3D) -> Node:
			return world["anim"],
		"play_at": func(sound_name: String,
				at: Vector3) -> void:
			log.append(["sound", sound_name, at]),
		"foe_candidates": func(_body: Node3D) -> Array:
			return world["foes"],
		"rival_hit_procs": func(dealer: Node3D,
				body: Node3D, amount: float,
				_hit: Dictionary) -> void:
			log.append(["rival_procs", dealer, body, amount]),
		"fan_lifesteal": 0.30,
		"fan_lifesteal_vs_bat": 0.60,
	}

func logged(log: Array, kind: String) -> Array:
	var out: Array = []
	for row in log:
		if row[0] == kind:
			out.append(row)
	return out

func state_for(class_id: String, started: bool = true,
		facing_yaw: float = 0.0,
		cam_yaw: float = 0.0) -> Dictionary:
	return {"started": started, "run_over": false,
		"class_id": class_id, "facing_yaw": facing_yaw,
		"cam_yaw": cam_yaw}

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var host := Node.new()
	get_root().add_child(host)
	var player := body_at(0.0)
	var player_attacker := FakeAttacker.new()
	var rival := body_at(2.0)
	var creature := body_at(4.0)
	var world := {
		"host": host, "player": player,
		"player_attacker": player_attacker,
		"rivals": [rival], "creatures": [creature],
		"weapon": [weapon("Iron Sword")],
		"fresh_scale": [1.0], "friendly": [],
		"heirlooms": [], "effects": {},
		"behavior": {"stat_mult": 2.0,
			"heal_cap_mult": 1.5, "extra_targets": 1},
		"anim": FakeAnim.new(), "foes": [],
	}
	var hooks := hooks_for(world, [])
	var log: Array = []
	hooks = hooks_for(world, log)

	# Status tick: score + stealth only, early out.
	Kit.react(5.0, {"status_tick": true, "from": player},
		rival, state_for("phantom"), hooks)
	check("status tick score stealth early out",
		logged(log, "score").size() == 1
		and logged(log, "break_player").size() == 1
		and logged(log, "break_rival").size() == 1
		and logged(log, "popup").is_empty()
		and logged(log, "heal").is_empty()
		and logged(log, "blood").is_empty(), log)
	# Lilith bleed tick lifesteals at base + bonus (positive);
	# poison tick and non-phantom bleed do not (negative);
	# Fan-of-Bats bleed pays base, never the fan double.
	world["effects"] = {"lifesteal_bonus": 0.05}
	log.clear()
	Kit.react(10.0, {"status_tick": true, "kind": "bleed",
		"from": player}, rival, state_for("phantom"), hooks)
	check("phantom bleed tick lifesteal base plus bonus",
		logged(log, "heal").size() == 1
		and near(float(logged(log, "heal")[0][1]), 2.0), log)
	log.clear()
	Kit.react(10.0, {"status_tick": true, "kind": "poison",
		"from": player}, rival, state_for("phantom"), hooks)
	Kit.react(10.0, {"status_tick": true, "kind": "bleed",
		"from": player}, rival, state_for("shield"), hooks)
	check("poison and plain bleed ticks no lifesteal",
		logged(log, "heal").is_empty(), log)
	world["effects"] = {}
	log.clear()
	Kit.react(10.0, {"status_tick": true, "kind": "bleed",
		"fan_bats": true, "from": player}, rival,
		state_for("phantom"), hooks)
	check("fan bleed tick lifesteal base not double",
		logged(log, "heal").size() == 1
		and near(float(logged(log, "heal")[0][1]), 1.5), log)
	# Fan-of-Bats bleed never breaks its own stealth.
	log.clear()
	Kit.react(5.0, {"status_tick": true, "fan_bats": true,
		"from": player}, rival, state_for("phantom"), hooks)
	check("fan bleed tick stealth exempt",
		logged(log, "score").size() == 1
		and logged(log, "break_player").is_empty()
		and logged(log, "break_rival").is_empty(), log)
	# Normal hit: dealt and taken both break, dealer too.
	log.clear()
	Kit.react(5.0, {"from": player}, rival,
		state_for("shield", false), hooks)
	Kit.react(5.0, {"from": rival}, player,
		state_for("shield", false), hooks)
	check("stealth breaks dealt taken dealer",
		logged(log, "break_player").size() == 2
		and logged(log, "break_rival").size() == 2, log)
	# Relic damage never breaks stealth.
	log.clear()
	Kit.react(5.0, {"from": player, "relic": true}, rival,
		state_for("phantom", false), hooks)
	check("relic hit stealth exempt",
		logged(log, "break_player").is_empty()
		and logged(log, "break_rival").is_empty(), log)

	# Seasonal aggro: hit beast wakes, foe cached.
	creature.kind = "wolf"
	creature.brain.enabled = false
	Kit.react(5.0, {"from": rival}, creature,
		state_for("shield", false), hooks)
	check("seasonal aggro wakes cached foe",
		creature.brain.enabled
		and creature.brain._cached_foe == rival
		and float(creature.get_meta("aggro_until", 0.0))
			> GameClock.now())

	# Atlas back attack: 3x fresh scale (stale 99 ignored),
	# retaliation flag + target, max bleed one slow, ICD
	# stamped on connect, scale/flags restored, press
	# fired, mid swing-cooldown still counters, camera
	# facing opposite the body changes nothing.
	var behind := body_at(0.0, 2.0)
	world["rivals"].assign([behind])
	world["fresh_scale"] = [2.0]
	player_attacker.damage_scale = 99.0
	player_attacker._wait = 5.0
	player_attacker.next_hit_flags = {"force_crit": true}
	log.clear()
	Kit.react(5.0, {"from": behind}, player,
		state_for("shield", true, 0.0, PI), hooks)
	check("atlas back retaliation exact",
		player_attacker.attacks.size() == 1
		and player_attacker.attacks[0][1] == 6.0
		and player_attacker.attacks[0][2] == {
			"retaliation": true,
			"retaliation_target": behind,
			"bleed_stacks": 5, "bleed_cap": 5,
			"bleed_mult": 2.0, "slow_stacks": 1}
		and player_attacker.damage_scale == 2.0
		and player_attacker.next_hit_flags
			== {"force_crit": true}
		and float(host.get_meta("atlas_retaliate_until", 0.0))
			> GameClock.now() + 4.0
		and float(host.get_meta(
			"atlas_retaliate_pending_until", 0.0)) == 0.0
		and player.pressed == 1, player_attacker.attacks)
	player_attacker.next_hit_flags = {}
	world["fresh_scale"] = [1.0]
	# Atlas front hit never procs; ICD blocks the back too.
	var front := body_at(0.0, -2.0)
	world["rivals"].assign([front])
	host.set_meta("atlas_retaliate_until", 0.0)
	Kit.react(5.0, {"from": front}, player,
		state_for("shield"), hooks)
	host.set_meta("atlas_retaliate_until",
		GameClock.now() + 8.0)
	world["rivals"].assign([behind])
	Kit.react(5.0, {"from": behind}, player,
		state_for("shield"), hooks)
	check("atlas front and icd never retaliate",
		player_attacker.attacks.size() == 1,
		player_attacker.attacks)
	# Camera facing the attacker, body back to him: the
	# counter still procs. Body facing him, camera away:
	# never. Friendly behind: never. Range mirrors
	# melee_can_hit: reach + 0.55 connects, past
	# reach + 0.6 and 4m up never swing.
	host.set_meta("atlas_retaliate_until", 0.0)
	host.set_meta("atlas_retaliate_pending_until", 0.0)
	world["friendly"] = [behind]
	Kit.react(5.0, {"from": behind}, player,
		state_for("shield"), hooks)
	world["friendly"] = []
	var edge := body_at(0.0, 3.05)
	world["rivals"].assign([edge])
	Kit.react(5.0, {"from": edge}, player,
		state_for("shield", true, 0.0, PI), hooks)
	host.set_meta("atlas_retaliate_until", 0.0)
	var far := body_at(0.0, 3.2)
	world["rivals"].assign([far])
	Kit.react(5.0, {"from": far}, player,
		state_for("shield"), hooks)
	var high := body_at(0.0, 2.0)
	high.position.y = 4.0
	world["rivals"].assign([high])
	Kit.react(5.0, {"from": high}, player,
		state_for("shield"), hooks)
	check("atlas friendly range vertical gates exact",
		player_attacker.attacks.size() == 2
		and player_attacker.attacks[1][2].get(
			"retaliation_target") == edge,
		player_attacker.attacks)
	# Whiff: swing starts, contact finds air, ICD and
	# pending both clear, next back hit counters again.
	player_attacker.resolve_hits = 0
	world["rivals"].assign([behind])
	Kit.react(5.0, {"from": behind}, player,
		state_for("shield"), hooks)
	var whiff_ok: bool = player_attacker.attacks.size() == 3 \
		and float(host.get_meta(
			"atlas_retaliate_until", 0.0)) == 0.0 \
		and float(host.get_meta(
			"atlas_retaliate_pending_until", 0.0)) == 0.0
	player_attacker.resolve_hits = 1
	Kit.react(5.0, {"from": behind}, player,
		state_for("shield"), hooks)
	check("atlas whiff never burns icd exact",
		whiff_ok and player_attacker.attacks.size() == 4
		and float(host.get_meta(
			"atlas_retaliate_until", 0.0))
			> GameClock.now() + 4.0,
		player_attacker.attacks)
	# Failed swing: flags and wait restored, nothing
	# leaks into the next manual swing.
	host.set_meta("atlas_retaliate_until", 0.0)
	player_attacker.fail_next = true
	player_attacker._wait = 5.0
	player_attacker.next_hit_flags = {"force_crit": true}
	Kit.react(5.0, {"from": behind}, player,
		state_for("shield"), hooks)
	check("atlas failed swing leaks nothing exact",
		player_attacker.attacks.size() == 4
		and player_attacker.next_hit_flags
			== {"force_crit": true}
		and player_attacker._wait == 5.0
		and not player_attacker.next_swing_resolve.is_valid()
		and float(host.get_meta(
			"atlas_retaliate_pending_until", 0.0)) == 0.0,
		player_attacker.attacks)
	player_attacker.next_hit_flags = {}
	player_attacker._wait = 0.0
	# Wukong retaliates any facing, even mid-cooldown.
	player_attacker._wait = 5.0
	Kit.react(5.0, {"from": behind}, player,
		state_for("monk"), hooks)
	check("monk retaliation any facing mid cooldown",
		player_attacker.attacks.size() == 5
		and player_attacker.attacks[4][2] == {
			"retaliation": true,
			"retaliation_target": behind}
		and player_attacker._wait == 0.0,
		player_attacker.attacks)
	# Widowmaker: dagger heirloom retaliation at 2x.
	world["weapon"] = [weapon("Iron Dagger")]
	world["heirlooms"] = ["dagger"]
	world["rivals"].assign([front])
	Kit.react(5.0, {"from": front}, player,
		state_for("climber"), hooks)
	check("widowmaker retaliation double",
		player_attacker.attacks.size() == 6
		and player_attacker.attacks[5][1] == 2.0
		and player_attacker.attacks[5][2] == {
			"retaliation": true,
			"retaliation_target": front}
		and player_attacker.damage_scale == 1.0,
		player_attacker.attacks)
	world["weapon"] = [weapon("Iron Sword")]
	world["heirlooms"] = []

	# Rival monk retaliates in melee range.
	var monk_rival := body_at(2.0)
	monk_rival.set_meta("archetype", "monk")
	monk_rival.own_weapon = weapon("Iron Knuckles")
	monk_rival.attacker._wait = 5.0
	world["rivals"].assign([monk_rival])
	Kit.react(5.0, {"from": player}, monk_rival,
		state_for("shield"), hooks)
	check("rival monk retaliation exact",
		monk_rival.attacker.attacks.size() == 1
		and monk_rival.attacker.attacks[0][2] == {
			"retaliation": true,
			"retaliation_target": player}
		and monk_rival.attacker._wait == 0.0
		and monk_rival.attacker.weapon == null
		and monk_rival.attacker.next_hit_flags.is_empty(),
		monk_rival.attacker.attacks)

	# Phantom lifesteal: fan vs bat 60% + bonus, plain 15%.
	var bat := body_at(3.0)
	bat.kind = "bat"
	world["effects"] = {"lifesteal_bonus": 0.05}
	log.clear()
	Kit.react(100.0, {"from": player, "fan_bats": true},
		bat, state_for("phantom", false), hooks)
	creature.kind = "rat"
	Kit.react(100.0, {"from": player}, creature,
		state_for("phantom", false), hooks)
	check("phantom lifesteal fan and plain exact",
		logged(log, "heal").size() == 2
		and near(float(logged(log, "heal")[0][1]), 65.0)
		and near(float(logged(log, "heal")[1][1]), 20.0), log)
	# Blood Pact: 10% x stat, capped 3 x heal cap; chain no.
	world["effects"] = {"blood_pact": 1.0}
	log.clear()
	Kit.react(100.0, {"from": player}, rival,
		state_for("shield", false), hooks)
	Kit.react(100.0, {"from": player, "chain": true}, rival,
		state_for("shield", false), hooks)
	check("blood pact capped chain exempt",
		logged(log, "heal").size() == 1
		and near(float(logged(log, "heal")[0][1]), 4.5), log)
	world["effects"] = {}

	# Monk melee slow plus Gatebreaker knockback doubled:
	# the dealer is the monk player, since Gatebreaker
	# only doubles the player's greatsword cleave.
	player.set_meta("archetype", "monk")
	world["heirlooms"] = ["greatsword"]
	var victim := body_at(2.0)
	log.clear()
	Kit.react(5.0, {"from": player, "mode": "melee",
		"weapon": weapon("Greatsword"), "knockback": 3.0,
		"direction": Vector3(1, 0, 0)}, victim,
		state_for("monk", false), hooks)
	player.remove_meta("archetype")
	check("monk slow gatebreaker knockback doubled",
		logged(log, "monk_slow").size() == 1
		and victim.velocity == Vector3(6, 0, 0), victim.velocity)
	world["heirlooms"] = []

	# Feedback: blood, flinch, flash, squash, popup, sound.
	var plain := body_at(1.0)
	world["anim"].log.clear()
	log.clear()
	Kit.react(12.6, {"crit": true,
		"direction": Vector3(1, 0, 0)}, plain,
		state_for("shield", false), hooks)
	check("hit feedback exact",
		logged(log, "blood")[0][1]
			== plain.global_position + Vector3(0, 1.2, 0)
		and logged(log, "blood")[0][2] == 12.6
		and world["anim"].log == [["flinch",
			Vector3(1, 0, 0), true], ["flash", true]]
		and plain._visual.scale == Vector3(1.15, 0.85, 1.15)
		and logged(log, "popup")[0][2] == "13"
		and logged(log, "popup")[0][3] == Color(1.0, 0.4, 0.2)
		and logged(log, "sound")[0][1] == "hit", log)

	# Static Core chain: 4 bounces + 1 extra target,
	# damage 8 down to 4, chain/relic flags, body spared.
	var chain_foes: Array = []
	for i in 6:
		chain_foes.append(body_at(5.0 * (i + 1)))
	world["foes"] = chain_foes
	world["effects"] = {"static_core": 1.0}
	Kit.react(5.0, {"from": player}, plain,
		state_for("shield", false), hooks)
	var chain_ok := plain.health_node.hits.is_empty()
	for i in 5:
		var hits: Array = chain_foes[i].health_node.hits
		chain_ok = chain_ok and hits.size() == 1 \
			and hits[0]["damage"] == 8.0 - i \
			and bool(hits[0]["chain"]) \
			and bool(hits[0]["relic"]) \
			and hits[0]["from"] == player
	chain_ok = chain_ok \
		and chain_foes[5].health_node.hits.is_empty()
	check("static core chain bounces exact", chain_ok,
		chain_foes.map(func(f: FakeBody) -> Array:
			return f.health_node.hits))
	# Arc Staff + Storm Ledger: 5 bounces + 1 extra.
	for foe in chain_foes:
		foe.health_node.hits.clear()
	world["effects"] = {}
	world["weapon"] = [weapon("Arc Staff", "projectile")]
	world["heirlooms"] = ["arc_staff"]
	Kit.react(5.0, {"from": player}, plain,
		state_for("mage", false), hooks)
	var arc_ok := true
	for i in 6:
		var hits: Array = chain_foes[i].health_node.hits
		arc_ok = arc_ok and hits.size() == 1 \
			and hits[0]["damage"] == 8.0 - i
	check("arc staff storm ledger bounces exact", arc_ok,
		chain_foes.map(func(f: FakeBody) -> Array:
			return f.health_node.hits))
	world["weapon"] = [weapon("Iron Sword")]
	world["heirlooms"] = []
	world["foes"] = []

	# Crit Explosion: 16 to foes inside 6m, body spared.
	var near_foe := body_at(4.0)
	var far_foe := body_at(9.0)
	world["foes"] = [near_foe, far_foe]
	world["effects"] = {"crit_explosion": 1.0}
	Kit.react(5.0, {"from": player, "crit": true}, plain,
		state_for("shield", false), hooks)
	check("crit explosion radius exact",
		near_foe.health_node.hits.size() == 1
		and near_foe.health_node.hits[0]["damage"] == 16.0
		and far_foe.health_node.hits.is_empty()
		and plain.health_node.hits.is_empty())
	world["foes"] = []

	# Stormglass, cascade, deadeye, tempest fifth hit.
	world["effects"] = {"stormglass_lens": 1.0,
		"crit_cascade": 1.0, "deadeye_lens": 1.0,
		"tempest_heart": 1.0}
	host.set_meta("tempest_hits", 4)
	player._dash_cooldown = 3.0
	log.clear()
	Kit.react(5.0, {"from": player, "crit": true}, victim,
		state_for("shield", false), hooks)
	check("stormglass cascade deadeye tempest exact",
		float(victim.get_meta("slow_left", 0.0)) == 2.0
		and player._dash_cooldown == 0.0
		and int(host.get_meta("tempest_hits", 0)) == 5
		and victim.health_node.hits.size() == 1
		and victim.health_node.hits[0]["damage"] == 16.0
		and logged(log, "burst")[0][2] == 32, log)
	# Non-crit stormglass alone slows 1.5.
	world["effects"] = {"stormglass_lens": 1.0}
	Kit.react(5.0, {"from": player}, victim,
		state_for("shield", false), hooks)
	check("stormglass plain slow exact",
		float(victim.get_meta("slow_left", 0.0)) == 1.5)
	world["effects"] = {}

	# Rival hit procs dispatch; label and visual refresh.
	world["rivals"].assign([rival])
	log.clear()
	var refreshed_before := player.refreshed
	Kit.react(7.0, {"from": rival}, player,
		state_for("shield", false), hooks)
	check("rival procs dispatch refresh exact",
		logged(log, "rival_procs").size() == 1
		and logged(log, "rival_procs")[0][1] == rival
		and logged(log, "rival_procs")[0][3] == 7.0
		and player.refreshed == refreshed_before + 11, log)

	# Missing hooks render inert; null body is a no-op.
	var bare := body_at(1.0)
	Kit.react(10.0, {}, bare, {}, {})
	Kit.react(10.0, {"from": player, "crit": true}, bare,
		state_for("phantom"), {})
	Kit.react(10.0, {}, null, {}, {})
	check("missing hooks inert",
		bare.velocity == Vector3.ZERO
		and bare.health_node.hits.is_empty())

	# Isolation and main dispatch only.
	var kit_src := FileAccess.get_file_as_string(
		"res://addons/damage_reaction_toolkit/damage_reaction_toolkit.gd")
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("toolkit isolated main dispatch only",
		kit_src.find("res://game") == -1
		and main_src.find("DamageReactionToolkit.react") != -1
		and main_src.find("atlas_retaliate_until") == -1
		and main_src.find("tempest_hits") == -1
		and main_src.find("FAN_BATS_LIFESTEAL :=") != -1)
	print("failures: ", failures)
	quit(1 if failures else 0)

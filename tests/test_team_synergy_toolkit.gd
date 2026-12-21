extends SceneTree
## Team synergy dispatch pin (modular extraction,
## 2026-12-18): the applying mass moved from main.gd
## into the team_synergy_toolkit addon, no behavior
## change. Fake bodies + hooks in, exact hits/heals/
## shields/stuns/velocities/VFX-hook calls out for all
## nine synergies, protected window, ally/threat picks,
## decision tick, leap landings, missing-hook safety,
## isolation, main dispatch only. Policy stays pinned
## in test_team_synergy.gd.
const Kit := preload(
	"res://addons/team_synergy_toolkit/team_synergy_toolkit.gd")
const TeamSynergy := preload("res://game/team_synergy.gd")

var failures := 0

class FakeHealth:
	extends RefCounted
	var health := 100.0
	var max_health := 100.0
	var shield := 0.0
	var shield_max := 0.0
	var hits: Array = []
	func take_hit(hit: Dictionary) -> void:
		hits.append(hit)
	func top_up_bubble(cap: float, _source: String = "") -> void:
		shield = maxf(shield, cap)
	func add_bubble_no_regen(amount: float, _source: String = "") -> void:
		shield += amount

class FakeBrain:
	extends RefCounted
	signal healed(amount: float)
	var enabled := true
	var healed_total := 0.0
	func _init() -> void:
		healed.connect(func(amount: float) -> void:
			healed_total += amount)

class FakeBody:
	extends CharacterBody3D
	var alive := true
	var kind := ""
	var facing := Vector3(0, 0, -1)
	var brain := FakeBrain.new()
	var health_node := FakeHealth.new()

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

func hooks_for(log: Array, rivals: Array, creatures: Array,
		player: Node3D, player_health: FakeHealth,
		foes: Array = []) -> Dictionary:
	return {
		"player": func() -> Node3D: return player,
		"player_health": func() -> Variant: return player_health,
		"rivals": rivals,
		"creatures": creatures,
		"disposition": func(body: Node3D) -> String:
			return str(body.get_meta("disp", "enemy")),
		"synergy_for": func(archetype: String) -> Dictionary:
			return TeamSynergy.synergy_for(archetype),
		"ally_side": func(archetype: String, disp: String) -> String:
			return TeamSynergy.ally_side(archetype, disp),
		"pick_ally": func(archetype: String,
				candidates: Array) -> Dictionary:
			return TeamSynergy.pick_ally(archetype, candidates),
		"is_friend_disposition": func(disp: String) -> bool:
			return TeamSynergy.is_friend_disposition(disp),
		"stealthed": func(body: Node3D) -> bool:
			return bool(body.get_meta("stealthed", false)),
		"ring": func(at: Vector3, _c: Color, r: float) -> void:
			log.append(["ring", at, r]),
		"burst": func(at: Vector3, _c: Color, n: int,
				s: float) -> void:
			log.append(["burst", at, n, s]),
		"beam": func(from: Vector3, to: Vector3,
				_c: Color) -> void:
			log.append(["beam", from, to]),
		"ground": func(dest: Vector3) -> Vector3:
			return Vector3(dest.x, 0.1, dest.z),
		"foe_candidates": func(_body: Node3D) -> Array: return foes,
		"atlas_shield": TeamSynergy.ATLAS_SHIELD,
		"vesta_heal_frac": TeamSynergy.VESTA_HEAL_FRAC,
		"vesta_bubble": TeamSynergy.VESTA_BUBBLE,
		"rope_trap_slow": 0.90,
		"rope_trap_slow_time": 2.0,
		"rope_trap_trigger_radius": 2.5,
	}

func logged(log: Array, kind: String) -> Array:
	var out: Array = []
	for row in log:
		if row[0] == kind:
			out.append(row)
	return out

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var player := body_at(50.0)
	var player_health := FakeHealth.new()
	# Shield leap: arc velocity at the ally, timer armed,
	# protected window and last-action metas set.
	var log: Array = []
	var actor := body_at(0.0)
	var ally := body_at(8.5)
	Kit.fire(actor, "shield", ally, [],
		hooks_for(log, [actor, ally], [], player, player_health))
	check("shield leap velocity timer metas",
		near(actor.velocity.x, 10.0) and actor.velocity.y == 9.0
		and actor.get_meta("synergy_leap_ally") == ally
		and near(float(actor.get_meta("synergy_leap_left")), 0.85)
		and str(actor.get_meta("synergy_last_action")) == "shield_leap"
		and Kit.protected_by(actor, ally))
	# Atlas landing: shield 20 on ally, slam 18/stun 1 on
	# the foe near them, ally never hit, ring/burst exact.
	log = []
	var foe := body_at(10.0)
	foe.kind = "beast"
	Kit.atlas_land(actor, ally,
		hooks_for(log, [actor, ally], [foe], player, player_health))
	check("atlas land shield slam vfx",
		ally.health_node.shield == 20.0
		and ally.health_node.shield_max == 0.0
		and ally.health_node.hits.is_empty()
		and foe.health_node.hits[0]["damage"] == 18.0
		and foe.health_node.hits[0]["team"] == "rival"
		and bool(foe.health_node.hits[0]["synergy"])
		and float(foe.get_meta("stun_left")) == 1.0
		and not foe.brain.enabled
		and logged(log, "ring")[0][2] == 7.5
		and logged(log, "burst")[0][2] == 48)
	# Heal rival: 20% heal, bubble 50, beam, knockback
	# only, healed signal with the real amount.
	log = []
	actor = body_at(0.0)
	ally = body_at(5.0)
	ally.health_node.health = 40.0
	foe = body_at(7.0)
	Kit.fire(actor, "healer", ally, [foe],
		hooks_for(log, [actor, ally, foe], [], player, player_health))
	check("heal rival heal bubble beam knockback",
		near(ally.health_node.health, 60.0)
		and ally.health_node.shield == 50.0
		and logged(log, "beam").size() == 1
		and logged(log, "ring")[0][2] == 4.5
		and foe.health_node.hits.is_empty()
		and near(foe.velocity.x, 12.0)
		and near(actor.brain.healed_total, 20.0))
	# Cover trap: pursuer slowed 90% for 2s, ring at trap
	# radius, actor hops away.
	log = []
	actor = body_at(0.0)
	ally = body_at(5.0)
	foe = body_at(3.0)
	Kit.fire(actor, "archer", ally, [foe],
		hooks_for(log, [actor, ally, foe], [], player, player_health))
	check("cover trap slow ring hop",
		float(foe.get_meta("slow_left")) == 2.0
		and near(float(foe.get_meta("slow_amount")), 0.90)
		and not bool(foe.get_meta("slow_decay"))
		and logged(log, "ring")[0][2] == 2.5
		and near(actor.velocity.x, -6.0))
	# Cover trap far/roof hunt (Micheal 2026-12-19):
	# pursuer far from ally or on a roof above the
	# ally is not pursuing, never rooted.
	actor = body_at(0.0)
	ally = body_at(5.0)
	foe = body_at(40.0)
	Kit.fire(actor, "archer", ally, [foe],
		hooks_for([], [actor, ally, foe], [], player, player_health))
	check("cover trap far pursuer not rooted",
		float(foe.get_meta("slow_left", 0.0)) == 0.0,
		foe.get_meta("slow_left", 0.0))
	foe = body_at(7.0)
	foe.global_position.y = 4.0
	Kit.fire(actor, "archer", ally, [foe],
		hooks_for([], [actor, ally, foe], [], player, player_health))
	check("cover trap roof pursuer not rooted",
		float(foe.get_meta("slow_left", 0.0)) == 0.0,
		foe.get_meta("slow_left", 0.0))
	# Grapple peel: velocity at foe, knockback, zero stun.
	actor = body_at(0.0)
	ally = body_at(5.0)
	foe = body_at(4.0)
	Kit.fire(actor, "climber", ally, [foe],
		hooks_for([], [actor, ally, foe], [], player, player_health))
	check("grapple peel velocity knockback zero stun",
		near(actor.velocity.x, 14.0) and actor.velocity.y == 7.0
		and float(foe.get_meta("stun_left", 0.0)) == 0.0
		and foe.velocity.x < 0.0
		and foe.health_node.hits.is_empty())
	# Blast peel: hop, 15 damage, slow 3, knockback 12.
	log = []
	actor = body_at(0.0)
	ally = body_at(5.0)
	foe = body_at(7.0)
	Kit.fire(actor, "bomber", ally, [foe],
		hooks_for(log, [actor, ally, foe], [], player, player_health))
	check("blast peel hit slow knockback",
		actor.velocity.y == 9.0
		and foe.health_node.hits[0]["damage"] == 15.0
		and float(foe.get_meta("slow_left")) == 3.0
		and near(foe.velocity.x, 12.0)
		and logged(log, "burst")[0][2] == 48)
	# Frost peel: blink beside ally grounded, 20 + slow.
	log = []
	actor = body_at(0.0)
	ally = body_at(5.0)
	foe = body_at(7.0)
	Kit.fire(actor, "mage", ally, [foe],
		hooks_for(log, [actor, ally, foe], [], player, player_health))
	check("frost peel blink hit slow",
		near(actor.global_position.x, 6.5)
		and near(actor.global_position.y, 0.1)
		and foe.health_node.hits[0]["damage"] == 20.0
		and float(foe.get_meta("slow_left")) == 3.0
		and logged(log, "ring")[0][2] == 4.0)
	# Backstab peel: behind the foe, 18 + stun 2.
	actor = body_at(0.0)
	ally = body_at(5.0)
	foe = body_at(4.0)
	Kit.fire(actor, "phantom", ally, [foe],
		hooks_for([], [actor, ally, foe], [], player, player_health))
	check("backstab peel behind hit stun",
		near(actor.global_position.x, 4.0)
		and near(actor.global_position.z, 1.5)
		and near(actor.global_position.y, 0.1) # terrain-clear landing, round 80
		and foe.health_node.hits[0]["damage"] == 18.0
		and float(foe.get_meta("stun_left")) == 2.0)
	# Roundhouse peel: 20 + stun 1 + knockback 8, ring 2.5.
	log = []
	actor = body_at(0.0)
	ally = body_at(5.0)
	foe = body_at(6.0)
	Kit.fire(actor, "monk", ally, [foe],
		hooks_for(log, [actor, ally, foe], [], player, player_health))
	check("roundhouse peel hit stun knockback",
		foe.health_node.hits[0]["damage"] == 20.0
		and float(foe.get_meta("stun_left")) == 1.0
		and near(foe.velocity.x, 8.0)
		and logged(log, "ring")[0][2] == 2.5)
	# Light peel: blink beside ally, burst 40, 20 + stun 2
	# out to 8m.
	log = []
	actor = body_at(0.0)
	ally = body_at(5.0)
	foe = body_at(12.0)
	Kit.fire(actor, "starfall", ally, [foe],
		hooks_for(log, [actor, ally, foe], [], player, player_health))
	check("light peel blink burst hit stun",
		near(actor.global_position.x, 3.5)
		and near(actor.global_position.y, 0.1)
		and logged(log, "burst")[0][2] == 40
		and foe.health_node.hits[0]["damage"] == 20.0
		and float(foe.get_meta("stun_left")) == 2.0)
	# Protected window: expired or another actor's ally is
	# not protected.
	ally.set_meta("synergy_ally_until", Kit.now() - 1.0)
	var expired := Kit.protected_by(actor, ally)
	ally.set_meta("synergy_ally_until", Kit.now() + 12.0)
	check("protected window expiry actor",
		not expired and Kit.protected_by(actor, ally)
		and not Kit.protected_by(foe, ally))
	# Friend check: friend rival yes, enemy rival and
	# non-rival no.
	var friend := body_at(0.0)
	friend.set_meta("disp", "friendly")
	var enemy := body_at(1.0)
	var hooks := hooks_for([], [friend, enemy], [], player,
		player_health)
	check("player friend disposition roster",
		Kit.is_player_friend(friend, hooks)
		and not Kit.is_player_friend(enemy, hooks)
		and not Kit.is_player_friend(player, hooks))
	# Allies: friend shield helps the player, enemy helps
	# peer rivals only (never the teammate), friend
	# healer still helps rivals.
	var peer := body_at(2.0)
	hooks = hooks_for([], [friend, enemy, peer], [], player,
		player_health)
	check("allies side player peers healer",
		Kit.allies(friend, "shield", hooks) == [player]
		and Kit.allies(enemy, "shield", hooks) == [peer]
		and Kit.allies(friend, "healer", hooks) == [enemy, peer])
	# Threats: sorted by distance to ally, actor/ally/
	# allies/stealthed/dead/rabbit excluded, beast counts.
	actor = body_at(0.0)
	ally = body_at(10.0)
	var near_foe := body_at(11.0)
	var far_foe := body_at(14.0)
	var hidden := body_at(10.5)
	hidden.set_meta("stealthed", true)
	var dead := body_at(10.2)
	dead.health_node.health = 0.0
	var rabbit := body_at(10.1)
	rabbit.kind = "rabbit"
	var beast := body_at(12.0)
	beast.kind = "beast"
	hooks = hooks_for([], [actor, ally, near_foe, far_foe, hidden,
		dead], [rabbit, beast], player, player_health)
	check("threats sorted exclusions beast",
		Kit.threats(actor, ally, [ally], hooks)
			== [near_foe, beast, far_foe, player])
	# Decision tick: hurt peer ally in range fires the
	# shield leap, cooldown from the policy row, throttle
	# reset to 0.25.
	actor = body_at(0.0)
	actor.set_meta("archetype", "shield")
	ally = body_at(5.0)
	ally.health_node.health = 50.0
	var state := {"started": true, "run_over": false,
		"revealed": true, "tick_left": 0.0}
	Kit.tick(0.016, state,
		hooks_for([], [actor, ally], [], player, player_health))
	check("decision tick fires cooldown throttle",
		str(actor.get_meta("synergy_last_action", "")) == "shield_leap"
		and float(actor.get_meta("synergy_cd", 0.0)) == 10.0
		and near(float(state["tick_left"]), 0.25))
	# Leap timer landing: synergy leap shields the ally;
	# kit leap slams foes only, team rival, never shields.
	actor = body_at(0.0)
	ally = body_at(5.0)
	actor.set_meta("synergy_leap_ally", ally)
	actor.set_meta("synergy_leap_left", 0.01)
	state = {"started": true, "run_over": false,
		"revealed": true, "tick_left": 10.0}
	Kit.tick(0.02, state,
		hooks_for([], [actor, ally], [], player, player_health))
	var shielded := ally.health_node.shield == 20.0
	foe = body_at(3.0)
	actor.set_meta("kit_leap_slam", true)
	actor.set_meta("synergy_leap_ally", foe)
	actor.set_meta("synergy_leap_left", 0.01)
	Kit.tick(0.02, state,
		hooks_for([], [actor, ally], [], player, player_health,
			[foe]))
	check("leap landings shield versus slam",
		shielded and foe.health_node.shield == 0.0
		and foe.health_node.hits[0]["damage"] == 18.0
		and foe.health_node.hits[0]["team"] == "rival"
		and float(foe.get_meta("stun_left")) == 1.0
		and not foe.brain.enabled)
	# Gate: not started, nothing moves, state untouched.
	actor.set_meta("synergy_cd", 5.0)
	state = {"started": false, "run_over": false,
		"revealed": true, "tick_left": 0.1}
	Kit.tick(0.5, state,
		hooks_for([], [actor], [], player, player_health))
	check("tick gate holds cooldown state",
		float(actor.get_meta("synergy_cd")) == 5.0
		and near(float(state["tick_left"]), 0.1))
	# Missing hooks: inert, no metas spent, no crash.
	var orphan := body_at(0.0)
	Kit.fire(orphan, "shield", ally, [], {})
	Kit.tick(0.016, {"started": true, "run_over": false,
		"revealed": true, "tick_left": 0.0}, {})
	Kit.shield(Node3D.new(), 20.0, {})
	check("missing hooks inert",
		not orphan.has_meta("synergy_last_action")
		and not Kit.is_player_friend(orphan, {}))
	# Isolation and main dispatch only.
	var kit_src := FileAccess.get_file_as_string(
		"res://addons/team_synergy_toolkit/team_synergy_toolkit.gd")
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("toolkit isolated main dispatch only",
		kit_src.find("res://game") == -1
		and main_src.find("TeamSynergyToolkit.tick") != -1
		and main_src.find("synergy_last_action") == -1
		and main_src.find("\"shield_leap\":") == -1)
	print("failures: ", failures)
	quit(1 if failures else 0)

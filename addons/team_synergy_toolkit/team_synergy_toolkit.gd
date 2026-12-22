extends RefCounted
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const StunGate := preload(
	"res://addons/stun_gate/stun_gate.gd")
const SlowToolkit := preload(
	"res://addons/slow_toolkit/slow_toolkit.gd")
const BlinkToolkit := preload(
	"res://addons/blink_toolkit/blink_toolkit.gd")
## Team Synergy dispatch toolkit (modular extraction,
## 2026-12-18): applying mass for the inherent class
## synergies, moved verbatim from main.gd, no behavior
## change. Pure policy (which ally, which action, what
## cooldown) stays with the caller and arrives as hooks;
## this addon owns bodies, movement, and effects only.
##
## Hooks in, all optional, missing hooks render inert:
##   player() -> Node3D, player_health() -> Node,
##   rivals / creatures (shared Arrays by reference),
##   disposition(body) -> String,
##   synergy_for(archetype) -> Dictionary,
##   ally_side(archetype, disposition) -> String,
##   pick_ally(archetype, candidates) -> Dictionary,
##   is_friend_disposition(disposition) -> bool,
##   stealthed(body) -> bool,
##   ring(at, color, radius), burst(at, color, n, speed),
##   beam(from, to, color),
##   ground(dest) -> Vector3,
##   foe_candidates(body) -> Array,
##   atlas_shield / vesta_heal_frac / vesta_bubble /
##   rope_trap_slow / rope_trap_slow_time /
##   rope_trap_trigger_radius (numbers, caller is the
##   single source).
## No autoload, no reach into game data or main state.
## Remove the caller's preload and thin dispatch to
## uninstall; synergies stop firing.


static func _hook(hooks: Dictionary, key: String) -> Callable:
	var value: Variant = hooks.get(key, null)
	return value if value is Callable else Callable()


static func _num(hooks: Dictionary, key: String) -> float:
	return float(hooks.get(key, 0.0))


static func now() -> float:
	return GameClock.now()


static func protected_by(actor: Node3D, body: Node3D) -> bool:
	return int(body.get_meta("synergy_ally_of", 0)) == actor.get_instance_id() \
		and float(body.get_meta("synergy_ally_until", 0.0)) > now()


static func is_player_friend(body: Node3D, hooks: Dictionary) -> bool:
	var rivals: Array = hooks.get("rivals", [])
	var disposition := _hook(hooks, "disposition")
	var is_friend := _hook(hooks, "is_friend_disposition")
	if not disposition.is_valid() or not is_friend.is_valid():
		return false
	return body in rivals and bool(is_friend.call(
		str(disposition.call(body))))


static func health_of(body: Node3D, hooks: Dictionary) -> Variant:
	var player := _hook(hooks, "player")
	if player.is_valid() and body == player.call():
		var player_health := _hook(hooks, "player_health")
		return player_health.call() if player_health.is_valid() else null
	return body.get("health_node")


static func allies(actor: Node3D, archetype: String,
		hooks: Dictionary) -> Array:
	var disposition := _hook(hooks, "disposition")
	var ally_side := _hook(hooks, "ally_side")
	if not disposition.is_valid() or not ally_side.is_valid():
		return []
	var disp := str(disposition.call(actor))
	if str(ally_side.call(archetype, disp)) == "player":
		var player := _hook(hooks, "player")
		var player_health := _hook(hooks, "player_health")
		if not player.is_valid() or not player_health.is_valid():
			return []
		var h: Variant = player_health.call()
		return [player.call()] if h != null \
			and float(h.health) > 0.0 else []
	var out: Array = []
	var is_friend := _hook(hooks, "is_friend_disposition")
	for rival in hooks.get("rivals", []):
		if rival == actor or not bool(rival.get("alive")) \
				or bool(rival.get_meta(
					"arena_bystander", false)):
			continue
		# Peer team never includes the player's teammate or
		# nemesis ally. Vesta heal-rival exception stands:
		# she heals injured rivals, friendly included.
		if archetype != "healer" and (
				bool(rival.get_meta("nemesis_ally", false))
				or (is_friend.is_valid() and bool(is_friend.call(
					str(disposition.call(rival)))))):
			continue
		out.append(rival)
	return out


## Foes threatening an ally: anyone alive near the ally who is
## not the actor, not the ally, and not on the ally's side.
## Creatures count; a stealthed body is not a visible threat.
static func threats(actor: Node3D, ally: Node3D, ally_list: Array,
		hooks: Dictionary) -> Array:
	var out: Array = []
	var player := _hook(hooks, "player")
	var stealthed := _hook(hooks, "stealthed")
	var disposition := _hook(hooks, "disposition")
	var rivals: Array = hooks.get("rivals", [])
	var creatures: Array = hooks.get("creatures", [])
	var player_body: Variant = player.call() if player.is_valid() else null
	var bodies: Array = []
	if player_body != null:
		bodies.append(player_body)
	bodies += rivals + creatures
	for body in bodies:
		if body == actor or body == ally:
			continue
		if not is_instance_valid(body) or (stealthed.is_valid()
				and bool(stealthed.call(body))):
			continue
		var h: Variant = health_of(body, hooks)
		if h == null or float(h.health) <= 0.0:
			continue
		if body in ally_list:
			# One exception: a neutral peer hunts hostile
			# rivals (rival_foe policy), so a neutral
			# mauling a hostile ally IS the threat.
			var neutral_peer: bool = body in rivals \
				and disposition.is_valid() \
				and str(disposition.call(body)) == "neutral" \
				and ally in rivals \
				and str(disposition.call(ally)) in ["enemy", "nemesis", "aggressive"]
			if not neutral_peer:
				continue
		if ally == player_body and body in rivals:
			# Player-side ally: only hostile rivals threaten
			# them. Neutrals never hunt the player and the
			# nemesis ally fights for them; peeling either
			# was friendly fire (round nineteen).
			if bool(body.get_meta("nemesis_ally", false)):
				continue
			if disposition.is_valid() and str(disposition.call(body)) not in ["enemy", "nemesis", "aggressive"]:
				continue
		if body in creatures:
			if str(body.get("kind")) not in ["beast", "bat", "boar", "wolf"]:
				continue
			# Own-side summons are not threats.
			var ally_h: Variant = health_of(ally, hooks)
			if bool(body.get_meta("summoned", false)) \
					and ally_h != null \
					and str(h.get("team")) != "" \
					and str(h.get("team")) == str(ally_h.get("team")):
				continue
			# Charmed beast / player-team summon is
			# player-side (round twenty-eight): a
			# friendly peel must not hit it. Enemy
			# actor peeling an enemy ally still may:
			# there it is a real threat.
			var actor_player_side: bool = ally == player_body \
				or bool(actor.get_meta("nemesis_ally", false)) \
				or (disposition.is_valid() and str(
					disposition.call(actor))
					in ["friend", "friendly"])
			if actor_player_side and (
					bool(body.get_meta("charmed", false))
					or (bool(body.get_meta("summoned", false))
						and str(h.get("team")) == "player")):
				continue
		out.append(body)
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_to(ally.global_position) \
			< b.global_position.distance_to(ally.global_position))
	return out


static func shield(body: Node3D, amount: float,
		hooks: Dictionary) -> void:
	var h := health_of(body, hooks)
	if h == null:
		return
	# Synergy bubble is its own pool (round
	# eighty-one): cap counts synergy bubble
	# only, never other bubbles beside it, and
	# never raises any regen ceiling.
	h.top_up_bubble(amount, "synergy")


static func hit_threats(actor: Node3D, ally: Node3D, threat_list: Array,
		radius: float, damage: float, hooks: Dictionary,
		stun: float = 0.0, slow: float = 0.0,
		knockback: float = 0.0) -> int:
	var rivals: Array = hooks.get("rivals", [])
	var creatures: Array = hooks.get("creatures", [])
	var hit_count := 0
	for threat in threat_list:
		if threat.global_position.distance_to(ally.global_position) > radius:
			continue
		if damage > 0.0:
			var h := health_of(threat, hooks)
			if h != null:
				# Team follows the actor's side: a friendly
				# peel labeled "rival" read non-hostile to
				# enemy rivals, no bleed/retaliation credit.
				var disp_hook := _hook(hooks, "disposition")
				var hit_team := "player" if bool(actor.get_meta("nemesis_ally", false)) or (disp_hook.is_valid() and str(disp_hook.call(actor)) in ["friendly", "friend"]) else "rival"
				h.take_hit({"damage": damage, "kind": "blunt",
					"mode": "melee", "team": hit_team, "from": actor,
					"chain": true, "synergy": true})
		if stun > 0.0 and StunGate.apply(threat, stun):
			if threat in rivals or threat in creatures:
				var brain: Variant = threat.get("brain")
				if brain != null:
					brain.enabled = false
		if slow > 0.0:
			SlowToolkit.apply(threat, slow, 0.90)
		if knockback > 0.0 and threat is CharacterBody3D:
			var away: Vector3 = threat.global_position - ally.global_position
			away.y = 0.0
			if away.length() > 0.01:
				threat.velocity += away.normalized() * knockback
		hit_count += 1
	return hit_count


## Atlas landing: shield the friend, slam only their foes.
static func atlas_land(actor: Node3D, ally: Node3D,
		hooks: Dictionary) -> void:
	if not is_instance_valid(ally):
		return
	shield(ally, _num(hooks, "atlas_shield"), hooks)
	var ring := _hook(hooks, "ring")
	if ring.is_valid():
		ring.call(ally.global_position + Vector3(0, 0.3, 0),
			Color(1.0, 0.8, 0.4), 7.5)
	var burst := _hook(hooks, "burst")
	if burst.is_valid():
		burst.call(ally.global_position + Vector3(0, 0.4, 0),
			Color(0.85, 0.65, 0.4), 48, 6.0)
	var ally_list := allies(actor, "shield", hooks)
	hit_threats(actor, ally,
		threats(actor, ally, ally_list, hooks), 7.5, 18.0, hooks, 1.0)


## Cover-trap gate: horizontal pursuit range of the
## ally (team_synergy THREAT_RADIUS) plus height gate.
static func _pursuing(pursuer: Node3D, ally: Node3D) -> bool:
	var d: Vector3 = pursuer.global_position \
		- ally.global_position
	return absf(d.y) <= 1.6 \
		and Vector2(d.x, d.z).length() <= 6.0


## Returns true only when the action really fired, so the
## tick burns cooldown on effect, never on a no-op.
static func fire(actor: Node3D, archetype: String, ally: Node3D,
		threat_list: Array, hooks: Dictionary) -> bool:
	var synergy_for := _hook(hooks, "synergy_for")
	if not synergy_for.is_valid():
		return false
	var row: Dictionary = synergy_for.call(archetype)
	if row.is_empty():
		return false
	var action := str(row["action"])
	if action == "cover_trap" and (threat_list.is_empty()
			or not _pursuing(threat_list[0], ally)):
		return false
	if action in ["grapple_peel", "backstab_peel"] \
			and threat_list.is_empty():
		return false
	# Peel cooldown burns only on effect: a hurt ally
	# with every threat outside the action radius used
	# to burn the full cooldown hitting nobody.
	var peel_radius := {"blast_peel": 6.0, "frost_peel": 4.0,
		"roundhouse_peel": 2.5, "light_peel": 8.0,
		"grapple_peel": 6.0, "backstab_peel": 6.0}.get(action, 0.0)
	if peel_radius > 0.0:
		var any_in := false
		for threat in threat_list:
			if threat.global_position.distance_to(
					ally.global_position) <= peel_radius:
				any_in = true
				break
		if not any_in:
			return false
	ally.set_meta("synergy_ally_of", actor.get_instance_id())
	ally.set_meta("synergy_ally_until", now() + 12.0)
	actor.set_meta("synergy_last_action", action)
	actor.set_meta("synergy_last_ally", ally)
	var ring := _hook(hooks, "ring")
	var burst := _hook(hooks, "burst")
	match action:
		"shield_leap":
			# Heroic leap onto the friend: real arc movement,
			# shield and slam land when the leap timer ends.
			var to_ally: Vector3 = ally.global_position - actor.global_position
			to_ally.y = 0.0
			var dist := maxf(to_ally.length(), 0.01)
			if actor is CharacterBody3D:
				actor.velocity = to_ally / dist * clampf(dist / 0.85, 4.0, 18.0)
				actor.velocity.y = 9.0
			actor.set_meta("synergy_leap_ally", ally)
			actor.set_meta("synergy_leap_left", 0.85)
			# Team combo: shield-leap landing flows
			# into bash (round eighty-seven).
			actor.set_meta("combo_next", "bash")
			actor.set_meta("combo_at", now() + 0.9)
			actor.set_meta("combo_until", now() + 3.4)
		"heal_rival":
			var h := health_of(ally, hooks)
			if h == null:
				return false
			var before := float(h.health)
			h.health = minf(float(h.max_health),
				before + float(h.max_health) * _num(hooks, "vesta_heal_frac"))
			var healed := float(h.health) - before
			shield(ally, _num(hooks, "vesta_bubble"), hooks)
			var beam := _hook(hooks, "beam")
			if beam.is_valid():
				beam.call(actor.global_position + Vector3(0, 1.2, 0),
					ally.global_position + Vector3(0, 1.0, 0),
					Color(0.4, 1.0, 0.55))
			if ring.is_valid():
				ring.call(ally.global_position + Vector3(0, 0.3, 0),
					Color(0.4, 1.0, 0.55), 4.5)
			hit_threats(actor, ally, threat_list, 4.5, 0.0, hooks,
				0.0, 0.0, 12.0)
			var brain: Variant = actor.get("brain")
			if healed > 0.0 and brain != null:
				brain.healed.emit(healed)
		"cover_trap":
			# Pursuer must actually be pursuing: near the
			# ally on the same level. Threats are sorted
			# with no distance cap, so without this gate
			# a hurt ally rooted the player across the
			# map on a roof (Micheal 2026-12-19).
			if not threat_list.is_empty() \
					and _pursuing(threat_list[0], ally):
				var pursuer: Node3D = threat_list[0]
				SlowToolkit.apply(pursuer,
					_num(hooks, "rope_trap_slow_time"),
					_num(hooks, "rope_trap_slow"))
				if ring.is_valid():
					ring.call(pursuer.global_position + Vector3(0, 0.2, 0),
						Color(0.8, 0.6, 0.3),
						_num(hooks, "rope_trap_trigger_radius"))
				# Team combo: rooted pursuer eats the
				# scatter follow-up.
				actor.set_meta("combo_next", "scatter")
				actor.set_meta("combo_at", now() + 1.2)
				actor.set_meta("combo_until", now() + 4.7)
				if actor is CharacterBody3D:
					# Horizontal only: height difference
					# must never launch the peel.
					var peel_away: Vector3 = \
						actor.global_position \
						- pursuer.global_position
					peel_away.y = 0.0
					if peel_away.length() > 0.01:
						actor.velocity += \
							peel_away.normalized() * 6.0
		"grapple_peel":
			if not threat_list.is_empty():
				var foe: Node3D = threat_list[0]
				var to_foe: Vector3 = foe.global_position - actor.global_position
				to_foe.y = 0.0
				if actor is CharacterBody3D:
					actor.velocity = to_foe.normalized() * 14.0
					actor.velocity.y = 7.0
				hit_threats(actor, ally, [foe], 6.0, 0.0, hooks, 0.0, 0.0, 8.0)
		"blast_peel":
			if actor is CharacterBody3D:
				actor.velocity.y = 9.0
			if ring.is_valid():
				ring.call(ally.global_position + Vector3(0, 0.3, 0),
					Color(1.0, 0.5, 0.15), 6.0)
			if burst.is_valid():
				burst.call(ally.global_position + Vector3(0, 1.0, 0),
					Color(1.0, 0.5, 0.15), 48, 8.0)
			hit_threats(actor, ally, threat_list, 6.0, 15.0, hooks,
				0.0, 3.0, 12.0)
		"frost_peel":
			var dest: Vector3 = ally.global_position + Vector3(1.5, 0, 0)
			var anchors_dest := _hook(hooks,
				"structure_anchors")
			if anchors_dest.is_valid():
				dest = BlinkToolkit.resolve(
					actor.global_position, dest,
					anchors_dest.call(), false)
			var ground := _hook(hooks, "ground")
			actor.global_position = ground.call(dest) \
				if ground.is_valid() else dest
			if ring.is_valid():
				ring.call(ally.global_position + Vector3(0, 0.4, 0),
					Color(0.6, 0.9, 1.0), 4.0)
			if burst.is_valid():
				burst.call(ally.global_position + Vector3(0, 1.0, 0),
					Color(0.6, 0.9, 1.0), 48, 8.0)
			hit_threats(actor, ally, threat_list, 4.0, 20.0, hooks,
				0.0, 3.0)
		"backstab_peel":
			if not threat_list.is_empty():
				var foe2: Node3D = threat_list[0]
				var fwd: Vector3 = foe2.get("facing") \
					if foe2.get("facing") != null else Vector3(0, 0, -1)
				fwd.y = 0.0
				if fwd.length() < 0.01:
					fwd = Vector3(0, 0, -1)
				var peel_dest: Vector3 = foe2.global_position \
					- fwd.normalized() * 1.5
				var anchors_hook := _hook(hooks,
					"structure_anchors")
				if anchors_hook.is_valid():
					peel_dest = BlinkToolkit.resolve(
						actor.global_position, peel_dest,
						anchors_hook.call(), false)
				var ground := _hook(hooks, "ground")
				peel_dest.y = maxf(
					foe2.global_position.y + 0.1,
					ground.call(peel_dest).y
						if ground.is_valid() else peel_dest.y)
				actor.global_position = peel_dest
				hit_threats(actor, ally, [foe2], 6.0, 18.0, hooks, 2.0)
		"roundhouse_peel":
			if ring.is_valid():
				ring.call(ally.global_position + Vector3(0, 0.4, 0),
					Color(1.0, 0.7, 0.3), 2.5)
			hit_threats(actor, ally, threat_list, 2.5, 20.0, hooks,
				1.0, 0.0, 8.0)
		"light_peel":
			var dest2: Vector3 = ally.global_position + Vector3(-1.5, 0, 0)
			var anchors_dest2 := _hook(hooks,
				"structure_anchors")
			if anchors_dest2.is_valid():
				dest2 = BlinkToolkit.resolve(
					actor.global_position, dest2,
					anchors_dest2.call(), false)
			var ground2 := _hook(hooks, "ground")
			actor.global_position = ground2.call(dest2) \
				if ground2.is_valid() else dest2
			if burst.is_valid():
				burst.call(ally.global_position + Vector3(0, 1.0, 0),
					Color(1.0, 0.9, 0.4), 40, 6.0)
			hit_threats(actor, ally, threat_list, 8.0, 20.0, hooks, 2.0)
	return true


## Decision tick, throttled to 4 Hz (lag law): cooldowns and
## the Atlas leap timer run every call, ally picks do not.
## state carries started / run_over / revealed in and
## tick_left in and out; the caller syncs the float.
static func tick(delta: float, state: Dictionary,
		hooks: Dictionary) -> void:
	if not bool(state.get("started", false)) \
			or bool(state.get("run_over", false)) \
			or not bool(state.get("revealed", false)):
		return
	var rivals: Array = hooks.get("rivals", [])
	var ring := _hook(hooks, "ring")
	for rival in rivals:
		if not is_instance_valid(rival) \
				or bool(rival.get_meta(
					"arena_bystander", false)):
			continue
		rival.set_meta("synergy_cd",
			maxf(float(rival.get_meta("synergy_cd", 0.0)) - delta, 0.0))
		var leap_left := float(rival.get_meta("synergy_leap_left", 0.0))
		if leap_left > 0.0:
			leap_left -= delta
			rival.set_meta("synergy_leap_left", leap_left)
			if leap_left <= 0.0:
				var ally: Variant = rival.get_meta("synergy_leap_ally", null)
				rival.set_meta("synergy_leap_ally", null)
				if bool(rival.get_meta("kit_leap_slam", false)):
					# Class leap lands as a slam on foes,
					# never a shield on the target.
					rival.set_meta("kit_leap_slam", false)
					if ring.is_valid():
						ring.call(rival.global_position + Vector3(0, 0.3, 0),
							Color(1.0, 0.8, 0.4), 7.5)
					var foe_candidates := _hook(hooks, "foe_candidates")
					# Slam team follows disposition: friendly
					# teammate slams for "player", else "rival".
					var disp_hook := _hook(hooks, "disposition")
					var slam_team := "player" if disp_hook.is_valid() \
						and str(disp_hook.call(rival)) in ["friendly", "friend"] \
						else "rival"
					if foe_candidates.is_valid():
						for foe in foe_candidates.call(rival):
							if foe.global_position.distance_to(
									rival.global_position) < 7.5:
								var foe_health: Variant = health_of(foe, hooks)
								if foe_health != null:
									foe_health.take_hit({
										"damage": 18.0, "kind": "blunt",
										"mode": "melee", "team": slam_team,
										"from": rival, "chain": true})
								var slam_stun := 1.0
								var auto_hook := _hook(hooks, "auto_effect")
								if auto_hook.is_valid():
									slam_stun += float(auto_hook.call(
										str(rival.get_meta("archetype", "shield")),
										int(rival.get_meta("level", 1)),
										"slam_stun"))
								if StunGate.apply(foe, slam_stun):
									var foe_brain: Variant = foe.get("brain")
									if foe_brain != null:
										foe_brain.enabled = false
				elif ally != null and is_instance_valid(ally):
					atlas_land(rival, ally, hooks)
	var tick_left := float(state.get("tick_left", 0.0)) - delta
	if tick_left > 0.0:
		state["tick_left"] = tick_left
		return
	state["tick_left"] = 0.25
	var synergy_for := _hook(hooks, "synergy_for")
	var pick_ally := _hook(hooks, "pick_ally")
	if not synergy_for.is_valid() or not pick_ally.is_valid():
		return
	for rival in rivals:
		if not is_instance_valid(rival) or not bool(rival.get("alive")) \
				or bool(rival.get_meta(
					"arena_bystander", false)):
			continue
		var brain: Variant = rival.get("brain")
		if brain == null or not bool(brain.enabled):
			continue
		if float(rival.get_meta("synergy_cd", 0.0)) > 0.0:
			continue
		var archetype := str(rival.get_meta("archetype", ""))
		var row: Dictionary = synergy_for.call(archetype)
		if row.is_empty():
			continue
		var ally_list := allies(rival, archetype, hooks)
		var candidates: Array = []
		for ally in ally_list:
			var h := health_of(ally, hooks)
			if h == null:
				continue
			var threat_list := threats(rival, ally, ally_list, hooks)
			candidates.append({"node": ally,
				"hp_frac": float(h.health) / maxf(float(h.max_health), 1.0),
				"dist": rival.global_position.distance_to(ally.global_position),
				"threat_dist": threat_list[0].global_position.distance_to(
					ally.global_position) if not threat_list.is_empty() else 1e9,
				"threats": threat_list})
		var pick: Dictionary = pick_ally.call(archetype, candidates)
		if pick.is_empty():
			continue
		if fire(rival, archetype, pick["node"],
				pick["threats"], hooks):
			rival.set_meta("synergy_cd", float(row["cooldown"]))

extends RefCounted
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const SlowToolkit := preload(
	"res://addons/slow_toolkit/slow_toolkit.gd")
## Damage reaction dispatch toolkit (modular extraction,
## 2026-12-18): everything that happens after a body takes
## damage, moved verbatim from main.gd, no behavior
## change. Scoreboard first, then the status-tick early
## out, stealth breaks, seasonal aggro, player and rival
## monk retaliation, phantom and Blood Pact lifesteal,
## Wukong melee slow, knockback (Gatebreaker doubles the
## greatsword), hit feedback, and the player relic hit
## procs (Static Core / Arc Staff chain, Crit Explosion,
## Stormglass, Crit Cascade, Deadeye, Tempest Heart).
## Rival relic hit procs dispatch back out as a hook;
## their plans live in the rival_relic_procs addon.
##
## State in (caller syncs its vars around the call):
##   started, run_over (bools), class_id (String),
##   facing_yaw (float, player body facing; retaliation
##     geometry reads the body, never the camera),
##   cdr_mult (float duration multiplier, Swift Boots
##     0.9 default 1.0; Atlas retaliation ICD x cdr_mult).
## Hooks in, all optional, missing hooks render inert:
##   host (Node; atlas_retaliate_until /
##     atlas_retaliate_pending_until / tempest_hits meta
##     storage stays on the caller),
##   player() -> Node3D, player_attacker() -> Node,
##   damage_scale(weapon) -> float (fresh current scale;
##     retaliation never rides a stale swing scale),
##   is_friendly(body) -> bool (friend disposition,
##     nemesis ally, player-team summon: never countered),
##   rivals / creatures (shared Arrays by reference),
##   score_damage(amount, hit, body),
##   break_player_stealth(), break_rival_stealth(body),
##   best_weapon() -> Resource,
##   inherent_dagger() -> Resource (Artemis counter),
##   rival_inherent_dagger(body) -> Resource,
##   has_heirloom(id) -> bool,
##   is_dagger_title(title) -> bool,
##   heal_player(amount), effect(name) -> float,
##   behavior(relic_id) -> Dictionary,
##   is_monk_body(body) -> bool,
##   apply_monk_melee_slow(body),
##   blood(at, amount), popup(at, text, color),
##   burst(at, color, n, speed),
##   body_anim(body) -> Node, play_at(name, at),
##   foe_candidates(body) -> Array,
##   rival_hit_procs(dealer, body, amount, hit),
##   fan_lifesteal / fan_lifesteal_vs_bat (numbers,
##     caller is the single source).
## No autoload, no reach into game data or main state.
## Remove the caller's preload and thin dispatch to
## uninstall; damage lands with no reaction.


## Fresh run: retaliation ICD metas clear on the host.
## The game clock never rewinds, so a new run clears
## deadlines instead of inheriting the last run's.
static func clear_cooldowns(host: Node) -> void:
	if host == null:
		return
	host.set_meta("atlas_retaliate_until", 0.0)
	host.set_meta("atlas_retaliate_pending_until", 0.0)


static func _hook(hooks: Dictionary, key: String) -> Callable:
	var value: Variant = hooks.get(key, null)
	return value if value is Callable else Callable()


static func _call(hooks: Dictionary, key: String,
		args: Array = []) -> Variant:
	var hook := _hook(hooks, key)
	return hook.callv(args) if hook.is_valid() else null


static func _num(hooks: Dictionary, key: String) -> float:
	return float(hooks.get(key, 0.0))


## Missing hook reads false. bool(null) is a script
## error, so never bool() a hook result directly.
static func _flag(hooks: Dictionary, key: String,
		args: Array = []) -> bool:
	return _call(hooks, key, args) == true


static func react(amount: float, hit: Dictionary,
		body: Node3D, state: Dictionary,
		hooks: Dictionary) -> void:
	if body == null:
		return
	var player: Variant = _call(hooks, "player")
	var rivals: Array = hooks.get("rivals", [])
	var creatures: Array = hooks.get("creatures", [])
	var started := bool(state.get("started", false))
	var run_over := bool(state.get("run_over", false))
	var class_id := str(state.get("class_id", ""))
	var cdr_mult := float(state.get("cdr_mult", 1.0))
	if cdr_mult <= 0.0:
		cdr_mult = 1.0
	_call(hooks, "score_damage", [amount, hit, body])
	if bool(hit.get("status_tick", false)):
		# Bleed/poison tick: scoreboard + stealth, plus Lilith
		# bleed lifesteal at her base rate (bat 30%, else 15%,
		# plus lifesteal_bonus; never the Fan-of-Bats double).
		# Poison and every other class tick lifesteal-free.
		# The stacked tick number is the feedback; no popup
		# or chain procs per tick. Fan-of-Bats bleed
		# is exempt like the fan hit itself: it lands on stealth
		# entry, so its tick must not break that stealth and
		# kill the opener before it starts.
		if amount > 0.0 and not bool(hit.get("fan_bats", false)):
			if hit.get("from") == player:
				_call(hooks, "break_player_stealth")
			if body in rivals:
				_call(hooks, "break_rival_stealth", [body])
		if amount > 0.0 and class_id == "phantom" \
				and str(hit.get("kind", "")) == "bleed" \
				and hit.get("from") == player and body != player:
			var bleed_rate := (0.30 if str(body.get("kind")) == "bat"
				else 0.15) + _effect(hooks, "lifesteal_bonus")
			_call(hooks, "heal_player", [amount * bleed_rate])
		# Rival Lilith parity: her bleed feeds her too.
		var bleed_dealer: Variant = hit.get("from")
		if amount > 0.0 and str(hit.get("kind", "")) == "bleed" \
				and bleed_dealer != null and is_instance_valid(bleed_dealer) \
				and bleed_dealer in rivals \
				and str(bleed_dealer.get_meta("archetype", "")) == "phantom" \
				and body != bleed_dealer and bool(bleed_dealer.get("alive")):
			var r_rate := (0.30 if str(body.get("kind")) == "bat"
				else 0.15) + float(bleed_dealer.get_meta("lifesteal_bonus", 0.0))
			bleed_dealer.health_node.health = minf(
				float(bleed_dealer.health_node.max_health),
				float(bleed_dealer.health_node.health) + amount * r_rate)
		return
	# Stealth-kill stamp (L10 reset): capture was-
	# stealthed + lethal before the break below, so
	# death handlers can reset the vanish clock.
	var dealer0: Variant = hit.get("from")
	var body_health: Variant = body.get("health_node")
	var body_hp: Variant = body_health.get("health") \
		if body_health != null else null
	if amount > 0.0 and dealer0 != null \
			and is_instance_valid(dealer0) \
			and body_hp != null and float(body_hp) <= 0.0:
		var was_stealthed := false
		if dealer0 == player:
			was_stealthed = _flag(hooks, "player_stealthed")
		elif dealer0 in rivals:
			was_stealthed = bool(dealer0.get_meta(
				"stealthed", false))
		if was_stealthed:
			dealer0.set_meta("stealth_kill_stamp",
				GameClock.now())
	# Stealth breaks on damage dealt or taken. Relic damage
	# (hit.relic) never breaks it, either direction for rival.
	# Fan of bats is the stealth-entry strike; it never breaks
	# the stealth it just started.
	if amount > 0.0 and not bool(hit.get("relic", false)) \
			and not bool(hit.get("fan_bats", false)):
		if body == player:
			_call(hooks, "break_player_stealth")
		elif hit.get("from") == player:
			_call(hooks, "break_player_stealth")
		if body in rivals:
			_call(hooks, "break_rival_stealth", [body])
		var dealer: Variant = hit.get("from")
		if dealer != null and is_instance_valid(dealer) and dealer in rivals:
			_call(hooks, "break_rival_stealth", [dealer])
	if body in creatures and body.kind in ["beast", "boar", "wolf", "stag", "fawn"] and amount > 0.0:
		var attacker2: Variant = hit.get("from")
		if attacker2 != null and is_instance_valid(attacker2) and body.brain \
				and float(body.get_meta("stun_left", 0.0)) <= 0.0:
			body.brain.enabled = true
			body.brain._cached_foe = attacker2
			body.set_meta("aggro_until", GameClock.now() + 10.0)
	# Auto-retaliate: melee in hand, in real melee range.
	# Artemis always retaliates in melee range with her
	# inherent dagger, bow in hand or not (Micheal
	# 2026-12-20), but only from the front: back hits
	# cannot be retaliated (Micheal 2026-12-20 round
	# thirty-three). Front arc is facing dot > 0.5, the
	# same front gate generic retaliation uses; side
	# hits sit outside it.
	# Wukong always retaliates in melee range, any facing
	# (Micheal 2026-12-18), even mid swing-cooldown. Atlas
	# retaliates only on a back attack, 3x, max bleed, one
	# slow stack, 5s ICD (x cdr_mult, Swift) stamped
	# only when the counter
	# actually connects: a range whiff never burns it.
	# Geometry reads the player body facing, never the
	# camera: camera and body routinely disagree while
	# kiting, and health back-immunity means hit["back"]
	# is never set on Atlas, so body geometry is the gate.
	# A friendly attacker (friend disposition, nemesis
	# ally, player-team summon) is never countered.
	# Stun stops retaliation too: a stunned Atlas does
	# not counter (Micheal 2026-12-19, stun not working).
	if body == player and started and not run_over \
			and float(body.get_meta("stun_left", 0.0)) <= 0.0 \
			and not bool(hit.get("retaliation", false)):
		var attacker: Variant = hit.get("from")
		var artemis: bool = class_id == "archer"
		var weapon: Variant = _call(hooks,
			"inherent_dagger") if artemis else _call(
			hooks, "best_weapon")
		if weapon == null:
			weapon = _call(hooks, "best_weapon")
		var player_attacker: Variant = _call(hooks,
			"player_attacker")
		var friendly: bool = attacker != null \
			and is_instance_valid(attacker) \
			and _flag(hooks, "is_friendly", [attacker])
		if attacker != null and is_instance_valid(attacker) \
				and attacker != player and not friendly \
				and weapon != null \
				and player_attacker != null \
				and str(weapon.mode) == "melee":
			var to_full: Vector3 = attacker.global_position \
				- player.global_position
			var to := Vector3(to_full.x, 0.0, to_full.z)
			var facing_yaw := float(state.get(
				"facing_yaw", state.get("cam_yaw", 0.0)))
			var forward := Vector3(-sin(facing_yaw), 0,
				-cos(facing_yaw))
			var atlas: bool = class_id == "shield"
			var now: float = GameClock.now()
			var host: Variant = hooks.get("host", null)
			var icd_ok: bool = not atlas or host == null \
				or (now >= float(host.get_meta(
					"atlas_retaliate_until", 0.0)) \
				and now >= float(host.get_meta(
					"atlas_retaliate_pending_until", 0.0)))
			var back_attack: bool = bool(hit.get("back", false)) \
				or (to.length() > 0.01 \
				and forward.dot(to.normalized()) < -0.5)
			var monk: bool = class_id == "monk"
			# Range gate mirrors Attacker.melee_can_hit
			# exactly: horizontal reach + 0.6, vertical
			# tolerance 3.2. The old reach + 0.5 with no
			# vertical check both refused connectable
			# counters and swung at unreachable heights.
			var in_range: bool = to.length() > 0.01 \
				and to.length() <= float(weapon.reach) + 0.6 \
				and absf(to_full.y) <= 3.2
			var front_attack: bool = to.length() > 0.01 \
				and forward.dot(to.normalized()) > 0.5
			if icd_ok and in_range \
					and (monk or (artemis and front_attack) \
					or (atlas and back_attack) \
					or (not atlas and front_attack)):
				var widowmaker: bool = _flag(hooks,
					"is_dagger_title", [str(weapon.title)]) \
					and _flag(hooks, "has_heirloom",
						["dagger"])
				# Fresh scale from the caller, never the
				# stale value a farm swing or an old buff
				# left on the attacker.
				var fresh_scale: float = float(_call(hooks,
					"damage_scale", [weapon])) \
					if _hook(hooks, "damage_scale").is_valid() \
					else float(player_attacker.damage_scale)
				var prev_weapon: Variant = \
					player_attacker.weapon
				var prev_flags: Dictionary = \
					player_attacker.next_hit_flags.duplicate()
				var prev_wait: float = \
					float(player_attacker._wait)
				player_attacker.weapon = weapon
				player_attacker.damage_scale = fresh_scale \
					* (3.0 if atlas else 2.0 if widowmaker \
					else 1.0)
				var flags := {"retaliation": true,
					"retaliation_target": attacker}
				if atlas:
					# Max current bleed, one slow stack:
					# cap 5 inherent, 10 at L4, 20 at L9.
					# Double-base bleed from level 1.
					var level := int(state.get("level", 1))
					var cap := 20 if level >= 9 else \
						10 if level >= 4 else 5
					flags["bleed_stacks"] = cap
					flags["bleed_cap"] = cap
					flags["bleed_mult"] = 2.0
					flags["slow_stacks"] = 1
				player_attacker.next_hit_flags = flags
				if atlas or monk or artemis:
					# The ICD (Atlas) / always law (Wukong,
					# Artemis dagger)
					# is the gate, not the swing clock: a
					# back hit mid-swing still counters.
					player_attacker._wait = 0.0
				var resolve_wired := false
				if atlas and host != null \
						and "next_swing_resolve" \
						in player_attacker:
					resolve_wired = true
					host.set_meta(
						"atlas_retaliate_pending_until",
						now + 5.0 * cdr_mult)
					player_attacker.next_swing_resolve = \
						func(hits: int) -> void:
							if not is_instance_valid(host):
								return
							host.set_meta(
								"atlas_retaliate_pending_until",
								0.0)
							if hits > 0:
								host.set_meta(
									"atlas_retaliate_until",
									GameClock.now() + 5.0 * cdr_mult)
				var retaliated: bool = \
					player_attacker.attack(to)
				# Pending contact captured weapon, scale,
				# and flags by value; restore the live
				# attacker so no retaliation state leaks
				# into the next manual swing, fired or not.
				player_attacker.weapon = prev_weapon
				player_attacker.damage_scale = fresh_scale
				player_attacker.next_hit_flags = prev_flags
				if retaliated:
					if atlas and host != null \
							and not resolve_wired:
						host.set_meta(
							"atlas_retaliate_until", now + 5.0 * cdr_mult)
					player.press_attack()
				else:
					player_attacker._wait = prev_wait
					if "next_swing_resolve" \
							in player_attacker:
						player_attacker.next_swing_resolve = \
							Callable()
					if atlas and host != null:
						host.set_meta(
							"atlas_retaliate_pending_until",
							0.0)
	# Rival retaliation parity: Wukong always in melee
	# range; Artemis front arc only, inherent dagger,
	# bow or not (Micheal 2026-12-20); Atlas back attacks
	# only, 3x, max current
	# bleed stacks, one slow stack, 5s ICD stamped on
	# the counter swing (player numbers, player law).
	if body in rivals and started and not run_over \
			and float(body.get_meta("stun_left", 0.0)) <= 0.0 \
			and not bool(hit.get("retaliation", false)) \
			and (_flag(hooks, "is_monk_body", [body]) \
				or str(body.get_meta("archetype", "")) \
					in ["shield", "archer"]) \
			and body.alive \
			and hit.get("from") != null \
			and is_instance_valid(hit.get("from")):
		var r_attacker: Node3D = hit.get("from")
		var r_to_full: Vector3 = r_attacker.global_position \
			- body.global_position
		var r_to := Vector3(r_to_full.x, 0.0, r_to_full.z)
		var r_artemis: bool = str(body.get_meta(
			"archetype", "")) == "archer"
		var r_weapon: Resource = _call(hooks,
			"rival_inherent_dagger", [body]) \
			if r_artemis else body.best_weapon()
		if r_weapon == null:
			r_weapon = body.best_weapon()
		var r_atlas: bool = str(body.get_meta(
			"archetype", "")) == "shield"
		var r_forward: Vector3 = body.get("facing") \
			if body.get("facing") != null \
			else -body.global_transform.basis.z
		r_forward.y = 0.0
		var r_back: bool = r_to.length() > 0.01 \
			and r_forward.length() > 0.01 \
			and r_forward.normalized().dot(
				r_to.normalized()) < -0.5
		var r_front: bool = r_to.length() > 0.01 \
			and r_forward.length() > 0.01 \
			and r_forward.normalized().dot(
				r_to.normalized()) > 0.5
		var r_icd_ok: bool = not r_atlas or GameClock.now() \
			>= float(body.get_meta("atlas_retaliate_until", 0.0))
		if r_weapon != null and str(r_weapon.mode) == "melee" \
				and r_to.length() > 0.01 \
				and r_to.length() <= float(r_weapon.reach) + 0.6 \
				and absf(r_to_full.y) <= 3.2 \
				and r_icd_ok and ((r_atlas and r_back) \
					or (r_artemis and r_front) \
					or (not r_atlas and not r_artemis)):
			var r_prev_weapon: Variant = body.attacker.weapon
			var r_prev_flags: Dictionary = \
				body.attacker.next_hit_flags.duplicate()
			var r_prev_wait: float = float(body.attacker._wait)
			var r_prev_scale: float = float(
				body.attacker.damage_scale)
			body.attacker.weapon = r_weapon
			var r_flags := {"retaliation": true,
				"retaliation_target": r_attacker}
			if r_atlas:
				var r_level := int(body.get_meta("level", 1))
				var r_cap := 20 if r_level >= 9 else \
					10 if r_level >= 4 else 5
				r_flags["bleed_stacks"] = r_cap
				r_flags["bleed_cap"] = r_cap
				r_flags["bleed_mult"] = 2.0
				r_flags["slow_stacks"] = 1
				body.attacker.damage_scale = r_prev_scale * 3.0
			body.attacker.next_hit_flags = r_flags
			body.attacker._wait = 0.0
			var r_fired: bool = body.attacker.attack(r_to)
			body.attacker.weapon = r_prev_weapon
			body.attacker.next_hit_flags = r_prev_flags
			body.attacker.damage_scale = r_prev_scale
			if r_fired and r_atlas:
				# Flat 5s: cdr_mult is the PLAYER's
				# Swift Boots; rivals have no equivalent
				# and must not inherit his unlock
				# (round twenty-eight).
				body.set_meta("atlas_retaliate_until",
					GameClock.now() + 5.0)
			if not r_fired:
				body.attacker._wait = r_prev_wait
	if amount > 0.0 and hit.get("from") == player and class_id == "phantom" and body != player:
		# Fan of bats lifesteal is double her normal rates.
		var rate := (_num(hooks, "fan_lifesteal_vs_bat") if bool(hit.get("fan_bats", false)) and str(body.get("kind")) == "bat" \
			else _num(hooks, "fan_lifesteal") if bool(hit.get("fan_bats", false)) \
			else 0.30 if str(body.get("kind")) == "bat" else 0.15) \
			+ float(_call(hooks, "effect",
				["lifesteal_bonus"]) if _hook(hooks,
				"effect").is_valid() else 0.0)
		_call(hooks, "heal_player", [amount * rate])
	# Rival Lilith base lifesteal, player rates (15%,
	# 30% vs bats, plus lifesteal_bonus from passives).
	var ls_dealer: Variant = hit.get("from")
	if amount > 0.0 and ls_dealer != null and is_instance_valid(ls_dealer) \
			and ls_dealer in rivals and body != ls_dealer \
			and str(ls_dealer.get_meta("archetype", "")) == "phantom" \
			and bool(ls_dealer.get("alive")):
		var ls_rate := (0.30 if str(body.get("kind")) == "bat" else 0.15) \
			+ float(ls_dealer.get_meta("lifesteal_bonus", 0.0))
		ls_dealer.health_node.health = minf(
			float(ls_dealer.health_node.max_health),
			float(ls_dealer.health_node.health) + amount * ls_rate)
	if amount > 0.0 and hit.get("from") == player and body != player and _effect(hooks, "blood_pact") > 0.0 and not bool(hit.get("chain", false)):
		var behavior: Dictionary = _behavior(hooks,
			"blood_pact")
		_call(hooks, "heal_player", [minf(amount * 0.10 * float(behavior["stat_mult"]), 3.0 * float(behavior["heal_cap_mult"]))])
	# Wukong melee damage slows movement and attack speed
	# 30% (Micheal 2026-12-18); weapon swings only, the
	# kick/FoF chain AoE carries its own slow rules. The old
	# monk_slow meta was set here and read by nobody.
	if amount > 0.0 and body != hit.get("from") \
			and str(hit.get("mode", "")) == "melee" \
			and hit.get("weapon") != null \
			and not bool(hit.get("chain", false)) \
			and _flag(hooks, "is_monk_body",
				[hit.get("from")]):
		_call(hooks, "apply_monk_melee_slow", [body])
	var kb := float(hit.get("knockback", 0.0))
	# Gatebreaker heirloom: greatsword cleave knocks foes
	# twice as far.
	if hit.get("from") == player and hit.get("weapon") != null \
			and str(hit["weapon"].get("title")) == "Greatsword" \
			and _flag(hooks, "has_heirloom",
				["greatsword"]):
		kb *= 2.0
	if kb > 0.0 and hit.get("direction") != null and body is CharacterBody3D:
		body.velocity += Vector3(hit["direction"].x, 0, hit["direction"].z) * kb
	if amount > 0.0:
		_call(hooks, "blood",
			[body.global_position + Vector3(0, 1.2, 0), amount])
		var body_anim: Variant = _call(hooks, "body_anim",
			[body])
		if body_anim != null:
			body_anim.flinch(hit.get("direction", Vector3.ZERO), bool(hit.get("crit", false)))
			body_anim.hit_flash(bool(hit.get("crit", false)))
		if body.get("_visual") != null:
			body._visual.scale = Vector3(1.15, 0.85, 1.15)
		_call(hooks, "popup",
			[body.global_position + Vector3(0, 2.4, 0),
			str(int(round(amount))),
			Color(1.0, 0.4, 0.2) if bool(hit.get("crit", false)) else Color(1.0, 0.85, 0.4)])
		_call(hooks, "play_at", ["hit", body.global_position])
	if hit.get("from") == player and (_effect(hooks, "static_core") > 0.0 \
			or str(_best_weapon_title(hooks)) == "Arc Staff") \
			and not bool(hit.get("chain", false)):
		var from_body: Node3D = body
		var hit_set := [body]
		# Storm Ledger heirloom: chain arcs jump one extra
		# target when the Arc Staff is in hand.
		var bounces := 5 if str(_best_weapon_title(hooks)) == "Arc Staff" \
			and _flag(hooks, "has_heirloom",
				["arc_staff"]) else 4
		# Leveled kept Static Core jumps extra targets
		# (behavior extra_targets had no consumer at all).
		bounces += int(_behavior(hooks,
			"static_core")["extra_targets"])
		for bounce in bounces:
			var next_foe: Node3D = null
			for foe in _foes(hooks, player):
				if foe not in hit_set and foe.global_position.distance_to(from_body.global_position) < 8.0:
					next_foe = foe
					break
			if next_foe == null:
				break
			hit_set.append(next_foe)
			next_foe.health_node.take_hit({"damage": 8.0 - bounce, "kind": "pierce",
				"mode": "projectile", "team": "player", "from": player, "chain": true, "relic": true})
			_call(hooks, "arc", [from_body.global_position + Vector3(0, 1.2, 0), next_foe.global_position + Vector3(0, 1.2, 0), Color(0.7, 0.85, 1.0)])
			from_body = next_foe
	if hit.get("from") == player and amount > 0.0 and not bool(hit.get("chain", false)) and _effect(hooks, "crit_explosion") > 0.0 and bool(hit.get("crit", false)):
		for foe in _foes(hooks, player):
			if foe != body and foe.global_position.distance_to(body.global_position) < 6.0:
				foe.health_node.take_hit({"damage": 16.0, "kind": "blunt",
					"mode": "melee", "team": "player", "from": player, "chain": true, "relic": true})
	if hit.get("from") == player and amount > 0.0 and not bool(hit.get("chain", false)) and _effect(hooks, "crit_explosion") > 0.0 and bool(hit.get("crit", false)):
		_call(hooks, "ring", [body.global_position + Vector3(0, 0.5, 0), Color(1.0, 0.8, 0.3), 6.0])
	if hit.get("from") == player and body != player and not bool(hit.get("chain", false)):
		if _effect(hooks, "stormglass_lens") > 0.0:
			SlowToolkit.apply(body, 1.5, 0.5)
		if bool(hit.get("crit", false)):
			if _effect(hooks, "crit_cascade") > 0.0:
				player._dash_cooldown = 0.0
			if _effect(hooks, "deadeye_lens") > 0.0:
				SlowToolkit.apply(body, 2.0, 0.5)
		if _effect(hooks, "tempest_heart") > 0.0:
			var host: Variant = hooks.get("host", null)
			var hits := (int(host.get_meta("tempest_hits", 0)) \
				if host != null else 0) + 1
			if host != null:
				host.set_meta("tempest_hits", hits)
			if hits % 5 == 0:
				body.health_node.take_hit({"damage": 16.0, "kind": "pierce", "mode": "projectile", "team": "player", "from": player, "chain": true, "relic": true})
				_call(hooks, "burst",
					[body.global_position + Vector3(0, 2.0, 0),
					Color(0.7, 0.85, 1.0), 32, 8.0])
	# Rival hit procs: same relics, rival body. Chain hits
	# from the procs themselves never re-proc (plan gates).
	var dealer: Variant = hit.get("from")
	if dealer != null and is_instance_valid(dealer) \
			and dealer in rivals and body != dealer:
		_call(hooks, "rival_hit_procs",
			[dealer, body, amount, hit])
	if body.has_method("refresh_label"):
		body.refresh_label()
		body.refresh_weapon_visual() if body.has_method("refresh_weapon_visual") else null


static func _effect(hooks: Dictionary, name: String) -> float:
	var hook := _hook(hooks, "effect")
	return float(hook.call(name)) if hook.is_valid() else 0.0


## Neutral behavior when the hook is missing, so a bare
## call reads level 1 instead of crashing on a key.
static func _behavior(hooks: Dictionary,
		relic_id: String) -> Dictionary:
	var hook := _hook(hooks, "behavior")
	if hook.is_valid():
		return hook.call(relic_id)
	return {"stat_mult": 1.0, "heal_cap_mult": 1.0,
		"extra_targets": 0}


static func _best_weapon_title(hooks: Dictionary) -> String:
	var weapon: Variant = _call(hooks, "best_weapon")
	return str(weapon.title) if weapon != null else ""


static func _foes(hooks: Dictionary, body: Variant) -> Array:
	var hook := _hook(hooks, "foe_candidates")
	return hook.call(body) if hook.is_valid() else []

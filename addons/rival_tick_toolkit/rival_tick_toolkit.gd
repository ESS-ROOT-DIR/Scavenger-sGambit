extends RefCounted
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const FloorClamp := preload(
	"res://addons/floor_clamp/floor_clamp.gd")
## Rival tick dispatch toolkit (modular extraction,
## 2026-12-19): the per-frame rival update moved verbatim
## from main.gd, no behavior change. Passive XP leveling
## with the auto-level table (HP/damage/speed/crit deltas
## land with the level), mobility reapply, map-bound
## clamp, respawn timer (champion/nemesis/ally never
## respawn), Brain bias and portal drive from act-constant
## caches (recomputing per frame rebuilt an RNG and
## reshuffled the roster 60x a second, lag hunt), phase
## multipliers, center preference from the 1-minute mark,
## predator hunt on a wounded player, class speed/kite
## kits with the Artemis rabbit bond, phase-invulnerable
## and stealth timers, class-ability dispatch on its
## cooldown, label/weapon refresh, then team synergy.
##
## State in (caller syncs its vars around the call):
##   elapsed, health, max_health (floats), act,
##   run_serial (ints), phase (String), rival_relics
##   (Array by rival index; reassigned between acts, so
##   it rides state, never the cached hooks).
## Hooks in, all optional, missing hooks render inert:
##   rivals / spawns (shared Arrays by reference; the
##     caller only clears/appends them),
##   rival_archetype(i) -> String,
##   auto_effects_at(arch, level) -> Dictionary,
##   auto_effect(arch, level, key) -> float,
##   apply_rival_mobility(rival, arch, level),
##   ground(spawn: Vector2) -> Vector3,
##   set_rival_stealth(rival, on), enable_body(rival),
##   brain_bias(owned) -> Dictionary,
##   run_mult(phase, key) -> float,
##   act_length(act) -> float,
##   portal_drive(i) -> Dictionary,
##   rabbit_stack_count(at) -> int,
##   rabbit_mult(stacks, level) -> float,
##   rival_class_ability(rival, arch),
##   tick_team_synergy(delta),
##   npc_xp_per_level / artemis_speed_mult (numbers,
##     caller is the single source).
## No autoload, no reach into game data or main state.
## Remove the caller's preload and thin dispatch to
## uninstall; rivals stop leveling, respawning, and
## thinking.


static func _hook(hooks: Dictionary, key: String) -> Callable:
	var value: Variant = hooks.get(key, null)
	return value if value is Callable else Callable()


static func _call(hooks: Dictionary, key: String,
		args: Array = []) -> Variant:
	var hook := _hook(hooks, key)
	return hook.callv(args) if hook.is_valid() else null


static func _num(hooks: Dictionary, key: String) -> float:
	return float(hooks.get(key, 0.0))


static func _arch(hooks: Dictionary, i: int) -> String:
	var hook := _hook(hooks, "rival_archetype")
	return str(hook.call(i)) if hook.is_valid() else ""


static func _effects_at(hooks: Dictionary, arch: String,
		level: int) -> Dictionary:
	var hook := _hook(hooks, "auto_effects_at")
	if not hook.is_valid():
		return {}
	var out: Variant = hook.call(arch, level)
	return out if out is Dictionary else {}


static func _auto_effect(hooks: Dictionary, arch: String,
		level: int, key: String) -> float:
	var hook := _hook(hooks, "auto_effect")
	return float(hook.call(arch, level, key)) \
		if hook.is_valid() else 0.0


static func _ground(hooks: Dictionary, at: Vector2) -> Vector3:
	var hook := _hook(hooks, "ground")
	if not hook.is_valid():
		return Vector3(at.x, 0.1, at.y)
	var out: Variant = hook.call(at)
	return out if out is Vector3 else Vector3(at.x, 0.1, at.y)


static func _brain_bias(hooks: Dictionary,
		owned: Array) -> Dictionary:
	var hook := _hook(hooks, "brain_bias")
	if hook.is_valid():
		var out: Variant = hook.call(owned)
		if out is Dictionary and not out.is_empty():
			return out
	return {"u_farm": 1.0, "u_fight": 1.0, "sight": 1.0,
		"aggression": 0.0}


static func _run_mult(hooks: Dictionary, phase: String,
		key: String) -> float:
	var hook := _hook(hooks, "run_mult")
	return float(hook.call(phase, key)) \
		if hook.is_valid() else 1.0


static func _act_length(hooks: Dictionary, act: int) -> float:
	var hook := _hook(hooks, "act_length")
	return float(hook.call(act)) if hook.is_valid() else 0.0


static func _portal_drive(hooks: Dictionary,
		i: int) -> Dictionary:
	var hook := _hook(hooks, "portal_drive")
	if hook.is_valid():
		var out: Variant = hook.call(i)
		if out is Dictionary and not out.is_empty():
			return out
	return {"label": "", "mult": 1.0, "start": 0.0}


static func _rabbit_count(hooks: Dictionary,
		at: Vector3) -> int:
	var hook := _hook(hooks, "rabbit_stack_count")
	return int(hook.call(at)) if hook.is_valid() else 0


static func _rabbit_mult(hooks: Dictionary,
		stacks: int, level: int = 1) -> float:
	var hook := _hook(hooks, "rabbit_mult")
	return float(hook.call(stacks, level)) \
		if hook.is_valid() else 1.0


static func tick(delta: float, state: Dictionary,
		hooks: Dictionary) -> void:
	var rivals: Array = hooks.get("rivals", [])
	var spawns: Array = hooks.get("spawns", [])
	var rival_relics: Array = state.get("rival_relics", [])
	var elapsed := float(state.get("elapsed", 0.0))
	var act := int(state.get("act", 0))
	var phase := str(state.get("phase", ""))
	var run_serial := int(state.get("run_serial", 0))
	var health := float(state.get("health", 0.0))
	var max_health := float(state.get("max_health", 0.0))
	for rival in rivals:
		# Arena bystanders tick nothing (round one
		# hundred one): invisible rivals in the
		# nemesis stage were bystanders gaining XP,
		# firing kits, and hunting through this tick.
		if bool(rival.get_meta("arena_bystander", false)):
			continue
		# Dead rivals gain no XP: the level heal raised a
		# corpse above zero with brain/physics/collision
		# still off, blocking the center invisible under
		# her minimap dot (Iris, Micheal 2026-12-19).
		if is_instance_valid(rival) and rival.alive:
			var rxp := float(rival.get_meta("xp", 0.0)) + delta * 2.0
			var rlevel := int(rival.get_meta("level", 1))
			while rlevel < 10 and rxp >= _num(hooks, "npc_xp_per_level") * rlevel:
				rxp -= _num(hooks, "npc_xp_per_level") * rlevel
				rlevel += 1
				# Auto-boost delta lands with the level, same
				# table as the player (HP/damage/speed/crit).
				var rarch := _arch(hooks, rivals.find(rival))
				var delta_fx := _effects_at(hooks, rarch, rlevel)
				var hp_gain := 10.0 + float(delta_fx.get("max_health", 0.0))
				rival.max_health += hp_gain
				rival.health_node.max_health = rival.max_health
				rival.health_node.health = minf(rival.max_health,
					rival.health_node.health + hp_gain)
				if rival.attacker:
					rival.attacker.damage_scale += float(
						delta_fx.get("damage", 0.0))
					rival.set_meta("base_damage_scale",
						float(rival.get_meta(
							"base_damage_scale",
							rival.attacker.damage_scale))
						+ float(delta_fx.get("damage", 0.0)))
				rival.set_meta("auto_move_speed",
					_auto_effect(hooks, rarch, rlevel, "move_speed"))
				if rival.abilities:
					rival.abilities.crit_chance += float(
						delta_fx.get("crit_chance", 0.0))
				# Stat-block keys the delta used to drop
				# (armor/shield/dodge/deadeye/lifesteal/
				# crit_mult): main applies them, it owns
				# worn armor and the dodge fold.
				_call(hooks, "apply_level_delta",
					[rival, rarch, rlevel, delta_fx])
			# L9 HoT tier parity: same hp_regen rate the
			# player ticks, alive only, capped at max.
			var regen := _auto_effect(hooks,
				_arch(hooks, rivals.find(rival)),
				mini(rlevel, 10), "hp_regen")
			if regen > 0.0 and rival.health_node.health > 0.0:
				rival.health_node.health = minf(
					float(rival.health_node.max_health),
					float(rival.health_node.health)
						+ regen * delta)
			rival.set_meta("xp", rxp)
			rival.set_meta("level", mini(rlevel, 10))
			_call(hooks, "apply_rival_mobility",
				[rival, _arch(hooks, rivals.find(rival)),
					mini(rlevel, 10)])
	for rival in rivals:
		if bool(rival.get_meta("arena_bystander", false)):
			continue
		var flat := Vector2(rival.global_position.x, rival.global_position.z)
		if flat.length() > 57.0:
			var clamped := flat.normalized() * 57.0
			rival.global_position.x = clamped.x
			rival.global_position.z = clamped.y
	for rival in rivals:
		if bool(rival.get_meta("arena_bystander", false)):
			continue
		# Floor failsafe + respawn settling (Micheal
		# 2026-12-20): below the heightmap floor lifts
		# to a drop; brain waits until the body lands
		# on the map, marker/blocker read the same meta.
		if rival.alive:
			var floor_y := _ground(hooks, Vector2(
				rival.global_position.x,
				rival.global_position.z)).y - 0.1
			# Floor clamp, not the old +3 teleport
			# (Micheal 2026-12-20 08:57 still hopping
			# Acts 3/4): steep-slope grounded rivals
			# read sunk against centre height and the
			# +3 drop looped spastically, brain off
			# each fall. Grounded never lifts; airborne
			# sunk settles damped; only deep airborne
			# rescue reads as respawn settling.
			var now_s := Time.get_ticks_msec() / 1000.0
			var verdict: Dictionary = FloorClamp.decide(
				rival.global_position.y, floor_y, now_s,
				float(rival.get_meta(
					"floor_lift_at", -99.0)),
				rival.is_on_floor())
			if bool(verdict["lift"]):
				var deep: bool = floor_y \
					- rival.global_position.y \
					> FloorClamp.DEFAULT_DEEP_SINK
				rival.global_position.y = \
					float(verdict["y"])
				rival.velocity.y = float(verdict["vy"])
				rival.set_meta("floor_lift_at", now_s)
				if deep:
					rival.set_meta(
						"respawn_settling", true)
					if rival.get("brain") != null:
						rival.brain.enabled = false
			elif bool(rival.get_meta("respawn_settling", false)) \
					and (rival.is_on_floor()
					or rival.global_position.y \
						<= floor_y + 0.6):
				rival.set_meta("respawn_settling", false)
				if rival.get("brain") != null:
					rival.brain.enabled = true
		# Visibility invariant: alive and not veiled means
		# visible, every tick, whatever hid it (cached
		# body, death fall, stealth leak). Vex right in
		# front invisible, Micheal 2026-12-19.
		# Arena bystanders stay out (Micheal 2026-12-20
		# 09:03 multiple nemesis): the visibility
		# invariant unhid every hidden bystander.
		if rival.alive and not bool(
				rival.get_meta("arena_bystander", false)) \
				and bool(rival.get_meta(
					"death_handled", false)):
			# Alive but death-handled: some heal raised a
			# corpse. Restore the whole body, never a sunk
			# invisible blocker.
			rival.set_meta("death_handled", false)
			var anim: Node = rival.get_node_or_null("LimbAnim")
			if anim != null and anim.has_method("reset_pose"):
				anim.reset_pose()
			rival.visible = true
			_call(hooks, "enable_body", [rival])
		if rival.alive and not bool(
				rival.get_meta("arena_bystander", false)) \
				and not bool(
				rival.get_meta("stealthed", false)) \
				and not rival.visible:
			rival.visible = true
		if not rival.alive:
			# Champion, nemesis, and downed ally never respawn:
			# the offer/arena resolves from their death, and a
			# respawned nemesis could be re-killed for rewards.
			if bool(rival.get_meta("apex_champion", false)) \
					or bool(rival.get_meta("nemesis_body", false)) \
					or bool(rival.get_meta("arena_bystander", false)) \
					or bool(rival.get_meta("nemesis_ally", false)):
				continue
			var left := float(rival.get_meta("respawn_left", 12.0)) - delta
			rival.set_meta("respawn_left", left)
			if left <= 0.0:
				var spawn_i := rivals.find(rival) + 1
				var at: Vector2 = spawns[spawn_i] \
					if spawn_i < spawns.size() else Vector2.ZERO
				rival.respawn(_ground(hooks, at))
				_call(hooks, "set_rival_stealth", [rival, false])
				_call(hooks, "enable_body", [rival])
				# Endless secret nemesis roll rides the
				# respawn (round eighty-eight).
				_call(hooks, "on_respawn", [rival])
			continue
		var tech_rush := 1.6 if elapsed < 60.0 else 1.0
		# Bias + portal drive are act-constant (relics and the
		# seeded drive draw change between acts, never within);
		# recomputing them per rival per frame rebuilt an RNG
		# and reshuffled the roster 60x a second (lag hunt).
		var owned: Array = rival_relics[rivals.find(rival)] \
			if rivals.find(rival) < rival_relics.size() else []
		var bias_key := hash(owned)
		var bias: Dictionary = rival.get_meta("brain_bias_cache", {})
		if bias.is_empty() or int(rival.get_meta("brain_bias_key", 0)) != bias_key:
			bias = _brain_bias(hooks, owned)
			rival.set_meta("brain_bias_cache", bias)
			rival.set_meta("brain_bias_key", bias_key)
		rival.brain.u_farm = 55.0 * _run_mult(hooks, phase, "farm") \
			* tech_rush * float(bias["u_farm"])
		rival.brain.u_fight = 25.0 * _run_mult(hooks, phase, "fight") \
			* float(bias["u_fight"])
		rival.brain.sight = 25.0 * _run_mult(hooks, phase, "sight") \
			* float(bias["sight"])
		rival.brain.engage_range = rival.brain.sight
		# Center relic preference from the 1-minute mark,
		# harder inside 15 s, lively drive: some come, some do not.
		var drive_key := "%d:%d:%d" % [run_serial, act, rivals.size()]
		var drive: Dictionary = rival.get_meta("portal_drive_cache", {})
		if drive.is_empty() or str(rival.get_meta("portal_drive_key", "")) != drive_key:
			drive = _portal_drive(hooks, rivals.find(rival))
			rival.set_meta("portal_drive_cache", drive)
			rival.set_meta("portal_drive_key", drive_key)
		rival.set_meta("portal_drive", drive["label"])
		rival.brain.u_portal = rival.brain.portal_weight(
			_act_length(hooks, act) - elapsed,
			float(drive["mult"]), float(drive["start"]))
		rival.brain.portal_pos = Vector3.ZERO
		# Predator: wounded player gets hunted, third-party cleanup.
		if health < max_health * 0.35:
			rival.brain.u_fight *= 3.0
			rival.brain.aggression = 1.0
		else:
			rival.brain.aggression = clampf(0.75
				+ float(bias["aggression"]), 0.0, 1.0)
		# Brain class kits: Archer kites/traps range, Climber height/speed,
		# Bomber slow distance + big bomb/death boom awareness.
		var arch: String = _arch(hooks, rivals.find(rival))
		if arch == "archer":
			var rabbit_mult := _rabbit_mult(hooks,
				_rabbit_count(hooks, rival.global_position),
				int(rival.get_meta("level", 1)))
			rival.speed_scale = _num(hooks, "artemis_speed_mult") * rabbit_mult
			if rival.attacker:
				var bow_hook := _hook(hooks,
					"artemis_attack_cooldown_mult")
				# Rival base attack speed -20% stacks over
				# bow/rabbit cadence; player never slowed.
				rival.attacker.base_cooldown_mult = 1.25 * \
					(float(bow_hook.call(rival.attacker.weapon,
						_rabbit_count(hooks,
							rival.global_position),
						int(rival.get_meta("level", 1)))) \
					if bow_hook.is_valid() else 1.0 / rabbit_mult)
			rival.brain.kite_scale = 1.6
		elif arch == "climber":
			rival.speed_scale = 1.26
			rival.brain.kite_scale = 0.7
		elif arch == "bomber":
			rival.speed_scale = 0.70
			rival.brain.kite_scale = 1.4
		elif arch == "phantom":
			rival.speed_scale = 1.15
			rival.brain.kite_scale = 0.8
		elif arch == "starfall":
			rival.speed_scale = 1.15
			rival.brain.kite_scale = 1.5
		elif arch == "shield":
			rival.speed_scale = 0.90
			rival.brain.kite_scale = 0.8
		else:
			rival.speed_scale = 1.0
		# Relic and auto-level speed fold on every class
		# (round 21: relic speed used to fold archer-only,
		# class branches overwrote it for everyone else,
		# while player _effect folded both always).
		rival.speed_scale *= (1.0 + float(
			rival.get_meta("relic_move_speed", 0.0))) \
			* (1.0 + float(
				rival.get_meta("auto_move_speed", 0.0)))
		# Veil strike parity: stealthed phantom hits at
		# base + 1 + veil_strike, derived every tick from
		# the stored base so respawn/stealth clears can
		# never strand the bonus or wipe premium scaling.
		if arch == "phantom" and rival.attacker:
			var base_scale := float(rival.get_meta(
				"base_damage_scale",
				rival.attacker.damage_scale))
			rival.attacker.damage_scale = base_scale + (
				1.0 + _auto_effect(hooks, arch,
					int(rival.get_meta("level", 1)),
					"veil_strike")
				if bool(rival.get_meta("stealthed", false))
				else 0.0)
		if rival.health_node.invulnerable and float(
				rival.get_meta("phase_until", 0.0)) > 0.0 and float(
				rival.get_meta("phase_until", 0.0)) \
				<= GameClock.now() and float(
				rival.get_meta("ascent_until", 0.0)) \
				<= GameClock.now():
			rival.health_node.invulnerable = false
			rival.set_meta("phase_until", 0.0)
		if bool(rival.get_meta("stealthed", false)):
			var stealth_left := float(rival.get_meta("stealth_left", 0.0)) - delta
			rival.set_meta("stealth_left", stealth_left)
			if stealth_left <= 0.0:
				_call(hooks, "set_rival_stealth", [rival, false])
		# Rival class abilities, player parity: plan from
		# the toolkit (gates/cooldowns), dispatch here.
		var kit_cd := float(rival.get_meta("kit_cd", 0.0)) - delta
		rival.set_meta("kit_cd", kit_cd)
		# Split dash/jump kit clocks (round eighty-seven
		# combos): either slot ready may fire.
		for slot in ["kit_dash_cd", "kit_jump_cd"]:
			rival.set_meta(slot,
				float(rival.get_meta(slot, 0.0)) - delta)
		var slot_ready := float(rival.get_meta(
				"kit_dash_cd", 0.0)) <= 0.0 \
			or float(rival.get_meta(
				"kit_jump_cd", 0.0)) <= 0.0
		if float(rival.get_meta("ascent_until", 0.0)) > 0.0:
			_call(hooks, "rival_sky_tick", [rival, delta])
		# Stun stops the kit too (Atlas bash, Micheal
		# 2026-12-19): brain off alone let a stunned rival
		# fire its class ability and bash straight back.
		# One exception (Micheal 2026-12-23): Iris Heroic
		# Leap is her CC break, player parity. Dispatch
		# may run stunned only when the leap slot is ready;
		# rival_class_abilities refuses every non-leap plan.
		var stunned := float(
			rival.get_meta("stun_left", 0.0)) > 0.0
		var leap_break_ready := arch == "shield" \
			and int(rival.get_meta("level", 1)) >= 5 \
			and float(rival.get_meta(
				"kit_jump_cd", 0.0)) <= 0.0
		# Merlin Blink and Vesta Ascension are CC
		# breaks too (Micheal 2026-12-23), player
		# parity: dispatch stunned only when the
		# break slot is ready; abilities refuse
		# every other plan.
		var blink_break_ready := arch == "mage" \
			and int(rival.get_meta("level", 1)) >= 3 \
			and float(rival.get_meta(
				"kit_dash_cd", 0.0)) <= 0.0
		var ascent_break_ready := arch == "healer" \
			and int(rival.get_meta("level", 1)) >= 5 \
			and float(rival.get_meta(
				"kit_jump_cd", 0.0)) <= 0.0
		if (kit_cd <= 0.0 or slot_ready) \
				and (not stunned or leap_break_ready
					or blink_break_ready
					or ascent_break_ready):
			_call(hooks, "rival_class_ability", [rival, arch])
		# Zephyr landing slam parity (Micheal 2026-12-20
		# 11:19): track each rival's fall peak; a climber
		# at L5+ landing from over 1.2m slams 3x/5x via
		# the caller's hook, damage only, no bleed.
		if rival.alive:
			if not rival.is_on_floor():
				rival.set_meta("fall_peak", maxf(
					float(rival.get_meta("fall_peak", -INF)),
					rival.global_position.y))
			elif rival.has_meta("fall_peak"):
				var drop: float = float(rival.get_meta("fall_peak")) \
					- rival.global_position.y
				rival.remove_meta("fall_peak")
				if _arch(hooks, rivals.find(rival)) == "climber" and drop > 1.2 \
						and int(rival.get_meta("level", 1)) >= 5:
					_call(hooks, "rival_zephyr_landing_slam",
						[rival, drop])
		rival.refresh_label()
		rival.refresh_weapon_visual()
	_call(hooks, "tick_team_synergy", [delta])

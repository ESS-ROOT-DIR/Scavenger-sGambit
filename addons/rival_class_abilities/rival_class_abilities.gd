extends RefCounted
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const StunGate := preload(
	"res://addons/stun_gate/stun_gate.gd")
const BlinkToolkit := preload(
	"res://addons/blink_toolkit/blink_toolkit.gd")
const Cleanse := preload(
	"res://addons/cleanse/cleanse.gd")
## Cleanse adapter (round174): caller-named CC
## keys the generic cleanse sheds with stun and
## the shared slow slots. Monk slows and chakram
## stacks are this game's CC, named here.
const CLEANSE_CC_TIMERS := ["monk_kick_slow_left",
	"monk_melee_slow_left"]
const CLEANSE_CC_ARRAYS := ["chakram_slow_stacks"]
const SlowToolkit := preload(
	"res://addons/slow_toolkit/slow_toolkit.gd")
## Rival class-ability parity toolkit: plans plus
## dispatch. Pure plan: given archetype, level,
## nearest-foe distance, own HP fraction, and
## disposition toward the player, returns the class
## ability a rival fires now (or "" for none) with the
## player-matching cooldown. Dispatch applies the plan
## on the rival body at player numbers; the game owns
## bodies and match state and passes its world in as
## hooks. No reach into game data.
##
## Parity law (same gates as the player): Artemis trap
## from level 1 (vines at 5), class dash tech at
## level 3, class jump tech at level 5. Below the gate
## a rival has only normal dash/jump, like the player.
## Jump tech is preferred when its range band is met
## and the class has one; otherwise dash tech.
## Cooldowns are the player's: dash table values and
## jump-ability values (leap 10, frost 20, big bomb
## 24, shadow step 45, flash 30, trap 20/vines 15).

const DASH_LEVEL := 3
## Timer bomb fuse, both Vulcans exactly 3s
## (Micheal 2026-12-21 10:37 EST), no proximity
## fuse. Ability damage 100 center to 25 rim,
## player parity; death bomb double in main.
const BIG_BOMB_FUSE := 3.0
const BIG_BOMB_DAMAGE := 100.0
const BIG_BOMB_RIM_DAMAGE := 25.0

## Foes include the player, whose Health is a child node,
## not a health_node property (rivals/creatures carry one).
## Horizontal away vector: kit hops and knockbacks
## never read the height difference. Full 3D
## normalized launched Artemis upward off a
## downhill foe and slammed her down off an uphill
## one, every trap/scatter (Micheal 2026-12-21,
## Artemis bouncing Act 2).
static func _flat_away(from: Vector3,
		to: Vector3) -> Vector3:
	var away := from - to
	away.y = 0.0
	return away.normalized() \
		if away.length() > 0.01 else Vector3.ZERO
static func _health_of(body: Node) -> Variant:
	var hn: Variant = body.get("health_node")
	return hn if hn != null else body.get_node_or_null("Health")
const JUMP_LEVEL := 5

## plan(...) -> {action, cooldown} or {} for none.
## foe_dist is distance to the nearest foe candidate
## (disposition-gated by the caller), 1e9 when none.
## disposition only gates Lilith's veil: neutral and
## friendly Lilith never vanish to hunt.
static func plan(archetype: String, level: int,
		foe_dist: float, hp_frac: float,
		disposition: String) -> Dictionary:
	if foe_dist > 14.0:
		return {}
	match archetype:
		"archer":
			# Trap is her jump button from level 1.
			if foe_dist < 5.0:
				return {"action": "trap",
					"cooldown": 15.0 if level >= JUMP_LEVEL else 20.0}
			# Scatter volley (auto L5) widens dispatch
			# to 9m; the plan band must reach it or the
			# volley only fires in the 5-6m sliver.
			if level >= DASH_LEVEL and foe_dist < \
					(9.0 if level >= JUMP_LEVEL else 6.0):
				return {"action": "scatter", "cooldown": 8.0}
		"shield":
			if level >= JUMP_LEVEL and foe_dist >= 4.0 \
					and foe_dist < 12.0:
				return {"action": "leap", "cooldown": 10.0}
			if level >= DASH_LEVEL and foe_dist < 7.5:
				return {"action": "bash", "cooldown": 3.0}
		"climber":
			if level >= DASH_LEVEL and foe_dist < 6.0:
				return {"action": "grapple", "cooldown": 10.0}
		"bomber":
			# Rocket is dash tech, big bomb jump tech:
			# close foe rockets at every level past the
			# dash gate, else the L3/L6 fire trail was
			# unreachable once big bomb unlocked.
			if level >= DASH_LEVEL and foe_dist < 4.0:
				return {"action": "rocket", "cooldown": 8.0}
			if level >= JUMP_LEVEL and foe_dist < 8.0:
				return {"action": "big_bomb", "cooldown": 24.0}
		"mage":
			if level >= JUMP_LEVEL and foe_dist < 4.0:
				return {"action": "frost", "cooldown": 20.0}
			if level >= DASH_LEVEL and foe_dist < 5.0:
				return {"action": "blink", "cooldown": 5.0}
		"healer":
			# Ascension is her jump tech (Micheal
			# 2026-12-21: Vesta attacking from the
			# sky); it was player-only, dead rival-side.
			if level >= JUMP_LEVEL and foe_dist < 12.0:
				return {"action": "ascension",
					"cooldown": 30.0}
			if level >= DASH_LEVEL \
					and (hp_frac < 0.7 or foe_dist < 4.5):
				return {"action": "hearth", "cooldown": 15.0}
		"phantom":
			if level >= JUMP_LEVEL and foe_dist >= 3.0 \
					and foe_dist < 12.0 \
					and disposition in ["enemy", "nemesis", "aggressive"]:
				return {"action": "shadow_step", "cooldown": 45.0}
			if level >= DASH_LEVEL \
					and disposition in ["enemy", "nemesis", "aggressive"]:
				return {"action": "veil", "cooldown": 30.0}
		"monk":
			if level >= JUMP_LEVEL and foe_dist < 3.6:
				return {"action": "fof", "cooldown": 6.0}
			if level >= DASH_LEVEL and foe_dist < 5.0:
				return {"action": "kick", "cooldown": 6.0}
		"starfall":
			if level >= JUMP_LEVEL and foe_dist < 10.0 \
					and hp_frac < 0.85:
				return {"action": "flash", "cooldown": 30.0}
			if level >= DASH_LEVEL and foe_dist < 6.0:
				return {"action": "blink_out", "cooldown": 4.0}
	return {}

## Every archetype with a class kit, for coverage pins.
static func archetypes() -> Array:
	return ["shield", "archer", "climber", "bomber",
		"mage", "healer", "phantom", "monk", "starfall"]

## Combo layer (Micheal 2026-12-21: tune the brains,
## own synergies and combos, then team synergies).
## Dash tech and jump tech run separate cooldowns like
## the player; one shared kit_cd made any two-ability
## sequence impossible. A fired action arms combo_next
## with an earliest time and a window; fire() prefers
## the armed step. Team synergy arms the same meta.
const ACTION_SLOT := {
	"trap": "jump", "scatter": "dash", "leap": "jump",
	"bash": "dash", "grapple": "dash", "rocket": "dash",
	"big_bomb": "jump", "frost": "jump", "blink": "dash",
	"hearth": "dash", "ascension": "jump",
	"shadow_step": "jump", "veil": "dash", "fof": "jump",
	"kick": "dash", "flash": "jump", "blink_out": "dash"}
const ACTION_CD := {
	"trap": 20.0, "scatter": 8.0, "leap": 10.0,
	"bash": 3.0, "grapple": 10.0, "rocket": 8.0,
	"big_bomb": 24.0, "frost": 20.0, "blink": 5.0,
	"hearth": 15.0, "ascension": 30.0,
	"shadow_step": 45.0, "veil": 30.0, "fof": 6.0,
	"kick": 6.0, "flash": 30.0, "blink_out": 4.0}
## action -> [next, delay, window]
const COMBO_NEXT := {
	"big_bomb": ["rocket", 0.15, 2.5],
	"leap": ["bash", 0.9, 2.5],
	"trap": ["scatter", 1.2, 3.5],
	"frost": ["blink", 0.3, 2.5],
	"kick": ["fof", 0.35, 2.5],
	"fof": ["kick", 0.8, 2.5],
	"flash": ["blink_out", 0.4, 2.5],
	"hearth": ["ascension", 0.4, 3.0]}
const DASH_FALLBACK := {
	"shield": "bash", "archer": "scatter",
	"bomber": "rocket", "mage": "blink",
	"healer": "hearth", "phantom": "veil",
	"monk": "kick", "starfall": "blink_out",
	"climber": "grapple"}

static func slot_cd(rival: Node3D, slot: String) -> float:
	return float(rival.get_meta(
		"kit_" + slot + "_cd", 0.0))

static func arm_combo(rival: Node3D, next: String,
		delay: float, window: float) -> void:
	rival.set_meta("combo_next", next)
	rival.set_meta("combo_at", GameClock.now() + delay)
	rival.set_meta("combo_until",
		GameClock.now() + delay + window)

## ---- Dispatch: applying the plan on a rival body ----
## Extracted from main.gd (modular extraction, no
## behavior change): the game passes its world in as
## hooks and keeps only thin dispatch. Hooks:
##   foe_candidates(rival) -> Array of foe bodies
##     (disposition gating stays the game's call)
##   disposition(rival) -> String toward the player
##   ring(at, color, r), burst(at, color, amount, speed)
##   add_zone(zone) (trap zones the game ticks)
##   shield(body, amount), set_stealth(body, on)
##   monk_slow(foe), ground(dest) -> Vector3
##   bomb_material() -> Material, parent: Node
##   shared player constants as floats: map_bound,
##     jump_level, trap_armed_time, vines_trigger_radius,
##     rope_trap_trigger_radius, vines_aoe_radius,
##     monk_kick_radius, spin_radius, spin_heal_frac,
##     spin_bubble_frac, spin_stun
## Missing hooks render inert, same safety contract as
## the other toolkits. Hits carry team "enemy" + chain:
## health team gating spares same-team bodies and chain
## hits never re-proc.

static func _hook(hooks: Dictionary, key: String) -> Callable:
	var cb: Variant = hooks.get(key, Callable())
	return cb if cb is Callable else Callable()

static func _foes(rival: Node3D, hooks: Dictionary) -> Array:
	var cb := _hook(hooks, "foe_candidates")
	return cb.call(rival) if cb.is_valid() else []

static func _allies(rival: Node3D, hooks: Dictionary) -> Array:
	var cb := _hook(hooks, "ally_candidates")
	return cb.call(rival) if cb.is_valid() else []

static func _disposition(rival: Node3D,
		hooks: Dictionary) -> String:
	var cb := _hook(hooks, "disposition")
	return str(cb.call(rival)) if cb.is_valid() else "enemy"

static func _ring(hooks: Dictionary, at: Vector3,
		color: Color, radius: float) -> void:
	var cb := _hook(hooks, "ring")
	if cb.is_valid():
		cb.call(at, color, radius)

static func _burst(hooks: Dictionary, at: Vector3,
		color: Color, amount: int, speed: float) -> void:
	var cb := _hook(hooks, "burst")
	if cb.is_valid():
		cb.call(at, color, amount, speed)

static func _add_zone(hooks: Dictionary,
		zone: Dictionary) -> void:
	var cb := _hook(hooks, "add_zone")
	if cb.is_valid():
		cb.call(zone)

static func _shield(hooks: Dictionary, body: Node3D,
		amount: float) -> void:
	var cb := _hook(hooks, "shield")
	if cb.is_valid():
		cb.call(body, amount)

static func _stealth(hooks: Dictionary, body: Node3D,
		on: bool) -> void:
	var cb := _hook(hooks, "set_stealth")
	if cb.is_valid():
		cb.call(body, on)

static func _monk_slow(hooks: Dictionary,
		foe: Node3D) -> void:
	var cb := _hook(hooks, "monk_slow")
	if cb.is_valid():
		cb.call(foe)

static func _ground(hooks: Dictionary,
		dest: Vector3) -> Vector3:
	var cb := _hook(hooks, "ground")
	return cb.call(dest) if cb.is_valid() else dest

static func _auto(hooks: Dictionary, arch: String,
		level: int, key: String) -> float:
	var cb := _hook(hooks, "auto_effect")
	return float(cb.call(arch, level, key)) if cb.is_valid() else 0.0

static func _weapon_damage(hooks: Dictionary,
		rival: Node3D) -> float:
	var cb := _hook(hooks, "weapon_damage")
	if cb.is_valid():
		return float(cb.call(rival))
	var attacker: Variant = rival.get("attacker")
	if attacker != null and attacker.get("weapon") != null:
		return float(attacker.weapon.damage)
	return 0.0

## Best weapon resource for fan/slam bleed parity
## (round twenty-eight): hits omitted "weapon", so
## Health's bleed/back gates were dead rival-side,
## and damage read the in-hand tool, not best.
static func _weapon(hooks: Dictionary,
		rival: Node3D) -> Variant:
	var cb := _hook(hooks, "weapon")
	if cb.is_valid():
		return cb.call(rival)
	if rival.has_method("best_weapon"):
		return rival.best_weapon()
	var attacker: Variant = rival.get("attacker")
	return attacker.get("weapon") \
		if attacker != null else null

static func _bomb_material(hooks: Dictionary) -> Material:
	var cb := _hook(hooks, "bomb_material")
	return cb.call() if cb.is_valid() else null

## Fan of bats on stealth entry, player parity: weapon
## x2 r8, Nightmare Veil (L10) x4 r12, rats/rabbits
## spared. Veil and shadow step both enter stealth
## rival-side, so both fan; the player's shadow step
## starts stealthed and does not re-fan.
static func _fan_bats(rival: Node3D, arch: String,
		hooks: Dictionary, foes: Array,
		hit_team: String) -> void:
	var at: Vector3 = rival.global_position
	# Fan of bats on veil entry, player parity:
	# weapon x2 r8, Nightmare Veil (L10) x4 r12.
	# Rats/rabbits spared, same as the player's fan.
	var nightmare := _auto(hooks, arch,
		int(rival.get_meta("level", 1)),
		"nightmare_veil")
	var fan_radius := 8.0 * (1.0 + 0.5 * nightmare)
	var fan_dmg := _weapon_damage(hooks, rival) \
		* 2.0 * (1.0 + nightmare)
	_burst(hooks, at + Vector3(0, 1.2, 0),
		Color(0.08, 0.05, 0.14), 64, 8.0)
	_ring(hooks, at + Vector3(0, 1.0, 0),
		Color(0.35, 0.2, 0.6), fan_radius)
	for foe in foes:
		if str(foe.get("kind")) in ["rat", "rabbit"]:
			continue
		if foe.global_position.distance_to(at) < fan_radius:
			_health_of(foe).take_hit({
				"damage": fan_dmg, "kind": "slash",
				"team": hit_team, "from": rival,
				"weapon": _weapon(hooks, rival),
				"chain": true, "fan_bats": true})

## Fire one rival's class ability if the plan says so:
## nearest disposition-gated foe, player gates and
## cooldowns, applied at player numbers.
static func fire(rival: Node3D, arch: String,
		hooks: Dictionary) -> void:
	var jump_level := int(hooks.get("jump_level", JUMP_LEVEL))
	var trap_armed_time := float(hooks.get(
		"trap_armed_time", 12.0))
	var vines_trigger_radius := float(hooks.get(
		"vines_trigger_radius", 2.5))
	var rope_trap_trigger_radius := float(hooks.get(
		"rope_trap_trigger_radius", 2.5))
	var vines_aoe_radius := float(hooks.get(
		"vines_aoe_radius", 5.0))
	var map_bound := float(hooks.get("map_bound", 58.5))
	var monk_kick_radius := float(hooks.get(
		"monk_kick_radius", 5.0))
	var spin_radius := float(hooks.get("spin_radius", 10.0))
	var spin_heal_frac := float(hooks.get(
		"spin_heal_frac", 0.20))
	var spin_bubble_frac := float(hooks.get(
		"spin_bubble_frac", 0.20))
	var spin_stun := float(hooks.get("spin_stun", 5.0))
	var foes := _foes(rival, hooks)
	var nearest: Node3D = null
	var foe_dist := 1e9
	for foe in foes:
		var d: float = rival.global_position.distance_to(
			foe.global_position)
		if d < foe_dist:
			foe_dist = d
			nearest = foe
	if nearest == null:
		return
	var hp_frac := float(rival.health_node.health) \
		/ maxf(float(rival.health_node.max_health), 1.0)
	var disp := _disposition(rival, hooks)
	# Hit team follows disposition (tag-team law): a
	# friendly teammate fights on "player", so its kit
	# hits must not claim "enemy" and feed the wrong
	# retaliation/credit side. Everyone else is "rival",
	# the same label their weapon hits carry.
	var ht: Variant = rival.health_node.get("team")
	var hit_team := str(ht) if ht != null else "rival"
	var level_now := int(rival.get_meta("level", 1))
	var plan := {}
	# Stun break, player parity (Micheal 2026-12-23):
	# stunned Iris presses Heroic Leap, whatever the
	# offensive plan band says, and the launch sheds
	# CC. A below-level Iris or a leap slot on
	# cooldown refuses here, so no bash, fallback
	# bash, or combo step escapes stun. The live
	# stun gate for every other kit is rival_tick;
	# direct dispatch keeps round 124 cleanse
	# semantics for ascension and blink.
	if arch == "shield" \
			and float(rival.get_meta("stun_left", 0.0)) > 0.0:
		if level_now < jump_level \
				or slot_cd(rival, "jump") > 0.0:
			return
		plan = {"action": "leap",
			"cooldown": float(ACTION_CD["leap"])}
	# Merlin Blink CC break (Micheal 2026-12-23):
	# stunned Koda blinks whatever the offensive
	# band says; dash slot on cooldown refuses
	# frost and combo steps alike.
	if arch == "mage" \
			and float(rival.get_meta("stun_left", 0.0)) > 0.0:
		if level_now < DASH_LEVEL \
				or slot_cd(rival, "dash") > 0.0:
			return
		plan = {"action": "blink",
			"cooldown": float(ACTION_CD["blink"])}
	# Vesta Ascension CC break, same law.
	if arch == "healer" \
			and float(rival.get_meta("stun_left", 0.0)) > 0.0:
		if level_now < jump_level \
				or slot_cd(rival, "jump") > 0.0:
			return
		plan = {"action": "ascension",
			"cooldown": float(ACTION_CD["ascension"])}
	var combo_next := str(rival.get_meta("combo_next", ""))
	if plan.is_empty() and combo_next != "":
		if GameClock.now() > float(
				rival.get_meta("combo_until", 0.0)):
			rival.set_meta("combo_next", "")
		elif GameClock.now() < float(
				rival.get_meta("combo_at", 0.0)):
			return # sequence armed, step not due yet
		elif slot_cd(rival, str(ACTION_SLOT.get(
				combo_next, "dash"))) <= 0.0:
			plan = {"action": combo_next,
				"cooldown": float(ACTION_CD.get(
					combo_next, 8.0))}
			rival.set_meta("combo_next", "")
	if plan.is_empty():
		plan = plan(arch, level_now, foe_dist, hp_frac, disp)
	if plan.is_empty():
		return
	# Slot on cooldown: fall back to the other slot's
	# tech instead of standing kitless (split clocks).
	if slot_cd(rival, str(ACTION_SLOT.get(
			str(plan["action"]), "dash"))) > 0.0:
		var fb := str(DASH_FALLBACK.get(arch, ""))
		if fb == "" or level_now < DASH_LEVEL \
				or slot_cd(rival, str(ACTION_SLOT.get(
					fb, "dash"))) > 0.0:
			return
		plan = {"action": fb,
			"cooldown": float(ACTION_CD.get(fb, 8.0))}
	# L7 passive parity: kit cooldowns (dash and jump
	# abilities share this clock) run 20% shorter from
	# level 7, same passive_jump_cd the player folds.
	var kit_mult := 1.0
	var auto_hook: Callable = hooks.get("auto_effect", Callable())
	if auto_hook.is_valid():
		kit_mult = clampf(1.0 + float(auto_hook.call(arch,
			int(rival.get_meta("level", 1)),
			"passive_jump_cd")), 0.3, 1.0)
	# Trap cooldown parity: archer L7/L9 trap_cooldown
	# stacks on the L7 passive cut, same fold as player.
	if str(plan["action"]) == "trap":
		kit_mult *= clampf(1.0 + _auto(hooks, arch,
			int(rival.get_meta("level", 1)),
			"trap_cooldown"), 0.3, 1.0)
	rival.set_meta("kit_cd", float(plan["cooldown"]) * kit_mult)
	rival.set_meta("kit_" + str(ACTION_SLOT.get(
		str(plan["action"]), "dash")) + "_cd",
		float(plan["cooldown"]) * kit_mult)
	rival.set_meta("kit_last_action", str(plan["action"]))
	var combo: Array = COMBO_NEXT.get(
		str(plan["action"]), [])
	if not combo.is_empty():
		arm_combo(rival, str(combo[0]),
			float(combo[1]), float(combo[2]))
	var at: Vector3 = rival.global_position
	match str(plan["action"]):
		"trap":
			var vines := int(rival.get_meta("level", 1)) \
				>= jump_level
			rival.velocity += _flat_away(at,
				nearest.global_position) * 10.0
			_add_zone(hooks, {"pos": at,
				"left": trap_armed_time,
				"radius": vines_trigger_radius if vines \
					else rope_trap_trigger_radius,
				"kind": "vines_trap" if vines else "rope_trap",
				"owner": "rival", "owner_body": rival})
			_ring(hooks, at + Vector3(0, 0.2, 0), Color(0.8, 0.6, 0.3),
				vines_aoe_radius if vines \
					else rope_trap_trigger_radius)
		"scatter":
			# Scatter volley (auto L5): spread widens to
			# 9m and hits 24, player numbers.
			var scatter := _auto(hooks, arch,
				int(rival.get_meta("level", 1)),
				"scatter_volley") > 0.0
			for foe in foes:
				if foe.global_position.distance_to(at) \
						< (9.0 if scatter else 6.0):
					SlowToolkit.apply_stacking(foe,
						"disengage", 2.0, 0.5)
					_health_of(foe).take_hit({
						"damage": 24.0 if scatter else 16.0,
						"kind": "pierce", "mode": "projectile",
						"team": hit_team, "from": rival,
						"chain": true})
			rival.velocity += _flat_away(at,
				nearest.global_position) * 10.0
		"bash":
			_ring(hooks, at + Vector3(0, 0.3, 0),
				Color(1.0, 0.8, 0.4), 7.5)
			for foe in foes:
				if foe.global_position.distance_to(at) < 7.5:
					_health_of(foe).take_hit({"damage": 18.0,
						"kind": "blunt", "mode": "melee",
						"team": hit_team, "from": rival,
						"chain": true})
					if StunGate.apply(foe, 1.0 + _auto(hooks,
							arch, int(rival.get_meta(
								"level", 1)), "slam_stun")) \
							and foe.get("brain") != null:
						foe.brain.enabled = false
		"leap":
			# Heroic Leap clears CC, player
			# parity (round 124). DoTs stay.
			Cleanse.clear_cc(rival, false,
				CLEANSE_CC_TIMERS, CLEANSE_CC_ARRAYS)
			var to_foe: Vector3 = nearest.global_position - at
			to_foe.y = 0.0
			var dist := maxf(to_foe.length(), 0.01)
			rival.velocity = to_foe / dist \
				* clampf(dist / 0.85, 4.0, 18.0)
			rival.velocity.y = 9.0
			rival.set_meta("synergy_leap_ally", nearest)
			rival.set_meta("synergy_leap_left", 0.85)
			rival.set_meta("kit_leap_slam", true)
		"grapple":
			var to_foe2: Vector3 = nearest.global_position - at
			to_foe2.y = 0.0
			rival.velocity = to_foe2.normalized() * 14.0
			rival.velocity.y = 7.0
			# Grapple slam (auto L5) + landing slam bonus
			# (L8): arrival slams weapon x(3+bonus),
			# damage only, no bleed (Micheal 2026-12-20
			# 11:19), player numbers, at the target.
			var rlevel_g := int(rival.get_meta("level", 1))
			var slam_mult := 0.0
			if _auto(hooks, arch, rlevel_g, "grapple_slam") > 0.0:
				slam_mult = 3.0 + _auto(hooks, arch,
					rlevel_g, "landing_slam_bonus")
			for foe in foes:
				if foe.global_position.distance_to(
						nearest.global_position) < 2.5:
					if slam_mult > 0.0:
						_health_of(foe).take_hit({
							"damage": _weapon_damage(hooks, rival)
								* slam_mult,
							"kind": "slash", "mode": "melee",
							"team": hit_team, "from": rival,
							"weapon": _weapon(hooks, rival),
							"chain": true})
			# Zephyr stun OUT entirely (Micheal
			# 2026-12-20 04:35 final): grapple keeps
			# travel and L5 slam, stuns nobody ever.
		"rocket":
			# Blast off: up and away from the foe, the
			# bomb-drop escape (Micheal 2026-12-21).
			rival.velocity = _flat_away(at,
				nearest.global_position) * 9.0
			rival.velocity.y = 9.0
			# Fire trail window, player parity 1.0s of
			# game clock; procs toolkit drops the zones.
			rival.set_meta("rocket_until",
				GameClock.now() + 1.0)
			rival.set_meta("fire_trail_next", 0.0)
			_burst(hooks, at + Vector3(0, 0.3, 0),
				Color(1.0, 0.55, 0.2), 48, 7.0)
			for foe in foes:
				if foe.global_position.distance_to(at) < 3.0:
					SlowToolkit.apply(foe, 5.0, 0.5, true)
					_health_of(foe).take_hit({"damage": 15.0,
						"kind": "blunt", "mode": "melee",
						"team": hit_team, "from": rival,
						"chain": true})
		"big_bomb":
			var parent: Node = hooks.get("parent")
			if parent == null:
				return
			# Same fuse and falloff as the player's: 3s,
			# 100 center to 25 rim, radius 6, +50% at L5
			# Big Bomb passive, player parity. Escapable.
			var bomb_radius := 6.0
			if auto_hook.is_valid():
				bomb_radius *= 1.0 + float(auto_hook.call(
					arch, int(rival.get_meta("level", 1)),
					"big_bomb_radius"))
			var pos := at
			var bomb_mesh := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.7
			sphere.height = 1.4
			bomb_mesh.mesh = sphere
			bomb_mesh.material_override = _bomb_material(hooks)
			bomb_mesh.set_meta("transition_transient", true)
			parent.add_child(bomb_mesh)
			bomb_mesh.global_position = pos + Vector3(0, 0.7, 0)
			var fuse_hook := _hook(hooks, "fuse_key")
			var fuse_key := str(fuse_hook.call()) if fuse_hook.is_valid() else ""
			_ring(hooks, pos + Vector3(0, 0.2, 0),
				Color(1.0, 0.5, 0.15), bomb_radius)
			parent.get_tree().create_timer(BIG_BOMB_FUSE, false).timeout.connect(
				func() -> void:
					if is_instance_valid(bomb_mesh):
						bomb_mesh.queue_free()
					if not is_instance_valid(rival):
						return
					if fuse_key != "" and fuse_hook.is_valid() \
							and str(fuse_hook.call()) != fuse_key:
						return
					_ring(hooks, pos + Vector3(0, 0.4, 0),
						Color(1.0, 0.5, 0.15), bomb_radius)
					_burst(hooks, pos + Vector3(0, 1.0, 0),
						Color(1.0, 0.5, 0.15), 80, 10.0)
					for foe in _foes(rival, hooks):
						var bd: float = foe.global_position \
							.distance_to(pos)
						if bd < bomb_radius:
							_health_of(foe).take_hit({
								"damage": lerpf(
									BIG_BOMB_DAMAGE,
									BIG_BOMB_RIM_DAMAGE,
									bd / bomb_radius),
								"kind": "blunt", "mode": "melee",
								"team": hit_team, "from": rival,
								"chain": true, "blast": true}))
		"frost":
			_ring(hooks, at + Vector3(0, 0.4, 0),
				Color(0.6, 0.9, 1.0), 4.0)
			_burst(hooks, at + Vector3(0, 1.0, 0),
				Color(0.6, 0.9, 1.0), 64, 8.0)
			for foe in foes:
				if foe.global_position.distance_to(at) < 4.0:
					SlowToolkit.apply(foe, 3.0 + _auto(hooks,
						arch, int(rival.get_meta("level", 1)),
						"frost_freeze"), 1.0, false, "cold")
					_health_of(foe).take_hit({"damage": 20.0,
						"kind": "blunt", "mode": "melee",
						"team": hit_team, "from": rival,
						"chain": true, "blast": true})
		"blink":
			var away: Vector3 = at - nearest.global_position
			away.y = 0.0
			if away.length() > 0.1:
				var dest: Vector3 = at \
					+ away.normalized() * 7.56
				# Phase through, never land inside a
				# structure (round eighty).
				var anchors_hook := _hook(hooks,
					"structure_anchors")
				if anchors_hook.is_valid():
					dest = BlinkToolkit.resolve(at, dest,
						anchors_hook.call(), true)
				dest.x = clampf(dest.x, -map_bound, map_bound)
				dest.z = clampf(dest.z, -map_bound, map_bound)
				rival.global_position = \
					_ground(hooks, dest)
			# Blink cleanses, player parity (round 123).
			Cleanse.clear_cc(rival, true,
				CLEANSE_CC_TIMERS, CLEANSE_CC_ARRAYS)
			# Blink phase: invulnerable 1.5s, player parity.
			rival.health_node.invulnerable = true
			rival.set_meta("phase_until",
				GameClock.now() + 1.5 + _auto(hooks, arch,
					int(rival.get_meta("level", 1)),
					"blink_phase"))
		"hearth":
			# Relic heal_mult folds too (Blood Pact
			# penalty): player hearth reads _effect,
			# rival read auto only (round 28).
			var heal_cb := _hook(hooks, "heal_mult")
			var hearth_mult := 1.0 + _auto(hooks, arch,
				int(rival.get_meta("level", 1)), "heal_mult") \
				+ (float(heal_cb.call(rival))
					if heal_cb.is_valid() else 0.0)
			rival.health_node.health = minf(
				float(rival.health_node.max_health),
				float(rival.health_node.health)
				+ float(rival.health_node.max_health) * 0.20
					* hearth_mult)
			_shield(hooks, rival, 50.0)
			# Ally parity (round twenty-two): player hearth
			# heals the friend 20% + 50 bubble in 4.5m;
			# rival hearth does the same for its allies.
			# The ally hook owns side rules (Vesta heals
			# rivals, never the player).
			for ally in _allies(rival, hooks):
				if ally == rival or not bool(ally.get("alive")):
					continue
				if ally.global_position.distance_to(at) < 4.5:
					var ah: Variant = _health_of(ally)
					if ah != null:
						ah.health = minf(float(ah.max_health),
							float(ah.health)
							+ float(ah.max_health) * 0.20
								* hearth_mult)
						_shield(hooks, ally, 50.0)
			# Sanctuary Grace (auto L5): hearth leaves the
			# zone, owned by this rival so the tick heals
			# the owner and burns the owner's foes.
			if _auto(hooks, arch,
					int(rival.get_meta("level", 1)),
					"sanctuary_grace") > 0.0:
				_add_zone(hooks, {"pos": at, "left": 6.0,
					"radius": 4.5, "kind": "sanctuary",
					"owner": "rival", "owner_body": rival})
			_ring(hooks, at + Vector3(0, 0.3, 0),
				Color(0.4, 1.0, 0.55), 4.5)
			for foe in foes:
				var to_foe3: Vector3 = foe.global_position - at
				if to_foe3.length() < 4.5 \
						and foe is CharacterBody3D:
					foe.velocity += _flat_away(
						foe.global_position, at) * 12.0
		"ascension":
			# Sky attack: rise, hover invulnerable 5s,
			# tick_sky beams foes and mends allies
			# below. Player parity numbers.
			# Ascension removes CC and all
			# DoTs, player parity (round 124).
			Cleanse.clear_cc(rival, true,
				CLEANSE_CC_TIMERS, CLEANSE_CC_ARRAYS)
			rival.set_meta("ascent_until",
				GameClock.now() + 5.0)
			rival.set_meta("ascent_beam_next", 0.0)
			rival.health_node.invulnerable = true
			rival.velocity.y = 4.0
			_burst(hooks, at + Vector3(0, 0.4, 0),
				Color(0.55, 1.0, 0.65), 40, 5.0)
			_ring(hooks, at + Vector3(0, 0.3, 0),
				Color(0.55, 1.0, 0.65), 2.0)
		"veil":
			# Dash vanish clears DoTs, player
			# parity (round 125). CC stays.
			Cleanse.clear_dots(rival)
			_fan_bats(rival, arch, hooks, foes, hit_team)
			_stealth(hooks, rival, true)
		"shadow_step":
			var fwd: Vector3 = nearest.get("facing") \
				if nearest.get("facing") != null \
				else Vector3(0, 0, -1)
			fwd.y = 0.0
			if fwd.length() < 0.01:
				fwd = Vector3(0, 0, -1)
			# Ground-clear landing (round seventy-eight):
			# foe Y + 0.5 buried her in uphill terrain
			# behind the foe Acts 2/3, stuck bouncing.
			var dest: Vector3 = nearest.global_position \
				- fwd.normalized() * 1.5
			var anchors_hook2 := _hook(hooks,
				"structure_anchors")
			if anchors_hook2.is_valid():
				dest = BlinkToolkit.resolve(
					rival.global_position, dest,
					anchors_hook2.call(), false)
			dest.y = maxf(nearest.global_position.y + 0.1,
				_ground(hooks, dest).y)
			rival.global_position = dest
			if StunGate.apply(nearest, 3.0) \
					and nearest.get("brain") != null:
				nearest.brain.enabled = false
			_fan_bats(rival, arch, hooks, foes, hit_team)
			_stealth(hooks, rival, true)
		"kick", "fof":
			# Player numbers: kick 20 x(1+roundhouse),
			# FoF 40 x(1+fists_of_fury), radius 3.6
			# x(1+0.5 stomp_shockwave) at L9.
			var rlevel := int(rival.get_meta("level", 1))
			var is_fof := str(plan["action"]) == "fof"
			var radius := monk_kick_radius if not is_fof else 3.6
			var monk_damage := 20.0
			if auto_hook.is_valid():
				if is_fof:
					radius *= 1.0 + 0.5 * float(
						auto_hook.call(arch, rlevel,
							"stomp_shockwave"))
					monk_damage = 40.0 * (1.0 + float(
						auto_hook.call(arch, rlevel,
							"fists_of_fury")))
				else:
					monk_damage = 20.0 * (1.0 + float(
						auto_hook.call(arch, rlevel,
							"roundhouse")))
			_ring(hooks, at + Vector3(0, 0.4, 0),
				Color(1.0, 0.7, 0.3), radius)
			for foe in foes:
				if foe.global_position.distance_to(at) < radius:
					_monk_slow(hooks, foe)
					_health_of(foe).take_hit({"damage": monk_damage,
						"kind": "blunt", "mode": "melee",
						"team": hit_team, "from": rival,
						"chain": true})
			if str(plan["action"]) == "fof":
				rival.velocity.y = 9.0
		"flash":
			# Player numbers: heal/bubble 20% max, foes
			# stunned 5s inside 10m. Neutral/friend
			# disposition toward the player never harmed
			# by a friendly Hyperion: foes are gated.
			rival.health_node.health = minf(
				float(rival.health_node.max_health),
				float(rival.health_node.health)
				+ float(rival.health_node.max_health)
				* spin_heal_frac)
			rival.health_node.add_bubble_no_regen(
				float(rival.health_node.max_health)
				* spin_bubble_frac, "hyperion_flash")
			# Ally parity: player flash heals friends
			# 20% + 20% bubble; rival flash heals allies.
			for ally in _allies(rival, hooks):
				if ally == rival or not bool(ally.get("alive")):
					continue
				if ally.global_position.distance_to(at) \
						<= spin_radius:
					var ah2: Variant = _health_of(ally)
					if ah2 != null:
						ah2.health = minf(float(ah2.max_health),
							float(ah2.health)
							+ float(ah2.max_health)
							* spin_heal_frac)
						ah2.add_bubble_no_regen(
							float(ah2.max_health)
							* spin_bubble_frac, "hyperion_flash")
			_burst(hooks, at + Vector3(0, 1.0, 0),
				Color(1.0, 0.9, 0.4), 64, 10.0)
			_ring(hooks, at + Vector3(0, 0.4, 0),
				Color(1.0, 0.9, 0.4), spin_radius)
			for foe in foes:
				if foe.global_position.distance_to(at) \
						<= spin_radius:
					if StunGate.apply(foe, spin_stun) \
							and foe.get("brain") != null:
						foe.brain.enabled = false
		"blink_out":
			var away2: Vector3 = at - nearest.global_position
			away2.y = 0.0
			if away2.length() > 0.1:
				# L7 Lightstep parity: blink +50% distance.
				var blink_dist := 8.0
				if auto_hook.is_valid():
					blink_dist *= 1.0 + float(auto_hook.call(
						arch, int(rival.get_meta("level", 1)),
						"blink_distance"))
				# Hyperion cannot cross structures,
				# rival parity with the player blink.
				var anchors: Array = []
				var anchors_hook := _hook(hooks,
					"structure_anchors")
				if anchors_hook.is_valid():
					anchors = anchors_hook.call()
				var dest2: Vector3 = BlinkToolkit.dest(
					false, at, away2.normalized(),
					blink_dist, anchors)
				dest2.x = clampf(dest2.x, -map_bound, map_bound)
				dest2.z = clampf(dest2.z, -map_bound, map_bound)
				rival.global_position = \
					_ground(hooks, dest2)

## Vesta sky tick: hover at roost height while ascended,
## beam the nearest foe below and mend the hurt ally
## below once a second. Slow fall after, invulnerable
## only while up (player parity).
## Gold ascension bubble wraps Sable and rides her
## body (child of the rival, so it follows for
## free), player parity round 122. Pose likewise.
static func _sky_bubble(rival: Node3D) -> void:
	rival.set("pose_flag", "princess_float")
	var bubble := rival.get_node_or_null(
		"VestaGoldBubble") as MeshInstance3D
	if bubble == null:
		bubble = MeshInstance3D.new()
		bubble.name = "VestaGoldBubble"
		var bs := SphereMesh.new()
		bs.radius = 1.25
		bs.height = 2.5
		bubble.mesh = bs
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(1.0, 0.72, 0.12, 0.22)
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = \
			BaseMaterial3D.TRANSPARENCY_ALPHA
		bubble.material_override = bm
		rival.add_child(bubble)
	bubble.position = Vector3(0, 0.95, 0)
	bubble.visible = true

static func tick_sky(rival: Node3D, hooks: Dictionary,
		delta: float) -> void:
	var until := float(rival.get_meta("ascent_until", 0.0))
	if until <= 0.0 or not bool(rival.get("alive")):
		return
	var ground_y: float = _ground(hooks,
		rival.global_position).y
	var target_y := ground_y + 5.0
	if GameClock.now() < until:
		rival.health_node.invulnerable = true
		_sky_bubble(rival)
		if rival.global_position.y < target_y - 0.1:
			rival.velocity.y = 3.2
		else:
			rival.global_position.y = target_y \
				+ sin(GameClock.now() * 2.0) * 0.12
			rival.velocity.y = 0.0
		var next := float(rival.get_meta(
			"ascent_beam_next", 0.0)) - delta
		rival.set_meta("ascent_beam_next", next)
		if next > 0.0:
			return
		rival.set_meta("ascent_beam_next", 1.0)
		var at: Vector3 = rival.global_position
		var best_foe: Node3D = null
		var best_d := 14.0
		for foe in _foes(rival, hooks):
			var d: float = at.distance_to(
				foe.global_position)
			if d < best_d:
				best_d = d
				best_foe = foe
		if best_foe != null:
			_health_of(best_foe).take_hit({
				"damage": 12.0, "kind": "holy",
				"mode": "projectile",
				"team": str(rival.health_node.get("team")),
				"from": rival, "chain": true})
			_ring(hooks, best_foe.global_position
				+ Vector3(0, 0.3, 0),
				Color(0.55, 1.0, 0.65), 1.2)
		var hurt: Node3D = null
		var hurt_frac := 1.0
		for ally in _allies(rival, hooks):
			if ally == rival or not bool(ally.get("alive")):
				continue
			if at.distance_to(ally.global_position) > 14.0:
				continue
			var ah: Variant = _health_of(ally)
			if ah == null:
				continue
			var frac := float(ah.health) \
				/ maxf(float(ah.max_health), 1.0)
			if frac < hurt_frac:
				hurt_frac = frac
				hurt = ally
		if hurt != null and hurt_frac < 1.0:
			var hh: Variant = _health_of(hurt)
			hh.health = minf(float(hh.max_health),
				float(hh.health)
				+ float(hh.max_health) * 0.05)
			_ring(hooks, hurt.global_position
				+ Vector3(0, 0.3, 0),
				Color(0.4, 1.0, 0.55), 1.6)
	elif rival.is_on_floor():
		rival.set_meta("ascent_until", 0.0)
		rival.health_node.invulnerable = false
		rival.set("pose_flag", "")
		var bubble := rival.get_node_or_null(
			"VestaGoldBubble")
		if bubble: bubble.visible = false
	else:
		rival.velocity.y = maxf(rival.velocity.y, -1.1)
		_sky_bubble(rival)

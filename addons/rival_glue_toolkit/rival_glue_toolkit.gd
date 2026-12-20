extends RefCounted
## Rival glue toolkit: modular chunk 5, caller-applies.
## Spawn/configure helpers for rival bodies, extracted
## from main.gd with no behavior change. This owns the
## roster staleness check, archetype lookup, inherent
## starting weapons, body colors, fresh rival relic
## drafting, the relic/auto-level stat block a body is
## configured with, NPC mobility gates, and portal
## drive assignment. The game owns the roster table,
## difficulty, seeds, synergy policy, bodies, Brain
## wiring, placement, and match state. Roster rows,
## totals, and policy arrive as arguments/hooks, so
## the addon never reaches into main or game data.
## No main-scene mass.
##
## A roster row is a plain Dictionary:
## {name, archetype, hp}.

## Archetype at a roster index; out of range is the
## grunt fallback, never a crash.
static func archetype_at(roster: Array, i: int) -> String:
	if i < 0 or i >= roster.size():
		return "grunt"
	return str(roster[i].get("archetype", "grunt"))

## Bodies are cached across acts, but the roster is the
## difficulty: a size or archetype mismatch means the
## tier changed since these bodies were built.
static func roster_stale(body_archetypes: Array,
		roster: Array) -> bool:
	if body_archetypes.size() != roster.size():
		return true
	for i in roster.size():
		if str(body_archetypes[i]) \
				!= str(roster[i].get("archetype", "")):
			return true
	return false

## Inherent starting weapons, player parity: Artemis
## stone dagger in hand, Hyperion iron chakram. Every
## other archetype starts on fists (empty here).
static func start_weapon(archetype: String) -> String:
	return str({"archer": "stone_dagger",
		"starfall": "iron_chakram"}.get(archetype, ""))

## Spawn body tint by roster slot.
static func body_color(i: int) -> Color:
	return Color.from_hsv(float(i + 1) / 10.0, 0.65, 0.95)

## Fresh rival relics: every roster slot drafts
## start_count relics from the pool, synergy aligned
## to its archetype, never a duplicate within a slot.
## seed_for(i) returns the slot's draft seed;
## draft_pick(rest, owned, archetype, rng) returns the
## picked id or "" for none. Missing hooks draft
## nothing rather than crash.
static func fresh_relics(pool: Array, roster: Array,
		start_count: int, seed_for: Callable,
		draft_pick: Callable) -> Array:
	var out: Array = []
	for i in roster.size():
		var owned: Array = []
		if seed_for.is_valid() and draft_pick.is_valid():
			var rng := RandomNumberGenerator.new()
			rng.seed = int(seed_for.call(i))
			for n in start_count:
				var rest: Array = pool.filter(
					func(id: Variant) -> bool:
						return str(id) not in owned)
				var pick := str(draft_pick.call(rest, owned,
					archetype_at(roster, i), rng))
				if pick != "":
					owned.append(pick)
		out.append(owned)
	return out

## Relic totals with rival auto-level parity folded in:
## same table, same totals, plus the +10 HP per level
## the tick grants, kept through act rebuilds here.
## Inputs are never mutated.
static func merged_totals(relic_totals: Dictionary,
		auto_totals: Dictionary, level: int) -> Dictionary:
	var totals := relic_totals.duplicate()
	for key in auto_totals:
		totals[key] = float(totals.get(key, 0.0)) \
			+ float(auto_totals[key])
	totals["max_health"] = float(totals.get("max_health", 0.0)) \
		+ 10.0 * float(maxi(level - 1, 0))
	return totals

## The stat block a rival body is configured with: HP
## from base plus relic and synergy effects, damage
## scale from difficulty plus relic damage, speed and
## crit from totals, Brain dash/kite from tag bias.
## The caller applies it, preserving health fraction
## so reapplying never heals or wounds by itself.
## Endless loop scaling: each loop past Act 4 rivals hit
## harder and take more, capped so loop 20 is not a wall of
## arithmetic. Loop 0 is the base game, exact 1.0.
static func endless_mult(loop: int) -> Dictionary:
	var n := clampi(loop, 0, 10)
	return {"hp": 1.0 + 0.15 * n, "damage": 1.0 + 0.10 * n}

static func soft_hp_bonus(flat: float) -> float:
	return flat if flat <= 60.0 else 60.0 + (flat - 60.0) * 0.5
static func stat_block(base_hp: float, hp_mult: float,
		damage_mult: float, totals: Dictionary,
		auto_totals: Dictionary, crit_base: float,
		bias: Dictionary) -> Dictionary:
	# HP stacking rework (Micheal 2026-12-20): percent
	# capped +25%, flat bonus past 60 counts half.
	var hp := base_hp * hp_mult
	hp *= 1.0 + minf(float(totals.get("max_health_pct", 0.0)), 0.25)
	hp += soft_hp_bonus(float(totals.get("max_health", 0.0)))
	return {
		"max_health": maxf(10.0, hp),
		"damage_scale": damage_mult \
			+ float(totals.get("damage", 0.0)),
		"speed_scale": 1.0 \
			+ float(totals.get("move_speed", 0.0)),
		"relic_move_speed": float(totals.get("move_speed", 0.0)) \
			- float(auto_totals.get("move_speed", 0.0)),
		"auto_move_speed": float(auto_totals.get("move_speed", 0.0)),
		"crit_chance": crit_base \
			+ float(totals.get("crit_chance", 0.0)),
		"dash_bonus": float(bias.get("dash_bonus", 0.0)),
		"kite_scale": float(bias.get("kite_scale", 1.0)),
		# Stat relic effects the player consumes in
		# recompute, folded for rivals too: Keen Edge crit
		# multiplier, projectile speed, Slipstream dash
		# recharge/chance, Glass Cannon ambush, Crimson
		# Aegis shield. Caller adds these over class base.
		"crit_mult_bonus": float(totals.get("crit_mult", 0.0)),
		"projectile_speed_mult": 1.0 \
			+ float(totals.get("projectile_speed", 0.0)),
		"dash_cooldown_scale": clampf(1.0 \
			+ float(totals.get("dash_cooldown", 0.0)) \
			+ float(totals.get("slipstream_dash_cd", 0.0)),
			0.3, 1.0),
		"dash_chance": float(totals.get("dash_chance", 0.0)),
		"back_attack_bonus": maxf(
			float(totals.get("ambush", 0.0)) - 1.0, 0.0),
		# Glass Cannon crouch half (round twenty-eight):
		# bonus folded but abilities.ambush was only
		# ever set for the player.
		"ambush": float(totals.get("ambush", 0.0)) > 0.0,
		"shield": float(totals.get("shield", 0.0)),
		"armor": float(totals.get("armor", 0.0)),
		"hp_regen": float(totals.get("hp_regen", 0.0)),
		# Parity keys the player fold consumes and the
		# rival fold silently dropped (round nineteen):
		# Stormglass secondary, Artemis deadeye back,
		# Elusive dodge bonus, Lilith lifesteal bonus.
		"secondary_damage_scale": 1.0 \
			+ float(totals.get("secondary_damage", 0.0)),
		"deadeye_back": float(totals.get("deadeye_back", 0.0)),
		"elusive_bonus": float(totals.get("elusive_bonus", 0.0)),
		"lifesteal_bonus": float(totals.get("lifesteal_bonus", 0.0)),
	}

## NPC mobility, same gates as the player: normal dash
## and normal jump levels 1-2; class dash cooldown at
## the dash gate, class jump rule at the jump gate
## (archer/mage/bomber jump button is their class
## ability, so plain jumping stops, same as the player
## classes). archer_base_mult is the caller's live
## rabbit-bond attack cadence, applied to archer only.
static func mobility(archetype: String, level: int,
		normal_dash_cooldown: float, class_dash_level: int,
		class_jump_level: int, class_dash_cooldowns: Dictionary,
		monk_swing_cd: float,
		archer_base_mult: float) -> Dictionary:
	var cd := normal_dash_cooldown if level < class_dash_level \
		else float(class_dash_cooldowns.get(archetype, 3.0))
	return {
		"dash_cooldown": cd,
		"cooldown_override": monk_swing_cd \
			if archetype == "monk" else 0.0,
		"base_cooldown_mult": archer_base_mult \
			if archetype == "archer" else 1.0,
		"can_dash": true,
		"can_jump": archetype != "archer" \
			and (level < class_jump_level \
				or archetype not in ["mage", "bomber"]),
		"can_climb": level >= class_jump_level \
			and archetype in ["climber", "phantom"],
	}

## Portal drive by roster size: eager/normal/reluctant
## split scales with the rival count (3 rivals 1/1/1,
## 5 rivals 2/2/1, 7 rivals 3/2/2, 9 rivals 4/2/3),
## shuffled on the caller's seed so the assignment is
## stable for the act. Weight ramps from the 1-minute
## mark; the caller owns the ramp.
static func portal_drive(rival_count: int, rival_index: int,
		seed_value: int) -> Dictionary:
	var n := maxi(rival_count, 1)
	var eager := maxi(1, roundi(n * 3.0 / 7.0))
	var reluctant := maxi(1, roundi(n * 2.0 / 7.0))
	var order: Array = []
	for i in eager:
		order.append("eager")
	for i in maxi(n - eager - reluctant, 0):
		order.append("normal")
	for i in reluctant:
		order.append("reluctant")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: String = order[i]
		order[i] = order[j]
		order[j] = tmp
	var label: String = order[clampi(rival_index, 0,
		order.size() - 1)]
	match label:
		"eager":
			return {"label": label, "mult": 1.35, "start": 60.0}
		"reluctant":
			return {"label": label, "mult": 0.12, "start": 60.0}
		_:
			return {"label": label, "mult": 1.0, "start": 60.0}

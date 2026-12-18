extends RefCounted
## Rival relic procs toolkit: caller-applies, pure plans.
## Rivals draft real relics from the player's pool; this
## owns what those relics DO on a rival body, at the same
## numbers the player's own procs use in main.gd (timed
## autos, hit procs, dash procs, kill procs). The game
## owns bodies, foe lists, VFX, and applying hits; this
## owns the schedule and the plan, so a rival build is a
## build with teeth, not a stat drip. No reach into main
## or game data: owned relic ids arrive as an Array.

## Timed procs: id -> cooldown seconds, player parity.
## storm_crown is the Stormcaller Crown effect key.
const TIMED := {
	"storm_crown": 3.0,
	"auto_lance": 6.0,
	"auto_volley": 8.0,
	"auto_mend": 9.0,
	"cyclone_sigil": 10.0,
	"auto_snare": 10.0,
	"auto_mortar": 11.0,
	"auto_nova": 12.0,
	"gravity_vortex": 14.0,
	"auto_bigshot": 15.0,
}

## Relic id -> timed proc key, where they differ.
const TIMED_KEY := {"stormcallers_crown": "storm_crown"}

static func has(owned: Array, relic_id: String) -> bool:
	return relic_id in owned

## Overcharge doubles proc rate, same as the player.
static func proc_rate(owned: Array) -> float:
	return 2.0 if has(owned, "proc_doubler") else 1.0

## Advance one rival's timed proc clocks. timers maps proc
## key -> seconds left; missing keys start at full
## cooldown, so a fresh draft never fires instantly.
## Returns {timers, fired}: fired proc keys in TIMED
## order, each reset to its full cooldown. Inputs are
## never mutated.
static func tick_timers(owned: Array, timers: Dictionary,
		delta: float) -> Dictionary:
	var out := timers.duplicate()
	var fired: Array = []
	var rate := proc_rate(owned)
	for relic_id in owned:
		var key := str(TIMED_KEY.get(str(relic_id),
			str(relic_id)))
		if key not in TIMED:
			continue
		var left := float(out.get(key, TIMED[key])) \
			- delta * rate
		if left <= 0.0:
			left = float(TIMED[key])
			if key not in fired:
				fired.append(key)
		out[key] = left
	return {"timers": out, "fired": fired}

## Hit procs for one landed rival hit. Facts arrive as
## data: amount, crit, chain. Returns the plan the game
## applies: lifesteal heal, chain bounces, crit blast,
## slows, tempest strike, dash refresh. Chain hits never
## re-proc lifesteal or tempest (player parity: no
## recursive proc storms).
static func hit_plan(owned: Array, amount: float,
		crit: bool, chain: bool, tempest_hits: int) -> Dictionary:
	var plan := {
		"lifesteal": 0.0, "chain_bounces": 0,
		"crit_blast": false, "slow_seconds": 0.0,
		"tempest_strike": false, "tempest_hits": tempest_hits,
		"dash_refresh": false,
	}
	if amount <= 0.0:
		return plan
	if has(owned, "blood_pact") and not chain:
		plan["lifesteal"] = minf(amount * 0.10, 3.0)
	if has(owned, "static_core") and not chain:
		plan["chain_bounces"] = 4
	if crit and has(owned, "crit_explosion"):
		plan["crit_blast"] = true
	if not chain:
		if has(owned, "stormglass_lens"):
			plan["slow_seconds"] = maxf(
				float(plan["slow_seconds"]), 1.5)
		if crit and has(owned, "deadeye_lens"):
			plan["slow_seconds"] = maxf(
				float(plan["slow_seconds"]), 2.0)
		if crit and has(owned, "crit_cascade"):
			plan["dash_refresh"] = true
		if has(owned, "tempest_heart"):
			var hits := tempest_hits + 1
			plan["tempest_hits"] = hits
			plan["tempest_strike"] = hits % 5 == 0
	return plan

## Dash procs for one rival dash.
static func dash_plan(owned: Array) -> Dictionary:
	return {
		"nova": has(owned, "dash_nova"),
		"aegis_shield": 12.0 if has(owned, "dash_aegis") else 0.0,
		"trail": has(owned, "dash_trail"),
		"blink_strike": has(owned, "blink_strike"),
	}

## Kill procs for one rival kill credit.
static func kill_plan(owned: Array) -> Dictionary:
	return {
		"dash_refresh": has(owned, "feather_step"),
		"heal": (2.0 if has(owned, "bloodrush") else 0.0)
			+ (5.0 if has(owned, "vampiric_swarm") else 0.0),
		"shield": 6.0 if has(owned, "crimson_aegis") else 0.0,
		"summon_bat": has(owned, "vampiric_swarm"),
	}

## Orbiting Blade Storm: three blades, player parity.
static func orbital_blades(owned: Array) -> int:
	return 3 if has(owned, "orbiting_blades") else 0

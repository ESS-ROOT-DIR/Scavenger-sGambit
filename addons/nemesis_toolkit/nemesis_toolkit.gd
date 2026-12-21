extends RefCounted
## Nemesis toolkit: modular Act 5 arena contract, caller-applies.
## Owns the arena identity lookup (the rival whose disposition is
## nemesis, never an assumed roster slot), the terrain profile for
## every act including the arena, and the one-claim premium reward
## state. The game owns bodies, panels, persistence, and scene flow;
## this owns the rules that must not drift or repeat.
##
## Install: const NemesisToolkit := preload(
##   "res://addons/nemesis_toolkit/nemesis_toolkit.gd")
## var nemesis := NemesisToolkit.new()
## plan = nemesis.begin_arena(roster_names, rival_state)
## reward = nemesis.begin_reward(season_week, rewarded_week)
## claim = nemesis.claim_premium(choice)  # ok exactly once
const NemesisAct5 := preload("res://game/nemesis_act5.gd")

const ACT5_INDEX := 4
## Chaos profile per act: amplitude, wavelength, ridge, valley,
## warp, steepness. Five rows for five acts; the arena row is a
## flatter sanctum bowl than Act 4 so the duel reads clean. The
## missing fifth row was the Act 5 crash (profile indexed act 4).
## Ridge weights cut round sixty-four (Micheal 2026-12-21
## 07:21/07:22 bounce hunt, terrain tweak allowed, no
## bandaids): ridge 0.45-0.85 put 40% of Act 3 over
## 45 degrees and bodies rode every crest. Smooth ridge
## math in heightmap.gd plus these weights keep the act
## escalation without the bounce. Act 3 stays steepest.
## Relief restored round eighty-four (Micheal: map
## flatter boring): amplitude up about 20% and ridge
## up 0.05-0.10 per act on the smooth math; measured
## height spread up every act, vy flips still under
## the round-64 caps, walkable gate still green.
const TERRAIN_PROFILES := [
	[4.3, 34.0, 0.45, 0.35, 7.0, 1.35],
	[5.5, 30.0, 0.55, 0.55, 9.0, 1.60],
	[6.2, 28.0, 0.60, 0.35, 11.0, 1.90],
	[4.6, 26.0, 0.60, 0.50, 9.0, 1.75],
	[3.8, 24.0, 0.55, 0.65, 8.0, 1.45],
]

var _arena_open := false
var _reward_resolved := false
var _pending_choices: Array = []
var _premium_claimed := false
var nemesis_name := ""
var ally_name := ""
var nemesis_index := -1
var ally_index := -1

## Terrain profile for any act index, clamped into the table so a
## stray index can never crash the build again.
static func terrain_profile(act: int) -> Array:
	var row: Array = TERRAIN_PROFILES[
		clampi(act, 0, TERRAIN_PROFILES.size() - 1)]
	return row.duplicate()

## First rival (sorted, deterministic) carrying `disposition`, or
## "" when nobody does. Identity comes from state, not roster order.
static func disposition_name(rival_state: Dictionary,
		disposition: String) -> String:
	var names: Array = rival_state.keys()
	names.sort()
	for name in names:
		var entry: Variant = rival_state[name]
		if entry is Dictionary \
				and str(entry.get("disposition", "")) == disposition:
			return str(name)
	return ""

## Index of `wanted` in roster `names`; when the person is not in
## this difficulty's roster, the fallback body is repurposed so the
## arena still fields the nemesis. -1 only for an empty roster.
static func body_index(names: Array, wanted: String,
		fallback: int = 0) -> int:
	if names.is_empty():
		return -1
	var at := names.find(wanted)
	if at >= 0:
		return at
	return clampi(fallback, 0, names.size() - 1)

## Plan the arena from roster names + rival state. Pure read: the
## caller marks bodies. Ally joins only when the befriended friend
## is actually in the roster and is not the nemesis body.
func plan_arena(names: Array, rival_state: Dictionary) -> Dictionary:
	nemesis_name = disposition_name(rival_state, "nemesis")
	nemesis_index = body_index(names, nemesis_name)
	var ally: Dictionary = NemesisAct5.ally_for(
		{"rivals": rival_state})
	ally_name = str(ally.get("name", ""))
	ally_index = names.find(ally_name)
	if ally_index == nemesis_index:
		ally_index = -1
		ally_name = ""
	return {
		"ok": nemesis_index >= 0,
		"nemesis_name": nemesis_name,
		"nemesis_index": nemesis_index,
		"nemesis_body_repurposed": nemesis_name != ""
			and nemesis_index >= 0
			and str(names[nemesis_index]) != nemesis_name,
		"ally_name": ally_name,
		"ally_index": ally_index,
		"ally_mode": str(ally.get("mode", "solo")),
	}

## Open the arena exactly once per run. A second Face press (the
## panel used to stay live behind the arena) is refused, so the
## nemesis can never be rebuilt and re-scaled by repeat clicks.
func begin_arena(names: Array, rival_state: Dictionary) -> Dictionary:
	if _arena_open:
		return {"ok": false, "reason": "arena_already_open",
			"nemesis_name": nemesis_name,
			"nemesis_index": nemesis_index,
			"ally_name": ally_name, "ally_index": ally_index}
	var plan := plan_arena(names, rival_state)
	if bool(plan.get("ok", false)):
		_arena_open = true
	return plan

func arena_open() -> bool:
	return _arena_open

## Resolve a nemesis kill exactly once per arena. First kill of the
## week offers the premium choices and names the week the caller
## must persist immediately; a repeat week pays the small repeat
## reward instead. Later deaths in the same arena resolve nothing,
## so respawn/re-kill can never farm the premium or the repeat.
func begin_reward(season_week: String,
		rewarded_week: String) -> Dictionary:
	if _reward_resolved:
		return {"ok": false, "reason": "already_resolved",
			"reward_choices": [], "repeat_reward": {}}
	_reward_resolved = true
	var week := season_week if season_week != "" else "unkeyed"
	var resolved: Dictionary = NemesisAct5.resolve_kill({
		"season_week": week,
		"nemesis_reward_week": rewarded_week})
	_pending_choices = (resolved.get("reward_choices", []) as Array).duplicate()
	_premium_claimed = false
	return {
		"ok": true,
		"first": not _pending_choices.is_empty(),
		"reward_choices": _pending_choices.duplicate(),
		"repeat_reward": resolved.get("repeat_reward", {}),
		"reward_week": week,
	}

func premium_pending() -> bool:
	return not _pending_choices.is_empty() and not _premium_claimed

## Claim one premium choice. Ok exactly once, only for a choice the
## reward actually offered; every later click is refused, which is
## what bounds main_ability_upgrade at +0.5 per week.
func claim_premium(choice: String) -> Dictionary:
	if _premium_claimed:
		return {"ok": false, "reason": "already_claimed"}
	if choice not in _pending_choices:
		return {"ok": false, "reason": "not_offered"}
	_premium_claimed = true
	_pending_choices.clear()
	return {"ok": true, "choice": choice}

## Fresh run: arena and reward state reset. The persisted reward
## week lives in meta and is not touched here.
func reset() -> void:
	_arena_open = false
	_reward_resolved = false
	_pending_choices.clear()
	_premium_claimed = false
	nemesis_name = ""
	ally_name = ""
	nemesis_index = -1
	ally_index = -1

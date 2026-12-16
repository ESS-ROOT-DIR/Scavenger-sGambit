extends RefCounted
## Prestige Friday gate. Pure caller-applies module.
##
## The rule (Micheal, 2026-12-15): the FIRST prestige is yours to
## hold as long as you want. Eligible and unprestiged, nothing
## forces your hand, ever. But once you prestige the first time,
## the gate owns the calendar: every Friday at the same time of
## day as that first prestige, the save auto-prestiges. Each
## cycle reseeds the world: rival dispositions (friend / neutral
## / enemy / nemesis) reroll, and the season act reflects the
## time of year, winter scenes in winter.
##
## State: {"prestige_count": int, "first_prestige_at": unix,
##         "last_prestige_at": unix, "cycle": int}
## Caller persists state and applies Prestige.reset_plan().

const Prestige := preload("res://game/prestige.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const RivalState := preload("res://game/rival_state.gd")

const DAY_SEC := 86400
## SeasonClock anchor is Monday 00:00 UTC; Friday is +4 days.
const FRIDAY_OFFSET := 4 * DAY_SEC

## Season scene dressing: acts reflect the time of year.
const SEASON_SCENES := {
	"spring": {"biome": "meadow", "scene": "bloom",
		"palette": "thaw green, rain light"},
	"summer": {"biome": "desert", "scene": "ember",
		"palette": "heat gold, storm edge"},
	"autumn": {"biome": "forest", "scene": "reap",
		"palette": "rust, fog, harvest dusk"},
	"winter": {"biome": "snow", "scene": "hearth",
		"palette": "frost white, long dark, lantern warm"},
}

static func new_state() -> Dictionary:
	return {"prestige_count": 0, "first_prestige_at": 0,
		"last_prestige_at": 0, "cycle": 0}

## Eligible for the first prestige: prestige tier 1 record.
## Holding is a right, not a timer: eligible + never prestiged
## stays "holding" forever until the player chooses.
static func status(state: Dictionary, record: Dictionary,
		now: int) -> Dictionary:
	var count := int(state.get("prestige_count", 0))
	if count == 0:
		var eligible := Prestige.tier_of(record) >= 1
		return {"phase": "holding" if eligible else "climbing",
			"eligible": eligible, "auto_due": false,
			"next_auto_at": 0, "prestige_count": 0}
	var next_auto := next_auto_at(state)
	return {"phase": "auto", "eligible": true,
		"auto_due": now >= next_auto, "next_auto_at": next_auto,
		"prestige_count": count,
		"cycles_missed": cycles_missed(state, now)}

## Next Friday at the first prestige's time of day, strictly
## after the last prestige. 0 before the first prestige: the
## gate does not exist until you open it.
static func next_auto_at(state: Dictionary) -> int:
	var first := int(state.get("first_prestige_at", 0))
	if first <= 0:
		return 0
	var last := int(state.get("last_prestige_at", first))
	var tod := first % DAY_SEC
	## Friday of the week containing `last`, at anchor time of day.
	var week_start := SeasonClock.ANCHOR \
		+ SeasonClock.week_index(last) * SeasonClock.WEEK_SEC
	var candidate := week_start + FRIDAY_OFFSET + tod
	while candidate <= last:
		candidate += SeasonClock.WEEK_SEC
	return candidate

## Whole Friday cycles elapsed since the last prestige. Missed
## weeks collapse into one auto-prestige on return, but the seed
## advances by every missed cycle: the world moved on without you.
static func cycles_missed(state: Dictionary, now: int) -> int:
	var next_auto := next_auto_at(state)
	if next_auto == 0 or now < next_auto:
		return 0
	return 1 + int((now - next_auto) / SeasonClock.WEEK_SEC)

## Cycle seed: base save seed advanced by cycle, so dispositions
## and acts reroll every prestige and never repeat a cycle.
static func cycle_seed(base_seed: int, cycle: int) -> int:
	return base_seed + cycle * 104729

## What a prestige cycle changes in the world, as data: rerolled
## rival dispositions from the cycle seed, season and featured
## act from the clock at prestige time, scene dressing to match.
static func cycle_world(base_seed: int, cycle: int,
		at_unix: int) -> Dictionary:
	var seed_value := cycle_seed(base_seed, cycle)
	var season := SeasonClock.season_of(at_unix)
	return {"cycle": cycle, "seed": seed_value,
		"dispositions": RivalState.assign(seed_value),
		"season": season,
		"featured_act": SeasonClock.featured_act(at_unix),
		"scene": SEASON_SCENES[season].duplicate()}

## Perform a prestige: manual first time (only when eligible),
## automatic after. Returns outcome for the caller to apply, or
## {"applied": false} when not eligible / not due. Missed cycles
## collapse to one prestige but advance the cycle counter past
## every missed Friday.
static func perform(state: Dictionary, record: Dictionary,
		base_seed: int, now: int, manual: bool) -> Dictionary:
	var count := int(state.get("prestige_count", 0))
	var advance := 1
	if count == 0:
		if not manual or Prestige.tier_of(record) < 1:
			return {"applied": false}
		state["first_prestige_at"] = now
	else:
		var missed := cycles_missed(state, now)
		if missed < 1 and not manual:
			return {"applied": false}
		advance = maxi(1, missed)
	state["prestige_count"] = count + 1
	state["last_prestige_at"] = now
	state["cycle"] = int(state.get("cycle", 0)) + advance
	var world := cycle_world(base_seed, int(state["cycle"]), now)
	return {"applied": true, "manual": manual,
		"prestige_count": int(state["prestige_count"]),
		"cycles_advanced": advance, "world": world,
		"reset_plan": Prestige.reset_plan(),
		"next_auto_at": next_auto_at(state)}

static func serialize(state: Dictionary) -> Dictionary:
	return {"prestige_count": int(state.get("prestige_count", 0)),
		"first_prestige_at": int(state.get("first_prestige_at", 0)),
		"last_prestige_at": int(state.get("last_prestige_at", 0)),
		"cycle": int(state.get("cycle", 0))}

static func clean(raw: Variant) -> Dictionary:
	var out := new_state()
	if not (raw is Dictionary):
		return out
	for key in out:
		out[key] = maxi(0, int(raw.get(key, 0)))
	if out["prestige_count"] == 0:
		out["first_prestige_at"] = 0
		out["last_prestige_at"] = 0
	return out

extends RefCounted
## Farm growth rate: season x weather x phase, one pure helper.
## Season multiplier reads SeasonClock.EFFECTS verbatim, weather
## multiplier reads FarmWeather.effects, so this module owns no
## numbers of its own except phase. Caller applies; no nodes, no
## save state. The growth call site in farm.gd is Claude's to wire:
## replace instant-ready watering with progress()/ready_at() over
## planted_at, and read rate_for_day() for offline herb ticks.

const SeasonClock := preload("res://game/season_clock.gd")
const FarmWeather := preload("res://game/farm_weather.gd")

## Crops grow in daylight. Night is not zero, roots still work.
const PHASE_MULT := {"dawn": 0.9, "day": 1.0, "dusk": 0.9, "night": 0.6}

static func season_mult(season: String) -> float:
	if SeasonClock.EFFECTS.has(season):
		return float(SeasonClock.EFFECTS[season].growth_mult)
	return 1.0

static func weather_mult(weather: String) -> float:
	return float(FarmWeather.effects(weather, "day").growth_mult)

static func phase_mult(phase: String) -> float:
	return float(PHASE_MULT.get(phase, 1.0))

## The one rate. Spring rain day = 1.25 x 1.5 x 1.0 = 1.875.
## Winter storm night = 0.6 x 0.5 x 0.6 = 0.18. Hard season is hard.
static func rate(season: String, weather: String, phase: String) -> float:
	return season_mult(season) * weather_mult(weather) * phase_mult(phase)

## Rate for a farm day at a phase, weather and season derived
## seeded from the day, same derivation the farm scene shows.
static func rate_for_day(world_seed: int, day: int, phase: String = "day") -> float:
	return rate(FarmWeather.season_of_day(day),
		FarmWeather.weather_for(world_seed, day), phase)

## Mean daily rate over a span of farm days. Deterministic; the
## positive-control surface for season/weather shifting growth.
static func mean_rate(world_seed: int, from_day: int, days: int,
		phase: String = "day") -> float:
	if days <= 0:
		return 0.0
	var total := 0.0
	for i in days:
		total += rate_for_day(world_seed, from_day + i, phase)
	return total / float(days)

## Growth progress 0..1+ for a crop planted at planted_unix needing
## base_sec of rate-1.0 growth. Integrates day by day at day phase
## (phase is a within-day shimmer; day granularity keeps offline
## math exact and cheap). Partial first/last days prorated.
static func progress(world_seed: int, planted_unix: int, now_unix: int,
		base_sec: int) -> float:
	if base_sec <= 0 or now_unix <= planted_unix:
		return 0.0
	var grown := 0.0
	var cursor := planted_unix
	while cursor < now_unix:
		var day := FarmWeather.day_index(cursor)
		var day_end := (day + 1) * FarmWeather.DAY_SEC
		var seg_end := mini(now_unix, day_end)
		grown += float(seg_end - cursor) * rate_for_day(world_seed, day)
		cursor = seg_end
	return grown / float(base_sec)

static func is_ready(world_seed: int, planted_unix: int, now_unix: int,
		base_sec: int) -> bool:
	return progress(world_seed, planted_unix, now_unix, base_sec) >= 1.0

## Seconds of real time remaining until ready, walking forward day
## by day. Capped walk so a pathological base_sec cannot hang the
## caller; returns -1 past the cap (about a year of farm days).
static func seconds_until_ready(world_seed: int, planted_unix: int,
		now_unix: int, base_sec: int) -> int:
	var need := float(base_sec) * (1.0 - progress(world_seed, planted_unix, now_unix, base_sec))
	if need <= 0.0:
		return 0
	var cursor := maxi(now_unix, planted_unix)
	for _i in 400:
		var day := FarmWeather.day_index(cursor)
		var day_end := (day + 1) * FarmWeather.DAY_SEC
		var r := rate_for_day(world_seed, day)
		var seg := float(day_end - cursor)
		if seg * r >= need:
			return (cursor - now_unix) + int(ceil(need / r))
		need -= seg * r
		cursor = day_end
	return -1

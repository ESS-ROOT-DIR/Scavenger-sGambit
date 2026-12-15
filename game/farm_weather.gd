extends RefCounted
## Farm clock, day/night phase, seeded weather. Pure rules, no scene.
## Weather derives from (world_seed, farm day): deterministic, forecastable,
## zero save bloat. Time gates ride the player clock like offline growth.

const DAY_SEC := 86400
## Base weighted weather table: clear 50, rain 25, fog 15, storm 10.
## Seasonal selection reads SeasonClock.EFFECTS weather_bias instead;
## this table is only the fallback for an unknown season string.
const WEATHER_TABLE := [["clear", 50], ["rain", 25], ["fog", 15], ["storm", 10]]
const WEATHER_ORDER := ["clear", "rain", "fog", "storm"]
const SALT := 90210
const SeasonClock := preload("res://game/season_clock.gd")

static func day_index(unix_sec: int) -> int:
	return unix_sec / DAY_SEC

## Season for a farm day index, sampled at midday so the day's
## weather belongs to the season most of that day lives in.
static func season_of_day(day: int) -> String:
	return SeasonClock.season_of(day * DAY_SEC + DAY_SEC / 2)

## Exact bias weights from the season table; unknown season falls
## back to the base table. Pins compare this against EFFECTS so a
## table edit that forgets weather fails loudly.
static func weights_for(season: String) -> Dictionary:
	if SeasonClock.EFFECTS.has(season):
		return SeasonClock.EFFECTS[season].weather_bias.duplicate()
	var out := {}
	for row in WEATHER_TABLE:
		out[row[0]] = row[1]
	return out

## Seeded weather. Same roll as before, seasonal thresholds: spring
## rain-heavy, summer clear/storm, autumn fog, winter storm/fog.
## Pass season explicitly to force it (tests, previews); empty
## derives it from the day, so existing callers get seasons free.
static func weather_for(world_seed: int, day: int, season: String = "") -> String:
	var weights := weights_for(season if season != "" else season_of_day(day))
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 2654435761 + day * 40503 + SALT
	var roll := rng.randi_range(0, 99)
	var acc := 0
	for kind in WEATHER_ORDER:
		acc += int(weights.get(kind, 0))
		if roll < acc:
			return kind
	return "clear"

## Lookahead forecast: exact, because weather is seeded, not rolled
## live. Each entry carries its own season so a forecast crossing a
## season turn shows the bias shift. Mailbox forecast reads entry 1.
static func forecast(world_seed: int, from_day: int, days: int) -> Array:
	var out: Array = []
	for i in maxi(0, days):
		var d := from_day + i
		out.append({"day": d, "season": season_of_day(d),
			"weather": weather_for(world_seed, d)})
	return out

## hour is local clock hour 0.0-24.0 from the player's own time.
static func phase_of(hour: float) -> String:
	if hour >= 5.0 and hour < 7.0:
		return "dawn"
	if hour >= 7.0 and hour < 17.0:
		return "day"
	if hour >= 17.0 and hour < 19.5:
		return "dusk"
	return "night"

## Mechanical effects, not cosmetic. Fishing/plots/critters read these.
static func effects(weather: String, phase: String) -> Dictionary:
	var growth := 1.0
	if weather == "rain":
		growth = 1.5
	elif weather == "storm":
		growth = 0.5
	return {
		"growth_mult": growth,
		"auto_water": weather == "rain",
		"rare_fish": weather == "storm" or phase == "night",
		"critters": weather == "fog",
		"nemesis_window": phase == "night",
	}

static func sky_color(weather: String, phase: String) -> Color:
	var base: Color
	match phase:
		"dawn":
			base = Color(0.95, 0.65, 0.45)
		"day":
			base = Color(0.45, 0.7, 0.95)
		"dusk":
			base = Color(0.85, 0.45, 0.35)
		_:
			base = Color(0.05, 0.08, 0.2)
	match weather:
		"rain":
			base = base.lerp(Color(0.35, 0.4, 0.5), 0.55)
		"storm":
			base = base.lerp(Color(0.15, 0.18, 0.28), 0.7)
		"fog":
			base = base.lerp(Color(0.75, 0.78, 0.8), 0.6)
	return base

static func sun_energy(weather: String, phase: String) -> float:
	var e := 1.0
	match phase:
		"dawn", "dusk":
			e = 0.55
		"night":
			e = 0.12
	match weather:
		"rain":
			e *= 0.7
		"storm":
			e *= 0.45
		"fog":
			e *= 0.8
	return e

## Sun pitch in degrees for the farm directional light.
static func sun_pitch(hour: float) -> float:
	# Sunrise 6h at horizon, noon overhead-ish, sunset 18h, below at night.
	var t := clampf((hour - 6.0) / 12.0, 0.0, 1.0)
	return -10.0 - sin(t * PI) * 55.0

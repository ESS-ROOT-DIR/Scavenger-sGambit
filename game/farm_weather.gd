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

## Season for a farm day index. Day is a GAME day (12 per real
## day), and a season is 84 game days inside one real week
## (Micheal), so season derives from game days elapsed since the
## spring-start game day, never by feeding the game day to the
## real-time season clock: that cycled seasons every 7 game days,
## about 14 real hours, while the calendar still said spring.
static func spring_start_day() -> int:
	var start_unix := SeasonClock.ANCHOR + SeasonClock.epoch_offset
	return day_index(start_unix)

static func season_index_of_day(day: int) -> int:
	var elapsed := day - spring_start_day()
	var idx := floori(float(elapsed) / float(GAME_DAYS_PER_SEASON))
	return ((idx % 4) + 4) % 4

static func season_of_day(day: int) -> String:
	return SeasonClock.SEASONS[season_index_of_day(day)]

## Month for a game day: 3 months per 84-game-day season.
static func month_name_of_day(day: int) -> String:
	var elapsed := day - spring_start_day()
	var into_season := ((elapsed % GAME_DAYS_PER_SEASON)
		+ GAME_DAYS_PER_SEASON) % GAME_DAYS_PER_SEASON
	var month_in_season := clampi(
		into_season / (GAME_DAYS_PER_SEASON / 3), 0, 2)
	return SeasonClock.MONTH_NAMES[
		season_index_of_day(day) * 3 + month_in_season]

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

## Game runs its own schedule, starts morning (Micheal): first
## launch maps to 08:00 game time whatever the real clock says.
## One game day = 2 real hours, 12 game days per real day, so a
## season is 84 game days inside one real week.
const GAME_MORNING_HOUR := 8
const GAME_TIME_SCALE := 12
const GAME_DAYS_PER_SEASON := 84
static func game_unix(real_now: int, start_unix: int) -> int:
	if start_unix <= 0:
		return real_now
	var start_day := day_index(start_unix) * DAY_SEC
	return start_day + GAME_MORNING_HOUR * 3600 \
		+ (real_now - start_unix) * GAME_TIME_SCALE

static func game_hour(real_now: int, start_unix: int) -> float:
	var g := game_unix(real_now, start_unix)
	return float(g % DAY_SEC) / 3600.0

## Rain is a shower, not a 24h state: a rain day carries a seeded
## window of 3-10 hours. Bonus accrues per rain hour overlapped,
## so a week of rain is many small credits, never one weird lump,
## and planting auto-waters only while it is actually raining.
static func rain_window(world_seed: int, day: int) -> Dictionary:
	if weather_for(world_seed, day) != "rain":
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 2654435761 + day * 40503 + SALT + 777
	var duration := rng.randi_range(3, 10)
	var start := rng.randi_range(0, 24 - duration)
	return {"start_hour": start, "duration_hours": duration,
		"start_unix": day * DAY_SEC + start * 3600,
		"end_unix": day * DAY_SEC + (start + duration) * 3600}

static func is_raining_at(world_seed: int, unix_sec: int) -> bool:
	var w := rain_window(world_seed, day_index(unix_sec))
	return not w.is_empty() and unix_sec >= int(w.start_unix) \
		and unix_sec < int(w.end_unix)

## Rain hours overlapped by [from_unix, to_unix], seeded exact,
## offline included. Caller converts hours to growth bonus.
static func rain_hours_between(world_seed: int, from_unix: int, to_unix: int) -> float:
	if to_unix <= from_unix:
		return 0.0
	var hours := 0.0
	var day := day_index(from_unix)
	while day <= day_index(to_unix) and day < day_index(from_unix) + 62:
		var w := rain_window(world_seed, day)
		if not w.is_empty():
			var overlap := mini(to_unix, int(w.end_unix)) - maxi(from_unix, int(w.start_unix))
			if overlap > 0:
				hours += float(overlap) / 3600.0
		day += 1
	return hours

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
	if weather not in WEATHER_ORDER:
		push_error("FarmWeather.effects: unknown weather id '%s'" % weather)
	var growth := 1.0
	if weather == "rain":
		growth = 1.5
	elif weather == "storm":
		growth = 0.5
	return {
		"valid": weather in WEATHER_ORDER,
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
			base = base.lerp(Color(0.22, 0.27, 0.38), 0.65)
		"storm":
			base = base.lerp(Color(0.04, 0.05, 0.1), 0.85) # storm darker clouds/sky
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

## Continuous daylight (Micheal round 132: daylight
## updated on the farm but the light did not move
## dynamically). Keyframes carry the old phase looks
## (night/dawn/day/dusk sky, sun, ambient) and blend
## smoothstep between them, so dawn and dusk are
## journeys, not snaps at the phase boundary. Sun
## pitch and yaw arc across the day; noon keeps the
## old -30 yaw. Weather modifiers match sky_color
## and sun_energy exactly. Phase mechanics (fishing,
## critters) still read phase_of, untouched.
const DAYLIGHT_KEYS := [
	[0.0, Color(0.05, 0.08, 0.2), 0.12, 0.12],
	[4.5, Color(0.05, 0.08, 0.2), 0.12, 0.12],
	[6.0, Color(0.95, 0.65, 0.45), 0.55, 0.26],
	[8.0, Color(0.45, 0.7, 0.95), 1.0, 0.35],
	[16.0, Color(0.45, 0.7, 0.95), 1.0, 0.35],
	[18.0, Color(0.85, 0.45, 0.35), 0.55, 0.26],
	[19.5, Color(0.05, 0.08, 0.2), 0.12, 0.12],
	[24.0, Color(0.05, 0.08, 0.2), 0.12, 0.12],
]
static func daylight_at(hour: float,
		weather: String) -> Dictionary:
	var h := fposmod(hour, 24.0)
	var a: Array = DAYLIGHT_KEYS[0]
	var b: Array = DAYLIGHT_KEYS[DAYLIGHT_KEYS.size() - 1]
	for i in DAYLIGHT_KEYS.size() - 1:
		if h >= float(DAYLIGHT_KEYS[i][0]) \
				and h <= float(DAYLIGHT_KEYS[i + 1][0]):
			a = DAYLIGHT_KEYS[i]
			b = DAYLIGHT_KEYS[i + 1]
			break
	var span := maxf(float(b[0]) - float(a[0]), 0.001)
	var t := clampf((h - float(a[0])) / span, 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var sky: Color = (a[1] as Color).lerp(b[1], t)
	var sun := lerpf(float(a[2]), float(b[2]), t)
	var ambient := lerpf(float(a[3]), float(b[3]), t)
	match weather:
		"rain":
			sky = sky.lerp(Color(0.22, 0.27, 0.38), 0.65)
			sun *= 0.7
		"storm":
			sky = sky.lerp(Color(0.04, 0.05, 0.1), 0.85)
			sun *= 0.45
		"fog":
			sky = sky.lerp(Color(0.75, 0.78, 0.8), 0.6)
			sun *= 0.8
	var arc := clampf((h - 6.0) / 12.0, 0.0, 1.0)
	return {"sky": sky, "sun": sun, "ambient": ambient,
		"pitch": sun_pitch(h),
		"yaw": -30.0 + (arc - 0.5) * 80.0}

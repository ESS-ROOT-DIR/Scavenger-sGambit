extends RefCounted
## Forecast panel data: pure rows for the mailbox panel, caller
## renders. Single-sources farm_forecast (seeded weather/season),
## farm_growth_weather (tend speed proxy), farm_weather (season
## anchoring). No tables of its own except icon ids and labels.

const Forecast := preload("res://game/farm_forecast.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const Growth := preload("res://game/farm_growth_weather.gd")

const WEATHER_ICON_IDS := {"clear": "weather_clear",
	"rain": "weather_rain", "fog": "weather_fog",
	"storm": "weather_storm"}
const WEATHER_ICONS := {"clear": "🌤️", "rain": "🌧️",
	"fog": "🌫️", "storm": "⛈️"}

static func _day_label(offset: int, season_day: int) -> String:
	if offset == 0:
		return "Today"
	if offset == 1:
		return "Tomorrow"
	return "Day %d" % season_day

static func _tend_note(weather: String, is_best: bool) -> String:
	if is_best:
		return "Fastest hoeing this week."
	match weather:
		"rain":
			return "Rain softens the dirt, tend faster."
		"storm":
			return "Storm drags the hoe. Fish instead."
		"fog":
			return "Foggy tend, watch for blight."
		_:
			return "Steady hoeing."

## 7 panel rows from from_day (a game day index). best_tend marks
## exactly one row: highest season x weather growth rate, which
## is the tend-speed proxy, earliest day wins ties.
static func rows(world_seed: int, from_day: int, days: int = 7) -> Array:
	var base := Forecast.rows(world_seed, from_day, days)
	var best_offset := -1
	var best_rate := -1.0
	for row in base:
		var rate := Growth.rate(str(row.season), str(row.weather), "day")
		if rate > best_rate:
			best_rate = rate
			best_offset = int(row.offset)
	var out: Array = []
	for row in base:
		var elapsed := int(row.day) - FarmWeather.spring_start_day()
		var season_day := ((elapsed % FarmWeather.GAME_DAYS_PER_SEASON)
			+ FarmWeather.GAME_DAYS_PER_SEASON) \
			% FarmWeather.GAME_DAYS_PER_SEASON + 1
		var is_best := int(row.offset) == best_offset
		out.append({
			"day": int(row.day),
			"offset": int(row.offset),
			"day_label": _day_label(int(row.offset), season_day),
			"season_day": season_day,
			"season": str(row.season),
			"month_name": str(row.month_name),
			"weather": str(row.weather),
			"weather_icon_id": WEATHER_ICON_IDS.get(str(row.weather), "weather_clear"),
			"weather_icon": WEATHER_ICONS.get(str(row.weather), "🌤️"),
			"is_rain": str(row.weather) == "rain",
			"is_storm": str(row.weather) == "storm",
			"auto_water": bool(row.auto_water),
			"tend_rate": Growth.rate(str(row.season), str(row.weather), "day"),
			"tend_note": _tend_note(str(row.weather), is_best),
			"best_tend": is_best,
			"hint": str(row.hint),
		})
	return out

## One-line panel title, mailbox header copy.
static func title(world_seed: int, from_day: int) -> String:
	var panel := rows(world_seed, from_day, 7)
	var best: Dictionary = {}
	for row in panel:
		if bool(row.best_tend):
			best = row
	return "7-day forecast · best hoeing %s %s" % [
		str(best.day_label), str(best.weather_icon)]

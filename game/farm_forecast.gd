extends RefCounted
## 7-day farm forecast: display data only, caller renders.
## Rows derive from farm_weather (seeded roll), season_clock
## (season/month), farm_growth_weather (growth rate), farm_pests
## (risk). No numbers of its own except hint thresholds, no state:
## forecast is exact because weather is seeded, not rolled live,
## so there is nothing to serialize or clean. Call site is
## Claude's (farm.gd mailbox/hub panel reads rows()).

const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const Growth := preload("res://game/farm_growth_weather.gd")
const Pests := preload("res://game/farm_pests.gd")

const DEFAULT_DAYS := 7

## Hint thresholds over derived values, plain words for the panel.
static func hint_for(weather: String, growth_mult: float, pest_risk: float) -> String:
	if weather == "storm":
		return "Storm. Plots stall, rare fish bite, rivals stay home."
	if pest_risk >= 0.15:
		return "Pest weather. Check plots, keep remedies handy."
	if weather == "rain":
		return "Rain waters the plots for you."
	if weather == "fog":
		return "Fog. Critters near the fence, blight loves it."
	if growth_mult >= 1.2:
		return "Prime growing day."
	if growth_mult <= 0.7:
		return "Slow growth. Winter rules."
	return "Fair farm day."

## One row per day starting at from_day (offset 0 = today).
## weather is exactly FarmWeather.weather_for for that day: the
## forecast cannot lie, pins prove row N equals the real roll.
static func rows(world_seed: int, from_day: int, days: int = DEFAULT_DAYS) -> Array:
	var out: Array = []
	for i in maxi(0, days):
		var day := from_day + i
		var season := FarmWeather.season_of_day(day)
		var weather := FarmWeather.weather_for(world_seed, day)
		var growth := Growth.rate_for_day(world_seed, day)
		var pest := Pests.risk(season, weather, "day")
		var clock := SeasonClock.at(day * FarmWeather.DAY_SEC + FarmWeather.DAY_SEC / 2)
		out.append({
			"day": day,
			"offset": i,
			"season": season,
			"month_name": str(clock.month_name),
			"weather": weather,
			"growth_mult": growth,
			"pest_risk": pest,
			"auto_water": bool(FarmWeather.effects(weather, "day").auto_water),
			"rare_fish": bool(FarmWeather.effects(weather, "day").rare_fish),
			"hint": hint_for(weather, growth, pest),
		})
	return out

## Tomorrow's row, the mailbox forecast line's source.
static func tomorrow(world_seed: int, from_day: int) -> Dictionary:
	return rows(world_seed, from_day + 1, 1)[0]

## Best growth day in the window, for "plant by Thursday" copy.
static func best_day(world_seed: int, from_day: int, days: int = DEFAULT_DAYS) -> Dictionary:
	var best: Dictionary = {}
	for row in rows(world_seed, from_day, days):
		if best.is_empty() or float(row.growth_mult) > float(best.growth_mult):
			best = row
	return best

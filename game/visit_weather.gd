extends RefCounted
## Rival-visit weather rules: pure adjustment of rival_visit_plan
## rows against farm_forecast weather. Storm postpones friendly
## gift visits to the next non-storm day, delays neutral pass-bys
## the same way, and gives nemesis night evidence a storm-cover
## bonus instead of moving it. Unknown weather falls back plainly
## to clear and says so on the row. Caller applies; no state.
## Call sites: farm.gd visit spawning, mailbox digest lines
## (digest_line_key names the line the digest should print).

const Forecast := preload("res://game/farm_forecast.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const VisitPlan := preload("res://game/rival_visit_plan.gd")

const STORM_COVER_BONUS := 0.25 ## evidence severity/stealth bump

static func known_weather(weather: String) -> bool:
	return weather in FarmWeather.WEATHER_ORDER

## Weather for a day from forecast rows; unknown/missing falls
## back to clear, flagged, never silently invented as storm.
static func weather_at(forecast_rows: Array, day: int) -> Dictionary:
	for row in forecast_rows:
		if int(row.day) == day:
			var w := str(row.weather)
			return {"weather": w if known_weather(w) else "clear",
				"fallback": not known_weather(w)}
	return {"weather": "clear", "fallback": true}

static func _next_open_day(forecast_rows: Array, day: int) -> int:
	for row in forecast_rows:
		if int(row.day) > day and str(row.weather) != "storm":
			return int(row.day)
	return -1

## Adjust visit rows against forecast weather. Input rows are
## rival_visit_plan rows; output rows add weather, storm_cover,
## digest_line_key, and moved day/offset/postponed_from where a
## storm pushed a body visit. Nemesis rows never move.
static func adjust(visit_rows: Array, forecast_rows: Array,
		from_day: int) -> Array:
	var out: Array = []
	for src in visit_rows:
		var row: Dictionary = src.duplicate()
		var day := int(row.day)
		var w := weather_at(forecast_rows, day)
		row["weather"] = str(w.weather)
		row["weather_fallback"] = bool(w.fallback)
		row["storm_cover"] = 0.0
		row["digest_line_key"] = "visit_%s" % str(row.kind)
		if str(row.kind) in ["challenge", "hate_mail"]:
			if str(w.weather) == "storm":
				row["storm_cover"] = STORM_COVER_BONUS
				row["digest_line_key"] = "visit_nemesis_storm_cover"
		elif bool(row.body) and str(w.weather) == "storm":
			var target := _next_open_day(forecast_rows, day)
			if target >= 0:
				row["postponed_from"] = day
				row["day"] = target
				row["offset"] = target - from_day
				row["weather"] = str(weather_at(forecast_rows, target).weather)
				row["digest_line_key"] = "visit_%s_postponed_storm" % str(row.kind)
			else:
				row["digest_line_key"] = "visit_%s_storm_no_open_day" % str(row.kind)
		out.append(row)
	out.sort_custom(func(a, b): return int(a.day) < int(b.day))
	return out

## Convenience: plan + forecast + adjust in one call.
static func plan(state: Dictionary, world_seed: int, from_day: int,
		days: int = 7) -> Array:
	return adjust(VisitPlan.rows(state, world_seed, from_day, days),
		Forecast.rows(world_seed, from_day, days + 7), from_day)

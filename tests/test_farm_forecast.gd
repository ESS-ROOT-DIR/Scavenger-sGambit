extends SceneTree
## Standalone pins: game/farm_forecast.gd
## Run: godot --headless -s tests/test_farm_forecast.gd
const Forecast := preload("res://game/farm_forecast.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const Growth := preload("res://game/farm_growth_weather.gd")
const Pests := preload("res://game/farm_pests.gd")
const SeasonClock := preload("res://game/season_clock.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var today := FarmWeather.day_index(int(Time.get_unix_time_from_system()))
	var rows := Forecast.rows(4242, today)
	check("forecast 7 rows offsets", rows.size() == 7
		and int(rows[0].offset) == 0 and int(rows[6].offset) == 6)
	# Positive control: every row equals the real roll and tables.
	var exact := true
	for row in rows:
		var d := int(row.day)
		if str(row.weather) != FarmWeather.weather_for(4242, d):
			exact = false
		if str(row.season) != FarmWeather.season_of_day(d):
			exact = false
		if float(row.growth_mult) != Growth.rate_for_day(4242, d):
			exact = false
		if float(row.pest_risk) != Pests.risk(str(row.season), str(row.weather), "day"):
			exact = false
		if str(row.month_name) not in SeasonClock.MONTH_NAMES:
			exact = false
	check("forecast rows match real rolls and tables", exact)
	# Long window: forecast never lies across a season turn either.
	var long_exact := true
	var seasons := {}
	for row in Forecast.rows(777, today, 200):
		seasons[row.season] = true
		if str(row.weather) != FarmWeather.weather_for(777, int(row.day)):
			long_exact = false
	check("forecast 200d exact across seasons", long_exact and seasons.size() >= 3,
		seasons.keys())
	check("forecast tomorrow is row offset 1",
		Forecast.tomorrow(4242, today).weather == rows[1].weather
		and int(Forecast.tomorrow(4242, today).day) == today + 1)
	var best := Forecast.best_day(4242, today)
	var best_ok := true
	for row in rows:
		if float(row.growth_mult) > float(best.growth_mult):
			best_ok = false
	check("forecast best day is max growth", best_ok)
	# Hints fire for the conditions they name.
	check("forecast storm hint", Forecast.hint_for("storm", 0.5, 0.05).begins_with("Storm"))
	check("forecast rain hint", Forecast.hint_for("rain", 1.5, 0.05).begins_with("Rain"))
	check("forecast pest hint", Forecast.hint_for("clear", 1.0, 0.2).begins_with("Pest"))
	check("forecast deterministic", Forecast.rows(4242, today) == rows)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

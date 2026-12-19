extends SceneTree
## Forecast/mailbox truth current tree, standalone.
const ForecastPanel := preload("res://game/forecast_panel.gd")
const Digest := preload("res://game/mailbox_digest.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const RivalState := preload("res://game/rival_state.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	var rows := ForecastPanel.rows(4242, start_day, 7)
	var ok := true
	for i in 7:
		if str(rows[i].weather) != FarmWeather.weather_for(4242, start_day + i):
			ok = false
	check("7-day forecast matches seeded weather", ok)
	var state := RivalState.build(4242, {})
	var d7 := Digest.digest(state, 4242, start_day + 7)
	check("featured act still spring at game day 7", int(d7.featured_act) == 1, d7.featured_act)
	var d84 := Digest.digest(state, 4242, start_day + 84)
	check("featured act summer at game day 84", int(d84.featured_act) == 2, d84.featured_act)
	check("challenge follows season", str(d7.challenge_id) != str(d84.challenge_id),
		[d7.challenge_id, d84.challenge_id])
	check("wrong season control", str(d7.season) == "spring" and str(d84.season) == "summer")
	# Forecast panel is dormant by design; the live forecast
	# rides the mailbox (daily forecast mail + digest enqueue).
	var farm_text := FileAccess.get_file_as_string("res://game/farm.gd")
	check("forecast panel dormant, mailbox forecast live in farm",
		not farm_text.contains("ForecastPanel")
		and farm_text.contains("Mailbox.daily(")
		and farm_text.contains("Digest.digest("))
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

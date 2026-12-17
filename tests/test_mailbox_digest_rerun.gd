extends SceneTree
## Mailbox forecast digest rerun truth, standalone.
const Forecast := preload("res://game/farm_forecast.gd")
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
	var rows := Forecast.rows(4242, start_day, 7)
	var ok := true
	for i in 7:
		if str(rows[i].weather) != FarmWeather.weather_for(4242, start_day + i):
			ok = false
	check("7-day forecast matches seeded", ok)
	var state := RivalState.build(4242, {})
	check("featured act 84 not 7",
		int(Digest.digest(state, 4242, start_day + 7).featured_act) == 1
		and int(Digest.digest(state, 4242, start_day + 84).featured_act) == 2)
	# Storm warning present on storm days in hint.
	check("storm warning hint", Forecast.hint_for("storm", 0.5, 0.0).contains("Storm"))
	var storm_rows := Forecast.rows(4242, start_day, 336)
	var storm_ok := true
	for row in storm_rows:
		if str(row.weather) == "storm" and not str(row.hint).contains("Storm"):
			storm_ok = false
	check("storm days warn in rows", storm_ok)
	SeasonClock.set_spring_start(1700000000)
	check("real date control fails same spring",
		SeasonClock.season_of(1700000000) == "spring")
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

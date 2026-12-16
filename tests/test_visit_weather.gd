extends SceneTree
## Standalone pins: game/visit_weather.gd
## Run: godot --headless -s tests/test_visit_weather.gd
const VisitWeather := preload("res://game/visit_weather.gd")
const Forecast := preload("res://game/farm_forecast.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const RivalFarms := preload("res://game/rival_farms.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _fc(day: int, weather: String) -> Dictionary:
	return {"day": day, "weather": weather}

func _init() -> void:
	var gift := {"rival": "Mara", "kind": "gift", "body": true, "day": 100,
		"offset": 0, "postponed_from": -1}
	var neutral := {"rival": "Iris", "kind": "pass_by", "body": true, "day": 100,
		"offset": 0, "postponed_from": -1}
	var nemesis := {"rival": "Vex", "kind": "challenge", "body": false, "day": 100,
		"offset": 0, "postponed_from": -1}
	var storm_fc := [_fc(100, "storm"), _fc(101, "storm"), _fc(102, "clear")]
	var clear_fc := [_fc(100, "clear"), _fc(101, "clear")]
	# Positive control: storm actually moves friendly + neutral.
	var moved := VisitWeather.adjust([gift, neutral], storm_fc, 100)
	check("visit weather storm moves friendly to clear day",
		int(moved[0].day) == 102 and int(moved[0].postponed_from) == 100
		and str(moved[0].digest_line_key) == "visit_gift_postponed_storm", moved)
	check("visit weather storm delays neutral",
		int(moved[1].day) == 102 and str(moved[1].kind) == "pass_by")
	# Clear day does not move anything.
	var unmoved := VisitWeather.adjust([gift], clear_fc, 100)
	check("visit weather clear day no move", int(unmoved[0].day) == 100
		and int(unmoved[0].postponed_from) == -1)
	# Nemesis gains storm cover, never moves.
	var covered := VisitWeather.adjust([nemesis], storm_fc, 100)
	check("visit weather nemesis storm cover", int(covered[0].day) == 100
		and float(covered[0].storm_cover) == VisitWeather.STORM_COVER_BONUS
		and str(covered[0].digest_line_key) == "visit_nemesis_storm_cover")
	var uncovered := VisitWeather.adjust([nemesis], clear_fc, 100)
	check("visit weather nemesis no cover on clear",
		float(uncovered[0].storm_cover) == 0.0)
	# Unknown weather falls back plainly to clear, flagged.
	var bogus := VisitWeather.adjust([gift], [_fc(100, "meteor")], 100)
	check("visit weather unknown falls back clear", str(bogus[0].weather) == "clear"
		and bool(bogus[0].weather_fallback) and int(bogus[0].day) == 100)
	# Weather ids single-sourced from farm_weather.
	check("visit weather ids match farm_weather",
		VisitWeather.known_weather("storm")
		and FarmWeather.WEATHER_ORDER.all(func(w): return VisitWeather.known_weather(w)))
	# Live plan: no body row on a storm day, deterministic.
	var state := RivalFarms.fresh(4242)
	var friend := RivalFarms.rival_with(4242, "friendly")
	state[friend].friendship = 900
	var today := FarmWeather.day_index(int(Time.get_unix_time_from_system()))
	var storm_body := false
	for start in range(today, today + 28 * 7, 7):
		for row in VisitWeather.plan(state, 4242, start, 7):
			if bool(row.body) and FarmWeather.weather_for(4242, int(row.day)) == "storm":
				storm_body = true
	check("visit weather live plan no storm bodies", not storm_body)
	check("visit weather deterministic",
		VisitWeather.plan(state, 4242, today, 7)
		== VisitWeather.plan(state, 4242, today, 7))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

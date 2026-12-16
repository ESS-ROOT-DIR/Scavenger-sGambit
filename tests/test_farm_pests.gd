extends SceneTree
## Standalone pins: game/farm_pests.gd
## Run: godot --headless -s tests/test_farm_pests.gd
const Pests := preload("res://game/farm_pests.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const FarmWeather := preload("res://game/farm_weather.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Divergence guards: keys match the tables they read.
	var seasons_ok := true
	for s in SeasonClock.SEASONS:
		if not Pests.SEASON_RISK.has(s):
			seasons_ok = false
	check("pests season keys match season_clock", seasons_ok
		and Pests.SEASON_RISK.size() == SeasonClock.SEASONS.size())
	var weather_ok := true
	for w in FarmWeather.WEATHER_ORDER:
		if not Pests.WEATHER_MULT.has(w) or not Pests.KIND_WEIGHTS.has(w):
			weather_ok = false
		var total := 0
		for k in Pests.KIND_WEIGHTS[w]:
			total += int(Pests.KIND_WEIGHTS[w][k])
		if total != 100:
			weather_ok = false
	check("pests weather keys match farm_weather", weather_ok)
	# Risk ordering, hand-checked.
	check("pests summer rain night riskiest",
		Pests.risk("summer", "rain", "night") > Pests.risk("spring", "rain", "day")
		and Pests.risk("spring", "rain", "day") > Pests.risk("winter", "clear", "day"))
	check("pests risk clamped", Pests.risk("summer", "rain", "night") <= 0.95)
	# Positive control: incidence over seeded days, forced season
	# with that season's own weather bias.
	var spring := Pests.incidence(4242, "spring", 365)
	var summer := Pests.incidence(4242, "summer", 365)
	var winter := Pests.incidence(4242, "winter", 365)
	check("pests wet warm beats winter", spring > winter * 2.0 and summer > winter * 2.0,
		[spring, summer, winter])
	check("pests incidence sane", winter > 0.0 and summer < 0.5, [winter, summer])
	# Events actually fire, kinds valid, deterministic.
	var fired := {}
	for d in 365:
		var e := Pests.event_for(4242, 0, 30000 + d, "summer",
			FarmWeather.weather_for(4242, 30000 + d, "summer"))
		if not e.is_empty():
			fired[e.kind] = true
			if int(e.severity) < 1 or int(e.severity) > 3:
				fired["bad_severity"] = true
	check("pests events fire valid kinds", fired.size() >= 2
		and not fired.has("bad_severity"), fired.keys())
	var e1 := Pests.event_for_day(4242, 3, 31000)
	check("pests deterministic", e1 == Pests.event_for_day(4242, 3, 31000))
	# Remedy outcomes.
	var blight := {"kind": "blight", "severity": 2, "remedy": "prune"}
	check("pests right remedy clears",
		bool(Pests.remedy_outcome(blight, "prune").cleared))
	var wrong := Pests.remedy_outcome(blight, "water")
	check("pests wrong remedy knocks down", not bool(wrong.cleared)
		and int(wrong.severity) == 1)
	check("pests untreated severity climbs capped",
		Pests.severity_after(blight, 10) == 3
		and Pests.severity_after({}, 10) == 0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

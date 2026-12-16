extends SceneTree
## Standalone pins: game/farm_growth_weather.gd
## Run: godot --headless -s tests/test_farm_growth_weather.gd
const Growth := preload("res://game/farm_growth_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const FarmWeather := preload("res://game/farm_weather.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Divergence guard: season mult is the EFFECTS table, exactly.
	var exact := true
	for season in SeasonClock.SEASONS:
		if Growth.season_mult(season) != float(SeasonClock.EFFECTS[season].growth_mult):
			exact = false
	check("growth season mult matches EFFECTS", exact)
	check("growth weather mult matches farm_weather",
		Growth.weather_mult("rain") == float(FarmWeather.effects("rain", "day").growth_mult)
		and Growth.weather_mult("storm") == float(FarmWeather.effects("storm", "day").growth_mult))
	# Composed rates, hand-computed.
	check("growth spring rain day 1.875",
		absf(Growth.rate("spring", "rain", "day") - 1.875) < 0.0001)
	check("growth winter storm night 0.18",
		absf(Growth.rate("winter", "storm", "night") - 0.18) < 0.0001)
	check("growth summer clear day baseline 1.0",
		absf(Growth.rate("summer", "clear", "day") - 1.0) < 0.0001)
	check("growth unknown season neutral", Growth.season_mult("bogus") == 1.0)
	# Positive control: seeded spans actually shift by season.
	# Find a spring span and a winter span: seasons are 84 game
	# days, winter starts 252 game days after the spring anchor.
	var anchor_day := FarmWeather.day_index(SeasonClock.ANCHOR)
	var spring_mean := Growth.mean_rate(4242, anchor_day, 7)
	var winter_mean := Growth.mean_rate(4242, anchor_day + 252, 7)
	check("growth spring span outgrows winter span", spring_mean > winter_mean,
		[spring_mean, winter_mean])
	# Long span: mean rate sits between winter floor and spring peak.
	var year_mean := Growth.mean_rate(4242, anchor_day, 336)
	check("growth year mean sane", year_mean > 0.5 and year_mean < 1.6, year_mean)
	# Progress integration: a base_sec crop is ready after enough
	# real time at any rate, and not before planting.
	var planted := SeasonClock.ANCHOR
	check("growth progress zero at planting",
		Growth.progress(4242, planted, planted, 86400) == 0.0)
	check("growth ready after generous span",
		Growth.is_ready(4242, planted, planted + 30 * 86400, 86400))
	check("growth not ready instantly",
		not Growth.is_ready(4242, planted, planted + 60, 86400))
	# seconds_until_ready agrees with progress at the boundary.
	var eta := Growth.seconds_until_ready(4242, planted, planted, 86400)
	check("growth eta positive and lands ready", eta > 0
		and Growth.is_ready(4242, planted, planted + eta, 86400)
		and not Growth.is_ready(4242, planted, planted + eta - 3600, 86400), eta)
	check("growth eta zero when done",
		Growth.seconds_until_ready(4242, planted, planted + 30 * 86400, 86400) == 0)
	# Deterministic.
	check("growth deterministic", Growth.mean_rate(4242, anchor_day, 28)
		== Growth.mean_rate(4242, anchor_day, 28))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

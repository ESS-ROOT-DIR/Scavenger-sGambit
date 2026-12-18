extends SceneTree
## Weather fx pins (Micheal 2026-12-18): rain loop overlap
## 0.3s, thunder timed after flash, lite rain vs storm,
## heat lightning before tomorrow's storm, slower/shorter
## streaks, snow different sized squares clamped in clumps.
const Fx := preload("res://game/weather_fx.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	# Pure spec: lite vs storm, both slower/shorter than old
	# 16-22 vel / 0.75 streak sheet.
	var lite := Fx.rain_spec("rain", "spring")
	var storm := Fx.rain_spec("storm", "spring")
	check("lite rain sparse slow short quiet",
		lite.kind == "rain_lite" and lite.amount_ratio < 0.5
		and lite.vel_max < 16.0 and lite.streak < 0.75
		and lite.volume_db < 0.0, lite)
	check("storm denser faster longer than lite, still tamed",
		storm.amount_ratio == 1.0
		and storm.vel_min > lite.vel_min
		and storm.vel_max < 16.0 and storm.streak < 0.75
		and storm.streak > lite.streak, storm)
	check("clear and winter no rain sheet",
		not Fx.rain_spec("clear", "spring").emitting
		and not Fx.rain_spec("rain", "winter").emitting
		and not Fx.rain_spec("storm", "winter").emitting)
	# Snow squares: size range + clamped clump, amount by weather.
	var snow_clear := Fx.snow_spec("clear")
	var snow_storm := Fx.snow_spec("storm")
	check("snow different sized squares clamped clump",
		snow_clear.scale_min < 1.0 and snow_clear.scale_max > 2.0
		and snow_clear.clump_size > 0.0
		and snow_clear.clump_offset.length() > 0.0, snow_clear)
	check("snow amount follows weather",
		snow_storm.amount > Fx.snow_spec("rain").amount
		and Fx.snow_spec("rain").amount > snow_clear.amount)
	# Heat lightning truth table.
	check("heat lightning night before storm",
		Fx.heat_lightning("clear", "storm", "night")
		and Fx.heat_lightning("fog", "storm", "dusk"))
	check("heat lightning controls off",
		not Fx.heat_lightning("clear", "rain", "night")
		and not Fx.heat_lightning("storm", "storm", "night")
		and not Fx.heat_lightning("rain", "storm", "night")
		and not Fx.heat_lightning("clear", "storm", "day"))
	# Thunder timed: delay range, farther quieter.
	check("thunder delay range",
		is_equal_approx(Fx.thunder_delay(0.0), 0.4)
		and is_equal_approx(Fx.thunder_delay(1.0), 2.8))
	check("thunder farther quieter",
		Fx.thunder_volume_db(2.8) < Fx.thunder_volume_db(0.4))
	check("heat flashes lazier than storm",
		Fx.lightning_interval(true, 0.0)
		> Fx.lightning_interval(false, 0.0))
	# Loop overlap gains: equal power crossfade.
	var g0 := Fx.loop_gains(0.0)
	var g1 := Fx.loop_gains(1.0)
	var gm := Fx.loop_gains(0.5)
	check("loop overlap 0.3 crossfade gains",
		Fx.RAIN_LOOP_OVERLAP == 0.3
		and is_equal_approx(g0[0], 1.0) and is_equal_approx(g0[1], 0.0)
		and is_equal_approx(g1[0], 0.0) and is_equal_approx(g1[1], 1.0)
		and absf(gm[0] * gm[0] + gm[1] * gm[1] - 1.0) < 0.001)
	# Live farm wiring, spring day.
	var farm = load("res://game/farm.tscn").instantiate()
	farm.farm_day = FarmWeather.spring_start_day()
	farm.weather = "rain"
	farm.phase = "day"
	farm._build_sky(10.0)
	check("farm lite sheet live",
		farm._rain_fx.emitting
		and is_equal_approx(farm._rain_fx.amount_ratio, 0.35)
		and farm._rain_pm.initial_velocity_max < 16.0
		and farm._rain_quad.size.y < 0.75)
	farm.weather = "storm"
	farm._sky_fx(0.016)
	check("farm storm sheet live",
		is_equal_approx(farm._rain_fx.amount_ratio, 1.0)
		and farm._rain_pm.initial_velocity_min > 9.5
		and farm._rain_quad.size.y > 0.34)
	# Rain loop machine: shrink loop, watch overlap swap voices.
	farm._rain_loop_len = 1.0
	farm._rain_on = false
	farm._sky_fx(0.016) # starts voice A
	check("rain loop starts", farm._rain_on and not farm._rain_active_b)
	farm._sky_fx(0.7) # t=0.7, seam at 0.7: fade begins
	check("rain loop overlap begins 0.3 before end",
		farm._rain_fading, farm._rain_loop_t)
	farm._sky_fx(0.15) # mid-fade both voices audible
	check("rain loop midfade both voices",
		farm._rain_sfx.volume_db < farm._rain_base_db
		and farm._rain_sfx_b.volume_db < farm._rain_base_db
		and farm._rain_sfx_b.volume_db > farm._rain_base_db - 10.0,
		[farm._rain_sfx.volume_db, farm._rain_sfx_b.volume_db])
	farm._sky_fx(0.2) # fade completes, B active, t=overlap
	check("rain loop swapped voice after overlap",
		not farm._rain_fading and farm._rain_active_b
		and is_equal_approx(farm._rain_loop_t, 0.3))
	farm.weather = "clear"
	farm._sky_fx(0.016)
	check("rain loop stops clear", not farm._rain_on
		and not farm._rain_fx.emitting)
	# Storm strike: flash now, thunder scheduled after.
	farm.weather = "storm"
	farm.phase = "night"
	farm._lightning_next = 0.0
	farm._thunder_delay = -1.0
	farm._sky_fx(0.001)
	check("storm flash with thunder timed after",
		farm._lightning_flash > 0.9
		and farm._thunder_delay >= 0.4
		and farm._thunder_delay <= 2.8,
		[farm._lightning_flash, farm._thunder_delay])
	# Heat lightning: soft flash, no thunder scheduled.
	farm.weather = "clear"
	farm.weather_tomorrow = "storm"
	farm.phase = "night"
	farm._lightning_next = 0.0
	farm._thunder_delay = -1.0
	farm._lightning_flash = 0.0
	farm._sky_fx(0.001)
	check("heat flash soft silent",
		farm._lightning_flash > 0.2 and farm._lightning_flash < 0.5
		and farm._thunder_delay < 0.0,
		[farm._lightning_flash, farm._thunder_delay])
	farm.free()
	# Winter snow emitter live: clump pass + scale range.
	var wf = load("res://game/farm.tscn").instantiate()
	wf.farm_day = FarmWeather.spring_start_day() + 252
	wf.weather = "storm"
	wf._apply_season_visuals()
	check("winter snow clump squares live",
		wf._season_fx != null and wf._season_fx.amount == 1800
		and wf._season_fx.draw_pass_2 != null
		and wf._season_fx.process_material.scale_min < 1.0
		and wf._season_fx.process_material.scale_max > 2.0)
	wf.weather = "clear"
	wf._apply_season_visuals()
	check("winter clear snow drifts less",
		wf._season_fx.amount == 600)
	wf.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

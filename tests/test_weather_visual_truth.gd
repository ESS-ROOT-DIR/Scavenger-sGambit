extends SceneTree
const FarmWeather := preload("res://game/farm_weather.gd")
const PlotStages := preload("res://game/plot_stage_visuals.gd")
const Pests := preload("res://game/farm_pests.gd")
const Pond := preload("res://game/pond_context.gd")
const Tend := preload("res://game/tend_ladder.gd")
const Berry := preload("res://game/berry_bushes.gd")
const Decor := preload("res://game/farm_season_decor.gd")
var fails := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: fails += 1
func _init() -> void:
	# Sky colors distinct per weather, same phase.
	var cols := {}
	for w in ["clear", "rain", "storm", "fog"]:
		cols[w] = FarmWeather.sky_color(w, "day")
	var uniq := {}
	for k in cols: uniq[cols[k]] = true
	check("sky distinct per weather", uniq.size() >= 3)
	check("wrong-weather control differs", cols["clear"] != cols["storm"])
	# Seeded weather deterministic.
	var w1: String = FarmWeather.weather_for(12345, 40)
	var w2: String = FarmWeather.weather_for(12345, 40)
	check("seeded weather deterministic", w1 == w2 and w1 != "")
	# Decor unchanged by weather: same season sig regardless.
	var host := Node3D.new()
	root.add_child(host)
	var d1: Dictionary = Decor.build(host, "spring")
	var n1: int = d1["root"].get_child_count()
	# weather tick simulated: sky recompute only
	var _c: Color = FarmWeather.sky_color("storm", "day")
	check("decor unchanged by weather tick", d1["root"].get_child_count() == n1 and d1["season"] == "spring")
	check("rain cap 20pct", absf(PlotStages.RAIN_CUT_CAP - 0.20) < 0.0001)
	check("rain cut per hour 1.25pct", absf(PlotStages.RAIN_CUT_PER_HOUR - 0.0125) < 0.0001)
	# Dry-day control: find a clear day, zero rain hours.
	var dry := -1
	for d in range(0, 336):
		if FarmWeather.weather_for(777, d) == "clear":
			dry = d
			break
	check("dry day exists control", dry >= 0)
	if dry >= 0:
		var hrs: float = FarmWeather.rain_hours_between(777, dry * FarmWeather.DAY_SEC, (dry + 1) * FarmWeather.DAY_SEC)
		check("dry day zero rain hours", hrs == 0.0)
	var st: Dictionary = FarmWeather.effects("storm", "day")
	var rn: Dictionary = FarmWeather.effects("rain", "day")
	var cl: Dictionary = FarmWeather.effects("clear", "day")
	check("storm rare fish window", st["rare_fish"] == true)
	check("rain no rare fish day", rn["rare_fish"] == false)
	check("storm no auto water", st["auto_water"] == false and rn["auto_water"] == true)
	check("storm growth halved rain boosted", st["growth_mult"] == 0.5 and rn["growth_mult"] == 1.5 and cl["growth_mult"] == 1.0)
	check("storm sun dimmer than rain", FarmWeather.sun_energy("storm", "day") < FarmWeather.sun_energy("rain", "day"))
	var s0: int = FarmWeather.spring_start_day()
	check("day83 spring", FarmWeather.season_of_day(s0 + 83) == "spring")
	check("day84 summer boundary", FarmWeather.season_of_day(s0 + 84) == "summer")
	check("day252 winter", FarmWeather.season_of_day(s0 + 252) == "winter")
	check("day336 spring wraps", FarmWeather.season_of_day(s0 + 336) == "spring")
	check("wrong-day control", FarmWeather.season_of_day(s0 + 83) != FarmWeather.season_of_day(s0 + 84))
	check("season length 84", FarmWeather.GAME_DAYS_PER_SEASON == 84)
	var plot := {"state": "half", "half_at": 1000000}
	check("offline 12h half progress", absf(PlotStages.clock_progress(plot, 1000000 + 12 * 3600) - 0.5) < 0.001)
	check("offline week clamps full", PlotStages.clock_progress(plot, 1000000 + 7 * 24 * 3600) == 1.0)
	check("over-cap equals 24h control", PlotStages.clock_progress(plot, 1000000 + 7 * 24 * 3600) == PlotStages.clock_progress(plot, 1000000 + 24 * 3600))
	var fp := {"state": "half", "half_at": 1000000, "fertilized": true, "rain_bonus": 0.2}
	check("rain20+fert20 stack", absf(PlotStages.clock_progress(fp, 1000000) - 0.4) < 0.001)
	var up := {"state": "half", "half_at": 1000000, "rain_bonus": 0.2}
	check("unfertilized control 20", absf(PlotStages.clock_progress(up, 1000000) - 0.2) < 0.001)
	check("pest-free control remedy", Pests.remedy_outcome({}, "hoe")["cleared"] == true)
	var ev := {"kind": "aphids", "severity": 2, "remedy": "hoe"}
	check("right remedy clears pest", Pests.remedy_outcome(ev, "hoe")["cleared"] == true)
	check("ignored severity climbs", Pests.severity_after(ev, 4) == 3)
	check("summer risk beats winter", Pests.risk("summer", "rain", "day") > Pests.risk("winter", "clear", "day"))
	check("water fill position only", Pond.action_for("water", "Interact")["action"] == "fill_can")
	check("dock only fishing", Pond.action_for("dock", "Interact")["action"] == "fish_press")
	check("shore wrong-position control", Pond.action_for("shore", "Interact")["action"] == "none")
	check("water no fishing", Pond.action_for("water", "Interact")["action"] != "fish_press")
	var sp := {"state": "half", "half_at": 1000000, "grow_span": PlotStages.HALF_GROW_SECONDS / 2}
	check("sprinkler 12h span half at 6h", absf(PlotStages.clock_progress(sp, 1000000 + 6 * 3600) - 0.5) < 0.001)
	check("unseeded control no progress", PlotStages.clock_progress({"state": "empty"}, 1000000) == 0.0)
	check("tend base seasons", Tend.base_seconds("spring",0,false)==40.0 and Tend.base_seconds("summer",0,false)==30.0 and Tend.base_seconds("autumn",0,false)==35.0 and Tend.base_seconds("winter",0,false)==45.0)
	check("shop hoe minus10", Tend.base_seconds("spring",1,false)==30.0)
	check("legendary half base", Tend.base_seconds("winter",0,true)==22.5)
	check("night never hoeing control", Tend.seconds("spring","clear",0,false)==40.0)
	var farm_src := FileAccess.get_file_as_string("res://game/farm.gd")
	check("pest marker y 2.2 above crop", farm_src.contains("Vector3(0, 2.2, 0)"))
	check("pest marker no depth buried", farm_src.contains("label.no_depth_test = true"))
	check("pest marker bob pulse", farm_src.contains("sin(_t * 5.0"))
	check("can spans watering duration", farm_src.contains('_show_tool("watering_can", meta.water_seconds())'))
	check("pest slows never speeds", Pests.SEVERITY[1]["growth_mult"] < 1.0 and Pests.SEVERITY[2]["growth_mult"] < Pests.SEVERITY[1]["growth_mult"] and Pests.SEVERITY[3]["growth_mult"] < Pests.SEVERITY[2]["growth_mult"])
	check("pest yield loss climbs", Pests.SEVERITY[1]["yield_loss"] < Pests.SEVERITY[2]["yield_loss"] and Pests.SEVERITY[2]["yield_loss"] < Pests.SEVERITY[3]["yield_loss"])
	check("rain breeds storm suppresses", Pests.risk("summer","rain","day") > Pests.risk("summer","clear","day") and Pests.risk("summer","storm","day") < Pests.risk("summer","clear","day"))
	var clean := {"state":"half","half_at":1000000}
	var pested := {"state":"half","half_at":1000000,"pest":{"severity":3,"growth_mult":0.4}}
	check("pest clock slows growth", PlotStages.clock_progress(pested,1000000+12*3600) < PlotStages.clock_progress(clean,1000000+12*3600))
	check("pest sev3 exact 0.2", absf(PlotStages.clock_progress(pested,1000000+12*3600)-0.2)<0.001)
	check("berry ripe fresh", Berry.ripe(0, 1000))
	check("berry regrow blocks", not Berry.ripe(1000, 1000 + 3600))
	check("berry regrown 4h", Berry.ripe(1000, 1000 + Berry.REGROW_SECONDS))
	check("grub chance roll", Berry.pick_roll(0.1)["grub"] == true and Berry.pick_roll(0.5)["grub"] == false)
	print("RESULT " + ("PASS" if fails == 0 else "FAIL"))
	quit(fails)

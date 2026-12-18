extends RefCounted
## Seasonal farm visuals (Micheal): winter snow falling + snow
## cover tint, fall leaves orange, spring brownish grass
## gradually green by summer, summer lush. Cheap tints/particles.
## Sound hooks ready: rain/thunder/wind ids, mp3s later.

const SOUND_HOOKS := {"rain": "weather_rain_loop",
	"storm": "weather_thunder", "wind": "weather_wind_loop",
	"snow": "weather_snow_wind"}
const WeatherFx := preload("res://game/weather_fx.gd")

static func ground_tint(season: String, season_day: int) -> Color:
	var t := clampf(float(season_day) / 84.0, 0.0, 1.0)
	match season:
		"spring":
			# Brownish early, gradually green toward summer.
			return Color(0.72, 0.66, 0.45).lerp(Color(0.55, 0.85, 0.45), t)
		"summer":
			return Color(0.45, 0.95, 0.4)
		"autumn":
			return Color(0.9, 0.62, 0.32).lerp(Color(0.75, 0.5, 0.3), t)
		"winter":
			return Color(0.95, 0.97, 1.0)
	return Color.WHITE

static func particles_for(season: String, weather: String = "") -> Dictionary:
	match season:
		"winter":
			# Snow squares/clumps/amount live in weather_fx.
			return WeatherFx.snow_spec(weather)
		"autumn":
			return {"kind": "leaves", "amount": 260, "speed": 1.6,
				"color": Color(0.95, 0.55, 0.15, 0.9), "size": 0.14}
	return {"kind": "none", "amount": 0, "speed": 0.0,
		"color": Color.WHITE, "size": 0.0}

static func sound_id(weather: String, season: String) -> String:
	if weather == "storm":
		return SOUND_HOOKS["storm"]
	if weather == "rain":
		return SOUND_HOOKS["rain"]
	if season == "winter":
		return SOUND_HOOKS["snow"]
	return SOUND_HOOKS["wind"]

extends RefCounted
## Season accumulation (Micheal): snow stacks on random snow
## days builds cover, melts gradually; leaves accumulate fall
## sparse to everywhere brown; flowers none fall/winter, grow
## spring as grass greens; season overlap blend days.

const FarmWeather := preload("res://game/farm_weather.gd")
const Visuals := preload("res://game/farm_season_visuals.gd")

## Winter precipitation days (rain/storm in winter = snow days)
## stack +0.18 cover, dry days melt -0.03 gradually.
static func snow_cover(world_seed: int, winter_start_day: int, season_day: int) -> float:
	var cover := 0.0
	for d in clampi(season_day, 0, 83) + 1:
		var w := FarmWeather.weather_for(world_seed, winter_start_day + d)
		if w in ["rain", "storm"]:
			cover = minf(1.0, cover + 0.18)
		else:
			cover = maxf(0.0, cover - 0.03)
	return cover

static func leaf_cover(season: String, season_day: int) -> float:
	if season != "autumn":
		return 0.0
	var t := clampf(float(season_day) / 83.0, 0.0, 1.0)
	return 0.05 + 0.95 * t * t

static func leaf_tint(season_day: int) -> Color:
	var t := clampf(float(season_day) / 83.0, 0.0, 1.0)
	return Color(0.95, 0.55, 0.15).lerp(Color(0.45, 0.3, 0.18), t)

static func flower_density(season: String, season_day: int) -> float:
	match season:
		"spring":
			return clampf(float(season_day) / 83.0, 0.0, 1.0) * 0.8
		"summer":
			return 1.0
	return 0.0

## Overlap blend: last 7 days lerp toward next season tint.
static func blended_ground_tint(season: String, season_day: int) -> Color:
	var tint := Visuals.ground_tint(season, season_day)
	if season_day < 77:
		return tint
	var order := ["spring", "summer", "autumn", "winter"]
	var next_season: String = order[(order.find(season) + 1) % 4]
	var t := float(season_day - 76) / 7.0
	return tint.lerp(Visuals.ground_tint(next_season, 0), clampf(t, 0.0, 1.0))

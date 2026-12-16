extends RefCounted
## Tend ladder pure math (Micheal): base hoe by season, shop
## flat -10s, legendary -50% seasonal base, weather nudge after,
## night never affects hoeing. farm.gd tend_seconds mirrors this;
## schema wire: replace farm body with TendLadder.seconds(...).

const Growth := preload("res://game/farm_growth_weather.gd")
const TEND_BY_SEASON := {"spring": 40.0, "summer": 30.0,
	"autumn": 35.0, "winter": 45.0}

static func base_seconds(season: String, hoe_tier: int, epic: bool) -> float:
	var base := float(TEND_BY_SEASON.get(season, 40.0))
	if epic:
		base *= 0.5
	elif hoe_tier >= 1:
		base -= 10.0
	return base

static func seconds(season: String, weather: String, hoe_tier: int, epic: bool) -> float:
	var weather_mult := clampf(Growth.weather_mult(weather), 0.75, 1.5)
	return base_seconds(season, hoe_tier, epic) / weather_mult

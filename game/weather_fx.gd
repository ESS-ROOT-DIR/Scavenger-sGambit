extends RefCounted
## Weather fx spec (Micheal, 2026-12-18): rain loop overlaps
## itself by 0.3s instead of hard-looping, thunder is timed
## after the flash by distance, lite rain exists apart from
## the heckin storm, heat lightning signals tomorrow's storm,
## streaks fall slower and draw shorter, snow is different
## sized squares clamped together in clumps. Pure numbers;
## farm.gd owns the emitters and players.

## End of one rain loop overlaps start of next by this much.
const RAIN_LOOP_OVERLAP := 0.3
## Flash first, thunder after: near strike cracks fast,
## far one rolls in late and quieter.
const THUNDER_DELAY_MIN := 0.4
const THUNDER_DELAY_MAX := 2.8
const STORM_FLASH := 1.0
const HEAT_FLASH := 0.35 ## distant, silent, no thunder
const DOUBLE_STRIKE_CHANCE := 0.4
const DOUBLE_STRIKE_GAP := 0.14
const DOUBLE_STRIKE_STRENGTH := 0.55

## Rain streak spec by weather. Winter precipitation is snow,
## not rain streaks, so the sheet stays off there and the
## snow emitter carries it. Lite rain is sparse, slow, short,
## quiet; storm is the heckin one but still slower and
## shorter-drawn than the old 16-22 vel / 0.75 streak sheet.
static func rain_spec(weather: String, season: String) -> Dictionary:
	if season == "winter" or weather not in ["rain", "storm"]:
		return {"kind": "none", "emitting": false, "amount_ratio": 0.0,
			"vel_min": 0.0, "vel_max": 0.0, "streak": 0.0,
			"width": 0.0, "lifetime": 0.0, "alpha": 0.0,
			"volume_db": 0.0}
	if weather == "rain":
		return {"kind": "rain_lite", "emitting": true,
			"amount_ratio": 0.35, "vel_min": 6.5, "vel_max": 9.5,
			"streak": 0.30, "width": 0.035, "lifetime": 1.9,
			"alpha": 0.62, "volume_db": -7.0}
	return {"kind": "rain_storm", "emitting": true,
		"amount_ratio": 1.0, "vel_min": 10.0, "vel_max": 13.5,
		"streak": 0.42, "width": 0.042, "lifetime": 1.25,
		"alpha": 0.68, "volume_db": 0.0}

## Snow: different sized squares (scale range on one base
## quad) clamped to each other (a second smaller square stuck
## offset on every flake, drawn as pass 2 of the same
## particle). Amount follows the day's weather: a clear
## winter day drifts, a storm day dumps.
static func snow_spec(weather: String) -> Dictionary:
	var amount := 600
	if weather == "rain":
		amount = 1100
	elif weather == "storm":
		amount = 1800
	return {"kind": "snow", "amount": amount, "speed": 2.5,
		"color": Color(1, 1, 1, 0.95), "size": 0.12,
		"scale_min": 0.5, "scale_max": 2.2,
		"clump_size": 0.09, "clump_offset": Vector3(0.055, 0.045, 0.0),
		"clump_alpha": 0.7}

## Heat lightning: tomorrow is a storm, tonight is not yet.
## Dusk/night only, and never while it is already raining
## or storming today. Silent distant flashes, the signal.
static func heat_lightning(weather: String, tomorrow: String,
		phase: String) -> bool:
	return tomorrow == "storm" and weather in ["clear", "fog"] \
		and phase in ["dusk", "night"]

## Seconds between strikes. Heat flashes are lazier.
static func lightning_interval(heat: bool, roll: float) -> float:
	var r := clampf(roll, 0.0, 1.0)
	if heat:
		return lerpf(6.0, 14.0, r)
	return lerpf(3.0, 9.0, r)

## Thunder delay from a 0..1 roll; volume falls with delay,
## so a fast crack is loud and a late rumble is soft.
static func thunder_delay(roll: float) -> float:
	return lerpf(THUNDER_DELAY_MIN, THUNDER_DELAY_MAX,
		clampf(roll, 0.0, 1.0))

static func thunder_volume_db(delay: float) -> float:
	return -3.0 * clampf(delay - THUNDER_DELAY_MIN, 0.0,
		THUNDER_DELAY_MAX - THUNDER_DELAY_MIN)

## Equal-power crossfade gains for the rain loop overlap:
## [outgoing, incoming] at t 0..1 across RAIN_LOOP_OVERLAP.
static func loop_gains(t: float) -> Array:
	var x := clampf(t, 0.0, 1.0) * PI * 0.5
	return [cos(x), sin(x)]

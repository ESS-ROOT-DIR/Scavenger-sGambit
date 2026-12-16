extends RefCounted
## Crop pest/blight events: pure seeded logic, caller applies.
## Risk per plot per day from season x weather x phase. Season and
## weather names read season_clock / farm_weather tables; pins fail
## loudly if those tables rename anything this module keys on.
## No nodes, no save state: an event is data, the farm scene (call
## site is Claude's, in farm.gd) shows it, stores it on the plot,
## and applies remedy outcomes to plot state.

const SeasonClock := preload("res://game/season_clock.gd")
const FarmWeather := preload("res://game/farm_weather.gd")

## Base daily risk per plot. Wet warm seasons breed trouble;
## winter mostly kills it off. That asymmetry is the design.
const SEASON_RISK := {"spring": 0.10, "summer": 0.14, "autumn": 0.08, "winter": 0.02}
const WEATHER_MULT := {"clear": 1.0, "rain": 1.6, "fog": 1.4, "storm": 0.6}
const PHASE_MULT := {"dawn": 1.0, "day": 1.0, "dusk": 1.2, "night": 1.3}
const SALT := 5150

## Event kinds by favored weather: blight loves wet, aphids love
## warm clear, moles do not care. Weights per weather.
const KIND_WEIGHTS := {
	"clear": {"aphids": 60, "blight": 10, "moles": 30},
	"rain": {"aphids": 20, "blight": 65, "moles": 15},
	"fog": {"aphids": 25, "blight": 55, "moles": 20},
	"storm": {"aphids": 15, "blight": 35, "moles": 50},
}
const KINDS := ["aphids", "blight", "moles"]
## Untreated daily growth penalty and harvest yield loss by severity.
const SEVERITY := {
	1: {"growth_mult": 0.85, "yield_loss": 0.15},
	2: {"growth_mult": 0.65, "yield_loss": 0.35},
	3: {"growth_mult": 0.4, "yield_loss": 0.6},
}
## Right remedy clears, wrong remedy only knocks severity down one.
const REMEDIES := {
	"aphids": "water",
	"blight": "prune",
	"moles": "trap",
}

static func risk(season: String, weather: String, phase: String) -> float:
	return clampf(float(SEASON_RISK.get(season, 0.05))
		* float(WEATHER_MULT.get(weather, 1.0))
		* float(PHASE_MULT.get(phase, 1.0)), 0.0, 0.95)

static func _rng(world_seed: int, plot_id: int, day: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 2654435761 + plot_id * 40503 + day * 97 + SALT
	return rng

## Today's event for one plot, or {} for a clean day. Deterministic:
## same seed/plot/day/season/weather/phase, same answer, so the
## scene can re-derive instead of saving, or save the dict as-is.
static func event_for(world_seed: int, plot_id: int, day: int,
		season: String, weather: String, phase: String = "day") -> Dictionary:
	var rng := _rng(world_seed, plot_id, day)
	if rng.randf() >= risk(season, weather, phase):
		return {}
	var weights: Dictionary = KIND_WEIGHTS.get(weather, KIND_WEIGHTS.clear)
	var roll := rng.randi_range(0, 99)
	var kind := "aphids"
	var acc := 0
	for k in KINDS:
		acc += int(weights.get(k, 0))
		if roll < acc:
			kind = k
			break
	# Severity skews mild; wet weather pushes it up.
	var sev_roll := rng.randf()
	var severity := 1
	if sev_roll > 0.85 or (weather in ["rain", "fog"] and sev_roll > 0.7):
		severity = 3
	elif sev_roll > 0.5:
		severity = 2
	return {"kind": kind, "severity": severity, "plot_id": plot_id,
		"day": day, "remedy": REMEDIES[kind],
		"growth_mult": SEVERITY[severity].growth_mult,
		"yield_loss": SEVERITY[severity].yield_loss}

## Convenience: season/weather derived seeded from the day, same
## derivation the farm scene and growth module use.
static func event_for_day(world_seed: int, plot_id: int, day: int,
		phase: String = "day") -> Dictionary:
	return event_for(world_seed, plot_id, day, FarmWeather.season_of_day(day),
		FarmWeather.weather_for(world_seed, day), phase)

## Untreated, severity climbs one step every other day to the cap.
## Caller passes days since the event landed.
static func severity_after(event: Dictionary, days_untreated: int) -> int:
	if event.is_empty():
		return 0
	return mini(3, int(event.severity) + maxi(0, days_untreated) / 2)

## Remedy outcome as data. Right tool clears; wrong tool drops
## severity one (and clears at severity 1, brute force works,
## slowly). Caller applies to plot state and consumes the item.
static func remedy_outcome(event: Dictionary, remedy: String) -> Dictionary:
	if event.is_empty():
		return {"cleared": true, "severity": 0, "growth_mult": 1.0, "yield_loss": 0.0}
	var right := remedy == str(event.remedy)
	var sev := 0 if right else maxi(0, int(event.severity) - 1)
	return {"cleared": sev == 0, "severity": sev, "right_remedy": right,
		"growth_mult": 1.0 if sev == 0 else SEVERITY[sev].growth_mult,
		"yield_loss": 0.0 if sev == 0 else SEVERITY[sev].yield_loss}

## Incidence over a seeded span, forced season with that season's
## weather bias. Positive-control surface: wet/warm must beat winter.
static func incidence(world_seed: int, season: String, days: int,
		plots: int = 9) -> float:
	if days <= 0 or plots <= 0:
		return 0.0
	var hits := 0
	for d in days:
		var weather := FarmWeather.weather_for(world_seed, 30000 + d, season)
		for p in plots:
			if not event_for(world_seed, p, 30000 + d, season, weather).is_empty():
				hits += 1
	return float(hits) / float(days * plots)

extends RefCounted
## One pond fishing session: cast sweep, bite wait, hook window.
## Pure-ish state machine. No nodes, no clock, no meta. The caller
## (farm scene) owns bait, fish stock, embers, and saving; this
## session only reports what happened through result dictionaries:
##   event: none | cast | scared | bite | caught | lost | cancelled
##   bait_spent: every pressed cast eats a bait (Micheal
##   2026-12-20 06:35), good or bad. Walk away before
##   pressing: no cast, no bait.
##     Early taps, cancels before the bite, and walk-aways are free.
##   fish_id, quality, embers_gained, casts_since_koi: on resolution.
## Time is fed in by tick(delta_ms), so a seed plus the same inputs
## always reproduce the same session. Rules (species, weights, hook
## windows) come from fishing.gd; this file owns timing and pity.

const Fishing := preload("res://game/fishing.gd")
const Gear := preload("res://game/fishing_gear.gd")

## Pong speed shaping (Micheal 06:30): twig a hair
## faster than old 1200, better poles slow slightly.
const SWEEP_MS := 1050.0
const ROD_SWEEP_MS := {"twig": 1050.0, "reed": 1125.0,
	"ironwood": 1200.0, "heartwood": 1225.0, "epic": 1275.0}
static func sweep_ms_for(rod: String) -> float:
	return float(ROD_SWEEP_MS.get(rod, SWEEP_MS))
## Sexy fishing (Micheal 2026-12-16): long anticipatory bite
## wait, better rods shorten it; fish-on means hold to reel,
## bigger fish reel longer up to 30s, rod upgrades reel faster.
const BITE_MIN_MS := 5000.0
const BITE_MAX_MS := 30000.0
const ROD_WAIT_MULT := {"twig": 1.0, "reed": 0.7, "ironwood": 0.45}
const ROD_REEL_SPEED := {"twig": 1.0, "reed": 1.35, "ironwood": 1.8}
const REEL_BASE_SEC := [4.0, 11.0, 26.0] ## by fish rarity
const REEL_MAX_SEC := 30.0
## All fish pull harder (Micheal 2026-12-21 08:46):
## released shore loss per second by rarity, x1.5
## over the old 1.3 / 2.6 / 3.9 on the twig rod,
## shaping. Better rods work the drag: pull divides
## by sqrt(rod reel speed), net x1.5 twig, x1.29
## reed, x1.12 ironwood over old, harder on every
## rod. Struggle multiplies pull 2.3x and runs
## 650ms, down from 800: flat x1.5 at 800 made the
## best fish impossible even on reed, breaking the
## rod ladder law; shorter struggle keeps the flip.
const PULL_PER_SEC := [1.95, 3.9, 5.85]
const PITY_AFTER := 30 ## resolved casts without a koi stir the pond
const PITY_MULT := 3.0 ## koi weight multiplier while stirred

## Bait economy: cheap and everywhere, gates sessions not fun.
## Harvesting a plot digs up a worm; herbs craft crumb bait.
const BAIT_PER_HARVEST := 1
const HERBS_PER_BAIT_BATCH := 2
const BAIT_PER_BATCH := 3

var state := "idle" ## idle | sweeping | waiting | bite | reeling
## Ad fishing boost: 0.5 halves the max bite wait (30s to 15s).
var max_wait_mult := 1.0
## Fishing meal buff (Micheal 2026-12-20): small wait
## reducer, better fish. Caller sets from active meal.
var meal_wait_mult := 1.0
var meal_rare_mult := 1.0
var quality := ""
var phase := "day"
var fish_id := "" ## rolled at the bite; caller UI should not show it early
var rod_id := "twig" ## base gear changes nothing; see fishing_gear.gd
var bait_id := "worm"
var koi_tier := "" ## rolled on a caught koi, capped by rod
var casts_since_koi := 0 ## caller persists this between sessions

var _rng: RandomNumberGenerator
var _sweep_t_ms := 0.0
var _wait_left_ms := 0.0
var _bite_t_ms := 0.0
var reel_progress := 0.2 ## shore percent / 100, starts at 20
var shore_pct := 20.0 ## 100 = fish at shore caught, 0 = lost
var reel_seconds := 0.0 ## total hold time this fish needs
var tension := 0.0 ## 0..100, holding through a struggle spikes it
var struggling := false
var _holding := false
var _struggle_t_ms := 0.0
var _next_struggle_ms := 0.0
var _reel_elapsed_ms := 0.0

func _init(rng: RandomNumberGenerator, saved_casts_since_koi: int = 0) -> void:
	_rng = rng
	casts_since_koi = maxi(saved_casts_since_koi, 0)

static func harvest_bait() -> int:
	return BAIT_PER_HARVEST

## Returns {ok, herbs_spent, bait_gained}. Caller applies to meta.
static func craft_bait(herbs_available: int) -> Dictionary:
	if herbs_available < HERBS_PER_BAIT_BATCH:
		return {"ok": false, "herbs_spent": 0, "bait_gained": 0}
	return {"ok": true, "herbs_spent": HERBS_PER_BAIT_BATCH,
		"bait_gained": BAIT_PER_BATCH}

var rare_mult := 1.0
func pity_active() -> bool:
	return casts_since_koi >= PITY_AFTER

## Species roll delegates to fishing_gear.gd: base rod and worm bait
## reproduce Fishing.pick_fish exactly (pinned), bait and pity only
## scale weights.
func pick_fish() -> String:
	return Gear.pick_fish(_rng, phase, quality, bait_id,
		PITY_MULT if pity_active() else 1.0, rare_mult * meal_rare_mult)

## Begin the cast sweep. Bait is checked here, spent only on a bite.
func start_cast(cast_phase: String, bait_available: int,
		rod: String = "twig", bait_type: String = "worm") -> Dictionary:
	if state != "idle":
		return {"ok": false, "event": "none", "reason": "busy"}
	if bait_available <= 0:
		return {"ok": false, "event": "none", "reason": "no_bait"}
	if not Gear.rod_ok(rod) or not Gear.bait_ok(bait_type):
		return {"ok": false, "event": "none", "reason": "unknown_gear"}
	phase = cast_phase
	rod_id = rod
	bait_id = bait_type
	koi_tier = ""
	quality = ""
	fish_id = ""
	_sweep_t_ms = 0.0
	state = "sweeping"
	return {"ok": true, "event": "none", "state": state}

## Cast bar read (Micheal 2026-12-20 06:27): marker
## ping-pongs like pong, endless until pressed or
## walking away. 0.5 is center perfect, green. Yellow
## sides are good. Tap stops; distance from center is
## the timing error.
func sweep_fraction() -> float:
	var sweep := sweep_ms_for(rod_id)
	var cycle := fmod(_sweep_t_ms, sweep * 2.0)
	var f := cycle / sweep
	return f if f <= 1.0 else 2.0 - f

## Advance time. Returns an event dictionary when something resolves:
## sweep auto-lock, bite arrival, or hook window expiry.
func tick(delta_ms: float) -> Dictionary:
	var step := maxf(delta_ms, 0.0)
	match state:
		"sweeping":
			_sweep_t_ms += step # pong: never auto-locks
		"waiting":
			_wait_left_ms -= step
			if _wait_left_ms <= 0.0:
				fish_id = pick_fish()
				_bite_t_ms = 0.0
				state = "bite"
				return {"event": "bite", "state": state,
					"rarity": int(Fishing.FISH[fish_id]["rarity"]),
					"hook_window_ms": Gear.hook_window_ms(fish_id, rod_id),
					"pity_active": pity_active()}
		"bite":
			_bite_t_ms += step
			if _bite_t_ms > Gear.hook_window_ms(fish_id, rod_id):
				return _resolve(false)
		"reeling":
			return _tick_reel(step)
	return {"event": "none", "state": state}

## The Use button. Locks the sweep, scares fish on an early tap,
## hooks on a bite.
func press_use() -> Dictionary:
	match state:
		"sweeping":
			return _lock_cast()
		"waiting":
			state = "idle"
			return {"event": "scared", "state": state, "bait_spent": false,
				"casts_since_koi": casts_since_koi}
		"bite":
			if not Gear.hook_ok(fish_id, _bite_t_ms, rod_id):
				return _resolve(false)
			return _start_reel()
		"reeling":
			_holding = true
			return {"event": "reeling", "state": state,
				"reel_progress": reel_progress}
	return {"event": "none", "state": state}

## The Interact button / walk away. Free before the bite; once a fish
## is on, letting go costs the bait like a lost hook does.
func cancel() -> Dictionary:
	if state == "idle":
		return {"event": "none", "state": state}
	var bait_spent := state in ["bite", "reeling"]
	if bait_spent:
		_count_resolved_cast()
	state = "idle"
	return {"event": "cancelled", "state": state, "bait_spent": bait_spent,
		"casts_since_koi": casts_since_koi}

func _lock_cast() -> Dictionary:
	var error_ms := (sweep_fraction() - 0.5) * sweep_ms_for(rod_id)
	quality = Gear.quality_from_error(error_ms, rod_id)
	_wait_left_ms = _rng.randf_range(BITE_MIN_MS,
			maxf(BITE_MIN_MS, BITE_MAX_MS * max_wait_mult)) \
		* Gear.bite_wait_mult(bait_id) \
		* float(ROD_WAIT_MULT.get(rod_id, 1.0)) \
		* meal_wait_mult
	state = "waiting"
	return {"event": "cast", "state": state, "quality": quality,
		"bait_spent": true,
		"error_ms": error_ms, "pity_active": pity_active()}

## Perfect cast landing any fish pays 1 ember, only
## and always, separate from the koi table (Micheal
## 2026-12-20 07:01). Koi perfect double plus this 1.
## Lost fish pays nothing.
const PERFECT_CATCH_EMBER := 1
func _resolve(caught: bool) -> Dictionary:
	var embers := 0
	var perfect_ember := 0
	if caught and quality == "perfect":
		perfect_ember = PERFECT_CATCH_EMBER
		embers += perfect_ember
	if caught and fish_id == "ember_koi":
		koi_tier = Gear.roll_koi_tier(_rng, rod_id, quality == "perfect")
		embers += Gear.embers_for_tier(koi_tier, quality)
	_count_resolved_cast(caught)
	var result := {"event": "caught" if caught else "lost", "state": "idle",
		"fish_id": fish_id, "quality": quality, "bait_spent": true,
		"embers_gained": embers, "casts_since_koi": casts_since_koi,
		"rod_id": rod_id, "bait_id": bait_id, "koi_tier": koi_tier,
		"perfect_ember": perfect_ember}
	state = "idle"
	return result

## Pity counts resolved casts. Only a caught koi resets it; a lost
## koi keeps the pond stirred.
func _count_resolved_cast(caught: bool = false) -> void:
	if caught and fish_id == "ember_koi":
		casts_since_koi = 0
	else:
		casts_since_koi += 1

## Fish on: hold to reel. Bigger fish need longer holds, up to
## 30s; rod upgrades reel faster and ease tension.
func _start_reel() -> Dictionary:
	var rarity := clampi(int(Fishing.FISH[fish_id]["rarity"]), 0, 2)
	reel_seconds = minf(REEL_BASE_SEC[rarity]
		* _rng.randf_range(0.7, 1.5), REEL_MAX_SEC)
	shore_pct = 20.0
	reel_progress = 0.2
	tension = 0.0
	struggling = false
	_holding = false
	_struggle_t_ms = 0.0
	_next_struggle_ms = _rng.randf_range(2000.0, 4000.0)
	_reel_elapsed_ms = 0.0
	state = "reeling"
	return {"event": "fish_on", "state": state, "fish_id": fish_id,
		"rarity": rarity, "reel_seconds": reel_seconds,
		"bait_spent": false}

func set_holding(held: bool) -> void:
	_holding = held

func _tick_reel(step: float) -> Dictionary:
	_reel_elapsed_ms += step
	if _reel_elapsed_ms > reel_seconds * 2500.0:
		return _resolve(false) ## played too long, fish throws hook
	_struggle_t_ms += step
	if struggling and _struggle_t_ms >= 650.0:
		struggling = false
		_struggle_t_ms = 0.0
		_next_struggle_ms = _rng.randf_range(2000.0, 4000.0)
	elif not struggling and _struggle_t_ms >= _next_struggle_ms:
		struggling = true
		_struggle_t_ms = 0.0
	var speed := float(ROD_REEL_SPEED.get(rod_id, 1.0))
	# Best fish on the worst rod: line loads faster than it can
	# shed, so perfect play still snaps. Rod upgrades flip it.
	var rarity := clampi(int(Fishing.FISH[fish_id]["rarity"]), 0, 2)
	var struggle_load: float = [30.0, 80.0, 155.0][rarity]
	var calm_load: float = [4.0, 11.0, 23.0][rarity]
	var shed: float = [34.0, 24.0, 14.0][rarity] * speed
	# Give and take in real time: holding pulls the fish toward
	# shore, releasing (red line, must ease) lets it pull back.
	# Holding again stops the pull. 100 shore = caught, 0 = lost.
	if _holding:
		shore_pct += step / 1000.0 * speed * speed * 80.0 / reel_seconds
		tension += step / 1000.0 * (struggle_load if struggling
			else calm_load) / (speed * speed)
	else:
		var pull: float = PULL_PER_SEC[rarity] / sqrt(speed) \
			* (2.3 if struggling else 1.0)
		shore_pct -= step / 1000.0 * pull
		tension = maxf(tension - step / 1000.0 * shed, 0.0)
	shore_pct = clampf(shore_pct, 0.0, 100.0)
	reel_progress = shore_pct / 100.0
	if tension >= 100.0:
		return _resolve(false) ## line snaps
	if shore_pct >= 100.0:
		return _resolve(true)
	if shore_pct <= 0.0:
		return _resolve(false) ## fish pulled free
	return {"event": "reeling", "state": state,
		"reel_progress": reel_progress, "shore_pct": shore_pct,
		"tension": tension, "struggling": struggling,
		"break_risk": tension / 100.0}

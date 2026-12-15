extends RefCounted
## One pond fishing session: cast sweep, bite wait, hook window.
## Pure-ish state machine. No nodes, no clock, no meta. The caller
## (farm scene) owns bait, fish stock, embers, and saving; this
## session only reports what happened through result dictionaries:
##   event: none | cast | scared | bite | caught | lost | cancelled
##   bait_spent: true only when a real bite resolved, caught or lost.
##     Early taps, cancels before the bite, and walk-aways are free.
##   fish_id, quality, embers_gained, casts_since_koi: on resolution.
## Time is fed in by tick(delta_ms), so a seed plus the same inputs
## always reproduce the same session. Rules (species, weights, hook
## windows) come from fishing.gd; this file owns timing and pity.

const Fishing := preload("res://game/fishing.gd")

const SWEEP_MS := 1200.0 ## cast marker edge to edge; centre is perfect
const BITE_MIN_MS := 1500.0
const BITE_MAX_MS := 4500.0
const PITY_AFTER := 30 ## resolved casts without a koi stir the pond
const PITY_MULT := 3.0 ## koi weight multiplier while stirred
const EMBERS_KOI := 5 ## a koi pays embers; other fish are meal stock
const EMBERS_KOI_PERFECT := 10 ## perfect cast doubles the koi payout

## Bait economy: cheap and everywhere, gates sessions not fun.
## Harvesting a plot digs up a worm; herbs craft crumb bait.
const BAIT_PER_HARVEST := 1
const HERBS_PER_BAIT_BATCH := 2
const BAIT_PER_BATCH := 3

var state := "idle" ## idle | sweeping | waiting | bite
var quality := ""
var phase := "day"
var fish_id := "" ## rolled at the bite; caller UI should not show it early
var casts_since_koi := 0 ## caller persists this between sessions

var _rng: RandomNumberGenerator
var _sweep_t_ms := 0.0
var _wait_left_ms := 0.0
var _bite_t_ms := 0.0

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

func pity_active() -> bool:
	return casts_since_koi >= PITY_AFTER

## Same table and quality scaling as Fishing.pick_fish, plus the pity
## multiplier on koi weight. With pity inactive the roll sequence is
## identical to Fishing.pick_fish for the same seed (pinned in tests),
## so the two tables cannot drift apart silently.
func pick_fish() -> String:
	var ids: Array = []
	var weights: Array = []
	var total := 0.0
	for id in Fishing.ORDER:
		var rarity := int(Fishing.FISH[id]["rarity"])
		if not Fishing.bite_ok(id, phase):
			continue
		if quality == "miss" and rarity > 0:
			continue
		var w := float(Fishing.FISH[id]["pond_weight"])
		if quality == "perfect":
			w *= 1.0 + 0.5 * rarity
		if id == "ember_koi" and pity_active():
			w *= PITY_MULT
		ids.append(id)
		weights.append(w)
		total += w
	if ids.is_empty():
		return ""
	var roll := _rng.randf() * total
	for i in ids.size():
		roll -= float(weights[i])
		if roll < 0.0:
			return str(ids[i])
	return str(ids[ids.size() - 1])

## Begin the cast sweep. Bait is checked here, spent only on a bite.
func start_cast(cast_phase: String, bait_available: int) -> Dictionary:
	if state != "idle":
		return {"ok": false, "event": "none", "reason": "busy"}
	if bait_available <= 0:
		return {"ok": false, "event": "none", "reason": "no_bait"}
	phase = cast_phase
	quality = ""
	fish_id = ""
	_sweep_t_ms = 0.0
	state = "sweeping"
	return {"ok": true, "event": "none", "state": state}

## Advance time. Returns an event dictionary when something resolves:
## sweep auto-lock, bite arrival, or hook window expiry.
func tick(delta_ms: float) -> Dictionary:
	var step := maxf(delta_ms, 0.0)
	match state:
		"sweeping":
			_sweep_t_ms += step
			if _sweep_t_ms >= SWEEP_MS:
				return _lock_cast()
		"waiting":
			_wait_left_ms -= step
			if _wait_left_ms <= 0.0:
				fish_id = pick_fish()
				_bite_t_ms = 0.0
				state = "bite"
				return {"event": "bite", "state": state,
					"rarity": int(Fishing.FISH[fish_id]["rarity"]),
					"hook_window_ms": float(Fishing.FISH[fish_id]["hook_ms"]),
					"pity_active": pity_active()}
		"bite":
			_bite_t_ms += step
			if _bite_t_ms > float(Fishing.FISH[fish_id]["hook_ms"]):
				return _resolve(false)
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
			return _resolve(Fishing.hook_ok(fish_id, _bite_t_ms))
	return {"event": "none", "state": state}

## The Interact button / walk away. Free before the bite; once a fish
## is on, letting go costs the bait like a lost hook does.
func cancel() -> Dictionary:
	if state == "idle":
		return {"event": "none", "state": state}
	var bait_spent := state == "bite"
	if bait_spent:
		_count_resolved_cast()
	state = "idle"
	return {"event": "cancelled", "state": state, "bait_spent": bait_spent,
		"casts_since_koi": casts_since_koi}

func _lock_cast() -> Dictionary:
	var error_ms := _sweep_t_ms - SWEEP_MS * 0.5
	quality = Fishing.quality_from_error(error_ms)
	_wait_left_ms = _rng.randf_range(BITE_MIN_MS, BITE_MAX_MS)
	state = "waiting"
	return {"event": "cast", "state": state, "quality": quality,
		"error_ms": error_ms, "pity_active": pity_active()}

func _resolve(caught: bool) -> Dictionary:
	var embers := 0
	if caught and fish_id == "ember_koi":
		embers = EMBERS_KOI_PERFECT if quality == "perfect" else EMBERS_KOI
	_count_resolved_cast(caught)
	var result := {"event": "caught" if caught else "lost", "state": "idle",
		"fish_id": fish_id, "quality": quality, "bait_spent": true,
		"embers_gained": embers, "casts_since_koi": casts_since_koi}
	state = "idle"
	return result

## Pity counts resolved casts. Only a caught koi resets it; a lost
## koi keeps the pond stirred.
func _count_resolved_cast(caught: bool = false) -> void:
	if caught and fish_id == "ember_koi":
		casts_since_koi = 0
	else:
		casts_since_koi += 1

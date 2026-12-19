class_name RunConfig
extends RefCounted
## Immutable rules for a Scavenger's Gambit run: the act clock, phase
## bias, slope contract, and seed codes. All const, so nothing drifts
## at runtime. Content (classes, skills, relics) stays in data/*.tres.
##
## Slope contract: gradient magnitude (rise over run), the same
## numbers addons/heightmap owns. Walkable at or under WALK_GRADIENT,
## climbable at or under CLIMB_GRADIENT, blocked above. Nav and the
## controller read these, so they cannot disagree about the ground.

const WALK_GRADIENT := 0.45
const CLIMB_GRADIENT := 0.90
const FALL_DAMAGE_M := 8.0
const SHRINE_CHOICES := 3
const SEED_CODE_LENGTH := 6
## Match clock (Micheal 2026-12-18): 4 minutes 30 per act,
## Acts and Endless loops alike. Phase schedules scale to
## 270 s keeping each act's day/dusk/night proportions.
const ACT_SECONDS := 270.0
## Endgame mark (Micheal 2026-12-18): at 1 minute left the
## bat swarm starts and rivals begin to favor the center.
## Absolute seconds, so on the 4:30 clock it lands at 3:30.
const ENDGAME_SECONDS := 60.0
## Crockford base32: 32 characters, no I, L, O, or U, so a code read
## aloud or typed from a screenshot cannot be misread into another.
const SEED_ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"

## Utility multipliers the Brain applies per phase, plus sight range.
## Craft is pressure on the must-have craft policy, not a third score.
const PHASES := {
	"day": {"farm": 1.4, "craft": 1.3, "fight": 0.6, "sight": 1.00},
	"dusk": {"farm": 0.8, "craft": 1.0, "fight": 1.2, "sight": 0.85},
	"night": {"farm": 0.3, "craft": 0.6, "fight": 1.8, "sight": 0.70},
	"eclipse": {"farm": 0.0, "craft": 0.0, "fight": 2.5, "sight": 0.75},
}

## One clock per act: [phase, seconds] in order. The last phase holds.
## Biome names are design targets; ruin, wastes, and sanctum are not
## in procgen yet, so the scaffold maps them to shipped biomes and
## says so on the HUD instead of silently falling back.
const ACTS := [
	{"name": "Overgrown Meadow", "biome": "meadow", "scaffold_biome": "meadow",
		"schedule": [["day", 162.0], ["dusk", 54.0], ["night", 54.0]]},
	{"name": "Sunken Ruin", "biome": "ruin", "scaffold_biome": "forest",
		"schedule": [["day", 54.0], ["dusk", 135.0], ["night", 81.0]]},
	{"name": "Ash Wastes", "biome": "wastes", "scaffold_biome": "desert",
		"schedule": [["dusk", 54.0], ["night", 216.0]]},
	{"name": "Apex Sanctum", "biome": "sanctum", "scaffold_biome": "snow",
		"schedule": [["eclipse", 270.0]]},
	{"name": "Nemesis Arena", "biome": "sanctum", "scaffold_biome": "snow",
		"schedule": [["eclipse", 270.0]]},
]

## Phase name at `t` seconds into `act`. Negative t clamps to the
## first phase; past the schedule the last phase holds.
static func phase_at(act: int, t: float) -> String:
	var schedule: Array = ACTS[clampi(act, 0, ACTS.size() - 1)]["schedule"]
	var elapsed := 0.0
	for entry in schedule:
		elapsed += float(entry[1])
		if t < elapsed:
			return entry[0]
	return schedule[-1][0]

## Total scheduled seconds before the last phase holds forever.
static func act_length(act: int) -> float:
	var total := 0.0
	for entry in ACTS[clampi(act, 0, ACTS.size() - 1)]["schedule"]:
		total += float(entry[1])
	return total

## Seconds left on the act clock (negative once it runs out).
static func time_left(act: int, t: float) -> float:
	return act_length(act) - t

## True from the 1-minute-left mark on: bat swarm + rivals
## favoring the center both key off this one boundary.
static func endgame_active(act: int, t: float) -> bool:
	return time_left(act, t) <= ENDGAME_SECONDS

## Multiplier `key` for `phase`; 1.0 for an unknown phase or key.
static func mult(phase: String, key: String) -> float:
	return float(PHASES.get(phase, {}).get(key, 1.0))

## "walk", "climb" (needs can_climb), or "blocked", from gradient.
static func slope_class(gradient: float) -> String:
	if gradient <= WALK_GRADIENT:
		return "walk"
	if gradient <= CLIMB_GRADIENT:
		return "climb"
	return "blocked"

## Deterministic per-act seed from the run seed. Integer mixing only,
## no RNG stream, so the same code builds the same run everywhere.
static func derive_seed(run_seed: int, act: int) -> int:
	var h := run_seed * 374761393 + (act + 1) * 668265263
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return absi(h)

## Run seed as a shareable 6-character code.
static func seed_code(run_seed: int) -> String:
	var n := absi(run_seed)
	var out := ""
	for i in SEED_CODE_LENGTH:
		out = SEED_ALPHABET[n % 32] + out
		n /= 32
	return out

## Code back to a run seed, or -1 when the code is not a valid code.
## Case-insensitive; surrounding whitespace is ignored.
static func parse_seed_code(code: String) -> int:
	var clean := code.strip_edges().to_upper()
	if clean.length() != SEED_CODE_LENGTH:
		return -1
	var n := 0
	for i in clean.length():
		var idx := SEED_ALPHABET.find(clean[i])
		if idx < 0:
			return -1
		n = n * 32 + idx
	return n

## Player seed input, either name for the same seed: the
## 6-digit decimal the matches screen shows, or the
## shareable code pause/results show. -1 when neither.
static func parse_seed_input(text: String) -> int:
	var clean := text.strip_edges()
	if clean.is_valid_int():
		var n := int(clean)
		return n if n >= 100000 and n <= 999999 else -1
	var code := parse_seed_code(clean)
	return code if code >= 100000 and code <= 999999 else -1

extends RefCounted
## Act-to-biome rotation as data + pure helpers, consistent with
## biome_identity.gd. Which biome each act uses, seeded variation
## within act bands, endless continuation past act 4.
##
## Shipped truth today (pinned in tests/test_act_biomes.gd):
## run_config ACTS fixes act -> biome/scaffold/schedule, main
## build_act clamps act to 0..3, _complete_act ends the run at
## act >= 3. There is NO endless mode and NO seeded biome
## variation shipped; both below are design data for schema to
## wire, clearly separated from the shipped mapping.
##
## MISMATCHES / gaps flagged:
## 1. build_act(act + 1) from _advance_act would clamp back to
##    act 3 if ever called past the end; _complete_act guards it
##    by ending the run first. Endless wiring must lift both.
## 2. derive_seed(run_seed, act) already accepts any act index,
##    so endless seeds need no change; phase_at/act_length clamp
##    act to the table, so endless schedules must cycle bands.

const BiomeIdentity := preload("res://game/biome_identity.gd")
const RunConfig := preload("res://game/run_config.gd")

const ACT_COUNT := 4
## Shipped act table, copied from run_config ACTS and pinned
## against it. Index = act.
const SHIPPED := [
	{"name": "Overgrown Meadow", "biome": "meadow", "scaffold_biome": "meadow"},
	{"name": "Sunken Ruin", "biome": "ruin", "scaffold_biome": "forest"},
	{"name": "Ash Wastes", "biome": "wastes", "scaffold_biome": "desert"},
	{"name": "Apex Sanctum", "biome": "sanctum", "scaffold_biome": "snow"},
]

## Act bands for seeded variation + endless. Each band keeps its
## shipped biome as primary; variants are the scaffold neighbour
## so a varied run still reads as that act. Act 1 never varies:
## it is the teaching act. Weights favour primary 3:1.
const BANDS := [
	{"primary": "meadow", "variants": {"meadow": 1.0}},
	{"primary": "ruin", "variants": {"ruin": 3.0, "forest": 1.0}},
	{"primary": "wastes", "variants": {"wastes": 3.0, "desert": 1.0}},
	{"primary": "sanctum", "variants": {"sanctum": 3.0, "snow": 1.0}},
]
## Endless escalation per completed 4-act loop, as data for the
## wiring lane: rival hp/damage scale, act clock shrink.
const ENDLESS_LOOP := {"hp_mult": 1.25, "damage_mult": 1.15,
	"clock_mult": 0.92, "shard_bonus": 5}

## Shipped mapping, exact: act clamps 0..3 like build_act.
static func shipped_act(act: int) -> Dictionary:
	var idx := clampi(act, 0, ACT_COUNT - 1)
	var row: Dictionary = SHIPPED[idx].duplicate()
	row["act"] = idx
	row["schedule"] = RunConfig.ACTS[idx]["schedule"]
	row["is_final"] = idx == ACT_COUNT - 1
	return row

static func band_of(act: int) -> int:
	return absi(act) % ACT_COUNT

static func loop_of(act: int) -> int:
	return maxi(act, 0) / ACT_COUNT

## Seeded biome for an act within its band. Deterministic from
## (run_seed, act) via RunConfig.derive_seed, no RNG stream.
## Act 0 always meadow. Previous biome avoided when the band
## offers an alternative, so endless never repeats back to back
## across a loop seam either (band primaries already differ).
static func biome_for(run_seed: int, act: int,
		previous: String = "") -> String:
	var band: Dictionary = BANDS[band_of(act)]
	var variants: Dictionary = band["variants"]
	if variants.size() == 1:
		return band["primary"]
	var total := 0.0
	for biome in variants:
		if biome != previous:
			total += float(variants[biome])
	if total <= 0.0:
		return band["primary"]
	var rng := RandomNumberGenerator.new()
	rng.seed = RunConfig.derive_seed(run_seed, act) ^ 0xB10E
	var roll := rng.randf() * total
	for biome in variants:
		if biome == previous:
			continue
		roll -= float(variants[biome])
		if roll <= 0.0:
			return biome
	return band["primary"]

## Full act descriptor. endless=false reproduces shipped mapping
## exactly (clamp, final act ends run). endless=true cycles bands
## forever with seeded biome variation and loop escalation.
static func act_info(run_seed: int, act: int,
		endless: bool = false, previous: String = "") -> Dictionary:
	if not endless:
		return shipped_act(act)
	var band := band_of(act)
	var loop := loop_of(act)
	var biome := biome_for(run_seed, act, previous)
	return {"act": act, "band": band, "loop": loop,
		"name": SHIPPED[band]["name"] + (" +" + str(loop) if loop > 0 else ""),
		"biome": biome,
		"scaffold_biome": BiomeIdentity.resolve(biome),
		"schedule": RunConfig.ACTS[band]["schedule"],
		"is_final": false,
		"hp_mult": pow(ENDLESS_LOOP["hp_mult"], loop),
		"damage_mult": pow(ENDLESS_LOOP["damage_mult"], loop),
		"clock_mult": pow(ENDLESS_LOOP["clock_mult"], loop),
		"shard_bonus": ENDLESS_LOOP["shard_bonus"] * loop}

## Biome sequence for a run: count acts from act 0.
static func rotation(run_seed: int, count: int,
		endless: bool = false) -> Array:
	var out: Array = []
	var previous := ""
	for act in maxi(count, 0):
		var info := act_info(run_seed, act, endless, previous)
		out.append(info["biome"])
		previous = info["biome"]
	return out

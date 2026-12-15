extends RefCounted
## Biome surface/texture mapping as data + pure helpers, consistent
## with game/biome_identity.gd. Ground, structure, scatter, node,
## and shrine texture kinds per biome including ruin/wastes/sanctum,
## plus phase/weather surface modifiers (wet/snow/ash) as data.
##
## Shipped-biome values are copied from their current sources and
## pinned in tests/test_biome_surfaces.gd:
##   GROUND_KIND       main.gd _ground_material (terrain material)
##   ZONE_GROUND_KIND  platform.gd _ground_kind (zone tint quads)
##   STRUCTURE_MIX     platform.gd _surface (primary + 1-in-3 third)
##   STRUCTURE_SURFACE platform.gd BIOMES.surface field
##   SCATTER           platform.gd _scatter variant table
##   NODE_KINDS        main.gd _make_node / _spires / shrine
##   ROUGHNESS         textures.gd ROUGHNESS (via helper, not copied)
##
## KNOWN MISMATCHES in shipped sources, flagged not papered over:
## 1. forest ground: main terrain uses "dirt", platform zone quads
##    use "grass". Both recorded; schema picks one when wiring.
## 2. meadow structure: BIOMES.surface says "brick" but _surface
##    never returns it (cobble third, else stone). The field is
##    dead for every shipped biome because _surface matches all
##    four explicitly; it only fires for unknown biomes, which
##    return "brick" before reaching it. So surface field is
##    fully dead today. New biomes below give it real meaning
##    only if schema extends _surface to read STRUCTURE_MIX.

const BiomeIdentity := preload("res://game/biome_identity.gd")

## Terrain material kind (main.gd _ground_material). New biomes
## match biome_identity GROUND_KIND.
const GROUND_KIND := {"meadow": "grass", "forest": "dirt",
	"desert": "sand", "snow": "snow",
	"ruin": "cobble", "wastes": "sand", "sanctum": "snow"}
## Zone tint quad kind (platform.gd _ground_kind). Forest differs
## from GROUND_KIND, see mismatch 1. New biomes align with ground.
const ZONE_GROUND_KIND := {"meadow": "grass", "forest": "grass",
	"desert": "sand", "snow": "snow",
	"ruin": "cobble", "wastes": "sand", "sanctum": "snow"}
## Ground texture scale: main.gd uses 0.32 for every biome today.
const GROUND_SCALE := 0.32

## Structure surface mix (platform.gd _surface): primary kind, and
## "third" kind for pieces where piece_hash % 3 == 0. New biomes:
## ruin mossy cobble over stone, wastes ash brick over stone,
## sanctum pale block over stone.
const STRUCTURE_MIX := {
	"forest": {"primary": "plank", "third": "bark"},
	"desert": {"primary": "brick", "third": "stone"},
	"snow": {"primary": "block", "third": "stone"},
	"meadow": {"primary": "stone", "third": "cobble"},
	"ruin": {"primary": "cobble", "third": "stone"},
	"wastes": {"primary": "brick", "third": "stone"},
	"sanctum": {"primary": "block", "third": "cobble"},
}
## BIOMES.surface field values (dead today, mismatch 2). New biome
## values match biome_identity PLATFORM rows.
const STRUCTURE_SURFACE := {"forest": "plank", "desert": "brick",
	"snow": "block", "meadow": "brick",
	"ruin": "cobble", "wastes": "brick", "sanctum": "block"}

## Scatter variant table (platform.gd _scatter): variant = hash % 4.
## "v0" is variant 0, "v1" variant 1 where distinct, "rest" others.
## Shape is ball/cone/flower as built today. New biomes follow
## their scaffold pattern with identity kinds.
const SCATTER := {
	"forest": {"v0": ["ball", "stone"], "rest": ["cone", "leaf"]},
	"desert": {"v0": ["cone", "thatch"], "rest": ["ball", "stone"]},
	"snow": {"v0": ["ball", "stone"], "rest": ["ball", "snow"]},
	"meadow": {"v0": ["flower", "leaf"], "v1": ["ball", "cobble"],
		"rest": ["cone", "grass"]},
	"ruin": {"v0": ["ball", "cobble"], "rest": ["cone", "leaf"]},
	"wastes": {"v0": ["cone", "thatch"], "rest": ["ball", "stone"]},
	"sanctum": {"v0": ["ball", "cobble"], "rest": ["ball", "snow"]},
}

## Resource node + landmark kinds (main.gd, same every biome today;
## tint carries identity, kind is fixed). Snow cap only where
## biome_identity CHARACTER snow_cap is true.
const NODE_KINDS := {"trunk": "bark", "canopy": "leaf", "rock": "stone",
	"iron_fleck": "metal", "herb": "leaf", "spire": "stone",
	"snow_cap": "snow", "shrine_altar": "cobble", "shrine_gem": "metal",
	"shrine_stone": "stone"}

## Phase/weather surface modifiers as data. Weather names match
## farm_weather WEATHER_ORDER (clear/rain/fog/storm); surface states
## wet/snow/ash layer on top per biome. Modifiers are multipliers
## and tint shifts a wiring lane applies to material duplicates:
## roughness_mult scales textures ROUGHNESS, darken multiplies
## albedo, fog_add adds to phase fog density.
const WEATHER_MOD := {
	"clear": {"state": "dry", "roughness_mult": 1.0, "darken": 1.0, "fog_add": 0.0},
	"rain": {"state": "wet", "roughness_mult": 0.55, "darken": 0.82, "fog_add": 0.002},
	"fog": {"state": "damp", "roughness_mult": 0.85, "darken": 0.94, "fog_add": 0.006},
	"storm": {"state": "wet", "roughness_mult": 0.45, "darken": 0.75, "fog_add": 0.004},
}
## Per-biome surface state override: what precipitation becomes on
## that ground. Snow biomes accumulate, wastes turns rain to ash
## slurry, ruin stays wet stone. clear/fog never override.
const BIOME_WEATHER_STATE := {
	"meadow": {"rain": "wet", "storm": "wet"},
	"forest": {"rain": "wet", "storm": "wet"},
	"desert": {"rain": "wet", "storm": "ash"},
	"snow": {"rain": "snow", "storm": "snow"},
	"ruin": {"rain": "wet", "storm": "wet"},
	"wastes": {"rain": "ash", "storm": "ash"},
	"sanctum": {"rain": "snow", "storm": "snow"},
}
const STATE_MOD := {
	"dry": {"roughness_mult": 1.0, "darken": 1.0, "tint": Color(1, 1, 1)},
	"damp": {"roughness_mult": 0.85, "darken": 0.94, "tint": Color(0.96, 0.98, 1.0)},
	"wet": {"roughness_mult": 0.55, "darken": 0.82, "tint": Color(0.9, 0.95, 1.05)},
	"snow": {"roughness_mult": 0.9, "darken": 1.12, "tint": Color(0.95, 0.98, 1.08)},
	"ash": {"roughness_mult": 1.0, "darken": 0.7, "tint": Color(0.85, 0.8, 0.78)},
}
## Phase surface character: night dew, eclipse ash fall. Multiplies
## with weather state; day/dusk neutral.
const PHASE_MOD := {
	"day": {"roughness_mult": 1.0, "darken": 1.0},
	"dusk": {"roughness_mult": 0.95, "darken": 0.98},
	"night": {"roughness_mult": 0.8, "darken": 0.95},
	"eclipse": {"roughness_mult": 1.0, "darken": 0.88},
}

static func ground_kind(biome: String) -> String:
	return GROUND_KIND.get(biome, "ground")

static func zone_ground_kind(biome: String) -> String:
	return ZONE_GROUND_KIND.get(biome, "ground")

## Structure kind for a piece hash, mirroring platform _surface:
## third kind when hash % 3 == 0, else primary. Unknown biome
## returns "brick", exactly as platform does today.
static func structure_kind(biome: String, piece_hash: int) -> String:
	if not STRUCTURE_MIX.has(biome):
		return "brick"
	var mix: Dictionary = STRUCTURE_MIX[biome]
	return mix["third"] if piece_hash % 3 == 0 else mix["primary"]

## Scatter [shape, kind] for a variant roll (hash % 4), mirroring
## platform _scatter. Unknown biome falls back to meadow, as
## platform does.
static func scatter_entry(biome: String, variant: int) -> Array:
	var row: Dictionary = SCATTER.get(biome, SCATTER["meadow"])
	var v := absi(variant) % 4
	if v == 0:
		return row["v0"]
	if v == 1 and row.has("v1"):
		return row["v1"]
	return row["rest"]

## Every texture kind a biome can request, for warm_async lists.
## Sorted, deduplicated. Positive control: kinds all exist in
## textures KINDS (pinned in tests).
static func kinds_for(biome: String) -> Array:
	var seen := {}
	seen[ground_kind(biome)] = true
	seen[zone_ground_kind(biome)] = true
	var mix: Dictionary = STRUCTURE_MIX.get(biome, STRUCTURE_MIX["meadow"])
	seen[mix["primary"]] = true
	seen[mix["third"]] = true
	var row: Dictionary = SCATTER.get(biome, SCATTER["meadow"])
	for key in row:
		seen[row[key][1]] = true
	for key in NODE_KINDS:
		if key == "snow_cap" and not BiomeIdentity.character(biome)["snow_cap"]:
			continue
		seen[NODE_KINDS[key]] = true
	var out := seen.keys()
	out.sort()
	return out

## Combined surface modifier for biome + weather + phase.
## Returns state name plus multiplied roughness/darken and fog_add.
static func surface_mod(biome: String, weather: String,
		phase: String = "day") -> Dictionary:
	var w: Dictionary = WEATHER_MOD.get(weather, WEATHER_MOD["clear"])
	var state: String = BIOME_WEATHER_STATE.get(biome, {}).get(weather, w["state"])
	var s: Dictionary = STATE_MOD[state]
	var p: Dictionary = PHASE_MOD.get(phase, PHASE_MOD["day"])
	return {"state": state,
		"roughness_mult": s["roughness_mult"] * p["roughness_mult"],
		"darken": s["darken"] * p["darken"],
		"tint": s["tint"], "fog_add": w["fog_add"]}

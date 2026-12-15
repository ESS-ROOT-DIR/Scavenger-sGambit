extends RefCounted
## Biome identity as data + pure helpers, outside main.gd so acts
## 2-4 (ruin/wastes/sanctum) can wire without a main.gd collision.
##
## Consistency contract: meadow/forest/desert/snow values below are
## copied exactly from where they already live today:
##   TINTS            <- game/main.gd BIOME_TINTS
##   STRUCTURE_WEIGHTS<- addons/procgen/platform.gd BIOMES.structures
##   PLATFORM         <- platform.gd BIOMES ground/stone_color/surface/foes
##   HEIGHTMAP        <- addons/heightmap/heightmap.gd BIOMES
##   GROUND_KIND      <- main.gd _ground_material
##   PATH_COLOR       <- main.gd build_act path_color
## tests/test_biome_identity.gd pins every copied value against its
## source, so a divergent edit on either side fails loudly.
## ruin/wastes/sanctum rows are new design data; until schema wires
## them, resolve() maps them to their scaffold biome.

const ACT_BIOMES := ["meadow", "ruin", "wastes", "sanctum"]
const SCAFFOLD := {"meadow": "meadow", "ruin": "forest",
	"wastes": "desert", "sanctum": "snow"}
## Structure kinds that need map context (main.gd STRUCTURE_EXCLUDE).
const STRUCTURE_EXCLUDE := ["bridge", "stairs", "dock", "aqueduct"]
const BIG_KINDS := ["fort", "arena", "keep"]

const TINTS := {
	"meadow": {"canopy": Color(0.3, 0.58, 0.34), "trunk": Color(0.55, 0.4, 0.28),
		"rock": Color(0.62, 0.62, 0.68), "herb": Color(0.45, 0.85, 0.45),
		"spire": Color(0.55, 0.54, 0.6)},
	"forest": {"canopy": Color(0.16, 0.38, 0.22), "trunk": Color(0.4, 0.28, 0.18),
		"rock": Color(0.5, 0.52, 0.46), "herb": Color(0.3, 0.7, 0.4),
		"spire": Color(0.45, 0.48, 0.44)},
	"desert": {"canopy": Color(0.62, 0.5, 0.3), "trunk": Color(0.6, 0.45, 0.3),
		"rock": Color(0.78, 0.6, 0.38), "herb": Color(0.55, 0.65, 0.35),
		"spire": Color(0.8, 0.62, 0.4)},
	"snow": {"canopy": Color(0.25, 0.45, 0.42), "trunk": Color(0.45, 0.35, 0.28),
		"rock": Color(0.62, 0.7, 0.8), "herb": Color(0.6, 0.85, 0.75),
		"spire": Color(0.75, 0.82, 0.92)},
	"ruin": {"canopy": Color(0.35, 0.45, 0.3), "trunk": Color(0.42, 0.36, 0.3),
		"rock": Color(0.55, 0.55, 0.5), "herb": Color(0.5, 0.75, 0.45),
		"spire": Color(0.5, 0.5, 0.48)},
	"wastes": {"canopy": Color(0.45, 0.38, 0.3), "trunk": Color(0.35, 0.28, 0.22),
		"rock": Color(0.5, 0.42, 0.38), "herb": Color(0.6, 0.55, 0.35),
		"spire": Color(0.42, 0.36, 0.34)},
	"sanctum": {"canopy": Color(0.55, 0.65, 0.8), "trunk": Color(0.6, 0.58, 0.65),
		"rock": Color(0.8, 0.82, 0.9), "herb": Color(0.75, 0.9, 0.95),
		"spire": Color(0.85, 0.88, 0.98)},
}

const STRUCTURE_WEIGHTS := {
	"forest": {"bridge": 1.0, "stairs": 1.0, "mine": 0.5, "windmill": 0.5, "observatory": 0.5, "tower": 2.0, "ruin": 2.0, "pillars": 1.0, "ring": 1.0, "hut": 3.0, "camp": 2.0, "watchtower": 2.0, "gate": 1.0, "shrine": 1.0, "fort": 0.5, "barn": 1.0, "market": 1.0, "temple": 0.5, "lighthouse": 0.5, "keep": 0.5, "arena": 0.5, "graveyard": 1.0, "treehouse": 1.5, "forge": 0.5, "dock": 1.0, "silo": 0.5, "chapel": 1.0},
	"desert": {"bridge": 1.0, "stairs": 1.0, "treehouse": 0.5, "graveyard": 0.5, "tower": 1.0, "ruin": 3.0, "pillars": 2.0, "ring": 1.0, "hut": 1.0, "camp": 2.0, "watchtower": 1.0, "gate": 2.0, "shrine": 2.0, "fort": 1.5, "temple": 1.5, "arena": 1.0, "market": 1.0, "keep": 1.0, "barn": 0.5, "lighthouse": 0.5, "forge": 1.0, "mine": 1.0, "observatory": 0.5, "windmill": 0.5, "pyramid": 1.5, "aqueduct": 1.0},
	"snow": {"bridge": 1.0, "stairs": 1.0, "windmill": 0.5, "forge": 0.5, "treehouse": 0.5, "tower": 2.0, "ruin": 1.0, "pillars": 2.0, "ring": 1.0, "hut": 2.0, "camp": 1.0, "watchtower": 2.0, "gate": 1.0, "shrine": 2.0, "fort": 0.5, "keep": 1.0, "lighthouse": 1.0, "temple": 1.0, "barn": 1.0, "arena": 0.5, "market": 0.5, "graveyard": 1.0, "mine": 1.0, "observatory": 1.0, "igloo": 1.5, "chapel": 0.5},
	"meadow": {"bridge": 1.0, "stairs": 1.0, "mine": 0.5, "observatory": 0.5, "tower": 1.0, "ruin": 1.0, "pillars": 1.0, "ring": 2.0, "hut": 3.0, "camp": 3.0, "watchtower": 1.0, "gate": 1.0, "shrine": 1.0, "fort": 1.0, "barn": 2.0, "market": 2.0, "arena": 1.0, "temple": 0.5, "keep": 0.5, "lighthouse": 0.5, "windmill": 1.5, "forge": 1.0, "treehouse": 0.5, "graveyard": 0.5, "dock": 1.0, "silo": 1.5, "chapel": 0.5, "aqueduct": 0.5},
	# New act biomes. Signature kinds carry the identity: ruin is
	# broken sacred stone, wastes is ash and burial, sanctum is
	# pale temple height. Context kinds stay listed (platform
	# parity) and are rerolled by pick_structure like today.
	"ruin": {"ruin": 3.0, "pillars": 2.5, "temple": 2.0, "graveyard": 2.0,
		"chapel": 1.5, "ring": 1.5, "shrine": 1.5, "tower": 1.0,
		"gate": 1.0, "camp": 0.5, "hut": 0.5, "mine": 0.5, "forge": 0.5,
		"bridge": 0.5, "stairs": 0.5, "aqueduct": 0.5},
	"wastes": {"ruin": 2.5, "graveyard": 2.5, "pyramid": 2.0, "forge": 1.5,
		"pillars": 1.5, "shrine": 1.5, "camp": 1.0, "mine": 1.0,
		"tower": 0.5, "gate": 0.5, "arena": 0.5, "hut": 0.5,
		"bridge": 0.5, "stairs": 0.5},
	"sanctum": {"temple": 3.0, "shrine": 2.5, "pillars": 2.5,
		"observatory": 2.0, "chapel": 2.0, "ring": 1.5, "tower": 1.5,
		"gate": 1.0, "keep": 0.5, "igloo": 0.5, "camp": 0.5,
		"bridge": 0.5, "stairs": 0.5},
}

## Platform BIOMES rows (ground/stone_color/surface/foes). Existing
## four copied; new three follow their scaffold's foe list with
## identity shifts, ready to paste into platform.gd BIOMES.
const PLATFORM := {
	"forest": {"ground": Color(0.25, 0.45, 0.25), "stone_color": Color(0.55, 0.44, 0.31), "surface": "plank", "foes": ["grunt", "climber", "beast", "bat", "mage"]},
	"desert": {"ground": Color(0.76, 0.62, 0.4), "stone_color": Color(0.78, 0.6, 0.38), "surface": "brick", "foes": ["archer", "turret", "bomber", "shield"]},
	"snow": {"ground": Color(0.9, 0.92, 0.95), "stone_color": Color(0.62, 0.7, 0.8), "surface": "block", "foes": ["grunt", "archer", "beast", "shield", "healer"]},
	"meadow": {"ground": Color(0.36, 0.56, 0.27), "stone_color": Color(0.66, 0.64, 0.56), "surface": "brick", "foes": ["critter", "grunt", "healer", "mage", "bat"]},
	"ruin": {"ground": Color(0.32, 0.42, 0.3), "stone_color": Color(0.52, 0.52, 0.48), "surface": "cobble", "foes": ["grunt", "climber", "beast", "bat", "mage"]},
	"wastes": {"ground": Color(0.55, 0.46, 0.38), "stone_color": Color(0.48, 0.4, 0.36), "surface": "brick", "foes": ["archer", "turret", "bomber", "shield"]},
	"sanctum": {"ground": Color(0.82, 0.86, 0.94), "stone_color": Color(0.78, 0.8, 0.88), "surface": "block", "foes": ["grunt", "archer", "beast", "shield", "healer"]},
}

## Heightmap BIOMES rows. Existing four copied; new three start
## from their scaffold shaping with identity nudges (ruin sunken
## and valley-carved, wastes ridged ash, sanctum steep and pale).
const HEIGHTMAP := {
	"meadow": {"amp": 1.7, "wave": 42.0, "octaves": 4, "ridge": 0.15, "valley": 0.15, "warp": 4.0, "steep": 1.0, "tint": Color(0.42, 0.62, 0.34)},
	"forest": {"amp": 2.4, "wave": 36.0, "octaves": 4, "ridge": 0.35, "valley": 0.30, "warp": 6.0, "steep": 1.1, "tint": Color(0.30, 0.48, 0.28)},
	"desert": {"amp": 3.0, "wave": 46.0, "octaves": 3, "ridge": 0.45, "valley": 0.20, "warp": 8.0, "steep": 1.15, "tint": Color(0.82, 0.68, 0.42)},
	"snow": {"amp": 2.0, "wave": 34.0, "octaves": 4, "ridge": 0.55, "valley": 0.40, "warp": 5.0, "steep": 1.2, "tint": Color(0.88, 0.90, 0.94)},
	"ruin": {"amp": 2.6, "wave": 34.0, "octaves": 4, "ridge": 0.3, "valley": 0.45, "warp": 6.0, "steep": 1.1, "tint": Color(0.38, 0.5, 0.36)},
	"wastes": {"amp": 3.2, "wave": 40.0, "octaves": 3, "ridge": 0.6, "valley": 0.25, "warp": 9.0, "steep": 1.2, "tint": Color(0.62, 0.54, 0.44)},
	"sanctum": {"amp": 2.4, "wave": 32.0, "octaves": 4, "ridge": 0.65, "valley": 0.35, "warp": 5.0, "steep": 1.3, "tint": Color(0.86, 0.89, 0.96)},
}

const GROUND_KIND := {"meadow": "grass", "forest": "dirt",
	"desert": "sand", "snow": "snow",
	"ruin": "cobble", "wastes": "sand", "sanctum": "snow"}
const PATH_COLOR := {"meadow": Color(0.5, 0.42, 0.3),
	"forest": Color(0.42, 0.34, 0.24), "desert": Color(0.68, 0.52, 0.34),
	"snow": Color(0.62, 0.68, 0.78),
	"ruin": Color(0.46, 0.42, 0.36), "wastes": Color(0.4, 0.34, 0.3),
	"sanctum": Color(0.7, 0.74, 0.85)}

## Scatter and phase character per biome: multipliers and flags a
## wiring lane can apply without inventing numbers at the call site.
## fog_mult scales main.gd PHASE_FOG; scatter_mult scales platform
## scatter count; flowers is the flower share of scatter rolls.
const CHARACTER := {
	"meadow": {"fog_mult": 1.0, "scatter_mult": 1.0, "flowers": 0.18, "snow_cap": false, "snag": false},
	"forest": {"fog_mult": 1.2, "scatter_mult": 1.2, "flowers": 0.08, "snow_cap": false, "snag": false},
	"desert": {"fog_mult": 0.8, "scatter_mult": 0.6, "flowers": 0.02, "snow_cap": false, "snag": true},
	"snow": {"fog_mult": 1.1, "scatter_mult": 0.7, "flowers": 0.0, "snow_cap": true, "snag": false},
	"ruin": {"fog_mult": 1.35, "scatter_mult": 0.9, "flowers": 0.05, "snow_cap": false, "snag": false},
	"wastes": {"fog_mult": 1.25, "scatter_mult": 0.5, "flowers": 0.0, "snow_cap": false, "snag": true},
	"sanctum": {"fog_mult": 1.15, "scatter_mult": 0.6, "flowers": 0.03, "snow_cap": true, "snag": false},
}

## Signature kinds per act biome: what a screenshot should show.
const SIGNATURE := {
	"meadow": ["hut", "camp", "windmill", "silo"],
	"ruin": ["ruin", "pillars", "temple", "graveyard"],
	"wastes": ["pyramid", "graveyard", "forge", "ruin"],
	"sanctum": ["temple", "shrine", "observatory", "chapel"],
}

static func is_known(biome: String) -> bool:
	return TINTS.has(biome)

## Scaffold biome that ships today for a design biome; identity
## for shipped biomes, meadow for unknown names (never crash).
static func resolve(biome: String) -> String:
	return SCAFFOLD.get(biome, biome if is_known(biome) else "meadow")

static func tint(biome: String) -> Dictionary:
	return TINTS.get(biome, TINTS["meadow"])

static func weights(biome: String) -> Dictionary:
	return STRUCTURE_WEIGHTS.get(biome, STRUCTURE_WEIGHTS["meadow"])

static func character(biome: String) -> Dictionary:
	return CHARACTER.get(biome, CHARACTER["meadow"])

static func ground_kind(biome: String) -> String:
	return GROUND_KIND.get(biome, "ground")

static func path_color(biome: String) -> Color:
	return PATH_COLOR.get(biome, PATH_COLOR["meadow"])

## Seeded weighted structure pick with today's ring rules: context
## kinds rerolled, one big compound (fort/arena/keep) per act.
## Mirrors Platform._pick + main.gd reroll, as a pure helper.
static func pick_structure(rng: RandomNumberGenerator, biome: String,
		placed: Array = []) -> String:
	var w := weights(biome)
	var big_placed := false
	for big in BIG_KINDS:
		big_placed = big_placed or placed.has(big)
	for attempt in 12:
		var total := 0.0
		for kind in w:
			if big_placed and kind in BIG_KINDS:
				continue
			total += float(w[kind])
		var roll := rng.randf() * total
		var picked := "hut"
		for kind in w:
			if big_placed and kind in BIG_KINDS:
				continue
			roll -= float(w[kind])
			if roll <= 0.0:
				picked = kind
				break
		if picked not in STRUCTURE_EXCLUDE:
			return picked
	return "hut"

## Whole ring sequence for a seed: same seed, same six, anywhere.
static func pick_sequence(seed_value: int, biome: String,
		count: int = 6) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var placed: Array = []
	for i in count:
		placed.append(pick_structure(rng, biome, placed))
	return placed

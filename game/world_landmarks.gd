extends RefCounted
## Seeded world landmarks as pure data over act_biomes and
## biome_identity. Per act+seed deterministic landmark rows:
## kind per biome, position ring/distance band from spawn,
## scale, minimap icon id, lore line key. No nodes, no terrain.
##
## Spacing, re-verified live 2026-12-16 against main.gd:
## SPAWN_RING_RADIUS 36 (line 47, pads r4), structure ring 24
## (pads r9, anchors i*TAU/6+0.4), shrine pad r6 at center.
## DRIFT FIXED: original 30-44m band overlapped the 36m spawn
## ring. Landmarks now live 27.5-31.5m, between structure and
## spawn rings, angle-offset from structure anchors, at least
## MIN_SPACING/MIN_ANGLE apart. Unknown biome -> meadow.
##
## Call sites: main build_act after _build_structures
## (place kind at row position/scale), minimap draw loop
## (icon id at row position), lore toast on first approach
## (lore_key). Nothing here renders.

const ActBiomes := preload("res://game/act_biomes.gd")
const BiomeIdentity := preload("res://game/biome_identity.gd")
const RunConfig := preload("res://game/run_config.gd")

const COUNT := 3
const BAND_MIN := 27.5
const BAND_MAX := 31.5
const MIN_SPACING := 14.0
const MIN_ANGLE := 1.0 ## radians between landmarks
const SPAWN_RING := 36.0 ## main.gd SPAWN_RING_RADIUS
const STRUCTURE_RING := 24.0
const PORTAL_CLEAR := 13.0 ## shrine pad r6 + feather
const ANCHOR_ANGLE_CLEAR := 0.45 ## rad from structure anchors

## Landmark kinds per biome: signature kinds single-sourced
## from biome_identity, plus one wild kind each.
const WILD := {
	"meadow": "treehouse", "forest": "watchtower",
	"desert": "pyramid", "snow": "igloo",
	"ruin": "observatory", "wastes": "mine",
	"sanctum": "tower",
}
const ICONS := {
	"hut": "house", "camp": "tent", "windmill": "windmill",
	"silo": "silo", "ruin": "ruin", "pillars": "pillars",
	"temple": "temple", "graveyard": "grave", "pyramid": "pyramid",
	"forge": "anvil", "shrine": "shrine", "observatory": "dome",
	"chapel": "chapel", "treehouse": "tree", "watchtower": "tower",
	"igloo": "igloo", "mine": "pick", "tower": "tower",
}

static func kinds_for(biome: String) -> Array:
	var known := biome if BiomeIdentity.is_known(biome) else "meadow"
	var out: Array = []
	for kind in BiomeIdentity.SIGNATURE.get(known, []):
		out.append(kind)
	if WILD.has(known) and WILD[known] not in out:
		out.append(WILD[known])
	if out.is_empty():
		out = BiomeIdentity.SIGNATURE["meadow"].duplicate()
	return out

## Landmark rows for an act+seed. Deterministic: same inputs,
## identical rows on every device.
static func landmarks(run_seed: int, act: int,
		endless: bool = false) -> Array:
	var info := ActBiomes.act_info(run_seed, act, endless)
	var biome := str(info["biome"])
	var kinds := kinds_for(biome)
	var rng := RandomNumberGenerator.new()
	rng.seed = RunConfig.derive_seed(run_seed, act) ^ 0x1A2D
	var rows: Array = []
	var tries := 0
	while rows.size() < COUNT and tries < 400:
		tries += 1
		var angle := rng.randf() * TAU
		var dist := rng.randf_range(BAND_MIN, BAND_MAX)
		var pos := Vector2(cos(angle), sin(angle)) * dist
		if not _spacing_ok(rows, pos, angle):
			continue
		var kind: String = kinds[rng.randi() % kinds.size()]
		rows.append({
			"kind": kind, "biome": biome, "act": act,
			"position": pos, "angle": angle, "distance": dist,
			"scale": rng.randf_range(1.3, 2.0),
			"icon": ICONS.get(kind, "marker"),
			"lore_key": "landmark." + biome + "." + kind,
		})
	return rows

static func _spacing_ok(rows: Array, pos: Vector2, angle: float) -> bool:
	if pos.length() < PORTAL_CLEAR:
		return false
	if pos.length() > SPAWN_RING - 4.0:
		return false # spawn pads r4 at 36m
	for i in 8: # spawn pads r4 at 36m, keep 6m clear
		var sa := TAU * float(i) / 8.0
		if pos.distance_to(Vector2(cos(sa), sin(sa)) * SPAWN_RING) < 6.0:
			return false
	for i in 6:
		var anchor_angle := TAU * float(i) / 6.0 + 0.4
		if absf(wrapf(angle - anchor_angle, -PI, PI)) < ANCHOR_ANGLE_CLEAR:
			return false
	for row in rows:
		if pos.distance_to(row["position"]) < MIN_SPACING:
			return false
		var da := absf(wrapf(angle - float(row["angle"]), -PI, PI))
		if da < MIN_ANGLE:
			return false
	return true

## Rows for a whole run, acts 0..count-1.
static func run_landmarks(run_seed: int, count: int = 4,
		endless: bool = false) -> Array:
	var out: Array = []
	for act in count:
		out.append(landmarks(run_seed, act, endless))
	return out

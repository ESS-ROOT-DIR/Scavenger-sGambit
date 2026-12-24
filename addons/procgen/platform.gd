extends RefCounted
## Procedurally generates a platform a few times larger than the
## gym's hand-built arena, from a seed. The same seed and size
## always return the same Dictionary, so a seed is a test case.
## Different seeds usually differ; that is not guaranteed.
##
## What it generates:
##   - a floor, a few times larger than the gym (120 m across by default)
##   - structures (towers, ruins, huts, forts, and more) built from
##     ramps, platforms, cover, and walls; every generated wall is
##     climbable, there are no solid non-climbable walls
##   - four zones with shuffled roles (resources, foes, open, walls),
##     all sharing one stage biome chosen by seed
##   - resource clusters: groups of trees (wood) and rocks (stone)
##     in every zone, biggest in the resources zone
##   - enemy spawns in every zone, 14 to 29 total, most in the foes
##     zone, with a foe type per spawn
##   - animal spawns in every zone, 7 to 17 total, most in the open
##     zone
##   - a fixed hero spawn at (0, 1, size/4), on the southern zone
##     boundary; which zone kind it lands in depends on the shuffle,
##     and nothing guarantees it is open or clear of structures
##
## generate() only produces data. build() in this same file turns
## floor, ramps, platforms, cover, and walls into nodes (clusters
## and spawns are the game's to build; built["clusters"] stays
## empty), so the seam is data in, nodes out, in one module.

## The default size, in metres. The gym is 40 m across; this is three
## times that, so there is room for ramps, zones, and clusters.
const DEFAULT_SIZE := 120.0

const Textures := preload("res://addons/skins/textures.gd")
const Heightmap := preload("res://addons/heightmap/heightmap.gd")

## Dressing quality tier. "normal" is the shipped look and the
## default, so nothing changes until a game opts in. "best" adds
## a second visual layer in build(): banners, torches, props,
## battlements, awnings, lamp rooms, denser scatter. "ultra"
## layers a third on top of best: glowing windows, ivy, chimneys
## with smoke, campfires, braziers, bunting, a lighthouse beam,
## denser scatter still. "maximum" layers a fourth on ultra:
## extra lanterns, banners, ivy, and scatter. It never touches
## generated data or collision, only dressing meshes.
static var quality := "normal"

static func set_quality(q: String) -> void:
	quality = q if q in ["best", "ultra", "maximum"] else "normal"

static func _at_least_best() -> bool:
	return quality in ["best", "ultra", "maximum"]

static func _at_least_ultra() -> bool:
	return quality in ["ultra", "maximum"]

## Biomes. One biome per stage, chosen by seed, shared by all four
## zones (data["biome"], and data["biomes"] maps every zone to it).
## The ground colour tints every zone floor; the structures weights
## steer which structures the foes and walls zones pick; the foes
## list steers foe types. The wood and stone weights are dead: no
## code reads them, and cluster sizes are fixed by zone kind.
const BIOMES := {
	"forest": {"ground": Color(0.25, 0.45, 0.25), "wood": 3.0, "stone": 1.0, "foes": ["grunt", "climber", "beast", "bat", "mage"], "stone_color": Color(0.55, 0.44, 0.31), "surface": "plank", "structures": {"bridge": 1.0, "stairs": 1.0, "mine": 0.5, "windmill": 0.5, "observatory": 0.5, "tower": 2.0, "ruin": 2.0, "pillars": 1.0, "ring": 1.0, "hut": 3.0, "camp": 2.0, "watchtower": 2.0, "gate": 1.0, "shrine": 1.0, "fort": 0.5, "barn": 1.0, "market": 1.0, "temple": 0.5, "lighthouse": 0.5, "keep": 0.5, "arena": 0.5, "graveyard": 1.0, "treehouse": 1.5, "forge": 0.5, "dock": 1.0, "silo": 0.5, "chapel": 1.0}},
	"desert": {"ground": Color(0.76, 0.62, 0.4), "wood": 0.5, "stone": 3.0, "foes": ["archer", "turret", "bomber", "shield"], "stone_color": Color(0.78, 0.6, 0.38), "surface": "brick", "structures": {"bridge": 1.0, "stairs": 1.0, "treehouse": 0.5, "graveyard": 0.5, "tower": 1.0, "ruin": 3.0, "pillars": 2.0, "ring": 1.0, "hut": 1.0, "camp": 2.0, "watchtower": 1.0, "gate": 2.0, "shrine": 2.0, "fort": 1.5, "temple": 1.5, "arena": 1.0, "market": 1.0, "keep": 1.0, "barn": 0.5, "lighthouse": 0.5, "forge": 1.0, "mine": 1.0, "observatory": 0.5, "windmill": 0.5, "pyramid": 1.5, "aqueduct": 1.0}},
	"snow": {"ground": Color(0.9, 0.92, 0.95), "wood": 1.0, "stone": 2.0, "foes": ["grunt", "archer", "beast", "shield", "healer"], "stone_color": Color(0.62, 0.7, 0.8), "surface": "block", "structures": {"bridge": 1.0, "stairs": 1.0, "windmill": 0.5, "forge": 0.5, "treehouse": 0.5, "tower": 2.0, "ruin": 1.0, "pillars": 2.0, "ring": 1.0, "hut": 2.0, "camp": 1.0, "watchtower": 2.0, "gate": 1.0, "shrine": 2.0, "fort": 0.5, "keep": 1.0, "lighthouse": 1.0, "temple": 1.0, "barn": 1.0, "arena": 0.5, "market": 0.5, "graveyard": 1.0, "mine": 1.0, "observatory": 1.0, "igloo": 1.5, "chapel": 0.5}},
	"meadow": {"ground": Color(0.36, 0.56, 0.27), "wood": 2.0, "stone": 1.0, "foes": ["critter", "grunt", "healer", "mage", "bat"], "stone_color": Color(0.66, 0.64, 0.56), "surface": "brick", "structures": {"bridge": 1.0, "stairs": 1.0, "mine": 0.5, "observatory": 0.5, "tower": 1.0, "ruin": 1.0, "pillars": 1.0, "ring": 2.0, "hut": 3.0, "camp": 3.0, "watchtower": 1.0, "gate": 1.0, "shrine": 1.0, "fort": 1.0, "barn": 2.0, "market": 2.0, "arena": 1.0, "temple": 0.5, "keep": 0.5, "lighthouse": 0.5, "windmill": 1.5, "forge": 1.0, "treehouse": 0.5, "graveyard": 0.5, "dock": 1.0, "silo": 1.5, "chapel": 0.5, "aqueduct": 0.5}},
}
const BIOME_NAMES := ["forest", "desert", "snow", "meadow"]

## Generate a platform from a seed. Returns a Dictionary with:
##   seed, size, floor (a Rect2), ramps, platforms, cover, walls,
##   clusters, enemy_spawns, enemy_types, animal_spawns, biomes,
##   biome, hero_spawn, placed_kinds.
## Pieces are plain Dictionaries whose keys vary by kind (at, angle,
## length, height, size, climbable, deck, biome, dress); there is no
## type key. The same seed and size always return the same data.
static func generate(seed: int, size: float = DEFAULT_SIZE) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var half := size * 0.5
	var data := {
		"seed": seed,
		"size": size,
		"floor": Rect2(-half, -half, size, size),
		"ramps": [],
		"platforms": [],
		"cover": [],
		"walls": [],
		"clusters": [],
		"enemy_spawns": [],
		"enemy_types": [],
		"animal_spawns": [],
		"biomes": {},
		"hero_spawn": Vector3(0, 1, size * 0.25),
		"placed_kinds": [],
	}
	# One biome per stage, by seed: the whole platform is one
	# place with one character, not four split quarters. Zones
	# keep their roles; the biome steers structures, materials,
	# ground tint, and spawns across all of them.
	var stage_biome: String = BIOME_NAMES[rng.randi_range(0, BIOME_NAMES.size() - 1)]
	data["biome"] = stage_biome
	for z in range(4):
		data["biomes"][z] = stage_biome
	# Zones: split the platform into a 2x2 grid of areas. Each area gets
	# a character, but character is weight, not exclusivity: every
	# zone carries some clusters, foes, and animals, so the world
	# reads as one place. Exclusive zones made one corner a mob,
	# one corner empty, from the beginning (Micheal, 2026-12-13).
	var zone := size * 0.5
	var zone_origins := [
		Vector2(-half, -half),
		Vector2(0, -half),
		Vector2(-half, 0),
		Vector2(0, 0),
	]
	# Shuffle which zone is which, by seed, so different seeds feel
	# different even though the layout is the same shape.
	var kinds := ["resources", "foes", "open", "walls"]
	for i in range(kinds.size()):
		var j := rng.randi_range(0, kinds.size() - 1)
		var t: String = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = t
	for z in range(4):
		var origin: Vector2 = zone_origins[z]
		var kind: String = kinds[z]
		match kind:
			"resources":
				# Resource zone: the big clusters. Other zones
				# get small ones below.
				data["clusters"].append(_cluster(rng, origin + Vector2(zone * 0.25, zone * 0.25), "wood", 8))
				data["clusters"].append(_cluster(rng, origin + Vector2(zone * 0.7, zone * 0.7), "stone", 6))
			"foes":
				# A defended camp: a tower, plus the biome's choice.
				_tower(rng, data, origin + Vector2(zone * 0.35, zone * 0.35))
				structure(_pick(rng, data["biomes"][z], data), rng, data, origin + Vector2(zone * 0.7, zone * 0.65))
			"open":
				# Movement structures: a bridge to cross on, stairs
				# to climb, a ring to fight in, light cover between.
				_bridge(rng, data, origin + Vector2(zone * 0.5, zone * 0.3))
				_stairs(rng, data, origin + Vector2(zone * 0.3, zone * 0.72))
				_ring(rng, data, origin + Vector2(zone * 0.72, zone * 0.72))
				for k in range(4):
					data["cover"].append(_cover(rng, origin, zone))
			"walls":
				# Built places: four sites, filled by biome weights.
				for slot in [Vector2(0.3, 0.3), Vector2(0.72, 0.7), Vector2(0.7, 0.28), Vector2(0.28, 0.72)]:
					structure(_pick(rng, data["biomes"][z], data), rng, data, origin + slot * zone)
		if kind != "resources":
			data["clusters"].append(_cluster(rng, origin + Vector2(zone * rng.randf_range(0.2, 0.8), zone * rng.randf_range(0.2, 0.8)), "wood", 3))
			data["clusters"].append(_cluster(rng, origin + Vector2(zone * rng.randf_range(0.2, 0.8), zone * rng.randf_range(0.2, 0.8)), "stone", 2))
		_tag(data, data["biomes"][z])
	# One structure at the map centre, where the zones meet: the
	# landmark every stage is fought around.
	_tower(rng, data, Vector2(0, 0))
	_tag(data, data["biomes"][0])
	# Resources clear of structures: clusters were placed
	# without footprint checks and trees spawned inside
	# structures (Micheal 2026-12-13). Relocate each blocked
	# point nearby, skip it if no clear spot in 20 tries.
	for cluster in data["clusters"]:
		var kept := []
		for p in cluster["points"]:
			var q: Vector3 = p
			var tries := 0
			while not _clear_of_structures(q, data) and tries < 20:
				q = Vector3(p.x + rng.randf_range(-8.0, 8.0), p.y, p.z + rng.randf_range(-8.0, 8.0))
				tries += 1
			if _clear_of_structures(q, data):
				kept.append(q)
		cluster["points"] = kept
	# Spawns are placed after all structures and retry for a clear
	# point, but the last try is returned unchecked, so a spawn can
	# still land inside a structure or near the hero. A body stuck
	# inside a structure never moves, and a drop inside one can
	# never be seen or reached.
	var type_rng := RandomNumberGenerator.new()
	type_rng.seed = seed + 1
	for z in range(4):
		var origin2: Vector2 = zone_origins[z]
		var kind2: String = kinds[z]
		# Every zone spawns foes and animals; kind sets the count.
		var foe_count := rng.randi_range(8, 14) if kind2 == "foes" else rng.randi_range(2, 5)
		for k in range(foe_count):
			data["enemy_spawns"].append(_spawn_point(rng, origin2, zone, data))
			data["enemy_types"].append(_foe_type(type_rng, data["biomes"][z]))
		var animal_count := rng.randi_range(4, 8) if kind2 == "open" else rng.randi_range(1, 3)
		for k in range(animal_count):
			data["animal_spawns"].append(_spawn_point(rng, origin2, zone, data))
	return data

## Heightmap terrain for a generated world, pads included. The
## pad contract is the whole integration: every structure piece,
## the hero spawn, every foe/animal spawn, and every resource
## point gets a flatten pad authored at height 0, feathering back
## to hills. Authored piece heights (deck heights, ramp ends,
## spawn y) therefore stay exactly true on terrain, nothing sits
## half in a mountainside, and the hills live between the pads.
## extra_points pads caller spawns (lobby ring) the same way.
## Biome comes from the stage data; cell 1 m keeps the build and
## collision cheap enough for a phone stage transition.
static func terrain_for(data: Dictionary, extra_points: Array = []) -> RefCounted:
	var terrain = Heightmap.new(int(data.get("seed", 0)),
		float(data.get("size", DEFAULT_SIZE)),
		str(data.get("biome", "meadow")), 1.0)
	var hero_spawn: Vector3 = data.get("hero_spawn", Vector3.ZERO)
	terrain.add_pad(Vector2(hero_spawn.x, hero_spawn.z), 5.0, 8.0, 0.0)
	for plat in data.get("platforms", []):
		var at: Vector3 = plat["at"]
		var sz: Vector2 = plat["size"]
		terrain.add_pad(Vector2(at.x, at.z), maxf(sz.x, sz.y) * 0.5 + 1.5, 8.0, 0.0)
	for wall in data.get("walls", []):
		var at2: Vector3 = wall["at"]
		terrain.add_pad(Vector2(at2.x, at2.z), float(wall["length"]) * 0.5 + 1.0, 7.0, 0.0)
	for cov in data.get("cover", []):
		var at3: Vector3 = cov["at"]
		terrain.add_pad(Vector2(at3.x, at3.z), float(cov["length"]) * 0.5 + 1.0, 7.0, 0.0)
	for ramp in data.get("ramps", []):
		var at4: Vector3 = ramp["at"]
		terrain.add_pad(Vector2(at4.x, at4.z),
			maxf(float(ramp["length"]), float(ramp["width"])) * 0.5 + 1.5, 8.0, 0.0)
	for cluster in data.get("clusters", []):
		for point in cluster.get("points", []):
			var at5: Vector3 = point
			terrain.add_pad(Vector2(at5.x, at5.z), 2.5, 6.0, 0.0)
	for spawn in data.get("enemy_spawns", []):
		var at6: Vector3 = spawn
		terrain.add_pad(Vector2(at6.x, at6.z), 3.0, 6.0, 0.0)
	for spawn2 in data.get("animal_spawns", []):
		var at7: Vector3 = spawn2
		terrain.add_pad(Vector2(at7.x, at7.z), 3.0, 6.0, 0.0)
	for extra in extra_points:
		var at8: Vector3 = extra
		terrain.add_pad(Vector2(at8.x, at8.z), 4.0, 7.0, 0.0)
	return terrain

## A spawn point inside a zone, clear of every structure in `data`.
## Retries up to 20 times; if no clear spot is found, returns the last
## try rather than failing the whole world.
static func _spawn_point(rng: RandomNumberGenerator, origin: Vector2, zone: float, data: Dictionary) -> Vector3:
	var p := _point_in_zone(rng, origin, zone)
	for i in range(20):
		# Spawn clearance: nothing hostile lands on the hero.
		if _clear_of_structures(p, data) and p.distance_to(data["hero_spawn"]) > 15.0:
			return p
		p = _point_in_zone(rng, origin, zone)
	return p

## True when `p` is not inside any wall, platform, cover, or ramp in
## `data`. Tested in 2D (x, z) against each structure's footprint, with
## a 1 m margin so a body does not spawn touching a wall.
static func _clear_of_structures(p: Vector3, data: Dictionary) -> bool:
	var px := p.x
	var pz := p.z
	for plat in data["platforms"]:
		var half_s := Vector2(plat["size"]) * 0.5 + Vector2(1.0, 1.0)
		if _inside_rotated(px, pz, plat["at"], float(plat.get("angle", 0.0)), half_s.x, half_s.y):
			return false
	for wall in data["walls"]:
		if _inside_rotated(px, pz, wall["at"], wall["angle"], wall["length"] * 0.5 + 1.0, 1.5):
			return false
	for cov in data["cover"]:
		if _inside_rotated(px, pz, cov["at"], cov["angle"], cov["length"] * 0.5 + 1.0, 1.5):
			return false
	for ramp in data["ramps"]:
		if _inside_rotated(px, pz, ramp["at"], ramp["angle"], ramp["width"] * 0.5 + 1.0, ramp["length"] * 0.5 + 1.0):
			return false
	return true

## True when (px, pz) is inside a rectangle centred at `at`, rotated by
## `angle`, with half-length `hl` along its direction and half-width `hw`
## across it.
static func _inside_rotated(px: float, pz: float, at: Vector3, angle: float, hl: float, hw: float) -> bool:
	var dx := px - at.x
	var dz := pz - at.z
	var c := cos(angle)
	var s := sin(angle)
	var along := dx * c - dz * s
	var across := dx * s + dz * c
	return absf(along) < hl and absf(across) < hw

## Structure grammar. A structure is pieces in relation: a tower's
## ramp reaches its platform, a ruin's walls make corners and a
## door, a bridge has ramps at both ends. The generator places
## structures, not pieces, so a world reads as places. Every
## structure takes an anchor and a seeded facing; pieces are
## rotated around the anchor together. Raised areas are reachable
## by ramp, stairs, or climbing, which needs can_climb: a body
## that cannot climb cannot reach a pillar top or a deck whose
## only other way up is a climbable wall.

static func _rot(offset: Vector2, angle: float) -> Vector2:
	## Negated: Vector2.rotated turns x toward z, rotation.y turns x
	## toward -z. Positions and meshes must turn the same way.
	return offset.rotated(-angle)

static func _piece_at(anchor: Vector2, offset: Vector2, angle: float) -> Vector3:
	var p := anchor + _rot(offset, angle)
	return Vector3(p.x, 0.0, p.y)

## Always draws from rng, so a fixed facing does not shift later rolls.
static func _facing(rng: RandomNumberGenerator, facing: float) -> float:
	var rolled := rng.randf_range(0.0, TAU)
	return rolled if is_nan(facing) else facing

## Build one structure by name.
static func structure(kind: String, rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	if data.has("placed_kinds"):
		data["placed_kinds"].append(kind)
	match kind:
		"tower": _tower(rng, data, anchor, facing)
		"ruin": _ruin(rng, data, anchor, facing)
		"bridge": _bridge(rng, data, anchor, facing)
		"stairs": _stairs(rng, data, anchor, facing)
		"ring": _ring(rng, data, anchor, facing)
		"pillars": _pillars(rng, data, anchor, facing)
		"hut": _hut(rng, data, anchor, facing)
		"fort": _fort(rng, data, anchor, facing)
		"gate": _gate(rng, data, anchor, facing)
		"shrine": _shrine(rng, data, anchor, facing)
		"camp": _camp(rng, data, anchor, facing)
		"watchtower": _watchtower(rng, data, anchor, facing)
		"keep": _keep(rng, data, anchor, facing)
		"temple": _temple(rng, data, anchor, facing)
		"arena": _arena(rng, data, anchor, facing)
		"barn": _barn(rng, data, anchor, facing)
		"lighthouse": _lighthouse(rng, data, anchor, facing)
		"market": _market(rng, data, anchor, facing)
		"windmill": _windmill(rng, data, anchor, facing)
		"forge": _forge(rng, data, anchor, facing)
		"graveyard": _graveyard(rng, data, anchor, facing)
		"mine": _mine(rng, data, anchor, facing)
		"treehouse": _treehouse(rng, data, anchor, facing)
		"observatory": _observatory(rng, data, anchor, facing)
		"pyramid": _pyramid(rng, data, anchor, facing)
		"igloo": _igloo(rng, data, anchor, facing)
		"dock": _dock(rng, data, anchor, facing)
		"silo": _silo(rng, data, anchor, facing)
		"chapel": _chapel(rng, data, anchor, facing)
		"aqueduct": _aqueduct(rng, data, anchor, facing)

## Weighted structure pick for a biome.
static func _pick(rng: RandomNumberGenerator, biome: String, data: Dictionary = {}) -> String:
	var weights: Dictionary = BIOMES[biome]["structures"]
	# One big compound per world (fort, arena, keep): two in
	# neighbouring slots merge into a wall maze. Everything else
	# may repeat, a village of huts is a place, two forts is a
	# traffic jam.
	var placed: Array = data.get("placed_kinds", [])
	var big_placed := false
	for big in ["fort", "arena", "keep"]:
		big_placed = big_placed or placed.has(big)
	var total := 0.0
	for kind in weights:
		if big_placed and kind in ["fort", "arena", "keep"]:
			continue
		total += weights[kind]
	var roll := rng.randf() * total
	for kind in weights:
		if big_placed and kind in ["fort", "arena", "keep"]:
			continue
		roll -= weights[kind]
		if roll <= 0.0:
			return kind
	return weights.keys()[0]

## Mark pieces that have no biome yet, so build() picks their material.
static func _tag(data: Dictionary, biome: String) -> void:
	for key in ["platforms", "ramps", "cover", "walls"]:
		for piece in data[key]:
			if not piece.has("biome"):
				piece["biome"] = biome

static func _tower(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var height := rng.randf_range(2.6, 3.4)
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(6.0, 6.0), "height": height, "angle": angle})
	# The ramp lands on the platform edge, not near it.
	data["ramps"].append({"at": _piece_at(anchor, Vector2(0, -7.5), angle),
		"angle": angle, "length": 10.0, "width": 3.0, "height": height})
	# Cover on top, facing the ramp approach.
	data["cover"].append({"at": Vector3(anchor.x, height, anchor.y) + Vector3(_rot(Vector2(0, -2.2), angle).x, 0, _rot(Vector2(0, -2.2), angle).y),
		"angle": angle, "length": 4.0, "height": 0.9})
	# A climbable side wall, the second way up.
	data["walls"].append({"at": _piece_at(anchor, Vector2(3.4, 0), angle),
		"angle": angle + PI * 0.5, "length": 6.0, "height": height + 0.6, "climbable": true})

static func _ruin(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	# U shape: back wall, two side walls, open front is the door.
	data["walls"].append({"at": _piece_at(anchor, Vector2(0, -4), angle),
		"angle": angle, "length": 9.0, "height": rng.randf_range(3.5, 5.0), "climbable": true})
	data["walls"].append({"at": _piece_at(anchor, Vector2(-4.5, 0), angle),
		"angle": angle + PI * 0.5, "length": 8.0, "height": rng.randf_range(2.5, 4.0), "climbable": true})
	data["walls"].append({"at": _piece_at(anchor, Vector2(4.5, 1), angle),
		"angle": angle + PI * 0.5, "length": 6.0, "height": rng.randf_range(2.0, 3.5), "climbable": true})
	# Broken front: a low wall segment, jump-over-able, half a door.
	data["cover"].append({"at": _piece_at(anchor, Vector2(-2.5, 4), angle),
		"angle": angle, "length": 4.0, "height": 0.9})
	# Something inside worth holding: a raised slab.
	data["platforms"].append({"at": _piece_at(anchor, Vector2(0, -1.5), angle),
		"size": Vector2(4.0, 3.0), "height": 1.6, "angle": angle})

static func _bridge(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var height := rng.randf_range(2.2, 2.8)
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(4.0, 15.0), "height": height, "angle": angle})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(0, -11), angle),
		"angle": angle, "length": 9.0, "width": 3.5, "height": height})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(0, 11), angle),
		"angle": angle + PI, "length": 9.0, "width": 3.5, "height": height})
	data["cover"].append({"at": _piece_at(anchor, Vector2(5, 0), angle),
		"angle": angle + PI * 0.5, "length": 5.0, "height": 0.9})
	data["cover"].append({"at": _piece_at(anchor, Vector2(-5, 0), angle),
		"angle": angle + PI * 0.5, "length": 5.0, "height": 0.9})

static func _stairs(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	for i in 3:
		data["platforms"].append({"at": _piece_at(anchor, Vector2(0, -4.5 + i * 3.0), angle),
			"size": Vector2(4.0, 3.0), "height": 1.0 + i * 1.0, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(0, 5.5), angle),
		"size": Vector2(6.0, 5.0), "height": 3.6, "angle": angle})
	data["cover"].append({"at": Vector3(anchor.x, 3.6, anchor.y) + Vector3(_rot(Vector2(0, 7.2), angle).x, 0, _rot(Vector2(0, 7.2), angle).y),
		"angle": angle, "length": 4.5, "height": 0.9})

static func _ring(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	# Six cover segments on an eight-slot circle; two slots are gaps.
	for i in 8:
		if i == 0 or i == 4:
			continue
		var a := angle + TAU * float(i) / 8.0
		var at := anchor + Vector2(cos(a), sin(a)) * 7.0
		data["cover"].append({"at": Vector3(at.x, 0, at.y),
			"angle": PI * 0.5 - a, "length": 4.5, "height": 0.9})
	data["platforms"].append({"at": Vector3(anchor.x, 0, anchor.y),
		"size": Vector2(4.0, 4.0), "height": 1.4, "angle": angle})

static func _pillars(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	for offset in [Vector2(-4, -4), Vector2(4, -4), Vector2(-4, 4), Vector2(4, 4)]:
		data["platforms"].append({"at": _piece_at(anchor, offset, angle),
			"size": Vector2(2.0, 2.0), "height": rng.randf_range(3.2, 4.4), "angle": angle})
	data["cover"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"angle": angle, "length": 5.0, "height": 0.9})

## Cover standing on a deck: `offset` is in structure space, `top` is
## the deck height the cover sits on.
static func _top_cover(data: Dictionary, anchor: Vector2, offset: Vector2, angle: float, top: float, length: float, turn: float = 0.0) -> void:
	var r := _rot(offset, angle)
	data["cover"].append({"at": Vector3(anchor.x + r.x, top, anchor.y + r.y),
		"angle": angle + turn, "length": length, "height": 0.9})

## A hut: walls and a roof deck you can walk under and stand on.
## The roof is a platform piece with "deck" set, so build() makes a
## thin slab instead of a solid block. Its footprint still blocks
## spawns underneath, which is safe. A ramp up the back reaches the
## roof; the walls are climbable, the second way up.
static func _hut(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var roof := rng.randf_range(3.4, 3.8)
	data["walls"].append({"at": _piece_at(anchor, Vector2(0, -3), angle),
		"angle": angle, "length": 6.6, "height": roof, "climbable": true})
	for side in [-3.0, 3.0]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 0), angle),
			"angle": angle + PI * 0.5, "length": 6.6, "height": roof, "climbable": true})
	# Front wall in two segments; the gap between them is the door.
	for side in [-2.2, 2.2]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 3), angle),
			"angle": angle, "length": 2.2, "height": roof, "climbable": true})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(7.4, 7.4), "height": roof, "angle": angle, "deck": true, "dress": "roof_home"})
	# The ramp tip lands on the roof edge, not near it.
	data["ramps"].append({"at": _piece_at(anchor, Vector2(0, -8.2), angle),
		"angle": angle, "length": 9.0, "width": 2.6, "height": roof})
	_top_cover(data, anchor, Vector2(0, 3.1), angle, roof, 5.0)
	# A crate inside, worth ducking in for.
	data["platforms"].append({"at": _piece_at(anchor, Vector2(-1.8, -1.8), angle),
		"size": Vector2(1.6, 1.6), "height": 0.9, "angle": angle})

## A fort: a walled compound with a gate gap, corner towers whose
## ramps run inside, cover and a raised slab in the yard. The walls
## are climbable, so the gate is the easy way in, not the only way.
static func _fort(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var wall_h := rng.randf_range(3.6, 4.2)
	# Corner towers, ramps pointing into the yard. _tower still
	# draws its facing roll even with a fixed facing, so the rng
	# stream stays predictable.
	_tower(rng, data, anchor + _rot(Vector2(-9.5, -9.5), angle), angle + PI)
	_tower(rng, data, anchor + _rot(Vector2(9.5, 9.5), angle), angle)
	data["walls"].append({"at": _piece_at(anchor, Vector2(0, -13), angle),
		"angle": angle, "length": 26.0, "height": wall_h, "climbable": true})
	for side in [-13.0, 13.0]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 0), angle),
			"angle": angle + PI * 0.5, "length": 26.0, "height": wall_h, "climbable": true})
	# Front wall in two segments; the gap between them is the gate.
	for side in [-7.5, 7.5]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 13), angle),
			"angle": angle, "length": 11.0, "height": wall_h, "climbable": true})
	data["cover"].append({"at": _piece_at(anchor, Vector2(0, 5), angle),
		"angle": angle, "length": 5.0, "height": 0.9})
	data["cover"].append({"at": _piece_at(anchor, Vector2(-5, -1), angle),
		"angle": angle + PI * 0.5, "length": 4.0, "height": 0.9})
	data["cover"].append({"at": _piece_at(anchor, Vector2(5, -5), angle),
		"angle": angle, "length": 4.0, "height": 0.9})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(0, -2), angle),
		"size": Vector2(4.0, 4.0), "height": 1.4, "angle": angle})

## A gate: two pillars and a lintel deck across the top, passable
## underneath. Buttress walls and the pillars themselves are
## climbable, so the top is reachable and worth holding.
static func _gate(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var pillar_h := rng.randf_range(3.4, 3.8)
	for side in [-3.2, 3.2]:
		data["platforms"].append({"at": _piece_at(anchor, Vector2(side, 0), angle),
			"size": Vector2(2.4, 2.4), "height": pillar_h, "angle": angle})
	for side in [-4.9, 4.9]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 0), angle),
			"angle": angle + PI * 0.5, "length": 2.4, "height": pillar_h + 0.4, "climbable": true})
	# Lintel deck: a step up from either pillar top, clear passage
	# underneath (underside is pillar_h, never below 3.4).
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(9.2, 2.6), "height": pillar_h + 0.4, "angle": angle, "deck": true, "dress": "gate"})
	_top_cover(data, anchor, Vector2(0, 0.9), angle, pillar_h + 0.4, 6.0)
	_top_cover(data, anchor, Vector2(0, -0.9), angle, pillar_h + 0.4, 6.0)

## A shrine: stepped platforms up to a centre pillar, ringed by
## low cover with two gaps. Symmetrical on purpose; it is the
## landmark kind. Each step rise is 0.7, walkable.
static func _shrine(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var pillar_h := rng.randf_range(3.1, 3.5)
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(9.0, 9.0), "height": 0.7, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(6.5, 6.5), "height": 1.4, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(4.0, 4.0), "height": 2.1, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(1.8, 1.8), "height": pillar_h, "angle": angle, "dress": "shrine"})
	# Six cover segments in a ring, two gaps as doors, same
	# placement math as _ring so segments stay tangent.
	for i in 6:
		if i == 0 or i == 3:
			continue
		var a := angle + TAU * float(i) / 6.0
		var at := anchor + Vector2(cos(a), sin(a)) * 7.5
		data["cover"].append({"at": Vector3(at.x, 0, at.y),
			"angle": PI * 0.5 - a, "length": 4.0, "height": 0.9})

## A camp: a cover arc at its back, crates and sleeping slabs
## inside, a fire pit base at the centre. No fire here; effects
## are another lane, the base is just a place to put one.
static func _camp(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var radius := rng.randf_range(5.5, 6.5)
	# Five cover segments across the back half, open at the front.
	# Same placement math as _ring so segments stay tangent.
	for i in 5:
		var a := angle - PI * 0.5 + (float(i) - 2.0) * 0.55
		var at := anchor + Vector2(cos(a), sin(a)) * radius
		data["cover"].append({"at": Vector3(at.x, 0, at.y),
			"angle": PI * 0.5 - a, "length": 3.6, "height": 0.9})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(2.2, 2.2), "height": 0.45, "angle": angle, "dress": "campfire"})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(-3.2, -2.4), angle),
		"size": Vector2(1.4, 1.4), "height": 0.9, "angle": angle + 0.3})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(-2.2, -3.4), angle),
		"size": Vector2(1.4, 1.4), "height": 1.3, "angle": angle - 0.2})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(3.4, -2.2), angle),
		"size": Vector2(2.4, 1.2), "height": 0.5, "angle": angle + 0.4})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(2.6, 2.8), angle),
		"size": Vector2(2.4, 1.2), "height": 0.5, "angle": angle - 0.5})

## A watchtower: a tall deck reached by a two-stage switchback
## ramp, cover on two sides of the top, a climbable back wall as
## the second way up. Stage one climbs to a landing, stage two
## turns and climbs to the deck.
static func _watchtower(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var height := rng.randf_range(5.2, 5.8)
	var half_h := height * 0.5
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(5.0, 5.0), "height": height, "angle": angle, "dress": "watchtower"})
	# Landing east of the tower, half height.
	data["platforms"].append({"at": _piece_at(anchor, Vector2(7, -1), angle),
		"size": Vector2(3.5, 3.5), "height": half_h, "angle": angle})
	# Stage one: ground to the landing's south edge.
	data["ramps"].append({"at": _piece_at(anchor, Vector2(7, -7.5), angle),
		"angle": angle, "length": 9.5, "width": 2.4, "height": half_h})
	# Stage two: landing westward onto the deck. The tip reaches
	# past the deck edge, so the last step is onto the deck, not
	# a jump at it. Its base sits at landing height, carried in
	# at.y; ground ramps leave at.y at zero.
	var stage_two := _piece_at(anchor, Vector2(4.25, -0.2), angle)
	stage_two.y = half_h
	data["ramps"].append({"at": stage_two,
		"angle": angle - PI * 0.5, "length": 5.5, "width": 2.4, "height": half_h})
	_top_cover(data, anchor, Vector2(0, -2.1), angle, height, 4.4)
	_top_cover(data, anchor, Vector2(-2.1, 0), angle, height, 4.4, PI * 0.5)
	data["walls"].append({"at": _piece_at(anchor, Vector2(-3.0, 0), angle),
		"angle": angle + PI * 0.5, "length": 5.0, "height": height + 0.6, "climbable": true})


## Round 2 kinds. Assets for other games first: opt-in through
## structure() and the composer, not in biome weights, so
## generated worlds and their hashes do not move. Same piece
## formats as every other kind, so spawn clearance, build(), and
## dressing all work on them unchanged. A piece may carry a
## "dress" hint naming its best-quality dressing.

## A keep: a castle tower you can walk into and stand on. Walls
## and a roof deck like a hut scaled up, corner turrets rising
## past the roof, battlement cover around the roof edge, a ramp
## up the back and climbable walls as the second way.
static func _keep(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var roof := rng.randf_range(5.4, 6.2)
	data["walls"].append({"at": _piece_at(anchor, Vector2(0, -5), angle),
		"angle": angle, "length": 10.6, "height": roof, "climbable": true})
	for side in [-5.0, 5.0]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 0), angle),
			"angle": angle + PI * 0.5, "length": 10.6, "height": roof, "climbable": true})
	# Front wall in two segments; the gap between them is the door.
	for side in [-3.2, 3.2]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 5), angle),
			"angle": angle, "length": 4.4, "height": roof, "climbable": true})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(11.0, 11.0), "height": roof, "angle": angle, "deck": true, "dress": "roof_home"})
	for sx in [-5.0, 5.0]:
		for sz in [-5.0, 5.0]:
			data["platforms"].append({"at": _piece_at(anchor, Vector2(sx, sz), angle),
				"size": Vector2(2.8, 2.8), "height": roof + 1.4, "angle": angle})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(0, -11), angle),
		"angle": angle, "length": 12.0, "width": 3.0, "height": roof})
	_top_cover(data, anchor, Vector2(0, 4.6), angle, roof, 8.0)
	_top_cover(data, anchor, Vector2(0, -4.6), angle, roof, 8.0)
	_top_cover(data, anchor, Vector2(4.6, 0), angle, roof, 8.0, PI * 0.5)
	_top_cover(data, anchor, Vector2(-4.6, 0), angle, roof, 8.0, PI * 0.5)

## A temple: a stepped pyramid with a column at each corner of
## the top deck and an altar slab in the middle. The steps are
## walkable rises on every side, so the top is a stage anyone
## can reach and hold.
static func _temple(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var column_h := rng.randf_range(4.9, 5.5)
	for i in 3:
		var size := 16.0 - i * 3.0
		data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
			"size": Vector2(size, size), "height": 0.7 + i * 0.7, "angle": angle})
	for sx in [-3.8, 3.8]:
		for sz in [-3.8, 3.8]:
			data["platforms"].append({"at": _piece_at(anchor, Vector2(sx, sz), angle),
				"size": Vector2(1.6, 1.6), "height": column_h, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(3.0, 2.0), "height": 2.9, "angle": angle, "dress": "brazier"})
	_top_cover(data, anchor, Vector2(0, 4.6), angle, 2.1, 7.0)
	_top_cover(data, anchor, Vector2(0, -4.6), angle, 2.1, 7.0)
	_top_cover(data, anchor, Vector2(4.6, 0), angle, 2.1, 7.0, PI * 0.5)
	_top_cover(data, anchor, Vector2(-4.6, 0), angle, 2.1, 7.0, PI * 0.5)

## An arena: a walled ring bigger than the ring kind, two gate
## gaps, tiered seating arcs inside, and a fighting slab in the
## middle. The tiers are solid platforms with gaps at the gates,
## so the floor is reachable and the seats are high ground.
static func _arena(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var wall_h := rng.randf_range(2.0, 2.4)
	for i in 12:
		if i == 0 or i == 6:
			continue
		var a := angle + TAU * float(i) / 12.0
		var at := anchor + Vector2(cos(a), sin(a)) * 10.0
		data["walls"].append({"at": Vector3(at.x, 0, at.y),
			"angle": PI * 0.5 - a, "length": 5.2, "height": wall_h, "climbable": true})
	for tier in 2:
		var radius := 8.2 - tier * 1.9
		var height := 1.6 - tier * 0.8
		for i in 8:
			if i == 0 or i == 4:
				continue
			var a := angle + TAU * float(i) / 8.0
			var at := anchor + Vector2(cos(a), sin(a)) * radius
			data["platforms"].append({"at": Vector3(at.x, 0, at.y),
				"size": Vector2(5.6, 2.0), "height": height, "angle": PI * 0.5 - a})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(6.0, 6.0), "height": 0.5, "angle": angle})

## A barn: a long hut with a big door at one end, a loft inside
## the far end reached by an interior ramp, and a roof deck over
## the whole footprint reached from outside or by climbing.
static func _barn(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var roof := rng.randf_range(4.2, 4.8)
	for side in [-4.0, 4.0]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 0), angle),
			"angle": angle + PI * 0.5, "length": 14.0, "height": roof, "climbable": true})
	data["walls"].append({"at": _piece_at(anchor, Vector2(0, -7), angle),
		"angle": angle, "length": 8.6, "height": roof, "climbable": true})
	# Front wall in two segments; the wide gap is the barn door.
	for side in [-3.0, 3.0]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 7), angle),
			"angle": angle, "length": 2.6, "height": roof, "climbable": true})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(9.4, 15.4), "height": roof, "angle": angle, "deck": true, "dress": "roof_home"})
	# Loft slab inside the back end, interior ramp up to it.
	data["platforms"].append({"at": _piece_at(anchor, Vector2(0, -4.5), angle),
		"size": Vector2(8.0, 5.0), "height": 2.6, "angle": angle})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(0, 1.5), angle),
		"angle": angle + PI, "length": 7.0, "width": 2.4, "height": 2.6})
	# Exterior ramp up the back to the roof.
	data["ramps"].append({"at": _piece_at(anchor, Vector2(0, -12), angle),
		"angle": angle, "length": 9.0, "width": 2.6, "height": roof})

## A lighthouse: a tall narrow tower on a base slab, a top deck
## with cover around it, a switchback ramp and a climbable back
## wall. At best quality the top grows a lamp room.
static func _lighthouse(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var height := rng.randf_range(8.4, 9.6)
	var half_h := height * 0.5
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(7.0, 7.0), "height": 1.0, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(4.5, 4.5), "height": height, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(6.0, 6.0), "height": height + 0.4, "angle": angle, "deck": true})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(6.5, -1), angle),
		"size": Vector2(3.5, 3.5), "height": half_h, "angle": angle})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(6.5, -7), angle),
		"angle": angle, "length": 9.0, "width": 2.4, "height": half_h})
	var stage_two := _piece_at(anchor, Vector2(4.0, -0.2), angle)
	stage_two.y = half_h
	data["ramps"].append({"at": stage_two,
		"angle": angle - PI * 0.5, "length": 5.5, "width": 2.4, "height": half_h})
	_top_cover(data, anchor, Vector2(0, 2.6), angle, height + 0.4, 4.6)
	_top_cover(data, anchor, Vector2(0, -2.6), angle, height + 0.4, 4.6)
	_top_cover(data, anchor, Vector2(2.6, 0), angle, height + 0.4, 4.6, PI * 0.5)
	_top_cover(data, anchor, Vector2(-2.6, 0), angle, height + 0.4, 4.6, PI * 0.5)
	data["walls"].append({"at": _piece_at(anchor, Vector2(-2.9, 0), angle),
		"angle": angle + PI * 0.5, "length": 4.5, "height": height + 0.6, "climbable": true})

## A market: two rows of stall platforms with cover counters
## facing the aisle, a well slab in the middle, crates at the
## corners. No roof; at best quality the stalls grow awnings.
## Reads as a place to trade in any game that drops it in.
static func _market(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var stall_h := rng.randf_range(0.9, 1.1)
	for row in [-4.0, 4.0]:
		for col in [-6.0, 0.0, 6.0]:
			data["platforms"].append({"at": _piece_at(anchor, Vector2(col, row), angle),
				"size": Vector2(3.0, 2.0), "height": stall_h, "angle": angle, "dress": "awning"})
			var counter_z: float = row - signf(row) * 1.4
			var r := _rot(Vector2(col, counter_z), angle)
			data["cover"].append({"at": Vector3(anchor.x + r.x, 0, anchor.y + r.y),
				"angle": angle, "length": 3.0, "height": 0.9})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(3.0, 3.0), "height": 0.9, "angle": angle})
	for sx in [-8.5, 8.5]:
		for sz in [-6.0, 6.0]:
			data["platforms"].append({"at": _piece_at(anchor, Vector2(sx, sz), angle),
				"size": Vector2(1.4, 1.4), "height": 0.9, "angle": angle})

## Round 3 kinds. Same piece formats, footprints under about
## 16 m so none needs the big-compound guard. A "dress" hint on a
## signature piece names its best/ultra dressing: windmill blades,
## forge coals, a dead tree, a mine mouth, a treehouse canopy, an
## observatory dome. The hint is data only; normal builds ignore
## it and the silhouette still reads from the pieces.

## A windmill: tapered stacked tower, door gap at the front, a
## switchback ramp to the top deck, blade cross on the front face
## at best and up.
static func _windmill(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var top := rng.randf_range(6.6, 7.4)
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(7.0, 7.0), "height": 1.0, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(5.6, 5.6), "height": top * 0.55, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(4.4, 4.4), "height": top, "angle": angle, "dress": "windmill"})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(5.6, 5.6), "height": top + 0.4, "angle": angle, "deck": true})
	for side in [-2.6, 2.6]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 3.4), angle),
			"angle": angle, "length": 1.8, "height": 3.2, "climbable": true})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(6.5, -1), angle),
		"size": Vector2(3.5, 3.5), "height": top * 0.5, "angle": angle})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(6.5, -7), angle),
		"angle": angle, "length": 9.0, "width": 2.4, "height": top * 0.5})
	var stage_two := _piece_at(anchor, Vector2(4.0, -0.2), angle)
	stage_two.y = top * 0.5
	data["ramps"].append({"at": stage_two,
		"angle": angle - PI * 0.5, "length": 5.5, "width": 2.4, "height": top * 0.5})
	_top_cover(data, anchor, Vector2(0, 2.4), angle, top + 0.4, 4.2)
	_top_cover(data, anchor, Vector2(-2.4, 0), angle, top + 0.4, 4.2, PI * 0.5)

## A forge: open-front shed under a roof deck, chimney stack at
## the back corner, anvil block and a coal bed inside.
static func _forge(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var roof := rng.randf_range(3.4, 3.8)
	data["walls"].append({"at": _piece_at(anchor, Vector2(0, -3.2), angle),
		"angle": angle, "length": 8.6, "height": roof, "climbable": true})
	for side in [-4.0, 4.0]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 0), angle),
			"angle": angle + PI * 0.5, "length": 7.0, "height": roof, "climbable": true})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(9.2, 7.6), "height": roof, "angle": angle, "deck": true})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(-3.2, -2.4), angle),
		"size": Vector2(1.4, 1.4), "height": roof + 1.8, "angle": angle, "dress": "forge_chimney"})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(1.6, -1.2), angle),
		"size": Vector2(1.8, 1.4), "height": 0.8, "angle": angle, "dress": "forge_coals"})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(-0.6, 0.6), angle),
		"size": Vector2(1.5, 0.9), "height": 0.95, "angle": angle})
	data["cover"].append({"at": _piece_at(anchor, Vector2(2.8, 1.8), angle),
		"angle": angle, "length": 3.0, "height": 0.9})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(0, -8.6), angle),
		"angle": angle, "length": 9.0, "width": 2.6, "height": roof})

## A graveyard: low wall ring with a gate gap, rows of headstone
## cover, a crypt slab, and a dead tree in the corner.
static func _graveyard(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var wall_h := rng.randf_range(1.1, 1.4)
	data["walls"].append({"at": _piece_at(anchor, Vector2(0, -6), angle),
		"angle": angle, "length": 12.6, "height": wall_h, "climbable": true})
	for side in [-6.0, 6.0]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 0), angle),
			"angle": angle + PI * 0.5, "length": 12.6, "height": wall_h, "climbable": true})
	for side in [-3.6, 3.6]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 6), angle),
			"angle": angle, "length": 5.4, "height": wall_h, "climbable": true})
	for row in [-3.4, -0.6, 2.2]:
		for col in [-4.2, -1.6, 1.6, 4.2]:
			if row == 2.2 and col == 4.2:
				continue
			data["cover"].append({"at": _piece_at(anchor, Vector2(col, row), angle),
				"angle": angle, "length": 0.95, "height": 1.15})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(3.6, 3.8), angle),
		"size": Vector2(3.2, 2.4), "height": 2.0, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(-4.6, -4.4), angle),
		"size": Vector2(0.9, 0.9), "height": 4.4, "angle": angle, "dress": "dead_tree"})

## A mine: hillside block with a deck over the tunnel mouth,
## support timbers at the entrance, rails and a cart out front.
static func _mine(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var hill_h := rng.randf_range(4.4, 5.2)
	data["platforms"].append({"at": _piece_at(anchor, Vector2(0, -3.5), angle),
		"size": Vector2(12.0, 6.0), "height": hill_h, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(0, 1.6), angle),
		"size": Vector2(6.4, 4.4), "height": 3.6, "angle": angle, "deck": true, "dress": "mine_mouth"})
	for side in [-2.9, 2.9]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 2.2), angle),
			"angle": angle + PI * 0.5, "length": 3.6, "height": 3.6, "climbable": true})
	for side in [-0.55, 0.55]:
		data["cover"].append({"at": _piece_at(anchor, Vector2(side, 6.2), angle),
			"angle": angle + PI * 0.5, "length": 5.6, "height": 0.32})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(0, 5.2), angle),
		"size": Vector2(1.7, 1.3), "height": 0.95, "angle": angle, "dress": "mine_cart"})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(-8.6, -3.5), angle),
		"angle": angle + PI * 0.5, "length": 9.0, "width": 2.6, "height": hill_h})

## A treehouse: trunk column, high deck with hut walls on it, a
## switchback ramp, and a rope bridge stub off the far edge.
static func _treehouse(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var deck_h := rng.randf_range(5.2, 5.8)
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(1.8, 1.8), "height": deck_h, "angle": angle, "dress": "treehouse_trunk"})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(7.6, 7.6), "height": deck_h, "angle": angle, "deck": true, "dress": "treehouse_deck"})
	for offset in [Vector2(0, -3.2), Vector2(-3.2, 0), Vector2(3.2, 0)]:
		var at := _piece_at(anchor, offset, angle)
		at.y = deck_h
		data["walls"].append({"at": at,
			"angle": angle if offset.y != 0.0 else angle + PI * 0.5,
			"length": 6.8, "height": 2.8, "climbable": true})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(6.8, -1), angle),
		"size": Vector2(3.5, 3.5), "height": deck_h * 0.5, "angle": angle})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(6.8, -7), angle),
		"angle": angle, "length": 9.0, "width": 2.4, "height": deck_h * 0.5})
	var stage_two := _piece_at(anchor, Vector2(4.4, -0.2), angle)
	stage_two.y = deck_h * 0.5
	data["ramps"].append({"at": stage_two,
		"angle": angle - PI * 0.5, "length": 5.2, "width": 2.4, "height": deck_h * 0.5})
	var bridge := _piece_at(anchor, Vector2(0, 6.4), angle)
	bridge.y = deck_h
	data["ramps"].append({"at": bridge,
		"angle": angle + PI, "length": 5.6, "width": 1.8, "height": 0.6})

## An observatory: stacked round-ish tower tiers, a top deck,
## dome and telescope at best and up, switchback ramp.
static func _observatory(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var top := rng.randf_range(6.2, 7.0)
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(8.0, 8.0), "height": 0.9, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(6.4, 6.4), "height": top * 0.55, "angle": angle + PI * 0.25})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(5.4, 5.4), "height": top, "angle": angle, "dress": "observatory"})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(6.6, 6.6), "height": top + 0.4, "angle": angle, "deck": true})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(6.8, -1), angle),
		"size": Vector2(3.5, 3.5), "height": top * 0.5, "angle": angle})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(6.8, -7), angle),
		"angle": angle, "length": 9.0, "width": 2.4, "height": top * 0.5})
	var stage_two := _piece_at(anchor, Vector2(4.4, -0.2), angle)
	stage_two.y = top * 0.5
	data["ramps"].append({"at": stage_two,
		"angle": angle - PI * 0.5, "length": 5.2, "width": 2.4, "height": top * 0.5})
	_top_cover(data, anchor, Vector2(0, 2.9), angle, top + 0.4, 5.0)
	_top_cover(data, anchor, Vector2(-2.9, 0), angle, top + 0.4, 5.0, PI * 0.5)


## Round 4 kinds, to 30 total. Same piece formats, footprints
## under about 16 m, ramp or climbable access to every deck.

## A pyramid: three stepped tiers, ramp up the front face to a
## summit slab with cover. Desert monument.
static func _pyramid(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var top := rng.randf_range(5.4, 6.2)
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(14.0, 14.0), "height": top * 0.34, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(10.0, 10.0), "height": top * 0.67, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(6.0, 6.0), "height": top, "angle": angle, "dress": "pyramid"})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(0, -9.5), angle),
		"angle": angle, "length": 8.0, "width": 3.0, "height": top * 0.67})
	var stage_two := _piece_at(anchor, Vector2(0, -4.2), angle)
	stage_two.y = top * 0.67
	data["ramps"].append({"at": stage_two,
		"angle": angle, "length": 4.4, "width": 2.6, "height": top * 0.33})
	_top_cover(data, anchor, Vector2(0, 2.4), angle, top, 4.4)
	for sx in [-5.6, 5.6]:
		data["cover"].append({"at": _piece_at(anchor, Vector2(sx, 6.2), angle),
			"angle": angle, "length": 2.6, "height": 1.1})

## An igloo: stacked snow tiers under a deck cap, entry tunnel
## walls, cover blocks around. Snow shelter.
static func _igloo(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var top := rng.randf_range(3.4, 3.9)
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(9.0, 9.0), "height": 1.1, "angle": angle})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(7.0, 7.0), "height": 2.2, "angle": angle + PI * 0.25})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(5.2, 5.2), "height": top, "angle": angle, "deck": true, "dress": "igloo"})
	for side in [-1.5, 1.5]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 5.4), angle),
			"angle": angle + PI * 0.5, "length": 3.6, "height": 2.0, "climbable": true})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(0, 5.4), angle),
		"size": Vector2(3.8, 3.8), "height": 3.3, "angle": angle, "deck": true})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(0, -8.2), angle),
		"angle": angle, "length": 7.6, "width": 2.4, "height": top})
	for sx in [-5.8, 5.8]:
		data["cover"].append({"at": _piece_at(anchor, Vector2(sx, 2.0), angle),
			"angle": angle + PI * 0.5, "length": 3.0, "height": 1.1})

## A dock: long deck on posts over open ground, crates and
## barrels at the end, ramp up. Reads as a pier anywhere.
static func _dock(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var deck_h := rng.randf_range(3.4, 3.8)
	data["platforms"].append({"at": _piece_at(anchor, Vector2(0, 1.5), angle),
		"size": Vector2(4.6, 13.0), "height": deck_h, "angle": angle, "deck": true, "dress": "dock"})
	for sx in [-1.9, 1.9]:
		for sz in [-3.6, 1.5, 6.2]:
			data["platforms"].append({"at": _piece_at(anchor, Vector2(sx, sz), angle),
				"size": Vector2(0.7, 0.7), "height": deck_h, "angle": angle})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(0, -8.6), angle),
		"angle": angle, "length": 7.4, "width": 2.6, "height": deck_h})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(-1.2, 6.4), angle),
		"size": Vector2(1.6, 1.6), "height": deck_h + 1.0, "angle": angle})
	_top_cover(data, anchor, Vector2(1.4, 6.8), angle, deck_h, 2.2, PI * 0.5)
	for sx in [-3.6, 3.6]:
		data["cover"].append({"at": _piece_at(anchor, Vector2(sx, -4.0), angle),
			"angle": angle + PI * 0.5, "length": 3.2, "height": 1.1})

## A silo: tall stacked cylinder-ish tower beside a low shed,
## switchback ramp to the cap deck. Farm landmark.
static func _silo(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var top := rng.randf_range(7.4, 8.2)
	data["platforms"].append({"at": _piece_at(anchor, Vector2(-2.6, 0), angle),
		"size": Vector2(5.6, 5.6), "height": top * 0.55, "angle": angle + PI * 0.25})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(-2.6, 0), angle),
		"size": Vector2(4.8, 4.8), "height": top, "angle": angle, "dress": "silo"})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(-2.6, 0), angle),
		"size": Vector2(5.8, 5.8), "height": top + 0.4, "angle": angle, "deck": true})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(3.8, 1.2), angle),
		"size": Vector2(5.4, 6.4), "height": 3.4, "angle": angle, "deck": true})
	for side in [1.4, 6.2]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 1.2), angle),
			"angle": angle + PI * 0.5, "length": 6.4, "height": 3.4, "climbable": true})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(3.8, -4.6), angle),
		"size": Vector2(3.4, 3.4), "height": top * 0.5, "angle": angle})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(3.8, -10.2), angle),
		"angle": angle, "length": 8.0, "width": 2.4, "height": top * 0.5})
	var stage_two := _piece_at(anchor, Vector2(0.4, -3.4), angle)
	stage_two.y = top * 0.5
	data["ramps"].append({"at": stage_two,
		"angle": angle - PI * 0.5, "length": 5.6, "width": 2.4, "height": top * 0.5})
	_top_cover(data, anchor, Vector2(-2.6, 2.4), angle, top + 0.4, 4.2)

## A chapel: nave walls under a roof deck, bell tower at the
## front corner, pew cover rows inside, ramp to the roof.
static func _chapel(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var roof := rng.randf_range(3.8, 4.3)
	for side in [-3.4, 3.4]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 0), angle),
			"angle": angle + PI * 0.5, "length": 11.0, "height": roof, "climbable": true})
	data["walls"].append({"at": _piece_at(anchor, Vector2(0, -5.5), angle),
		"angle": angle, "length": 7.4, "height": roof, "climbable": true})
	for side in [-2.6, 2.6]:
		data["walls"].append({"at": _piece_at(anchor, Vector2(side, 5.5), angle),
			"angle": angle, "length": 2.4, "height": roof, "climbable": true})
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(8.2, 12.2), "height": roof, "angle": angle, "deck": true, "dress": "chapel_roof"})
	data["platforms"].append({"at": _piece_at(anchor, Vector2(3.4, 5.6), angle),
		"size": Vector2(2.6, 2.6), "height": roof + 3.2, "angle": angle, "dress": "chapel_bell"})
	for row in [-3.4, -1.2, 1.0]:
		for sx in [-1.8, 1.8]:
			data["cover"].append({"at": _piece_at(anchor, Vector2(sx, row), angle),
				"angle": angle, "length": 2.4, "height": 0.95})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(-7.6, 0), angle),
		"angle": angle + PI * 0.5, "length": 8.4, "width": 2.4, "height": roof})

## An aqueduct: elevated channel deck on three arch piers,
## walkable top, ramp at one end, cover along the channel.
static func _aqueduct(rng: RandomNumberGenerator, data: Dictionary, anchor: Vector2, facing: float = NAN) -> void:
	var angle := _facing(rng, facing)
	var deck_h := rng.randf_range(4.6, 5.2)
	data["platforms"].append({"at": _piece_at(anchor, Vector2.ZERO, angle),
		"size": Vector2(15.0, 3.6), "height": deck_h, "angle": angle, "deck": true, "dress": "aqueduct"})
	for sx in [-6.0, 0.0, 6.0]:
		data["platforms"].append({"at": _piece_at(anchor, Vector2(sx, 0), angle),
			"size": Vector2(1.8, 3.0), "height": deck_h, "angle": angle})
	for sz in [-1.45, 1.45]:
		var at := _piece_at(anchor, Vector2(0, sz), angle)
		at.y = deck_h
		data["cover"].append({"at": at, "angle": angle + PI * 0.5,
			"length": 14.6, "height": 0.85})
	data["ramps"].append({"at": _piece_at(anchor, Vector2(-11.4, 0), angle),
		"angle": angle + PI * 0.5, "length": 8.2, "width": 2.4, "height": deck_h})
	for sx in [-3.0, 3.0]:
		data["cover"].append({"at": _piece_at(anchor, Vector2(sx, 3.4), angle),
			"angle": angle, "length": 3.0, "height": 1.1})

## A cluster of resources: a type (wood or stone) and a list of positions.
static func _cluster(rng: RandomNumberGenerator, at: Vector2, type: String, count: int) -> Dictionary:
	var points := []
	for i in range(count):
		points.append(Vector3(at.x + rng.randf_range(-4.0, 4.0), 0.8, at.y + rng.randf_range(-4.0, 4.0)))
	return {"type": type, "points": points}

## A point inside a zone, on the floor.
static func _point_in_zone(rng: RandomNumberGenerator, origin: Vector2, zone: float) -> Vector3:
	return Vector3(origin.x + rng.randf_range(4.0, zone - 4.0), 1.0, origin.y + rng.randf_range(4.0, zone - 4.0))

## A standalone ramp piece. Dead maker: nothing calls _ramp(),
## _platform(), or _wall(); structures append their pieces directly.
static func _ramp(rng: RandomNumberGenerator, origin: Vector2, zone: float) -> Dictionary:
	var at := Vector3(origin.x + rng.randf_range(6.0, zone - 14.0), 0.0, origin.y + rng.randf_range(6.0, zone - 14.0))
	var angle := rng.randf_range(0.0, TAU)
	var height := rng.randf_range(1.5, 2.5)
	return {"at": at, "angle": angle, "length": 10.0, "width": 3.0, "height": height}

## A jump platform: a raised flat area to jump onto. It has a position
## and a size, and a height.
static func _platform(rng: RandomNumberGenerator, origin: Vector2, zone: float) -> Dictionary:
	var at := Vector3(origin.x + rng.randf_range(6.0, zone - 10.0), 0.0, origin.y + rng.randf_range(6.0, zone - 10.0))
	var height := rng.randf_range(1.5, 3.0)
	return {"at": at, "size": Vector2(rng.randf_range(3.0, 5.0), rng.randf_range(3.0, 5.0)), "height": height}

## Cover: a low wall to hide behind. It has a position, a length, and a height.
static func _cover(rng: RandomNumberGenerator, origin: Vector2, zone: float) -> Dictionary:
	var at := Vector3(origin.x + rng.randf_range(4.0, zone - 8.0), 0.0, origin.y + rng.randf_range(4.0, zone - 8.0))
	var angle := rng.randf_range(0.0, TAU)
	return {"at": at, "angle": angle, "length": rng.randf_range(3.0, 6.0), "height": 0.9}

## A wall: tall and climbable. A wall is a structure, and unless it is
## stairs, a ramp, or jump-over-able, it is climbable, so a body with
## can_climb can scale it instead of getting stuck behind it. The
## climbable flag stays in the data so the builder knows to join the
## "climbable" group.
static func _wall(rng: RandomNumberGenerator, origin: Vector2, zone: float, climbable: bool) -> Dictionary:
	var at := Vector3(origin.x + rng.randf_range(4.0, zone - 10.0), 0.0, origin.y + rng.randf_range(4.0, zone - 10.0))
	var angle := rng.randf_range(0.0, TAU)
	return {"at": at, "angle": angle, "length": rng.randf_range(4.0, 8.0), "height": rng.randf_range(3.0, 5.0), "climbable": climbable}

## Build the nodes for a platform dictionary, as children of
## `parent`. The floor is a big flat box with a tinted quad per
## zone. Ramps are sloped boxes. Platforms are raised flat boxes
## and every one joins the "climbable" group. Cover and walls are
## upright boxes; a climbable wall joins the group. Clusters and
## spawns are not built here; built["clusters"] stays empty and
## the game builds trees, rocks, and bodies from the data.
## With a terrain (terrain_for), the flat floor and tint quads
## are replaced by the heightmap ground, mesh and collision from
## identical samples, and scatter/trees/ore root on sampled
## heights. Structure pieces keep authored heights because pads
## flatten their ground to 0. Null terrain is the flat fallback,
## byte-for-byte the historical build.
## Resumable build: build_begin/build_step turn data into
## nodes one piece per step, in the exact order build()
## always did, so a transition can spread the work across
## ticks behind the loading cover. build() is the
## synchronous loop over the same steps; farm and other
## one-shot callers see identical nodes in identical order.
static func build_begin(parent: Node, data: Dictionary,
		terrain: RefCounted = null) -> Dictionary:
	_light_count = 0
	_smoke_count = 0
	_sparkle_count = 0
	# Cache across acts, bounded: unique sizes cannot grow forever.
	if _mesh_cache.size() > 512: _mesh_cache.clear()
	if _glow_cache.size() > 256: _glow_cache.clear()
	if _ghost_cache.size() > 256: _ghost_cache.clear()
	return {"parent": parent, "data": data, "terrain": terrain,
		"built": {"walls": [], "ramps": [], "platforms": [],
			"cover": [], "clusters": [], "ground": [],
			"scatter": []},
		"phase": 0, "index": 0, "scatter_state": {},
		"done": false}

## One build piece per call; true when the build is complete
## and state["built"] holds the same Dictionary build()
## returns. A late call after finishing is done,
## not a second build.
static func build_step(state: Dictionary) -> bool:
	if bool(state.get("done", false)):
		return true
	var parent: Node = state["parent"]
	var data: Dictionary = state["data"]
	var terrain: RefCounted = state["terrain"]
	var built: Dictionary = state["built"]
	var index: int = int(state["index"])
	match int(state["phase"]):
		0: # ground (skipped whole when no_ground)
			var size: float = data["size"]
			if bool(data.get("no_ground", false)):
				pass
			elif terrain != null:
				# Textured heightmap ground: biome texture
				# triplanar over the mesh, vertex colours
				# carry biome tint and hill shade.
				var biome0: String = str(data.get("biome", "meadow"))
				if not BIOMES.has(biome0):
					biome0 = "meadow"
				var gmat: StandardMaterial3D = Textures.material(
					_ground_kind(biome0), Color.WHITE, 0.08).duplicate()
				gmat.vertex_color_use_as_albedo = true
				var ground_body: Node = terrain.build(parent, gmat)
				ground_body.name = "ProcHeightmap"
				built["ground"].append(ground_body)
			else:
				var floor := _box(parent, Vector3(0, -0.5, 0), Vector3(size, 1.0, size), Color(0.35, 0.5, 0.35))
				floor.name = "ProcFloor"
				built["ground"].append(floor)
				# A thin tinted quad over each zone, all four
				# in the one stage biome's ground colour, so
				# the platform reads as one place.
				var half := size * 0.5
				var zone := size * 0.5
				var origins := [Vector2(-half, -half), Vector2(0, -half), Vector2(-half, 0), Vector2(0, 0)]
				for z in range(4):
					var biome: String = str(data["biomes"].get(z, "meadow"))
					var ground: Color = BIOMES[biome]["ground"]
					# Real ground texture per biome, tiled wide
					# (one repeat about every 12 m) so it reads
					# as ground variation at 120 m instead of
					# shimmering.
					var tint := _box(parent, Vector3(origins[z].x + zone * 0.5, 0.02, origins[z].y + zone * 0.5), Vector3(zone, 0.05, zone), ground, _ground_kind(biome), 0.08)
					tint.name = "ProcBiome_" + biome
					built["ground"].append(tint)
			state["phase"] = 1
			state["index"] = 0
			return false
		1: # ramps, one per step
			if index >= data["ramps"].size():
				state["phase"] = 2
				state["index"] = 0
				return false
			var ramp: Dictionary = data["ramps"][index]
			var node := _ramp_node(parent, ramp)
			_dress_ramp(node, ramp)
			built["ramps"].append(node)
			state["index"] = index + 1
			return false
		2: # platforms, one per step
			if index >= data["platforms"].size():
				state["phase"] = 3
				state["index"] = 0
				return false
			var plat: Dictionary = data["platforms"][index]
			# A deck platform is a slab at its height, walkable
			# under (hut roof, gate lintel). Every other
			# platform is the solid block it always was.
			var deck: bool = bool(plat.get("deck", false))
			var box_h: float = 0.4 if deck else plat["height"]
			var centre_y: float = plat["height"] - 0.2 if deck else plat["height"] * 0.5
			var node := _box(parent, Vector3(plat["at"].x, centre_y, plat["at"].z), Vector3(plat["size"].x, box_h, plat["size"].y), _tone(plat, Color(0.5, 0.5, 0.55), 0.85), _surface(plat))
			node.name = "ProcPlatform"
			# A platform is a structure, and unless it is
			# stairs, a ramp, or jump-over-able, it is
			# climbable. A rabbit that jumps up there is
			# reachable by climbing, not a target to give up on.
			node.add_to_group("climbable")
			node.rotation.y = float(plat.get("angle", 0.0))
			_dress_platform(node, plat)
			built["platforms"].append(node)
			state["index"] = index + 1
			return false
		3: # cover, one per step
			if index >= data["cover"].size():
				state["phase"] = 4
				state["index"] = 0
				return false
			var c: Dictionary = data["cover"][index]
			var node := _wall_node(parent, c["at"], c["angle"], c["length"], c["height"], false, _tone(c, Color(0.4, 0.4, 0.45), 0.6), _surface(c))
			node.name = "ProcCover"
			_dress_wall(node, c)
			built["cover"].append(node)
			state["index"] = index + 1
			return false
		4: # walls, one per step
			if index >= data["walls"].size():
				state["phase"] = 5
				state["index"] = 0
				return false
			var w: Dictionary = data["walls"][index]
			var node := _wall_node(parent, w["at"], w["angle"], w["length"], w["height"], bool(w["climbable"]), _tone(w, Color(0.7, 0.6, 0.5), 1.0 if bool(w["climbable"]) else 0.6), _surface(w))
			node.name = "ProcWallClimb" if bool(w["climbable"]) else "ProcWallSolid"
			_dress_wall(node, w)
			built["walls"].append(node)
			state["index"] = index + 1
			return false
		5: # scatter (never when no_ground: caller runs its own)
			if bool(data.get("no_ground", false)):
				state["done"] = true
				return true
			if (state["scatter_state"] as Dictionary).is_empty():
				var scatter_root := Node3D.new()
				scatter_root.name = "ProcScatter"
				parent.add_child(scatter_root)
				state["scatter_root"] = scatter_root
				state["scatter_state"] = _scatter_begin(
					scatter_root, data, terrain)
				return false
			if not _scatter_step(state["scatter_state"], 16):
				return false
			state["phase"] = 6
			return false
		6:
			_ore_veins(state["scatter_root"], data, terrain)
			state["phase"] = 7
			return false
		_:
			_trees(state["scatter_root"], data, terrain)
			built["scatter"].append(state["scatter_root"])
			state["done"] = true
			return true

static func build(parent: Node, data: Dictionary, terrain: RefCounted = null) -> Dictionary:
	var state := build_begin(parent, data, terrain)
	while not build_step(state):
		pass
	return state["built"]

## A ramp as a sloped box, rotated around the Y axis by its angle and
## tilted up by its height over its length.
static func _ramp_node(parent: Node, ramp: Dictionary) -> Node3D:
	var node := StaticBody3D.new()
	node.name = "ProcRamp"
	node.position = ramp["at"]
	node.rotation.y = float(ramp["angle"])
	var length: float = ramp["length"]
	var height: float = ramp["height"]
	# Slope length, not horizontal length: with the box cut to
	# the horizontal length both ends floated, bottom above the
	# roof it starts on, top below the deck it reaches (Micheal
	# spotted the gap). Cut to the hypotenuse, the ends land
	# exactly at at.y and at.y + height.
	var slope := sqrt(length * length + height * height)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(float(ramp["width"]), 0.3, slope)
	mesh.mesh = box
	mesh.material_override = Textures.material("plank", _tone(ramp, Color(0.6, 0.55, 0.45), 1.1))
	mesh.position = Vector3(0, height * 0.5, 0)
	mesh.rotation.x = -atan2(height, length)
	node.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(float(ramp["width"]), 0.3, slope)
	shape.shape = box_shape
	shape.position = mesh.position
	shape.rotation.x = mesh.rotation.x
	node.add_child(shape)
	parent.add_child(node)
	return node

## An upright wall (or cover) as a box, rotated around Y by its angle.
static func _wall_node(parent: Node, at: Vector3, angle: float, length: float, height: float, climbable: bool, color: Color, surface: String) -> Node3D:
	var node := StaticBody3D.new()
	node.position = Vector3(at.x, at.y + height * 0.5, at.z)
	node.rotation.y = angle
	if climbable:
		node.add_to_group("climbable")
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(length, height, 0.5)
	mesh.mesh = box
	mesh.material_override = Textures.material(surface, color)
	node.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(length, height, 0.5)
	shape.shape = box_shape
	node.add_child(shape)
	parent.add_child(node)
	return node

## A plain box (floor or platform) with a collision shape.
static func _box(parent: Node, at: Vector3, size: Vector3, color: Color, surface: String = "ground", tex_scale: float = 0.5) -> Node3D:
	var node := StaticBody3D.new()
	node.position = at
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = Textures.material(surface, color, tex_scale)
	node.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	node.add_child(shape)
	parent.add_child(node)
	return node

static func _tone(piece: Dictionary, fallback: Color, shade: float) -> Color:
	var biome: String = str(piece.get("biome", ""))
	var base: Color = BIOMES[biome]["stone_color"] if BIOMES.has(biome) else fallback
	return Color(base.r * shade, base.g * shade, base.b * shade)

## Structure surface per biome. The mix is picked by a hash of the
## piece itself, so the same piece always builds the same surface
## and the piece data never changes to carry the choice.
static func _surface(piece: Dictionary) -> String:
	var biome: String = str(piece.get("biome", ""))
	if not BIOMES.has(biome):
		return "brick"
	var third := _piece_hash(piece) % 3 == 0
	match biome:
		"forest": return "bark" if third else "plank"
		"desert": return "stone" if third else "brick"
		"snow": return "stone" if third else "block"
		"meadow": return "cobble" if third else "stone"
	return str(BIOMES[biome]["surface"])

## Ground texture per biome, for the zone tint quads.
static func _ground_kind(biome: String) -> String:
	match biome:
		"forest", "meadow": return "grass"
		"desert": return "sand"
		"snow": return "snow"
	return "ground"

## A stable hash of a piece's placement. Dressing and surface
## choices key off this, never off rng or instance ids, so the
## same data builds the same world every time.
static func _piece_hash(piece: Dictionary) -> int:
	var at: Vector3 = piece.get("at", Vector3.ZERO)
	return absi(hash("%s|%s|%s|%s" % [snappedf(at.x, 0.01), snappedf(at.y, 0.01),
		snappedf(at.z, 0.01), snappedf(float(piece.get("angle", 0.0)), 0.001)]))

## Visual dressing. Trim only: no collision, no shadow casting,
## shared cached meshes. A generated world carries roughly 160
## to 210 dressing meshes plus 70 scatter, on top of its pieces
## (285 to 344 meshes total across the four biomes, measured).

static var _mesh_cache := {}

static func _cached_box(size: Vector3) -> BoxMesh:
	var key := "box|%s|%s|%s" % [snappedf(size.x, 0.01), snappedf(size.y, 0.01), snappedf(size.z, 0.01)]
	if not _mesh_cache.has(key):
		var box := BoxMesh.new()
		box.size = size
		_mesh_cache[key] = box
	return _mesh_cache[key]

static func _cached_ball(radius: float) -> SphereMesh:
	var key := "ball|%s" % snappedf(radius, 0.01)
	if not _mesh_cache.has(key):
		var ball := SphereMesh.new()
		ball.radius = radius
		ball.height = radius * 2.0
		ball.radial_segments = 8
		ball.rings = 4
		_mesh_cache[key] = ball
	return _mesh_cache[key]

static func _cached_cone(radius: float, height: float) -> CylinderMesh:
	var key := "cone|%s|%s" % [snappedf(radius, 0.01), snappedf(height, 0.01)]
	if not _mesh_cache.has(key):
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = radius
		cone.height = height
		cone.radial_segments = 7
		_mesh_cache[key] = cone
	return _mesh_cache[key]

static func _cached_barrel() -> CylinderMesh:
	if not _mesh_cache.has("barrel"):
		var barrel := CylinderMesh.new()
		barrel.top_radius = 0.3
		barrel.bottom_radius = 0.34
		barrel.height = 0.85
		barrel.radial_segments = 10
		_mesh_cache["barrel"] = barrel
	return _mesh_cache["barrel"]

## One piece of trim as a child of `parent`, in parent-local space.
static func _trim(parent: Node, mesh: Mesh, at: Vector3, color: Color, surface: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Textures.material(surface, color)
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

## Capstone strip along the top of a wall or cover, and end posts
## (plus a post every few metres on long walls). The capstone tone
## is lighter or darker by piece hash, so a run of cover does not
## read as one stamped part. Ring segments get this for free,
## they are cover pieces.
static func _dress_wall(node: Node3D, piece: Dictionary) -> void:
	var length: float = piece["length"]
	var height: float = piece["height"]
	var base := _tone(piece, Color(0.55, 0.5, 0.45), 0.8)
	var surface := _surface(piece)
	var cap_tone := base.lightened(0.18) if _piece_hash(piece) % 2 == 0 else base.darkened(0.22)
	_trim(node, _cached_box(Vector3(length + 0.24, 0.14, 0.72)),
		Vector3(0, height * 0.5 + 0.07, 0), cap_tone, surface)
	var posts := maxi(2, int(length / 6.0) + 1)
	for i in posts:
		var x := -length * 0.5 + 0.18 + (length - 0.36) * float(i) / float(posts - 1)
		_trim(node, _cached_box(Vector3(0.34, height + 0.1, 0.66)),
			Vector3(x, 0, 0), base.darkened(0.15), surface)
	if _at_least_best():
		_best_wall(node, piece, base, surface)
	if _at_least_ultra():
		_ultra_wall(node, piece)
	if quality == "maximum":
		_maximum_wall(node, piece)

## Edge trim band near the top of a platform, corner posts on
## larger solid decks. The band sits below the deck surface, so
## feet on the deck never clip it; on a deck slab it is the fascia.
static func _dress_platform(node: Node3D, plat: Dictionary) -> void:
	var size: Vector2 = plat["size"]
	var height: float = plat["height"]
	var deck: bool = bool(plat.get("deck", false))
	var base := _tone(plat, Color(0.5, 0.5, 0.55), 0.85)
	var surface := _surface(plat)
	var band_y := (height - 0.35) - (height - 0.2 if deck else height * 0.5)
	var band_tone := base.lightened(0.15) if _piece_hash(plat) % 2 == 0 else base.darkened(0.2)
	_trim(node, _cached_box(Vector3(size.x + 0.24, 0.22, size.y + 0.24)),
		Vector3(0, band_y, 0), band_tone, surface)
	if not deck and size.x >= 4.0 and size.y >= 4.0 and height >= 1.2:
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_trim(node, _cached_box(Vector3(0.36, height, 0.36)),
					Vector3(sx * (size.x * 0.5 - 0.18), 0, sz * (size.y * 0.5 - 0.18)),
					base.darkened(0.15), surface)
	if _at_least_best():
		_best_platform(node, plat, base, surface)
	if _at_least_ultra():
		_ultra_platform(node, plat)
	if quality == "maximum":
		_maximum_platform(node, plat)

## Edge beams along both sides of a ramp, following the slope,
## and support posts under the high end reaching the ground.
static func _dress_ramp(node: Node3D, ramp: Dictionary) -> void:
	var length: float = ramp["length"]
	var width: float = ramp["width"]
	var height: float = ramp["height"]
	var base_y: float = ramp["at"].y
	var tone := _tone(ramp, Color(0.6, 0.55, 0.45), 0.8)
	var surface := _surface(ramp)
	for side in [-1.0, 1.0]:
		var beam := _trim(node, _cached_box(Vector3(0.22, 0.3, length)),
			Vector3(side * (width * 0.5 - 0.11), height * 0.5 + 0.24, 0), tone, surface)
		beam.rotation.x = -atan2(height, length)
	# Underside height at the post line, above the ramp base.
	var under := height * (0.5 + (length * 0.5 - 0.9) / length) - 0.2
	var post_h := base_y + under
	if post_h < 0.4:
		return
	for side in [-1.0, 1.0]:
		_trim(node, _cached_box(Vector3(0.3, post_h, 0.3)),
			Vector3(side * (width * 0.5 - 0.3), under - post_h * 0.5, length * 0.5 - 0.9),
			tone.darkened(0.15), surface)


## Best-quality dressing layer. Everything here is visual only:
## no collision, no shadow casting, no light nodes (a glowing
## tip is emissive material, not a light, so it costs no frame
## time beyond the mesh). Placement keys off the piece hash, so
## the same data dresses the same way every build. Budget: a
## generated world grows from roughly 300 meshes to roughly 400,
## under 1.8x normal, measured in the round-2 check.

const BANNER_COLORS := [Color(0.78, 0.22, 0.2), Color(0.2, 0.38, 0.8),
	Color(0.88, 0.66, 0.2), Color(0.5, 0.3, 0.72), Color(0.16, 0.6, 0.55)]

static var _glow_cache := {}

static func _glow_material(color: Color) -> StandardMaterial3D:
	var key := color.to_html() + "|" + lighting
	if not _glow_cache.has(key):
		var mat: StandardMaterial3D = Textures.material("cloth", color, 2.0, false).duplicate()
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.025 if lighting == "day" else 0.18
		_glow_cache[key] = mat
	return _glow_cache[key]

static func _glow_trim(parent: Node, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _glow_material(color)
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

## A banner on a post: the cloth hangs beside the post top.
## `ground_y` is parent-local ground, `top_y` the post top.
static func _banner(parent: Node, at: Vector3, ground_y: float, top_y: float, h: int) -> void:
	var post_h := top_y - ground_y
	_trim(parent, _cached_box(Vector3(0.09, post_h, 0.09)),
		Vector3(at.x, ground_y + post_h * 0.5, at.z), Color(0.35, 0.26, 0.18), "bark")
	var cloth := _trim(parent, _cached_box(Vector3(0.62, 0.95, 0.05)),
		Vector3(at.x + 0.36, top_y - 0.55, at.z), BANNER_COLORS[h % BANNER_COLORS.size()], "cloth")
	cloth.add_to_group("sway")
	cloth.set_meta("phase", float(h % 17) * 0.8)

static var _light_count := 0

## Real light only at dusk/night, capped count, short range:
## day stages pay nothing, night structures glow for real.
static var _sparkle_count := 0
static func _sparkle(parent: Node, at: Vector3) -> void:
	if _sparkle_count >= 12:
		return
	_sparkle_count += 1
	var particles := GPUParticles3D.new()
	particles.amount = 6
	particles.lifetime = 0.7
	particles.preprocess = 0.9
	particles.local_coords = true
	particles.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 35.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0, -0.6, 0)
	pm.scale_min = 0.05
	pm.scale_max = 0.12
	pm.color = Color(1.0, 0.75, 0.3, 0.95)
	particles.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var qmat := StandardMaterial3D.new()
	qmat.albedo_color = Color(1.0, 0.75, 0.3, 0.95)
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = qmat
	particles.draw_pass_1 = quad
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.position = at
	parent.add_child(particles)

static func _night_light(parent: Node, at: Vector3) -> void:
	if lighting == "day" or _light_count >= 12:
		return
	_light_count += 1
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = Color(1.0, 0.65, 0.3)
	light.light_energy = 1.1 if lighting == "night" else 0.6
	light.omni_range = 6.0
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	light.set("distance_fade_enabled", true)
	light.set("distance_fade_begin", 20.0)
	light.set("distance_fade_length", 8.0)
	parent.add_child(light)

## A torch post with a teardrop flame: orange outer,
## yellow heart, red core in the center (Micheal
## 2026-12-20, fire not a lava lamp).
static func _torch(parent: Node, at: Vector3, ground_y: float) -> void:
	_trim(parent, _cached_box(Vector3(0.09, 1.4, 0.09)),
		Vector3(at.x, ground_y + 0.7, at.z), Color(0.32, 0.24, 0.16), "bark")
	var tip := Vector3(at.x, ground_y + 1.62, at.z)
	_glow_trim(parent, _cached_cone(0.13, 0.42), tip,
		Color(1.0, 0.42, 0.06))
	_glow_trim(parent, _cached_cone(0.085, 0.30),
		tip + Vector3(0, -0.04, 0), Color(1.0, 0.82, 0.28))
	_glow_trim(parent, _cached_cone(0.05, 0.20),
		tip + Vector3(0, -0.09, 0), Color(0.92, 0.12, 0.04))
	_night_light(parent, Vector3(at.x, ground_y + 1.6, at.z))

## Best layer on a wall or cover: battlement teeth on long tall
## walls (fort, keep), a banner on some tall walls, a torch at
## the end of some pieces. Hash picks which, so a street of
## cover does not sprout a torch on every segment.
static func _best_wall(node: Node3D, piece: Dictionary, base: Color, surface: String) -> void:
	var length: float = piece["length"]
	var height: float = piece["height"]
	var h := _piece_hash(piece)
	if height >= 3.0 and length >= 9.0:
		var teeth := mini(8, int(length / 2.2))
		for i in teeth:
			var x := -length * 0.5 + length * (float(i) + 0.5) / float(teeth)
			_trim(node, _cached_box(Vector3(0.7, 0.55, 0.6)),
				Vector3(x, height * 0.5 + 0.4, 0), base, surface)
	if height >= 3.0 and h % 2 == 0:
		_banner(node, Vector3(-length * 0.5 + 0.5, 0, 0.55),
			-height * 0.5, height * 0.5 + 1.5, h)
	if h % 3 == 0:
		_torch(node, Vector3(length * 0.5 - 0.4, 0, 0.6), -height * 0.5)

## Best layer on a platform: awning for market stalls, lamp
## room on a lighthouse tower, ridge beam on big roof decks,
## banner on tall decks, crates and a barrel beside solid
## platforms big enough to have a beside.
static func _best_platform(node: Node3D, plat: Dictionary, base: Color, surface: String) -> void:
	var size: Vector2 = plat["size"]
	var height: float = plat["height"]
	var deck: bool = bool(plat.get("deck", false))
	var h := _piece_hash(plat)
	var origin_y := height - 0.2 if deck else height * 0.5
	var ground_y := -origin_y
	match str(plat.get("dress", "")):
		"windmill":
			# Blade cross on the front face, angled like it just
			# turned. Static; rotation is an effects lane.
			var hub := Vector3(0, height * 0.5 - 0.9, size.y * 0.5 + 0.5)
			_trim(node, _cached_ball(0.3), hub, Color(0.35, 0.26, 0.18), "bark")
			for i in 4:
				var blade := _trim(node, _cached_box(Vector3(0.55, 3.4, 0.07)),
					hub, Color(0.88, 0.84, 0.74), "cloth")
				blade.rotation_degrees = Vector3(0, 0, 22.0 + i * 90.0)
				blade.position = hub + Vector3(sin(deg_to_rad(22.0 + i * 90.0)), cos(deg_to_rad(22.0 + i * 90.0)), 0) * 1.55
			return
		"observatory":
			var dome := _trim(node, _cached_ball(size.x * 0.54),
				Vector3(0, height * 0.5 + 0.35, 0), Color(0.42, 0.5, 0.62), "metal")
			dome.scale = Vector3(1.0, 0.62, 1.0)
			var scope := _trim(node, _cached_box(Vector3(0.42, 0.42, 2.6)),
				Vector3(0.7, height * 0.5 + 1.15, -0.9), Color(0.62, 0.65, 0.7), "metal")
			scope.rotation_degrees = Vector3(-38, 24, 0)
			return
		"treehouse_trunk":
			for offset in [Vector3(0, 0.9, 0), Vector3(-1.7, 0.3, 0.6), Vector3(1.7, 0.35, -0.5), Vector3(0.4, 0.25, 1.7)]:
				var canopy := _trim(node, _cached_ball(1.9),
					Vector3(offset.x, height * 0.5 + offset.y, offset.z),
					Color(0.3, 0.52, 0.26), "leaf")
				canopy.scale = Vector3(1.0, 0.72, 1.0)
			return
		"dead_tree":
			for i in 4:
				var branch := _trim(node, _cached_box(Vector3(0.14, 1.9, 0.14)),
					Vector3(0, height * 0.5 - 0.5, 0), Color(0.3, 0.26, 0.22), "bark")
				branch.rotation_degrees = Vector3(38.0 + i * 12.0, i * 90.0, 0)
				branch.position += Vector3(sin(deg_to_rad(i * 90.0)), 0.55, cos(deg_to_rad(i * 90.0))) * 0.7
			return
		"mine_mouth":
			# The dark tunnel mouth under the deck, framed in
			# timbers. A flat dark box reads as depth.
			_trim(node, _cached_box(Vector3(3.6, 3.1, 0.18)),
				Vector3(0, -height + 1.62, size.y * 0.5 - 0.75), Color(0.05, 0.05, 0.07), "stone")
			for sx in [-2.0, 2.0]:
				_trim(node, _cached_box(Vector3(0.34, 3.4, 0.34)),
					Vector3(sx, -height + 1.7, size.y * 0.5 - 0.45), Color(0.4, 0.3, 0.2), "bark")
			_trim(node, _cached_box(Vector3(4.4, 0.36, 0.36)),
				Vector3(0, -0.35, size.y * 0.5 - 0.45), Color(0.4, 0.3, 0.2), "bark")
			return
		"forge_coals":
			for i in 4:
				_glow_trim(node, _cached_ball(0.2),
					Vector3(-0.5 + (i % 2) * 1.0, height * 0.5 + 0.1, -0.3 + (i / 2) * 0.6),
					Color(1.0, 0.55, 0.16))
			return
	if str(plat.get("dress", "")) == "awning":
		var cloth: Color = BANNER_COLORS[h % BANNER_COLORS.size()]
		var awning := _trim(node, _cached_box(Vector3(size.x + 0.5, 0.08, size.y + 0.7)),
			Vector3(0, height * 0.5 + 1.25, 0), cloth, "cloth")
		awning.rotation.x = 0.32
		for sx in [-1.0, 1.0]:
			_trim(node, _cached_box(Vector3(0.08, 2.2, 0.08)),
				Vector3(sx * (size.x * 0.5 + 0.1), ground_y + 1.1, size.y * 0.5 + 0.25),
				Color(0.35, 0.26, 0.18), "bark")
		return
	if height >= 7.5 and not deck:
		# Lamp room on the tower top: four posts, a cap, and
		# the lamp itself glowing. The top deck slab sits just
		# above this, so the room reads through its edge.
		var top := height * 0.5
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_trim(node, _cached_box(Vector3(0.12, 1.5, 0.12)),
					Vector3(sx * 1.1, top + 1.15, sz * 1.1), base.darkened(0.2), "metal")
		_trim(node, _cached_cone(1.7, 0.9), Vector3(0, top + 2.35, 0),
			Color(0.25, 0.25, 0.3), "metal")
		_glow_trim(node, _cached_ball(0.55), Vector3(0, top + 1.2, 0),
			Color(1.0, 0.85, 0.45))
		return
	if deck and size.x >= 6.0 and size.y >= 6.0:
		# Ridge beam along the longer axis of a roof deck
		# (hut, barn, keep). Gate lintels are too narrow.
		var along_x := size.x >= size.y
		var beam_size := Vector3(size.x * 0.92, 0.28, 0.34) if along_x else Vector3(0.34, 0.28, size.y * 0.92)
		_trim(node, _cached_box(beam_size), Vector3(0, 0.48, 0),
			base.darkened(0.25), "bark")
	if height >= 4.0 and h % 2 == 0:
		_banner(node, Vector3(size.x * 0.5 - 0.4, 0, size.y * 0.5 - 0.4),
			origin_y - height, origin_y + 1.6, h)
	if not deck and size.x >= 3.5 and size.y >= 3.5 and h % 3 != 0:
		var z_off := (float(h % 100) / 100.0 - 0.5) * (size.y - 1.4)
		_trim(node, _cached_box(Vector3(0.85, 0.85, 0.85)),
			Vector3(size.x * 0.5 + 0.75, ground_y + 0.43, z_off),
			Color(0.55, 0.42, 0.28), "plank")
		_trim(node, _cached_barrel(),
			Vector3(-size.x * 0.5 - 0.7, ground_y + 0.43, -z_off),
			Color(0.48, 0.34, 0.2), "bark")

## Ultra dressing layer, on top of best. Same rules: visual only,
## no collision, no shadows, no light nodes. Glow is emissive
## material; smoke and the lighthouse beam are translucent ghost
## material. Placement keys off the piece hash and dress hints.

static var _ghost_cache := {}

static func _ghost_material(color: Color, alpha: float, additive: bool) -> StandardMaterial3D:
	var key := color.to_html() + "|" + lighting + "|" + str(alpha) + "|" + str(additive)
	if not _ghost_cache.has(key):
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(color.r, color.g, color.b, alpha)
		_ghost_cache[key] = mat
	return _ghost_cache[key]

static func _ghost_trim(parent: Node, mesh: Mesh, at: Vector3, color: Color, alpha: float, additive: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _ghost_material(color, alpha, additive)
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

static func _lantern(parent: Node, at: Vector3) -> void:
	_trim(parent, _cached_box(Vector3(0.04, 0.4, 0.04)), at + Vector3(0, 0.2, 0),
		Color(0.25, 0.2, 0.16), "bark")
	_glow_trim(parent, _cached_ball(0.09), at, Color(1.0, 0.72, 0.3))
	_night_light(parent, at)

## Animated chimney/campfire smoke and flame: rising particle
## puffs, flickering fire below. Cap keeps crowds cheap.
static var _smoke_count := 0
static func _smoke(parent: Node, at: Vector3, h: int) -> void:
	if _smoke_count >= 8:
		return
	_smoke_count += 1
	for spec in [[Color(0.85, 0.87, 0.9, 0.26), 0.9, 2.6, 0.34], [Color(1.0, 0.55, 0.15, 0.26), 0.12, 0.22, 0.043], [Color(1.0, 0.72, 0.25, 0.8), 0.9, 1.2, 0.03]]:
		var particles := GPUParticles3D.new()
		particles.amount = 10
		particles.lifetime = float(spec[2])
		particles.preprocess = float(spec[2])
		particles.local_coords = true
		particles.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 6, 6))
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.15, 1, 0)
		pm.spread = 14.0
		pm.initial_velocity_min = float(spec[1]) * 0.8
		pm.initial_velocity_max = float(spec[1]) * 1.25
		pm.gravity = Vector3.ZERO
		pm.scale_min = float(spec[3]) * 0.7
		pm.scale_max = float(spec[3]) * 1.5
		pm.color = spec[0]
		particles.process_material = pm
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var qmat := StandardMaterial3D.new()
		qmat.albedo_color = spec[0]
		qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		quad.material = qmat
		particles.draw_pass_1 = quad
		particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		particles.position = at
		parent.add_child(particles)

## Ultra layer on a wall or cover: glowing windows and ivy on
## tall walls, hanging lanterns, arena banner cloth on the ring.
static func _ultra_wall(node: Node3D, piece: Dictionary) -> void:
	var length: float = piece["length"]
	var height: float = piece["height"]
	var h := _piece_hash(piece)
	if height >= 3.0 and length >= 4.0 and h % 2 == 0:
		for sx in [-0.28, 0.28]:
			_glow_trim(node, _cached_box(Vector3(0.62, 0.85, 0.08)),
				Vector3(length * sx, height * 0.12, 0.29), Color(1.0, 0.78, 0.42))
			_trim(node, _cached_box(Vector3(0.72, 0.1, 0.1)),
				Vector3(length * sx, height * 0.12 + 0.48, 0.29), Color(0.35, 0.26, 0.18), "bark")
	if height >= 2.6 and h % 3 == 1:
		for i in 3:
			var ivy := _trim(node, _cached_ball(0.42),
				Vector3(-length * 0.32 + i * length * 0.3, -height * 0.28 + i * height * 0.22, 0.3),
				Color(0.24, 0.46, 0.22), "leaf")
			ivy.scale = Vector3(1.3, 1.0, 0.35)
	if height >= 3.4 and h % 4 == 0:
		_lantern(node, Vector3(length * 0.5 - 0.5, height * 0.5 - 0.55, 0.55))
	if height >= 1.9 and height <= 2.5 and length >= 5.0:
		_trim(node, _cached_box(Vector3(1.5, 1.0, 0.06)),
			Vector3(0, height * 0.5 - 0.42, 0.32),
			BANNER_COLORS[h % BANNER_COLORS.size()], "cloth")

## Ultra layer on a platform, keyed by dress hint where a kind
## has a signature, else by geometry (lighthouse beam, bunting).
static func _ultra_platform(node: Node3D, plat: Dictionary) -> void:
	var size: Vector2 = plat["size"]
	var height: float = plat["height"]
	var deck: bool = bool(plat.get("deck", false))
	var h := _piece_hash(plat)
	var origin_y := height - 0.2 if deck else height * 0.5
	var top_y := height - origin_y
	match str(plat.get("dress", "")):
		"roof_home":
			_trim(node, _cached_box(Vector3(0.72, 1.5, 0.72)),
				Vector3(size.x * 0.32, top_y + 0.55, -size.y * 0.3),
				Color(0.55, 0.42, 0.36), "brick")
			_smoke(node, Vector3(size.x * 0.32, top_y + 1.55, -size.y * 0.3), h)
		"campfire":
			for rot in [24.0, -38.0, 80.0]:
				var log := _trim(node, _cached_box(Vector3(1.1, 0.16, 0.2)),
					Vector3(0, top_y + 0.1, 0), Color(0.32, 0.22, 0.14), "bark")
				log.rotation_degrees = Vector3(0, rot, 8)
			_glow_trim(node, _cached_cone(0.42, 0.95), Vector3(0, top_y + 0.62, 0), Color(1.0, 0.52, 0.14))
			_glow_trim(node, _cached_cone(0.24, 0.7), Vector3(0.08, top_y + 0.55, 0.05), Color(1.0, 0.82, 0.3))
			_glow_trim(node, _cached_cone(0.13, 0.46), Vector3(0, top_y + 0.42, 0), Color(0.92, 0.12, 0.04))
			_smoke(node, Vector3(0, top_y + 0.45, 0), h)
			_torch(node, Vector3(0, top_y + 0.7, 0), top_y)
		"shrine":
			for side in [Vector3(0, 0, 0.94), Vector3(0, 0, -0.94),
					Vector3(0.94, 0, 0), Vector3(-0.94, 0, 0)]:
				for i in 3:
					_glow_trim(node, _cached_box(Vector3(0.16, 0.3, 0.06) if side.x == 0.0 else Vector3(0.06, 0.3, 0.16)),
						side + Vector3(0, -height * 0.22 + i * height * 0.24, 0), Color(0.45, 0.9, 0.95))
		"brazier":
			for sx in [-1.9, 1.9]:
				_trim(node, _cached_box(Vector3(0.16, 0.9, 0.16)),
					Vector3(sx, top_y - 0.9, 0), Color(0.3, 0.3, 0.34), "metal")
				_glow_trim(node, _cached_cone(0.30, 0.62), Vector3(sx, top_y - 0.18, 0), Color(1.0, 0.42, 0.06))
				_glow_trim(node, _cached_cone(0.15, 0.40), Vector3(sx, top_y - 0.28, 0), Color(0.92, 0.12, 0.04))
		"gate":
			for sx in [-2.6, 2.6]:
				_lantern(node, Vector3(sx, -0.85, 0))
		"watchtower":
			_trim(node, _cached_box(Vector3(0.08, 2.2, 0.08)),
				Vector3(size.x * 0.36, top_y + 1.1, -size.y * 0.36), Color(0.35, 0.26, 0.18), "bark")
			_trim(node, _cached_box(Vector3(1.15, 0.62, 0.05)),
				Vector3(size.x * 0.36 + 0.6, top_y + 1.82, -size.y * 0.36),
				BANNER_COLORS[h % BANNER_COLORS.size()], "cloth")
		"awning":
			for i in 5:
				var t := float(i) / 4.0
				_trim(node, _cached_box(Vector3(0.34, 0.42, 0.04)),
					Vector3(-size.x * 0.5 + t * size.x, height * 0.5 + 0.92 - sin(t * PI) * 0.22, size.y * 0.5 + 0.42),
					BANNER_COLORS[(h + i) % BANNER_COLORS.size()], "cloth")
		"forge_chimney":
			_smoke(node, Vector3(0, top_y + 0.5, 0), h)
		"forge_coals":
			_glow_trim(node, _cached_cone(0.4, 0.8), Vector3(0, top_y + 0.42, 0), Color(1.0, 0.5, 0.12))
			_glow_trim(node, _cached_cone(0.18, 0.5), Vector3(0, top_y + 0.30, 0), Color(0.92, 0.12, 0.04))
		"dead_tree":
			_lantern(node, Vector3(0.85, top_y - 0.7, 0.2))
			_lantern(node, Vector3(-0.8, top_y - 1.1, -0.15))
		"mine_mouth":
			for sx in [-2.2, 2.2]:
				_lantern(node, Vector3(sx, -0.8, size.y * 0.5 - 0.2))
			for i in 3:
				_glow_trim(node, _cached_cone(0.18, 0.6),
					Vector3(-1.6 + i * 1.6, -height + 0.35, size.y * 0.5 - 0.5), Color(0.55, 0.85, 0.95))
		"mine_cart":
			for i in 3:
				_trim(node, _cached_ball(0.3), Vector3(-0.4 + i * 0.4, top_y + 0.12, 0),
					Color(0.95, 0.78, 0.25), "metal")
		"windmill":
			_glow_trim(node, _cached_ball(0.2), Vector3(0, top_y - 0.9, size.y * 0.5 + 0.55), Color(1.0, 0.78, 0.42))
		"observatory":
			var ring := _glow_trim(node, _cached_ball(size.x * 0.52),
				Vector3(0, top_y + 0.42, 0), Color(0.45, 0.85, 0.95))
			ring.scale = Vector3(1.0, 0.14, 1.0)
		"treehouse_deck":
			for sx in [-size.x * 0.42, size.x * 0.42]:
				_lantern(node, Vector3(sx, -0.75, size.y * 0.42))
	if height >= 7.5 and not deck:
		# Lighthouse beam: a translucent additive cone out of the
		# lamp room, static. Reads as light, costs one mesh.
		var beam := _ghost_trim(node, _cached_cone(2.0, 15.0),
			Vector3(8.2, height * 0.5 + 1.2, 0), Color(1.0, 0.88, 0.55), 0.16, true)
		beam.rotation_degrees = Vector3(0, 0, 96)

## Maximum layer: one more modest pass over ultra. Extra
## lanterns and ivy on walls, banner and lantern on platforms,
## hash-gated so it accents rather than carpets. Visual only.
static func _maximum_wall(node: Node3D, piece: Dictionary) -> void:
	var length: float = piece["length"]
	var height: float = piece["height"]
	var h := _piece_hash(piece)
	if height >= 2.6 and h % 2 == 1:
		_lantern(node, Vector3(-length * 0.5 + 0.5, height * 0.5 - 0.55, 0.55))
	if height >= 2.2 and h % 3 == 2:
		for i in 2:
			var ivy := _trim(node, _cached_ball(0.38),
				Vector3(length * (0.18 + i * 0.24), -height * 0.3 + i * height * 0.3, -0.3),
				Color(0.28, 0.5, 0.24), "leaf")
			ivy.scale = Vector3(1.25, 1.0, 0.35)

static func _maximum_platform(node: Node3D, plat: Dictionary) -> void:
	var size: Vector2 = plat["size"]
	var height: float = plat["height"]
	var deck: bool = bool(plat.get("deck", false))
	var h := _piece_hash(plat)
	var origin_y := height - 0.2 if deck else height * 0.5
	var top_y := height - origin_y
	if size.x >= 4.0 and size.y >= 4.0 and h % 2 == 0:
		_lantern(node, Vector3(size.x * 0.42, top_y - 0.55, size.y * 0.42))
	if height >= 4.0 and h % 3 == 0:
		_banner(node, Vector3(-size.x * 0.42, 0, size.y * 0.42),
			-origin_y, top_y + 1.2, h)

## Sparse ground scatter: tufts, stones, mounds, flowers, all
## under about 0.3 m and visual only, so walking through one
## never reads as a bug. Placement is a hash of seed and index,
## clear of structures by the same test spawns use. Budget is
## SCATTER_COUNT items a world, a flower costing one extra mesh.
const SCATTER_COUNT := 70

## Resumable scatter: _scatter_begin/_scatter_step place
## the same tufts/stones/flowers in the same hash order,
## a slice of attempts per step, so the transition can
## spread it across ticks. _scatter is the synchronous
## loop over the same steps.
static func _scatter_begin(parent: Node, data: Dictionary,
		terrain: RefCounted = null) -> Dictionary:
	var biome: String = str(data.get("biome", "meadow"))
	if not BIOMES.has(biome):
		biome = "meadow"
	return {"parent": parent, "data": data, "terrain": terrain,
		"biome": biome, "ground": BIOMES[biome]["ground"],
		"stone": BIOMES[biome]["stone_color"],
		"half": float(data.get("size", DEFAULT_SIZE)) * 0.5 - 2.0,
		"seed_v": int(data.get("seed", 0)), "placed": 0, "i": 0,
		"want": 210 if quality == "maximum" else (150 if quality == "ultra" else (SCATTER_COUNT * 3 / 2 if quality == "best" else SCATTER_COUNT))}

## Up to `attempts` scatter tries per call; true when the
## want count is placed or the try budget is spent, exactly
## where the one-shot loop stopped.
static func _scatter_step(state: Dictionary,
		attempts: int = 16) -> bool:
	var parent: Node = state["parent"]
	var data: Dictionary = state["data"]
	var terrain: RefCounted = state["terrain"]
	var biome: String = state["biome"]
	var ground: Color = state["ground"]
	var stone: Color = state["stone"]
	var half: float = state["half"]
	var seed_v: int = state["seed_v"]
	var want: int = state["want"]
	for _try in attempts:
		if int(state["placed"]) >= want \
				or int(state["i"]) >= want * 3:
			return true
		var i: int = int(state["i"])
		state["i"] = i + 1
		# Splitmix-style integer mixing, not string hashes:
		# hashing "scatter-x|seed|i" against "scatter-z|seed|i"
		# correlates on some seeds and the scatter lines up on
		# a diagonal (seed 13 put 110 of 210 points on it;
		# Micheal spotted the dotted line in game, 2026-12-13).
		var hx := _mix(seed_v * 1000003 + i * 97 + 11)
		var hz := _mix(seed_v * 999983 + i * 131 + 7919)
		var p := Vector3(-half + float(hx % 10000) / 10000.0 * half * 2.0, 0,
			-half + float(hz % 10000) / 10000.0 * half * 2.0)
		if not _clear_of_structures(p, data):
			continue
		if terrain != null:
			# Slope rejection: scatter never clings to a face
			# too steep to stand on, and roots at sampled height.
			if terrain.slope_at(p.x, p.z) > Heightmap.WALK_SLOPE:
				continue
			p.y = terrain.height_at(p.x, p.z)
		var variant := hx % 4
		var grow := 0.8 + float(hz % 50) / 100.0
		match biome:
			"forest":
				if variant == 0:
					_scatter_ball(parent, p, 0.15, 0.6, grow, stone.darkened(0.2), "stone")
				else:
					_scatter_cone(parent, p, 0.17, 0.3, grow, ground.darkened(0.25), "leaf")
			"desert":
				if variant == 0:
					_scatter_cone(parent, p, 0.14, 0.24, grow, ground.darkened(0.3), "thatch")
				else:
					_scatter_ball(parent, p, 0.16, 0.55, grow, stone.darkened(0.15), "stone")
			"snow":
				if variant == 0:
					_scatter_ball(parent, p, 0.15, 0.6, grow, stone.darkened(0.1), "stone")
				else:
					_scatter_ball(parent, p, 0.3, 0.35, grow, ground.lightened(0.05), "snow")
			"meadow":
				if variant == 0:
					_scatter_flower(parent, p, grow, hx)
				elif variant == 1:
					_scatter_ball(parent, p, 0.14, 0.6, grow, stone.darkened(0.15), "cobble")
				else:
					_scatter_cone(parent, p, 0.16, 0.28, grow, ground.darkened(0.2), "grass")
		state["placed"] = int(state["placed"]) + 1
	return int(state["placed"]) >= want \
		or int(state["i"]) >= want * 3

static func _scatter(parent: Node, data: Dictionary, terrain: RefCounted = null) -> void:
	var state := _scatter_begin(parent, data, terrain)
	while not _scatter_step(state, 100000):
		pass

## Splitmix64 finalizer: decorrelates nearby inputs so scatter
## x and z land independently. Deterministic, no RNG stream.
static func _mix(n: int) -> int:
	var z := n - 7046029254386353131  # 0x9E3779B97F4A7C15 signed
	z = (z ^ (z >> 30)) * -4658895280553007687  # 0xBF58476D1CE4E5B9 signed
	z = (z ^ (z >> 27)) * -7723592293110705685  # 0x94D049BB133111EB signed
	return absi(z ^ (z >> 31))

## Ore nodes on stone cluster points: a boulder with a crystal
## cluster bursting out of it, readable across the field. Iron is
## rusty silver, gold is saturated and warm, mithril is cyan and
## glows. Rarity by hash: iron 55, gold 30, mithril 15. Visual
## only, deterministic from seed and point index; rock loot drops
## the matching ore items. Scenery rule still holds: nodes are
## big, static, and rooted in rock, drops are small and bobbing.
const ORES := [
	{"name": "iron", "color": Color(0.85, 0.7, 0.56), "glow": 0.2},
	{"name": "gold", "color": Color(1.0, 0.76, 0.18), "glow": 0.4},
	{"name": "mithril", "color": Color(0.45, 0.9, 1.0), "glow": 0.95},
]

## Which ore a stone point carries, or "" for a plain stone rock.
## Plain rocks stay plain: they are their own asset, stone only.
## About 40% of stone points are ore nodes; of those, iron 55,
## gold 30, mithril 15. Deterministic from seed and position, so
## build() dressing and the game's loot choice agree without
## either storing the answer. The game asks this same function
## to pick the rock or rock_ore loot table.
static func node_name(at: Vector3) -> String:
	return "node_%d_%d" % [int(at.x * 10.0), int(at.z * 10.0)]

static func ore_kind(seed_v: int, at: Vector3) -> String:
	var h := _mix(seed_v * 31337 + int(at.x * 10.0) * 101 + int(at.z * 10.0) * 7717)
	if h % 100 >= 40:
		return ""
	var roll := (h / 100) % 100
	return "iron" if roll < 55 else ("gold" if roll < 85 else "mithril")

## Which tree a wood point carries: "" plain pine, "elder" the
## rare heartwood tree. Plain trees stay plain and common; elders
## run about 15%. Deterministic from seed and position, so the
## dressing and the game's loot choice agree, same as ore_kind.
static func tree_kind(seed_v: int, at: Vector3) -> String:
	var h := _mix(seed_v * 27183 + int(at.x * 10.0) * 131 + int(at.z * 10.0) * 31337)
	var roll := h % 100
	if roll < 8:
		return "elder"
	if roll < 28:
		return "ironwood"
	return ""

## Trees on wood cluster points. Plain pine: trunk and stacked
## canopy cones. Elder: half again as tall, thick trunk with root
## flares, amber canopy balls, glowing sap motes at best and up.
## Visual only; the target body and loot are the game's.
static func _trees(parent: Node, data: Dictionary, terrain: RefCounted = null) -> void:
	var seed_v: int = int(data.get("seed", 0))
	var index := 0
	for cluster in data.get("clusters", []):
		if str(cluster.get("type", "")) != "wood":
			continue
		for at in cluster.get("points", []):
			index += 1
			var root := Node3D.new()
			root.name = node_name(at)
			if terrain != null:
				root.position.y = terrain.height_at(at.x, at.z)
			parent.add_child(root)
			var h := _mix(seed_v * 27183 + index * 131)
			var tier := tree_kind(seed_v, at)
			var elder := tier == "elder"
			var grow := (1.45 if elder else (1.2 if tier == "ironwood" else 1.0)) * (0.9 + float(h % 30) / 100.0)
			var trunk := _trim(root, _cached_cone(0.34 * grow, 2.2 * grow),
				Vector3(at.x, 1.1 * grow, at.z),
				Color(0.42, 0.3, 0.18) if elder else (Color(0.38, 0.24, 0.16) if tier == "ironwood" else Color(0.5, 0.36, 0.2)), "bark")
			trunk.rotation.y = float(h % 628) / 100.0
			if elder:
				for k in 4:
					var angle := float(k) * PI * 0.5 + float(h % 100) / 100.0
					var flare := _trim(root, _cached_cone(0.16, 0.9),
						Vector3(at.x + cos(angle) * 0.42, 0.22, at.z + sin(angle) * 0.42),
						Color(0.42, 0.3, 0.18), "bark")
					flare.rotation_degrees = Vector3(sin(angle) * 38.0, 0, -cos(angle) * 38.0)
				var tiers := 4 if _at_least_ultra() else 3
				for k in tiers:
					var hk := _mix(h + k * 5513)
					var angle := float(hk % 628) / 100.0
					var canopy := _trim(root, _cached_ball(1.25 * grow - float(k) * 0.18),
						Vector3(at.x + cos(angle) * (0.55 if k > 0 else 0.0),
							(2.7 + float(k) * 0.42) * grow,
							at.z + sin(angle) * (0.55 if k > 0 else 0.0)),
						Color(0.85, 0.58, 0.2), "leaf")
					canopy.scale.y = 0.75
					canopy.add_to_group("canopy_sway")
					canopy.set_meta("phase", float(h % 23) * 0.6)
				if quality != "normal":
					for k in (5 if _at_least_ultra() else 3):
						var hk := _mix(h + 90000 + k * 3313)
						var angle := float(hk % 628) / 100.0
						var mote := _trim(root, _cached_ball(0.05),
							Vector3(at.x + cos(angle) * 0.9, 2.4 * grow + float(hk % 120) / 100.0,
								at.z + sin(angle) * 0.9), Color(1.0, 0.75, 0.3), "metal")
						var mmat: StandardMaterial3D = mote.material_override.duplicate()
						mmat.emission_enabled = true
						mmat.emission = Color(1.0, 0.75, 0.3)
						mmat.emission_energy_multiplier = 1.5
						mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
						mote.material_override = mmat
			elif tier == "ironwood":
				# Rust-red canopy, wider and flatter than pine.
				for k in 3:
					var cone := _trim(root,
						_cached_cone((1.35 - float(k) * 0.32) * grow, 1.3 * grow),
						Vector3(at.x, (2.0 + float(k) * 0.7) * grow, at.z),
						Color(0.62, 0.3, 0.18), "leaf")
					cone.rotation.y = float(h % 628) / 100.0 + float(k) * 0.5
			else:
				for k in 3:
					var cone := _trim(root,
						_cached_cone((1.15 - float(k) * 0.3) * grow, 1.5 * grow),
						Vector3(at.x, (2.1 + float(k) * 0.85) * grow, at.z),
						Color(0.25, 0.48, 0.24), "leaf")
					cone.rotation.y = float(h % 628) / 100.0 + float(k) * 0.5

static func _ore_veins(parent: Node, data: Dictionary, terrain: RefCounted = null) -> void:
	var seed_v: int = int(data.get("seed", 0))
	var index := 0
	for cluster in data.get("clusters", []):
		if str(cluster.get("type", "")) != "stone":
			continue
		for at in cluster.get("points", []):
			index += 1
			var root := Node3D.new()
			root.name = node_name(at)
			if terrain != null:
				root.position.y = terrain.height_at(at.x, at.z)
			parent.add_child(root)
			var h := _mix(seed_v * 31337 + index * 101)
			# Every stone point gets a boulder. Only ore points get
			# crystals; plain rocks stay plain stone.
			var boulder := _trim(root, _cached_ball(0.75),
				Vector3(at.x, 0.4, at.z), Color(0.5, 0.5, 0.55), "stone")
			boulder.scale = Vector3(1.15, 0.78, 1.0)
			boulder.rotation.y = float(h % 628) / 100.0
			var kind := ore_kind(seed_v, at)
			if kind == "":
				continue
			var ore: Dictionary = ORES[0] if kind == "iron" else (ORES[1] if kind == "gold" else ORES[2])
			var tint: Color = ore["color"]
			var count := 8 if _at_least_ultra() else (6 if quality == "best" else 4)
			for k in count:
				var hk := _mix(h + k * 7717)
				var angle := float(hk % 628) / 100.0
				var main := k == 0
				var dist := 0.0 if main else 0.38 + float(hk % 40) / 100.0
				var height := 1.8 if main else 0.85 + float(hk % 65) / 100.0
				var radius := 0.34 if main else 0.18 + float(hk % 10) / 100.0
				var pos := Vector3(at.x + cos(angle) * dist,
					0.5 + height * 0.34, at.z + sin(angle) * dist)
				var crystal := _trim(root, _cached_cone(radius, height), pos, tint, "metal")
				crystal.rotation_degrees = Vector3(
					0.0 if main else float(hk % 44) - 22.0, angle * 57.3,
					0.0 if main else float(hk % 44) - 22.0)
				var mat: StandardMaterial3D = crystal.material_override.duplicate()
				mat.metallic = 0.85
				mat.roughness = 0.25
				mat.emission_enabled = true
				mat.emission = tint
				mat.emission_energy_multiplier = float(ore["glow"])
				crystal.material_override = mat
			# Sparkle motes at best and up: tiny glow balls hovering
			# in the cluster, the glint that catches the eye.
			if quality != "normal":
				for k in (5 if _at_least_ultra() else 3):
					var hk := _mix(h + 50000 + k * 3313)
					var angle := float(hk % 628) / 100.0
					var pos := Vector3(at.x + cos(angle) * 0.5,
						0.8 + float(hk % 70) / 100.0, at.z + sin(angle) * 0.5)
					var mote := _trim(root, _cached_ball(0.045), pos, tint, "metal")
					var mmat: StandardMaterial3D = mote.material_override.duplicate()
					mmat.emission_enabled = true
					mmat.emission = tint
					mmat.emission_energy_multiplier = 0.025 if lighting == "day" else 0.18
					mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					mote.material_override = mmat

static func _scatter_cone(parent: Node, p: Vector3, radius: float, height: float, grow: float, color: Color, surface: String) -> void:
	var node := _trim(parent, _cached_cone(radius, height),
		Vector3(p.x, p.y + height * 0.5 * grow, p.z), color, surface)
	node.scale = Vector3(grow, grow, grow)

static func _scatter_ball(parent: Node, p: Vector3, radius: float, flat: float, grow: float, color: Color, surface: String) -> void:
	var node := _trim(parent, _cached_ball(radius),
		Vector3(p.x, p.y + radius * flat * grow * 0.7, p.z), color, surface)
	node.scale = Vector3(grow, grow * flat, grow)

## A flower must read as scenery, never as a drop: drops are
## bright bobbing cubes, so the head is a flat muted petal disc
## on a taller stem with a grass tuft at its base (Micheal,
## 2026-12-13: the bright ball heads looked like little drops).
static func _scatter_flower(parent: Node, p: Vector3, grow: float, h: int) -> void:
	var tuft := _trim(parent, _cached_cone(0.13, 0.2),
		Vector3(p.x, p.y + 0.1 * grow, p.z), Color(0.28, 0.46, 0.24), "grass")
	tuft.scale = Vector3(grow, grow, grow)
	var stem := _trim(parent, _cached_box(Vector3(0.025, 0.3, 0.025)),
		Vector3(p.x, p.y + 0.15 * grow, p.z), Color(0.3, 0.5, 0.25), "grass")
	stem.scale = Vector3(grow, grow, grow)
	var petal: Color = [Color(0.72, 0.42, 0.42), Color(0.78, 0.68, 0.4), Color(0.82, 0.8, 0.74)][h % 3]
	var head := _trim(parent, _cached_ball(0.09),
		Vector3(p.x, p.y + 0.32 * grow, p.z), petal, "cloth")
	head.scale = Vector3(grow, grow * 0.35, grow)

## Foe types for the spawn points: 75 percent from the stage
## biome's foes list, else any of ALL_FOES. Its own rng, so type
## rolls never move the layout.
const ALL_FOES := ["grunt", "climber", "archer", "critter", "turret", "beast", "bat", "mage", "healer", "shield", "bomber"]
const HOME_CHANCE := 0.75
## Stage lighting the game sets before generate: animals keep
## their hours. Bats own the night, critters are crepuscular
## (dusk), beasts prefer day. Weights, not bans.
static var lighting := "day"
const ANIMAL_HOURS := {
	"bat": {"day": 0.15, "dusk": 1.6, "night": 3.0},
	"critter": {"day": 0.7, "dusk": 2.2, "night": 0.4},
	"beast": {"day": 1.8, "dusk": 1.0, "night": 0.5},
}

static func _foe_type(rng: RandomNumberGenerator, biome: String) -> String:
	var pool: Array = BIOMES[biome]["foes"] if rng.randf() < HOME_CHANCE else ALL_FOES
	var total := 0.0
	for foe in pool:
		total += float(ANIMAL_HOURS.get(foe, {}).get(lighting, 1.0))
	var roll := rng.randf() * total
	for foe in pool:
		roll -= float(ANIMAL_HOURS.get(foe, {}).get(lighting, 1.0))
		if roll <= 0.0:
			return foe
	return pool[pool.size() - 1]

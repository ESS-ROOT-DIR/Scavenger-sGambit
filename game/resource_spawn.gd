extends RefCounted
## Resource spawn placement (Micheal 2026-12-20): rarer
## resources tend to spawn closer to map center, and no
## spawn is buried in a structure. Pure sampling and
## footprint rejection; main owns nodes and terrain.
##
## Rarity rank: common 0 (tree/rock/herb tier 1), iron 1,
## tier 2 (ironwood) and gold 2, tier 3 (mithril,
## heartwood) 3. Radius samples 9..54m with a power
## curve per rank, so mean radius falls as rarity rises.
## Common stays uniform over the square, spread wide.

const MIN_RADIUS := 9.0
const MAX_RADIUS := 54.0
const POWER := [1.0, 1.7, 2.1, 2.6]

static func rarity_rank(kind: String, tier: int) -> int:
	if tier >= 3:
		return 3
	if kind == "gold" or tier == 2:
		return 2
	if kind == "iron":
		return 1
	return 0

## One sampled position. Common uniform square; rare
## polar with center-weighted radius.
static func sample(rng: RandomNumberGenerator,
		kind: String, tier: int) -> Vector2:
	var rank := rarity_rank(kind, tier)
	if rank == 0:
		return Vector2(rng.randf_range(-MAX_RADIUS, MAX_RADIUS),
			rng.randf_range(-MAX_RADIUS, MAX_RADIUS))
	var angle := rng.randf_range(0.0, TAU)
	var u := pow(rng.randf(), float(POWER[rank]))
	var radius := MIN_RADIUS + (MAX_RADIUS - MIN_RADIUS) * u
	return Vector2(cos(angle), sin(angle)) * radius

## Structure footprints from built pieces: XZ rects
## expanded by margin, so a node never sits buried in a
## wall, platform, cover, or ramp piece. Deck platforms
## count too: buried under a roof is still buried.
static func footprints(world: Node,
		margin: float = 1.2) -> Array:
	var out: Array = []
	if world == null:
		return out
	for child in world.get_children():
		var n := str(child.name)
		if not (n.begins_with("ProcPlatform")
				or n.begins_with("ProcWall")
				or n.begins_with("ProcCover")
				or n.begins_with("ProcRamp")):
			continue
		if not (child is Node3D):
			continue
		var node := child as Node3D
		var half := Vector2(1.0, 1.0)
		for sub in node.find_children("*", "MeshInstance3D",
				true, false):
			var mi := sub as MeshInstance3D
			if mi.mesh is BoxMesh:
				var size: Vector3 = (mi.mesh as BoxMesh).size
				half = Vector2(maxf(half.x, size.x * 0.5),
					maxf(half.y, size.z * 0.5))
		# Rotated piece: circumscribed square footprint,
		# conservative on purpose, never buried.
		var reach := half.length() + margin
		var at := Vector2(node.global_position.x,
			node.global_position.z)
		out.append(Rect2(at - Vector2(reach, reach),
			Vector2(reach, reach) * 2.0))
	return out

static func buried(pos: Vector2, prints: Array,
		anchors: Array) -> bool:
	for a in anchors:
		if pos.distance_to(a) < 8.0:
			return true
	for rect in prints:
		if (rect as Rect2).has_point(pos):
			return true
	return false

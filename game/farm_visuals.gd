extends RefCounted
## Farm art builder: hut/forge/dock from the Platform structure
## grammar, crop growth stages, pond dressing. No raw albedo boxes:
## every material is Textures.material with an explicit kind, or a
## named ghost/water/glow material built here. Pure helpers
## (stage_for, footprint) carry the pins; builders return refs the
## farm scene animates. Pond geometry itself is main lane's; this
## file only dresses a pond it is handed (center + radius).

const Platform := preload("res://addons/procgen/platform.gd")
const Textures := preload("res://addons/skins/textures.gd")

const HERB_GROW_SEC := 3600
const STAGE_BARE := 0
const STAGE_READY := 4
## Anchors keep structure ramps (tips 12.7m hut / 13.1m forge
## behind the anchor) inside the 60x60 farm, doors to center.
const HUT_AT := Vector2(-15, 12)
const FORGE_AT := Vector2(15, 12)
const DOCK_AT := Vector2(-9, -10)
const FARM_HALF := 30.0

# --- growth stages -------------------------------------------------

## Fraction of grow time to stage. 0 bare, 1 sprout, 2 stem,
## 3 buds, 4 ready. Boundaries are pinned in the suite.
static func stage_for(elapsed_sec: int, grow_sec: int = HERB_GROW_SEC) -> int:
	if grow_sec <= 0 or elapsed_sec <= 0:
		return STAGE_BARE
	var f := float(elapsed_sec) / float(grow_sec)
	if f < 1.0 / 3.0:
		return 1
	if f < 2.0 / 3.0:
		return 2
	if f < 1.0:
		return 3
	return STAGE_READY

## Stage from a meta.farm_plots entry. State wins over the clock:
## empty/tilled is bare soil, ready is ready, growing reads
## planted_at. A growing plot always shows at least a sprout.
static func stage_for_plot(plot: Dictionary, now: int,
		grow_sec: int = HERB_GROW_SEC) -> int:
	match str(plot.get("state", "empty")):
		"ready":
			return STAGE_READY
		"growing":
			var planted := int(plot.get("planted_at", 0))
			if planted <= 0:
				return 1
			return maxi(1, stage_for(now - planted, grow_sec))
		_:
			return STAGE_BARE

# --- structures ----------------------------------------------------

static func _structure_data(kind: String, at: Vector2, facing: float,
		seed_value: int, biome: String) -> Dictionary:
	var data := {"seed": seed_value, "size": FARM_HALF * 2.0, "ramps": [],
		"platforms": [], "cover": [], "walls": [], "clusters": [],
		"biome": biome, "biomes": {0: biome, 1: biome, 2: biome, 3: biome},
		"placed_kinds": [], "no_ground": true}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	Platform.structure(kind, rng, data, at, facing)
	return data

## Door direction for a structure facing: local +z after rotation.
static func door_dir(facing: float) -> Vector2:
	return Vector2(sin(facing), cos(facing))

## Facing that points a structure's door at a target point.
static func facing_toward(at: Vector2, target: Vector2) -> float:
	var d := target - at
	return atan2(d.x, d.y)

## Axis-aligned footprint of every piece in structure data.
## Walls/cover use length, platforms use size, ramps use length;
## rotation is approximated by the piece diagonal, so this is a
## conservative bound, which is what a fence pin wants.
static func footprint(data: Dictionary) -> Rect2:
	var rect := Rect2()
	var first := true
	for key in ["walls", "platforms", "cover", "ramps"]:
		for piece in data.get(key, []):
			var at: Vector3 = piece["at"]
			var reach := 1.0
			if piece.has("size"):
				var s: Vector2 = piece["size"]
				reach = s.length() * 0.5
			elif piece.has("length"):
				reach = float(piece["length"]) * 0.5
			var r := Rect2(at.x - reach, at.z - reach, reach * 2.0, reach * 2.0)
			rect = r if first else rect.merge(r)
			first = false
	return rect

static func _build_one(parent: Node, kind: String, at: Vector2,
		facing: float, seed_value: int, biome: String) -> Dictionary:
	var root := Node3D.new()
	root.name = "Farm" + kind.capitalize()
	parent.add_child(root)
	var data := _structure_data(kind, at, facing, seed_value, biome)
	var built := Platform.build(root, data)
	return {"root": root, "data": data, "built": built,
		"footprint": footprint(data)}

## Hut, forge (furnace), dock. Each under its own root so the
## unbuilt furnace can ghost alone. opts: hut_at, forge_at,
## dock_at (Vector2, or null to skip the dock), furnace_built,
## seed, biome. Returns roots, footprints, placed_kinds.
static func build_structures(parent: Node, opts: Dictionary = {}) -> Dictionary:
	Textures.set_quality("best")
	Platform.set_quality("best")
	var seed_value := int(opts.get("seed", 4242))
	var biome := str(opts.get("biome", "meadow"))
	var hut_at: Vector2 = opts.get("hut_at", HUT_AT)
	var forge_at: Vector2 = opts.get("forge_at", FORGE_AT)
	var out := {"placed_kinds": []}
	out["hut"] = _build_one(parent, "hut", hut_at,
		facing_toward(hut_at, Vector2.ZERO), seed_value, biome)
	out["placed_kinds"].append("hut")
	out["forge"] = _build_one(parent, "forge", forge_at,
		facing_toward(forge_at, Vector2.ZERO), seed_value ^ 0xF09E, biome)
	out["placed_kinds"].append("forge")
	if not bool(opts.get("furnace_built", true)):
		make_ghost(out["forge"]["root"])
		out["forge"]["ghost"] = true
	var dock_at: Variant = opts.get("dock_at", DOCK_AT)
	if dock_at is Vector2:
		out["dock"] = _build_one(parent, "dock", dock_at,
			float(opts.get("dock_facing", -PI * 0.5)), seed_value ^ 0xD0C, biome)
		out["placed_kinds"].append("dock")
	return out

## Unbuilt look: translucent, no collision, no light, no smoke.
static func make_ghost(root: Node) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.85, 1.0, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_walk(root, mat)

static func _ghost_walk(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	elif node is CollisionShape3D:
		(node as CollisionShape3D).disabled = true
	elif node is GPUParticles3D:
		(node as GPUParticles3D).emitting = false
	elif node is OmniLight3D:
		(node as OmniLight3D).visible = false
	for child in node.get_children():
		_ghost_walk(child, mat)

# --- crops ---------------------------------------------------------

static func _mesh(parent: Node, mesh: Mesh, mat: Material,
		at: Vector3, part_name: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = part_name
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m

static func _cone(r_bottom: float, r_top: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r_bottom
	c.top_radius = r_top
	c.height = height
	c.radial_segments = 8
	return c

static func _ball(radius: float, squash: float = 1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0 * squash
	s.radial_segments = 10
	s.rings = 6
	return s


# --- crop variety + seasons ----------------------------------------
## Palette-swappable crop kinds. Visual identity only: grow_sec is
## a suggestion for main lane, favored seasons are a hint, neither
## is read by any economy here. Unknown kind falls back to herb.
const CROP_KINDS := {
	"herb": {"leaf": Color(0.25, 0.72, 0.3), "bud": Color(0.95, 0.75, 0.25),
		"stem": Color(0.35, 0.5, 0.25), "height_mult": 1.0,
		"canopy_mult": 1.0, "grow_sec": 3600,
		"favored": ["spring", "summer"]},
	"ember_pepper": {"leaf": Color(0.16, 0.45, 0.2), "bud": Color(0.95, 0.35, 0.12),
		"stem": Color(0.3, 0.35, 0.18), "height_mult": 0.9,
		"canopy_mult": 1.1, "grow_sec": 5400,
		"favored": ["summer", "autumn"]},
	"frost_mint": {"leaf": Color(0.55, 0.85, 0.78), "bud": Color(0.85, 0.93, 1.0),
		"stem": Color(0.45, 0.6, 0.55), "height_mult": 0.8,
		"canopy_mult": 0.9, "grow_sec": 4500,
		"favored": ["winter", "spring"]},
	"gold_wheat": {"leaf": Color(0.82, 0.68, 0.3), "bud": Color(0.98, 0.85, 0.35),
		"stem": Color(0.7, 0.58, 0.3), "height_mult": 1.35,
		"canopy_mult": 0.7, "grow_sec": 7200,
		"favored": ["summer", "autumn"]},
	"shadow_cap": {"leaf": Color(0.42, 0.3, 0.58), "bud": Color(0.72, 0.45, 0.95),
		"stem": Color(0.55, 0.5, 0.62), "height_mult": 0.65,
		"canopy_mult": 1.4, "grow_sec": 6300,
		"favored": ["autumn", "winter"]},
	"swift_mint": {"leaf": Color(0.3, 0.85, 0.55), "bud": Color(0.65, 1.0, 0.8),
		"stem": Color(0.3, 0.55, 0.35), "height_mult": 1.1,
		"canopy_mult": 0.85, "grow_sec": 2700,
		"favored": ["spring", "summer"]},
}
const SEASONS := ["spring", "summer", "autumn", "winter"]
## Seasonal tint: leaf/bud colors lerp toward the mix color by
## amount. Season is plain string input (spring/summer/autumn/
## winter, matching season_clock names); no coupling to the clock.
## Unknown season tints nothing. Dressing names the extra meshes
## build_crop adds: blossom, none, fallen leaves, snow cap.
const SEASON_TINT := {
	"spring": {"leaf_mix": Color(0.55, 0.95, 0.45), "leaf_amount": 0.3,
		"bud_mix": Color(1.0, 0.75, 0.85), "bud_amount": 0.2,
		"dressing": "blossom"},
	"summer": {"leaf_mix": Color(0.12, 0.5, 0.18), "leaf_amount": 0.2,
		"bud_mix": Color(1.0, 0.9, 0.4), "bud_amount": 0.1,
		"dressing": "none"},
	"autumn": {"leaf_mix": Color(0.9, 0.55, 0.18), "leaf_amount": 0.5,
		"bud_mix": Color(0.85, 0.4, 0.15), "bud_amount": 0.3,
		"dressing": "fallen"},
	"winter": {"leaf_mix": Color(0.8, 0.88, 0.95), "leaf_amount": 0.55,
		"bud_mix": Color(0.9, 0.95, 1.0), "bud_amount": 0.4,
		"dressing": "snow"},
}

static func crop_kinds() -> Array:
	return CROP_KINDS.keys()

static func favored_season(kind: String, season: String) -> bool:
	var def: Dictionary = CROP_KINDS.get(kind, CROP_KINDS["herb"])
	return season in def["favored"]

## Resolved palette for a kind in a season: base colors, seasonal
## tint applied, shape multipliers carried through. Feed the
## result to build_crop, or use build_crop_kind directly.
static func crop_palette(kind: String, season: String = "") -> Dictionary:
	var def: Dictionary = CROP_KINDS.get(kind, CROP_KINDS["herb"])
	var leaf: Color = def["leaf"]
	var bud: Color = def["bud"]
	var tint: Dictionary = SEASON_TINT.get(season, {})
	if not tint.is_empty():
		leaf = leaf.lerp(tint["leaf_mix"], float(tint["leaf_amount"]))
		bud = bud.lerp(tint["bud_mix"], float(tint["bud_amount"]))
	return {"kind": kind if CROP_KINDS.has(kind) else "herb",
		"season": season, "leaf": leaf, "bud": bud, "stem": def["stem"],
		"height_mult": def["height_mult"], "canopy_mult": def["canopy_mult"],
		"grow_sec": def["grow_sec"],
		"dressing": str(tint.get("dressing", "none"))}

static func build_crop_kind(stage: int, kind: String,
		season: String = "") -> Node3D:
	return build_crop(stage, crop_palette(kind, season))

## One crop at a growth stage. Palette swaps make crop variety:
## {leaf: Color, bud: Color}. Origin at soil surface. Animate
## with animate_crop; ready crops bob, everything sways.
static func build_crop(stage: int, palette: Dictionary = {}) -> Node3D:
	Textures.set_quality("best")
	# Palette may name a kind and/or season; explicit leaf/bud
	# colors in the palette always win over kind and tint.
	var resolved := palette
	if palette.has("kind") or palette.has("season"):
		resolved = crop_palette(str(palette.get("kind", "herb")),
			str(palette.get("season", "")))
		for key in palette:
			resolved[key] = palette[key]
	var leaf_col: Color = resolved.get("leaf", Color(0.25, 0.72, 0.3))
	var bud_col: Color = resolved.get("bud", Color(0.95, 0.75, 0.25))
	var leaf := Textures.material("leaf", leaf_col, 0.8)
	var stem := Textures.material("bark",
		resolved.get("stem", Color(0.35, 0.5, 0.25)), 0.8)
	var soil := Textures.material("dirt", Color(0.32, 0.2, 0.12), 0.8)
	var bud := Textures.material("cloth", bud_col, 0.8)
	var root := Node3D.new()
	root.name = "Crop"
	root.set_meta("stage", stage)
	root.set_meta("base_y", 0.0)
	root.set_meta("kind", str(resolved.get("kind", "herb")))
	root.set_meta("season", str(resolved.get("season", "")))
	_mesh(root, _ball(0.42, 0.35), soil, Vector3(0, 0.05, 0), "Mound")
	if stage <= STAGE_BARE:
		for i in 3:
			var a := TAU * float(i) / 3.0
			_mesh(root, _ball(0.07), bud,
				Vector3(cos(a) * 0.18, 0.16, sin(a) * 0.18), "Seed")
		return root
	var h: float = [0.0, 0.35, 0.7, 0.95, 1.15][stage] * float(resolved.get("height_mult", 1.0))
	_mesh(root, _cone(0.05, 0.03, h), stem, Vector3(0, h * 0.5, 0), "Stem")
	var leaves: int = [0, 2, 3, 5, 6][stage]
	for i in leaves:
		var a := TAU * float(i) / float(leaves) + 0.4
		var leaf_node := _mesh(root, _cone(0.16, 0.02, 0.55), leaf,
			Vector3(cos(a) * 0.22, h * 0.75, sin(a) * 0.22), "Leaf")
		leaf_node.rotation = Vector3(sin(a) * 0.7, 0, -cos(a) * 0.7)
	if stage >= 3:
		_mesh(root, _ball(0.34 * float(resolved.get("canopy_mult", 1.0)), 0.85), leaf, Vector3(0, h + 0.15, 0), "Canopy")
		var buds: int = 3 if stage == 3 else 5
		for i in buds:
			var a := TAU * float(i) / float(buds)
			_mesh(root, _ball(0.11), bud,
				Vector3(cos(a) * 0.3, h + 0.32, sin(a) * 0.3), "Bud")
	if stage >= STAGE_READY:
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(1.0, 0.9, 0.45)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.8, 0.3)
		glow.emission_energy_multiplier = 1.6
		for i in 4:
			var a := TAU * float(i) / 4.0
			_mesh(root, _ball(0.05), glow,
				Vector3(cos(a) * 0.5, h + 0.45, sin(a) * 0.5), "Sparkle")
	# Seasonal dressing, at most 5 extra meshes.
	match str(resolved.get("dressing", "none")):
		"snow":
			var snow := Textures.material("snow", Color(0.94, 0.96, 1.0), 0.8)
			_mesh(root, _ball(0.46, 0.3), snow, Vector3(0, 0.14, 0), "SnowMound")
			if stage >= 3:
				_mesh(root, _ball(0.3, 0.4), snow,
					Vector3(0, h + 0.42, 0), "SnowCap")
		"fallen":
			if stage >= 1:
				var fallen := Textures.material("leaf",
					Color(0.88, 0.52, 0.16), 0.8)
				for i in 4:
					var a := TAU * float(i) / 4.0 + 0.7
					_mesh(root, _cone(0.14, 0.14, 0.03), fallen,
						Vector3(cos(a) * 0.45, 0.05, sin(a) * 0.45),
						"FallenLeaf")
		"blossom":
			if stage >= 3:
				var blossom := Textures.material("cloth",
					Color(1.0, 0.78, 0.88), 0.8)
				for i in 4:
					var a := TAU * float(i) / 4.0 + 0.3
					_mesh(root, _ball(0.07), blossom,
						Vector3(cos(a) * 0.36, h + 0.28, sin(a) * 0.36),
						"Blossom")
	return root


## Sway + ready bob. phase is per-plot (index * 1.7 works);
## deterministic, no RNG stream to disturb.
static func animate_crop(crop: Node3D, t: float, phase: float) -> void:
	var stage := int(crop.get_meta("stage", 0))
	crop.rotation.z = sin(t * 1.6 + phase) * 0.045
	crop.rotation.x = cos(t * 1.3 + phase) * 0.03
	var base_y := float(crop.get_meta("base_y", 0.0))
	crop.position.y = base_y + (sin(t * 2.2 + phase) * 0.06
		if stage >= STAGE_READY else 0.0)

## Raised bed: dirt soil, plank frame. Origin at bed center,
## soil top at y=0.36 so crops sit at that height.
static func build_plot_bed(size: Vector2 = Vector2(1.4, 1.4)) -> Node3D:
	Textures.set_quality("best")
	var root := Node3D.new()
	root.name = "PlotBed"
	var soil := Textures.material("dirt", Color(0.4, 0.25, 0.12), 0.8)
	var plank := Textures.material("plank", Color(0.6, 0.45, 0.3), 0.8)
	var soil_mesh := BoxMesh.new()
	soil_mesh.size = Vector3(size.x, 0.36, size.y)
	_mesh(root, soil_mesh, soil, Vector3(0, 0.18, 0), "Soil")
	for side in [-1.0, 1.0]:
		var rail_x := BoxMesh.new()
		rail_x.size = Vector3(size.x + 0.16, 0.42, 0.1)
		_mesh(root, rail_x, plank,
			Vector3(0, 0.21, side * (size.y * 0.5 + 0.05)), "Rail")
		var rail_z := BoxMesh.new()
		rail_z.size = Vector3(0.1, 0.42, size.y + 0.16)
		_mesh(root, rail_z, plank,
			Vector3(side * (size.x * 0.5 + 0.05), 0.21, 0), "Rail")
	return root

# --- pond dressing -------------------------------------------------

## Dress a pond main lane built: stone rim, reeds, lily pads,
## ripple rings, fish shadow, ember glow dot. center is the
## water surface center, radius the water radius. Animate the
## returned refs with animate_pond.
static func dress_pond(parent: Node, center: Vector3, radius: float,
		seed_value: int = 777) -> Dictionary:
	Textures.set_quality("best")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var root := Node3D.new()
	root.name = "PondDressing"
	root.position = center
	parent.add_child(root)
	var stone := Textures.material("stone", Color(0.55, 0.54, 0.5), 0.7)
	var leaf := Textures.material("leaf", Color(0.3, 0.62, 0.32), 0.8)
	var bark := Textures.material("bark", Color(0.45, 0.38, 0.22), 0.8)
	var rim_count := maxi(10, int(radius * 3.0))
	for i in rim_count:
		var a := TAU * float(i) / float(rim_count)
		var r := radius + rng.randf_range(0.1, 0.45)
		var rock := _mesh(root, _ball(rng.randf_range(0.35, 0.6), 0.6), stone,
			Vector3(cos(a) * r, 0.05, sin(a) * r), "RimStone")
		rock.rotation.y = rng.randf() * TAU
	for i in 7:
		var a := rng.randf() * TAU
		var base := Vector3(cos(a) * (radius - 0.3), 0, sin(a) * (radius - 0.3))
		for j in 3:
			var reed := _mesh(root, _cone(0.035, 0.01, rng.randf_range(1.0, 1.6)),
				leaf if j < 2 else bark,
				base + Vector3(rng.randf_range(-0.25, 0.25), 0.6,
					rng.randf_range(-0.25, 0.25)), "Reed")
			reed.rotation.z = rng.randf_range(-0.12, 0.12)
	for i in 5:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.25, 0.75) * radius
		_mesh(root, _cone(0.45, 0.45, 0.05), leaf,
			Vector3(cos(a) * d, 0.04, sin(a) * d), "LilyPad")
	var bud := Textures.material("cloth", Color(0.95, 0.6, 0.75), 0.8)
	_mesh(root, _ball(0.16, 0.8), bud, Vector3(radius * 0.3, 0.14, 0), "LilyFlower")
	var ripples: Array = []
	for i in 2:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.92
		torus.outer_radius = 1.0
		torus.rings = 24
		torus.ring_segments = 6
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 0.95, 1.0, 0.5)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var ring := _mesh(root, torus, mat, Vector3(0, 0.06, 0), "Ripple")
		ring.set_meta("offset", float(i) * 0.5)
		ripples.append(ring)
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.albedo_color = Color(0.05, 0.12, 0.18, 0.55)
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var fish := _mesh(root, _ball(0.55, 0.18), shadow_mat,
		Vector3(radius * 0.4, 0.03, 0), "FishShadow")
	fish.scale = Vector3(1.6, 1.0, 0.7)
	var ember_mat := StandardMaterial3D.new()
	ember_mat.albedo_color = Color(1.0, 0.55, 0.2)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(1.0, 0.45, 0.15)
	ember_mat.emission_energy_multiplier = 2.0
	var ember := _mesh(root, _ball(0.12), ember_mat,
		Vector3(-radius * 0.35, 0.1, radius * 0.2), "EmberKoi")
	return {"root": root, "ripples": ripples, "fish_shadow": fish,
		"ember": ember, "radius": radius}

## Ripple rings expand and fade on a 3s loop, fish shadow drifts
## a slow circle, ember bobs. Call every frame with elapsed t.
static func animate_pond(refs: Dictionary, t: float) -> void:
	var radius := float(refs.get("radius", 5.0))
	for ring in refs.get("ripples", []):
		var f := fmod(t / 3.0 + float(ring.get_meta("offset", 0.0)), 1.0)
		var s := lerpf(0.4, radius * 0.85, f)
		ring.scale = Vector3(s, 1.0, s)
		var mat: StandardMaterial3D = ring.material_override
		mat.albedo_color.a = 0.5 * (1.0 - f)
	var fish: Node3D = refs.get("fish_shadow")
	if fish:
		var a := t * 0.25
		fish.position = Vector3(cos(a) * radius * 0.45, 0.03,
			sin(a) * radius * 0.45)
		fish.rotation.y = -a
	var ember: Node3D = refs.get("ember")
	if ember:
		ember.position.y = 0.1 + sin(t * 2.0) * 0.05

## Mesh count under a node, for budget pins.
static func count_meshes(node: Node) -> int:
	var n := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		n += count_meshes(child)
	return n

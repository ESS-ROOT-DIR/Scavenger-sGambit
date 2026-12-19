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
## Layout (Micheal 2026-12-19, corrected same day): the
## house stays where it always was, front-left, forge
## front-right, doors to center, ramps inside the farm.
## The tiki cooking yard is its own place way back
## center, pond left, plots right.
const HUT_AT := Vector2(-15, 12)
const FORGE_AT := Vector2(15, 12)
const TIKI_AT := Vector2(0, -16)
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
	Textures.set_quality("ultra")
	Platform.set_quality("ultra")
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
		# Solid construction site, not a ghost blueprint: the forge
		# stands, muted, with materials piled beside it until built.
		_mute(out["forge"]["root"])
		_construction_props(parent, forge_at)
		out["forge"]["ghost"] = false
		out["forge"]["unbuilt"] = true
	var dock_at: Variant = opts.get("dock_at", DOCK_AT)
	if dock_at is Vector2:
		out["dock"] = _build_one(parent, "dock", dock_at,
			float(opts.get("dock_facing", -PI * 0.5)), seed_value ^ 0xD0C, biome)
		out["placed_kinds"].append("dock")
	return out

static func _mute(root: Node) -> void:
	for child in root.get_children():
		_mute(child)
	if root is MeshInstance3D:
		var m := root as MeshInstance3D
		if m.material_override is StandardMaterial3D:
			var mat := (m.material_override as StandardMaterial3D).duplicate()
			mat.albedo_color = mat.albedo_color.lerp(Color(0.55, 0.55, 0.58), 0.45)
			m.material_override = mat
	if root is OmniLight3D:
		(root as OmniLight3D).visible = false
	if root is GPUParticles3D:
		(root as GPUParticles3D).emitting = false

static func _construction_props(parent: Node, at: Vector2) -> void:
	var plank := Textures.material("plank", Color(0.62, 0.45, 0.28), 0.8)
	var stone := Textures.material("stone", Color(0.58, 0.56, 0.52), 0.8)
	for i in 4:
		var box := BoxMesh.new()
		box.size = Vector3(2.6, 0.14, 0.5)
		var m := _mesh(parent, box, plank,
			Vector3(at.x + 5.5, 0.12 + float(i) * 0.15, at.y + 3.0), "LumberPile")
		m.rotation.y = 0.4 + float(i) * 0.05
	for i in 6:
		_mesh(parent, _ball(0.42, 0.75), stone,
			Vector3(at.x + 5.2 + float(i % 3) * 0.7, 0.25,
				at.y - 3.2 + float(i / 3) * 0.7), "StonePile")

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
	Textures.set_quality("ultra")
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
	Textures.set_quality("ultra")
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
	Textures.set_quality("ultra")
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
	# No pink lily ball: it read as a fake bobber
	# floating in the pond (Micheal 2026-12-19).
	var ripples: Array = []
	for i in 5:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.96
		torus.outer_radius = 1.0
		torus.rings = 32
		torus.ring_segments = 4
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 0.95, 1.0, 0.35)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.1, 0.55) * radius
		var ring := _mesh(root, torus, mat,
			Vector3(cos(a) * d, 0.045, sin(a) * d), "Ripple")
		ring.scale = Vector3(1, 0.25, 1)
		ring.set_meta("offset", rng.randf())
		ring.set_meta("period", rng.randf_range(3.2, 5.5))
		ring.set_meta("reach", rng.randf_range(0.35, 0.7))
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
	ember_mat.emission_energy_multiplier = 0.9
	# Ember koi: elongated body + tail fin, just under the surface,
	# not a glowy ball sitting on the water.
	var ember := Node3D.new()
	ember.name = "EmberKoi"
	ember.position = Vector3(-radius * 0.35, 0.0, radius * 0.2)
	root.add_child(ember)
	var koi_body := _mesh(ember, _ball(0.22, 0.45), ember_mat,
		Vector3.ZERO, "KoiBody")
	koi_body.scale = Vector3(2.0, 1.0, 0.8)
	var tail := _mesh(ember, _cone(0.16, 0.02, 0.35), ember_mat,
		Vector3(-0.5, 0, 0), "KoiTail")
	tail.rotation.z = PI * 0.5
	tail.scale = Vector3(1, 1, 0.35)
	return {"root": root, "ripples": ripples, "fish_shadow": fish,
		"ember": ember, "radius": radius}

## Ripple rings expand and fade on a 3s loop, fish shadow drifts
## a slow circle, ember bobs. Call every frame with elapsed t.
static func animate_pond(refs: Dictionary, t: float) -> void:
	var radius := float(refs.get("radius", 5.0))
	for ring in refs.get("ripples", []):
		var period := float(ring.get_meta("period", 4.0))
		var f := fmod(t / period + float(ring.get_meta("offset", 0.0)), 1.0)
		var eased := 1.0 - pow(1.0 - f, 2.2) # fast birth, slow spread
		var s := lerpf(0.25, radius * float(ring.get_meta("reach", 0.6)), eased)
		ring.scale = Vector3(s, 0.25, s)
		var mat: StandardMaterial3D = ring.material_override
		mat.albedo_color.a = 0.35 * sin(f * PI) # fade in and out
	var fish: Node3D = refs.get("fish_shadow")
	if fish:
		var a := t * 0.25
		fish.position = Vector3(cos(a) * radius * 0.45, 0.03,
			sin(a) * radius * 0.45)
		fish.rotation.y = -a
	var ember: Node3D = refs.get("ember")
	if ember:
		var ka := -t * 0.18 + 2.0
		ember.position = Vector3(cos(ka) * radius * 0.5,
			-0.02 + sin(t * 1.3) * 0.02, sin(ka) * radius * 0.5)
		ember.rotation.y = -ka + PI * 0.5 + sin(t * 3.0) * 0.12

## Mesh count under a node, for budget pins.
static func count_meshes(node: Node) -> int:
	var n := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		n += count_meshes(child)
	return n

# --- weather dressing ----------------------------------------------
## Plain string inputs matching farm_weather names: weather
## clear/rain/fog/storm (snow accepted for winter), phase
## dawn/day/dusk/night. No coupling to farm_weather; caller reads
## the clock and passes names. Existing signatures untouched.
const WEATHERS := ["clear", "rain", "fog", "storm", "snow"]
const PHASES := ["dawn", "day", "dusk", "night"]

static func _lantern(parent: Node, at: Vector3, part_name: String) -> Dictionary:
	var root := Node3D.new()
	root.name = part_name
	root.position = at
	parent.add_child(root)
	var post_mat := Textures.material("bark", Color(0.4, 0.3, 0.18), 0.8)
	_mesh(root, _cone(0.07, 0.05, 2.2), post_mat, Vector3(0, 1.1, 0), "Post")
	var cap_mat := Textures.material("metal", Color(0.35, 0.35, 0.4), 0.8)
	_mesh(root, _cone(0.3, 0.05, 0.25), cap_mat, Vector3(0, 2.45, 0), "Cap")
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(1.0, 0.78, 0.42)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(1.0, 0.68, 0.3)
	glow_mat.emission_energy_multiplier = 2.2
	var bulb := _mesh(root, _ball(0.16), glow_mat, Vector3(0, 2.2, 0), "Bulb")
	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_color = Color(1.0, 0.8, 0.45, 0.16)
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var halo := _mesh(root, _ball(0.85), halo_mat, Vector3(0, 2.2, 0), "Halo")
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.2, 0)
	light.light_color = Color(1.0, 0.75, 0.42)
	light.omni_range = 9.0
	root.add_child(light)
	return {"root": root, "bulb": bulb, "halo": halo, "light": light}

## Lantern strength by weather+phase: fog and dark phases glow,
## clear day is off. Returns 0..1.
static func lantern_strength(weather: String, phase: String) -> float:
	var s := 0.0
	match phase:
		"dawn", "dusk":
			s = 0.65
		"night":
			s = 1.0
	if weather == "fog":
		s = maxf(s, 0.9)
	elif weather in ["rain", "storm", "snow"]:
		s = maxf(s, 0.55)
	return s

static func _apply_lanterns(refs: Dictionary, weather: String, phase: String) -> void:
	var s := lantern_strength(weather, phase)
	for lantern in refs.get("lanterns", []):
		var light: OmniLight3D = lantern["light"]
		light.light_energy = 1.6 * s
		light.visible = s > 0.01
		var halo: MeshInstance3D = lantern["halo"]
		halo.visible = s > 0.01
		var halo_scale := 0.7 + s * (1.1 if weather == "fog" else 0.5)
		halo.scale = Vector3.ONE * halo_scale
		var bulb_mat := (lantern["bulb"] as MeshInstance3D).material_override as StandardMaterial3D
		bulb_mat.emission_energy_multiplier = 0.3 + 2.2 * s

## Weather dressing over the whole farm. opts: hut_at, forge_at,
## pond_center (Vector3), pond_radius, fence_rect (Rect2),
## season (winter adds snow even when weather is clear), seed.
## Rebuild on weather change; animate_weather per frame.
static func weather_dressing(parent: Node, weather: String, phase: String,
		opts: Dictionary = {}) -> Dictionary:
	Textures.set_quality("ultra")
	if weather not in WEATHERS:
		weather = "clear"
	if phase not in PHASES:
		phase = "day"
	var rng := RandomNumberGenerator.new()
	rng.seed = int(opts.get("seed", 31337))
	var hut_at: Vector2 = opts.get("hut_at", HUT_AT)
	var forge_at: Vector2 = opts.get("forge_at", FORGE_AT)
	var pond_center: Vector3 = opts.get("pond_center", Vector3(-18, 0.1, -14))
	var pond_radius := float(opts.get("pond_radius", 6.0))
	var fence: Rect2 = opts.get("fence_rect", Rect2(8.8, -11.2, 6.4, 6.4))
	var snowy := weather == "snow" or str(opts.get("season", "")) == "winter"
	var root := Node3D.new()
	root.name = "WeatherDressing"
	parent.add_child(root)
	var refs := {"root": root, "weather": weather, "phase": phase,
		"ripples": [], "puddles": [], "lanterns": [], "shutters": [],
		"snow_caps": []}
	# Lanterns at hut door, forge, pond edge: always built, glow
	# follows weather+phase.
	var hut_facing := facing_toward(hut_at, Vector2.ZERO)
	var hut_door := hut_at + door_dir(hut_facing) * 4.2
	refs["lanterns"].append(_lantern(root,
		Vector3(hut_door.x, 0, hut_door.y), "LanternHut"))
	var forge_facing := facing_toward(forge_at, Vector2.ZERO)
	var forge_door := forge_at + door_dir(forge_facing) * 4.6
	refs["lanterns"].append(_lantern(root,
		Vector3(forge_door.x, 0, forge_door.y), "LanternForge"))
	refs["lanterns"].append(_lantern(root,
		pond_center + Vector3(pond_radius + 1.2, -pond_center.y, 0),
		"LanternPond"))
	_apply_lanterns(refs, weather, phase)
	if weather in ["rain", "storm"]:
		# Rain ripples on the pond, faster and denser than calm.
		var ripple_count := 10 if weather == "storm" else 6
		for i in ripple_count:
			var torus := TorusMesh.new()
			torus.inner_radius = 0.85
			torus.outer_radius = 1.0
			torus.rings = 18
			torus.ring_segments = 5
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.85, 0.93, 1.0, 0.55)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var a := rng.randf() * TAU
			var d := rng.randf_range(0.15, 0.8) * pond_radius
			var ring := _mesh(root, torus, mat,
				pond_center + Vector3(cos(a) * d, 0.08, sin(a) * d),
				"RainRipple")
			ring.set_meta("offset", rng.randf())
			refs["ripples"].append(ring)
		# Puddle sheen on paths and work areas.
		var spots := [Vector2(0, 4), Vector2(-6, 6), Vector2(6, 6),
			Vector2(0, -4), Vector2(10, -2), Vector2(-4, -6)]
		for spot in spots:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.45, 0.58, 0.72, 0.6)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.metallic = 0.55
			mat.roughness = 0.12
			var r := rng.randf_range(0.8, 1.5)
			var puddle := _mesh(root, _cone(r, r, 0.03), mat,
				Vector3(spot.x, 0.04, spot.y), "Puddle")
			puddle.scale = Vector3(1.0, 1.0, rng.randf_range(0.6, 0.9))
			puddle.set_meta("offset", rng.randf() * TAU)
			refs["puddles"].append(puddle)
		# Falling rain, one particle system for the whole farm.
		var rain := GPUParticles3D.new()
		rain.name = "Rain"
		rain.amount = 600 if weather == "storm" else 350
		rain.lifetime = 0.7
		rain.position = Vector3(0, 14, 0)
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.35 if weather == "storm" else 0.08, -1, 0)
		pm.spread = 4.0
		pm.initial_velocity_min = 16.0
		pm.initial_velocity_max = 20.0
		pm.gravity = Vector3.ZERO
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(28, 0.5, 28)
		rain.process_material = pm
		var streak := BoxMesh.new()
		streak.size = Vector3(0.015, 0.4, 0.015)
		var streak_mat := StandardMaterial3D.new()
		streak_mat.albedo_color = Color(0.75, 0.85, 1.0, 0.5)
		streak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		streak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		streak.material = streak_mat
		rain.draw_pass_1 = streak
		root.add_child(rain)
		refs["rain"] = rain
	if weather == "storm":
		# Hut shutters slammed shut; animate_weather rattles them.
		var plank := Textures.material("plank", Color(0.5, 0.36, 0.22), 0.8)
		var perp := Vector2(-door_dir(hut_facing).y, door_dir(hut_facing).x)
		for side in [-1.0, 1.0]:
			var at: Vector2 = hut_at + door_dir(hut_facing) * 3.35 + perp * float(side) * 1.35
			var shutter_mesh := BoxMesh.new()
			shutter_mesh.size = Vector3(1.1, 1.5, 0.08)
			var shutter := _mesh(root, shutter_mesh, plank,
				Vector3(at.x, 1.9, at.y), "Shutter")
			shutter.rotation.y = hut_facing
			shutter.set_meta("closed", true)
			shutter.set_meta("base_yaw", hut_facing)
			shutter.set_meta("side", side)
			refs["shutters"].append(shutter)
	if snowy:
		var snow := Textures.material("snow", Color(0.94, 0.96, 1.0), 0.8)
		var hut_cap_mesh := BoxMesh.new()
		hut_cap_mesh.size = Vector3(7.8, 0.35, 7.8)
		var hut_cap := _mesh(root, hut_cap_mesh, snow,
			Vector3(hut_at.x, 3.95, hut_at.y), "SnowRoofHut")
		hut_cap.rotation.y = hut_facing
		refs["snow_caps"].append(hut_cap)
		var forge_cap_mesh := BoxMesh.new()
		forge_cap_mesh.size = Vector3(9.6, 0.35, 8.0)
		var forge_cap := _mesh(root, forge_cap_mesh, snow,
			Vector3(forge_at.x, 3.95, forge_at.y), "SnowRoofForge")
		forge_cap.rotation.y = forge_facing
		refs["snow_caps"].append(forge_cap)
		# Snow line along the plot fence top rails.
		var edges := [
			[Vector2(fence.position.x, fence.position.y), Vector2(fence.end.x, fence.position.y)],
			[Vector2(fence.position.x, fence.end.y), Vector2(fence.end.x, fence.end.y)],
			[Vector2(fence.position.x, fence.position.y), Vector2(fence.position.x, fence.end.y)],
			[Vector2(fence.end.x, fence.position.y), Vector2(fence.end.x, fence.end.y)],
		]
		for edge in edges:
			var a: Vector2 = edge[0]
			var b: Vector2 = edge[1]
			var mid := (a + b) * 0.5
			var len := a.distance_to(b)
			var rail_mesh := BoxMesh.new()
			rail_mesh.size = Vector3(len, 0.12, 0.3) if absf(b.x - a.x) > absf(b.y - a.y) else Vector3(0.3, 0.12, len)
			refs["snow_caps"].append(_mesh(root, rail_mesh, snow,
				Vector3(mid.x, 1.06, mid.y), "SnowFence"))
		# Ice sheen creeping over the pond.
		var ice_mat := StandardMaterial3D.new()
		ice_mat.albedo_color = Color(0.88, 0.93, 1.0, 0.65)
		ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ice_mat.metallic = 0.3
		ice_mat.roughness = 0.25
		refs["snow_caps"].append(_mesh(root,
			_cone(pond_radius * 0.82, pond_radius * 0.82, 0.04), ice_mat,
			pond_center + Vector3(0, 0.05, 0), "PondIce"))
	return refs

## Per-frame weather motion: rain ripples cycle fast, puddle
## sheen pulses, lanterns flicker and swing in storm, shutters
## rattle. Deterministic in t, no RNG.
static func animate_weather(refs: Dictionary, t: float) -> void:
	var weather := str(refs.get("weather", "clear"))
	for ring in refs.get("ripples", []):
		var f := fmod(t * 0.9 + float(ring.get_meta("offset", 0.0)), 1.0)
		var s := lerpf(0.15, 0.85, f)
		ring.scale = Vector3(s, 1.0, s)
		var mat: StandardMaterial3D = ring.material_override
		mat.albedo_color.a = 0.55 * (1.0 - f)
	for puddle in refs.get("puddles", []):
		var mat: StandardMaterial3D = puddle.material_override
		mat.albedo_color.a = 0.5 + sin(t * 2.0
			+ float(puddle.get_meta("offset", 0.0))) * 0.12
	var swing := 0.12 if weather == "storm" else 0.03
	for i in refs.get("lanterns", []).size():
		var lantern: Dictionary = refs["lanterns"][i]
		var root: Node3D = lantern["root"]
		root.rotation.z = sin(t * 2.4 + float(i) * 2.1) * swing
		var light: OmniLight3D = lantern["light"]
		if light.visible:
			var base := lantern_strength(weather, str(refs.get("phase", "day")))
			light.light_energy = 1.6 * base * (0.92 + 0.08 * sin(t * 11.0 + float(i) * 3.7))
	for shutter in refs.get("shutters", []):
		var base_yaw := float(shutter.get_meta("base_yaw", 0.0))
		var side := float(shutter.get_meta("side", 1.0))
		shutter.rotation.y = base_yaw + sin(t * 13.0 + side * 2.0) * 0.035

## Storm lean for crops: stronger, one-directional sway layered
## on animate_crop. Call instead of animate_crop in storm.
static func animate_crop_storm(crop: Node3D, t: float, phase: float) -> void:
	animate_crop(crop, t, phase)
	crop.rotation.z += 0.16 + sin(t * 3.1 + phase) * 0.09
	crop.rotation.x += sin(t * 2.3 + phase) * 0.05

extends RefCounted
## Plot stage visuals, Micheal's read: empty looks empty, seed
## goes in and you can see it, watering matures it once and the
## ground goes wet, hoe tend takes it to half grown and THAT is
## when the clock starts. Half to full runs on a real clock;
## every tend at half cuts 20% of the clock, so five tends
## finish it on the spot, each tend costing real watched time.
## Harvest clears back to empty.
##
## The one call in farm.gd later, per plot on state change:
##   var plot_vis := PlotStageVisuals.build(self, stage, at)
##   # per frame, full grown bob: PlotStageVisuals.animate(plot_vis, t)
## Stage comes from PlotStageVisuals.advance(stage, action) with
## actions plant/water/tend/harvest, or stage_for(plot) for the
## legacy meta states.

const Textures := preload("res://addons/skins/textures.gd")

const STAGES := ["empty", "seeded", "watered", "half", "full"]
## Action ladder. Tend at half holds half: it cuts the clock
## instead (see clock_progress), five cuts finish the clock.
const ADVANCE := {
	"empty": {"plant": "seeded"},
	"seeded": {"water": "watered"},
	"watered": {"tend": "half"},
	"half": {"tend": "half"},
	"full": {"harvest": "empty"},
}
## Half-grown clock: real seconds from half to full untouched.
const HALF_GROW_SECONDS := 24 * 3600  ## Micheal: 24 hours
## Each tend at half cuts this fraction of the whole clock.
const TEND_CUT := 0.2
## Each rain day at half cuts this fraction (Micheal: rain is a
## bonus, capped so weather alone never halves the clock).
const RAIN_CUT := 0.1
const RAIN_CUT_CAP := 0.2
## Per rain hour overlapped. An 8h shower = 10%, matching one old
## rain day; a 3h shower = 3.75%. Cap 20% total (Micheal).
const RAIN_CUT_PER_HOUR := 0.0125
## Fertilizer: one bag per plot, cuts 20% of the clock, so four
## tend cuts finish instead of five (Micheal).
const FERTILIZER_CUT := 0.2
const PLOT_SIZE := 1.4

static func normalize_stage(stage: String) -> String:
	return stage if stage in STAGES else "empty"

## Tend cut by hoe tier (Micheal): base 20% five tends, shop
## 33.34% three tends, legendary 50% two tends.
const TEND_CUT_BY_TIER := [0.2, 0.3334, 0.5]
static func tend_cut_for_tier(tier: int) -> float:
	return float(TEND_CUT_BY_TIER[clampi(tier, 0, 2)])

## Crop clock law (Micheal correction 2026-12-19):
## half to full is exactly 24 hours for every crop and
## season, as discussed before. The sprinkler auto
## tender is the one exception at exactly 12 hours.
## Old seasonal grow_span values normalize back here,
## so a standing crop cannot keep a multi-day clock.
static func normalized_grow_span(plot: Dictionary) -> int:
	if bool(plot.get("sprinkler_clock", false)) \
			or int(plot.get("grow_span", HALF_GROW_SECONDS)) \
				== HALF_GROW_SECONDS / 2:
		return HALF_GROW_SECONDS / 2
	return HALF_GROW_SECONDS

## Half-grown clock progress 0..1: elapsed real time plus tend
## cuts. Plot carries half_at, tend_cuts, tend_cut_total.
static func clock_progress(plot: Dictionary, now: int,
		_span: int = HALF_GROW_SECONDS) -> float:
	if str(plot.get("state", "")) != "half":
		return 1.0 if str(plot.get("state", "")) == "full" else 0.0
	var elapsed := maxi(0, now - int(plot.get("half_at", now)))
	var real_span := normalized_grow_span(plot)
	# Pest growth_mult slows clock: 0.85/0.65/0.40 by severity.
	var pest_mult := 1.0
	if plot.get("pest") is Dictionary:
		pest_mult = clampf(float(plot.pest.get("growth_mult", 1.0)), 0.0, 1.0)
	return clampf(float(elapsed) * pest_mult / float(maxi(1, real_span))
		+ maxf(float(plot.get("tend_cut_total", 0.0)), float(int(plot.get("tend_cuts", 0))) * TEND_CUT)
		+ (FERTILIZER_CUT if bool(plot.get("fertilized", false)) else 0.0)
		+ minf(maxf(float(plot.get("rain_bonus", 0.0)),
			float(int(plot.get("rain_cuts", 0))) * RAIN_CUT), RAIN_CUT_CAP),
		0.0, 1.0)

static func advance(stage: String, action: String) -> String:
	stage = normalize_stage(stage)
	var moves: Dictionary = ADVANCE[stage]
	return str(moves.get(action, stage))

## Map a legacy meta plot {state, planted_at, watered} onto the
## five looks. Timers off: state and watered flag decide, clock
## ignored. Timers on later: growing splits seeded/half by
## progress, ready is full.
static func stage_for(plot: Dictionary, now: int = 0,
		timers_on: bool = false, grow_seconds: int = 3600) -> String:
	var state := str(plot.get("state", "empty"))
	match state:
		"ready", "full":
			return "full"
		"growing", "seeded", "watered", "half":
			if state in STAGES and state != "empty":
				return state
			if bool(plot.get("watered", false)):
				return "watered"
			if timers_on and grow_seconds > 0:
				var progress := float(now - int(plot.get("planted_at", now))) \
					/ float(grow_seconds)
				if progress >= 1.0:
					return "full"
				if progress >= 0.5:
					return "half"
			return "seeded"
		"tilled":
			return "seeded"
		_:
			return "empty"

static func _mesh(parent: Node, mesh: Mesh, mat: Material,
		at: Vector3, part_name: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = part_name
	m.set_meta("part", part_name)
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
	c.radial_segments = 10
	return c

static func _ball(radius: float, squash: float = 1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0 * squash
	s.radial_segments = 12
	s.rings = 8
	return s

static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat

## Build one plot at a stage. Returns {root, stage, crop}.
## Empty is a bare pale bed, nothing planted, nothing glowing:
## empty looks empty. Each later stage is taller, greener, and
## wetter or brighter than the one before, readable at a glance.
## Per-crop art: leaf/stem/fruit colors + fruit shape, all
## four growth stages (seeded tint, sprout, half, full).
const KIND_ART := {
	"herb": {"leaf": Color(0.38, 0.82, 0.36), "fruit": Color(1.0, 0.78, 0.3), "seed": Color(0.95, 0.85, 0.55)},
	"swift_mint": {"leaf": Color(0.3, 0.95, 0.75), "fruit": Color(0.6, 1.0, 0.9), "seed": Color(0.8, 1.0, 0.9)},
	"frost_mint": {"leaf": Color(0.65, 0.9, 1.0), "fruit": Color(0.85, 0.97, 1.0), "seed": Color(0.9, 0.97, 1.0)},
	"gold_wheat": {"leaf": Color(0.9, 0.75, 0.3), "fruit": Color(1.0, 0.85, 0.35), "seed": Color(0.95, 0.8, 0.4)},
	"ember_pepper": {"leaf": Color(0.25, 0.65, 0.25), "fruit": Color(1.0, 0.3, 0.15), "seed": Color(1.0, 0.6, 0.4)},
	"shadow_cap": {"leaf": Color(0.45, 0.3, 0.65), "fruit": Color(0.65, 0.4, 1.0), "seed": Color(0.75, 0.6, 0.95)},
}
static func kind_art(kind: String) -> Dictionary:
	return KIND_ART.get(kind, KIND_ART["herb"])

static func build(parent: Node, stage: String,
		at: Vector3 = Vector3.ZERO, kind: String = "herb") -> Dictionary:
	Textures.set_quality("best")
	stage = normalize_stage(stage)
	var root := Node3D.new()
	root.name = "Plot_" + stage
	root.set_meta("part", "Plot")
	root.position = at
	parent.add_child(root)
	var refs := {"root": root, "stage": stage, "crop": null}
	_bed(root, stage)
	match stage:
		"seeded":
			_seeded(root, kind)
		"watered":
			_seeded(root, kind)
			_watered(root, kind)
		"half":
			_plant(root, refs, 0.55, false, kind)
		"full":
			_plant(root, refs, 1.0, true, kind)
	return refs

## Full grown bobs bright, collectible language. Other stages
## hold still. Deterministic in t, safe on every stage.
static func animate(refs: Dictionary, t: float) -> void:
	var crop: Node3D = refs.get("crop")
	if crop and str(refs.get("stage", "")) == "full":
		crop.position.y = 0.34 + sin(t * 3.0) * 0.05
		crop.rotation.y = sin(t * 1.4) * 0.06

static func _bed(root: Node3D, stage: String) -> void:
	var plank := Textures.material("plank", Color(0.62, 0.47, 0.3), 0.8)
	var half := PLOT_SIZE * 0.5
	for side in [-1.0, 1.0]:
		_mesh(root, _box(Vector3(PLOT_SIZE + 0.16, 0.3, 0.12)), plank,
			Vector3(0, 0.15, side * half), "BedEdge")
		_mesh(root, _box(Vector3(0.12, 0.3, PLOT_SIZE + 0.16)), plank,
			Vector3(side * half, 0.15, 0), "BedEdge")
	# Soil tells the story: pale and dry when empty, dark tilled
	# when seeded, darkest with a wet sheen once watered.
	var soil_color := Color(0.72, 0.6, 0.44)
	var wet := false
	match stage:
		"seeded":
			soil_color = Color(0.42, 0.3, 0.18)
		"watered", "half", "full":
			soil_color = Color(0.3, 0.2, 0.12)
			wet = stage == "watered"
	var soil := Textures.material("dirt", soil_color, 0.8)
	if wet:
		soil = soil.duplicate()
		soil.metallic = 0.45
		soil.roughness = 0.25
	_mesh(root, _box(Vector3(PLOT_SIZE, 0.26, PLOT_SIZE)), soil,
		Vector3(0, 0.2, 0), "Soil")
	if stage != "empty":
		for i in 3:
			var z := -0.42 + float(i) * 0.42
			_mesh(root, _box(Vector3(PLOT_SIZE - 0.15, 0.1, 0.2)), soil,
				Vector3(0, 0.36, z), "SoilRow")

static func _seeded(root: Node3D, kind: String = "herb") -> void:
	var seed_mat := _glow(kind_art(kind)["seed"], 0.35)
	for row in 3:
		for i in 4:
			_mesh(root, _ball(0.055, 0.7), seed_mat,
				Vector3(-0.45 + float(i) * 0.3, 0.44,
					-0.42 + float(row) * 0.42), "Seed")

static func _watered(root: Node3D, kind: String = "herb") -> void:
	var drop_mat := StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.55, 0.78, 1.0, 0.85)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.metallic = 0.5
	drop_mat.roughness = 0.1
	drop_mat.emission_enabled = true
	drop_mat.emission = Color(0.4, 0.65, 1.0)
	drop_mat.emission_energy_multiplier = 0.5
	for row in 3:
		for i in 4:
			_mesh(root, _ball(0.05, 1.3), drop_mat,
				Vector3(-0.45 + float(i) * 0.3, 0.52,
					-0.42 + float(row) * 0.42), "Droplet")
	# First green: tiny sprouts breaking through.
	var leaf := Textures.material("leaf", kind_art(kind)["leaf"], 0.8)
	for i in 3:
		var at := Vector3(-0.42 + float(i) * 0.42, 0.42, 0.0)
		_mesh(root, _cone(0.03, 0.015, 0.22), leaf,
			at + Vector3(0, 0.11, 0), "SproutStem")
		_mesh(root, _ball(0.09, 0.75), leaf,
			at + Vector3(0, 0.28, 0), "SproutLeaf")

static func _plant(root: Node3D, refs: Dictionary, scale: float,
		full: bool, kind: String = "herb") -> void:
	var crop := Node3D.new()
	crop.name = "Crop"
	crop.set_meta("part", "Crop")
	crop.position = Vector3(0, 0.34, 0)
	root.add_child(crop)
	refs["crop"] = crop
	var stem := Textures.material("leaf", Color(0.3, 0.62, 0.3), 0.8)
	var art := kind_art(kind)
	var leaf := Textures.material("leaf",
		art["leaf"] if full else (art["leaf"] as Color).darkened(0.15), 0.8)
	var spots := [Vector2(-0.38, -0.38), Vector2(0.38, -0.38),
		Vector2(0, 0), Vector2(-0.38, 0.38), Vector2(0.38, 0.38)]
	for spot in spots:
		var h := 1.15 * scale
		_mesh(crop, _cone(0.05, 0.03, h), stem,
			Vector3(spot.x, h * 0.5, spot.y), "Stem")
		_mesh(crop, _ball(0.34 * scale + 0.08, 0.85), leaf,
			Vector3(spot.x, h + 0.18, spot.y), "Canopy")
		for side in [-1.0, 1.0]:
			var blade := _mesh(crop, _cone(0.16 * scale, 0.02, 0.55 * scale),
				leaf, Vector3(spot.x + side * 0.2 * scale, h * 0.55, spot.y),
				"LeafBlade")
			blade.rotation.z = side * -0.8
	if full:
		# Bright buds and a gold ring: ready to harvest, at a glance.
		var bud := _glow(art["fruit"], 1.9)
		for spot in spots:
			_mesh(crop, _ball(0.16), bud,
				Vector3(spot.x, 1.68, spot.y), "Bud")
		var ring_mat := StandardMaterial3D.new()
		ring_mat.albedo_color = Color(1.0, 0.82, 0.35, 0.6)
		ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var torus := TorusMesh.new()
		torus.inner_radius = 0.92
		torus.outer_radius = 1.05
		torus.rings = 32
		torus.ring_segments = 6
		_mesh(root, torus, ring_mat, Vector3(0, 0.1, 0), "ReadyRing")

## Floating timer bar above a half-grown plant: Micheal wants
## to see how close the 24h clock is at a glance. Fill is the
## clock progress (tend cuts included), label is time left.
const BAR_WIDTH := 1.6

static func build_timer_bar(parent: Node3D, at: Vector3) -> Dictionary:
	var root := Node3D.new()
	root.name = "PlotTimerBar"
	root.position = at + Vector3(0, 1.75, 0)
	parent.add_child(root)
	var bg := MeshInstance3D.new()
	var bg_mesh := BoxMesh.new()
	bg_mesh.size = Vector3(BAR_WIDTH + 0.08, 0.2, 0.04)
	bg.mesh = bg_mesh
	var bg_mat := StandardMaterial3D.new()
	bg_mat.albedo_color = Color(0.08, 0.1, 0.08, 0.85)
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg.material_override = bg_mat
	root.add_child(bg)
	var fill := MeshInstance3D.new()
	var fill_mesh := BoxMesh.new()
	fill_mesh.size = Vector3(1, 0.16, 0.05)
	fill.mesh = fill_mesh
	var fill_mat := StandardMaterial3D.new()
	fill_mat.albedo_color = Color(0.55, 1.0, 0.3)
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill.material_override = fill_mat
	fill.position.z = 0.01
	root.add_child(fill)
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 64
	label.pixel_size = 0.0055
	label.position = Vector3(0, 0.32, 0)
	label.modulate = Color(0.95, 1.0, 0.9)
	label.outline_size = 12
	root.add_child(label)
	return {"root": root, "fill": fill, "label": label}

## progress 0..1 of the 24h clock; label counts real time left.
static func set_timer_bar(refs: Dictionary, progress: float) -> void:
	var p := clampf(progress, 0.0, 1.0)
	var fill: MeshInstance3D = refs["fill"]
	fill.scale.x = maxf(0.001, BAR_WIDTH * p)
	fill.position.x = -BAR_WIDTH * 0.5 + BAR_WIDTH * p * 0.5
	var left := int(round((1.0 - p) * float(
		int(refs.get("span", HALF_GROW_SECONDS)))))
	var label: Label3D = refs["label"]
	if left >= 3600:
		label.text = "%dh left" % int(ceil(float(left) / 3600.0))
	elif left >= 60:
		label.text = "%dm left" % int(ceil(float(left) / 60.0))
	else:
		label.text = "ready"

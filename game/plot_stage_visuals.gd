extends RefCounted
## Plot stage visuals, Micheal's read (order changed
## 2026-12-23): bare dirt looks bare, hoe tend prepares
## it ready-to-plant (furrows, fertilizer rides that
## tend), seed goes in and you can see it, watering
## wets the ground, sprouts it, and THAT is when the
## clock starts. Watered to full runs on a real clock;
## every growing tend cuts 20% of the clock, so five
## tends finish it on the spot, each tend costing real
## watched time. Same total tends as the old order:
## the prepare tend replaced the watered-to-half tend.
## Harvest clears back to bare.
##
## The one call in farm.gd later, per plot on state change:
##   var plot_vis := PlotStageVisuals.build(self, stage, at)
##   # per frame, full grown bob: PlotStageVisuals.animate(plot_vis, t)
## Stage comes from PlotStageVisuals.advance(stage, action) with
## actions tend/plant/water/tend/harvest, or stage_for(plot)
## legacy meta states.

const Textures := preload("res://addons/skins/textures.gd")

const STAGES := ["empty", "prepared", "seeded", "watered",
	"half", "full"]
## Action ladder (Micheal 2026-12-23): bare tend prepares,
## prepared plants, seeded waters and the clock starts,
## growing tend cuts the clock (see clock_progress),
## five cuts finish it. Tend at half holds half.
const ADVANCE := {
	"empty": {"tend": "prepared"},
	"prepared": {"plant": "seeded"},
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

## Pest segment rate: growth_mult 0.85/0.65/0.40 by
## severity, 1.0 pest-free.
static func _segment_mult(plot: Dictionary) -> float:
	if plot.get("pest") is Dictionary:
		return clampf(float(
			plot.pest.get("growth_mult", 1.0)), 0.0, 1.0)
	return 1.0

## Base clock fraction accrued, cuts excluded. Banked
## segments (growth_banked up to growth_anchor, then
## the current segment rate) so a pest landing or
## clearing changes only the rate going forward.
## Round seventeen: elapsed times current mult rewound
## progress retroactively (83% to 33% on a severity-3
## landing) and tend-clearing snapped it back.
static func _base_progress(plot: Dictionary, now: int) -> float:
	var real_span := float(maxi(1, normalized_grow_span(plot)))
	var anchor := int(plot.get("growth_anchor", 0))
	if anchor > 0:
		return clampf(float(plot.get("growth_banked", 0.0))
			+ float(maxi(0, now - anchor))
			* _segment_mult(plot) / real_span, 0.0, 1.0)
	var elapsed := maxi(0, now - int(plot.get("half_at", now)))
	return clampf(float(elapsed) * _segment_mult(plot)
		/ real_span, 0.0, 1.0)

## Bank accrued growth at now and start a fresh segment
## at whatever rate applies next. Farm calls this the
## moment a pest lands and the moment tend clears it.
static func bank_growth(plot: Dictionary, now: int) -> void:
	if str(plot.get("state", "")) not in ["watered", "half"]:
		return
	plot["growth_banked"] = _base_progress(plot, now)
	plot["growth_anchor"] = now

## Grow clock progress 0..1: banked elapsed real time
## plus tend cuts. The clock starts at watering, so
## watered and half both accrue; bare, prepared, and
## dry seeded sit at zero however long they wait.
## Plot carries half_at (the watering stamp), tend_cuts,
## tend_cut_total, growth_banked, growth_anchor.
static func clock_progress(plot: Dictionary, now: int,
		_span: int = HALF_GROW_SECONDS) -> float:
	if str(plot.get("state", "")) not in ["watered", "half"]:
		return 1.0 if str(plot.get("state", "")) == "full" else 0.0
	return clampf(_base_progress(plot, now)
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
		timers_on: bool = false,
		grow_seconds: int = HALF_GROW_SECONDS) -> String:
	var state := str(plot.get("state", "empty"))
	match state:
		"ready", "full":
			return "full"
		"prepared", "tilled":
			# Tilled was the old name for worked soil
			# waiting on seed: that is prepared now.
			return "prepared"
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
	# Soil tells the story: pale and dry when bare, rich
	# worked brown with furrows when prepared ready to
	# plant, dark tilled when seeded, darkest with a wet
	# sheen once watered.
	var soil_color := Color(0.72, 0.6, 0.44)
	var wet := false
	match stage:
		"prepared":
			soil_color = Color(0.52, 0.37, 0.2)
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
	# No bed collision (Micheal 2026-12-21 05:33): "I
	# don't know why we have a hitbox on the side of the
	# plots to begin with we didn't before and it was
	# beautiful." The SG3-10 step-up box is gone; beds
	# are mesh only again, walk straight through/over a
	# plot at ground height, no stuck edge, no lift.
	if stage != "empty":
		for i in 3:
			var z := -0.42 + float(i) * 0.42
			_mesh(root, _box(Vector3(PLOT_SIZE - 0.15, 0.1, 0.2)), soil,
				Vector3(0, 0.36, z), "SoilRow")
	if stage == "prepared":
		# Ready-to-plant read (Micheal 2026-12-23):
		# dark furrow trenches cut between pale
		# worked ridges, no seed dots yet. Stripes
		# carry it at farm camera distance; the
		# fertilizer stones ride on top as usual.
		var furrow := Textures.material("dirt",
			Color(0.24, 0.15, 0.08), 0.9)
		var ridge := Textures.material("dirt",
			Color(0.66, 0.5, 0.3), 0.85)
		for i in 4:
			var z := -0.63 + float(i) * 0.42
			_mesh(root, _box(Vector3(PLOT_SIZE - 0.1, 0.06, 0.16)),
				furrow, Vector3(0, 0.345, z), "Furrow")
		for i in 3:
			var z := -0.42 + float(i) * 0.42
			_mesh(root, _box(Vector3(PLOT_SIZE - 0.18, 0.05, 0.13)),
				ridge, Vector3(0, 0.43, z), "Ridge")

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
	# First green, shaped like what it will become (Micheal
	# 2026-12-19: realistic stages, not reskins): wheat blades,
	# pepper cotyledons, herb rosette, mint leaf pairs, cap pins.
	var leaf := Textures.material("leaf", kind_art(kind)["leaf"], 0.8)
	for i in 3:
		var at := Vector3(-0.42 + float(i) * 0.42, 0.42, 0.0)
		match kind:
			"gold_wheat":
				for b in 3:
					var blade := _mesh(root, _cone(0.035, 0.004, 0.34), leaf,
						at + Vector3((float(b) - 1.0) * 0.07, 0.17, 0), "WheatBlade")
					blade.scale.z = 0.35
					blade.rotation.z = (float(b) - 1.0) * 0.35
			"ember_pepper":
				_mesh(root, _cone(0.025, 0.015, 0.2), leaf, at + Vector3(0, 0.1, 0), "PepperStem")
				for side in [-1.0, 1.0]:
					var cot := _mesh(root, _ball(0.085, 0.45), leaf,
						at + Vector3(side * 0.09, 0.22, 0), "PepperLeaf")
					cot.scale = Vector3(1.25, 1.0, 0.7)
					cot.rotation.z = side * -0.5
			"shadow_cap":
				var pin_mat := StandardMaterial3D.new()
				pin_mat.albedo_color = Color(0.92, 0.88, 0.8)
				_mesh(root, _cone(0.035, 0.05, 0.14), pin_mat, at + Vector3(0, 0.07, 0), "CapStem")
				_mesh(root, _ball(0.075, 0.8), leaf, at + Vector3(0, 0.17, 0), "CapTop")
			"swift_mint", "frost_mint":
				_mesh(root, _cone(0.02, 0.012, 0.18), leaf, at + Vector3(0, 0.09, 0), "MintStem")
				for side in [-1.0, 1.0]:
					var ml := _mesh(root, _ball(0.07, 0.4), leaf,
						at + Vector3(side * 0.08, 0.16, 0), "MintLeaf")
					ml.scale = Vector3(1.3, 1.0, 0.75)
					ml.rotation.z = side * -0.45
			_:
				for b in 4:
					var ang := float(b) * TAU / 4.0
					var hl := _mesh(root, _ball(0.075, 0.4), leaf,
						at + Vector3(cos(ang) * 0.09, 0.08, sin(ang) * 0.09), "HerbLeaf")
					hl.rotation.y = -ang
					hl.rotation.z = 0.5

## Deterministic jitter so every plot of a kind reads the same
## species but not stamped clones.
static func _jit(i: int, salt: float) -> float:
	return sin(float(i) * 12.9898 + salt * 78.233) * 0.5

static func _oval(parent: Node, mat: Material, at: Vector3,
		size: Vector3, part: String, tilt: float = 0.0) -> MeshInstance3D:
	var m := _mesh(parent, _ball(0.5, 1.0), mat, at, part)
	m.scale = size * 2.0
	m.rotation.z = tilt
	return m

## Real morphology per crop (Micheal 2026-12-19): wheat is
## stalks and grain heads, pepper is a branching bush with
## hanging fruit, herb a leafy rosette, mints runners with
## paired leaves (frost carries ice crystals), shadow cap a
## mushroom cluster. Half reads immature (green heads, green
## peppers, closed caps); full reads harvestable. No shared
## canopy/bud reskin anywhere.
static func _plant(root: Node3D, refs: Dictionary, scale: float,
		full: bool, kind: String = "herb") -> void:
	var crop := Node3D.new()
	crop.name = "Crop"
	crop.set_meta("part", "Crop")
	crop.position = Vector3(0, 0.34, 0)
	root.add_child(crop)
	refs["crop"] = crop
	var art := kind_art(kind)
	var leaf_col: Color = art["leaf"] if full else (art["leaf"] as Color).darkened(0.15)
	var leaf := Textures.material("leaf", leaf_col, 0.8)
	var stem := Textures.material("leaf", Color(0.3, 0.62, 0.3), 0.8)
	match kind:
		"gold_wheat":
			_wheat(crop, scale, full)
		"ember_pepper":
			_pepper(crop, scale, full, leaf, stem)
		"shadow_cap":
			_shadow_cap(crop, scale, full, leaf)
		"swift_mint", "frost_mint":
			_mint(crop, scale, full, leaf, stem, kind == "frost_mint")
		_:
			_herb(crop, scale, full, leaf)
	if full:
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

static func _wheat(crop: Node3D, scale: float, full: bool) -> void:
	# Green and upright at half; gold, heavy-headed, awned and
	# nodding at full. Stalk color ripens with the head.
	var stalk_mat := Textures.material("leaf",
		Color(0.85, 0.68, 0.28) if full else Color(0.42, 0.68, 0.3), 0.8)
	var head_mat := _glow(Color(0.92, 0.72, 0.3), 0.25) if full else \
		Textures.material("leaf", Color(0.5, 0.72, 0.32), 0.8)
	var i := 0
	for row in 3:
		for col in 3:
			var base := Vector3(-0.42 + float(col) * 0.42 + _jit(i, 1.0) * 0.08,
				0.0, -0.42 + float(row) * 0.42 + _jit(i, 2.0) * 0.08)
			var h := (1.45 if full else 1.0) * scale + _jit(i, 3.0) * 0.12
			var lean := _jit(i, 4.0) * (0.22 if full else 0.08)
			var stalk := _mesh(crop, _cone(0.022, 0.012, h), stalk_mat,
				base + Vector3(lean * h * 0.5, h * 0.5, 0), "WheatStalk")
			stalk.rotation.z = -lean
			for side in [-1.0, 1.0]:
				var blade := _mesh(crop, _cone(0.045, 0.004, 0.6 * scale), stalk_mat,
					base + Vector3(side * 0.14 * scale, h * 0.38, 0), "WheatBlade")
				blade.scale.z = 0.3
				blade.rotation.z = side * -0.85
			var head_at := base + Vector3(lean * h, h + 0.14 * scale, 0)
			var head := _mesh(crop, _cone(0.105 * scale, 0.03, 0.42 * scale),
				head_mat, head_at, "WheatHead")
			head.rotation.z = -lean * 1.6
			if full:
				for a in 3:
					var awn := _mesh(crop, _cone(0.006, 0.001, 0.34), head_mat,
						head_at + Vector3((float(a) - 1.0) * 0.05, 0.3, 0), "WheatAwn")
					awn.rotation.z = (float(a) - 1.0) * 0.4 - lean
			i += 1

static func _pepper(crop: Node3D, scale: float, full: bool,
		leaf: Material, stem: Material) -> void:
	# Branching bush, broad oval leaves. Half: white flowers and
	# small green peppers. Full: red tapered peppers hanging.
	var flower_mat := _glow(Color(0.97, 0.96, 0.9), 0.4)
	var green_mat := Textures.material("leaf", Color(0.35, 0.75, 0.3), 0.6)
	var red_mat := _glow(Color(0.95, 0.22, 0.1), 0.7)
	var spots := [Vector2(-0.36, -0.3), Vector2(0.36, -0.3), Vector2(0, 0.34)]
	var i := 0
	for spot in spots:
		var h := 0.95 * scale
		_mesh(crop, _cone(0.045, 0.025, h * 0.55), stem,
			Vector3(spot.x, h * 0.27, spot.y), "PepperStem")
		for b in 3:
			var ang := float(b) * TAU / 3.0 + _jit(i, 5.0)
			var branch := _mesh(crop, _cone(0.025, 0.012, h * 0.62), stem,
				Vector3(spot.x + cos(ang) * 0.13 * scale, h * 0.72,
					spot.y + sin(ang) * 0.13 * scale), "PepperBranch")
			branch.rotation.z = cos(ang) * 0.55
			branch.rotation.x = -sin(ang) * 0.55
		for l in 10:
			var ang := float(l) * TAU / 10.0 + _jit(i + l, 6.0) * 0.6
			var rad := (0.3 if l > 0 else 0.05) * scale
			var lf := _oval(crop, leaf,
				Vector3(spot.x + cos(ang) * rad, h * (0.62 + 0.3 * float(l % 3) / 2.0),
					spot.y + sin(ang) * rad),
				Vector3(0.21, 0.05, 0.14) * scale, "PepperLeaf", cos(ang) * 0.6)
			lf.rotation.y = -ang
		if full:
			for f in 5:
				var ang := float(f) * TAU / 5.0 + 0.4
				var fruit := _mesh(crop, _cone(0.012, 0.075, 0.34), red_mat,
					Vector3(spot.x + cos(ang) * 0.3 * scale, h * 0.55,
						spot.y + sin(ang) * 0.3 * scale), "PepperFruit")
				fruit.rotation.z = cos(ang) * 0.35
				fruit.rotation.x = -sin(ang) * 0.35
		else:
			for f in 3:
				var ang := float(f) * TAU / 3.0 + 0.3
				_mesh(crop, _ball(0.055, 0.7), flower_mat,
					Vector3(spot.x + cos(ang) * 0.28 * scale, h * 0.85,
						spot.y + sin(ang) * 0.28 * scale), "PepperFlower")
			for f in 2:
				var ang := float(f) * PI + 0.9
				_mesh(crop, _cone(0.01, 0.05, 0.2), green_mat,
					Vector3(spot.x + cos(ang) * 0.26 * scale, h * 0.55,
						spot.y + sin(ang) * 0.26 * scale), "PepperFruit")
		i += 1

static func _herb(crop: Node3D, scale: float, full: bool, leaf: Material) -> void:
	var flower_mat := _glow(Color(1.0, 0.78, 0.3), 0.9)
	var spots := [Vector2(-0.38, -0.38), Vector2(0.38, -0.38),
		Vector2(0, 0), Vector2(-0.38, 0.38), Vector2(0.38, 0.38)]
	for spot in spots:
		for l in 6:
			var ang := float(l) * TAU / 6.0
			var lf := _oval(crop, leaf,
				Vector3(spot.x + cos(ang) * 0.16 * scale, 0.16 * scale + 0.1 * float(l % 2),
					spot.y + sin(ang) * 0.16 * scale),
				Vector3(0.19, 0.045, 0.12) * scale, "HerbLeaf", cos(ang) * 0.7)
			lf.rotation.y = -ang
		_oval(crop, leaf, Vector3(spot.x, 0.34 * scale, spot.y),
			Vector3(0.16, 0.09, 0.16) * scale, "HerbHeart")
		if full:
			for f in 3:
				var ang := float(f) * TAU / 3.0
				_mesh(crop, _ball(0.06, 0.85), flower_mat,
					Vector3(spot.x + cos(ang) * 0.12, 0.52, spot.y + sin(ang) * 0.12),
					"HerbFlower")

static func _mint(crop: Node3D, scale: float, full: bool,
		leaf: Material, stem: Material, frost: bool) -> void:
	# Runners creeping the rows with paired leaves; frost mint
	# stands bluer with ice crystals at the tips.
	var tip_mat := _glow(Color(0.85, 0.97, 1.0), 1.1) if frost else \
		_glow(Color(0.6, 1.0, 0.9), 0.7)
	for row in 3:
		var z := -0.42 + float(row) * 0.42
		var runner := _mesh(crop, _box(Vector3(1.05, 0.035, 0.05)), stem,
			Vector3(0, 0.07, z), "MintRunner")
		runner.rotation.y = _jit(row, 7.0) * 0.15
		for n in 5:
			var x := -0.44 + float(n) * 0.22
			var lift := (0.42 if full else 0.3) * scale
			_mesh(crop, _cone(0.018, 0.01, lift), stem,
				Vector3(x, lift * 0.5 + 0.05, z), "MintStem")
			for side in [-1.0, 1.0]:
				var lf := _oval(crop, leaf,
					Vector3(x + side * 0.1 * scale, lift + 0.08, z),
					Vector3(0.14, 0.04, 0.095) * scale, "MintLeaf", side * -0.5)
				lf.rotation.y = side * 0.4
			if full or frost:
				var tip := _mesh(crop,
					_cone(0.045, 0.004, 0.2 if frost else 0.13), tip_mat,
					Vector3(x, lift + 0.2, z),
					"FrostCrystal" if frost else "MintTip")
				if frost:
					tip.rotation.z = _jit(row * 5 + n, 8.0) * 0.5

static func _shadow_cap(crop: Node3D, scale: float, full: bool, leaf: Material) -> void:
	# Mushroom cluster: cream stems, caps closed and dark at
	# half, opened wide with spots and glowing gills at full.
	var stem_mat := StandardMaterial3D.new()
	stem_mat.albedo_color = Color(0.9, 0.85, 0.75)
	var cap_mat := _glow(Color(0.55, 0.35, 0.9), 0.8) if full else leaf
	var gill_mat := _glow(Color(0.75, 0.55, 1.0), 1.6)
	var spot_mat := _glow(Color(0.95, 0.92, 1.0), 0.5)
	var places := [Vector2(0, 0), Vector2(-0.4, -0.35), Vector2(0.42, -0.3),
		Vector2(-0.35, 0.4), Vector2(0.38, 0.38), Vector2(-0.05, -0.45),
		Vector2(0.1, 0.45)]
	var i := 0
	for at in places:
		var big := 1.25 if i == 0 else 0.75 + absf(_jit(i, 9.0)) * 0.5
		var h := 0.62 * scale * big
		_mesh(crop, _cone(0.09 * big * scale, 0.06 * big * scale, h), stem_mat,
			Vector3(at.x, h * 0.5, at.y), "CapStem")
		var cap_r := (0.26 if full else 0.17) * scale * big
		var cap := _mesh(crop, _ball(cap_r, 0.55 if full else 0.85), cap_mat,
			Vector3(at.x, h + cap_r * 0.35, at.y), "CapTop")
		cap.rotation.z = _jit(i, 10.0) * 0.25
		if full:
			_mesh(crop, _cone(cap_r * 0.85, cap_r * 0.3, 0.07), gill_mat,
				Vector3(at.x, h + 0.02, at.y), "CapGills")
			for sp in 3:
				var ang := float(sp) * TAU / 3.0 + float(i)
				_mesh(crop, _ball(0.045 * big, 0.5), spot_mat,
					Vector3(at.x + cos(ang) * cap_r * 0.55,
						h + cap_r * 0.75, at.y + sin(ang) * cap_r * 0.55), "CapSpot")
		i += 1

## Crop time left only (Micheal 2026-12-21 06:06
## EST): no HP/ready bar, just smaller time text
## ticking in real time, hours and minutes, no
## milliseconds. Farm refreshes it every second.
static func build_timer_bar(parent: Node3D, at: Vector3) -> Dictionary:
	var root := Node3D.new()
	root.name = "PlotTimerBar"
	root.position = at + Vector3(0, 1.65, 0)
	parent.add_child(root)
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.pixel_size = 0.004
	# Yellow with black border, same size (Micheal
	# 2026-12-21 08:18 EST).
	label.modulate = Color(1.0, 0.85, 0.1)
	label.outline_modulate = Color(0, 0, 0)
	label.outline_size = 12
	root.add_child(label)
	return {"root": root, "label": label}

## progress 0..1 of the clock; label is time left
## in hours:minutes, minutes tracked, no seconds.
static func set_timer_bar(refs: Dictionary, progress: float) -> void:
	var p := clampf(progress, 0.0, 1.0)
	var left := int(ceil((1.0 - p) * float(
		int(refs.get("span", HALF_GROW_SECONDS)))))
	var label: Label3D = refs["label"]
	if left <= 0:
		label.text = "ready"
	else:
		label.text = "%d:%02d left" % [
			left / 3600, (left % 3600) / 60]

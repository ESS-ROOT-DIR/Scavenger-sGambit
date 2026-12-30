extends RefCounted
## Traversable procedural heightmap, plug-and-play.
##
## No class_name, no autoload, no gym coupling: preload this script,
## make an instance with a seed, query heights for spawns/nav, add
## flatten pads where structures or spawns must sit flat, then
## build(parent) for the visual ground plus matching collision.
##
## Deterministic: integer lattice hash value noise, no RNG stream,
## no String.hash(). Same seed + biome + pads = same heights on
## every device, so a seed is a test case.
##
## Shaping features, all plug-and-play parameters: ridged noise
## (sharp crests), valley carving (channels where a low-frequency
## field crosses zero), domain warp (bent, non-grid landforms),
## and steepness (>1 = tighter wavelength and taller, so tight
## hills turn climbable then blocked; <1 = rolling). Per-biome
## mixes ship traversable; set_features() pushes wilder country,
## and has_walkable_path() is the generation-time gate there.
##
## Traversability contract: slope classes are gradient magnitude
## (rise over run). walkable <= 0.45 (about 24 degrees, normal
## movement), climbable <= 0.90 (about 42 degrees, climb/step-up
## systems), blocked above that. Biome amplitudes and wavelengths
## are tuned so walkable paths cross the map corner to corner;
## tests/test_heightmap.gd proves it by grid BFS over many seeds.

const BIOMES := {
	"meadow": {"amp": 1.7, "wave": 42.0, "octaves": 4, "ridge": 0.15,
		"valley": 0.15, "warp": 4.0, "steep": 1.0, "tint": Color(0.42, 0.62, 0.34)},
	"forest": {"amp": 2.4, "wave": 36.0, "octaves": 4, "ridge": 0.35,
		"valley": 0.30, "warp": 6.0, "steep": 1.1, "tint": Color(0.30, 0.48, 0.28)},
	"desert": {"amp": 3.0, "wave": 46.0, "octaves": 3, "ridge": 0.45,
		"valley": 0.20, "warp": 8.0, "steep": 1.15, "tint": Color(0.82, 0.68, 0.42)},
	"snow": {"amp": 2.0, "wave": 34.0, "octaves": 4, "ridge": 0.55,
		"valley": 0.40, "warp": 5.0, "steep": 1.2, "tint": Color(0.88, 0.90, 0.94)},
}

const WALKABLE := 0
const CLIMBABLE := 1
const BLOCKED := 2
const WALK_SLOPE := 0.45
const CLIMB_SLOPE := 0.90

var seed_value: int
var size: float
var biome: String
var cell: float
var amp: float
var wave: float
var octaves: int
var ridge: float
var valley: float
var warp: float
var steepness: float
var tint: Color
var edge_fade: float
var _pads: Array = []  # {center: Vector2, radius, feather, height}
var _paths: Array = []  # {a: Vector2, b: Vector2, width, color: Color}
## Spatial index over pads: a gym world carries well over a
## hundred pads (every structure piece, spawn, and resource),
## and height_at runs per mesh vertex, per nav cell, and per
## slope sample. Bucketing pads into 16 m cells keeps each query
## to the handful of pads that can reach the point instead of
## scanning every pad every time (stage-build hitch).
const _PAD_BUCKET := 16.0
var _pad_grid := {}  # Vector2i -> Array of pad dictionaries
var _lattice_cache := {}  # packed int -> float, build sampling
var _sample_mutex := Mutex.new()
var _sample_heights := PackedFloat32Array()
var _sample_arrays: Array = []
var _sample_ready := false
var _sample_task := -1

func _init(p_seed: int = 1, p_size: float = 120.0, p_biome: String = "meadow", p_cell: float = 1.0) -> void:
	seed_value = p_seed
	size = maxf(p_size, 8.0)
	biome = p_biome if BIOMES.has(p_biome) else "meadow"
	cell = clampf(p_cell, 0.5, 8.0)
	var params: Dictionary = BIOMES[biome]
	amp = float(params["amp"])
	wave = float(params["wave"])
	octaves = int(params["octaves"])
	ridge = float(params["ridge"])
	valley = float(params["valley"])
	warp = float(params["warp"])
	steepness = float(params["steep"])
	tint = params["tint"]
	edge_fade = minf(12.0, size * 0.15)

## Override biome shaping for another game without forking.
func set_shaping(p_amp: float, p_wave: float, p_octaves: int = 4) -> void:
	amp = maxf(p_amp, 0.0)
	wave = maxf(p_wave, 4.0)
	octaves = clampi(p_octaves, 1, 6)

## Feature mix: ridge 0..1 ridged-noise weight (sharp crests),
## valley 0..1 channel carve depth as a fraction of amp, warp in
## metres of domain displacement, steepness multiplier (1 shipped
## country, 2+ tight steep hills with blocked faces). Call before
## add_pad() so pad heights sample the final terrain.
func set_features(p_ridge: float, p_valley: float, p_warp: float, p_steepness: float = 1.0) -> void:
	ridge = clampf(p_ridge, 0.0, 1.0)
	valley = clampf(p_valley, 0.0, 1.0)
	warp = clampf(p_warp, 0.0, 30.0)
	steepness = clampf(p_steepness, 0.25, 4.0)

## Flatten pad: terrain is exactly pad height inside radius, then
## feathers back to hills over feather metres. Height defaults to
## the unpadded terrain height at the centre, sampled now, so a
## pad added later never moves. Returns the pad height used.
func add_pad(center: Vector2, radius: float, feather: float = 8.0, height: float = NAN) -> float:
	var h := height
	if is_nan(h):
		h = _base_height(center.x, center.y)
	var pad := {"center": center, "radius": maxf(radius, 0.0),
		"feather": maxf(feather, 0.5), "height": h}
	_pads.append(pad)
	var reach: float = pad["radius"] + pad["feather"]
	var lo := Vector2i(floori((center.x - reach) / _PAD_BUCKET),
		floori((center.y - reach) / _PAD_BUCKET))
	var hi := Vector2i(floori((center.x + reach) / _PAD_BUCKET),
		floori((center.y + reach) / _PAD_BUCKET))
	for bx in range(lo.x, hi.x + 1):
		for bz in range(lo.y, hi.y + 1):
			var key := Vector2i(bx, bz)
			if not _pad_grid.has(key):
				_pad_grid[key] = []
			_pad_grid[key].append(pad)
	return h

func clear_pads() -> void:
	_pads.clear()
	_pad_grid.clear()

## Worn path segment: vertex colours blend toward color
## within width of the segment at build time, following
## the terrain exactly, zero extra meshes or draw calls.
## Visual only: heights, pads, and walkability never move.
## Call before build() / begin_sample_async(). A junk or
## non-positive width reads the 1.8 m default; a thin
## real width clamps to 0.2 m so it still paints.
func add_path(a: Vector2, b: Vector2, width: float = 1.8,
		color: Color = Color(0.45, 0.36, 0.26)) -> void:
	var w := width
	if is_nan(w) or is_inf(w) or w <= 0.0:
		w = 1.8
	_paths.append({"a": a, "b": b,
		"width": maxf(w, 0.2), "color": color})

func path_count() -> int:
	return _paths.size()

func clear_paths() -> void:
	_paths.clear()

## Distance from point to segment, for path blending
## and tests. A degenerate segment reads as its point.
static func segment_distance(p: Vector2, a: Vector2,
		b: Vector2) -> float:
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len2, 0.0, 1.0)
	return p.distance_to(a + ab * t)
func pad_count() -> int:
	return _pads.size()

## The one height query everything shares: spawns, nav, dressing,
## and the built mesh/collision all sample this function, so they
## can never disagree about where the ground is.
func height_at(x: float, z: float) -> float:
	var h := _base_height(x, z)
	var key := Vector2i(floori(x / _PAD_BUCKET), floori(z / _PAD_BUCKET))
	for pad in _pad_grid.get(key, []):
		var c: Vector2 = pad["center"]
		var dx := x - c.x
		var dz := z - c.y
		var r: float = pad["radius"]
		var f: float = pad["feather"]
		var reach := r + f
		var d2 := dx * dx + dz * dz
		if d2 <= r * r:
			h = float(pad["height"])
		elif d2 < reach * reach:
			var t := smoothstep(0.0, 1.0, (sqrt(d2) - r) / f)
			h = lerpf(float(pad["height"]), h, t)
	return h

func ground_position(x: float, z: float, y_offset: float = 0.0) -> Vector3:
	return Vector3(x, height_at(x, z) + y_offset, z)

## Gradient by central difference, rise over run per axis.
func gradient_at(x: float, z: float) -> Vector2:
	var e := 0.5
	return Vector2(
		(height_at(x + e, z) - height_at(x - e, z)) / (2.0 * e),
		(height_at(x, z + e) - height_at(x, z - e)) / (2.0 * e))

func slope_at(x: float, z: float) -> float:
	return gradient_at(x, z).length()

func class_at(x: float, z: float) -> int:
	var s := slope_at(x, z)
	if s <= WALK_SLOPE:
		return WALKABLE
	if s <= CLIMB_SLOPE:
		return CLIMBABLE
	return BLOCKED

func is_walkable(x: float, z: float) -> bool:
	return class_at(x, z) == WALKABLE

## Spawn/resource placement gate: inside the map with margin and
## slope at or under the caller's limit. Retry elsewhere on false;
## a pad at the accepted point then guarantees flat standing.
func placeable(x: float, z: float, max_slope: float = WALK_SLOPE, margin: float = 4.0) -> bool:
	var half := size * 0.5 - margin
	if absf(x) > half or absf(z) > half:
		return false
	return slope_at(x, z) <= max_slope

## Grid BFS over walkable cells, corner to corner (inset by one
## cell). Games can call this at generation time and reroll or
## flatten a road when a seed ever fails; the test suite proves
## shipped biome tunings pass across many seeds.
func has_walkable_path(step: float = 2.0) -> bool:
	var state := walkable_begin(step)
	while not walkable_step(state, 1 << 30):
		pass
	return bool(state["result"])


## Resumable walkable check: grid sampling rows and BFS
## pops in slices, so a loading cover can budget the
## corner-to-corner proof across frames instead of
## freezing one tick on it. Same grid, same BFS order,
## same result as the synchronous call.
func walkable_begin(step: float = 2.0) -> Dictionary:
	if not is_finite(step) or step <= 0.0:
		return {"step": step, "half": 0.0, "n": 0,
			"grid": PackedFloat32Array(), "row": 0,
			"seen": {}, "queue": [], "head": 0,
			"result": true, "done": true}
	var half := size * 0.5 - step
	var n := int((half * 2.0) / step) + 1
	var grid := PackedFloat32Array()
	grid.resize(maxi(n, 0) * maxi(n, 0))
	return {"step": step, "half": half, "n": n, "grid": grid,
		"row": 0, "seen": {}, "queue": [], "head": 0,
		"result": false, "done": false}


## Advance up to max_work units (grid rows while sampling,
## BFS pops after); true when the verdict is in
## state.result. A zero budget makes no progress.
func walkable_step(state: Dictionary, max_work: int) -> bool:
	if bool(state["done"]):
		return true
	var n: int = int(state["n"])
	if n < 2:
		state["result"] = true
		state["done"] = true
		return true
	var step: float = float(state["step"])
	var half: float = float(state["half"])
	var grid: PackedFloat32Array = state["grid"]
	# Sample the height grid once; slope from grid
	# neighbours. Per-cell gradient_at re-ran the full
	# noise field 4x per cell and dominated build time.
	var work := 0
	while int(state["row"]) < n and work < max_work:
		var iz: int = int(state["row"])
		for ix in n:
			grid[iz * n + ix] = height_at(
				-half + float(ix) * step,
				-half + float(iz) * step)
		state["row"] = iz + 1
		work += 1
	state["grid"] = grid
	if int(state["row"]) < n:
		return false
	var seen: Dictionary = state["seen"]
	var queue: Array = state["queue"]
	if queue.is_empty() and int(state["head"]) == 0:
		queue.append(Vector2i(0, 0))
		seen[Vector2i(0, 0)] = true
	var goal := Vector2i(n - 1, n - 1)
	var head: int = int(state["head"])
	var pops := 0
	while head < queue.size() and pops < max_work:
		var cur: Vector2i = queue[head]
		head += 1
		pops += 1
		if cur == goal:
			state["result"] = true
			state["done"] = true
			state["head"] = head
			return true
		for dir in [Vector2i(1, 0), Vector2i(-1, 0),
				Vector2i(0, 1), Vector2i(0, -1)]:
			var nxt: Vector2i = cur + dir
			if nxt.x < 0 or nxt.y < 0 or nxt.x >= n \
					or nxt.y >= n or seen.has(nxt):
				continue
			var gx := (grid[nxt.y * n + mini(nxt.x + 1, n - 1)]
				- grid[nxt.y * n + maxi(nxt.x - 1, 0)]) \
				/ (2.0 * step)
			var gz := (grid[mini(nxt.y + 1, n - 1) * n + nxt.x]
				- grid[maxi(nxt.y - 1, 0) * n + nxt.x]) \
				/ (2.0 * step)
			if Vector2(gx, gz).length() > WALK_SLOPE:
				continue
			seen[nxt] = true
			queue.append(nxt)
	state["head"] = head
	state["seen"] = seen
	state["queue"] = queue
	if head >= queue.size():
		state["result"] = false
		state["done"] = true
		return true
	return false

## Sample the height grid (the expensive part: ~15k height_at
## calls at 120 m / 1 m cell). Pure data, no scene access, so it
## is safe on a worker thread on a clone (see begin_sample_async).
func sample_grid() -> PackedFloat32Array:
	var n := int(round(size / cell)) + 1
	var step := size / float(n - 1)
	var half := size * 0.5
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = height_at(-half + float(ix) * step, -half + float(iz) * step)
	return heights

## Start sampling on WorkerThreadPool. The worker runs on a clone
## with its own lattice cache and pad index, so main-thread
## height_at/slope_at queries never race the worker. Poll
## sample_ready() per frame (never blocks), then build() on the
## main thread consumes the finished grid. Pads/params must be
## final before calling; later add_pad does not reach the clone.
func begin_sample_async() -> void:
	if _sample_task >= 0:
		return
	var clone = get_script().new(seed_value, size, biome, cell)
	clone.amp = amp; clone.wave = wave; clone.octaves = octaves
	clone.ridge = ridge; clone.valley = valley; clone.warp = warp
	clone.steepness = steepness; clone.tint = tint
	clone.edge_fade = edge_fade
	for pad in _pads:
		clone.add_pad(pad["center"], pad["radius"], pad["feather"], pad["height"])
	for path in _paths:
		clone.add_path(path["a"], path["b"], path["width"], path["color"])
	_sample_ready = false
	_sample_task = WorkerThreadPool.add_task(_sample_worker.bind(clone))

func _sample_worker(clone: RefCounted) -> void:
	var heights: PackedFloat32Array = clone.sample_grid()
	# Vertex, normal, colour, uv and index arrays are pure data, so
	# they are built here on the worker. The main thread then only
	# wraps them in an ArrayMesh (was ~50 ms of GDScript per stage).
	var arrays: Array = clone._mesh_arrays(heights)
	_sample_mutex.lock()
	_sample_heights = heights
	_sample_arrays = arrays
	_sample_ready = true
	_sample_mutex.unlock()

func sample_ready() -> bool:
	_sample_mutex.lock()
	var ready := _sample_ready
	_sample_mutex.unlock()
	return ready

## Block until the worker sample lands. Callers that overlap the
## sample with other build work call this at the end of the build:
## the ground then exists before the first physics frame, instead
## of landing on a worker-timing frame while bodies fall through
## the missing floor (regression variance, 2026-12-15).
func wait_sample() -> void:
	if _sample_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_sample_task)
		_sample_task = -1

## Mesh arrays for a sampled grid. Pre-sized and index-assigned:
## append and append_array([..]) per vertex and quad were most of
## the main-thread cost. Normals come from the grid itself, not
## from gradient_at per vertex.
func _mesh_arrays(heights: PackedFloat32Array) -> Array:
	var n := int(round(size / cell)) + 1
	var step := size / float(n - 1)
	var half := size * 0.5
	var count := n * n
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	verts.resize(count)
	normals.resize(count)
	colors.resize(count)
	uvs.resize(count)
	var inv := 1.0 / float(n - 1)
	for iz in n:
		var row := iz * n
		var z := -half + float(iz) * step
		var row_d := maxi(iz - 1, 0) * n
		var row_u := mini(iz + 1, n - 1) * n
		for ix in n:
			var i := row + ix
			var h: float = heights[i]
			verts[i] = Vector3(-half + float(ix) * step, h, z)
			var hl: float = heights[row + maxi(ix - 1, 0)]
			var hr: float = heights[row + mini(ix + 1, n - 1)]
			var hd: float = heights[row_d + ix]
			var hu: float = heights[row_u + ix]
			var g := Vector2((hr - hl) / (2.0 * step), (hu - hd) / (2.0 * step))
			normals[i] = Vector3(-g.x, 1.0, -g.y).normalized()
			var shade := clampf(0.82 + h * 0.10 - g.length() * 0.35, 0.45, 1.15)
			var vcolor := Color(tint.r * shade, tint.g * shade, tint.b * shade)
			var vx := -half + float(ix) * step
			for path in _paths:
				var pd := segment_distance(Vector2(vx, z), path["a"], path["b"])
				var pw: float = path["width"]
				if pd < pw:
					var blend := 1.0 - smoothstep(pw * 0.45, pw, pd)
					vcolor = vcolor.lerp(path["color"], blend * 0.85)
			colors[i] = vcolor
			uvs[i] = Vector2(float(ix) * inv, float(iz) * inv)
	var indices := PackedInt32Array()
	indices.resize((n - 1) * (n - 1) * 6)
	var w := 0
	for iz in n - 1:
		for ix in n - 1:
			var a := iz * n + ix
			var c := a + n
			indices[w] = a
			indices[w + 1] = a + 1
			indices[w + 2] = c
			indices[w + 3] = a + 1
			indices[w + 4] = c + 1
			indices[w + 5] = c
			w += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays

## Chunked build: terrain generation is the loading
## freeze on big maps. build_begin + build_step(rows)
## spread sampling, vertex rows, and index rows across
## frames behind a loading cover; the body lands in the
## tree only on the finishing step. A finished async
## sample seeds the heights, so the two paths compose.
## build() below keeps its one-call fast path.
var _build: Dictionary = {}

func build_begin(parent: Node, material: Material = null) -> void:
	var n := int(round(size / cell)) + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	var phase := 0
	_sample_mutex.lock()
	if _sample_ready and _sample_heights.size() == n * n:
		heights = _sample_heights
		phase = 1
	_sample_mutex.unlock()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	verts.resize(n * n)
	normals.resize(n * n)
	colors.resize(n * n)
	uvs.resize(n * n)
	var indices := PackedInt32Array()
	indices.resize((n - 1) * (n - 1) * 6)
	_build = {"parent": parent, "material": material, "n": n,
		"step": size / float(n - 1), "half": size * 0.5,
		"heights": heights, "verts": verts,
		"normals": normals, "colors": colors, "uvs": uvs,
		"indices": indices, "phase": phase, "row": 0,
		"body": null}


## The finished ground body, or null while a chunked
## build is still stepping (or none was begun).
func build_body() -> StaticBody3D:
	return _build.get("body") as StaticBody3D


## Process up to max_rows rows of the current phase.
## Returns true when the ground body is in the tree;
## a late call after finishing is done, not an error.
func build_step(max_rows: int) -> bool:
	if not _build.has("n"):
		return true
	var n: int = _build["n"]
	var step: float = _build["step"]
	var half: float = _build["half"]
	var heights: PackedFloat32Array = _build["heights"]
	var rows := 0
	while rows < maxi(max_rows, 0):
		var iz: int = _build["row"]
		if int(_build["phase"]) == 0:
			if iz >= n:
				_build["phase"] = 1
				_build["row"] = 0
				continue
			for ix in n:
				heights[iz * n + ix] = height_at(
					-half + float(ix) * step,
					-half + float(iz) * step)
			_build["heights"] = heights
		elif int(_build["phase"]) == 1:
			if iz >= n:
				_build["phase"] = 2
				_build["row"] = 0
				continue
			var verts: PackedVector3Array = _build["verts"]
			var normals: PackedVector3Array = _build["normals"]
			var colors: PackedColorArray = _build["colors"]
			var uvs: PackedVector2Array = _build["uvs"]
			var row_d := maxi(iz - 1, 0) * n
			var row_u := mini(iz + 1, n - 1) * n
			for ix in n:
				var i := iz * n + ix
				var h: float = heights[i]
				var vx := -half + float(ix) * step
				var vz := -half + float(iz) * step
				verts[i] = Vector3(vx, h, vz)
				var g := Vector2(
					(heights[iz * n + mini(ix + 1, n - 1)]
						- heights[iz * n + maxi(ix - 1, 0)])
						/ (2.0 * step),
					(heights[row_u + ix]
						- heights[row_d + ix]) / (2.0 * step))
				normals[i] = Vector3(-g.x, 1.0, -g.y).normalized()
				var shade := clampf(
					0.82 + h * 0.10 - g.length() * 0.35,
					0.45, 1.15)
				var vcolor := Color(tint.r * shade,
					tint.g * shade, tint.b * shade)
				for path in _paths:
					var pd := segment_distance(
						Vector2(vx, vz), path["a"], path["b"])
					var pw: float = path["width"]
					if pd < pw:
						var blend := 1.0 - smoothstep(
							pw * 0.45, pw, pd)
						vcolor = vcolor.lerp(
							path["color"], blend * 0.85)
				colors[i] = vcolor
				uvs[i] = Vector2(float(ix) / float(n - 1),
					float(iz) / float(n - 1))
			_build["verts"] = verts
			_build["normals"] = normals
			_build["colors"] = colors
			_build["uvs"] = uvs
		else:
			if iz >= n - 1:
				_finish_build()
				return true
			var indices: PackedInt32Array = _build["indices"]
			var w := iz * (n - 1) * 6
			for ix in n - 1:
				var a := iz * n + ix
				indices[w] = a
				indices[w + 1] = a + 1
				indices[w + 2] = a + n
				indices[w + 3] = a + 1
				indices[w + 4] = a + n + 1
				indices[w + 5] = a + n
				w += 6
			_build["indices"] = indices
		_build["row"] = iz + 1
		rows += 1
	return false


func _finish_build() -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _build["verts"]
	arrays[Mesh.ARRAY_NORMAL] = _build["normals"]
	arrays[Mesh.ARRAY_COLOR] = _build["colors"]
	arrays[Mesh.ARRAY_TEX_UV] = _build["uvs"]
	arrays[Mesh.ARRAY_INDEX] = _build["indices"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var body := StaticBody3D.new()
	body.name = "Heightmap"
	var view := MeshInstance3D.new()
	view.name = "Ground"
	view.mesh = mesh
	if _build["material"] != null:
		view.material_override = _build["material"]
	else:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.95
		view.material_override = mat
	body.add_child(view)
	var shape := HeightMapShape3D.new()
	shape.map_width = int(_build["n"])
	shape.map_depth = int(_build["n"])
	shape.map_data = _build["heights"]
	var collision := CollisionShape3D.new()
	collision.name = "GroundCollision"
	collision.shape = shape
	collision.scale = Vector3(float(_build["step"]), 1.0,
		float(_build["step"]))
	body.add_child(collision)
	(_build["parent"] as Node).add_child(body)
	_build = {"body": body}
## Build visual ground + collision under parent. One ArrayMesh and
## one HeightMapShape3D over identical samples, so collision
## matches the visual by construction. Vertex colours shade by
## height and slope over the biome tint; pass a material to use
## textured ground instead. Returns the StaticBody3D root.
func build(parent: Node, material: Material = null) -> StaticBody3D:
	var n := int(round(size / cell)) + 1
	var step := size / float(n - 1)
	var heights := PackedFloat32Array()
	var arrays: Array = []
	_sample_mutex.lock()
	if _sample_ready and _sample_heights.size() == n * n:
		heights = _sample_heights
		arrays = _sample_arrays
	_sample_mutex.unlock()
	if heights.is_empty():
		heights = sample_grid()
	if arrays.is_empty():
		arrays = _mesh_arrays(heights)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var body := StaticBody3D.new()
	body.name = "Heightmap"
	var view := MeshInstance3D.new()
	view.name = "Ground"
	view.mesh = mesh
	if material != null:
		view.material_override = material
	else:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.95
		view.material_override = mat
	body.add_child(view)
	var shape := HeightMapShape3D.new()
	shape.map_width = n
	shape.map_depth = n
	shape.map_data = heights
	var collision := CollisionShape3D.new()
	collision.name = "GroundCollision"
	collision.shape = shape
	collision.scale = Vector3(step, 1.0, step)
	body.add_child(collision)
	parent.add_child(body)
	return body

func _base_height(x: float, z: float) -> float:
	# Domain warp: bend the sampling field so ridges and valleys
	# wander instead of reading as a noise grid.
	var wx := x
	var wz := z
	if warp > 0.0:
		var ww := wave * 0.7
		wx += warp * _noise(x / ww, z / ww, 101)
		wz += warp * _noise(x / ww, z / ww, 102)
	# Steepness: tighter wavelength, taller hills. Gradient scales
	# roughly with steepness^1.5, so 2+ country blocks faces.
	var eff_amp := amp * sqrt(steepness)
	var a := eff_amp
	var w := wave / steepness
	var norm := 0.0
	var base := 0.0
	var ridged := 0.0
	for o in octaves:
		var n := _noise(wx / w, wz / w, o)
		base += a * n
		# Ridged octave: peaks where the field crosses zero.
		# Smooth parabola 1-2n^2, never 1-|n|: the absolute
		# value kinked the gradient at every crest line, so
		# bodies riding the terrain flipped vertical
		# velocity at each crest and read as bouncing.
		ridged += a * (1.0 - 2.0 * n * n)
		norm += a
		a *= 0.5
		w *= 0.5
	var h := lerpf(base, ridged, ridge) / maxf(norm, 0.001) * eff_amp
	# Valley carving: a separate low-frequency field; where it
	# crosses zero a channel is cut, depth valley*amp at centre.
	if valley > 0.0:
		var vw := wave * 1.6
		var v := _noise(wx / vw, wz / vw, 77)
		var channel := clampf(1.0 - absf(v) * 2.4, 0.0, 1.0)
		# Smoothstep the channel: the raw clamp kinked the
		# gradient at channel centre and rim, the same
		# bounce mechanism as the ridge kink.
		channel = channel * channel * (3.0 - 2.0 * channel)
		h -= valley * eff_amp * channel
		h += valley * eff_amp * 0.12
	# Edge fade: flat rim so nothing spawns half off a hillside at
	# the boundary and the mesh meets a flat skirt cleanly.
	var half := size * 0.5
	var edge_d := minf(half - absf(x), half - absf(z))
	var fade := smoothstep(0.0, 1.0, clampf(edge_d / edge_fade, 0.0, 1.0))
	return h * fade

## Tileable-free value noise: smoothstep-interpolated lattice
## hashes in [-1, 1]. Integer hash only, seed folded in per octave.
func _noise(x: float, z: float, octave: int) -> float:
	var ix := int(floor(x))
	var iz := int(floor(z))
	var fx := x - float(ix)
	var fz := z - float(iz)
	var sx := fx * fx * (3.0 - 2.0 * fx)
	var sz := fz * fz * (3.0 - 2.0 * fz)
	var a := _lattice(ix, iz, octave)
	var b := _lattice(ix + 1, iz, octave)
	var c := _lattice(ix, iz + 1, octave)
	var d := _lattice(ix + 1, iz + 1, octave)
	return lerpf(lerpf(a, b, sx), lerpf(c, d, sx), sz)

func _lattice(ix: int, iz: int, octave: int) -> float:
	# Memoized: grid sampling revisits the same lattice points
	# thousands of times across neighbouring vertices/octaves.
	if ix > -8192 and ix < 8192 and iz > -8192 and iz < 8192:
		var key := ((ix + 8192) << 28) | ((iz + 8192) << 14) | (octave + 128)
		var cached: Variant = _lattice_cache.get(key)
		if cached != null:
			return float(cached)
		var value := _lattice_raw(ix, iz, octave)
		_lattice_cache[key] = value
		return value
	return _lattice_raw(ix, iz, octave)

func _lattice_raw(ix: int, iz: int, octave: int) -> float:
	var h := seed_value * 374761393 + ix * 668265263 + iz * 2147483647 + octave * 1442695041
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 32767.5 - 1.0

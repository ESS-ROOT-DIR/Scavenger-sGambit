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
var _fast_grid := PackedFloat32Array()
var _fast_grid_n := 0
var _fast_grid_key := ""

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
	_pads.append({"center": center, "radius": maxf(radius, 0.0),
		"feather": maxf(feather, 0.5), "height": h})
	return h

func clear_pads() -> void:
	_pads.clear()
	_fast_grid.clear()
	_fast_grid_n = 0
	_fast_grid_key = ""

## Worn path segment: vertex colours blend toward color within
## width of the segment at build time. Follows terrain exactly,
## zero extra meshes or draw calls. Call before build().
func add_path(a: Vector2, b: Vector2, width: float = 1.8,
		color: Color = Color(0.45, 0.36, 0.26)) -> void:
	_paths.append({"a": a, "b": b, "width": maxf(width, 0.2), "color": color})

func path_count() -> int:
	return _paths.size()

## Distance from point to segment, for path blending and tests.
static func segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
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
	for pad in _pads:
		var c: Vector2 = pad["center"]
		var reach: float = float(pad["radius"]) + float(pad["feather"])
		var dx := x - c.x
		var dz := z - c.y
		if dx * dx + dz * dz >= reach * reach:
			continue
		var d := sqrt(dx * dx + dz * dz)
		var r: float = pad["radius"]
		var f: float = pad["feather"]
		if d <= r:
			h = float(pad["height"])
		elif d < r + f:
			var t := smoothstep(0.0, 1.0, (d - r) / f)
			h = lerpf(float(pad["height"]), h, t)
	return h

## Baked bilinear height for per-frame shadow/
## failsafe/orb reads (round 148). Analytic
## height_at stays the gameplay truth; this grid
## is rebuilt only when pads/shaping change.
func height_at_fast(x: float, z: float) -> float:
	var key := str(seed_value) + ":" + biome + ":" + str(size) + ":" + str(_pads.size()) + ":" + str(hash(_pads)) + ":" + str(amp) + ":" + str(ridge) + ":" + str(valley) + ":" + str(warp) + ":" + str(steepness)
	if _fast_grid_n == 0 or key != _fast_grid_key:
		_fast_grid_key = key
		_fast_grid_n = 121
		_fast_grid.resize(_fast_grid_n * _fast_grid_n)
		for iz in _fast_grid_n:
			for ix in _fast_grid_n:
				var gx := -size * 0.5 + size * float(ix) / float(_fast_grid_n - 1)
				var gz := -size * 0.5 + size * float(iz) / float(_fast_grid_n - 1)
				_fast_grid[iz * _fast_grid_n + ix] = height_at(gx, gz)
	var fx := clampf((x + size * 0.5) / size, 0.0, 1.0) * float(_fast_grid_n - 1)
	var fz := clampf((z + size * 0.5) / size, 0.0, 1.0) * float(_fast_grid_n - 1)
	var ix0 := mini(int(floor(fx)), _fast_grid_n - 2)
	var iz0 := mini(int(floor(fz)), _fast_grid_n - 2)
	var tx := fx - float(ix0)
	var tz := fz - float(iz0)
	var a := _fast_grid[iz0 * _fast_grid_n + ix0]
	var b := _fast_grid[iz0 * _fast_grid_n + ix0 + 1]
	var c := _fast_grid[(iz0 + 1) * _fast_grid_n + ix0]
	var d := _fast_grid[(iz0 + 1) * _fast_grid_n + ix0 + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)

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

## Resumable walkable check: grid sampling rows and BFS pops
## in slices, so the act transition can budget it behind the
## loading cover instead of freezing one tick on the whole
## corner-to-corner proof. Same grid, same BFS order, same
## result as the synchronous call.
func walkable_begin(step: float = 2.0) -> Dictionary:
	# Junk step (adoption slice five): a NaN step
	# sized the grid to int-min and wedged the BFS;
	# non-finite/non-positive reads done-true, the
	# synchronous caller never loops on it.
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
## BFS pops after); true when the verdict is in state.result.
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
	# Sample the height grid once; slope from grid neighbours.
	# Per-cell gradient_at re-ran the full noise field 4x per
	# cell and dominated act-build time (Act 3 start lag).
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

## Build visual ground + collision under parent. One ArrayMesh and
## one HeightMapShape3D over identical samples, so collision
## matches the visual by construction. Vertex colours shade by
## height and slope over the biome tint; pass a material to use
## textured ground instead. Returns the StaticBody3D root.
## Chunked build state: terrain generation is the act-transition
## freeze (746 ms headless, ~2 s on phone). build_begin +
## build_step(rows) spread it across frames behind the loading
## countdown so the numbers keep ticking instead of freezing.
var _build: Dictionary = {}

func build_begin(parent: Node, material: Material = null) -> void:
	var n := int(round(size / cell)) + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	# Pre-sized, index-assigned (adoption slice
	# five): append per vertex/quad was most of
	# the build cost. Values and order identical.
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
		"normals": normals, "colors": colors,
		"uvs": uvs, "indices": indices,
		"phase": 0, "row": 0, "body": null}

## The finished ground body, or null while a
## chunked build is still stepping (or none was
## begun). Pad-final timing unchanged: pads and
## paths still land before build_begin.
func build_body() -> StaticBody3D:
	return _build.get("body") as StaticBody3D

## Process up to max_rows rows of the current phase.
## Returns true when the ground body is in the tree.
func build_step(max_rows: int) -> bool:
	# After _finish_build, _build holds only {"body": ...};
	# a late step call is done, not an error. (Calling it
	# spammed 'n' key errors every frame: scatter pin.)
	if not _build.has("n"):
		return true
	var n: int = _build["n"]
	var step: float = _build["step"]
	var half: float = _build["half"]
	var heights: PackedFloat32Array = _build["heights"]
	var rows := 0
	while rows < max_rows:
		var iz: int = _build["row"]
		if int(_build["phase"]) == 0:
			if iz >= n:
				_build["phase"] = 1
				_build["row"] = 0
				continue
			for ix in n:
				heights[iz * n + ix] = height_at(
					-half + float(ix) * step, -half + float(iz) * step)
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
			for ix in n:
				var x := -half + float(ix) * step
				var z := -half + float(iz) * step
				var h: float = heights[iz * n + ix]
				verts[iz * n + ix] = Vector3(x, h, z)
				var gx := (heights[iz * n + mini(ix + 1, n - 1)] - heights[iz * n + maxi(ix - 1, 0)]) / (2.0 * step)
				var gz := (heights[mini(iz + 1, n - 1) * n + ix] - heights[maxi(iz - 1, 0) * n + ix]) / (2.0 * step)
				var g := Vector2(gx, gz)
				normals[iz * n + ix] = Vector3(-g.x, 1.0, -g.y).normalized()
				var shade := clampf(0.82 + h * 0.10 - g.length() * 0.35, 0.45, 1.15)
				var vcolor := Color(tint.r * shade, tint.g * shade, tint.b * shade)
				for path in _paths:
					var d := segment_distance(Vector2(x, z), path["a"], path["b"])
					var w: float = path["width"]
					if d < w:
						var blend := 1.0 - smoothstep(w * 0.45, w, d)
						vcolor = vcolor.lerp(path["color"], blend * 0.85)
				colors[iz * n + ix] = vcolor
				uvs[iz * n + ix] = Vector2(float(ix) / float(n - 1), float(iz) / float(n - 1))
			_build["verts"] = verts
			_build["normals"] = normals
			_build["colors"] = colors
			_build["uvs"] = uvs
		else:
			if iz >= n - 1:
				_finish_build()
				return true
			var indices: PackedInt32Array = _build["indices"]
			for ix in n - 1:
				var a := iz * n + ix
				var b := a + 1
				var c := a + n
				var d := c + 1
				var w := (iz * (n - 1) + ix) * 6
				indices[w] = a
				indices[w + 1] = b
				indices[w + 2] = c
				indices[w + 3] = b
				indices[w + 4] = d
				indices[w + 5] = c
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
	collision.scale = Vector3(float(_build["step"]), 1.0, float(_build["step"]))
	body.add_child(collision)
	(_build["parent"] as Node).add_child(body)
	_build["body"] = body
	_build = {"body": body}

func build(parent: Node, material: Material = null) -> StaticBody3D:
	build_begin(parent, material)
	while not build_step(100000):
		pass
	return _build.get("body")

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
		# Ridged octave: peaks where the field crosses
		# zero. Smooth parabola 1-2n^2, never 1-|n|:
		# the absolute value kinked the gradient at
		# every crest, so bodies riding Act 2+ terrain
		# flipped vertical velocity at each crest line
		# and read as bouncing (Micheal 2026-12-21
		# 07:21, everyone bounces after Act 1; Act 3
		# vy flips 129 to 10 over 8 walk lines).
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
		# Smoothstep the channel: raw clamp kinked the
		# gradient at the channel centre and rim, the
		# same bounce mechanism as the ridge kink.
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
	var h := seed_value * 374761393 + ix * 668265263 + iz * 2147483647 + octave * 1442695041
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 32767.5 - 1.0

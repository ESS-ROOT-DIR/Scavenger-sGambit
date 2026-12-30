# Heightmap

Traversable procedural heightmap addon, standalone. No
`class_name`, no autoload, no gym coupling: preload
`res://addons/heightmap/heightmap.gd` and instance it.

```gdscript
const Heightmap := preload("res://addons/heightmap/heightmap.gd")

var terrain = Heightmap.new(seed, 120.0, "forest")  # size, biome
terrain.add_pad(Vector2(10, -6), 11.0, 8.0)         # structure pad
terrain.add_pad(spawn_xz, 3.0, 6.0, 0.0)            # authored height
var y: float = terrain.height_at(x, z)              # spawns, nav
var ok: bool = terrain.placeable(x, z)              # slope gate
var cls: int = terrain.class_at(x, z)               # WALKABLE etc
terrain.set_features(0.8, 0.5, 6.0, 2.5)             # wild country
terrain.build(parent)                               # mesh+collision
```

- Deterministic seeded value-noise fBm, integer hash only, no RNG
  stream. Same seed, biome, and pads give identical heights.
- Biomes `meadow`, `forest`, `desert`, `snow` carry amplitude,
  wavelength, octaves, tint, and a feature mix. `set_shaping(amp,
  wave, octaves)` retunes for another game without forking.
- Shaping features via `set_features(ridge, valley, warp,
  steepness)`, called before `add_pad`: ridged noise for sharp
  crests, valley carving for channels, domain warp in metres so
  landforms wander, and steepness (1 shipped country, 2+ tight
  steep hills whose faces turn climbable then blocked). Shipped
  biome mixes stay traversable corner to corner; wilder mixes
  gate on `has_walkable_path()`.
- Flatten pads are the spawn-safety contract: exactly flat inside
  the radius, smoothstep feather back to hills. Pad height
  defaults to the unpadded centre height, or pass an authored
  height so structures keep their designed floor level.
- Slope classes by gradient: `WALKABLE` <= 0.45, `CLIMBABLE`
  <= 0.90, `BLOCKED` above. `has_walkable_path()` grid-BFS proves
  a walkable route corner to corner; call it at generation time
  and reroll or flatten a road if a custom shaping ever fails.
- `build(parent, material = null)` adds one `StaticBody3D` with an
  `ArrayMesh` ground (vertex-coloured by height and slope) and a
  `HeightMapShape3D` over identical samples, so collision matches
  the visual by construction. Edge fade flattens the rim.
- Async sample: `begin_sample_async()` samples and builds mesh
  arrays on a worker clone while the caller builds the rest of
  the world; `wait_sample()` blocks for whatever is left, then
  `build()` wraps the finished arrays. Land the ground before
  the first physics frame: a floor that appears on a
  worker-timing frame drops bodies through it for a
  load-dependent number of frames.
- Chunked build: `build_begin(parent, material)` +
  `build_step(rows)` spread sampling, vertex, and
  index rows across frames behind a loading cover;
  the body lands only on the finishing step
  (`build_body()` reads it, null while stepping).
  A finished async sample seeds the heights.
- Resumable walkable proof: `walkable_begin(step)` +
  `walkable_step(state, max_work)` slice grid rows
  and BFS pops; `has_walkable_path()` delegates to
  the same core, slope from sampled grid neighbours.
- Worn paths: `add_path(a, b, width, color)` blends vertex
  colours toward the path colour within `width` of the
  segment at build time, following the terrain exactly,
  zero extra meshes. Visual only: heights and walkability
  never move. Call before `build()` /
  `begin_sample_async()` (the worker clone carries paths);
  `path_count()` / `clear_paths()` / static
  `segment_distance(p, a, b)` round it out. Ridge and
  valley shaping is gradient-smooth (parabola crest,
  smoothstep channel), so riders never bounce on a
  crest-line kink.
- Tests: `tests/test_heightmap.gd`, headless, no gym scene.

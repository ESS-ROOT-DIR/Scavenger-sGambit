# edge_smoke

Edge smoke: rising particle streams just past a square map rim,
so an invisible barrier reads as smoke, not a wall.

- `EdgeSmokeToolkit.build(parent, half_extent)` returns four
  streams, one per side; density scales with side length,
  far sides culled by visibility range for lag.
- `amount` / `view_range` positional; look and motion via
  `opts` (color, rim_offset, base_height, quad_size, lifetime,
  spread, velocity/scale ranges, density_per_meter).
- Soft radial puff sprite generated in code, no textures to
  ship. Zero dependencies, no game state.

Install: copy the folder, one preload line per caller.
Tested by `tests/test_edge_smoke.gd`.

Junk is inert, never a script error: NAN extent and
null parents build nothing, junk opts read
shipped, extent/amount/lifetime/sizes clamp, and
velocity/scale ranges never invert.

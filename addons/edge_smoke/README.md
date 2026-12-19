# Edge Smoke Toolkit

Rising particle streams past a square map rim, so an
invisible barrier reads as smoke, not a wall (Hero gym
port). Matches at rim 60, farm at rim 40, one source.

Four streams, Hero density scaled by side length,
far sides culled by visibility range for lag. No
autoload, no game state.

Install: one preload line, `EdgeSmoke.build(parent,
half_extent, amount, view_range)` returns the streams.

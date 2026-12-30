# cooking_stations

A cooking yard: grill, cauldron, and brick oven in an
arc under a grass-roof hut, sitting logs in front,
torches at the edges. Caller owns panels and economy;
this owns placement, looks, kind routing, and idle fire.

- `positions(yard_at, facing_dir)` gives station spots;
  `nearest(at, spots)` and `prompt_for(id)` drive the
  Action prompt; `station_for_kind(kind)` routes recipe
  kinds through the caller `kind_to_station` table with
  a `default_station` fallback, never uncookable.
- `build(parent, spots, facing_yaw, ground_y)` builds
  stations plus hut and returns refs; `animate(refs, t)`
  runs flame flicker, brew bubbles, and fire lights.
- Titles, icons, spread, arc, and range are caller vars.
  Set `material_fn(kind, color, scale)` for textured
  materials; unwired, plain albedo stands in.

Install: copy the folder, one preload line.
Tested by `tests/test_cooking_stations.gd`.

Round 113: kinds, stations and spot keys normalize
(padded/StringName match clean), junk titles/refs/
ground hooks read defaults, NaN/INF/huge spread,
range and positions cap finite.

Round 144: cooking junk values are inert
(Variant entry points and caller vars,
bool/string is not spread/range/time, junk
tables/colors read shipped, Vector3/int
spots land, wrong-arity hooks inert).

Round 183: cooking junk second pass is inert
(string/container spread/range/yaw/time land,
wrapped kind/tables/parent/spots/hooks land,
vector/color shapes land, junk shipped).

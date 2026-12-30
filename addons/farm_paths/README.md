# farm_paths

Homestead paths from caller anchors: a paved road in
from off screen behind the house and workshop, a dirt
driveway to the mailbox, a straight stone path to the
cooking yard, and a curved dirt branch to the dock.
Visual only, no collision.

- Anchors are `{house, workshop, mailbox, spawn, yard,
  dock}` Vector2s; missing or junk anchors return `{}`.
- `routes(anchors)` returns id -> {points, width, kind}
  sampled smooth; `clear_of_paths(p, routes, margin)`
  keeps dressing and scatter out of the road.
- `build(parent, anchors, height_fn)` ribbons the
  routes over terrain and lays two-wide stepping stones.
- Widths, lift, edge, and road offset are caller vars.
  Set `material_fn(kind, color, scale)` for textured
  materials; unwired, plain albedo stands in.

Install: copy the folder, one preload line.
Tested by `tests/test_farm_paths.gd`.

Round 113: anchor keys normalize (padded/StringName
match clean), junk widths/heights read defaults,
NaN/INF/huge widths, edge and margins cap finite,
stone/sample counts bounded, junk build stays empty.

Round 145: farm paths junk values are inert
(Variant entry points and caller vars,
bool/string is not width/margin, Vector3/int
anchors and points land, padded route keys
hit, lone point blocks, wrong-arity hooks
inert).

Round 184: farm paths junk second pass is
inert (string/container widths/edge/margin
land, wrapped anchors/routes/parent/hooks
land, vector shapes land, junk shipped).

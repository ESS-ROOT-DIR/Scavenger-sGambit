# floor_clamp

Settle a body that sank below the terrain floor
without the bounce loop (lift high, gravity drops it
back into the slope, repeat). Pure decision; the
caller owns bodies and terrain.

- `FloorClampToolkit.decide(y, floor_y, now,
  last_lift, on_floor)` returns `{lift, y, vy}`.
- Lift only past the sink threshold (0.5); settle at
  floor + 0.05 with vy damped to -0.5; a 1s per-body
  cooldown stops repeat lifts.
- Deep sink (over 3.0) rescues immediately, cooldown
  or not. Grounded bodies never lift: on a steep
  slope the origin reads sunk while the capsule rests
  on the face, and the physics floor is the truth.
- Thresholds are caller parameters; junk heights
  never lift. Terrain is never adjusted.

Install: copy the folder, one preload line.
Tested by `tests/test_floor_clamp.gd`.

Junk is inert, never a launch: settle offset clamps
0..10 (never below the floor), settle vy clamps
-100..0 (damped, never launched up), threshold
never exceeds the deep sink (deep rescue always
reachable), cooldown caps at an hour, and junk
tuning reads shipped. Junk heights never lift.

Round 139: floor clamp junk values are inert
(Variant decide, bool/string heights and
tuning read shipped, explicit-bool grounded,
a junk clock cools down, deep still rescues).

Round 178: floor clamp junk second pass is
inert (string/container heights, clock, and
tuning land, bool is not a number, on_floor
explicit bool only, junk clock cools down).

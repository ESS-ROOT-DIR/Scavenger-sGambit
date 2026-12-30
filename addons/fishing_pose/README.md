# fishing_pose

Fishing pose with real grips on the pole. Two-bone IK;
no game data.

- `apply(player, pole, state, holding, delta)` writes
  one frame and returns grips/spin/reeling. State
  `"reeling"` while holding orbits the left hand on
  the crank close to the reel and spins an optional
  `ReelSpin` child of the pole; the right hand holds
  the butt tucked.
- Grip offsets are pole-local z caller vars
  (`grip_right_z`, `grip_left_z`, `reel_z`,
  `crank_radius`, `reel_spin_speed`) with shipped
  defaults.
- `clear()` hands the arms back to locomotion.
- Yaw reads `facing_yaw` (rename via `yaw_property`),
  falling back to `rotation.y`.

Install: copy the folder, one preload line.
Tested by `tests/test_fishing_pose.gd`.

Junk is inert, never NAN: null players/poles return
empty, NAN tuning reads shipped, grips/crank/speed/
delta clamp, spin stays wrapped finite, and junk
yaw values fall back to rotation.

Round 143: fishing junk values are inert
(Variant entry point and caller vars,
bool/string is not tuning or delta, holding
is explicit bool, padded yaw_property hits).

Round 182: fishing junk second pass is
inert (string/container delta, tuning, spin,
and yaw land, wrapped player/pole/state
land, holding stays explicit bool).

# skyhook_toolkit

Grapple geometry: `pick_target` chooses the nearest foe in the
facing cone (friends spared), `anchor_for` computes the arrival
point standing off toward the puller. The puller travels to the
anchor; the anchor never moves. Wall grapple anchors share the
same standoff math.

- `SkyhookToolkit.pick_target(origin, facing_yaw, candidates,
  is_friend)` with caller `min_range` / `max_range` / `cone_dot`
  (defaults 2.5m, 18m, 0.5). Empty friend Callable spares nobody.
- `SkyhookToolkit.anchor_for(origin, at, standoff, height)`;
  a zero-length pull anchors in place.
- `PULL_TIME` 0.6s is the suggested grapple dash duration; a
  plain dash never inherits it.
- Pure geometry, no scene tree. Callers own dash state, pull
  timers, and arrival.

Install: copy the folder, one preload line per caller.
Tested by `tests/test_skyhook_toolkit.gd`.

Junk is inert, never poison: impostor/junk/freed
candidates and NAN-position bodies are skipped,
wrong-arity `is_friend` spares nobody and junk
returns never spare, NAN origin/yaw picks nothing,
junk ranges/cone read shipped or clamp, junk
anchor inputs read zero/in-place and standoff/
height clamp 0..100, so anchors stay finite.

Round 141: skyhook junk values are inert
(Variant entry points, bool/string tuning
reads shipped, Vector2/int anchors land,
junk candidates/friend inert).

Round 180: skyhook junk second pass is inert
(string/container yaw, ranges, cone, and
anchor land, wrapped candidates/friend
land, junk friend returns never spare).

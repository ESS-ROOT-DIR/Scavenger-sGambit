# Gaps round 173: alignment slice thirteen

Micheal 2026-12-29: ensure Scavenger stays up to
date and aligned while staying its own game.
Baseline 507f077. Slices one to twelve landed at
debt 20, generic bucket empty. This slice is the
first duplicate invented tools: floor_clamp,
edge_smoke, contact_gate, the three smallest.
All three synced byte-identical from clean
b1d69a3 (mirrors verified identical), plugin
shells gained. Catalog defaults are the shipped
numbers exact in all three, so no caller tuning
was needed; the only adapters are renamed
constants and the farm smoke alpha moving into
opts, all outside the synced files.

## Synced, shipped law exact

- floor_clamp: sink threshold 0.5, settle at
  floor + 0.05 with vy -0.5, cooldown 1 s, deep
  sink 3.0 rescues inside cooldown, grounded
  bodies never lift (the Act 3/4 slope hop law).
  Catalog junk guards land: a NaN height used to
  lift (sink NaN read past the threshold), a NaN
  clock bypassed the cooldown; both now read
  inert. String heights land, bool is refused,
  junk tuning clamps and never launches.
  Adapter: rival_tick_toolkit reads
  DEFAULT_DEEP_SINK for its respawn-settling
  read. Main and rival decide call sites
  unchanged.
- edge_smoke: four streams at rim +0.5 (match
  60.5, farm 40.5), amount 340, lifetime 3.2,
  alpha 0.34, velocity 0.9 to 1.5, scale 1.4 to
  2.6, spread 12, quad 2.0, view range 58 match
  and 52 farm. Junk extent or null parent builds
  nothing instead of erroring. Adapter: farm
  passes its brighter 0.55 alpha as opts color
  Color(0.6, 0.65, 0.75, 0.55); live farm
  streams pinned at alpha 0.55.
- contact_gate: CONTACT_INTERVAL 0.25 and
  ZONE_INTERVAL 0.5 shipped exact, first hit
  lands, interval blocks, expiry reopens, NaN
  delta moves nothing, junk gate values erase,
  inf gate stands, NaN interval never blocks,
  inf interval blocks for good. Catalog adds:
  junk gate fails closed (no gate, no hit),
  huge finite interval caps at 3600 so finite
  never reads permanent. Adapters:
  player_autos_toolkit and rival_relic_procs
  read CONTACT_INTERVAL; round158 pin renamed
  with it.

## Eyes

Edge smoke before and after at 1280x720, south
stream from inside the rim, enlarged crops read:
same faint rising line at the horizon, same
density and alpha. Pixel diff is particle
placement across frames, not look. Harness
disables visibility-range culling, which culled
the streams whole under xvfb; shipped range 58
is pinned in the pin instead.
docs/shots/round173_edge_smoke_before.png and
docs/shots/round173_edge_smoke_after.png.

## Proof

Red first: pin 16 PASS / 13 FAIL (settled floor,
contact, and smoke checks green; catalog
defaults, junk guards, opts alpha, plugin
shells, manifest red). After:
test_overnight_round173_1219 29/29 truth gate,
manifest row exact 29 plus shot row, .uid and
.import pairs present.
Neighbors green: round158 26/26, round42
29/29, edge smoke farm name 13/13, edge smoke
swing 21/21, round18 contact checks pass inside
its named stale reds (texture quality row,
separation control, untouched paths), round47
stale red is the wolves pack count under the
later 9 to 12 law, untouched.
Full suite 561 PASS exact / floor 561 / boot
clean, truth-gate controls 1 green + 6 red.
INDEX 1,846 files, three copies md5-identical.
Compliance checker measured debt 20 to 17,
identical 24, diverged-approved 24,
game-only-approved 11, unapproved 0, missing
44. Ratchet lowered to 17, may only fall.
No tracked files deleted this slice.

Phone verdict owed: floor behavior on slopes
(no hop, no sink), edge smoke at match and
farm rims, contact hits landing as before
(orbital blades, fire and sanctuary zones).
Nothing closes on tree alone.

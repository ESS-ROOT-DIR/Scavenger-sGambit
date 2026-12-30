# Gaps round 171: alignment slice eleven

Micheal 2026-12-29: ensure Scavenger stays up to
date and aligned while staying its own game.
Baseline 69f6905. Slices one to ten landed at
debt 22. This slice is anim alone. Five diverged
shared files two-way merged, README written for
the shipped surface, plugin shells already
byte-identical.

## Synced byte-identical

frost_crystals.gd, vfx_pool.gd and tool_poses.gd
copied from the clean catalog (GodotSpike b1d69a3,
threedassests 769568c; consumer .uid kept).
Diffs audited firsthand with call sites; junk
guards land, shipped feel stays at the callers:

- Frost: tint, hold, counts and radii are caller
  vars shipping the settled defaults (ring 14 at
  3.2, 7 feet shards, 3s hold). Junk counts,
  radii and durations clamp, a missing target is
  inert, junk tick delta shatters nothing,
  rng_seed makes shard heights repeatable.
  Frost Nova caller in main unchanged.
- Vfx: caps, lives, particle lifetime and tiers
  are caller vars. Shipped feel stays at the main
  caller: ring_cap 16, burst_life 0.6,
  particle_lifetime 0.45, against catalog
  defaults 8, 0.85 and 0.7. Amount tiers exact
  (36 to 30, 80 to 48), junk position, speed,
  radius and delta read safe, unknown kind drops.
- Tool poses brought in explicit: farm already
  ships it, the game copy was byte-identical to
  catalog. Farm and batch18 preloads repointed to
  addons/anim/tool_poses.gd, game copy deleted,
  its .uid moved with it. Hoe pose law unchanged.

## Shipped law kept, guards merged

class_signatures.gd is catalog form except one
line: the haptics preload stays consumer
addons/anim/haptics.gd. Caller vars land at the
halved phone-lag defaults (ghost 0.27 by 1.6,
smoke 18/0.5, dust 18/0.4, wind 12/0.3), blink
ghost is the body-shaped capsule, never a box.

shield_bubble.gd takes catalog junk guards:
multi-pool find, junk pool reads zero, junk tick
delta inert, Wisp-only bubble visible. Class
tints, silhouette fit and the 0.18 alpha slope
are shipped law and stay exact (Merlin cyan
0.55/0.95/1.0, Atlas gold, Vesta green, Merlin
fit 0.78/1.18/0.78). Catalog tint and fit caller
vars not taken; the class tables are the caller.
Shield armor systems untouched, visual only.

limb_anim.gd takes catalog junk guards and caller
vars at exact shipped defaults (flinch 1.0/1.25,
decay 6.0, flash colors and 0.08/0.12 spans,
death angle -1.35, sink 0.35): junk speed reads
idle, junk phase, amp, delta, duration, cooldown
and farm interval read safe, flash materials are
per-instance and clear only their own overlay.
Kept shipped, catalog would regress each:
pantheon class flavor, held_weapon single owner
with fade and origin, kind gaits, pose flags
including princess_float, grapple pose,
follow-through, play_farm timing, eased attack
curves. Catalog burst_aim and anim_style override
not taken; HeldWeapon style law stands.

Consumer-only haptics.gd and pantheon_identity.gd
stay. Generic upstream value named: haptics
pattern vocabulary and throttle shape, pantheon
roster and detail table shape only. The addon
lands diverged-approved with the exact manifest
reason.

## Eyes

docs/shots/round171_anim_shield.png, enlarged
1600x900 frame check: blink ghost capsule beside
mage, shield and healer bubbles, all visible at
alpha 0.19 half pool, tints distinct cyan, gold
and green, fit per silhouette. Values identical
to shipped before the merge; no visual change
flagged. Any difference on the phone is a
regression report.

## Proof

Red first: pin 14 PASS / 19 FAIL (no caller vars,
junk erupt and thaw poisoned, junk pools read
nan, junk speed sprinted, tool poses game-side,
no README, manifest debt). After:
test_overnight_round171_1219 33/33, manifest row
exact 33 plus shot row, .uid pairs present.
Neighbors: frost batch42, vfx batch6, shield
batch12, tool batch18, limb batch1, gait knees
and haptics batch5 all failures 0. Named stale
reds: batch41, batch48 and batch50 expect the
pre-ruling violet mage tint and taller hat fit;
shipped cyan and fit unchanged by this slice.
Full suite 561 PASS exact / floor 561 / boot
clean, truth-gate controls 1 green + 6 red.
INDEX 1,834 files, three copies md5-identical.
Compliance checker measured debt 22 to 21,
ratchet lowered to 21, may only fall.

Phone verdict owed: shield bubbles still read
per class with Wisp pool visible, blink ghost
capsule, frost nova crystals, burst and ring
feel unchanged, farm tool poses unchanged.

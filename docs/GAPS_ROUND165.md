# Gaps round 165: alignment slice five

Micheal 2026-12-29: ensure Scavenger stays up to
date and aligned while staying its own game.
Baseline afedb9f. Slices one to four landed at
debt 38.

## Synced byte-identical

neutral_engage, cc_visuals: .gd and README copied
from the clean catalog (GodotSpike b1d69a3,
threedassests 769568c, mirrors verified identical
for all three addons in this slice). Both gain the
catalog plugin.cfg/plugin.gd shell they were
missing. Diffs audited firsthand with call sites:

- neutral_engage: Variant entry points, junk
  disposition/roll/chance/clocks inert, wrapped and
  string shapes land, linger caps at a day. Shipped
  defaults unchanged: engage chance 0.5 per act,
  defense linger 10s, provoked override, friendly
  never. FLAG, not quiet: the catalog genericized
  nemesis out of always-hunt. Shipped law keeps
  nemesis hunting the player by caller adapter in
  main _foe_candidates (nemesis maps to enemy for
  the hunt read only; disposition, targeting, and
  autos law untouched). Round46 neighbor moved to
  the catalog const names, nemesis assertion now
  pinned through the caller in the round165 pin.
- cc_visuals: Variant-safe config, junk meta
  clocks read clean, null body clean, colors and
  head height caller config at shipped defaults
  (gold stars 2.15, green coils, blue ring, root
  threshold 0.9), clear() added. FLAG, not quiet:
  the catalog dropped the stacking slots from the
  visual read. Shipped law keeps rope-trap root
  coils and disengage slow ring by caller mirror
  in main _cc_update: trap/disengage slots mirror
  into slow_left for the visual read only, slow
  slot restored exact after, movement code never
  sees the mirror.

## Hoe stroke: not synced, flagged loud

hoe_tend_anim did NOT sync. The catalog stroke is
the pre-round149 generic: different KEYS pose
table, shaft plane 0.10 through the body (the
exact read Micheal called out 2026-12-23),
whole-body tilt off the feet, no leg IK, no
planted staggered stance, no soil-depth hinge, no
foot_ground sampler (farm passes it; catalog
apply takes one arg fewer). No config hook exists
to restore the shipped pose through the caller.
The consumer stroke is phone-verified "Hoe sexy"
2026-12-23, tweaked for the game per Micheal
2026-12-25, so it stays and the manifest marks it
diverged-approved with that exact reason. Only
the catalog plugin shell was adopted. The stroke
is pinned exact in the round165 pin (period 1.6,
bite 0.46, drag 0.78, shaft 0.30, bite/lift pose
table values, foot_ground arg) so no future sync
can quiet-regress it. If Spike wants the sexy
stroke upstream, it ports from here, not over it.

Approved tweaks, game-only addons, and unused
catalog tools stayed out.

## CC and hoe eyes

docs/shots/round165_cc.png, round165_cc_crop.png,
round165_cc_disengage.png, round165_hoe_lift.png,
round165_hoe_impact.png, round165_hoe_drag.png at
1600x900 before and after, enlarged and read.
Before: player vine coils, stunned rival gold
stars, slowed rival blue ring, rope-trapped rival
green coils, disengage rival ring, all printed
true by the shot staging. After: same states true,
same colors, geometry, and placement in frame;
crop reads trap coils on the legs, gold stun orbs
at the head, blue slow ring at the ankles. Pixel
diff about 31k of 1.44M on the CC shots is HUD
save state (HP, shard count) and ambient
animation, not CC drift. Hoe frames before/after
read the same stroke: lift anticipation, blade
biting the bed at impact, drag trailing clods,
torso hinged, shaft clear of the body. Hoe file
untouched this round, frames are the proof.

## Manifest and ratchet truth

Manifest: neutral_engage, cc_visuals identical
with exact reasons, vendored_from b1d69a3;
hoe_tend_anim diverged-approved with exact
reason; audited round165. Checker against the
real catalog measures identical 14,
diverged-approved 16, diverged-debt 35,
game-only-approved 11, unapproved 0, missing 44.
Ratchet lowered 38 to the measured 35 in
tests/compliance_debt.txt, may only fall.

## Proof

Red first: pin 20 PASS / 6 FAIL, settled neutral,
CC state, hoe stroke, nemesis/trap/disengage
caller neighbors green; reds were catalog const
names, Variant entry, cc config, plugin shells.
After: tests/test_overnight_round165_1219.gd
31/31 truth gate, manifest row exact 31 plus shot
row, .uid pairs present, shot .import pairs
present.

Neighbors green: round46 neutral 13/13, cc
visuals 8/8, hoe tend 14/14, round149 hoe
23/23, artemis trap 25/25.

Full suite 561 PASS exact / floor 561 / boot
clean, controls 1 green + 6 red, compliance gate
green. INDEX rebuilt triplicated, 1,800 files,
three copies identical. Phone verdict owed: nemesis
still hunts you, neutral still half-engages and
full-defends when hit, rope trap coils and
disengage ring still read on bodies, hoe stroke
still sexy unchanged.

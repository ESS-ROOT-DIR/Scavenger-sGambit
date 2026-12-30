# Gaps round 167: alignment slice seven

Micheal 2026-12-29: ensure Scavenger stays up to
date and aligned while staying its own game.
Baseline cf80310. Slices one to six landed at
debt 32.

## Synced byte-identical

farm_paths, nemesis_toolkit, hud_toolkit:
.gd and README copied from the clean catalog
(GodotSpike b1d69a3, threedassests 769568c, mirrors
verified identical for all three addons except
.uid files). All three gain the catalog
plugin.cfg/plugin.gd shell they were missing.
Diffs audited firsthand with call sites; the
catalog genericized shipped data into caller
config, kept exact by caller adapters:

- farm_paths: instance kit, Variant anchors,
  junk widths/margins read defaults, material_fn
  hook. FLAG, not quiet: the catalog kit has no
  shop path, no second-field path, no dirt bed
  under the stones, and its driveway junction
  reads the mailbox anchor, which round 131
  moved to the road corner. The game adapter
  game/farm_path_routes.gd supplies hut/forge/
  tiki anchors, the spawn junction exact
  (spawn.y + 5.5), dirt-only shop route behind
  the shop toggle, field route behind the gift
  toggle, stone bed and core under the tiki
  stones in shipped child order, DirtDock names,
  and textured materials. Routes compute once
  per _build_paths and cache in path_refs;
  clearance walks the cached map directly, same
  math and cost as shipped, no per-frame or
  per-scatter re-parse. Plot order untouched.
  Stone wobble sign on the straight path is the
  catalog axis form, sub-decimeter, named here.
- nemesis_toolkit: Variant entry points, junk
  state/names/choices inert, ally and reward
  resolution injected. Terrain table and
  ACT5_INDEX moved to game/nemesis_act5.gd exact
  (five rows, clamp through catalog profile_at);
  main injects ally_for (friendly plus friendship
  500 gate) and resolve_kill resolvers, so the
  ally, first/repeat reward, and one-claim laws
  stand. Arena bonus untouched: Nightmare HP
  x1.5, damage x1.0 over the Act Four body, plus
  relic top-up, companion, and wolves. Prestige
  still Nightmare nemesis win only; secret
  Endless grading (1% day one to 20% cap day 21)
  untouched in main.
- hud_toolkit: instance kit, Variant state,
  junk values clean safe, portrait template,
  default title, palette and shield color are
  caller vars. FLAG, not quiet: the catalog
  shield overlay is the pre-round147 inset form
  (y68, 28 tall, soft alpha, gloss over), and
  wallets are currency_a/b. Main supplies the
  shipped portrait template, Atlas title, and
  hard-blue shield color, aliases gem/shard node
  keys and names, restores border/shadow/gloss
  and HP-gloss-under-shield order at build, and
  _fix_shield_overlay restores full bar height
  (y66, 32 tall, right edge x462, alpha 0.84,
  gloss 7) after every catalog update. Numbers
  stay on top. Wallet, unit frame, badge, XP
  segment geometry pinned exact.

Approved tweaks, game-only addons, and unused
catalog tools stayed out.

## HUD eyes

docs/shots/round167_hud_before.png and
round167_hud_after.png at 2400x1080, enlarged
crops read. Unit frame, wallet panels, portrait,
badge, and shield overlay sit in identical
geometry both runs; overlay printed position
(395.6, 66) size (66.4, 32) after. Pixel diff is
the live world behind the panel (seed and light)
plus HP numbers from save state between runs
(110/110 +22 before, 220/220 +44 after), not
panel drift. No geometry drift flagged.

## Manifest and ratchet truth

Manifest: farm_paths, nemesis_toolkit,
hud_toolkit identical with exact reasons,
vendored_from b1d69a3; audited round167. Checker
against the real catalog measures identical 20,
diverged-approved 16, diverged-debt 29,
game-only-approved 11, unapproved 0, missing 44.
Ratchet lowered 32 to the measured 29 in
tests/compliance_debt.txt, may only fall.

## Proof

Red first: pin 6 PASS / 24 FAIL before the sync
(settled nemesis identity, arena bonus, prestige,
secret grading, live shield geometry green;
adapter, junk guards, plugin shells, manifest
red). After:
tests/test_overnight_round167_1219.gd 30/30 truth
gate, manifest row exact 30 plus shot row, .uid
pairs present, shot .import pairs present.
String-pin ratchet held at budget: pin text
checks converted to behavior, total back within
772.

Neighbors green: farm paths 20/20, hud toolkit
15/15, nemesis toolkit 15/15 (one timing flake
14/15, rerun green), round131 10/10, round142
10/10, round147 19/19, vex xp armory 20/20.
Named stale reds in untouched shop-panel pins:
farm corrections script-errors on bag_panel
after its HUD checks pass 3/3, round29 shop rows
missing 11 FAIL; live farm paths pin round131
green proves the farm build stands.

Full suite 561 PASS exact / floor 561 / boot
clean, truth-gate controls 1 green + 6 red.
INDEX 1,819 files, three copies md5-identical.

Phone verdict owed: farm paths look (shop/field
dirt, stone bed), HUD shield/wallet look in a
live match, nemesis arena feel. Nothing closes
on tree alone.

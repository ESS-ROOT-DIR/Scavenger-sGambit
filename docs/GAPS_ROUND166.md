# Gaps round 166: alignment slice six

Micheal 2026-12-29: ensure Scavenger stays up to
date and aligned while staying its own game.
Baseline 2ddb2ce. Slices one to five landed at
debt 35.

## Synced byte-identical

pause_toolkit, scoreboard_toolkit, premium_catalog:
.gd and README copied from the clean catalog
(GodotSpike b1d69a3, threedassests 769568c, mirrors
verified identical for all three addons except
.uid files). All three gain the catalog
plugin.cfg/plugin.gd shell they were missing.
Diffs audited firsthand with call sites; the
catalog genericized shipped data into caller
config, kept exact by caller adapters:

- pause_toolkit: Variant entry points, junk
  origin/ids/visibility/hooks inert, duck-typed
  settings surface. FLAG, not quiet: the catalog
  dropped the shipped forced-choice list, the
  built-in SettingsUI, and the fixed entry rows.
  Main now supplies FORCED_PANELS exact (13 ids,
  all six can_user_replace sites), the real
  SettingsUI control, and explicit Settings
  subpanel / Main Menu exit rows, so pause is
  still only Resume, Settings, Main Menu, Back
  still returns to origin, forced choices still
  never user-replaced. Origin is Variant in the
  catalog; three main reads now type it String.
- scoreboard_toolkit: instance kit, junk rows
  clean safe (NaN/INF damage reads 0, string
  numerics land, bool is not a number), headings,
  colors, section/repeat words and limits are
  caller vars at shipped defaults. Portrait icon
  template is caller config; main supplies
  res://assets/icons/portrait_%s.png exact.
  Numbers, kill credit, rival person-only rows,
  zero-act omission, TOTAL sums pinned exact.
  Meta and main clean/totals/build ride instances.
- premium_catalog: instance kit, junk gems/prices
  never buy (NaN/bool gems refused, gems kept),
  junk registries/placements clean safe. Shipped
  defaults exact: decorations 50/90/140/200/275/
  350, profile slots 150/250/400, capacity 4,
  placements, rim 38, registry and profile paths.
  Farm, title, and meta ride instances; const
  reads became the catalog vars. Bundle, Gem
  Store, and mailbox grants untouched: $9.99
  bundle label exact, placeholder tap grants
  nothing, cash offers behind the release gate,
  63-premium mailbox package still buys the
  three slots for exactly 800 (round127 pin).

Approved tweaks, game-only addons, and unused
catalog tools stayed out.

## Pause, board, store eyes

docs/shots/round166_pause.png,
round166_scoreboard.png, round166_gem_store.png
at 2400x1080 before and after, enlarged and read.
Pause buttons printed ["Resume", "Settings",
"Main Menu"] both runs, same geometry and order.
Scoreboard fixture totals printed 240/1033/192/4
both runs; Act 1 and Act 3 rows, Vex and Jin
person rows with portraits, TOTAL row, same
geometry. Pixel diff on pause/board is the live
world behind the panel (seed and light), not
panel drift. Gem Store after is pixel-identical
to before: Starter $0.99, Remove Ads $4.99,
Bundle $9.99 tentative, Rewards page button.

## Manifest and ratchet truth

Manifest: pause_toolkit, scoreboard_toolkit,
premium_catalog identical with exact reasons,
vendored_from b1d69a3; audited round166. Checker
against the real catalog measures identical 17,
diverged-approved 16, diverged-debt 32,
game-only-approved 11, unapproved 0, missing 44.
Ratchet lowered 35 to the measured 32 in
tests/compliance_debt.txt, may only fall.

## Proof

Red first: pin 8 PASS / 7 FAIL before the sync
(settled pause entries, forced law, board totals
and render, premium prices green; adapter text,
junk guards, plugin shells red), one junk build
abort named and gated. After:
tests/test_overnight_round166_1219.gd 31/31 truth
gate, manifest row exact 31 plus shot row, .uid
pairs present, shot .import pairs present.

Neighbors green: pause origin 24/24, round15
forced gate 17/17, scoreboard toolkit 10/10,
preship security 14/14, round68 premium 23/23,
round107 placements 13/13, round127 mailbox
slots 8/8. Neighbor staging moved to the catalog
shapes (forced list caller data, entry rows,
kit instances); round68 shop staging now sets
shop_unlocked per the round131 toggle.

Full suite 561 PASS exact / floor 561 / boot
clean, controls 1 green + 6 red, compliance gate
green. INDEX rebuilt triplicated, 1,809 files,
three copies identical. Phone verdict owed: pause still only
Resume/Settings/Main Menu with Settings Back
returning to pause, forced relic draft still
refuses Bag/pause replacement, scoreboard rows
and portraits unchanged, Gem Store and farm
premium rows show the same prices, profile slots
still 150/250/400.

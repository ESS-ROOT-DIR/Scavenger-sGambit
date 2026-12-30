# Gaps round 163: alignment slice three

Micheal 2026-12-29: ensure Scavenger stays up to date
and aligned while staying its own game. Baseline
5eb3703. Slices one and two landed at debt 43.

## Synced byte-identical

shop_assist and atomic_json: .gd and README copied
from the clean catalog (GodotSpike b1d69a3,
threedassests 769568c, mirrors verified identical
for both). These were identical at round160; catalog
junk passes moved since. Diffs audited firsthand
with call sites:

- shop_assist: entry points take Variant, string and
  container prices/qty/wallet land, bool is not a
  number, padded/cased keys land exact-first, wrapped
  catalogs/config/hooks/colors land, wrong-arity hooks
  ignored, junk reads shipped. Defaults unchanged:
  sell_fraction 0.5, buy_markup 1.0, allow buy/sell
  true, default currency gold, all eight palette
  colors. Only outside caller is game/farm.gd Sell
  materials: sell-only, catalog from
  RunEconomy.sell_catalog, balances gold snapshot,
  inventory is meta.material_bank itself. The new
  _dictv returns the caller's dictionary, so in-place
  bank mutation stands; credit_fn arity 2 passes the
  hook gate; whole tier prices 1/2/4 exact; oversell
  and buy refused; credit refusal refunds goods;
  qty clamps to owned and confirm ready-light lit
  exactly when sellable. Relic Mastery workstation,
  vault, and trade live in farm.gd above the sell
  button, untouched.
- atomic_json: Variant entry points, StringName paths
  and keys land, numeric paths and non-dict data
  refused, numeric indent lands as spaces, BOM saves
  load, padded keys preserved verbatim. The
  addons/save/atomic_json.gd shim stays and settings
  still preloads the shim; meta, bindings,
  leaderboard, creator, cooldown, touch, and input
  callers unchanged. Pre-sync save text loads after
  the sync; corrupt and non-dict saves fall back
  empty; tab indent creator shape roundtrips.

No catalog default changed shipped behavior, so no
caller or adapter was needed. Approved tweaks,
game-only addons, and unused catalog tools stayed
out.

## Farm Shop eyes

docs/shots/round163_farm_shop.png and
round163_sell_interface.png at 2400x1080 before and
after the sync, enlarged and read: Farm Shop header,
Sell materials 116 banked, Relic Mastery Atlas
workstation with seal ready and Static Core Lv5 MAX,
seed rows locked grey and Gold Wheat lit green; sell
interface rows, owned counts, tier categories, exact
total, Sell button. Panel interiors zero differing
pixels before/after (farm shop 0 of 1,264,200, sell
interface 0 of 2,188,800 at threshold 8); the farm
behind the panels moved with dynamic daylight and
weather between shots. No panel drift shipped.

## Manifest and ratchet truth

Manifest: shop_assist and atomic_json identical with
exact reasons, vendored_from b1d69a3, audited
round163. Checker against the real catalog measures
identical 9, diverged-approved 15, diverged-debt
41, game-only-approved 11, unapproved 0, missing
44. Ratchet lowered 43 to the measured 41 in
tests/compliance_debt.txt, may only fall.

## Proof

Red first: pin 15 PASS / 2 FAIL, settled shop and
save neighbors green, the two junk entry-point gates
red (typed params script-error on junk and abort the
caller). After: tests/test_overnight_round163_1219.gd
26/26 truth gate, manifest row exact 26 plus shot
row, .uid pairs present, shot .import pairs present.

Neighbors green: round138 sell 11/11, round152
mastery 21/21, round160 10/10, round162 33/33.
Named stale red: best_practices 27/28, two orphan
webp .import sidecars in assets/icons with no source
file, untouched by this slice; every shop/save check
in it passes.

Full suite 561 PASS exact / floor 561 / boot clean
on rerun, controls 1 green + 6 red, compliance gate
green. First run showed failures: 1 with no named
FAIL line, the same flake shape as rounds
148/158/159/162; rerun green exact. INDEX rebuilt
triplicated, 1,786 files, three copies identical.
Phone verdict owed: Farm Shop Sell materials sell a
stack exact gold, Relic Mastery workstation under it
unchanged, save/settings load unchanged in hand.

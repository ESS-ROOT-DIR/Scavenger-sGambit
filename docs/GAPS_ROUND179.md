# Round 179: alignment slice nineteen, final (economy + input)

Baseline c87ecb4. Debt 2 to 0. Identical 38, diverged-approved 27,
diverged-debt 0, game-only-approved 11, unapproved 0, missing 44.
Ratchet 0. Alignment watchdog completion condition met: debt zero
with zero unapproved.

## Economy
Shared catalog/currency/grant/offer/reward_placement/wallet plus
claim_guard (wallet preloads it) byte-identical to clean catalog
b1d69a3, mirrors verified identical except uid, consumer uids kept.
Adapter game/economy_adapter.gd outside synced files reads prices
from Meta constants, never copies: bundle 999c, starter 99c first
week then 199c, Remove Ads 499c. Purchase placeholder refuses
through catalog wallet gate, grants and charges nothing. Billing
and ads unwired, gem store release-held, manual sell only, shards
instant and never sold, weekly reset untouched. No price or grant
changed by a unit.
Catalog-only omitted exact, no dead store/audit: economy_audit
(shipped audit store_guard/ad_rewards/release_gate, defaults
contradict shipped ad caps), placement_payout (placement-match
bands/coins absent), sell_policy (percent markup vs manual exact
value), shop_ui (hub Gem Store/farm shop shipped), store_adapter
(SDK seam, no caller while unwired).
Revival: economy rows out of DORMANT_QUARANTINE (59 to 53), export
excludes removed, registry counts updated same check counts.
Pin tests/test_round179_economy.gd 36/36, red first 15 FAIL.

## Input
Shared bindings/bindings_ui/plugin plus gamepad_layout,
gamepad_bindings_ui, input_compliance byte-identical. Adapter
game/input_adapter.gd plus game surfaces hold shipped law: ESDF
primary WASD fallback, 9 pad actions, catalog hotbar_prev/next/Q
cycle pruned (no weapon cycle), touch layout/safe insets, controls
door origin return. Catalog-only omitted exact: controls_panel
(two-tab vs shipped three-tab Touch), input_buffer (no shipped
preload, dead code).
Bindings renders 2400x1080 before/after pixel-identical all three
tabs (keyboard/gamepad/touch), diff bbox none. Rebind round-trip
save/load pinned, ESDF intact.
Pin tests/test_round179_input.gd 36/36, red first 16 PASS 20 FAIL.

## Proof
Full suite 561 PASS exact, floor 561, boot clean, controls 1 green
6 red. Compliance checker vs real catalog green at debt 0.
INDEX 1911 files rebuilt triplicated md5-identical.

Phone verdict owed: Gem Store taps grant nothing, Rewards labels,
farm manual sell; controls door tabs, rebind, pad capture in hand.
Nothing closes on tree alone.

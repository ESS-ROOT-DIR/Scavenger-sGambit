# Run economy: bank it, sell it by hand

Ported from the Hero3D economy front (2026-12-15), shaped by the
Store Charter. Policy lives in `game/run_economy.gd`, pure and
pinned; the match and meta layers apply it.

## Three currencies, never mixed

- **Gold** is the soft home currency. Materials never auto-sell
  (Micheal 2026-12-22): act wins bank them home into the
  material bank, home runs bank the rest, death banks nothing.
  The farm shop sells banked materials by hand through the
  manual sell interface, exact total shown first, paid whole:
  tier 1 pays 1, tier 2 pays 2, tier 3 pays 4, tier 4 pays 10,
  tier 5 pays 25 per unit. Duplicate heirloom weapons still
  melt to gold by tier.
- **Gems** are premium. No gem packs are sold: buy-shards and
  gem-pack SKUs were removed, and the old store guard is
  quarantined dormant (docs/DORMANT_QUARANTINE.md). The Gem
  Store carries the starter pack and Remove Ads placeholders,
  plus the debug-only bundle placeholder (decided: not sold
  in v1), none billing-wired; see
  docs/STORE_CHARTER.md and docs/AD_REWARDS.md. In a run gems
  are a trickle: tier 3 harvests drop a
  gem 5% of the time, tier 4 at 8%, tier 5 at 12%. Tier 1 and 2
  never drop gems, so early farming cannot be gem-farmed.
  Enemies carry a 3% chance, elites and rivals 10%.
- **Soul Shards** stay earned-only meta progression, with the
  charter rule 3 capped exception: starter pack / Remove Ads
  add +10 shards per reward claim within daily caps, and
  mini-quest earn-gate claims pay shards. Base ads and
  conversions grant none; gold and gems never convert.

## The gem

Purple diamond, its own flagship presentation, sexier than the
Hero3D original it descends from: faceted violet octahedron with
a white-hot core, spinning, shining, sparkles orbiting, halo
ring, pulse that quickens as it despawns. Ground drop, never
instant-banked, excluded from auto-sell and material conversion.
HUD shows the animated icon and number only, no words. Its own
falling ping on drop and rising chime on pickup. Purple reads as
Scavenger's at a glance and never confuses with gold or shards.

## Shops tie together

- Farm shop takes **gold**: seeds, consumables, convenience.
  The run feeds it through gold nodes, chests, quests,
  and manual selling of banked materials.
- Gem Store takes **cash offers only** (starter pack, Remove
  Ads; bundle not sold in v1), exact grants listed, no power, no
  pressure (charter); gems themselves are earned and spent,
  never packed for sale.
- Meta unlocks take **shards**: earned by playing, plus the
  capped exception and mini-quest claims above; never
  converted from gold or gems.
- One wallet/ledger underneath (vendored economy addon), source
  tags per faucet (`convert`, `gem_drop`, `iap`, `ad`), so
  faucet/sink balance is measurable instead of guessed.

## Heirlooms

One weapon per family per run counts toward the heirloom, as
locked in HEIRLOOMS.md. Counting per act/level was considered
and rejected: one strong run could forge an heirloom, and the
habit across runs is the point. Instead, a duplicate family
weapon brought home the same run melts to gold at four times its
tier value, so crafting extras still pays and nothing brought
home is ever worthless.

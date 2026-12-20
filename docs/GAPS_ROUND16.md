# Gaps, Round Sixteen: Save Tamper + Dormant

Overnight round sixteen, 2026-12-19. Method: three
read-only audits (save tamper, dormant dead preloads,
round-fifteen leftovers) against live callers after
round fifteen. Genuine headless gaps fixed here;
Micheal calls named, not guessed. Nothing closes on
tree alone; phone verdicts owed. Not pushed by this
round.

## Fixed this round

- Save tamper crash cluster. `apply_parsed` raw
  `int()`s crashed on wrong-typed fields (kept-relic
  level, recipe stock, potions, fish, farm timestamp,
  gift field version, nightmare days), and a runtime
  error aborts `apply_parsed` mid-way while
  `load_meta` continues into weekly season and save,
  so one bad field could persist half-applied state
  over the original. Reproduced red first:
  `int(dict)` at meta apply, pin wedged.
- New modular `addons/save_clean/` (gd + README +
  uid): one seam for untrusted save data, preload
  once, no autoload, data in cleaned data out.
  `integer/clamped_int/number` (finite, overflow
  clamped before conversion), `text` (real strings
  only, capped), `count_map`, `int_map`,
  `string_list`, `scalar_dict`, `plots`, `mail`.
- Meta routes through it: stocks (food, recipe, crop,
  bait, seed, gift), seed affix tiers, berry
  timestamps, farm plots in place (junk row becomes
  empty bed, position is identity, nested junk drops,
  empty pest drops because farm dot-accesses
  `pest.kind`), mail capped and cleaned, loadout /
  drafted relics / owned cartridges / fish affixes
  deduped and capped, weekly friend / season records
  scalar-cleaned, fish log and fishing shop fragments
  clean at load instead of re-saving bloat until the
  pond constructs.
- Vessel data normalizes through the creator seam at
  load, never scalar-flattened: legit nested body /
  skin / face / hair / outfit sections survive, junk
  seed/build values fall back to defaults. Creator
  `normalize` numeric reads are tamper-safe.
- Cartridge and arcade score cleaners crashed inside
  the cleaner on dict-valued best/score/playtime;
  rival state int keys and nested fish stock, and
  fish count cleaners, same class. All route through
  SaveClean with caps.
- Legacy count expansion capped: a tampered
  `potions: 100000000` materialized an item dict per
  unit at load and re-saved them. Item arrays and
  legacy expansion cap at 999 total.
- Future season week (`season_999999`) froze the
  weekly reset forever behind the rollback guard;
  far-future keys clean to empty and re-stamp current,
  wiping nothing. Future `season_start_unix` clamps
  to load time. `unbanked_shards` caps like shards.
  Tampered `gift_field_v` preserves plots instead of
  triggering the migration slice.
- Dormant: five callerless modules sat outside
  quarantine behind dead preload consts nobody used.
  Dead preloads removed from farm.gd (`pond_hud`),
  main.gd (`draft`, `hero_level_gates`), hotbar.gd
  (`item_icon`); `economy/grant` only quarantined
  modules preload. All five parked in the registry
  (55 to 60) and excluded from every export preset,
  kept with their pins, not deleted.
- Legacy `unbanked_shards` migrates into shards at
  load (earn-first used to zero it unpaid); weekly
  check after load still wipes a prior-week pile.
  Scoreboard clean caps act rows at 32, rivals per
  act at 16, endless loop 1..999.
- Matches shard shop: feat gate now includes the
  bundle bypass (`soulshard_purchases_unlocked`, same
  predicate as in-match store) and rows ready-light
  green exactly when buyable, gold when owned.
- Stale vessel pin updated truthfully: round fifteen
  shard toast states the paid amount, creature toast
  names the creature, rival toast names nobody.

## Audited, left for Micheal's call or next rounds

- Latent dormant cleaners (meta_state umbrella,
  heirlooms, ascension, prestige gate, season
  progress) still raw-convert; they have no shipped
  caller today. Fix before any revival wiring, per
  quarantine revival rule.
- Id containers (class relics, kept relics, relic
  affixes, adorned armor) accept unknown ids bounded
  by the new caps; whitelisting known relic/class ids
  is a named next slice. Bool/str laundering on entitlement
  flags remains (tamperer could set true directly;
  offline save is player-editable by design).
- Write-only meta fields persist in the save
  (active_food_doubled, farm_timestamp/carry,
  fish_affixes, mage_victory, nightmare_act3_clear):
  no shipped reader; dropping them is a save-compat
  call, named not guessed.
- Round fifteen calls unchanged: Endless eat-anytime
  meal action, manual weapon cycling vs best-weapon
  law, pest clock, stats save timing, ready-light
  rows, fat-finger rows, safe-area misses, Epic Cook
  Set, duplicate difficulty selector, prestige
  Friday gate, icon weight, string-ratchet blind
  spot, synergy ad triple, pierce, tier-4 fish,
  bundle/store guard, act_biomes.

Pin: tests/test_overnight_round16_1219.gd, 23 checks
with positive controls (valid save whole, valid rows
inside tampered save, cleaner unit positives).
Neighbors: dormant 19/19, preship security 14/14,
vessel 21/21, cartridge scores 21/21, fish log
29/29, fishing shop 32/32, pond hud 9/9, hero level
gates 10/10. Eyes: docs/shots/round16_gaps.png,
cleaned plots in place (full herb, empty junk bed,
watered mint), phone aspect; first staging read
small and was restaged closer.

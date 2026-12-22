# Gaps round one hundred twelve

Baseline `1e511ba`. Outside write-up relayed by Micheal
2026-12-22: seed sharing as treasure hunt, creator body
under class outfits, Endless procedural skins, listing
front-door line. Checked against code; landed only the
real gaps.

## Already true, pinned now

- Seed sharing exists: classes screen shows decimal and
  6-character code, Paste seed reads either name back,
  retry seed on results, `--seed=` for testers. Same seed,
  same terrain/spawns/scatter (`derive_seed` pure per act).
- Cartridge drop roll is deterministic in
  (source, seed, index) with rarity ceilings per source.
- Creator vessel rides under every mantle; homestead
  name is settable and persisted (`farm_name`).
- Endless rival respawns wear random creator skins;
  secret nemesis hides in that same churn.
- Listing already kept cartridges, radio, and Victrola
  secret; pin now guards that.

## Landed

- **Copy seed** button on the classes screen corner
  (Seed / Copy seed / Paste seed / Back). Sharing was
  hand-typing the code; now one tap copies it and the
  button confirms the copied code. Headless has no
  clipboard, so the pin reads the label; phone verdict
  owns the actual paste into a message.
- Listing front door: "Create your scavenger, then name
  your homestead." after the mantle lines. No secret
  systems named.

## Named, not built (outside claims vs tree)

- Cartridge drops are **not wired to chests or shrines**:
  `Cartridges.roll` has no live caller. Owned cartridges
  arrive through gift/choice paths today. Wiring seeded
  chest drops is a design call (prestige gating, spoil
  risk), Micheal's, not smuggled in here.
- Victrola records are not seed drops in code; radio and
  Victrola are final friend gifts, playback unwired.
- No 2P co-op unlock exists. Seed sharing is same-map
  hunting and reproducible bug reports, nothing more.
- Endless skins are random creator skins, not a separate
  procedural generator. Readability law stands: mantle
  silhouette first.

## Proof

- Pin `tests/test_overnight_round112_1219.gd` 10/10,
  red-first 3 FAIL (no Copy button, listing line absent).
- Neighbor round110 listing pin 22/22.
- Eyes: `docs/shots/round112_seed_corner.png`, corner
  stack enlarged, four fat buttons inside the border.

Phone verdict owed: Copy seed pastes into a message,
friend pastes it back and lands the same map.

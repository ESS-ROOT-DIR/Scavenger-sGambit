# Write-Only Metas and Low Guards

Overnight round nine audit, 2026-12-19. Method: every
`set_meta("key")` in game/ and addons/ cross-checked
against every `get_meta`/`has_meta`/`remove_meta` reader
in game/, addons/, and tests/. A write with no reader is
either dead state, a bug where the reader should exist,
or a vendored toolbox API tag. Each got one of those
three verdicts; nothing was deleted on suspicion alone.

## Removed: dead writes in ship code

- `nemesis_offer`, `nemesis_choice` (two sites),
  `nemesis_identity`, `nemesis_premium`,
  `nemesis_reward` in main.gd. The toolkit and locals
  own that flow; the metas were write-only copies.
- `portrait_node`, `unit_frame_class`,
  `unit_frame_nodes`. HUD nodes live in `_hud_nodes`;
  the shield/HP/XP metas tests read stay.
- `ensnared_until`. Trap slow meta already drives the
  root coils in cc_visuals; the timestamp read nothing.
- `monk_was_airborne`. Written every tick, read never.
- `skyhook_target`. Arrival closure owns the anchor.
- `act_seed_kind`. Companion seed drops roll by act in
  ActSeeds, never by node tag.

## Wired: the reader should have existed

- `mirror_nemesis` was stamped by become_mirror but
  identity was read from the display name string in
  three places. `main._is_mirror()` now reads the meta;
  a rename cannot un-mirror the body.
- `grapple_anchor` was the inverse bug: set once,
  never cleared, and `has_meta` decided dash length,
  so every dash after a first grapple lasted 0.6s
  instead of 0.18s. Pull length is now decided by the
  press itself (`SkyhookToolkit.PULL_TIME`), no meta.

## Kept: vendored toolbox API tags

`character_data`, `quality`, `shadow_size` (character
creator), `toast_text`, `value_label`, `slider`
(ui_kit), `phase` (procgen sway groups), and the
actor_skin / farm visual part tags are consumer-facing
tags in vendored addons. No ship reader today; kept as
API surface, named here so the next audit does not
re-litigate them.

## Read-only, still open

`highest_tier` and `immobile` (addons/ai/brain.gd) and
`swoop_y` (hero_motor_3d) are read but never written in
ship code, so those branches are dormant. Wiring them
is a behavior change (turret guarding, hover height),
not a cleanup; it needs its own slice and verdict.

## Low guards landed with this audit

- `Meta.earn` floors at zero like earn_gold/earn_gems;
  a negative shard earn drained the wallet before.
- `_earn_shards` refuses amount <= 0; a negative rival
  kill earn paid out before.
- `_gain_xp` / `_collect_xp` refuse amount <= 0; a
  negative collect drained the XP bar.
- `ClassWeapons.reduced` / `blast_reduced` floor
  damage at zero; negative damage returned negative.

Pin: tests/test_overnight_round9_1219.gd, 18 checks,
each refusal paired with a positive control.

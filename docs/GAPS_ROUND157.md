# Round 157: adoption slice four, fat leaves and ui_kit

Baseline 52300df. Micheal 2026-12-24 authorized
continuing Godot Spike adoption at Rook discretion
until complete. Fat leaves first, then ui_kit
honesty, then pause and panel fat bars.

## Landed

- fat_scrollbar is its own leaf now:
  addons/fat_scrollbar with apply(scroll, width,
  opts), wrap(scroll, content, gutter), null
  refusal. game/fat_scrollbar.gd deleted, every
  preload repointed (settings, bindings, gamepad,
  touch, hub, farm, matches, tests). No addon
  reaches into game/ for it anymore.
- fat_slider synced with opts (colors, grabber,
  corner, track margin, null refusal); defaults
  keep cached grabber textures, so settled slider
  surfaces read unchanged. ui_kit slider factory
  themes through those opts.
- ui_kit honesty adopted whole minus the
  attach_to_dev_portal tail: dev portal is not a
  Scavenger surface, so that divergence is
  approved in the manifest with the exact reason.
  Tabs 44px themed in every state, toggle, text
  field, progress, slider, dropdown popup, badge,
  and scroll states themed from tokens,
  apply_theme reskins all of them, disabled and
  read-only honored, focus skips hidden subtrees
  and read-only fields, badge font picks a
  readable contrast, junk clamps hold the 44px
  touch floor under degenerate scale tokens.
  KitScroll applies the fat bar on init;
  scroll_area re-applies themed at token width.
- Main panel bar: bag, crafting, skills, shop,
  and pause share one panel scroll in main.gd.
  The hand-rolled 48px width is now
  FatScrollbar.apply, same geometry, same 56px
  gutter, pause screen not squeezed, pause
  entries still exactly Resume, Settings,
  Main Menu.

## Eyes

Shots at phone aspect, docs/shots/round157_*.png
with .import pairs: creator, pause, bag, skills.
Creator sliders and scroll bar now read teal
accent themed where they were cream and gold;
that is the one visible look change and it is
Micheal's call on the phone. Pause and bag bars
read bright and fat, panel geometry unchanged,
rows clear of the bar.

## Proof

- Pin red first: 3 PASS / 20 FAIL. After:
  tests/test_overnight_round157_1219.gd 26/26
  through the truth gate, manifest row exact 26,
  shot row added.
- Neighbors: fat scrollbar 14/14, fat slider
  6/6, creator presets 10/10, pause origin
  24/24, cooldown prewire 12/12.
- Full suite 561 PASS exact, floor 561, boot
  clean, truth-gate controls 1 green + 6 red.
- Compliance measured against the real catalog:
  identical 4 (shop_assist, draft, fat_slider,
  fat_scrollbar), diverged-approved 1 (ui_kit),
  diverged-debt 58, game-only-approved 11,
  missing-from-consumer 46. Ratchet lowered
  60 to 58, may only fall. Sole catalog red
  stays the UiScale duplicate class, slice six.
- INDEX rebuilt, three copies md5-identical.

## Remaining adoption queue

5. Heightmap pre-size, projectile swept
   predicate, cleanse and contact guards, when
   touching those systems.
6. UiScale atomic leaf plus shim pair, only if
   decoupling is wanted.

Phone verdict owed: creator teal slider and bar
look, pause and panel bar feel. Nothing else
player-facing changed by design.

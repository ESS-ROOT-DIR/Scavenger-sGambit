# Round 154: adoption slice one, compliance re-audit

Baseline 466244b. Micheal 2026-12-24 approved the Godot
Spike clean refinements refiltering back as adoption
input and picked "Start adoption slice one". Paper
slice only: no code refinements adopted here.

## Honest counts, measured firsthand

Catalog: Godot Spike hero3d addons, 109 addons
(threed 91ef425, GodotSpike mirror 8368daf).
Consumer: Scavenger addons, 73. Packaging files
(plugin.cfg/plugin.gd/README.md) ignored, checker
rules. The old 58 diverged / 10 game-only audit was
pinned to a 103-addon catalog and a 69-addon consumer;
do not quote it.

- Shared addons: 62
- Identical: 1 (shop_assist)
- Diverged-debt: 61, none auto-approved
- Diverged-approved: 0
- Scavenger-only: 11, all waived with real reasons
- Catalog-only (missing-from-consumer): 47, info only
- Duplicate class_name: 1, UiScale consumer-vs-catalog
  (consumer ui/ui_scale.gd, catalog ui_scale/ui_scale.gd).
  No duplicate exists inside Scavenger today; copying
  the catalog leaf alone would create one.

Scavenger-only 11: damage_reaction_toolkit, dev_news,
dev_tools, player_autos_toolkit, premium_decorations,
relic_draft_toolkit, rival_class_abilities,
rival_glue_toolkit, rival_relic_procs,
rival_tick_toolkit, team_synergy_toolkit. Since the old
audit: dev_news and premium_decorations are new
game-only; release_gate entered the catalog and is now
shared diverged-debt; cleanse, draft and shop_assist
are new shared, shop_assist identical.

Diverged-debt 61: ai, anim, armor_toolkit, audio,
beam_stack_pips, blink_toolkit, cc_visuals,
character_creator, cleanse, combat, companions,
contact_gate, cooking_stations, countdown_ring,
crafting, crafting_hotbar_toolkit, draft, economy,
edge_smoke, endless_mode, farm_paths,
farm_status_panel, fat_slider, fishing_pose,
floor_clamp, game_clock, heightmap, held_weapon,
hero_controller, hero_controller_2d, hoe_tend_anim,
hud_toolkit, input, inventory, loot_chest_toolkit,
music_loop, nav, nemesis_toolkit, neutral_engage,
pause_toolkit, premium_catalog, procgen, quest,
release_gate, save, save_clean, scoreboard_toolkit,
services, skills, skins, skyhook_toolkit, slope_plant,
slow_toolkit, status_effects, stun_gate, talk_bubble,
title_border, transition_toolkit, ui, ui_kit,
watering_pose.

## Landed

- docs/COMPLIANCE_MANIFEST.json: refreshed manifest,
  73 consumer addons classified exactly once, 11
  game-only waivers with real reasons, 61 diverged-debt
  with no approved reason invented, shop_assist
  identical.
- tests/assets_compliance.py: checker CLI vendored
  verbatim from the catalog, dev tool only, tests/ is
  export-excluded.
- tests/compliance_gate.py plus
  tests/compliance_debt.txt ratchet at measured 61,
  may only fall. Default gate self-checks manifest
  against addons/ without needing the catalog tree:
  unclassified addon, junk status, unwaivered
  game-only, debt over ratchet, and duplicate
  class_name inside the consumer all fail.
  --catalog DIR runs the vendored checker at
  --debt-threshold=61 against the real catalog.
- tests/run_suite.sh: default run self-checks
  compliance before the suite; --compliance
  [catalog_dir] mode added. Suite floor unchanged.
- tests/test_overnight_round154_1219.gd pin, manifest
  row at exact count.

## Proof

- Checker against current catalog with the refreshed
  manifest at --debt-threshold=61: identical 1,
  diverged-debt 61, game-only-approved 11,
  game-only-unapproved 0, missing 47. Sole failure:
  duplicate class_name UiScale. That red is named, not
  waived; the atomic UiScale leaf+shim slice resolves
  it, weakening the gate does not.
- Positive controls (gate --self-test, synthetic
  trees): debt 2 over threshold 1 fails, debt 2 at
  threshold 2 passes, unwaivered game-only fails,
  duplicate class_name fails. All called right.
- Pin and full suite numbers in the round report;
  INDEX triplicated md5-identical.

## Next adoption slices, in order

1. Status/stun/slow junk-guard ports, one file per
   push, guards only: Spike files drop Ascension
   immunity, beam/vines slow math and cleanse keys,
   so raw copies are the conflict, guard logic is not.
   Each sync drops diverged-debt; lower the ratchet
   in the same landing, never raise it.
2. Free safe syncs riding any push: game_clock NaN
   deadline, draft junk guards, countdown_ring
   endpoints, hotbar safe-inset clamp, beam pips
   guards, procgen done latch.
3. Fat scrollbar leaf, then ui_kit honesty, then
   pause/panel fat bars. Creator and pause eyes owed;
   pause bar squeezes a pinned screen.
4. Heightmap pre-sized arrays, projectile swept
   predicate, cleanse/contact guards, when touching
   those systems. Projectile nearest-only and hotbar
   all-slot cooldown sweep are generalized defaults
   Scavenger does not take as-is.
5. UiScale atomic leaf+shim pair, which also clears
   the one checker failure above. Decoupling benefit
   only; deferrable until wanted.

Phone verdict owed: none, paper slice. Nothing player
facing changed.

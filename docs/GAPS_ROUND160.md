# Gaps round 160: tree walk, ducks in a row

Micheal 2026-12-25: addons are meant to be tweaked for each
game so as not to be generic, but use the tools at hand
instead of inventing as we go. Store and shop got confused,
relic upgrades information in the store.

## Store / Shop surfaces

Red first: pin 7 PASS / 2 FAIL. Mastery XP bar rendered in
hub class relic detail and in the shared bag/draft relic row
builder. Stores themselves were clean.

Fix: delete the two `RelicMastery.bar_text` appends outside
the farm Shop (hub class detail, main relic row). Affix
labels stay, they read what the relic is. Farm Shop header
renamed Farm Store to Farm Shop, the literal confusion in
one panel, tests updated.

Exact contents pinned with populated mastery state:
Gem Store premium offers and Rewards only, no relic rows.
Shard Shop class and shard unlocks at shipped prices and
gates, no mastery/vault/Own rows. Class detail and bag/draft
relic rows carry no mastery upgrade info. Farm bag carries
no workstation. Farm Shop carries Sell materials plus the
Relic Mastery workstation, seal, vault, trade, and no cash
store offers. Earned-choice upgrade panels (weekly kept
relic, nemesis reward, Gambit affix) and Endless settlement
readout are gameplay rewards, preserved by name.

Eyes: docs/shots/round160_gem_store.png and
round160_farm_shop.png, phone aspect, enlarged. Gem Store
offers only. Farm Shop header, Sell materials, Relic Mastery
workstation with Lv5 MAX bar.

## Tree walk: 58 diverged addons classified

Fan-out audit A-M and N-Z against the clean catalog,
diffs and call sites, no handwave approvals.

- Tweaked-for-game diverged-approved: 14. combat,
  endless_mode, nav, procgen, save, save_clean, skins,
  slope_plant, slow_toolkit, status_effects, stun_gate,
  transition_toolkit, ui, watering_pose. Exact reasons in
  docs/COMPLIANCE_MANIFEST.json. With ui_kit, approved 15.
- Generic sync candidate: 22. Two-way merges where the
  consumer moved ahead in places, queued by value.
- Duplicate invented tool: 22. Catalog already genericized
  the shipped behavior, adopt catalog plus named adapter,
  queued by value.
- Game-only waived: 11, unchanged.

Safe identical replacements landed: talk_bubble,
skyhook_toolkit, title_border, game_clock, countdown_ring
synced byte-identical. quest interaction, inventory, and
ui death_screen files synced. atomic_json leaf vendored,
save/atomic_json.gd is now the catalog shim, duplicate
tool resolved, input/services dependency unblocked.

Catalog moved after the round157/159 fat_slider and
ui_scale syncs, so the checker counts those two as debt
against the current catalog. Honest measured counts:
identical 9, diverged-approved 15, diverged-debt 41,
game-only-approved 11, missing-from-consumer 44.
Ratchet falls 58 to 41, may only fall.

Queue by value: contact_gate and floor_clamp const renames,
cleanse/blink adapters, economy sync after export check,
input duplicates in game/ vendored properly, then the
two-way syncs when their systems are touched. Catalog
files duplicated in game/ (tool_poses, aim_cone, input
set, camera_framing) named for a future slice, they do
not show in the manifest.

## Proof

Pin tests/test_overnight_round160_1219.gd exact count in
manifest, shot row added. Neighbors and full suite in the
round report. INDEX rebuilt triplicated.

Phone verdict owed: Gem Store and Shard Shop clean, class
and bag relic reads without mastery bar, Farm Shop header
and workstation, creator/pause/HUD unchanged after syncs.

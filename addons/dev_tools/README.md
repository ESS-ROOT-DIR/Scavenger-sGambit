# Dev tools: removed, restore by addon only

Serious business (Micheal, 2026-12-18): shipped Scavenger's Gambit
contains no dev tools. This folder is documentation only. It has no
GDScript, no scene, no autoload, and export presets exclude it.

Removed from shipped code:

- Matches Dev OFF / UNLOCK ALL / GOD / ASCENDED button and class bypass.
- Match GOD/ASCENDED state, settings rows, F9 toggle, number-key act jump,
  invulnerability, class/difficulty bypass, weapon/item/relic/point/shard grants.
- Farm Test Mode button, PC marker/acquire shortcut, Creative bag menus
  (items, foods, gear, cartridges, resets).
- Debug-build and test-mode rewarded-ad claims in farm, hub, and results.
  `dev:` impressions always reject in the claim gate.
- Character creator dev budget readout and UI kit dev-portal actions.

Restore contract, if Micheal ever asks:

1. Restore as a separate dev-tools addon from the Hero toolbox, never by
   re-adding hooks throughout game code.
2. One removable install line per scene, hooks in, no reach into saves
   except through explicit test fixtures.
3. Exclude the addon from every release export preset and prove the
   exported package has no dev entry points before any Play upload.
4. Keep `tests/test_no_dev_tools.gd` green for shipped code; restored
   tooling lives outside the shipped scan or the pin is changed only with
   Micheal's explicit word.

# Round eighty-five: Artemis killed, spawn, port, axe

Parent task 2026-12-21 14:13 EST: Artemis killed,
spawned normal, ported map, acts transition, axe.

Audit found two carryover seams:

- Rival bag cleared only when the player dealt the
  kill. Rival-on-rival and creature kills respawned
  Artemis with her whole bag free, supply cache
  stacking on top each act. Dead drops the bag
  whoever dealt it; player half-loot unchanged.
- Farming axe/pickaxe rode the act transition:
  _farming stayed true, attacker weapon stayed the
  axe, sync would not restore combat weapon while
  farming, and holding attack kept the axe as the
  combat weapon into the next act. Transition now
  puts the tool away and restores best weapon.
  The tool itself stays owned across acts.

Controls green before and after: respawn timer
12s armed, respawn ports to her spawn point
dropping in with brain off until landing, axe
owned across acts.

Pin: tests/test_overnight_round85_1219.gd, 5 checks.
Red first: bag 12 mithril kept, axe in hand after
transition. After: 5/5 PASS.

Phone verdicts owed: Artemis death/respawn feel,
axe away at act reveal.

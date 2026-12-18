# Rival glue toolkit

Modular rival spawn/configure helpers for Scavenger's
Gambit (chunk 5). Caller-applies: the game owns the
roster table, difficulty, seeds, synergy policy,
bodies, Brain wiring, placement, and match state;
this addon owns the roster staleness check, archetype
lookup, inherent starting weapons, body colors, fresh
rival relic drafting, the relic/auto-level stat block
a body is configured with, NPC mobility gates, and
portal drive assignment. Data in, configuration out,
policy in as hooks.

Install in one line:

```gdscript
const RivalGlueToolkit := preload("res://addons/rival_glue_toolkit/rival_glue_toolkit.gd")
```

Use:

- Roster rows are plain dictionaries
  `{name, archetype, hp}`.
- `archetype_at(roster, i)` is the grunt-safe lookup;
  `roster_stale(body_archetypes, roster)` says cached
  bodies no longer match the difficulty roster.
- `start_weapon(archetype)` is the inherent weapon id
  or empty for fists; `body_color(i)` is the spawn tint.
- `fresh_relics(pool, roster, start_count, seed_for,
  draft_pick)` drafts each slot's starting relics;
  `seed_for(i)` and
  `draft_pick(rest, owned, archetype, rng)` are the
  caller's seed and synergy policy hooks. Missing
  hooks draft nothing.
- `merged_totals(relic_totals, auto_totals, level)`
  folds auto-level parity and +10 HP per level into
  relic totals without mutating inputs;
  `stat_block(base_hp, hp_mult, damage_mult, totals,
  auto_totals, crit_base, bias)` is the body
  configuration the caller applies.
- `mobility(archetype, level, ...)` is the NPC dash/
  jump/climb gate block; `portal_drive(count, index,
  seed)` is the eager/normal/reluctant assignment.

Pin: `tests/test_rival_glue_toolkit.gd`.

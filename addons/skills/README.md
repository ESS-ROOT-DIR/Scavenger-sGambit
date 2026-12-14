# Skills

A skill tree: data is one `.tres` per node, logic lives in
`skill_tree.gd`, and the game decides how points are earned and how
effects are applied.

- `skill.gd` - one node: id, title, description, cost, prerequisites,
  exclusive group, effects dictionary, and pool.
- `skill_tree.gd` - points, `can_unlock` / `unlock`, effect totals,
  and `grant`, the free shrine path.
- Pool rule: `tree` skills are bought with points by players and
  Brains alike. `shrine` and `cursed_shrine` relics are only ever
  granted, so an auto-spending Brain cannot brick its build on a
  trade-off relic.
- Effects may be negative: a cursed relic trades a cost for an
  upside. Applying a negative effect safely at any health is the
  game's job and must be tested before shrine grants go live.

Vendored from the Hero3D toolbox; see `VENDORED.md` at repo root.

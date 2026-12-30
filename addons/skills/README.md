# Skills

A skill tree: data is one `.tres` per node in `data/skills/`
(19 skills ship), logic lives in `skill_tree.gd`, the screen lives
in `skill_tree_ui.gd`, and the game decides how points are earned
and how effects are applied. Nothing here is an autoload or a
`class_name`: preload the scripts and instantiate them, the way
`demo/gym.gd` does.

## Skill

`skill.gd` is a `Resource`:

- `id`, `title`, `description`
- `cost`: skill points to unlock (1 or 2 in the shipped tree)
- `prereqs`: skill ids that must be unlocked first
- `exclusive_group`: unlocking one skill in a group locks the rest
  of the group. The three specialization paths (Ballistics, Track
  and Ambush, Thorns and Poise) share the `specialization` group.
- `effects`: stat to amount, e.g. `{"max_health": 10.0, "damage": 0.1}`

Stats the gym applies on unlock: `max_health`, `max_health_pct`,
`armor`, `damage`, `secondary_damage`, `move_speed`, `shield`,
`dash_chance`, `crit_chance`, `crit_mult`, `dash_cooldown`,
`crouch_crit`, `ambush` (also grants `back_attack_bonus` +2),
`thorns`, `projectile_speed`. Two shipped effects have no
handler line and are silently ignored: `crossbow` and
`fan_of_knives` (the fan checks `is_unlocked` directly instead;
crossbow crafting is not gated by its skill). A new stat is a new line in the game's unlock
handler; an effect stat with no handler line is silently ignored.
Foes run the same tree through the actor factory and the gym's NPC
handler, which mirrors the hero handler except `crit_chance`,
which NPCs never gain.

## SkillTree

`skill_tree.gd` is a `Node`; `points` is readable, signals are
`unlocked(skill)` and `points_changed(points)`.

- `load_skills(list)` registers the nodes by id. The gym loads
  every `.tres` in `data/skills/`, so a new skill is just a new
  file and lands in the hero's tree and every foe's tree at once.
- `add_points(n)` grants points. The gym grants one per level-up,
  to the hero and to foes.
- `can_unlock(skill)` checks not already unlocked, points, prereqs
  and the exclusive group.
- `unlock(skill)` spends the points and emits `unlocked(skill)`;
  it returns false and spends nothing when `can_unlock` fails.
- `effect_total(stat)` sums one stat across unlocked nodes.
- `revoke(id)` removes one granted skill, points and
  other skills untouched, no refund baked in; swap and
  respec callers decide points. False when the id was
  not unlocked, and the id can be granted again after.
- `available()` lists the nodes that can be unlocked right now;
  `skill(id)`, `all_skills()`, `skill_count()`, `is_unlocked(id)`
  and `unlocked_skills()` read the tree back.

## The UI

`skill_tree_ui.gd` is a `Control`: `bind(tree)`, optional
`bind_localizer(localizer)`, then `open()` / `close()`, signal
`closed`. One row per skill with cost, prerequisites and an Unlock
button when it can be bought; it refreshes live on points and
unlock changes. The gym opens it from the pause menu, and Auto
spends the hero's points in a fixed order on level-up, so the
screen is for manual play.

Junk cannot mint points or void the tree: null, blank-id, and
non-skill rows are skipped on load, only the exact loaded skill
unlocks or grants, a negative cost reads 0, negative point
grants are inert, and junk effect values read 0.

Junk cannot void the skill panel: junk rows are skipped,
junk points/cost read 0, junk prereqs are dropped, and
null/junk binds unbind instead of crashing.

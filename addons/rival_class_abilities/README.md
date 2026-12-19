# Rival class abilities toolkit

Modular rival class-ability parity for Scavenger's
Gambit. Caller-applies: this addon owns the pure plan
(which class ability a rival fires now, at the
player-matching cooldown, under the player gates:
Artemis trap level 1, class dash level 3, class jump
level 5). The game owns bodies, foe candidates,
disposition, VFX, damage, and applying the plan.

Install in one line:

```gdscript
const RivalClassAbilities := preload("res://addons/rival_class_abilities/rival_class_abilities.gd")
```

Use: `plan(archetype, level, foe_dist, hp_frac,
disposition)` returns `{action, cooldown}` or `{}`.
`foe_dist` is the nearest disposition-gated foe
candidate distance (1e9 for none). Neutral/friendly
Lilith never veils or shadow-steps.

Pin: `tests/test_rival_parity_icons_safe.gd`.

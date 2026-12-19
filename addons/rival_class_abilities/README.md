# Rival class abilities toolkit

Modular rival class-ability parity for Scavenger's
Gambit. Plans plus dispatch: this addon owns the pure
plan (which class ability a rival fires now, at the
player-matching cooldown, under the player gates:
Artemis trap level 1, class dash level 3, class jump
level 5) and applying that plan on the rival body at
player numbers (bash/leap, trap/vines, grapple,
rocket/big bomb, frost/blink, hearth, veil/shadow
step, kick/FoF, flash/blink-out). The game owns
bodies, foe candidates, disposition, VFX, zones,
stealth, terrain, and shared player constants, and
passes its world in as hooks. Missing hooks render
inert.

Install in one line:

```gdscript
const RivalClassAbilities := preload("res://addons/rival_class_abilities/rival_class_abilities.gd")
```

Use: `plan(archetype, level, foe_dist, hp_frac,
disposition)` returns `{action, cooldown}` or `{}`.
`foe_dist` is the nearest disposition-gated foe
candidate distance (1e9 for none). Neutral/friendly
Lilith never veils or shadow-steps.
`fire(rival, archetype, hooks)` plans against the
nearest foe candidate and applies it; hooks are
documented at the dispatch section of the script.

Uninstall: delete the preload and the one dispatch
call; rivals keep normal dash/jump and lose class
kits, nothing else reads this addon.

Pins: `tests/test_rival_parity_icons_safe.gd` (plan,
gates), `tests/test_rival_class_dispatch.gd`
(applying, exact numbers).

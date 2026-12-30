extends Resource
## One node in a skill tree. A new skill is a new file in data/skills/.
## Effects are stat -> amount, e.g. {"max_health": 10.0, "damage": 0.1}.
## Stats the gym knows: max_health, damage, secondary_damage,
## move_speed, shield, dash_chance, crit_chance, crit_mult,
## dash_cooldown, crouch_crit, ambush, thorns, projectile_speed.
## An unknown stat is silently ignored when the skill is applied.
## Effects may be negative: a cursed relic trades a cost for an upside.

@export var id := ""
@export var title := ""
@export var description := ""
@export var cost := 1
@export var prereqs: Array[String] = []
## Mutually exclusive group: unlocking one locks the rest of the group.
@export var exclusive_group := ""
@export var effects := {}
## Who may buy this: "tree" skills are bought with points (players and
## Brains alike). "shrine" and "cursed_shrine" relics are only ever
## granted by a shrine draft, so an auto-spending Brain cannot brick
## its build on a trade-off relic.
@export_enum("tree", "shrine", "cursed_shrine") var pool := "tree"

## Proc/synergy hooks: tags shared with weapons/relics, and an optional
## trigger (on_hit, on_kill, on_stagger, interval) the game's
## ProcTriggers registry fires. trigger_effect names a built-in
## (chain_lightning, explosion, orbital_strike, spawn_bats) or a
## game-registered effect id. Empty trigger = plain stat skill/relic.
@export var tags: Array[String] = []
@export_enum("none", "on_hit", "on_kill", "on_stagger", "interval") var trigger := "none"
@export var trigger_effect := ""
@export var trigger_chance := 1.0
@export var trigger_cooldown := 0.0

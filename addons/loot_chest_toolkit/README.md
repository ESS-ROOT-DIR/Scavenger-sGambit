# Loot chest toolkit

Hidden chest, live channel, caller-defined loot. The
toolkit owns spawn-count policy, seeded spot picking, the
channel state machine, the generic loot roll, and the
chest visual. The caller owns the world: it supplies
candidate spots (rooms, rooftops, wherever its structures
hide things), feeds distance and damage-taken each tick,
and decides what a roll pays out. No loot table is baked
in, no currency or item names exist here. Zero
dependencies, no tree position, no singleton: every
function is static and state rides in plain Dictionaries
the caller holds. `LootChestToolkit` is this addon's only
global name.

Opening is a channel, not a menu: stand in radius for the
configured seconds while the world keeps moving. Damage
taken interrupts and decays progress fast; leaving the
radius decays it slow. Fight back or flee, the chest
waits. Once opened it latches open.

## Install (one line)

Copy this folder into `addons/`, then:

```gdscript
var parts := LootChestToolkit.build_chest()
```

Remove the folder and the caller's dispatch to uninstall;
chests stop spawning, nothing else notices.

## Use

```gdscript
var rng := RandomNumberGenerator.new()
rng.seed = level_seed
var expected := LootChestToolkit.expected_count(110, 0.02, 0.5)
var count := LootChestToolkit.roll_count(
    expected, candidates.size(), rng)
for spot in LootChestToolkit.pick_spots(candidates, count, rng):
    var parts := LootChestToolkit.build_chest()
    parts.root.position = spot
    add_child(parts.root)
    chests.append({"parts": parts,
        "state": LootChestToolkit.new_state(), "paid": false})

# once per frame, per chest:
var phase := LootChestToolkit.channel_tick(chest.state, delta,
    player.global_position.distance_to(chest.parts.root.global_position),
    player_took_damage_this_frame)
LootChestToolkit.paint_channel(chest.parts,
    chest.state.progress, chest.state.opened)
if phase == "opened" and not chest.paid:
    chest.paid = true
    grant(LootChestToolkit.roll_loot(my_table, rng))
```

Spawn count: `expected_count(rolls, chance, floor)` mirrors
a caller scatter rate (that many rolls at that chance, plus
a floor expectation); `roll_count(expected, spot_count, rng)`
rolls the fractional part and caps at available spots. A
caller with its own policy passes its expected count
straight to `roll_count`. `pick_spots` picks distinct
spots, seeded, and never mutates the caller's array.

Channel: `new_state(config)` with optional `seconds`
(default 5), `radius` (2.4), `decay_per_second` (0.5),
`interrupt_decay_multiplier` (4). `channel_tick` returns
`"idle"`, `"channeling"`, `"interrupted"`, or `"opened"`;
a config Dictionary passed to the tick overrides the
state's own for that tick.

Loot: `roll_loot(table, rng)` where the table is an Array
of entries. An entry with `min`/`max` rolls an integer
amount in that inclusive range; an entry without them is a
chance event rolling a bool. `chance` (default 1) gates
either form, and every key is always present in the
result (0 or false on a miss). Or pass a Callable taking
the rng and returning a Dictionary, for scaling curves
the table form cannot say.

```gdscript
var my_table := [
    {"key": "coins", "min": 250, "max": 400},
    {"key": "gem", "min": 2, "max": 4, "chance": 0.5},
    {"key": "bonus_event", "chance": 0.3},
]
```

Visual: `build_chest(config)` returns `{root, lid, bar,
bar_bg}`: purple body, glowing violet seam and core gem,
gold trim, lock plate, short-range local light (a glow
you find, not a beacon you follow), billboarded channel
bar hidden until progress lives. Colors, glow, light, and
bar height are all config (`body_color`, `lid_color`,
`glow_color`, `trim_color`, `bar_color`, `bar_bg_color`,
`light_color`, `glow_energy`, `light_energy`,
`light_range`, `bar_height`); defaults keep the
purple/gold look. `paint_channel(parts, progress, opened)`
shows and fills the bar and cracks the lid as progress
fills, swinging it wide once opened.

## Tests

`tests/test_loot_chest_toolkit.gd` pins this addon.

Junk is inert, never poison: NAN/INF counts never
overflow, a null rng counts the whole part, picks in
order, and rolls no loot, junk table keys/chances/
amounts clean to a safe subset (amounts clamp, junk
chance never hits), wrong-arity loot callables roll
empty, junk channel config/state reads shipped or
zero, NAN/INF/negative delta and distance never move
the channel, junk chest colors/energy read shipped or
clamp, and impostor paint parts are skipped.

# Loot Chest Toolkit

Hidden loot chests (Micheal 2026-12-19): a purple glowy
box, gold trimmed, very sexy, decent loot, spawns as
often as gold, ONLY in rooms or on tops of structures,
hidden. A reason to go into and on top of things, and a
reason to really fear campers and stealth.

Opening is a live 5 second channel: no menu, no pause,
stand in radius, damage interrupts and progress decays,
leaving the radius decays it too. Fight or flee; the
chest waits and campers know.

Loot: larger gold, shards, and premium jewels
instant-banked, tiny mithril and supplies to the bag,
a chance at a new relic (or a reroll at five held), and
a chance at a permanent armor adornment. Numbers are
shaping for Micheal's feel call.

Policy, visual, and channel state live here. The caller
finds room/top spots in its structures, passes its gold
chance for the spawn count, ticks the channel with
distance and damage-taken, and pays out through its own
bank/bag/relic/armor hooks. No autoload, no reach into
game data, no minimap marker, no beacon column: hidden
means hidden, the glow is local.

Install: one preload line in the caller.

```gdscript
const LootChestToolkit := preload("res://addons/loot_chest_toolkit/loot_chest_toolkit.gd")
```

Remove the preload and the caller's thin dispatch to
uninstall; chests stop spawning.

Pin: `tests/test_rulings_1219.gd`.

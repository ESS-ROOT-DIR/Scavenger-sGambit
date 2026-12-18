# Heirlooms: craft everything, bring it home

Locked direction (Micheal, 2026-12-15): crafting a weapon you never
use should still pay. Craft a dagger every run, come home with it
every run, and the daggers add up at the farm until they become a
dagger you actually want.

## The loop

1. Craft any weapon in a match. One per family per run, as today.
2. Win the run carrying it. Everything crafted and carried comes
   home to farm storage, counted per family.
3. Death brings nothing home. Same rule as the loadout: the farm
   only keeps what you survive carrying.
4. A family reaching its count forges its heirloom, once, forever
   for that save. Cheap families take five trips home. Epic
   families (Armory blueprints) take three, because each trip
   already cost rare materials.
5. The stack keeps counting after the forge. Storage is a record,
   not a currency; nothing is spent.

## The heirlooms

| Family | Trips | Heirloom | Effect |
| --- | --- | --- | --- |
| Wooden Sword | 5 | First Stick | Farm nodes take one fewer swing |
| Dagger | 5 | Widowmaker | Auto-retaliate hits for double damage |
| Sword | 5 | Oathkeeper | First swing each act crits |
| Bow | 5 | Long Memory | Arrows pierce one extra foe |
| Axe | 5 | Hearthsplitter | Chopping also damages nearby foes |
| Pickaxe | 5 | Deep Delver | Iron nodes drop one extra ore |
| Arc Staff | 3 | Storm Ledger | Chain arcs jump one extra target |
| Greatsword | 3 | Gatebreaker | Cleave knocks foes twice as far |
| Chakram | 3 | Returning Favor | Return pass deals double damage |
| Repeater Crossbow | 3 | Second Opinion | Every fifth bolt is explosive |

All ten effects are wired (2026-12-18): First Stick bites one hit
unit deeper on the first swing at a node, Oathkeeper crits the
first sword swing each act, Long Memory pierces one extra foe,
Hearthsplitter damages foes near a chopped tree, Deep Delver
drops one extra iron ore per depleted iron node, Storm Ledger
chains one extra target, Gatebreaker doubles greatsword
knockback, Returning Favor doubles the chakram return pass,
Second Opinion makes every fifth repeater bolt explosive, and
Widowmaker doubles auto-retaliate. No effect is promised in UI
before it is real: the farm panel shows counts and forged names,
the craft panel shows progress on owned weapons.

## Why this shape

- Incentive to craft everything, not just your build. The eco race
  gets a second finish line that survives the match.
- Backpack plus farm storage: the match bag is what you carry, the
  farm stack is what your history looks like. Both visible.
- No shard cost. Heirlooms are earned by trips, not bought, so
  they cannot be farmed by the richest save. Five won runs carrying
  a dagger is a habit, not a purchase.
- Rival farms mirror this later: a rival who keeps coming home
  with axes is visibly becoming the axe rival. Same state, read
  from the other side.

## Pins

Death brings nothing home. Fists, claws, turret, and unknown ids
never stack. Five daggers forge Widowmaker exactly once and the
sixth still counts. Epics forge at three. Storage and heirlooms
survive save/load, dirty saves are cleaned to known families, and
wipe clears both.

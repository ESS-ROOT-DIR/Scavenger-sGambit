# Farm Paths Toolkit

The homestead road and paths (Micheal 2026-12-19): a paved
road coming in from off screen, running behind the shop
and behind the house, a dirt driveway splitting off it with
the mailbox at that corner, a wide stepping-stone path
(two stones wide, dirt pathing under the stones) running
straight to the tiki hut cooking yard, and a dirt path
breaking off that, curved, down to the dock. Round 131
adds a matching stone-over-dirt branch east to the shop
door, built only when the caller passes shop_path true
(the shop unlock toggle).

Routes are pure data from caller anchors (hut, forge,
mailbox, spawn, tiki cauldron, dock landing, shop_path),
sampled smooth. `clear_of_paths` is the clearance test dressing and
scatter use so nothing grows in the road. Visual only: no
collision, no autoload, no reach into game data. The caller
owns terrain heights through a height callable.

Install: one preload line in the caller.

```gdscript
const FarmPaths := preload(
	"res://addons/farm_paths/farm_paths.gd")
```

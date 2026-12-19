# Farm Paths Toolkit

The homestead road and paths (Micheal 2026-12-19): a paved
road coming in from off screen, running behind the furnace
and behind the house, a driveway splitting off it up to the
mailbox, stone paths running straight to the tiki hut
cooking yard, and a dirt path breaking off that, curved,
down to the dock.

Routes are pure data from caller anchors (hut, forge,
mailbox, spawn, tiki cauldron, dock landing), sampled
smooth. `clear_of_paths` is the clearance test dressing and
scatter use so nothing grows in the road. Visual only: no
collision, no autoload, no reach into game data. The caller
owns terrain heights through a height callable.

Install: one preload line in the caller.

```gdscript
const FarmPaths := preload(
	"res://addons/farm_paths/farm_paths.gd")
```

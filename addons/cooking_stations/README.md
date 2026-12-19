# Cooking Stations Toolkit

Grill, tiki cauldron, and brick oven in an arc outside
the farm hut door (Micheal 2026-12-19). Action stations:
walk up, the prompt names the station, Action opens its
recipes. Elixirs bubble in the cauldron, bread and meals
bake in the brick oven, fish grills on the grill.

Recipes are ungated by the forge/furnace. A new player
who checks the farm out after a match or three gets to
work with herbs, berries, bread, Chub, and swift mint.
The forge stays the forge; cooking lives at the hut.

Policy and visuals live here: station spots from the hut
anchor and door direction, nearest-station lookup, recipe
kind routing, builders, and idle fire/bubble animation.
The caller owns panels, stock, and economy. No autoload,
no reach into game data.

Install: one preload line in the caller.

```gdscript
const CookingStations := preload(
	"res://addons/cooking_stations/cooking_stations.gd")
```

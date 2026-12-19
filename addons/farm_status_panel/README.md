# Farm Status Panel Toolkit

One panel, two homes (Micheal 2026-12-19): top-left
on the farm with the need-to-know stuff, the buffs on
you named with what they do, a message line, and a
small home button tucked into the header row;
bottom-right on the hub under Play/Classes with the
Farm button and the same live season / game time /
weather / mail / buffs, so the farm reads from the
main page. Homestead colors, cozy not loud: moss,
bark, straw, sage, no gold and purple. The farm home
is compact, narrow and packed neat.

Data dict in (`{calendar, buffs}`), one button Callable
out. No autoload, no reach into game state. The caller
owns the data (`game/farm_status.gd` builds it from
meta) and ticks `update()` so the clock stays live.

Install: one preload line in the caller.

```gdscript
const FarmStatusPanel := preload(
	"res://addons/farm_status_panel/farm_status_panel.gd")
```

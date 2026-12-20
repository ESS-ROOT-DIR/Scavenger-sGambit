# Floor clamp

One-line install: preload `floor_clamp.gd`, call
`decide(y, floor_y, now, last_lift)` per body, apply
`y`/`vy` when `lift` is true, stamp `last_lift`.

Settles sunk bodies at the heightmap floor with
damped vertical velocity and a repeat-lift cooldown,
so steep terrain cannot bounce a body. Deep
under-map bodies rescue immediately. Terrain is
never adjusted. Remove the preload and call to
uninstall.

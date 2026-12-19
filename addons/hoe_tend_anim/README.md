# Hoe Tend Anim Toolkit

Sexy hoe/tend cycle (Micheal 2026-12-19): one 1.6s chop
with anticipation lift, fast strike, soil bite with dirt
burst, drag pull trailing clods, recover. Whole body
works: torso lean/roll, hip drop, staggered stance,
knees, elbows, head tracking the soil. Blade height is
solved from phase so the bite lands on the plot surface
at any player height, never overhead, never through the
body.

Pure pose math in `pose_at(time)` for pins; one instance
owns a bounded 16-clod dirt pool. No autoload, no game
data. Install: one preload line, `setup(farm, player)` at
tend start, `apply(player, hoe, tend_t, delta, plot_y)`
per frame after LimbAnim, `clear()` when the tend ends
or breaks.

# Hoe Tend Anim Toolkit

Sexy hoe/tend cycle (Micheal 2026-12-19): one 1.6s chop
with anticipation lift, fast strike, soil bite with dirt
burst, drag pull trailing clods, recover. Body mechanics
reworked round 149 (Micheal 2026-12-23, hoe through his
body, tilting off the ground): torso hinges about the
hips, knees bend over planted staggered feet by leg IK,
soles flat, no whole-body tilt. Arms stretch to grips on
a shaft plane clear in front of the chest, hands solved
onto the handle by two-bone IK. Soil level with the feet
deepens the hinge so the low grip stays in reach. Blade
height is solved from phase so the bite lands on the plot
surface, never overhead, never through the body.

Pure pose math in `pose_at(time)` for pins; one instance
owns a bounded 16-clod dirt pool. No autoload, no game
data. Install: one preload line, `setup(farm, player)` at
tend start, `apply(player, hoe, tend_t, delta, plot_y,
foot_ground)` per frame after LimbAnim, where the
optional `foot_ground(x, z)` sampler returns the real
ground under each ankle (bed top vs grass at the bed
edge), and `clear()` when the tend ends or breaks.

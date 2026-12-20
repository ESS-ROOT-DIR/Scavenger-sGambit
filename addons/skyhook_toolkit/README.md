# Skyhook Toolkit

Zephyr L7 skyhook geometry, extracted from main
2026-12-19: `pick_target` chooses the nearest foe in
the facing cone (2.5m to 18m, friends spared), and
`anchor_for` computes the arrival point standing off
toward the puller. The wall grapple in player.gd
shares `anchor_for`. Callers own dash state, pull
timers, and arrival; the toolkit is pure geometry
with no scene tree and no autoload.

Install: one preload line per caller.

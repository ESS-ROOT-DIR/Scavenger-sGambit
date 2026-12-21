# Blink Toolkit

Blink destination truth, extracted from main
2026-12-19 (overnight round thirteen, SG1-145):
Merlin blinks through structures, Hyperion cannot
cross them. Footprint is the 4m structure-anchor
obstacle circle (same radius as the monk kick
sweep), not the old flat 8m sample cancel that
refused landings beside a hut. Destination inside
a footprint or a segment crossing one cancels;
starting inside and blinking out escapes. Caller
owns distance, map clamp, terrain height, phase.
No autoload; install is one preload line.

Round eighty: `resolve(from, dest, anchors,
phase_through)` is the displacement landing
truth for every teleport/knockback. Phase
(Merlin) passes through structures but never
lands inside one, extending to clear ground
beyond. Non-phase stops at the footprint face
and never tunnels. Starting inside escapes.
Caller owns terrain Y (main `_landing` seam).

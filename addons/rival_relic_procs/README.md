# Rival Relic Procs Toolkit

Caller-applies pure plans for what a rival's drafted
relics do, at player-parity numbers: timed autos
(Stormcaller Crown, Auto Nova/Volley/Big Shot/Mortar/
Mend/Snare/Lance, Cyclone Sigil, Gravity Vortex), hit
procs (Blood Pact, Static Core, Crit Explosion,
Stormglass/Deadeye slows, Tempest Heart, Crit Cascade),
dash procs (Dash Nova/Aegis/Trail, Blink Strike), kill
procs (Feather Step, Bloodrush, Crimson Aegis,
Vampiric Swarm), Orbiting Blade Storm count, and
Overcharge proc rate.

Install: one preload line in the caller. Owned relic ids
in, plan dictionaries out; the caller owns bodies, foe
lists, VFX, and applying hits. No autoload, no reach
into main or game data. Remove the preload and the
caller's dispatch to uninstall; rivals fall back to
stat-only relics.

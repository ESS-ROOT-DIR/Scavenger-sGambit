# Transition Toolkit

Orchestration for the 5s act transition, moved verbatim
from main.gd: the build queue order (setup, terrain,
structures, resources, spires, actors, textures,
cleanup), the real wall-clock 5s countdown (Micheal
2026-12-19: never process-gated stretch; a hitch eats
timer time like real time, label holds at 1 while a
long build finishes), the 8 ms build-budget driver and 10 ms
terrain-row driver (always at least one step, so the
queue cannot wedge), freezing bodies built behind the
loading cover, and the reveal gate (countdown finished
AND queue empty, never a half-built act).

The chunked build state machines themselves stay with
the caller; they arrive as step hooks keyed by queue
name, each returning done. `on_tick(left)` runs every
transition tick after dispatch (labels, player hold);
`on_reveal()` runs once at the gate.

Install: one preload line in the caller.

```gdscript
const TransitionToolkit := preload("res://addons/transition_toolkit/transition_toolkit.gd")
```

Use: `TransitionToolkit.begin(next_act)` for fresh
state, `TransitionToolkit.tick(delta, state, hooks)`
once per frame, `TransitionToolkit.budgeted(step)` /
`terrain_budgeted(step)` inside step hooks,
`TransitionToolkit.freeze_bodies(bodies)` behind the
cover, `TransitionToolkit.countdown_text(left)` for
the timer label. State carries `stage` / `left` /
`pending_act` in and out and `queue` by reference; the
caller syncs its vars around the tick. Cache the hooks
dictionary; the per-frame tick must not allocate it.
Missing hooks render inert: a step with no hook pops
instead of wedging the queue. No autoload, no reach
into main or game data. Remove the preload and the
caller's thin dispatch to uninstall; transitions stop
ticking.

Pin: `tests/test_transition_toolkit.gd`. Chunked-build
identity stays pinned in `tests/test_transition_chunking.gd`.

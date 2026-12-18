# Nemesis toolkit

Modular Act 5 arena contract for Scavenger's Gambit. Caller-applies:
the game owns bodies, panels, persistence, and scene flow; this addon
owns arena identity, terrain profiles, and the one-claim premium
reward state.

Install in one line:

```gdscript
const NemesisToolkit := preload("res://addons/nemesis_toolkit/nemesis_toolkit.gd")
var nemesis := NemesisToolkit.new()
```

Use:

- `NemesisToolkit.terrain_profile(act)` for every act, arena included.
- `nemesis.begin_arena(roster_names, rival_state)` once when the player
  faces the nemesis; the plan names the nemesis and ally bodies by
  disposition lookup, never by assumed roster slot.
- `nemesis.begin_reward(season_week, rewarded_week)` on the kill;
  persist `reward_week` immediately.
- `nemesis.claim_premium(choice)` applies exactly once.
- `nemesis.reset()` on a fresh run.

Pin: `tests/test_nemesis_toolkit.gd`.

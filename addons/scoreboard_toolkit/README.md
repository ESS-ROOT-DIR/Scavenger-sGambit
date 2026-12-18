# Scoreboard toolkit

Modular results panel for Scavenger's Gambit. Caller-applies:
the game owns match state, damage recording, and the rival
stat card; this addon owns the board render contract.
Data dict in, render out, rival tap out as a hook call.

Install in one line:

```gdscript
const ScoreboardToolkit := preload("res://addons/scoreboard_toolkit/scoreboard_toolkit.gd")
```

Use:

- `ScoreboardToolkit.build(box, scoreboard, player_title, on_rival_tap, roster_entry)`
  appends the board to `box`. `scoreboard` maps act label to
  `{rival_damage, player_damage, healing, rival_kills, rivals}`,
  each rival row `{dealt, taken, kills, archetype, name, title}`.
  Player damage is damage to rivals only. Zero acts and zero
  rivals never render; TOTAL renders only when a row is live.
- `on_rival_tap(archetype)` fires from the rival icon/name;
  `roster_entry(archetype)` returns `{name, title}` fallback.
  Either hook may be an invalid Callable: rows still render
  from recorded name/title and taps simply do nothing.
- `ScoreboardToolkit.totals(scoreboard)` and `.row_live(row)`
  are the pure sums the panel renders.

Pin: `tests/test_scoreboard_toolkit.gd`.

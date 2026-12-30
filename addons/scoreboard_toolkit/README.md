# scoreboard_toolkit

Modular results panel, caller-applies: the caller owns
match state, damage recording, and the rival stat card;
this owns the board render contract. Data dict in,
render out, rival tap out as a hook call.

- `build(box, scoreboard, player_title, on_rival_tap,
  roster_entry)` appends the board to `box`.
  `scoreboard` maps section label to `{rival_damage,
  player_damage, healing, rival_kills, rivals}`, each
  rival row `{dealt, taken, kills, archetype, name,
  title}`. Zero sections and zero rivals never render;
  the total row renders only when a row is live.
- `on_rival_tap(archetype)` fires from the rival
  icon/name; `roster_entry(archetype)` returns
  `{name, title}` fallback. Either hook may be an
  invalid Callable: rows still render from recorded
  name/title and taps simply do nothing.
- `clean(raw)`, `totals(scoreboard)`, and
  `row_live(row)` are the save-tamper clean and pure
  sums the panel renders.
- Icon path template (empty = no icons), headings,
  colors, section/repeat words and limits are caller
  vars with shipped defaults.

Install: copy the folder, one preload line.
Tested by `tests/test_scoreboard_toolkit.gd`.

Round 136: scoreboard junk values are inert
(Variant entry points, padded/cased section keys
canonicalize, junk rival fields repair).

Round 146: scoreboard junk values are inert
(Variant caller vars, bool/string caps read
shipped, padded/StringName field keys hit
first-wins, literal icon template, wrong-
arity hooks inert, suffix spacing kept).

Round 175: scoreboard junk second pass is
inert (string numerics land, bool is not a
number, padded/cased keys land exact-first,
single, wrapped, and array-entry containers
and color shapes land).

Round 185: scoreboard junk second pass is
inert (packed numerics, rival array rows,
wrapped rivals/box/hooks/roster, color and
align names land, bool is not a number).

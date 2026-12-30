# Services

Achievements and leaderboards that work offline, with a seam for
Play Games. Nothing here is an autoload or a `class_name`: preload
the scripts and instantiate them, the way `demo/gym.gd` does. No
backend is set in the gym, so both run local-only there.

## Achievements

One `.tres` per achievement in `data/achievements/`: `id`, `title`,
`description`, an `event` the game reports and a `target` count.
Hand the list to `load_achievements(list)` on an achievements node
(the gym lists its five files explicitly; a new file there does
nothing until it is added to that list). The game calls
`progress(event)` or `set_progress(event, value)`; counts only ever
rise, so `set_progress` with a lower value keeps the higher count.
When a target is met the achievement unlocks once, persists counts
and unlocks to `user://achievements.json`, and emits
`achievement_unlocked(achievement)`. `is_unlocked(id)` reads it
back.

## Leaderboard

`submit(board, score, name)` keeps the best 10 per board in
`user://leaderboard.json`. `top(board, n)` (default 5) and
`best(board)` read them back. The gym submits the kill count to
the `kills` board on save.

## The backend seam

Each node has a `backend` var, null by default, meaning local only.
When a Play Games plugin is installed, set it to the plugin object.
The achievements backend only needs `unlock_achievement(id)` and
the leaderboard backend only needs `submit_score(board, score)`;
each node checks `has_method` before calling, so one object with
both methods can serve both, and a partial one fails soft.
Everything the game calls stays the same; the backend just also
gets told.

## What is not here

Cloud save, purchases, and ads need a Play Console account and
store configuration; no such wiring exists in the gym. The save
system already keeps each save as one JSON blob, so it is ready to
be the payload when a cloud backend exists. The economy addon
(`addons/economy/`) is the design and skeleton for purchases and
ads, also not wired in yet.

Junk cannot wedge achievements or boards: junk defs in `load_achievements` are skipped instead of aborting the load, negative amounts are inert, and hand-edited saves (non-dict counts, string/negative counts, junk or duplicate unlock ids, non-array boards, string/missing scores) load as the clean subset. An empty board name submits nowhere, an empty player name reads `"You"`, a negative `top(n)` reads empty, a freed backend forwards nowhere, and the leaderboard lazy-loads on first use so a submit before `_ready()` merges with the persisted boards instead of overwriting them.

Round 124: services junk values are inert (padded
ids/events/names normalize, StringName counts, junk
amounts/scores inert, huge values cap before int).

Round 163: services junk values are inert
(Variant entry points and backend vars,
StringName/padded ids, events and boards land,
string amounts, scores and top counts land,
bool is not a number, numeric ids/boards
refused, single/dict def lists and single/array
board rows land, wrong-arity backends inert).

Round 202: achievements/leaderboard junk second
pass is inert (wrapped/keyed/pair/packed ids,
events, amounts, boards, scores, names, def lists,
backends, save counts/unlocked and hand rows land,
exact keys first; bool is not a number, numeric
ids/boards never stringify).

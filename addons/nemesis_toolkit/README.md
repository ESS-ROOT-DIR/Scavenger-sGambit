# Nemesis toolkit

Generic arena-duel contract, caller-applies. Owns the arena
identity lookup (the rival whose disposition is "nemesis",
never an assumed roster slot), the once-only arena opening,
and the one-claim premium reward state. The game owns
bodies, panels, persistence, and scene flow; reward and ally
resolution are injected Callables, so no game rules live
here. Zero dependencies.

## Install (one line)

Copy this folder into `addons/`, then:

```gdscript
var nemesis := NemesisToolkit.new()
```

## Use

```gdscript
var plan := nemesis.begin_arena(roster_names, rival_state)
# plan: ok, nemesis_name/index, nemesis_body_repurposed,
# ally_name/index/mode. A second begin_arena is refused.

var reward := nemesis.begin_reward(season_week, rewarded_week,
    func(week, rewarded): return {
        "reward_choices": ["upgrade", "cache"],
        "repeat_reward": {"coins": 25}})
# Persist reward.reward_week immediately. Choices offered
# means a first-in-period premium; empty choices means the
# repeat reward pays instead. Resolves exactly once.

var claim := nemesis.claim_premium("upgrade")  # ok once only
nemesis.reset()  # fresh run
```

Without an ally resolver, the ally is whoever carries
disposition `"friend"`; inject
`ally_resolver(rival_state) -> {"name": ..., "mode": ...}`
(or a plain name) to decide differently. The ally joins
only when actually in the roster and not the nemesis body.

API: `NemesisToolkit.disposition_name(state, disposition)`,
`NemesisToolkit.body_index(names, wanted, fallback)`,
`NemesisToolkit.profile_at(table, index)` (clamped row
read), `plan_arena`, `begin_arena`, `arena_open`,
`begin_reward`, `premium_pending`, `claim_premium`,
`reset`.

## Tests

`tests/test_toolkit_core.gd` covers this addon with the
other core toolkits.

Round 111: names, dispositions, ally mode, season
week and premium choices normalize (padded/StringName
match clean), junk choices drop, choices cap at 100.

Round 136: nemesis junk values are inert (Variant
entry points, cased dispositions/names/choices
match clean, junk containers/hooks drop).

Round 151: nemesis junk values are inert
(Variant caller vars, padded/StringName
disposition/ally/reward keys land first-wins,
packed/single containers land, arity-checked
resolvers inert, bool is not a number).

Round 175: nemesis junk second pass is inert
(string numerics land, bool is not a number,
padded/cased keys land exact-first, single,
wrapped, keyed, and array-entry containers
and text containers land).

Round 190: nemesis junk second pass is inert
(pair/wrapped state and roster, pair/packed
numerics, wrapped ally/reward resolvers, and
wrapped/keyed/pair-entry resolved and repeat
shapes land; bool is not a number, flags stay
explicit bool only, lone string roster stays
junk, wrong-arity resolvers stay inert).

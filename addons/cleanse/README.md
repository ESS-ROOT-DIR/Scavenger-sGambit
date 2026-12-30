# cleanse

Three cleanse tiers, one call each: shed crowd
control, shed damage over time, or both.

```gdscript
const Cleanse := preload("res://addons/cleanse/cleanse.gd")

Cleanse.clear_cc(body)        # movement locks only, DoTs keep ticking
Cleanse.clear_cc(body, true)  # full cleanse, DoTs go too
Cleanse.clear_dots(body)      # DoTs only, CC stays (vanish/stealth)
```

CC means the stun clock (`stun_left`, caller-renamable),
the shared and stacking slow slots (via `slow_toolkit`,
the one dependency), and any caller-named CC meta:
timer keys zero, array keys empty, junk entries inert.

```gdscript
Cleanse.clear_cc(body, false,
    ["root_left", "kick_slow_left"], ["slow_stacks_list"])
```

A slow published by a DoT is CC riding damage: CC-only
cleanse unpublishes it (`clear_slow()` when the status
node offers it, `slow_mult`/`slow_stacks` meta reset)
and keeps the damage. The status node is duck-typed:
a child named `StatusEffects` (caller-renamable) with
`clear_all()`. `StatusEffects` in this pack provides
`clear_all`/`clear_kind`/`kinds`.

The status node name is a plain child name only: a
path like `../Other/StatusEffects` finds nothing, so
cleanse can never shed another body's effects. Meta
keys must be valid identifiers; junk keys are inert.

A `brain` property, when present and the body is
alive, wakes back up; pass `wake_brain=false` to skip.

API: `clear_cc`, `clear_dots`. Library-only, tested
in test_cleanse. Install: one preload line.

Junk is inert, never a script error: StringName
caller keys clear like strings, mixed junk key
entries stay inert, and a freed brain object
never breaks the cleanse.

Round 137: cleanse junk values are inert (Variant
entry points, explicit-bool dots/wake, padded
node/key names match clean, junk containers
drop, padded paths still refused).

Round 149: cleanse junk seams are inert
(wrong-arity clear_all/clear_slow never
abort the cleanse, single-string CC key
containers land, wildcard names refused).

Round 176: cleanse junk second pass is inert
(body/node/key/brain containers land, string/
container alive lands, bool is not a number,
dots/wake_brain explicit bool only).

Round 188: cleanse junk second pass is inert
(text/label-keyed node and key names and pair/
array-entry bodies and brains land; dots and
wake_brain stay explicit bool only, cased node
and meta names stay distinct).

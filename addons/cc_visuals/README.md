# CC visuals toolkit

Stunned, slowed, and rooted read on the body, player and
rivals alike, no word labels.

- Stun: gold stars orbit the head.
- Root (rope/vines ensnare): green vine coils climb legs.
- Slow: cold blue ring drags at the ankles.

One bounded node per body, parts built once, visibility
follows the same meta clocks the caller's movement code
reads, so visuals never outlive the effect. Zero
dependencies, no tree position, no singleton: every
function is static and the only state is the visual node
hung on the caller's body. `CCVisualsToolkit` is this
addon's only global name.

## Install (one line)

Copy this folder into `addons/`, then tick each body:

```gdscript
CCVisualsToolkit.update(body, time)
```

Remove the folder and the caller's tick to uninstall;
bodies stop showing CC, nothing else notices.

## Use

The caller's movement code owns the clocks as body meta
(defaults: `stun_left`, `slow_left`, `slow_amount`,
`slow_decay`); `update(body, time)` reads them, builds
the visual node on first need (never for a clean body),
and returns `{stunned, rooted, slowed}`. Root is the
ensnare family: a decaying slow, or a slow amount at or
above `root_threshold` (default 0.9). `state_of(body)`
answers the same question without touching visuals, and
`clear(body)` removes the node.

Meta key names are caller config (`stun_meta`,
`slow_meta`, `slow_amount_meta`, `slow_decay_meta`,
`root_threshold`), so a game whose clocks already have
names keeps them. `head_height`, `stun_color`,
`root_color`, `vine_color`, and `slow_color` apply when
the node is first built.

## Tests

`tests/test_cc_visuals.gd` pins this addon.

Junk is inert, never a script error: null body reads
clean, junk meta/config keys/threshold/head/colors
read shipped or clamp, junk time wraps finite, and
a missing visual child never breaks update.

# Gaps round one hundred fifteen

Baseline `9b81786` plus round 114 (Play About,
requirements, bundle decided; INDEX 1,626 files).

## Verified already true

- Keyboard binds editable: Settings > Controls >
  Keyboard, ESDF primary with WASD/arrows fallback
  where free, rebinds persist user://bindings.json
  and apply live through InputCompliance.
- Controller editable: Controls > Gamepad, tap and
  press to remap, conflicts refuse plainly with a
  Swap offer, deadzone slider, defaults restore,
  persisted user://gamepad.json, applied live.
  Left stick moves, right stick looks.

## Landed: touch controls editable

The gap was touch: cluster geometry was hardcoded,
the layout presets module was dormant and excluded.

- New `game/touch_controls_config.gd`: preset, size,
  opacity, sanitized and clamped, persisted
  user://touch_controls.json. Defaults are exactly
  the approved geometry.
- Controls gains a third tab, Touch
  (`game/touch_bindings_ui.gd`): Default / Lefty /
  Compact preset row, button size 80-130%, opacity
  35-100%, reset to defaults. Every change saves at
  once and applies live in match.
- Lefty mirrors the cluster and moves the stick to
  the right half. Compact pulls the cluster tighter
  at 0.8. Size scales button radii. Opacity fades
  the whole cluster. Farm cluster reads the same
  config at build.
- Eyes: `docs/shots/round115_touch_tab.png`, three
  tabs, preset row, both sliders, defaults visible.

## Proof

- Pin `tests/test_overnight_round115_1219.gd` 13/13,
  red-first (touch config missing, no Touch tab).
  Manifest rows for pin and shot tool.
- Neighbors: input compliance 50/50, gamepad
  bindings UI 31/31, gamepad tab surface 9/9,
  touch layout 49/49, settings surface 11/11.

Phone verdicts owed: lefty stick feel, compact
reach, size/opacity feel in a real match and farm.

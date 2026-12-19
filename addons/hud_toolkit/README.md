# HUD toolkit

Modular HUD/hotbar for Scavenger's Gambit. Caller-applies:
the game owns match state; this addon owns HUD construction,
the unit-frame state view, the live visibility gate, and
hotbar construction/wiring. Data dict in, render out,
consumable/slot outcomes out as hook calls.

Install in one line:

```gdscript
const HudToolkit := preload("res://addons/hud_toolkit/hud_toolkit.gd")
```

Use:

- `HudToolkit.build(layer, gem_icon, minimap, shard_icon)`
  builds the act label, premium gem and Soul Shard counters,
  buff chips, unit frame (portrait, HP bar, bubble overlay
  right-to-left, XP segments flanking the 50px level badge
  centered on the XP bar), and dash bar. Returns a nodes
  dict; gem icon, painted Soul Shard icon, and minimap
  arrive as nodes so the addon never reaches into `game/`.
- `HudToolkit.update(nodes, state)` paints health, bubble,
  class title, XP, level, dash fraction, gems, shards,
  buffs, portrait, and hud text from a plain state dict.
  Returns the portrait class applied ("" if unchanged) for
  the caller to cache.
- `HudToolkit.set_live(nodes, hotbar, touch, minimap,
  pause_btn, live, farm_mode, want_paused, settings_open,
  bindings_visible)` is the visibility gate: HUD/hotbar/unit
  frame only in a live revealed match, hud/touch also farm.
- `HudToolkit.build_hotbar(layer, touch, bag, player,
  on_consumable, on_slot_used)` builds `addons/ui/hotbar.gd`,
  keeps touch on top, binds, and wires hooks.
  `HudToolkit.refresh_hotbar(hotbar)` refreshes it.

Pin: `tests/test_hud_toolkit.gd`.

# hud_toolkit

Modular HUD/hotbar, caller-applies: the game owns match
state and passes a plain state dict to `update()`; this
owns HUD construction, the live visibility gate, and
hotbar construction/wiring. One declared dependency:
`addons/ui/hotbar.gd` (for `build_hotbar` only).

- `build(layer, icon_a, minimap, icon_b)` constructs the
  status label, two currency wallet panels (icons arrive
  as nodes, counts painted by `update()`), buff chip row,
  and the unit frame: ringed portrait, title, HP bar with
  right-to-left shield overlay, center-out XP segments
  flanking a level badge. Returns the node dict every
  other call takes. Null layer returns `{}`; null icons
  and minimap are simply skipped.
- `update(nodes, state)` paints health/max_health,
  bubble (shield), level/xp/xp_per_level, class_id/
  class_title, currency_a/currency_b, buffs (chip texts),
  dash_frac, hud_text, and the started/revealed/run_over/
  hub_mode visibility inputs. Junk values clean to safe
  numbers; health, level, xp and dash clamp. Returns the
  portrait class applied this call (`""` if unchanged or
  no portrait template set) so the caller can cache it.
- `set_live(nodes, hotbar, touch, minimap, pause_btn,
  live, hub_mode, want_paused, settings_open,
  bindings_visible)` is the one visibility gate for HUD,
  hotbar, touch, minimap, pause and unit frame.
- `build_hotbar(layer, touch, bag, player, on_consumable,
  on_slot_used)` builds the ui hotbar, keeps touch on
  top, binds bag/player, and wires the hooks that exist
  as signals. `refresh_hotbar(hotbar)` repaints it.
- Portrait path template (empty = no portrait load),
  default title, unit scale, palette, currency colors
  and buff style are caller vars with shipped defaults.

Install: copy the folder (plus `ui`), one preload line.
Tested by `tests/test_hud_toolkit.gd`.

Round 147: hud junk values are inert
(Variant entry points and caller vars,
padded/StringName state and node keys land,
junk colors/title/template shipped, packed
buffs land, wrong-arity hooks unconnected).

Round 186: hud junk second pass is inert
(string/container scale, font, and state
land, exact keys win padded/cased twins,
wrapped layer, nodes, state, hotbar, and
hooks and color shapes land, bool is not a
number, lone string buffs stay junk).

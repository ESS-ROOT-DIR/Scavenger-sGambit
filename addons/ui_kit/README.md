# UI Kit

Standardized buttons, panels, scrolling and the difficult
stuff, automatic. One theme, one factory set, one scroll
behavior, one focus rule.

## Gap analysis

Already in the pack, not duplicated here: `hotbar`, `hud`,
menus, `menu_stack` navigation state, `touch_controls`
gameplay buttons, `panel_readability` alpha rules, `UiScale`
portrait/landscape factor. What was missing was the layer
under all of them: every screen hand-rolled its own
StyleBoxFlat blocks, radii, scrollbars and focus order.

Built here:

- **Theme tokens**: palette, type scale, spacing, radius,
  border, shadow. Presets: `dark`, `light`, `high_contrast`,
  `colorblind` (Okabe-Ito inspired, no red/green-only signals).
- **Factories**: label, button (primary/default/ghost/danger/
  disabled), icon button, toggle, slider with live value,
  dropdown, text field, tabs, panel, modal + dim layer, toast,
  tooltip, progress, badge, row/column/grid/spacer. All states
  styled: normal/hover/pressed/disabled/focus ring.
- **Scroll area**: fat scrollbar (18px default), wheel, touch
  drag with momentum, edge-fade state, scroll-to-focused,
  reduced-motion kills momentum.
- **Responsive**: breakpoints, responsive columns, safe-area
  rect, scale rule (portrait 1x, landscape grows gently).
- **Focus**: sequential gamepad/keyboard neighbors in tree
  order with wrap, `focus_first`.
- **Accessibility tokens**: 44px minimum touch targets, text
  scale, reduced motion, contrast validation of the token
  pairs text actually sits on.
- **Declarative screens**: build a whole screen from a
  Dictionary; `gallery_spec()`/`build_gallery()` previews
  every factory on one screen.

## Use

```gdscript
var kit = UiKit.new({"preset": "dark"})
var screen = kit.build_screen({
    "type": "column", "children": [
        {"type": "label", "text": "Settings", "size": "title"},
        {"type": "toggle", "id": "music", "text": "Music",
         "value": true},
        {"type": "slider", "id": "volume", "label": "Volume",
         "min": 0, "max": 1, "value": 0.7},
        {"type": "dropdown", "options": ["Low", "High"]},
        {"type": "scroll", "height": 320, "children": [...]},
        {"type": "button", "text": "Play", "variant": "primary",
         "on_pressed": func(): start()}]})
add_child(screen)
kit.wire_focus(screen)
kit.focus_first(screen)
```

Re-skin live: `kit.apply_preset("colorblind")` then
`kit.apply_theme(screen)`. Controls remember variant/size in
metadata, so no rebuild is needed.

GameConfig knobs (preset, text scale, reduced motion) and
DevPortal gallery/validate actions hook up duck-typed:
`kit.attach_to_game_config(cfg)`, `kit.attach_to_dev_portal(dev)`.

## Tests

`tests/test_ui_kit.gd`: factories and states, theme apply and
preset switching, scroll wheel/drag/momentum/edge fades,
focus chain order and wrap, responsive breakpoints/columns/
safe rect, declarative screen build, gallery, contrast
validator across presets, hookups.

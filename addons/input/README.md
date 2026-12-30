# input (shipped subset)

Shared catalog files byte-identical: bindings, bindings_ui, plugin,
plus gamepad_layout, gamepad_bindings_ui, input_compliance (shipped
duplicates were live, now vendored). Shipped law lives in
game/input_adapter.gd and the game/ surfaces delegating to it:
ESDF primary with WASD fallback, 9 gamepad actions, no hotbar
weapon cycle (catalog hotbar_prev/next and Q cycle pruned at every
boundary), touch layout and safe insets, controls door origin return.

Catalog-only modules deliberately omitted: controls_panel (catalog
is keyboard/gamepad two-tab; shipped surface is three-tab with
Touch, game/controls_panel.gd composes catalog panels plus shipped
TouchBindingsUI) and input_buffer (no shipped surface preloads it;
match buffering is main meta plus hero jump_logic, vendoring would
be dead code).

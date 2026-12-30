# fat_scrollbar

Fat-finger scrollbar: 48px wide bar, bright grabber, dark
track, pressed state distinct, on every settings scroll it
touches. Engine default is a thin fingernail target.

- `FatScrollbarToolkit.apply(scroll)` styles in place and
  returns the bar; width is a parameter, colors/corner/
  margin via `opts`.
- `FatScrollbarToolkit.wrap(scroll, content)` adds the fat
  bar always-shown plus a reserved 56px gutter, so rows
  never run under the bar or reflow mid-tap.
- Styleboxes generated in code, no textures to ship.
  Zero dependencies.

Install: copy the folder, one preload line per caller.
Wired in the clean screens: settings, keyboard bindings,
gamepad remap, bag, crafting, skills, shop, pause, and
the ui_kit scroll factory (themed, token width)
all apply it (reserving its width where the panel sets a
box width), so no player panel scroll ships thin.
Tested by `tests/test_fat_scrollbar.gd`.

Junk is inert, never a script error: junk width
reads shipped 48 and clamps, junk colors/corner/
margin read shipped or clamp, gutter clamps, and
wrap refuses already-parented content unmoved.

Round 142: fat scrollbar junk values are inert
(Variant entry points, bool/string is not
width or gutter, junk scroll/content refused,
opts keys normalize).

Round 181: fat scrollbar junk second pass is
inert (string/container width, gutter, and
opts numerics, named/array/dict colors,
exact keys first, wrapped scroll/opts land).

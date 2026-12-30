# title_border

Overlay frame for a title/first screen: gold vine
work, green leaves, purple gems by default. Pure
draw, no input, scales to any aspect.

- Add `TitleBorderToolkit` full-rect over the art;
  keep layout inside `inset` (default 28).
- Recolor via the palette vars (`gold`, `leaf`,
  `gem` and their dark/light partners) to match
  your own logo; defaults are the shipped look.
- Corner flourishes, alternating leaves, tendril
  curls and gem studs are all procedural; tiny
  rects draw nothing instead of smearing.

Install: copy the folder, one preload line.
Tested by `tests/test_title_border.gd`.

Junk is inert, never a draw warning: NAN inset reads
shipped 28, inset clamps inside the rect, NAN
palette channels read shipped, and palette
channels clamp 0..1 in draw.

Round 142: title border junk values are inert
(Variant vars sanitized in draw, junk inset
reads shipped, named palette colors land,
junk palette reads shipped, no engine error).

Round 181: title border junk second pass is
inert (string/container inset and array/
dict/wrapped palette colors land, bool is
not a number, junk palette shipped).

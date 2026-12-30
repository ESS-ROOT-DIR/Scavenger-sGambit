# farm_status_panel

One status panel, two homes. Data dict in, hooks out;
no reach into game state.

- `build_farm(parent, on_home)` (alias `build_corner`)
  is the compact top-left panel with the home button
  in the header. `build_hub(parent, on_farm, on_rename)`
  is the roomy bottom-right panel with a full-width
  button and an optional rename pencil.
- `update(refs, data)` refreshes name, calendar,
  buffs, and message from `{name, calendar, buffs,
  message}`; empty buffs read plainly.
- Palette, `title_text`, `title_prefix`,
  `empty_buffs_text`, rename strings, and widths are
  caller vars with cozy shipped defaults.

Install: copy the folder, one preload line.
Tested by `tests/test_farm_status_panel.gd`.

Round 114: update data/refs clean (junk rows
dropped, names trim, buff lines cap 100), widths
and colors finite-capped, rename commits clean,
null parent inert.

Round 144: farm panel junk values are inert
(Variant entry points and caller vars,
bool/string is not width, junk colors/texts
read shipped, padded/StringName data and
refs keys hit, wrong-arity hooks inert).

Round 183: farm status junk second pass is
inert (string/container widths land, named/
array/dict colors land, wrapped parent/texts/
refs/data land, junk shipped).

# Relic draft panels toolkit

Modular relic draft panels for Scavenger's Gambit
(chunk 4). Caller-applies: the game owns drawing the
options (seed, synergy policy), granting/swapping/
removing relics, meta retain/upgrade writes, toasts,
panel open/close state, and the reveal animation; this
addon owns the draft cards, swap-at-five, Act 4 retain,
and weekly upgrade panel bodies, plus owned-relic
display lines/titles. Data rows in, render out, choices
out as hook calls.

Install in one line:

```gdscript
const RelicDraftToolkit := preload("res://addons/relic_draft_toolkit/relic_draft_toolkit.gd")
```

Use:

- Rows are plain dictionaries built with
  `RelicDraftToolkit.row(id, title, tag, description,
  level, aligned)`.
- `RelicDraftToolkit.is_aligned(tag, class_tag,
  owned_tag_counts)` is the card synergy mark;
  `draft_pool(catalog_ids, owned_ids)` is the unowned
  catalog in order; `owned_titles(rows, owned_ids)` and
  `owned_lines(rows)` are the bag/backpack display.
- `build_draft_panel(rows, panel_button, on_choose,
  on_finish)` renders one card per option (returned for
  the reveal animation), then Delete both / Continue.
- `build_swap_panel(rows, new_title, panel_button,
  on_swap, on_finish)` renders Swap out rows, then
  Delete / Continue.
- `build_retain_panel(rows, panel_button, on_retain,
  on_continue)` renders Retain rows, or a lone Continue
  when the run holds no relics.
- `build_upgrade_panel(title, panel_button, on_upgrade,
  on_skip)` renders OK upgrade / Delete / Continue.
- `panel_button(text, enabled, action)` is the caller's
  button factory; missing hooks render inert rows.
  Panel titles come from `draft_title`, `swap_title`,
  `retain_title`, and `upgrade_title`.

Pin: `tests/test_relic_draft_toolkit.gd`.

# save_clean

One seam for untrusted save data. JSON can hand back any
type in any field, and `int()` on a dict or array is a
script error, not a fallback, so every save container
routes through here on load.

Install: one preload, no autoload, no scene line.

```gdscript
const SaveClean := preload("res://addons/save_clean/save_clean.gd")
```

Data in, cleaned data out; no reach into meta or main.

- `integer` / `clamped_int` / `number`: JSON numbers
  only, finite, clamped; anything else is the fallback.
- `text`: real strings only, capped. `str(dict)` never
  launders junk into a plausible id.
- `count_map`: id -> positive clamped count; zero,
  negative, wrong-typed and unknown rows drop.
- `int_map`: id -> clamped int where zero is real
  (timestamps, tiers, days).
- `string_list`: deduped short strings, capped,
  optional known-id list.
- `scalar_dict`: shallow bool/number/capped-string
  record; nested containers drop.
- `plots`: plot rows in place (position is identity),
  non-dict rows become empty plots, `pest` nested
  scalar-cleaned, capped at owned plot count.
- `mail`: sender/kind/body/day/read rows, capped.

Pinned in `tests/test_overnight_round16_1219.gd`.

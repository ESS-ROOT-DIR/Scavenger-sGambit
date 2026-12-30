# premium_catalog

Premium currency buys permanence and expression, never
power. Decorations and extra save/profile slots live
here; the caller owns the wallet, panels, and looks.

- `decoration_rows(owned, gems)` renders the shop list;
  `buy_decoration(id, owned, gems)` is pure and returns
  `{ok, reason, price, gems_after, owned}`.
- `profile_slot_price` / `profile_capacity` /
  `buy_profile_slot` run the extra-slot ladder;
  `clean_registry`, `load_registry`, `save_registry`
  keep the slot registry file safe against junk.
- Decoration placement: `placement_for(id, placements)`
  answers where a decoration stands, saved placement
  first, default spot second, origin last;
  `clean_placements(raw)` keeps catalog ids only,
  finite x/z/yaw, rim-clamped and yaw-wrapped, so a
  dragged decoration stays where the player put it.
- Catalog tables, slot prices, cap, placement table
  and rim, and file paths
  (`registry_path`, `base_profile_path`,
  `profile_path_format`) are caller vars.

Install: copy the folder, one preload line.
Tested by `tests/test_premium_catalog.gd`.

Junk is inert, never a freebie: junk/NAN/negative
prices read unavailable (-1, `can_buy` false, buys
refused with gems kept), huge prices cap, junk
titles/icons/descs clean, junk/duplicate order ids
list once, NAN rim reads shipped and negative rim
clamps to zero, junk placement defaults read origin,
max slots clamp, junk registry numbers read zero,
and junk profile paths read shipped. Ids normalize.

Round 145: premium junk values are inert
(Variant entry points and caller vars,
bool/string is not gems/slot/rim, padded/
StringName table/order/placement/registry
keys hit, junk tables/paths read shipped).

Round 184: premium junk second pass is inert
(string/container prices/gems/slots land,
wrapped catalog/owned/placements/registry
land, bool is not a number, junk refused).

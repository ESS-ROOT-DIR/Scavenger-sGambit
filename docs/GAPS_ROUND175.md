# Gaps round 175: alignment slice fifteen

Micheal 2026-12-29: ensure Scavenger stays up to
date and aligned while staying its own game.
Baseline 8818d28. Slices one to fourteen landed
at debt 14. This slice is duplicate invented
tools beam_stack_pips, loot_chest_toolkit,
crafting_hotbar_toolkit. All three synced
byte-identical from clean b1d69a3, plugin shells
gained, consumer script uids kept. Mirrors
verified identical except crafting uids.
Shipped API, numbers, and feel preserved through
named adapters outside the synced files; no
diverged-approved needed.

## Synced, shipped law exact

- beam_stack_pips: cap 5, hold 0.3 seconds,
  spacing 0.28, radius 0.11, albedo
  Color(0.55, 0.88, 1.0), emission energy 2.0,
  pausable row over the beamed foe. Stack counts
  3, cap, and dark exact; NaN target and junk
  delta hold the last honest read. Adapter:
  main _make_beam_pips restores shipped deeper
  ice emission Color(0.4, 0.8, 1.0) on the
  shared material because catalog emission equals
  its color and round156 pinned the split. Game
  never configure()s the pips; a rebuild would
  drop the adapter. Catalog junk guards land:
  configure and clear, bool stacks dark, string
  stacks land, junk targets inert, huge targets
  clamp, junk config and direct vars sanitize.
  Neighbor round156 now pins catalog raw
  emission equals albedo; shipped emission is
  pinned through the adapter here.
- loot_chest_toolkit: channel 5 seconds, radius
  2.4, decay 0.5, damage interrupt times four,
  purple and gold chest, local glow range 4.5.
  Adapter game/loot_chest_adapter.gd owns
  shipped policy: expected count 110 scatter
  rolls plus 0.25 floor, seeded count stream
  exact, loot through the catalog Callable form
  with shipped contents and RNG order exact.
  Table form is refused by design because its
  chance rolls would shift the seeded stream and
  change payouts. Golden loot and next-roll
  stream pinned. Adapter paint restores the
  depleting unlock bar, lid rattle, and lid lift;
  catalog paint fills. Chest kit law stays in
  main untouched: no chest kit rerolls ever,
  never removes or replaces a relic, at cap or
  duplicate pays jewels. Catalog junk guards
  land: null rng rolls no loot, junk table and
  callable forms inert, junk channel state reads
  defaults, impostor paint parts skipped, junk
  build config reads shipped or clamps.
- crafting_hotbar_toolkit: catalog defaults are
  shipped exact, 23-row material table in order,
  Empty, Relics, font 20, autowrap labels. Bag
  lines materials only, zero and recipe outputs
  omitted; Backpack tally and relic label exact;
  Bag rows disabled, Empty row exact. Adapter:
  main _crafting_hotbar instance at defaults,
  three dispatches moved to it. Square hotbar
  slots and round action buttons live outside
  this addon and did not move; geometry pinned.
  Catalog junk guards land: junk bag and counts
  clean or cap, wrong-arity count inert, blank
  lines filtered, junk factory and box inert,
  junk caller vars restore shipped defaults.
- Neighbor pins moved to catalog shapes with
  same assertions: crafting hotbar instance,
  scaffold bag table and chest default name,
  round31 and round83 bag table, rulings and
  round42 loot adapter, final character paint
  adapter, round156 raw pip emission.

## Eyes

Beam pips before and after at 1280x720, five
lit ice orbs over a synthetic foe, enlarged
read. Before and after md5-identical
(41a1b8e6), zero differing pixels, lit count 5
and shipped emission printed both runs.
docs/shots/round175_beam_pips_before.png and
docs/shots/round175_beam_pips_after.png.

Crafting hotbar before and after at 2400x1080
phone aspect, Bag panel then closed HUD,
enlarged crops read. Panel position (540, 50)
size (520, 620) and lines Pine Wood x3,
Mithril x1, Herbs x5 printed identical both
runs. Bag rows and Close same; square hotbar
slots bottom and round action buttons same.
Pixel diff is live world behind the panel and
HUD, not panel or button drift.
docs/shots/round175_crafting_hotbar_before_bag.png,
docs/shots/round175_crafting_hotbar_after_bag.png,
docs/shots/round175_crafting_hotbar_before_hud.png,
docs/shots/round175_crafting_hotbar_after_hud.png.

## Proof

Red first: pin 14 PASS / 13 FAIL after settled
checks were corrected to shipped values
(beam geometry counts hold, chest expected
loot channel paint, craft defaults lines
panels, hotbar geometry green; catalog junk
guards, shells, adapters, manifest red).
After: test_overnight_round175_1219 27/27
truth gate, manifest row exact 27 plus two
shot rows, .uid and .import pairs present.
Neighbors green: crafting hotbar 9/9, rulings
30/30, round42 29/29, round99 kit law 7/7,
round102 6/6, round83 8/8, round156 29/29,
round13 15/15, round14 14/14. Named stale
reds in untouched paths: round31 gold ladder
1 FAIL with bag table check passing inside,
final character economy earn and spend 2 FAIL
with chest depleting timer passing inside.
Full suite 561 PASS exact / floor 561 / boot
clean, truth-gate controls 1 green + 6 red.
INDEX 1,866 files rebuilt triplicated, three
copies md5-identical (16d38541).
Compliance checker measured debt 14 to 11,
identical 30, diverged-approved 24,
game-only-approved 11, unapproved 0, missing
44. Ratchet lowered to 11, may only fall.
No tracked files deleted this slice.

Phone verdict owed: Merlin beam pips 1 to 5
and out after beam stops, chest spawn spots,
5 second channel, depleting timer and payout,
Bag materials rows, Backpack tally, square
hotbar and round actions in hand. Nothing
closes on tree alone.

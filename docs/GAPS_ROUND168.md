# Gaps round 168: alignment slice eight

Micheal 2026-12-29: ensure Scavenger stays up to
date and aligned while staying its own game.
Baseline eaf56cf. Slices one to seven landed at
debt 29.

## Synced byte-identical

services, skills, crafting shared files: .gd and
README copied from the clean catalog (GodotSpike
b1d69a3, threedassests 769568c, mirrors verified
identical for all three addons except .uid files).
Plugin shells synced byte-identical too; consumer
.uid files kept. Diffs audited firsthand with call
sites; junk guards land, shipped behavior stays:

- services: leaderboard Variant entry points, lazy
  load merges persisted boards, junk persisted rows
  load as the clean subset, empty board submits
  nowhere, empty name reads You, string scores land,
  bool is not a number, wrong-shape or freed backend
  forwards nowhere. Arcade filing seam unchanged:
  board name is the cartridge id, top 10 kept, top
  returns 5 by default.
- skills: skill proc hook exports default plain
  (no tags, trigger none), skill_tree junk rows
  skipped on load, only the exact loaded skill can
  unlock or be granted, negative cost reads 0,
  negative point grants inert, junk effect values
  read 0, missing unlocked ids skipped by reads.
  Auto-leveling only, no skill-point choices; relic
  grant and revoke through the tree unchanged,
  shrine pool never bought, always granted.
- crafting: recipe station and craft_time fields
  default instant, station recipes never craft
  instantly from the bag, weapon gate slugs are
  title slugs with no alias table, exactly one
  lower tier consumed and a spare stays carried,
  item and secondary recipes naming a weapon gate
  refuse, all-junk gate is no gate, sling refund
  path is caller data with the shipped rope
  default. FLAG, not quiet: the catalog dropped
  the game alias map (iron_bomb read as bomb), so
  the data adapter is one line: cluster_bomb
  requires iron_bomb, the Iron Bomb title slug.
  Tier chains, auto-craft priority, cooking
  stations, and recipes otherwise untouched.

## Catalog-only decisions, explicit

Omitted, each with its exact manifest
diverged-approved reason, no dead UI for count:

- services achievement.gd and achievements.gd:
  the game has no achievements surface. Quests
  and Rivals stay prestige locked, meta unlocks
  own shipped progression.
- skills skill_tree_ui.gd: the game has no skill
  tree surface. The skills panel and passive
  table are the shipped surface.
- crafting crafting_ui.gd and station.gd: the
  game has no crafting station surface.
  cooking_stations and the backpack panel own
  shipped crafting.

## Eyes

docs/shots/round168_skills_before.png,
round168_skills_after.png,
round168_crafting_before.png, and
round168_crafting_after.png at 2400x1080, enlarged
reads. Skills Lv10 panel and Backpack panel sit in
identical geometry both runs, panel rect
(540, 50) size (520, 620) printed before and
after, rows and contents unchanged. Leaderboard
has no player surface of its own; it is the arcade
filing seam, read out in the shot run and pinned
headless. No geometry drift flagged.

## Manifest and ratchet truth

Manifest: services, skills, crafting
diverged-approved with exact omission reasons,
vendored_from b1d69a3; audited round168. Checker
against the real catalog measures identical 20,
diverged-approved 19, diverged-debt 26,
game-only-approved 11, unapproved 0, missing 44.
Ratchet lowered 29 to the measured 26 in
tests/compliance_debt.txt, may only fall. The
three addons leave debt by approved omission of
catalog-only files, shared files byte-identical.

## Proof

Red first: pin 5 PASS / 26 FAIL before the sync
(settled top five, shrine grant, cannot-craft
spends nothing, bow tier consume, omissions
absent green; junk
guards, slug adapter, manifest, ratchet red, one
wrong-shape backend script error named). After:
tests/test_overnight_round168_1219.gd 31/31 truth
gate, manifest row exact 31 plus shot row, .uid
pairs present, shot .import pairs present.

Neighbors green: arcade pc 58/58, tier consume
102/102, crafting hotbar toolkit 9/9. Named stale
red in untouched path: fishing shop 31/32, bait
rows gear order, no services skills or crafting
import in that pin.

Full suite 561 PASS exact / floor 561 / boot
clean, truth-gate controls 1 green + 6 red.
INDEX 1,823 files, three copies md5-identical.

Phone verdict owed: skills and backpack panel
look in a live match, Vulcan Mithril Rocket tier
craft consuming the Iron Bomb, arcade score
filing. Nothing closes on tree alone.

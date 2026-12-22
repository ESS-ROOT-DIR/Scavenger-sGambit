# Round ninety-three: kill credit, last hit

Baseline `5ebb625`. Kill credit audit: last hit,
DoT, rivals leveling and farming their own,
animal and rival kills paying XP, shards, loot,
relic procs, reputation, and Endless rewards to
the credited killer only.

## Audit findings

- Player last-hit already paid everything. Rival
  killers got relic procs and stealth reset only:
  no XP, no shards, no loot. The victim bag was
  cleared and vanished (round eighty-five law),
  so rival-on-rival kills destroyed loot and
  taught rivals nothing.
- Rival animal kills paid nothing at all.
- Rival farming paid XP only on gold yields;
  every other yield leveled the player but not
  the rival swinging.
- DoT credit without a player stack went to the
  largest DPS share, not the last hit. Player
  stack priority is Micheal's law and stands.
- Indirect player damage credited the creature
  body: shadow bat, charmed beast, and Endless
  shrine turret kills were nobody's kill, so
  Endless secret-nemesis shards and gems, gifts,
  XP, and loot all vanished on a turret kill.
- Nemesis arena paid prestige, reward week, and
  premium panel whoever landed the kill, wolf
  or ally included.
- Neutral assist reputation (+15 shaping, round
  sixty-three) was documented, never hooked.

## Landed

- One credit seam, `_kill_credit`: last hit,
  DoT tick included; summon resolves to owner,
  charmed beast and turret resolve to the
  player. Companions already hit as owner.
  Player death credit resolves the same way, so
  a rival's summon killing the player records
  kills_of_player on the owner.
- Status credit: player-applied stack still wins
  outright; otherwise the last damaging
  application takes the tick kill.
- Rival rival-kill: +25 XP into its level curve,
  +5 shards into its own farm bank
  (shards_banked and shards_earned), half the
  victim bag into the killer bag, relic kill
  procs as before. Player gets nothing.
- Rival animal-kill: +12 XP, +2 shards own bank,
  hide/reagent/meat loot into the killer bag on
  the same tables, roost bats as player kills.
  Wolf fur stays player Armory material; a rival
  wolf kill pays meat and hide only.
- Rival farm yields pay rival XP at player
  rates, gold 25, everything else 1 per yield.
- Neutral assist hooked: neutral rival landing
  the kill on an enemy/nemesis rival or hostile
  animal earns +15 reputation.
- Nemesis arena: non-player kill pays no
  prestige, no reward week, no premium panel.
  Act Four already banked; run settles as
  victory, toast names another hand.
- Endless secret nemesis, gifts, XP, shards,
  and loot now pay on summon, charmed, and
  turret kills through owner credit.

## Proof

Pin `tests/test_overnight_round93_1219.gd`
red first, 8 FAIL, then 11/11: DoT last
application, rival rival-kill XP/shards/loot/
relic, player paid nothing, rival animal-kill
XP/shards/loot, rival farm yield XP, summon
kill owner credit with Endless secret-nemesis
pay, neutral assist reputation, nemesis
non-player kill no prestige or loot and run
settles. Manifest row pin 11.

Suite 561/561 exact, boot clean, truth-gate
controls 1 green + 6 red. INDEX 1,565 files,
triplicated md5-identical.

Neighbors green: bleed kill scoreboard 18/18,
round eighty-five 5/5, round eighty-two 8/8,
round eighty-eight Endless 13/13, rival proc
dispatch 17/17.

Phone verdicts owed: rival fights visibly
leveling and looting each other, turret and
shadow-bat kills paying Endless rewards,
neutral rival warming after an assist kill.

# Round seventy-four (2026-12-21 11:00 EST)

Micheal: "only rabbits and rats until level 10. at 10
there is a CD and it will then auto rivals, nothing
else. there needs to be a distance check as well, I'm
shooting across the map. 20m for any auto for Vulcan
kit"

Follow-ups same round: all Vulcan weapons CD3;
death bomb says 3 but explodes nearly after dropped;
no proximity trigger, both bombs full 3; no proximity
fuses at all, exact; Vulcan jump backwards reproduce
direction; big bombs ability 100 death 200, falloff
preserve; wolves auto list same rules, audit loot
drops; double check deer, stag, boar spawn and loot.

## Landed

- Below L10, Vulcan auto firecracker targets only the
  nearest living rabbit or rat within 20m. Enemy
  rivals, bats, beasts, wolves and every other
  creature never qualify. Charmed or summoned prey
  is spared.
- At L10, Auto-Cracker keeps its 5s CD and fires at
  every eligible rival within 20m, nothing else.
  Neutral and friendly rivals remain spared player
  side; a provoked neutral can qualify under the
  existing autos law.
- Rival Vulcan parity: below L10 nearest rabbit/rat
  within 20m only; at L10 enemy persons within 20m
  only, meaning the player and hostile rivals, never
  creatures.
- `AUTO_CRACKER_RANGE` is 20.0 and exactly 20m is in
  range. The distance check is in the shared volley,
  so player and rival Vulcan both stop shooting
  across the map.
- All manual Vulcan weapons CD3 on their weapon
  resources: Firecracker 3.0, Iron Bomb 3.0 and
  Mithril Rocket 3.0. Rival cadence x1.25 rides on
  top, so rival Vulcan weapon swings are 3.75s.
  The L10 auto volley remains a separate 5s CD and
  still never blocks manual shots.
- Timer bombs: the round-seventy proximity break is
  gone. It exploded the death bomb at about 0.8s
  with the killer standing on it while the label
  still said 3. Ability bomb and death bomb now
  burn one exact 3s fuse timer, no proximity fuse
  at all. The label ticker is separate; sequential
  0.1s fuse timers had stretched the labelled 3s
  past 3.4s by a frame of overhead each.
- Big bomb damage: ability 100 center to 25 rim,
  death 200 center to 50 rim through the existing
  double multiplier. Falloff ratio preserved from
  60 to 15. Rival ability bomb parity 100 to 25.
- Vulcan jump direction reproduced, no reversal in
  code: forward stick travels forward, standing
  travels facing, backpedal stick travels backward
  from facing because rocket jump follows the
  movement stick. That backpedal case is the
  backwards jump. Whether it should follow facing
  instead of the stick is Micheal's call; no
  direction change landed this round.
- Wolves stay on the general auto list under the
  same rules: player foe candidates and
  `auto_may_hit` include wolves, so relic autos,
  orbitals, Fan of Knives and Orby can target them.
  Vulcan auto is the named exception above.
- Deer, stag, boar audit: deer (stag/fawn) spawn
  Act 3 and Act 4 every season, at least two. The
  winter stag count rounded to one and slipped the
  old zero-only floor; the floor is now two deer.
  Boar is exactly four in Act 4 every season, none
  before, none in the nemesis arena. Wolves are
  nemesis arena only, one pack of 3 to 5, no other
  wildlife there.
- Loot audit, player kill: stag pays venison x2
  guaranteed plus hide, antler 70%; fawn venison
  x1, hide 40%, sinew 30%; boar pays boar meat x2
  guaranteed plus hide, tallow 50%, tusk 35%, no
  generic meat on top; wolf pays hide, meat,
  wolf pelt 80%, fang 40%, and wolf fur in the
  nemesis stage. Every creature kill also pays
  12 XP, 2 shards and the gem roll. Rival kills
  pay the player nothing, same as every creature.

## Proof

- Pin `tests/test_overnight_round74_1219.gd` 22/22,
  red-first: auto targeting first failed 8 checks;
  proximity constants failed while the trigger
  existed; deer floor failed on winter stag count
  one before the floor fix.
- Neighbors: round70 24/24, round72 6/6,
  round73 18/18, bomber bundle 1/1.
- Full suite 561 PASS exact, floor 561, boot clean,
  truth-gate controls 1 green + 6 red. First suite
  run caught the string-pin budget at 773 over 772
  from a doubled bomber-bundle check; trimmed back
  under budget, pin 74 already checks both damage
  constants behaviorally.
- INDEX rebuilt and triplicated, 1,505 files,
  identical md5 across INDEX.json, docs/INDEX.json
  and index.json.

Phone verdicts owed: prey-only auto below L10, rival
volley at L10, 20m cutoff feel, manual weapon CD3
pace, both bombs full 3s, big bomb 100/200 feel,
rocket jump backpedal direction call, wolf autos,
deer and boar presence and loot in Act 3 and Act 4.

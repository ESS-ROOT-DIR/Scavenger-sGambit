# Gaps Round Forty (2026-12-20)

Micheal 06:25 to 06:40 EST, fishing love round.
Baseline pushed c6ec97e, suite 561. LANDED-HEADLESS,
not pushed by this agent.

## Fishing meal (06:25)

"oh, a fishing meal!! wait reducer (small) and a
higher chance to catch better fish. fish, berries,
swift mint, and an ember. same 20 min timer."

- Brick oven recipe: 1 fish, 1 berry, 1 swift mint,
  1 ember. Koi never cooks (cookable fish only).
- 20 min meal clock: persists death and closed time,
  ad triples, match pause freezes (recipe clock law).
- Wait reducer small shaping: bite wait x0.85.
- Better fish shaping: rarity 1+ weights x1.5,
  stacks with weather rare and pity.
- Food affix law rides the item. Buff chip named:
  Grey Fishing Meal, fishing bites quicker, better
  fish, minutes left.

## Cast bar pong and tiers (06:27, 06:30)

"fishing cast needs to swing back and forth, like
pong, endless until pressed or walking away."
"green bar center, yellow on sides. green is
perfect." Then: yellow Good, green Great, dead
center tiny margin single gold line Perfect, line
never changes, green and yellow expand with better
poles and slow pong slightly, base pong speed up a
hair first pole, odds ladder good great perfect.

- Marker ping-pongs endless, no auto-lock. Press
  locks, walk away cancels (existing anchor law).
- Perfect: 12ms dead center shaping, gold line,
  same every pole. Great green: 50ms base, reed 70,
  ironwood 90. Good yellow: 150 base, reed 180,
  ironwood 210. Outside yellow is Fair.
- Pong sweep shaping: twig 1050ms (up a hair from
  1200), reed 1125, ironwood 1200, heartwood 1225,
  epic 1275. Better poles slower, zones wider.
- Odds shaping rarity weight: Good 1+0.25/rarity,
  Great 1+0.5, Perfect 1+1.0. Perfect koi ember
  double and Phoenix law unchanged.
- Bubble letters textured: fat outline, deep shadow,
  pop scale. Fair, Good, Great!, PERFECT!!

## Fishing pose and icons (06:34)

"pole is tucked to right side with right hand on
end of pole, left hand further up a tad where reel
would be, right hand spins the reel when pulling
in, old set hook and reel action icons, and drag."

- New addons/fishing_pose toolkit, two-bone IK same
  standard as hoe. Hoe untouched, perfect pinned.
- Right hand butt end, left hand up at reel. Reeling
  held: right hand orbits crank, ReelSpin spins.
- SET, REEL, DRAG painted icons already in touch
  controls, labels verified: sweeping/waiting/bite
  SET, reeling held REEL, released DRAG.

## Every cast eats bait (06:35)

Pressed cast charges one bait at lock, good or bad,
sloppy, scared, lost, caught. Walk away before
pressing: no cast, no bait. No double charge.

## Bait HUD declutter (06:38)

- Bait button overtakes seed slot top center, only
  while fishing or on dock. Tap cycles stocked bait,
  selection persists in meta selected_bait.
- Seed in hand and water can HUD only inside fenced
  plot area (nearest plot or tending), hidden else.

## Koi cash-in (06:40)

"Catching Koi should be Noticeable, gobbled up loot
drop / XP sounds, cashing in, sexy."

- Banner pops: tier KOI, ember payout named.
- Gobble sounds: pickup plus gem_pickup arpeggio,
  level added blaze and phoenix tier scaled.

## Proof

- Pin tests/test_overnight_round40_1219.gd 44/44,
  red first each slice.
- Neighbors moved with law, named: fishing gear
  34/34, pond adapter 17/17 (seed and bait counts),
  round36 21/21, scaffold cast pins same count.
- Suite 561 PASS exact, floor 561, boot clean,
  controls 1 green + 6 red.
- Eyes: docs/shots/round40_fishing_meal.png oven row
  lit plus buff chip, round40_castbar.png green
  yellow gold line SET icon pole in hands,
  round40_koi_bubble.png bait HUD, seed and water
  hidden, Blaze KOI banner.
- INDEX triplicated md5 bef3006d5aedc346323208c3e8d1b1e6,
  1372 files, 4445 functions. Manifest rows added.

## Shaping for Micheal feel

Meal wait 0.85, rare 1.5. Perfect 12ms, zone widths,
pong speeds, odds ladder. Pose grip points, crank
radius, spin speed. Bubble letter look on phone.

Phone verdicts owed: meal pace, pong feel per pole,
gold line hit rate, pose hands, reel spin, bait tap
reach, HUD declutter, bubble letters, koi moment.

# Gaps round twenty-eight (2026-12-20 overnight)

Three read-only audits (gameplay wiring,
save/economy/clocks, UI/presentation), every named
candidate confirmed firsthand, none stale. Baseline
suite untouched first: 561 exact, controls 1 green
+ 6 red, boot clean. Pin first:
tests/test_overnight_round28_1219.gd red 16 FAIL /
controls green, green 27/27 after. Eyes:
docs/shots/round28_gaps.png (store panel scrolled
deep after toggle-twice refresh, toast readable
above the panel), .import pair. LANDED-HEADLESS,
not pushed by this round; phone verdicts owed.

## Fixed

- Weekly reset could reroll rivals mid-match. A
  boundary crossing during a run wiped shards and
  rerolled the roster, friendship, and nemesis
  under the live match. Now: shard wipe is
  immediate everywhere (display reads
  effective_shards(), stale week reads zero, no
  phantom balance), but the rival reroll defers
  when the crossing is triggered in-match (earn,
  archetype buy, unlock buy, forge). The pending
  cycle persists in the save and flushes at the
  next non-defer apply: hub, farm, matches, boot,
  run end. Same-week flush is a no-op otherwise.
- Future season_week froze the reset forever.
  Clean ran before the spring epoch was set, so
  the current cycle compared against
  weeks-since-1970 and season_500 passed the
  rollback guard. Current now derives from the
  save's own first-launch epoch; a future key
  clamps to current, no wipe punishment, reset
  resumes at the next boundary. Last-week keys
  preserved for the reset they owe.
- Currency adds overflowed past int range at
  every site. Shards, gold, and gems clamp at
  999,999,999 on earn, quest reward, ad claim,
  bundle, and legendary fallback.
- Bait drops evaporated at the stock cap while
  the toast still said +1. add() reports the
  actual added count; worm and glow grub toasts
  say stock full when nothing landed. Prestige
  starting bait clamps to the pond cap and
  reports the actual grant.
- Glass Cannon crouch half was dead rival-side:
  the ambush bonus folded but abilities.ambush
  was only ever set for the player. stat_block
  carries the flag, apply assigns (never OR, so
  relic loss clears it).
- Teammate and neutrals hunted player-side
  creatures. Only charmed-for-friendly was
  excluded, so the weekly friend killed your
  summon bat and neutrals hunted your charmed
  beast. Foe policy now spares charmed,
  player-team summons, and friendly-owned
  summons for friend, neutral, and nemesis-ally
  bodies; enemies still hunt them; wild prey
  unchanged. Friendly peel (team synergy
  threats) spares charmed and player-team
  summons too; enemy peel still hits them.
- Player summons had no damaged wiring, only
  died: procs, lifesteal, stealth-break, and
  hit feedback were dead both directions.
  _spawn_summon connects damaged like every
  other body.
- Rival parity micro-folds: fan and grapple
  slam hits omitted the weapon, so bleed and
  back-attack gates were dead, and damage read
  the farm tool in hand instead of the best
  weapon. Both pass best_weapon now. Bandage
  and hearth heal folds ignored relic heal_mult
  penalties (Blood Pact, Vampiric Swarm); both
  fold live relic totals. Rival Atlas
  retaliation ICD inherited the player's Swift
  Boots multiplier; rivals stamp flat 5s.
- Toast rendered behind the panel: it was added
  to the layer before the panel was built, so
  craft, forge, and unlock feedback sat
  half-buried. Toast moves to the top of the
  layer after panel build (eyes shot).
- Store scroll reset on every spend. The
  toggle-twice refresh closed the panel and
  zeroed the panel id first, so the same-panel
  scroll check never saw a refresh. Scroll is
  remembered per panel id, saved on close and
  on panel switch, restored on reopen.
- Android Back replaced open panels with pause
  in match, left the farm with panels open, and
  left the hub past open panels. Back stacks
  now: match settings, bindings, open panel
  (forced-choice panels protected), then pause;
  farm PC terminal/game via farm_pc.back(),
  bag/mail panel, Rewards, then hub; hub
  creator, open panel, then title. Assumed:
  Back with bag open closes the bag rather than
  pausing. Micheal call if wrong.
- Farm overlays stacked: Rewards sat
  buried-but-tappable under the bag panel.
  Opening either closes the other.
- Daily mail and prestige gift generated only
  on farm entry; standing on the farm across
  the day turn produced neither. Both generate
  on the turn now, dedupe latches unchanged.

## Named, not guessed (Micheal calls / next slices)

- Weekly flush points and wording: hub, farm,
  matches, boot, and run end flush the deferred
  reroll silently. Whether the player gets a
  "new week" toast at flush, and where, is his
  call.
- Bundle consumables vs New Game: entitlements
  survive a wipe and re-land, consumables are
  wiped, while the title says purchases paid
  for are kept. His call which side moves.
- Reed and ironwood rods are unbuyable, a dead
  shard sink. Price them or cut them: his call.
- Meal-boost ad claim can eat the daily slot
  when boosts are already banked. Refund or
  refuse: his call.
- Farm overlay residue: Use PC button layer
  over the bag, Shop 24px sliver, Home
  half-buried. Needs an eyes pass on device
  aspect before layout surgery.
- Scroll loss remains on farm panel rebuilds,
  mailbox, and hub quests; only the match panel
  got per-id memory this round.
- RowBar ellipsizes the exact eat/drink deal;
  aggregate Rewards ready-light missing. Shop
  and Gem aggregate lights are his call;
  NEVER_HIGHLIGHT medallions stay dark by law.
- Controls panel clips at large UI scale
  (bindings uncapped, panel bottom past 720p).
- Mail body buried behind the mailbox panel.
- Unknown-id leaks at the meta-clean layer:
  bait, rods, koi, rival fish ids pass clean
  where sibling inventories whitelist.
- Rival retaliation dead during invulnerable
  windows: hit_attempted is not connected
  rival-side. Wiring needs dedupe care so one
  swing cannot counter twice.
- Player summon is ownerless in foe policy for
  rivals beyond the player-side spare: it hunts
  rivals only. Intentional or not is his call.
- Ready-lights go stale on hub rewards, matches
  rows, farm panel, and results until rebuilt.

## Phone verdicts owed

Weekly boundary mid-match (shards read zero,
roster holds until hub), store scroll after a
deep spend, toast over panel, Android Back in
match/farm/hub, teammate sparing your bat,
bait-full toast, farm Rewards/bag swap, daily
mail arriving while standing on the farm.

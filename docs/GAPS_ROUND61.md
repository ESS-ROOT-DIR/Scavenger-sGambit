# Round sixty-one: mailbox claim, plot tilt, fish dinners, bait tiers

Micheal, 2026-12-21:
- 05:01 "send me a mail that gives 20k shards and one that
  removes 10k"
- 05:07 "my player in farm was tilting ~45 degrees trying
  to walk the vertical side of my plots, or getting stuck
  on its edges. foods don't cost embers, that's elixers.
  we need to differentiate the fish per level so if I use
  a mid-tier thing like carp to make gray food that is
  fine but I can't use gray stuff like perch to make
  higher tier foods."
- 05:08 "and then we need recipes for fish food dinners
  and adjusted for the oven dinners."
- 05:08 "bread is tier one fish bait, then worms, then
  grubs, then the lure."
- 05:18 "we can remove the rival stuff from mailbox UI.
  when clicking mail, the information pops up in a grey
  box like the recipes, click anywhere to close."

## Mailbox claim half

- Signed grants claim in game. Positive pays, negative
  removes, balance floors at zero, claim id burns into a
  persisted seen ledger that survives New Game wipe, so a
  burned id never refarms. Second claim refused. Replay
  import after save restore refused.
- Honest adjustment text default: body and claim button
  say removed before the tap, never after. Cheater-case
  presentation stays Micheal's policy call.
- Shard cap raised 5000 to 20000 both sides, named: the
  20k test mail is legal and still bounded. Cap binds
  magnitude either direction. Zero refused. Unlocks never
  revoke from outside. Unlock allowlist fixed to the real
  internal id `herbalist` (title Survivalist).
- Test keypair generated outside the repo; private key
  never committed or chatted. Public key armed in
  `game/mailbox_grants.gd`. Keygen now forces a full
  2048-bit modulus: a 2047-bit modulus is valid RSA and
  OpenSSL-readable, but Godot's mbedtls parser rejects it.
- Test envelopes in `data/mail_grants/`, account
  `micheal-test` (placeholder local account until a real
  account id source directive), 90-day expiry:
  `01-micheal-test-plus20000-shards.json`,
  `02-micheal-test-minus10000-shards.json`. Farm entry and
  mailbox open import them. Export presets exclude
  `data/mail_grants/*`, so store builds never carry them.
  Named limitation: anyone running from source with the
  default test account could claim once per save. Real
  account id, transport endpoint, and server ledger are
  later directives. Local save restore can still refarm
  around the seen ledger; true cheater enforcement needs
  the server ledger.
- Mailbox UI: rival stuff out. Mail list only, click a
  mail, grey popup like recipes, click anywhere else
  closes, grant claim inside the popup. Heart-gift
  mailing and weekly-friend picking lost their UI home;
  mechanics stay in meta, new home is Micheal's call.
- Eyes: `docs/shots/round61_mailbox_list.png`,
  `docs/shots/round61_mailbox_claim.png`.

## Plot tilt and stuck edges

Mechanism: slope plant tilted 0.6 of the ground normal,
capped near 40 degrees, and farm floor angle 75 degrees
let the body ride the vertical plot side, reading as a
45 degree lean. Step-up used one centre probe and a 0.45
height gate, so bed corners and downhill edges stuck.

- Slope plant tilt 0.45 fraction, cap 0.42 rad (about
  24 degrees).
- Farm floor max angle 75 to 60 degrees: farm slopes
  walk, plot sides stay walls.
- Step-up probes a fan past the lip (forward and lateral
  offsets), top face must read up, height gate 0.60,
  lift plus small forward step so depenetration cannot
  shove the body back off the edge. Heightmap slopes
  never step; wall-like ankle face only.
- Phone verdict owed: walk plot sides and corners.

## Foods, fish tiers, dinners

- Foods cost no embers, elixirs only. Fishing Meal ember
  removed; Legendary Banquet ember removed. `ember_cost`
  returns zero for food and bread even if a stray embers
  field returns.
- Fish tiers from rarity: grey 0 chub/perch, mid 1
  carp/eel, rare 2 catfish and tier-4 fish. Koi never
  cooks. Higher fish makes lower food, lower fish never
  makes higher food. Spending takes lowest eligible tier
  first, so grey dinners spend perch before carp.
- Grill dinners: Fish Dinner grey fish + 2 grasses,
  Basic Meal grey fish, Rare Feast mid-tier fish x2 +
  2 grasses. Oven dinner adjusted: Legendary Banquet
  rare fish x3 + 5 grasses, no embers. Menu rows and
  recipe popups name the fish tier.
- Station balance holds 6 grill / 6 oven. Eyes:
  `docs/shots/round61_grill.png`,
  `docs/shots/round61_oven.png`.

## Bait tiers

Bread 1, worms 2, grubs 3, lure 4, audited end to end:

- Order everywhere: bait table, gear table, shop rows,
  bag grid (tier labels shown), pier cycle, farm types.
- Gold prices climb: bread 15, worm 40, grub 150. Lure
  stays 25 embers, trophy bait.
- Bite-wait ladder climbs: bread 1.0, worm 0.85, grub
  0.82, lure 0.75. Bread was halving wait and outranking
  worm; that is flipped.
- Attraction: bread commons x1.5, worm lifts common and
  glow x1.1, grub glow species x2, lure koi x4 and
  commons x0.5. Prices and wait shaping are named for
  Micheal's feel call.

## Proof

- Pin `tests/test_overnight_round61_1219.gd` 37/37:
  server keygen, +20000, -10000, over-cap, zero,
  negative unlock, imports, honest bodies, claim pays
  and removes, second claim refused, floor zero, seen
  ledger roundtrip, replay refused, save-clean negative,
  unlock class and Hell gate, shipped inbox armed,
  export exclusion, tilt cap, food ember law, fish tier
  gating and spend order, station balance, bait order,
  tiers, prices, wait ladder, attraction.
- Neighbors green: round 60, foods, cooking stations,
  fishing bait, gear, selection, rounds 44, 48, 50, 56,
  mailbox digest, pin manifest.
- Full suite exact count recorded in the round report.
- LANDED-HEADLESS until parent pipes and Micheal pulls.
  Phone verdicts: mailbox claim +20,000 then adjustment
  -10,000, second claim refused, plot sides and corners,
  grill and oven menus, perch/carp/catfish gating, foods
  craft at zero embers, elixirs still cost embers, bait
  order in bag and on pier.

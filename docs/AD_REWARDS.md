# Ad rewards: opt-in, stated first, never cheating

Policy and claim gate in `game/ad_rewards.gd`, pinned by
`tests/test_ad_rewards.gd`. Store Charter rule 8 is law: rewarded
and opt-in only, never during a match, never on a death screen,
never forced. No banners in gameplay, no interstitials, no
rewarded-interstitial format.

## Hooks

Economy set by Micheal 2026-12-18. Each button states the exact
reward and claims left today before any tap:

- Farm Rewards dropdown: `▶ Ad: +50 gold` (5/day) and
  `▶ Ad: +20 ◆ gems` (3/day).
- Farm boost: `▶ Ad: Boost 10 min` (3/day). Water can stays
  full with the real count cached in meta and restored at
  expiry; tend time cut 50% from seasonal base.
- Farm fishing boost: `▶ Ad: Fishing 30 min` (2/day). Max bite
  wait cut 50%, 30s cap to 15s before rod and bait multipliers.
- Farm meal duration: `▶ Ad: Meal + elixir ×3 · 75 min`
  (1/day). Food and battle elixir share the 25 minute clock;
  the reward extends both to 75 minutes, then only death
  removes them; whichever is not active yet banks the extension.
- Match results page reuses the gold and gems hooks. The daily
  caps are shared with the farm dropdown, so gold is 5/day and
  gems 3/day total no matter where they are claimed. Results
  only, after the run is decided. Nothing inside a live match,
  nothing on death.
- Gem Store (hub) Rewards button: opens its own Rewards page,
  every ad option above in one scrollable list, same deals and
  same shared daily caps as the farm dropdown. Rewards ad
  buttons live on the farm and in the Gem Store. No Gem Store
  cash offers on the farm.

Base rewards pay no premium currency and no shards. The extras,
+5 premium gems and +10 shards on every claim, come only with a
cash purchase (Micheal 2026-12-18):

- Starter Pack: one-time purchase, extras for life. $0.99
  during the player's first real-life week, $1.99 after. The
  Gem Store label states the coming price plainly, once, with
  no countdown or urgency theatre (charter rule 7).
- Remove Ads, $4.99 one-time for life: the Rewards dropdown is
  still given, every button claimed with no ad at all, extras
  included, same daily limits. Buttons say Claim, never Ad,
  because no ad plays.
- Premium cash purchases are Gem Store only, never farm shop.

Google Play billing is not wired yet. Gem Store offer buttons are
honest placeholders: tapping one says billing is not wired,
charges nothing, grants nothing. Only a verified purchase
callback may set the entitlements in meta. Real-money
entitlements survive New Game wipe.

Maximum entitled extras: 14 claims/day (5+3+3+2+1), so
+70 premium gems and +140 shards a day while the starter pack
or Remove Ads is owned. That is Micheal's stated economy; the
caps are the bound.

## Dev stage

No ad SDK yet. During the dev stage (any debug build, or
test/dev mode), clicking a hook actually grants the
reward through the exact same claim gate a real rewarded
callback will use, with a `dev:` impression id. Caps, cooldowns,
context, and idempotency all apply, so the dev path is wired the
same way as an ad and can never become a cheat path. Outside
dev mode the button honestly says ads are not wired yet and
grants nothing.

## Compliance

- Reward stated before the ad, affirmative tap to start, reward
  delivered exactly as promised. In-app currency only, never
  cash, crypto, or gift cards.
- Consent through UMP where required, before any ad request.
- If the audience includes children or unknown-age users:
  certified ad SDK, no personalized ads, neutral age screening,
  age treatment set before requests (Families policy).
- Data safety and ads declaration in Play Console must match
  the shipped SDK. Recheck policy and plugin versions at
  integration time.

## Anti-cheat, never cheat

- Only the ad SDK rewarded callback may claim, passing its
  impression/transaction id. A button tap alone never grants in
  release.
- Impressions grant exactly once; the ledger of spent
  impressions persists in meta save.
- Daily caps and cooldowns enforced in the gate, not the UI.
  All caps are shared across farm, results, and Gem Store.
- Ad-free claims (`adfree:` impressions) reject unless Remove
  Ads is owned; caps and idempotency still bind them.
- Context must match the placement; match/death contexts reject.
- Clock rollback rejects claims, so winding the device clock
  back cannot refill caps.
- `dev:` impressions reject outside dev mode.
- When a server exists, AdMob server-side verification (SSV)
  is the final authority; the client grants on callback for
  feel and reconciles against SSV. Until then, caps keep the
  maximum possible abuse at the stated daily caps, which is the point
  of pricing the faucet small.

# Ad rewards: opt-in, stated first, never cheating

Policy and claim gate in `game/ad_rewards.gd`, pinned by
`tests/test_ad_rewards.gd`. Store Charter rule 8 is law: rewarded
and opt-in only, never during a match, never on a death screen,
never forced. No banners in gameplay, no interstitials, no
rewarded-interstitial format.

## Hooks

Multiple hooks, each a button that states the exact reward and
claims left today before any tap:

- Farm HUD: `▶ Ad: +25 gold` (3/day, 1h cooldown) and
  `▶ Ad: +10 ◆ gems` (2/day, 1h cooldown).
- Farm HUD boost: `▶ Ad: 10 min boost` (3/day, 30m cooldown).
  Water can stays full for ten minutes with the real count
  cached in meta and restored at expiry; tend time cut 50%
  from seasonal base, never stacked past half base.
- Farm fishing boost: `▶ Ad: 30 min fishing` (2/day, 1h
  cooldown). Max bite wait cut 50%, 30s cap to 15s before
  rod and bait multipliers.
- Farm meal duration: `▶ Ad: triple meal + battle elixir
  duration` (2/day). Food eaten only at the farm, 25 minute
  clock, match-only. Every potion is a battle elixir on the
  same clock (Micheal 2026-12-18): 25 minutes base, act
  changes keep it, death removes it. The ad extends both
  food and battle elixir to 75 minutes and then only death
  removes them; whichever is not active yet banks the
  extension for its next eat/drink. Stats never double;
  best food gives best stats. Endless
  reward, survive day 10 on Nightmare, is eating anytime,
  in matches or endless. Duration stays 25, ad 75, no 225.
- Match results page: `▶ Ad: +50 gold` (3/day) and
  `▶ Ad: +8 ◆ gems` (3/day). Results only, after the run is
  decided. Nothing inside a live match, nothing on death.
- Hub may reuse the farm placements later; contexts are an
  allowlist (`farm`, `results`, `hub`) in code, so a match or
  death placement cannot be added by data alone.

Every ad reward also pays a small premium-currency amount
(Micheal 2026-12-18): +1 gem on top of the stated reward,
stated on the button before the tap, including on top of the
gems placements. Ad gems total 62/day max (44 stated plus
18 premium bonus), under one good match of placement
payouts. Generous rewards stay soft (gold). Grants are gold or
gems plus a small shard trickle (farm hooks +1, results +2,
24/day max; charter rule 3 amended 2026-12-16): never power,
never friendship,
never farm speed-ups (charter rules 1-5).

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
- Context must match the placement; match/death contexts reject.
- Clock rollback rejects claims, so winding the device clock
  back cannot refill caps.
- `dev:` impressions reject outside dev mode.
- When a server exists, AdMob server-side verification (SSV)
  is the final authority; the client grants on callback for
  feel and reconciles against SSV. Until then, caps keep the
  maximum possible abuse at 62 gems a day, which is the point
  of pricing the faucet small.

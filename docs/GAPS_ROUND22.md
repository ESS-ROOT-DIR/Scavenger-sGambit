# Gaps round twenty-two (2026-12-19 night)

Three read-only audits (rival parity dead keys,
save/economy/clocks, UI/presentation), every acted
claim verified firsthand. Baseline suite untouched
first: 561 exact, controls 1 green + 6 red, boot
clean. Pin first: tests/test_overnight_round22_1219.gd
red 16 FAIL / 6 controls green, green 22/22 after.

## Fixed

- Scatter plan band: dispatch widened to 9m at L5
  (scatter volley) but plan only fired under 6m, and
  trap took under 5m, so the volley lived in a 5-6m
  sliver. Plan band is 9m from L5, 6m before.
- Stealth kill resets vanish (L10 Nightmare Veil,
  promised both sides, implemented neither): opener
  swing stamps stealth_kill_stamp before the veil
  breaks at swing-fire; damage reaction stamps
  was-stealthed + lethal before its break (fan kills
  included); death handlers reset player dash
  cooldown / rival Lilith kit clock, gated on
  nightmare_veil. Stamp expires in 2s game time.
- Ally heal parity: new _ally_candidates hook.
  Rival hearth heals allies 20% + 50 bubble in 4.5m,
  rival flash heals allies 20% + 20% bubble, and
  sanctuary zones tick-heal allies at the owner
  rate with overheal shield. Vesta rule rides the
  hook: she heals rivals, never the player.
- Prestige daily gift granted unknown id
  "gilded_heartseed"; catalog id is "heartseed", so
  the mailed gift never showed, counted, or mailed.
  Grant fixed, existing stock migrates on load,
  unknown gift ids drop.
- Unknown consumable ids survived load: an unknown
  potion counted drinkable and Drink paid a free
  elixir forever. Items clean against Foods.ORDER /
  FarmRecipes.ORDER / battle_elixir, unknown active
  food/recipe clear, Drink refuses an empty take,
  add_consumable refuses past the 999 load cap.
- Ad boost cached water confiscated: a boost expiring
  in hub/match left the cached can set, the next
  claim skipped recaching, expiry restored the
  ancient count. Claim restores an expired cache
  before recaching. Results ad buttons missed the
  round-21 claimable predicate and never refreshed
  after a claim; both fixed. Hub boost toast says
  minutes, not "+600 boost".
- Summary Crafted printed but never counted:
  recipe craft and armor craft increment it.
- Future-dated ad state and berry timers bricked
  claims/bushes until that date; both clamp to
  load-now/today.
- Creator swatch grid clipped: 7 columns x 44px =
  344px in a 320px scroll with horizontal scroll
  off, right column unreachable. Six columns fit;
  ui_kit scrollbar token 18 to fat 48 (creator is
  its only live consumer). Eyes:
  docs/shots/round22_gaps.png, six across plus wrap
  row visible, fat grabber clear, phone aspect.
- Hub secondary box sized 42px rows for 48px
  buttons; math fixed.

Neighbors green: rival class dispatch 18/18, team
synergy toolkit 21/21, ad economy 26/26, preship
security 14/14, round twenty-one 25/25, round
twenty 19/19, pause bypass 13/13, damage reaction
28/28. Caught en route: results-button lambda
capturing its own assignment broke main parse;
button builds in a helper now. Damage-reaction
stamp read health off a fake without the property;
null-safe get now.

## Named, not guessed (Micheal calls / own slices)

- Skyhook rival-side (only dead auto key left),
  starfall barrage gating direction, Vesta Princess
  ascent rival trigger, rival kit shared clock and
  inflated dash-tech cooldowns (may be load-bearing
  compensation), sanctuary kill-Grace rival-side
  and heal_mult scaling, scatter cone vs radial.
- Eat-anytime prize write-only, Epic Cook Set
  inert, arena timeout counts as victory, weekly
  upgrade offer-week capture, fishing fragment
  resave, safe-area hub/farm edge furniture, rain
  visible vs mechanical window, ad ready-light
  semantics, meal row effect ellipsis.
- Unchanged: pierce, tier-4 fish, bundle/store
  guard, act_biomes, pest remedy, prestige Friday,
  synergy ad triple, icon weight, string ratchet,
  Iron Skin 900, Merlin vegetation.

## Phone verdicts owed

Artemis scatter from 8m at L5+, Lilith stealth
kill dash ready again (and rival Nyx kit reset),
friendly Vesta hearth/sanctuary healing allies and
never you, enemy Vesta healing her side, Hyperion
flash healing allies, prestige heartseed in mailbox
stock, drink elixir once per potion, boost claim
after expiry restoring the right can, results ad
button dark on cooldown and refreshing after claim,
summary Crafted counting, creator swatches all
reachable with fat scrollbar.

Nothing closes on tree alone: LANDED-HEADLESS until
Micheal's phone retest.

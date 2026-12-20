# Gaps round twenty-one (2026-12-19 night)

Three read-only audits (rival parity dead keys,
save/economy/clocks, UI/presentation), every acted
claim verified firsthand against live callers. Pin
first: tests/test_overnight_round21_1219.gd red
17 FAIL / 8 controls green before fixes, green
25/25 after. Baseline suite untouched first:
561 exact, controls 1 green + 6 red, boot clean.

## Fixed

- Auto trio dead rival-side as passives: starfall
  auto_volley L5 / auto_bigshot L10 and mage
  auto_nova L10 fired on rivals only if drafted as
  relics. Rival procs toolkit now arms them from
  the auto table (effective_owned, deduped so auto
  plus drafted never double-ticks), and rival mage
  gets the player mage proc rate x1.4 (nova every
  ~8.57s, was 12 even drafted).
- Fan of Knives dead rival-side: climber L10 now
  fans 14 slash to non-vermin foes in 8m every
  30s, chain, no relic flag, team follows
  disposition, player numbers.
- Fire trail dead rival-side and player burn flat:
  bomber plan rockets close at every level past
  the dash gate (big bomb mid range; trail was
  unreachable L5+), rocket stamps a 1.0s game-clock
  window, procs toolkit drops owner-stamped zones
  on the floor every 0.15s, radius and burn both
  scale with the passive (L6: 2.1m, burn x1.75;
  DETAIL promised both, player burn never scaled).
  Fire zone tick is owner-general like sanctuary:
  rival trail burns rival foes for the rival side,
  friendly trail for the player side, contact gate
  namespaced per owner.
- Revive Grace dead rival-side: healer L10 rival
  death becomes 50% revive once per run, decided
  in the procs toolkit, applied in main before
  death_handled, kill credit, XP, shards, or
  nemesis reward. Re-arms per run, never respawn.
- Relic move-speed overwritten non-archer: class
  speed branches replaced speed_scale and only the
  archer branch folded relic speed. Relic and auto
  speed now fold on every class after the branch,
  archer numbers unchanged.
- .bak was a same-data mirror: a parseable but bad
  save overwrote the last good copy in the same
  call, and missing/empty primary never consulted
  .bak before fresh-state save destroyed it. Now
  previous-good rotation: versioned primary copies
  to .bak before each write, missing/empty/
  versionless/unparseable primary recovers .bak
  (quarantine kept), wipe suppresses one rotation
  and clears .bak so New Game cannot resurrect.
- Ad ready-light cooldown-blind: farm/hub buttons
  lit on claims-left while the claim gate rejected
  on cooldown. One claimable predicate (cap,
  cooldown, rollback) in ad_rewards, meta wrapper,
  farm/hub light and disable from it.
- Farm boost reset instead of stacking: farm and
  gemstore placements claim back to back under
  per-placement cooldowns and the second claim
  confiscated the overlap. Stacks like fishing,
  cap now+1800, load clamp raised to match.
- Scoreboard rival tap rows 28px: icon and name
  rows now 44 tall hit areas, art keeps aspect.
- Passive detail below fold: tapping a passive
  moves detail under the row and ensure-visible
  scrolls it into read.
- Meal row truncation root: whole button text set
  min width and grew the farm panel past the
  viewport on legendary rows (eyes caught it).
  RowBar buttons clip and expand, name side keeps
  a 240 floor and the larger stretch share, right
  side ellipsizes, double scrollbar gutter
  reclaimed (42 to 18, wrap owns the gutter).
  Eyes: docs/shots/round21_gaps.png, legendary
  eat rows name-full, affix side ellipsized, fat
  bar clear, panel on screen at phone aspect.
- Stale neighbor pins updated truthfully, same
  counts: preship boost clamp 1800, diagnostic
  bak previous-good, best-practices camera clamp
  6.0 (round nineteen alignment).

## Named, not guessed (Micheal calls / own slices)

- Skyhook rival-side (largest dead key, movement
  risk), starfall star barrage gating (player L1
  ungated vs TABLE L5, rival none), Vesta Princess
  ascent rival-side, rival kit dash/jump shared
  clock split and inflated dash-tech cooldowns,
  stealth-kill resets vanish (promised, neither
  side), scatter trigger band, sanctuary friendly
  heal / kill-Grace / heal_mult scaling.
- Safe-area farm/hub/matches/arcade edge furniture
  and farm flip watcher, creator ui_kit scrollbar,
  settings/bindings scale and controls clip,
  write-only meta strip list.
- Rain visible vs mechanical window, pierce,
  tier-4 fish, bundle/store guard, act_biomes,
  Epic Cook Set, Endless eat-anytime, pest remedy,
  prestige Friday, synergy ad triple, icon weight,
  string ratchet, Iron Skin 900, Merlin vegetation
  (unchanged).

## Phone verdicts owed

Rival Hyperion volley/bigshot and Merlin nova
density, Zephyr fan at L10, Vulcan trail burning
you and friendly Vulcan trail burning hostiles,
rocket close vs big bomb mid range feel, Vesta
revive once and second death paying, rival relic
speed on non-archers, save recovery after a bad
primary, ad buttons dark on cooldown and lit when
payable, boost stacking across farm/gemstore,
scoreboard rival row tap first try, passive guts
visible on tap, legendary meal rows readable.

Nothing closes on tree alone: LANDED-HEADLESS until
Micheal's phone retest.

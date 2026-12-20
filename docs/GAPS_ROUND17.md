# Gaps, Round Seventeen: Clocks and Promises

Overnight round seventeen, 2026-12-19. Method: three
read-only audits (gameplay/UI wiring, save/economy/
clocks + extraction seams, farm/presentation/
accessibility) against live callers after round
sixteen. Genuine headless gaps fixed here; Micheal
calls named, not guessed. Nothing closes on tree
alone; phone verdicts owed. Not pushed by this round.

## Fixed this round

- Gambit per-act caps were per-run. Node cap 40/act,
  craft cap 15/act, rival-kill decay 5/2/1/0 per act
  reset only in dormant `Gambit.push()`, which the
  shipped flow never calls. Act 1 farming exhausted
  the cap for Acts 2-4 and endless; a rival killed
  three times in Act 1 paid zero shards all run. New
  `Gambit.new_act()` clears both maps at the act
  boundary in `_advance_act` (endless loops wrap
  through it), pile untouched.
- Rival kills dropped bonus multipliers. `_earn_shards`
  computed featured-act, endless-loop, prestige, and
  shard-find factors, then the rival branch ignored
  them. `earn`/`earn_rival_kill` take `bonus_mult` and
  rival kills fold the same factors as every source.
- Node toast lied at cap: "+1 shard" printed even
  when the cap paid zero. Toast states the paid
  amount, silence at zero.
- Elixir and recipe bonuses outlived their clocks
  inside an act. Round fifteen ticked food expiry
  only; chips hid at expiry while damage/haste kept
  paying until act change. `_tick_buff_expiry`
  re-derives all three consumable buffs the second
  any clock ends.
- End-run sell dropped gold ore, reagents, and
  crafted uses. Act-win sell and victory/extract
  sell carried two tier tables; the end-run copy was
  shorter, converting those materials to zero gold
  with no toast. One table now:
  `RunEconomy.material_tiers()`, both exits read it.
- Pest clock rewound crop progress retroactively.
  Progress was elapsed times current pest multiplier,
  so a severity-3 pest landing at hour 20 of 24
  dropped the bar 83% to 33%, and tend-clearing
  snapped it back. Banked segments now
  (`growth_banked`/`growth_anchor`,
  `PlotStageVisuals.bank_growth`): landing and
  clearing change only the rate going forward.
  Legacy pested plots bank where they stand on farm
  entry. Pest-free is still exactly 24h, sprinkler
  exactly 12h. Remedy/severity wiring stays
  Micheal's call; tend still clears any pest.
- Farm ready-light lit two rows of twenty. Every
  buy/craft/eat row now lights green exactly when
  its press handler would succeed (seeds unlocked
  and affordable, bait at the x5 price the row
  sells, bucket/hoe victory plus gold plus shards,
  plot, fertilizer, bread, grub, brew, recipes;
  stocked eat/drink rows lit). Rows named for pins.
- Ad outcome erased next frame. `_on_ad_hook` wrote
  to `hud_prompt`, which the pond prompt refresh
  blanks every frame; claim and refusal both vanished.
  Outcomes route through `_say()` like every other
  farm message.
- MAIL showed the jump icon. The mailbox label had
  no icon key and fell back to jump art; painted
  read art is keyed MAIL now. Button precedence
  aligned with label precedence (mailbox before
  berry), so medallion and press agree.
- Weapon cycling was theatre with a real side
  effect. Q/LB set `_equipped` only; attacker, held
  weapon, and hotbar stayed best, the toast named
  the best weapon, and the crit row silently read
  the cycled weapon nobody held. RB was dead.
  Always-best is the law, so cycle handling, the
  `_cycle_weapon`/`_equip_weapon` paths, hotbar slot
  tap re-equip toast, and the hotbar_cycle/prev/next
  bindings (gamepad, compliance, buffer) are gone.
  Saved pad bindings with stale keys are ignored by
  the ACTIONS-driven loader. If Micheal wants real
  manual equip instead, that is his call; removal
  is the law-consistent default.
- Duplicate difficulty selectors. The class-select
  Seeds/Difficulty panel listed all four difficulty
  names against the slider label law; buttons gone,
  panel points at the Matches slider, current
  difficulty and seed stay. The hidden settings
  OptionButton that wrote a second difficulty store
  on every save is deleted with its write;
  `meta.difficulty` is the one truth.
- Dead preload sweep: ten unused preload consts
  removed (main Fishing/SeasonClock, farm
  FarmForecast, matches RivalRoster, gift_grants
  RivalState, farm_pests/farm_forecast SeasonClock,
  fish_tiers Gear/Bait/Fishing). No callerless module
  hid behind any of them; registry unchanged.

## Audited, left for Micheal's call or next rounds

- Endless eat-anytime prize still has no reader:
  `endless_food_bonus` granted, no in-match meal
  action exists. Wiring eat rows into Backpack
  mirrors farm eat exactly; placement is the call.
- Epic Cook Set inert: `has_cook_set` granted,
  saved, read by nothing; every sibling gift wired.
  Effect shape is design, his call.
- Pest remedy/severity/yield-loss wiring dead;
  tend-clears-all may be intended simplicity.
  Pest stretching past exactly 24h stands as his
  round-fourteen call.
- Prestige Friday gate unwired; synergy ad triple
  90/270 vs 60/180; tier-4 fish; act_biomes;
  bundle/store guard; icon weight; string-ratchet
  blind spot; pierce. Unchanged.
- Stats save timing (hard-kill window), overkill
  recording, per-hit rounding drift: named, next
  slice candidates with the score-recording
  extraction seam (main 7179-7307).
- Fat-finger rows (creator swatches 24px on hub,
  scoreboard icon 28, rename pencil 42x32), safe-
  area misses (buff chips, hotbar, farm corners,
  hub flush edges, arcade d-pad clip), scrollbar
  gutters (passive detail clip root), meal button
  truncation, rain visible vs mechanical, dead
  high-contrast setting, farm shop shard balance
  hidden: presentation slice candidates, exact
  sites in the audit record.
- Unknown-id whitelists for relic containers,
  write-only meta fields (season_progress joins),
  latent dormant cleaners: unchanged from round
  sixteen.

Pin: tests/test_overnight_round17_1219.gd, 18 checks
with positive controls (cap pays then stops, decay
table, pest-free 24h/sprinkler 12h, live elixir
stands, rich rows lit). Red first: 12 fails, controls
green. Neighbors: gamepad layout 22/22, input
compliance 50/50 (manifest 52 to 50, two schema
actions removed), crop progression, action label,
round fifteen, round sixteen. Eyes:
docs/shots/round17_gaps.png, farm shop at 60 gold:
herb seed row lit green, every unaffordable row
plain, phone aspect.

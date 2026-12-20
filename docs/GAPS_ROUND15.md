# Gaps, Round Fifteen: Pause Means Pause

Overnight round fifteen, 2026-12-19. Method: three
read-only audits (gameplay wiring, UI/pause law,
save/economy/clocks) against live callers after
round fourteen. Genuine headless gaps fixed here;
Micheal calls named, not guessed. Nothing closes on
tree alone; phone verdicts owed. Not pushed by this
round.

## Fixed this round

- Projectiles and melee arcs flew and hit during
  pause. Main is PROCESS_MODE_ALWAYS and Attacker
  parents shots/arcs to the current scene, so they
  inherited ALWAYS: a paused player could be killed
  behind the panel. Projectile and MeleeArc now own
  pausable mode in setup; slam dust and kill impact
  feedback pausable at spawn. Pause toolkit gained
  a freeze() subtree helper for future spawns.
- Pause healing exploit: meat HoT and HP regen tick
  in _physics_process with no menu gate, healing to
  full behind the panel. Gated on _menu_paused;
  bandage/cooked-meat use refuses in pause too.
- Forced-choice panels could be replaced and lost.
  Relic draft, swap, retain, upgrade, gambit,
  nemesis choice/premium, summary, confirm, prize
  and loading are forced in the pause toolkit
  (FORCED_PANELS / can_user_replace); pause, bag,
  craft, skills and store toggles refuse to replace
  one, which also covers Esc and Android back.
  Ordinary panels still switch freely. Internal
  forced-to-forced flow is untouched.
- Hidden touch controls took presses. Settings,
  bindings and farm panels hide the cluster, but
  press/drag still fired Action/Bag behind the
  panel. press_at/drag_at refuse while hidden;
  lift still clears held fingers.
- Weekly shard boundary skipped paths: archetype
  buys (matches shop display and buy, in-match
  store), ad-reward extras, legendary forge and
  bundle purchase now check the boundary first, so
  stale shards never spend and fresh extras never
  land on last week's pile to be wiped. Hub ticks
  the boundary once a second like the farm. The
  ad-economy pin expectation updated truthfully:
  a claim a week later wipes the prior 10 extras.
- Food buff outlived its clock inside an act: meal
  expiry now re-derives on the run tick the second
  its 20 minutes end, and the buff chip hides when
  expired instead of reading 1m forever.
- Shard toasts stated numbers the wallet never saw
  (rival +5 paid 3, creature +2 paid 1, chest
  printed the roll). _earn_shards returns the paid
  amount and every toast states it.
- Title New Game text claimed purchases wipe; wipe
  keeps entitlements by design. Text now says so,
  matching the in-game confirm.
- Toast label sat on the act/HUD line at top 12,
  both unreadable when a long toast landed. Moved
  below the act line.

## Audited, left for Micheal's call or next rounds

- Endless eat-anytime prize has no live reader: no
  in-match meal action exists, legacy loadout meal
  is act-scoped. Wire meal action through the
  20-minute clock or park the promise.
- Manual weapon cycling/hotbar equip contradicts
  always-best-weapon law: cycle changes crit row
  only, toast/held/attack stay best. Remove cycle
  or make manual equip real; design call.
- Dead preloads keep five callerless modules out
  of dormant quarantine (pond_hud, hero_level_gates,
  draft, item_icon, economy/grant); write-only
  meta fields persist (active_food_doubled,
  farm_timestamp/carry, fish_affixes, mage_victory,
  nightmare_act3_clear). Cleanup slice named.
- Tamper-crash cluster in apply_parsed: raw int()
  on wrong-typed fields, uncleaned farm_plots and
  stock containers. Route through cleaners.
- Pest clock rewinds retroactively (total elapsed
  times current mult); remedy/severity wiring dead.
  Whether pests may stretch past 24h stays his
  round-fourteen call; rewind is fixable regardless.
- Lifetime collected/damage stats save only on
  unrelated saves; disconnect can lose quota
  progress. Class damage counts overkill and
  rounds per hit. Legacy unbanked_shards deleted
  by first earn. Future-dated season fields freeze
  weekly reset. Scoreboard clean allows bloat.
- Ready-light not applied on farm buy rows or
  matches shard shop; matches shop feat gate omits
  bundle bypass. Fat-finger rows under 44px: farm
  ad rows 32, creator swatches 30, scoreboard icon
  28, rename pencil 42x32. Safe-area misses: buff
  chips, hotbar, farm panels, arcade corners.
- Epic Cook Set gift inert; duplicate difficulty
  selector in match settings bypasses slider
  presentation; prestige Friday gate unwired.
- Round fourteen calls unchanged: icon weight,
  string-ratchet blind spot, synergy ad triple,
  loot words, hotbar corner radius, loadout chain.

Pin: tests/test_overnight_round15_1219.gd, 17 checks
with positive controls (projectile flies unpaused,
ordinary panels switch, visible touch fires).
Neighbors: pause bypass, game clock pause, hud
toolkit, action buttons QoL, ad economy 26/26,
bow damage, projectile farm aim. Eyes:
docs/shots/round15_gaps.png, pause panel over live
match, arrow frozen right, arc wedge left, phone
aspect; first staging hid both behind the panel
and was restaged wider. Shot prints
shot_moved_in_pause=0.0.

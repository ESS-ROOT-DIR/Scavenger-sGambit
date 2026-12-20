# Gaps and Best Practices, Round Fourteen

Overnight round fourteen, 2026-12-19. Method: round
thirteen named two cleanup slices; two read-only audits
checked pause clocks, dormant quarantine, export leaks,
import pairs, and the string-pin ratchet against live
callers. Genuine headless gaps fixed here; Micheal calls
named, not guessed. Nothing closes on tree alone; phone
verdicts owed. Not pushed by this round.

## Fixed this round

- Dead `_show_farm` panel removed from main.gd (78
  lines). No caller anywhere; its buttons duplicated
  the live farm scene (furnace build, grill meal, loadout
  loading) and one granted free herbs on click. Live
  entry is the farm scene through `_enter_farm`.
- Duplicate crop art removed from farm_visuals.gd (198
  lines): stage_for/stage_for_plot, crop kinds/palettes/
  seasonal tint, build_crop, animate_crop, plot bed.
  Its 1h herb grow clock and per-kind grow_sec table
  contradicted the 24h crop law; plot_stage_visuals is
  the sole crop owner and was already the live builder.
  Scaffold and farm-visuals pins rewritten against the
  live builder at the same check counts; proportions
  shot tool moved to the live bed. Stale default
  grow_seconds 3600 in plot_stage_visuals.stage_for now
  defaults to the 24h constant.
- `game/farm_rules.gd` parked in dormant quarantine
  (55 modules): its only shipped caller was the dead
  panel. Offline herb trickle is parked with its pins,
  excluded from every export preset, not deleted.
  Dormant pin hardened: same-directory relative
  preload of a quarantined basename now counts as a
  shipped caller, closing the revival blind spot.
- FrostCrystals pause-thaw and leak: the node inherited
  PROCESS_MODE_ALWAYS from main, so feet crystals
  shattered during pause while the freeze stayed
  frozen, and one empty node leaked per Frost Nova
  cast. Now pausable and self-frees when erupt and
  feet shards finish.
- Pause residue: beam stack pips pausable (hold timer
  hid pips during pause while stacks stayed frozen);
  Atlas slam dust timer pausable.
- Export leaks excluded in all three presets:
  `assets/boot/*.mp4` (593 KB source; live path is the
  .ogv), addon editor-plugin stubs, addon READMEs.
- Dead code since round ten sweep: `_eat_food` (correct
  meal eater orphaned when farm eating landed; farm is
  the live path) and pellet_maze `_can_move` (with its
  `or true` dead logic) removed. Write-only vars
  `_gem_hud`, two touch attack icons, bindings
  `_waiting_button` removed.
- Difficulty residue: `nightmare_act3_clear` setter
  required tier 2 (Hell after the grade-down); now
  tier 3 Nightmare. Hidden settings difficulty row
  listed Normal/Hard/Nightmare/Hell; order fixed and
  clamp tightened so unhiding cannot resurrect the old
  order beside the slider.
- Local addon READMEs written: pause_toolkit,
  status_effects, held_weapon, nav. Remaining
  README-less addons are vendored Hero toolbox.

## Verified clean by audit, no action

- Import pairs: 267 PNGs, 267 imports, no orphans, no
  missing .uid sidecars.
- Dormant registry vs presets exact; no callerless
  shipped module outside the registry.
- Wall-clock cooldowns in pause: GameClock already
  froze gameplay cooldowns; remaining unix clocks are
  the intentional real-world ones (crops, food/elixir,
  ads, weekly reset). Frost/pips/dust above were the
  cosmetic residue.
- Shard shop prices match Micheal's 2026-12-19 ruling
  (Survivalist 1000, Swift Boots 800, Armory 1200,
  Companion 2000, Shrine Mastery 5000).

## Left for Micheal's call, not guessed

- Icon package weight: shipped PNGs 49 MB, 112 icons
  at 512 lossless with no mipmaps and no size limit.
  size_limit 256 plus mipmaps quarters exported icon
  bytes but touches the high-def painted icon law;
  needs his eyes on a phone screenshot before/after.
- String-pin ratchet blind spot: budget 772 is exactly
  at cap, but 97 `in *_src` assertions are uncounted.
  Widening the counter needs a documented re-baseline;
  the budget only moves down by his law, so that call
  is his, not a silent raise to green.
- Full crop mesh cost measured: worst kind 72 meshes
  with bed and ready ring, 16 full plots about 1150.
  Morphology is his realistic crop read; budget pin
  guards growth. Any thinning is an art call.
- Pierce, tier-4 fish, store guard/bundle, act_biomes
  wiring: unchanged from round thirteen.
- In-match loadout meal/potion path is unreachable:
  nothing fills meta.loadout, `_use_loadout` has no
  ship caller, and its legacy meal is act-scoped with
  no 20-min clock. Wire loadout filling and route the
  meal through the food clock, or park the chain.
  Crafted meals/elixirs start at the farm today.
- Recipe synergy clocks: synergy meal 30 / elixir 90
  by design in-file, and the ad claim triples the
  synergy duration (90 / 270) against the ad law
  meal 60 / elixir 180. Keep or cap is his word.
- Floating yield words: resource popups show item
  titles and gold words; ability words are already
  gone. Loot feedback or label law violation is his
  read. Plot timer "left/ready" is the same question.
- Pest growth_mult stretches the crop clock past
  exactly 24h/12h; yield cut already exists. Literal
  exactly or pest slowdown is his word.
- Hotbar slots are square tiles with 12px corner
  radius; literal square is a one-line radius change.

Pin: tests/test_overnight_round14_1219.gd, 14 checks
with positive controls (live farm entry, live crop
richer than empty, structures placed, parked tick
works, frost feet attach before shatter). Neighbors:
farm_visuals 35/35, dormant 19/19, animation_batch42
8/8, plot_stage_visuals 28/28, offline_weather 9/9.
Eyes: docs/shots/round14_gaps.png, five stages front
row, six kinds full grown back row, phone aspect;
first staging failed eyes (no plots in frame) and was
restaged as a deterministic crop row.

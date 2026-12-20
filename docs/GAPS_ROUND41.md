# Gaps round forty-one (2026-12-20)

LANDED-HEADLESS, not pushed. Parent verifies round
forty push state, then pipes this round.

## Micheal rulings landed

- 06:51 rival talk popups: proper speech bubble shape
  with tail, runic unintelligible procedural lines,
  noticeable ? and ! clusters, surprise/confusion/
  laugh emojis. 06:52 fully random, no context
  coding: a laughing emoji can fire while he is
  dying. Procedural variety, rare repeat, not a
  billion sayings. New addons/talk_bubble toolkit.
  No floating words law exception is bubbles only.
- 06:51 torches: red core center, five layered
  teardrop tongues, irregular flicker/sway, fire
  not lava lamp. Cooking flames, platform torches,
  campfire/brazier/forge, shrine braziers.
- 06:51 watering can animation love: lift, pour
  tilt, side sway, droplet stream, two-bone IK arms
  (right top handle, left under body). New
  addons/watering_pose toolkit. Hoe untouched,
  phone-verified perfect, nobody touches it.
- 06:55 crafting button deleted entirely. Cooking
  at tiki hut only (grill/cauldron/brick oven),
  forge/furnace later. Glow grub moved to cauldron
  so nothing was lost. Farm cluster is Action + Bag.
- 06:56 HUD context bug: mechanism was refresh only
  on minute tick plus nearest-plot check. Now area
  triggers immediate per frame on change: anywhere
  in fenced field pops seed + water, standing on
  pier at any point pops bait. Bait selectable in
  bag. 07:09 seed/bait change only from bag, top
  HUD display only in-hand, tap does not cycle.
- 06:58 cast bar disappears as soon as hit, quality
  word pops 1-2s then disappears. 06:59/07:00 word
  screen center, colors exact: Fair grey, Good
  yellow, Great green, PERFECT purple with gold
  borders around letters.
- 07:01 perfect cast landing any fish pays 1 ember,
  only and always, separate from koi table (koi
  perfect double plus 1), lost fish nothing.
  07:06 both sounds distinct, no ember text:
  caught coin_caught, perfect ember gem_pickup
  ding. 07:05/07:07 caught banner one line fish
  name only, rarity colors grey common, green,
  blue, koi purple gold border, center 1-2s.
  Koi cash-in banner richer, separate.
- 07:10 reeling correction: LEFT hand reels the
  reel, close to the reel on the pole (crank radius
  0.055 shaping), right hand holds butt tucked.
- 07:13 brought meals: farm bag Eat now or Bring,
  third consumable spot always in matches,
  auto-consumed when no food buff, uneaten not lost
  on death. Capacity 1; endless reward flag
  endless_meal_capacity raises to 2, reward source
  named not wired. Balances meal 20min vs elixir
  60min timing, meal clock starts in battle.
- 07:17 buff chips: meal dinner set keep, elixir
  flask distinct not bread, stray diamond removed.
- 07:19 Blink Strike rivals only AND facing cone
  (dot > 0.5 shaping), behind rival no port.
  07:21 blink triggers first, then the dash ability
  that triggered it, all dash paths.

## Proof

- Pin tests/test_overnight_round41_1219.gd 60/60.
- Neighbors green: touch layout, cooking stations,
  farm touch targets, round40 pin, hoe tend,
  final character rulings, round5, fishing gear,
  crafting hotbar, farm hotbar, hotbar slot4.
- Suite 561 PASS exact / floor 561 / 0 FAIL,
  controls 1 green + 6 red, boot clean.
- Eyes: docs/shots/round41_bubbles.png,
  round41_cast_words.png, round41_rarity_ladder.png,
  round41_torch_day.png, round41_torch_night.png,
  round41_watering.png, round41_hud_pier.png,
  round41_hud_fence.png, round41_bag_bait.png,
  round41_bag_meal.png, round41_caught.png.
  Watering stream droplet quad shrunk after eyes
  caught a giant blue blob; retest on phone.
- INDEX triplicated, manifest once-each.

## Phone verdicts owed

Bubble feel and laugh-while-dying, torch fire day
and night, watering pour, no crafting button, HUD
pops pier/fence/bag, cast bar/word timing and
colors, perfect ember ding, caught banner, left
hand reel, brought meal auto-eat, buff chips,
blink facing cone and order.

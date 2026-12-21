# Gaps round sixty-three (2026-12-21)

Baseline pushed `4663d9d`, suite 561. Micheal 05:55 to
06:24 EST, in order: realistic balanced recipes, hoe icon
while watering, farm element borders, pour down at feet,
fill without spout, crop ranges, weather and season intact,
can upside down, crop time only, Vulcan kit.

## Recipe chain: grill cooks, oven bakes

- Only the basic fish dish is grey fish plus grass:
  Grilled Fish is 1 grey-or-better fish + 2 grasses on the
  grill. It eats from the bag as the basic buff and is the
  ingredient for green meals.
- Cooked fish intermediates tier up: Grilled Green Fish
  (mid fish or better + grasses + swift mint), Grilled
  Blue Fish (rare fish or better + grasses + shadow cap +
  frost mint). Koi never cooks. Higher raw fish grills
  lower, lower never grills higher.
- Oven meals spend cooked fish: Basic Meal 3 grilled grey
  or better, Rare Feast 3 grilled green or better,
  Legendary Banquet 3 grilled blue or better, each with
  3 to 5 ingredient kinds total. Higher cooked substitutes
  down, never up. Lowest eligible tier spends first.
- Grill rows: three grilled fish, Fishing Meal, Ember
  Skewer, Pepper Skewer. Oven rows: three meals, Golden
  Loaf, Herb Meal, Bread Bait. Cauldron rows: Glow Grub,
  Battle, Fire, Frost Ward elixirs, Storm Tea, Shadow
  Broth. Six each. Foods cost no embers, elixirs only.
- Every food recipe carries 3 to 5 ingredient kinds.
  Bait stays the exception. Grey rows pop the recipe only,
  click elsewhere closes, lit rows craft. No owned counts.

## Farm element: seed, can, action in one wrap

- Mechanism: watering reused the hoe timer bar and the
  hoe icon synced to it. Hoe icon never shows watering.
- Seed chip, water can fill level, and action bar wrap in
  one moss and bark panel with a gold border. Can level
  and action bar each carry their own gold border.
- Action bar grey when idle, green while acting, for
  watering and tending both.

## Pour down, fill quiet, can right side up

- Mechanism: stream direction and tool tilt sign made the
  spout read as a fountain, and the can rolled upside
  down with hands wrong.
- Pour tilts spout down at the feet, stream falls down
  with gravity, right hand on the top handle, left hand
  under the body. Eyes sequence in the round shots.
- Filling at the pond pops the can in hand upright with
  no stream, then it disappears when the fill ends.

## Crops: ranges and time only

- Harvest 1 to 3 for all crops, seeds 0 to 2 for all,
  fertilized doubles both outputs. Distribution pinned
  even thirds over 9000 rolls.
- Weather and season growth effects intact: they move
  the clock, never the ranges.
- Crop HP and ready bars removed. Time left only, hours
  and minutes, smaller text, ticking in real time on the
  farm every second. No milliseconds, no seconds shown.

## Vulcan

- Orby gone. Firecrackers are normal aimed projectiles,
  no AoE, no auto-kill. Companions later.
- Firecracker damage 48 with no variance: the low roll
  one-shots rats (30 HP, Nightmare scaled 48) and rabbits
  (12 HP) on every difficulty, pinned.
- Iron Bomb AoE radius 2.5 to 3.5m, ground-targeted,
  explodes on ground or structure. Mithril Rocket radius
  4.5m, ground aim, explodes on structures, resources
  never farm from projectiles.
- Rocket boost rides the Atlas Heroic Leap trajectory
  exactly. Cooldown 8s base, L7 passive cuts 20%.
- L10 Auto-Cracker: every 3s a firecracker at every
  enemy, never neutral or friendly. Death explosion 100
  fire, separate, no doubling; base stays 50. Passive
  short line and detail both say both plainly.

## Merlin and Orby

- Latent bubble 20% max HP, steady refill in combat or
  out, no 15s clean timer. L4 short line and detail say
  it plainly. Rival Merlin same table.
- Bubble fits body and hat, ice cyan pale arcane,
  translucent, alpha fades as it drains. Mechanism found
  by eyes: Atlas freed the bubble node and Merlin never
  got it back; class pick recreates and binds it.
- Laser origin was the feet: held node origin sits at
  the body origin. Beam now leaves the staff tip at hat
  height, Merlin and Vesta both. Beam slow +5% per
  stack, cap 5 stacks, 25% total, decays one stack per
  second off-beam.
- Orby correction: the companion is bought once and
  stays with the owner, not the class. Wheatley eye
  follows the action, Sims bubble reacts to danger,
  loot, kills, and near death with gibberish and
  punctuation, 4s cooldown so no spam.

## Eyes and pins

- Shots: `docs/shots/round63_grill.png`, oven, popup,
  farm element, pour 0 to 2, fill. Grill and oven read
  clean, popup names the cooked chain, element wraps
  seed over bordered can and action bars, pour falls at
  the feet with hands on the can, fill shows no stream.
- Pin `tests/test_overnight_round63_1219.gd` 45/45. Merlin beam and bubble eyes in `docs/shots/round63_merlin_beam.png`, enlarged crop checked: beam leaves the staff tip orb, bubble fits hat and body.
- Neighbors green: foods, cooking stations, rounds 42,
  44, 48, 50, 52, 61, seed drop, crop progression, plot
  stage visuals, bomber firecracker and bundle.
- Phone verdict owed on all of it. Nothing here is
  phone-verified until Micheal plays it.

## Late steers 06:52-07:07 EST

- Vesta: laser knockback 5m ICD 2s melee range only;
  charmed beast heals, no harm to her, attacks closest
  enemy/nemesis rival; white skin, white dress, green
  and brown trim; green fitted bubble; dash radius 8m
  heal/bubble/damage-equal-heal/knockback displacement
  (brain overwrites velocity), expanding globe pop,
  ring, sanctuary, friend spared; jump button is
  ascension, no jump, bat roost height 5m, 5s out of
  combat, no damage taken, slow fall, CD 30s before
  L7 -20%, passive text says it; air attack heals,
  deals no damage; princess float pose rise/hover/fall.
  Shot round63_vesta_ascent.png (farm physics dropped
  her in the shot, white dress reads; phone eyes owed).
- Center relic: neutral/friendly allow claim, enemy
  only blocks. Mechanism: blockers read archetype as
  person name, entry defaulted enemy. Fixed to person
  name; same fix in Auto-Cracker disposition read.
- Lilith: bats dive her, zero damage, lifesteal stays,
  zero damage never breaks stealth. Any damage dealt
  or taken breaks stealth, bleed ticks included;
  relics/companions hold fire stealthed; Fan of Bats
  entry is the exception.
- Supply cache: rivals tier 1 Acts 2-4 and nemesis
  arena once per act, never Act 1; Nightmare/Endless
  tier 2 all rivals including nemesis; below tier 1
  only; player bundle tier 2 unchanged.
- XP pin: all nine same curve 35/45/55/65.
- Dagger armor pen Lilith only: stone 0, iron 1,
  mithril 2; Zephyr 0. Player and rivals, card text.
- Pin 56/56. Suite exact 561/561 (one flaky bow-aim
  red, rerun green). plot_farm_verify still 12 stale
  failures (prices/harvest expectations), not suite.
- Double daggers CD 0.25 both arms alternating thrust;
  stone/iron CD 0.10 one hand. Pin 57/57.
- Lilith stealth speed 40% reduction: 1.15 to 0.69.
- Orby targets anything, bats included; owner
  stealthed holds fire. Pin 58/58.
- Neutral reputation: cap 100 diminishing, never
  friend, no-damage act +25, proximity +50 shaping
  over time, heal/2, bubble/4 shaping, assist +15
  shaping, damage resets rep (the cost). Behavior:
  half engage, center allowed, trade, defend,
  incidental. Pin 59/59.
- Shadow step enemy rivals/nemesis only, never
  neutral/friendly/creatures, no target no cooldown.
  Pin 60/60.
- Fan of Bats AoE +50%: radius 8 to 12m. Shadow step
  icon replaced: boot stepping from purple portal with
  dagger and bats, distinct from vanish winged figure.
  Eyes enlarged side by side. Pin 61/61.
- Shadow step MUST port behind, MUST stun (direct,
  no gate refusal), MUST attack (dagger swings on
  arrival). Pin 62/62.

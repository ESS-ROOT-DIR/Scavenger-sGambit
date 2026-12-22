# Round one hundred three: Claude findings

Baseline 378c4b2. Claude cloned, read export presets,
farm UI, recipes, progression. Findings checked
against the tree; law kept where Claude proposed
against it.

## Landed

- INDEX.md was stale (round 102 missed it): fat
  slider and one-retained relics replaced with four
  difficulty buttons, earn the relic keep the relic,
  cap ladder, Act Four unlock, nemesis free loot,
  Nightmare nemesis prestige, Endless one act.
- Farm UI centered at any aspect: cast bar, catch
  label, hud prompt center-anchored. Stretch expand
  widens past 1280 on wide phones; fixed x sat left.
  Claude's prompt diff had both offsets -210 (zero
  width); landed -300/+300 with centered text.
- Elixir rarity ladder steps up. Worse than flat:
  common Battle was +15/+15 hardcoded in main (30
  total), beating uncommon 20, rare 20/22, legendary
  23. Now totals common 16 (Battle +8/+8, effect
  single-sourced BATTLE_EFFECT in farm_recipes),
  uncommon Storm Tea 26 (+10/+16), rare Shadow
  Broth 32 (+12/+20) and Fire 32 (+24/+8),
  legendary Frost Ward 40 (+30 heal/+10). Shaping
  numbers, Micheal feel call. Battle drink heal
  identity unchanged.
- Recipe tables agree: crop_progression RECIPES is a
  legacy affix-source table (meal_affix_roll reads
  station and primary ingredient); shared ids now
  carry farm_recipes ingredients (Herb Meal berry,
  Shadow Broth swift mint and spice at alchemy,
  Fire and Frost spice lines). Recipe truth stays
  farm_recipes and foods. Crop pin station split
  moved 4/5 to 3/6, same count.
- Cauldron recipe cards from Claude's mockup, law
  kept: tier ring, name, stats, needs only, Brew
  button ready-light. No owned counts anywhere
  (Micheal 2026-12-20); grey tap still pops the
  recipe. Five cards scroll in the panel. Eyes:
  docs/shots/round103_cauldron_cards.png.

## Named, not built

- Recipe mastery (cook more, gets better): proposal
  only, Micheal's call. No unlock or mastery system
  exists today; affix rolls are the growth seam.
- main.gd about 13,000 lines remains the risk spot;
  extraction continues one module at a time, no
  behavior change, phone verdict between chunks.
- Export exclusions: Claude found no shipping script
  referencing an excluded script by path or class;
  runtime-built paths would slip that check. No
  change landed.
- Pre-existing stale red named untouched:
  test_farm_rulings loaf checks (stock lacks berry
  and herbs the recipe now needs).

## Proof

Pin tests/test_overnight_round103_1219.gd 9/9,
red-first 8 FAIL. Neighbors: meal affix roll 21,
crop progression 24, food elixir affixes 14,
round 102 6, round 65 green. Scaffold battle
checks moved 0.15 to 0.08 law, same counts. Suite
561/561 exact, boot clean, controls 1 green + 6
red. INDEX 1,594 files, triplicated copies md5-identical.
Phone verdicts owed: cast bar
and catch text centered on wide phone, cauldron
cards scroll and Brew feel, elixir ladder feel.

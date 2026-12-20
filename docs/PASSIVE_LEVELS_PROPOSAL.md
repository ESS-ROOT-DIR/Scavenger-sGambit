# Passive levels: wired 2026-12-19 round four

Proposal history below; `game/auto_levels.gd`
NAMES/TABLE/DETAIL/EFFECTS is the live truth, and the
wired section at the end records the landing.

Micheal direction 2026-12-19. Levels 3 and 5 stay class dash and class
jump. The other seven levels are 2, 4, 6, 7, 8, 9, 10.

Law: never mitigate a weakness, only increase a strength. No speed for
Atlas, no tank stats for Artemis, no melee rescue for Merlin.

Level shape:
- L2 identity strength, named passive.
- L4 weapon or status strength.
- L6 bigger identity strength.
- L7 dash and jump buffs, both.
- L8 weapon or status strength, stronger.
- L9 the real good one, HoT tier where it fits.
- L10 class signature passive.

Every passive gets a sexy name for the sheet and click detail written
for a game: what it does, numbers, caps, cooldowns. Like relics.

Rulings folded in:
- Lilith bleeds stack to 10, scale double at 20% weapon damage per
  stack, and she gets base lifesteal from bleed damage.
- Atlas bleed is double base from level 1 through the tree:
  20% weapon damage per stack. Cap grows 5 inherent, 10 at
  L4, 20 at L9, so retaliation applying max stacks scales
  with the run instead of deleting early.
- Atlas retaliation internal cooldown 5s, applies max bleed stacks.
  Back attack only, back damage immunity stands.
- Atlas Bulwark at L10 is his own shield passive. Heroic Leap gives
  the ally the bubble, not himself, from the leap itself.
- Merlin instant farms all vegetation that is not Grasses, no trees.
  Only one class gets instant tree farming. Proposal: Wukong, monkey
  in the trees. Needs Micheal confirm.
- Vulcan firecracker is always there behind the scenes for rats and
  rabbits, never consumed, never on hotbar, upgrades do not eat it.
  L10 autos all enemies, not neutral, not friendly rivals, 3s internal
  timer. Death explosion 100, no doubling. Proposal: damage type
  fire, delivery blast, so fire elixirs and synergies feed it while
  blast armor still scales separately.
- Vesta Luigi/Princess jump ascends above the battlefield, out of
  harm's way, invulnerable. HP5 fits her at L9.
- Merlin staff scales hard: weak at first, weapon tiers carry him.

## Atlas, slow tank, dare hit his back

- L2 Hardened: +40 max HP, +1 base armor. Tankier, not faster.
- L4 Crippling Strength: bleed cap 5 to 10, sword slow stacks stay
  15% multiplicative capped at 3.
- L6 Mountain: +60 max HP, +2 armor.
- L7 Seismic: shield bash and heroic leap slam stun +1s, slam
  radius up.
- L8 Executioner: +25% weapon damage. Slow swing, huge hit.
- L9 Mountain's Blood: HP regen, bleed cap 10 to 20.
- L10 Bulwark: own 50 HP bubble passive, refills after 10s clean.
  Heroic Leap grants the ally a 20 bubble on landing, never himself.

## Artemis, fast and squishy, smart player mechanics

- L2 Deadeye: +15% crit chance. Squishy stays squishy.
- L4 Huntress: +25% bow damage, rabbit buff cap stays 3.
- L6 Apex: +20% crit chance, back shots stronger.
- L7 Slipstream: disengage cooldown down, trap and vines cooldown
  down.
- L8 Snaremaster: trap cooldown -30% total, vines radius up.
- L9 Relentless: attack speed and ability cooldowns down again.
  More Artemis things, more often.
- L10 Deadeye Perfected: back attacks x4, trap resets on a trapped
  kill.

## Zephyr, fastest, Mercury

- L2 Mercury: +4% move speed. The fastest gets faster.
- L4 Razor Wind: +25% dagger damage, bleed by tier on landing.
- L6 Elusive: dodge 25% to 50% total, capped in effect at 60%.
  SUPERSEDED 2026-12-19: +10 L6, +10 L9, 45% cap, no instant 50.
- L7 Skyhook: grapple can target an enemy and pulls Zephyr TO
  the enemy, never the enemy to Zephyr. Arrival stun and landing
  slam combo unchanged. Wall grapple still works.
- L8 Terminal Velocity: landing slam x3 becomes the floor, high
  drop 5x stays.
- L9 Mercury Ascendant: +4% move speed, dodge while moving.
- L10 Fan of Knives: periodic fan around Zephyr, never rats or
  rabbits, late only.

## Vulcan, forge, fire, dies loud

- L2 Powder Keg: +25% fire and blast damage.
- L4 Forgebuilt: +40 max HP, +1 armor. Tanky stays tanky.
- L6 Napalm: fire trail +50% duration and damage.
- L7 Rocket Science: rocket dash cooldown down, big bomb radius
  +50%.
- L8 Demolition: +25% weapon damage.
- L9 Living Fuse: death explosion armed stronger, fire trail
  ignites enemies for burn.
- L10 Auto-Cracker: firecracker autos every enemy, not neutral,
  not friendly rivals, 3s internal timer. Death explosion 100 fire.

## Merlin, weak hands, terrifying staff

- L2 Staffbound: staff damage scaling up, first staff still hits
  like a bitch.
- L4 Latent Ward: bubble +20 HP, refill faster.
- L6 Chain Lightning: arc chain bounces and proc rate up.
- L7 Phasewalker: blink phase +0.5s, Frost Nova freeze +1s.
- L8 Staffbound Greater: staff scaling up hard, +15% crit.
- L9 Arcane Renewal: bubble regen becomes HP5 while bubble holds.
- L10 Arcane Nova: periodic nova proc, staff hits feed it.

## Vesta, hearth, princess above the battle

- L2 Hearthkeeper: heal +50%.
- L4 Shepherd: beam charm stronger, charmed beast damage up.
- L6 Sanctuary: bubble heal grants more bubble, knockback up.
- L7 Princess: Luigi ascent higher and longer invulnerable, bubble
  heal cooldown down.
- L8 Lifegiver: +25% beam damage and heal, bandage +50%.
- L9 Hearthblood: HP5 for Vesta, small HP5 aura for friendlies
  near her.
- L10 Revive Grace: once per run, death becomes 50% revive.

## Lilith, bleed and drink

- L2 Bloodletter: bleed cap 10, bleed scale double at 20% weapon
  damage per stack, base lifesteal applies to bleed damage.
- L4 Thirst: lifesteal +5%.
- L6 Elusive: dodge 25% to 50% total.
  SUPERSEDED 2026-12-19: +10 L6, +10 L9, 45% cap, no instant 50.
- L7 Nightstep: vanish cooldown down, shadow step cooldown down.
- L8 Exsanguinate: +25% dagger damage, bleed ticks feed lifesteal
  at full rate.
- L9 Crimson Renewal: lifesteal +5%, overheal becomes bubble.
- L10 Nightmare Veil: stealth kill resets vanish, first swing from
  stealth keeps full backstab, crouch, and crit.

## Wukong, fists, retaliation, trees

- L2 Iron Fists: +25% fist damage, instant tree farming proposal.
- L4 Retaliator: retaliation damage up, melee slow stays 30%.
- L6 Born Leather Greater: +40 max HP, +1 armor.
- L7 Serpent King: flying serpent kick and Fists of Fury cooldowns
  down, slow duration up.
- L8 Monkey King: +15% crit, swing stays 0.15.
- L9 Stone Monkey: HP regen while in melee, retaliation heals a
  little.
- L10 Fists of Fury Perfected: uppercut damage x2, stun up.

## Hyperion, titan of light, glass artillery

- L2 Solar: +25% chakram and starfall damage.
- L4 Eclipse Cycle: starfall timer down, starlight bonus up.
- L6 Corona: +15% crit, chakram slow stacks stronger.
- L7 Lightstep: blink distance +50%, Flash of Light cooldown down.
- L8 Solar Greater: +25% damage, return pass damage up.
- L9 Eclipse Heart: eclipse numbers become the floor at dusk and
  night.
- L10 Eclipse Artillery: starfall barrage, biggest stars, widest
  radius.

## Back burner, Micheal review

Powerful bonuses already given may revert to level abilities. Tough
call, his review. Candidates: Zephyr 50% dodge, Lilith bleed cap 10
double scale, Atlas bleed cap 20, Hyperion inherent iron chakram,
Artemis rabbit buff, Wukong always retaliate.

## Micheal confirmations 2026-12-19 07:10 ET

- Wukong is the instant tree farmer. Wood carried scales him:
  wood, ironwood, and heartwood on him, graded and capped at
  1.5x damage, +20% crit rate, +50% crit damage.
  Guestimate until his test runs: weighted points wood 1,
  ironwood 5, heartwood 15. Fraction = sqrt(points / 120),
  capped at 1. Act maps run about 110 nodes with roughly 66-70
  trees, so a dedicated Wukong barely reaches 120 points by act
  end, a normal run lands 60-80 for about 1.35-1.41x. At 30
  points he already feels half the bonus. Tune after his runs.
- Inherent weapons stay inherent. The whole point is the start
  of the game, leveling does not need to grant them. Artemis
  dagger, Hyperion iron chakram, Wukong fists, Vulcan firecracker
  behind the scenes.
- Artemis rabbit buff scales instead of reverting: small at
  first, cap 3 rabbits, later cap 5 and scaled a little more.
  Proposal: +4% move/attack per rabbit cap 3 inherent, L6
  +6% cap 4, L9 +7% cap 5.
- Zephyr and Lilith dodge adjusts the same way: 25% inherent,
  +10 at L6, +10 at L9, 45% cap. No instant 50.
- Atlas bleed adjusts the same way: cap 5 inherent, 10 at L4,
  20 at L9. Retaliation 5s applies max current stacks.

- Player XP per level by difficulty: Normal 35x, Hard 45x,
  Hell 55x, Nightmare 65x. Rival XP stays Normal 45x,
  Hard 35x, Hell 25x, Nightmare 15x.
- Artemis Bow and Ironwood Bow base attack speed -20%
  (cooldown x1.25). Rabbit stacks scale cadence on top.
  Repeater Crossbow is unaffected by the bow penalty.
- Atlas deflect talent: 25% shaping chance to deflect a
  projectile and reflect its full incoming damage to the
  shooter; melee never deflects, reflected hits cannot
  chain. Player and rival Atlas parity.
- Rival base attack speed -20% all archetypes, player
  untouched. Artemis traps visible armed, ensnaring
  animation on trigger, one-time use, visual cleanup on
  trigger/expiry/reset. Backpedal joystick spin half rate.
- Farm: seeded plots water with the can; rain shower auto-waters while player is
  active in farm, not standing, no can. Pier visual
  removed, bobber deep red/white only while fishing,
  tending hoe swing arc strengthened.
- Zephyr L7 Skyhook wired: grapple targets enemy in facing
  cone to 18m and pulls Zephyr to the enemy, never
  reverse; wall grapple remains with no target.

## Zephyr jump and chest, Micheal 2026-12-19 08:18 ET

- Zephyr jump: regular jump until level 5, then double jump with
  landing damage (3x plus 3x bleed, higher drop 5x plus 5x).
  No grappling hook icon or "grappling slam" label on the jump
  button at 5, he is still jumping, icon and name must say so.
- Level 7 enemy pull integrates with the dash grapple, same button.
- Chests: unlock animation plus a depleting timer bar over the
  5 second live channel. No menu, no pause. Act gating
  2026-12-19: no chests in Act 1.
- Chest unlock: depleting timer bar, lid rattle/crack
  animation, flies open. Zephyr jump medallion twin
  chevrons read double jump; L7 dash is Skyhook grapple.
- Atlas L1 bubble 20 own shield. SUPERSEDED later
  2026-12-19: no early Atlas self bubble; Bulwark L10
  own 50, leap ally bubble 20 never himself. Zephyr
  base HP 70 stands.
  Zephyr jump never monk uppercut/heroic leap; start
  relics only kept relic, none on fresh save.
- Food/elixir/meal rarity affixes: grey 0, green 1,
  rare 2, legendary 3, Diablo basic lineup, folded into
  effect damage/heal/haste.
- Starter farm: herb seeds 5, swift mint 3, berries 2,
  bread bait 3, herbs 2. Wheat bought in seed shop;
  rare wheat/endless later shaping.
- Endless rivals random creator skins per loop, no
  visual cue. Melee rival near player not hurting 2s:
  Sims gibberish talk bubbles, ! ?? paranoia, varied
  6-14s cooldown, bubble 2s.
- Relic clear: live enemy/nemesis rivals inside the purple circle only block; one purple ring visual, nothing else.

## Wired 2026-12-19 overnight round four

The table is live in game/auto_levels.gd: NAMES, TABLE
(short line), DETAIL (click guts with numbers, caps,
cooldowns), EFFECTS (applied twin), levels 2-10 all
nine classes. Strength law enforced by pin: no speed
for Atlas/Merlin, no max-HP lines for the squishy six.
L7 passive_dash_cd and passive_jump_cd both -20% every
class, folded player dash/jump sites and rival dash/kit
cooldowns. L9 hp_regen HoT tier every class (Atlas/
Merlin/Vesta 5, Vulcan/Wukong 4, Artemis/Zephyr/Lilith/
Hyperion 3 HP/s), ticked player and rivals same rate,
never revives, bypasses healing scoreboard. Skills
panel rows are named buttons; tap shows detail under
the row. Rival parity: passive armor stacks on class
base, Vulcan big-bomb radius and death explosion 100
fire at L10 both sides, Wukong kick/FoF player numbers,
Hyperion blink +50% distance at L7. Pin
tests/test_passive_table_1219.gd 17/17, eyes
docs/shots/passive_table_panel.png. Numbers shaping
for Micheal's hands; phone verdict owed.
